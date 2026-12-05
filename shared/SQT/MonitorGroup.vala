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
	 * Named group of machines that share monitoring services.
	 *
	 * Each {@link MonitorGroupMember} attaches an enrolled agent to the
	 * group.
	 */
	public class MonitorGroup : GLib.Object, SQ.Interface
	{
		public int64 id { get; set; default = 0; }
		public string name { get; set; default = ""; }
		public string alias { get; set; default = ""; }
		public int added_dt { get; set; default = 0; }
		public int updated_dt { get; set; default = 0; }
		public int deleted_dt { get; set; default = 0; }

		/**
		 * Select rows from ''monitor_group''.
		 *
		 * @param db server monitoring database
		 * @return the row query
		 */
		public static SQ.Query<MonitorGroup> query(SQ.Database db)
		{
			return new SQ.Query<MonitorGroup>(db, "monitor_group");
		}

		/**
		 * Create ''monitor_group'' if absent.
		 *
		 * @param db server monitoring database
		 * @throws GLib.Error if table creation fails
		 */
		public static void init_db(SQ.Database db) throws GLib.Error
		{
			var errmsg = "";
			var ddl = @"
				CREATE TABLE IF NOT EXISTS monitor_group (
					id    INTEGER PRIMARY KEY,
					name  TEXT NOT NULL UNIQUE,
					alias TEXT NOT NULL DEFAULT ''
				);
				";
			if (db.db.exec(ddl, null, out errmsg) != Sqlite.OK) {
				throw new GLib.IOError.FAILED("Could not create monitor_group: %s", errmsg);
			}
			Argus.Shared.init_db_audit(db, "monitor_group");
		}
	}
}
