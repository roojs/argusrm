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
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library. If not, see <https://www.gnu.org/licenses/>.
 */

namespace Argus.Shared.SQT
{
	/**
	 * One script offered as a resolution for a check.
	 *
	 * A global row uses ''check_name'' and ''check_id'' zero. A
	 * machine row uses that machine's {@link MonitorCheck} id and
	 * an empty ''check_name''. A script that is not offered has
	 * no row, so ''is_automatic'' is not stored for it.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var row = new Argus.Shared.SQT.MonitorResolution();
	 * row.check_name = "check_apt";
	 * row.script_id = 4;
	 * row.is_automatic = true;
	 * }}}
	 */
	public class MonitorResolution : GLib.Object, SQ.Interface, OLLMrpc.Bin.Serializable
	{
		public int64 id { get; set; default = 0; }

		/**
		 * ID of the machine's check, or zero for a global row.
		 */
		public int64 check_id { get; set; default = 0; }

		/**
		 * Check name for a global row. Empty for a machine row.
		 */
		public string check_name { get; set; default = ""; }

		/**
		 * ''script.id'' of the offered resolution.
		 */
		public int64 script_id { get; set; default = 0; }

		/**
		 * True when this resolution runs as soon as the check fails.
		 *
		 * At most one live row for a check has this set.
		 */
		public bool is_automatic { get; set; default = false; }
		public int added_dt { get; set; default = 0; }
		public int updated_dt { get; set; default = 0; }
		public int deleted_dt { get; set; default = 0; }

		/**
		 * Register the wire name ''Argus.MonitorResolution''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.MonitorResolution", typeof(MonitorResolution));
		}

		/**
		 * Select rows from ''monitor_resolution''.
		 *
		 * @param db server database
		 * @return the row query
		 */
		public static SQ.Query<MonitorResolution> query(SQ.Database db)
		{
			return new SQ.Query<MonitorResolution>(db, "monitor_resolution");
		}

		/**
		 * Create ''monitor_resolution'' and its indexes.
		 *
		 * The unique indexes follow the audit columns, because
		 * they ignore deleted rows.
		 *
		 * @param db server database
		 */
		public static void init_db(SQ.Database db)
		{
			db.exec("""
				CREATE TABLE IF NOT EXISTS monitor_resolution (
					id           INTEGER PRIMARY KEY AUTOINCREMENT,
					check_id     INT64 NOT NULL DEFAULT 0,
					check_name   TEXT NOT NULL DEFAULT '',
					script_id    INT64 NOT NULL CHECK (script_id > 0),
					is_automatic INTEGER NOT NULL DEFAULT 0 CHECK (is_automatic IN (0, 1)),
					CHECK ((check_id = 0 AND check_name <> '') OR (check_id > 0 AND check_name = ''))
				);
				""");
			Argus.Shared.init_db_audit(db, "monitor_resolution");
			db.exec("""
				CREATE UNIQUE INDEX IF NOT EXISTS monitor_resolution_default
					ON monitor_resolution(check_name, script_id)
					WHERE check_id = 0 AND deleted_dt = 0;
				CREATE UNIQUE INDEX IF NOT EXISTS monitor_resolution_check
					ON monitor_resolution(check_id, script_id)
					WHERE check_id > 0 AND deleted_dt = 0;
				CREATE UNIQUE INDEX IF NOT EXISTS monitor_resolution_auto
					ON monitor_resolution(check_name)
					WHERE check_id = 0 AND is_automatic = 1 AND deleted_dt = 0;
				CREATE UNIQUE INDEX IF NOT EXISTS monitor_resolution_auto_check
					ON monitor_resolution(check_id)
					WHERE check_id > 0 AND is_automatic = 1 AND deleted_dt = 0;
				""");
		}
	}
}
