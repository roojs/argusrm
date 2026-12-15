# The server does not keep a dated copy of the Argus database

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Server backup of the Argus database. This was discussed early on.
- 🔷 A daily backup, named with the year, month, and day.
- 🔷 Keep a yearly backup, a monthly backup, and a daily backup.
- 🔷 Three copies every day.
- 🔷 When the next month starts, trash the previous month folder.
- 🔷 A separate command on a separate class on the controller, Backup DB.
- 🔷 That command writes a copy of the database with the in-memory dump.
- 🔷 On application startup, check for a backup for the current day.
- 🔷 If that backup is missing, write it, then sleep for a day.
- 🔷 The files are `backups/argus-2027.sqlite`, `backups/2027/argus-2027-01.sqlite`, and `backups/2027/01/argus-2027-01-03.sqlite`.
- 🔷 That backup method is far too nested. The try blocks cover too much.
- 🔷 If it runs on a thread, the thread body is its own method.
- 🔷 Look at LibDex. Is this backup a suitable case to try it?
- 🔷 Is there a real need to call stop? It would just die on shutdown.
- 🔷 Is this opening the database and dumping it, or using the connection that is already open and triggering a dump on that?
- 🔷 Threading is not obviously justified, and it will be a headache.
- 🔷 A separate dump makes `backup_db` relatively pointless.

### Success scenario

- The live file stays `argus.sqlite` beside the new copies.
- A day in January 2027 is three files from one in-memory dump.
  - `backups/argus-2027.sqlite`
  - `backups/2027/argus-2027-01.sqlite`
  - `backups/2027/01/argus-2027-01-03.sqlite`
- The year file sits in `backups/`.
- The month file sits in the year directory.
- The day file sits in the month directory.
- A later pass the same day writes nothing when those three files are already there.
- The month file is replaced each day of that month.
- The year file is replaced each day of that year.
- A new month leaves the previous month file in place and starts a new one.
- A new year leaves the previous year file in place and starts a new one.
- On 1 February 2027 the pass deletes `backups/2027/01/`.
- `backups/2027/argus-2027-01.sqlite` stays.
- `backups/argus-2027.sqlite` stays.
- The year directory stays.
- `argus.sqlite` is not deleted.
- The process checks again one day later, including when it has stayed up past midnight.
- A day the process never runs has no daily file.
- There is no controller page and no restore command.

### Current behavior

- What you said
  - The Argus database needs a server backup.
  - The backup is daily, in year-month-day form, with a yearly copy, a monthly copy, and a daily copy.
  - Three copies are written each day.
  - The next month trashes the previous month folder.
  - A separate Backup DB command on its own class writes the copy from the in-memory dump.
  - Startup checks for the current day, writes when that file is missing, then sleeps for a day.
  - The files are `backups/argus-2027.sqlite`, `backups/2027/argus-2027-01.sqlite`, and `backups/2027/01/argus-2027-01-03.sqlite`.
  - The proposed method nests too much, and the try blocks cover too much of it.
  - A thread body should be its own method.
  - LibDex is a candidate, and this backup might be the trial.
  - Stop may be unnecessary because shutdown ends the process.
  - It is unclear whether the pass opens a database or dumps the connection already open.
  - A thread is not obviously worth the trouble.
  - A separate dump makes `backup_db` relatively pointless.
- Observable outcome
  - Nothing in the server writes a second database file named by date.
  - The only database file the server saves is the live `argus.sqlite`.

### Codebase observed behavior

- [`server/Application.vala`](../../../server/Application.vala) opens `argus.sqlite` under the state directory with autosave on. The default directory is `Argus.SERVER_DATA_DIR`.

```vala
this.db = new SQ.Database(
	GLib.Path.build_filename(data_dir, "argus.sqlite"), true);
```

