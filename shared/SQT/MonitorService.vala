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
	 * One scheduled check assigned to a machine or monitoring group.
	 *
	 * The check name refers to the local daemon's configured command.
	 * The machine reports its latest result as a {@link MonitorState}.
	 */
	public class MonitorService : GLib.Object, SQ.Interface
	{
		public int64 id { get; set; default = 0; }

		/**
		 * Assigned machine, or zero when the SQL column is NULL.
		 */
		public int64 agent_id { get; set; default = 0; }

		/**
		 * Assigned group, or zero when the SQL column is NULL.
		 */
		public int64 agent_group_id { get; set; default = 0; }

		public string check_name { get; set; default = ""; }
		public string service_description { get; set; default = ""; }
		public int64 check_interval_sec { get; set; default = 300; }
		public int64 timeout_sec { get; set; default = 10; }
		public int64 retry_interval_sec { get; set; default = 60; }
		public int64 max_check_attempts { get; set; default = 3; }
		public int anchor_dow { get; set; default = -1; }
		public int anchor_min { get; set; default = -1; }
		public bool enabled { get; set; default = true; }
		public int added_dt { get; set; default = 0; }
		public int updated_dt { get; set; default = 0; }
		public int deleted_dt { get; set; default = 0; }

		/**
		 * Select rows from ''monitor_service''.
		 *
		 * A write must bind SQL NULL for the unassigned target.
		 *
		 * @param db server monitoring database
		 * @return the row query
		 */
		public static SQ.Query<MonitorService> query(SQ.Database db)
		{
			return new SQ.Query<MonitorService>(db, "monitor_service");
		}

		/**
		 * Create ''monitor_service'' and its assignment indexes.
		 *
		 * @param db server monitoring database with ''monitor_group''
		 * @throws GLib.Error if table or index creation fails
		 */
		public static void init_db(SQ.Database db) throws GLib.Error
		{
			var errmsg = "";
			var ddl = @"
				CREATE TABLE IF NOT EXISTS monitor_service (
					id                    INTEGER PRIMARY KEY AUTOINCREMENT,
					agent_id              INTEGER CHECK (agent_id > 0),
					agent_group_id        INTEGER REFERENCES monitor_group(id) ON DELETE CASCADE,
					check_name            TEXT NOT NULL CHECK (check_name <> ''),
					service_description   TEXT NOT NULL DEFAULT '',
					check_interval_sec    INTEGER NOT NULL DEFAULT 300 CHECK (check_interval_sec > 0),
					timeout_sec           INTEGER NOT NULL DEFAULT 10 CHECK (timeout_sec BETWEEN 1 AND 4294967295),
					retry_interval_sec    INTEGER NOT NULL DEFAULT 60 CHECK (retry_interval_sec > 0),
					max_check_attempts    INTEGER NOT NULL DEFAULT 3 CHECK (max_check_attempts > 0),
					anchor_dow            INTEGER NOT NULL DEFAULT -1 CHECK (anchor_dow BETWEEN -1 AND 6),
					anchor_min            INTEGER NOT NULL DEFAULT -1 CHECK (anchor_min BETWEEN -1 AND 1439),
					enabled               INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0, 1)),
					CHECK ((agent_id IS NULL) <> (agent_group_id IS NULL)),
					CHECK (anchor_dow = -1 OR anchor_min >= 0)
				);

				CREATE UNIQUE INDEX IF NOT EXISTS monitor_service_agent_check
					ON monitor_service(agent_id, check_name) WHERE agent_id IS NOT NULL;
				CREATE UNIQUE INDEX IF NOT EXISTS monitor_service_group_check
					ON monitor_service(agent_group_id, check_name) WHERE agent_group_id IS NOT NULL;
				";
			if (db.db.exec(ddl, null, out errmsg) != Sqlite.OK) {
				throw new GLib.IOError.FAILED("Could not create monitor_service or its indexes: %s", errmsg);
			}
			Argus.Shared.init_db_audit(db, "monitor_service");
		}
	}
}
