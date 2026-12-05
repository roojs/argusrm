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
	 * Latest reported result for a machine and {@link MonitorService}.
	 *
	 * Each report updates the same row. This is not a history of runs.
	 */
	public class MonitorState : GLib.Object, SQ.Interface
	{
		public int64 agent_id { get; set; default = 0; }
		public int64 service_id { get; set; default = 0; }

		/**
		 * Latest check status, or -1 before the first result.
		 */
		public int current_state { get; set; default = -1; }

		/**
		 * Last confirmed status, or -1 before confirmation.
		 */
		public int hard_state { get; set; default = -1; }

		public int64 attempt { get; set; default = 0; }
		public int64 last_report_seq { get; set; default = 0; }
		public int64 observed_ts { get; set; default = 0; }
		public int64 received_ts { get; set; default = 0; }
		public int64 last_state_change_ts { get; set; default = 0; }
		public int64 last_hard_change_ts { get; set; default = 0; }
		public int64 execution_time_ms { get; set; default = 0; }
		public string plugin_output { get; set; default = ""; }
		public string last_perfdata { get; set; default = ""; }
		public int added_dt { get; set; default = 0; }
		public int updated_dt { get; set; default = 0; }
		public int deleted_dt { get; set; default = 0; }

		/**
		 * Select rows from ''monitor_state''.
		 *
		 * @param db server monitoring database
		 * @return the row query
		 */
		public static SQ.Query<MonitorState> query(SQ.Database db)
		{
			return new SQ.Query<MonitorState>(db, "monitor_state");
		}

		/**
		 * Create ''monitor_state'' and its problem index.
		 *
		 * @param db server monitoring database with ''monitor_service''
		 * @throws GLib.Error if table or index creation fails
		 */
		public static void init_db(SQ.Database db) throws GLib.Error
		{
			var errmsg = "";
			var ddl = @"
				CREATE TABLE IF NOT EXISTS monitor_state (
					agent_id             INTEGER NOT NULL CHECK (agent_id > 0),
					service_id           INTEGER NOT NULL REFERENCES monitor_service(id) ON DELETE CASCADE,
					current_state        INTEGER NOT NULL DEFAULT -1 CHECK (current_state BETWEEN -1 AND 3),
					hard_state           INTEGER NOT NULL DEFAULT -1 CHECK (hard_state BETWEEN -1 AND 3),
					attempt              INTEGER NOT NULL DEFAULT 0,
					last_report_seq      INTEGER NOT NULL DEFAULT 0,
					observed_ts          INTEGER NOT NULL DEFAULT 0,
					received_ts          INTEGER NOT NULL DEFAULT 0,
					last_state_change_ts INTEGER NOT NULL DEFAULT 0,
					last_hard_change_ts  INTEGER NOT NULL DEFAULT 0,
					execution_time_ms    INTEGER NOT NULL DEFAULT 0,
					plugin_output        TEXT NOT NULL DEFAULT '',
					last_perfdata        TEXT NOT NULL DEFAULT '',
					PRIMARY KEY (agent_id, service_id)
				) WITHOUT ROWID;

				CREATE INDEX IF NOT EXISTS monitor_state_problem
					ON monitor_state(hard_state) WHERE hard_state > 0;
				";
			if (db.db.exec(ddl, null, out errmsg) != Sqlite.OK) {
				throw new GLib.IOError.FAILED("Could not create monitor_state or its index: %s", errmsg);
			}
			Argus.Shared.init_db_audit(db, "monitor_state");
		}
	}
}