- The same constructor calls `backup_real` on shutdown. That writes the in-memory database back over the live filename. Mutations elsewhere call `backupDB()`, which coalesces into that same live-file write.
- [`server/Apt/CatalogRefresh.vala`](../../../server/Apt/CatalogRefresh.vala) is the daily timer already on the server. `start` runs once, then `Timeout.add_seconds(24 * 60 * 60, ...)`. `command_line` calls `start` after the sockets bind. Shutdown calls `stop`.
- [`server/SQT/ScriptRepository.vala`](../../../server/SQT/ScriptRepository.vala) `delete_directory` removes a tree and does not follow a symlink. It is private to that class.
- `SQ.Database.db` and `SQ.Database.db_mutex` are public. `backup_real` locks that mutex, opens a new sqlite file, and runs `Sqlite.Backup` from the memory database. The destination is always the live filename. There is no call that dumps memory to a path the caller chooses.
- The GTK controller opens its own `server.sqlite` under the config directory. That file is not `argus.sqlite`.
- LibDex 0.10.0 is installed as `libdex-1`. No Argus source references `Dex`. The server meson deps do not include it.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

The dated copies are a server class, `Argus.Server.BackupDB`. The command is `backup_db`. It is not an RPC, and [`docs/rpc-commands.md`](../../rpc-commands.md) does not change.

`backup_db` does not open its own sqlite backup. `backup_real` is already that dump: memory to `argus.sqlite`, on the main thread, under `db_mutex`. The dated pass calls `backup_real`, then copies that live file to the three paths. Each copy is mode `0600`. Directories are mode `0700`.

The date is the local calendar day. The pass copies when any of the three current files is missing, so a same-day retry fills a copy that failed. When all three exist, it does not call `backup_real`. It then deletes the previous month's day directory, `backups/2027/01/` when the pass runs in February 2027. The month file next to that directory stays. The year file in `backups/` stays. A day directory older than the previous month is left in place.

`start` calls `backup_db` and arms a one-day timer, the same interval as `CatalogRefresh`. There is no `stop`. The timeout is a main-loop source. Process exit destroys it. There is no thread and no LibDex. The file copy runs on the main loop after `backup_real` returns, so it is not reading `argus.sqlite` while that dump is still writing it.

#### ✔️ Phase 1 — `server/BackupDB.vala` — dated copies

**Why:** The live file is overwritten in place. The three dated copies and the month-folder delete need a class of their own.

**Where:** New file `server/BackupDB.vala`.

**Depends on:** none.

