# Scripts grid application column stays empty after pull
**Status:** ✅

### User decisions required

- None.

### User reported

- 🔷 The Scripts tab application column is empty.
- 🔷 A repository pull should check the checkout against the database afterwards.
- 🔷 Missing columns on those rows are the chance to fill them.
- 🔷 The processes have been split and everything upgraded. The application data is in the database, so close this.

### Success scenario

- After Pull on a repository, each `bin/<application>/<file>` row has `app` set to that application folder.
- The same pass fills `description` from the hash comment on the first or second line after `#!`, when that comment is there.
- The Scripts grid shows those values without restarting the controller.

### Current behavior

- Pull of `server.global` at 11:47 rewrote the script rows. The open controller had already called `Script.search` at 11:37 and did not call it again.
- Query at 12:06: 18 `bin/` rows, `empty_app` 0, `empty_desc` 12.
- `bin/apt/update.sh` is `apt` with an empty description. `bin/mysql/install-sysv-mysql.sh` is `mysql` and `Deploy SysV scripts from this repo to the host (run as root)`.
- Twelve empty descriptions are files whose first two lines after `#!` are not a hash comment.

### Codebase observed behavior

- [`server/SQT/Script.vala`](../../../server/SQT/Script.vala) `walk` sets `app` from the directory directly under `bin/`. `scan` updates an existing path when `app`, `description`, or `allow_all` differs.
- [`server/SQT/ScriptRepository.vala`](../../../server/SQT/ScriptRepository.vala) `pull` calls that `scan` after the hard reset. Clone and remove also change those rows.
- [`controller/store/Repository.vala`](../../../controller/store/Repository.vala) `pull` counts the reply and emits `pulled`. It does not call [`controller/store/Script.vala`](../../../controller/store/Script.vala) `load`.
- [`controller/tab/Scripts.vala`](../../../controller/tab/Scripts.vala) calls `load` only from its constructor.
- [`controller/Application.vala`](../../../controller/Application.vala) and [`controller/android/Application.vala`](../../../controller/android/Application.vala) share `db_changed`. Tabs compile against both.

### Debugging

#### Current debug output

`/var/log/argusrm/server.log`, 2026-12-12. The same connection calls `Script.search` once, then `ScriptRepository.pull`. No later `Script.search`.

```text
11:37:55.876657: G_LOG_LEVEL_DEBUG : Connection.vala:389: recv id=5 method=Script.search conn=0x65235cc84aa0
11:47:31.616336: G_LOG_LEVEL_DEBUG : Connection.vala:389: recv id=27 method=ScriptRepository.pull conn=0x65235cc84aa0
11:47:32.284559: G_LOG_LEVEL_DEBUG : ScriptRepository.vala:367: pulled /var/lib/argusrm/git/server.global
```

#### Query

User ran this at 12:06. Result: `18|0|12`, then 18 rows with `app` set (`apache`, `apt`, `cron`, `mysql`, and the other `bin/` folders).

```bash
sudo sqlite3 /var/lib/argusrm/argus.sqlite <<'SQL'
SELECT COUNT(*) AS n,
       SUM(app = '') AS empty_app,
       SUM(description = '') AS empty_desc
FROM script
WHERE deleted_dt = 0 AND path LIKE 'bin/%';
SELECT id, script_repository_id, path, app, substr(description, 1, 60)
FROM script
WHERE deleted_dt = 0 AND path LIKE 'bin/%'
ORDER BY path;
SQL
```

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ Reload the scripts grid after clone, pull, and remove

- Why: the database already has `app`. The grid is the list from before the pull.
- Where: both controller applications, the repository page, and the scripts page.
- Depends on: nothing.

##### `controller/Application.vala` and `controller/android/Application.vala` — `scripts_changed`

- Why: both applications expose the same signals. The repository page and the scripts page are shared.
- Where: after `db_changed`.
- Depends on: nothing.

###### Add — `scripts_changed` after `db_changed`

```vala
		/**
		 * Script rows for a library were replaced.
		 *
		 * Clone, pull, and remove emit this after the server
		 * reply. The Scripts page reloads.
		 */
		public signal void scripts_changed();
```

##### `controller/tab/Repository.vala` — emit after a library change

- Why: those three calls are the ones that rewrite script rows.
- Where: the `saved`, `pulled`, and `removed` handlers.
- Depends on: `scripts_changed`.

###### Add — reload signal beside each toast

```vala
			this.store.saved.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Cloned"));
				this.window.app.scripts_changed();
			});
			this.store.pulled.connect((count) => {
				this.toasts.add_toast(new Adw.Toast(
					"Pulled " + count.to_string() + " scripts"));
				this.window.app.scripts_changed();
			});
			this.store.removed.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Removed"));
				this.window.app.scripts_changed();
			});
```

##### `controller/tab/Scripts.vala` — load again

- Why: the page is created with the window, so a later pull must fetch `Script.search` again.
- Where: constructor, before the first `load`.
- Depends on: `scripts_changed`.

###### Add — reload when a library changes

```vala
			this.window.app.scripts_changed.connect(() => {
				this.store.load();
			});
```

### LLM

- 🚫 The scan is not the gap. `empty_app` is 0 after the 11:47 pull.
- ℹ️ Twelve empty descriptions match the hash-comment rule. `bin/apt/update.sh` stays empty. `bin/mysql/install-sysv-mysql.sh` is filled.
- ✔️ `ninja -C build controller/argusrm-controller` linked.
- ✔️ User closed this after the process split upgrade. The stored `app` values are the close.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/guide-to-writing-bug-reports.md`
- ℹ️ `controller/Application.vala`
- ℹ️ `controller/android/Application.vala`
- ℹ️ `controller/tab/Repository.vala`
- ℹ️ `controller/tab/Scripts.vala`
