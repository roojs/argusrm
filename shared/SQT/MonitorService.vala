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
	 * Settings for a named check or for one machine's check.
	 *
	 * Defaults are saved by name. A machine can override them with a row
	 * that points to its {@link MonitorCheck}.
	 */
	public class MonitorService : GLib.Object, SQ.Interface, OLLMrpc.Bin.Serializable
	{
		public int64 id { get; set; default = 0; }

		/**
		 * ID of the machine's check, or zero for defaults.
		 */
		public int64 check_id { get; set; default = 0; }

		/**
		 * Zero until group settings are supported.
		 */
		public int64 agent_group_id { get; set; default = 0; }

		/**
		 * Check name for defaults. Empty for a machine override.
		 */
		public string check_name { get; set; default = ""; }
		public string service_description { get; set; default = ""; }
		public int64 check_interval_sec { get; set; default = 300; }
		public int64 timeout_sec { get; set; default = 10; }
		public int64 retry_interval_sec { get; set; default = 60; }
		public int64 max_check_attempts { get; set; default = 3; }
		public int anchor_dow { get; set; default = -1; }
		public int anchor_min { get; set; default = -1; }
		/**
		 * Global rows use zero or one. A machine disable is stored as
		 * minus one. Following the defaults needs no machine row.
		 */
		public int enabled { get; set; default = 0; }
		public int added_dt { get; set; default = 0; }
		public int updated_dt { get; set; default = 0; }
		public int deleted_dt { get; set; default = 0; }

		// Agent runtime state, not database columns or wire properties.
		public int64 finished_at = 0;
		public int64 due_at = 0;
		public int64 attempt = 0;
		public int current_state = -1;
		public int hard_state = -1;
		public string summary = "";
		public string perfdata = "";

		/**
		 * Register the wire name ''Argus.MonitorService''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.MonitorService", typeof(MonitorService));
		}

		/**
		 * Select rows from ''monitor_service''.
		 *
		 * @param db server monitoring database
		 * @return the row query
		 */
		public static SQ.Query<MonitorService> query(SQ.Database db)
		{
			return new SQ.Query<MonitorService>(db, "monitor_service");
		}

		/**
		 * Create ''monitor_service'' and its indexes.
		 *
		 * @param db server monitoring database
		 */
		public static void init_db(SQ.Database db)
		{
			db.exec("""
				CREATE TABLE IF NOT EXISTS monitor_service (
					id                    INTEGER PRIMARY KEY AUTOINCREMENT,
					check_id              INT64 NOT NULL DEFAULT 0,
					agent_group_id        INT64 NOT NULL DEFAULT 0 CHECK (agent_group_id = 0),
					check_name            TEXT NOT NULL DEFAULT '',
					service_description   TEXT NOT NULL DEFAULT '',
					check_interval_sec    INT64 NOT NULL DEFAULT 300 CHECK (check_interval_sec > 0),
					timeout_sec           INT64 NOT NULL DEFAULT 10 CHECK (timeout_sec BETWEEN 1 AND 4294967295),
					retry_interval_sec    INT64 NOT NULL DEFAULT 60 CHECK (retry_interval_sec > 0),
					max_check_attempts    INT64 NOT NULL DEFAULT 3 CHECK (max_check_attempts > 0),
					anchor_dow            INTEGER NOT NULL DEFAULT -1 CHECK (anchor_dow BETWEEN -1 AND 6),
					anchor_min            INTEGER NOT NULL DEFAULT -1 CHECK (anchor_min BETWEEN -1 AND 1439),
					enabled               INTEGER NOT NULL DEFAULT 0
						CHECK (enabled BETWEEN -1 AND 1 AND (check_id > 0 OR enabled >= 0)),
					CHECK ((check_id = 0 AND check_name <> '') OR (check_id > 0 AND check_name = '')),
					CHECK (anchor_dow = -1 OR anchor_min >= 0)
				);
				CREATE UNIQUE INDEX IF NOT EXISTS monitor_service_default
					ON monitor_service(check_name) WHERE check_id = 0;
				CREATE UNIQUE INDEX IF NOT EXISTS monitor_service_check
					ON monitor_service(check_id) WHERE check_id > 0;
				""");
			Argus.Shared.init_db_audit(db, "monitor_service");
		}
	}
}