#### Add — new file `server/BackupDB.vala`

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Server
{
	/**
	 * Dated copies of the in-memory server database.
	 *
	 * {@link backup_db} calls {@link SQ.Database.backup_real}, then
	 * copies the live file to the daily, monthly, and yearly names.
	 * {@link start} runs a pass now and again one day later.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var backup_db = new Argus.Server.BackupDB(app);
	 * backup_db.start();
	 * }}}
	 */
	public class BackupDB : GLib.Object
	{
		/**
		 * Server that owns the database.
		 */
		public Application app { get; private set; }

		private uint source_id = 0;

		/**
		 * Create the backup for one server.
		 *
		 * @param app the running server
		 */
		public BackupDB(Application app)
		{
			Object();
			this.app = app;
		}

		/**
		 * Run one pass, then again one day later.
		 */
		public void start()
		{
			if (this.source_id != 0) {
				return;
			}
			this.backup_db();
			this.source_id = GLib.Timeout.add_seconds(24 * 60 * 60, () => {
				this.backup_db();
				return true;
			});
		}

		/**
		 * Copy the live database to the current year, month, and day.
		 *
		 * {@link SQ.Database.backup_real} writes memory to the live
		 * file first. This method copies that file. The previous
		 * month's day directory is removed once today's file exists.
		 */
		public void backup_db()
		{
			var now = new GLib.DateTime.now_local();
			var year = now.format("%Y");
			var month_num = now.format("%m");
			var root = GLib.Path.build_filename(
				GLib.Path.get_dirname(this.app.db.filename), "backups");
			var year_dir = GLib.Path.build_filename(root, year);
			var month_dir = GLib.Path.build_filename(year_dir, month_num);
			var yearly = GLib.Path.build_filename(root, "argus-" + year + ".sqlite");
			var monthly = GLib.Path.build_filename(
				year_dir, "argus-" + year + "-" + month_num + ".sqlite");
			var daily = GLib.Path.build_filename(month_dir,
				"argus-" + year + "-" + month_num + "-" + now.format("%d") + ".sqlite");
			var need = !GLib.FileUtils.test(daily, GLib.FileTest.EXISTS) ||
				!GLib.FileUtils.test(monthly, GLib.FileTest.EXISTS) ||
				!GLib.FileUtils.test(yearly, GLib.FileTest.EXISTS);
			if (need) {
				GLib.DirUtils.create_with_parents(month_dir, 0700);
				GLib.FileUtils.chmod(root, 0700);
				GLib.FileUtils.chmod(year_dir, 0700);
				GLib.FileUtils.chmod(month_dir, 0700);
				this.app.db.backup_real();
			}
			try {
				if (need) {
					string[] targets = { monthly, yearly, daily };
					foreach (var target in targets) {
						GLib.File.new_for_path(this.app.db.filename).copy(
							GLib.File.new_for_path(target), GLib.FileCopyFlags.OVERWRITE);
						GLib.FileUtils.chmod(target, 0600);
					}
				}
				if (!GLib.FileUtils.test(daily, GLib.FileTest.EXISTS)) {
					return;
				}
				var previous = now.add_months(-1);
				var old_month = GLib.Path.build_filename(
					root, previous.format("%Y"), previous.format("%m"));
				if (GLib.FileUtils.test(old_month, GLib.FileTest.IS_SYMLINK)) {
					return;
				}
				if (!GLib.FileUtils.test(old_month, GLib.FileTest.IS_DIR)) {
					return;
				}
				var children = GLib.Dir.open(old_month);
				var child = "";
				while ((child = children.read_name()) != null) {
					var child_path = GLib.Path.build_filename(old_month, child);
					if (GLib.FileUtils.test(child_path, GLib.FileTest.IS_DIR)) {
						continue;
					}
					GLib.FileUtils.remove(child_path);
				}
				GLib.DirUtils.remove(old_month);
			} catch (GLib.Error e) {
				GLib.warning("database backup failed: %s", e.message);
			}
		}
	}
}
```

#### ✔️ Phase 2 — `server/Application.vala` — start with the other daily work

**Why:** The pass has to run after the database is open.

**Where:** The `catalog_refresh` property, its construction, and `command_line` after `catalog_refresh.start()`. Shutdown does not call this class.

**Depends on:** Phase 1.

#### Add — property after `catalog_refresh` in `server/Application.vala`

```vala
		/**
		 * Dated copies of the in-memory database.
		 */
		public BackupDB backup_db { get; private set; }
```

#### Add — construct `BackupDB` after `CatalogRefresh` in `server/Application.vala`

```vala
			this.backup_db = new BackupDB(this);
```

#### Add — `command_line` after `this.catalog_refresh.start();`

```vala
			this.backup_db.start();
```

#### ✔️ Phase 3 — build file lists

**Why:** A new server source has to be compiled and included in the valadoc input.

**Where:** `server/meson.build` `sources`, and `docs/meson.build` server sources, each after the `OsUpdate.vala` line.

**Depends on:** Phase 1.

#### Add — `server/meson.build` after `'OsUpdate.vala',`

```meson
	'BackupDB.vala',
```

#### Add — `docs/meson.build` after `'../server/OsUpdate.vala',`

```meson
  '../server/BackupDB.vala',
```

### LLM

- The word in the request was controller. The memory database is on the server, so the class is `Argus.Server.BackupDB`.
- ✅ User closed the report.
- ✔️ Applied. `ninja -C build server/argusrm-server` succeeded.
- `backup_real` writes the live filename. `backup_db` calls it, then copies that file.
- The timer is 86400 seconds from `start`, not midnight.
- No `stop`. Process exit destroys the timeout. There is no thread.
- `backup_db` calls `backup_real`, then copies `app.db.filename`. It does not open a second `Sqlite.Backup`.
- LibDex stays out.
- The date is local time.
- Paths are `backups/argus-YYYY.sqlite`, `backups/YYYY/argus-YYYY-MM.sqlite`, and `backups/YYYY/MM/argus-YYYY-MM-DD.sqlite`.
- Only the previous month's day directory is removed. A day directory older than that is left.
- Month files in the year directory, and year files in `backups/`, are kept with no count limit.
- The offering-test `Application` stub does not construct `BackupDB`.
- No restore path.
- `docs/bug-fix-process.md`
- `server/Application.vala`
- `server/Apt/CatalogRefresh.vala`
- `server/SQT/ScriptRepository.vala`
