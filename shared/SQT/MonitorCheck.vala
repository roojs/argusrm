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
	 * One available check name reported by an enrolled machine.
	 *
	 * The check's command and arguments stay on the agent.
	 */
	public class MonitorCheck : GLib.Object, SQ.Interface
	{
		public int64 id { get; set; default = 0; }
		public int64 agent_id { get; set; default = 0; }
		public string check_name { get; set; default = ""; }
		public int added_dt { get; set; default = 0; }
		public int updated_dt { get; set; default = 0; }
		public int deleted_dt { get; set; default = 0; }

		/**
		 * Select rows from ''monitor_check''.
		 *
		 * @param db server monitoring database
		 * @return the row query
		 */
		public static SQ.Query<MonitorCheck> query(SQ.Database db)
		{
			return new SQ.Query<MonitorCheck>(db, "monitor_check");
		}

		/**
		 * Create ''monitor_check'' if absent.
		 *
		 * @param db server monitoring database
		 */
		public static void init_db(SQ.Database db)
		{
			db.exec("""
				CREATE TABLE IF NOT EXISTS monitor_check (
					id         INTEGER PRIMARY KEY AUTOINCREMENT,
					agent_id   INT64 NOT NULL CHECK (agent_id > 0),
					check_name TEXT NOT NULL CHECK (check_name <> ''),
					UNIQUE (agent_id, check_name)
				);
				""");
			Argus.Shared.init_db_audit(db, "monitor_check");
		}
	}
}
