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
