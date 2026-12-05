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
	 * One enrolled agent in a {@link MonitorGroup}.
	 *
	 * A membership is identified by its group and agent IDs.
	 */
	public class MonitorGroupMember : GLib.Object, SQ.Interface
	{
		public int64 group_id { get; set; default = 0; }
		public int64 agent_id { get; set; default = 0; }
		public int added_dt { get; set; default = 0; }
		public int updated_dt { get; set; default = 0; }
		public int deleted_dt { get; set; default = 0; }

		/**
		 * Select rows from ''monitor_group_member''.
		 *
		 * @param db server monitoring database
		 * @return the row query
		 */
		public static SQ.Query<MonitorGroupMember> query(SQ.Database db)
		{
			return new SQ.Query<MonitorGroupMember>(db, "monitor_group_member");
		}

		/**
		 * Create ''monitor_group_member'' after {@link MonitorGroup}.
		 *
		 * @param db server monitoring database
		 * @throws GLib.Error if table creation fails
		 */
		public static void init_db(SQ.Database db) throws GLib.Error
		{
			var errmsg = "";
			var ddl = @"
				CREATE TABLE IF NOT EXISTS monitor_group_member (
					group_id INTEGER NOT NULL REFERENCES monitor_group(id) ON DELETE CASCADE,
					agent_id INTEGER NOT NULL CHECK (agent_id > 0),
					PRIMARY KEY (group_id, agent_id)
				) WITHOUT ROWID;
				";
			if (db.db.exec(ddl, null, out errmsg) != Sqlite.OK) {
				throw new GLib.IOError.FAILED("Could not create monitor_group_member: %s", errmsg);
			}
			Argus.Shared.init_db_audit(db, "monitor_group_member");
		}
	}
}
