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
	public class MonitorState : GLib.Object, SQ.Interface, OLLMrpc.Bin.Serializable
	{
		public int64 id { get; set; default = 0; }

		/**
		 * Agent audit ID sent over RPC. It is not a database column.
		 */
		public int64 check_id { get; set; default = 0; }
		public int64 agent_id { get; set; default = 0; }
		public int64 service_id { get; set; default = 0; }

		/**
		 * Latest {@link Monitoring.CheckStatus} as an integer.
		 * The server validates it before storing the report.
		 */
		public int current_state { get; set; default = -1; }

		/**
		 * Controller-only severity, or CHECKING while awaiting a result.
		 */
		public Monitoring.CheckStatus display_status {
			get; set; default = Monitoring.CheckStatus.UNCHECKED;
		}

		/**
		 * Tooltip for the value shown by the Status renderer.
		 */
		public string tooltip_display_status {
			get { return this.display_status.label(); }
		}

		/**
		 * Last confirmed {@link Monitoring.CheckStatus} as an integer,
		 * or -1 before confirmation.
		 */
		public int hard_state { get; set; default = -1; }

		public int64 attempt { get; set; default = 0; }
		public int64 last_report_seq { get; set; default = 0; }
		public int64 observed_ts { get; set; default = 0; }
		public int64 received_ts { get; set; default = 0; }
		public int64 last_state_change_ts { get; set; default = 0; }
		public int64 last_hard_change_ts { get; set; default = 0; }

		/**
		 * First reported non-OK result of the current issue, in seconds.
		 */
		public int64 issue_since_ts { get; set; default = 0; }

		/**
		 * Resolution task for the latest problem, kept after the
		 * check returns to OK. Zero when none has been started.
		 */
		public int64 task_id { get; set; default = 0; }

		public int64 execution_time_ms { get; set; default = 0; }
		public string plugin_output { get; set; default = ""; }
		public string last_perfdata { get; set; default = ""; }
		public int added_dt { get; set; default = 0; }
		public int updated_dt { get; set; default = 0; }
		public int deleted_dt { get; set; default = 0; }

		/**
		 * Daemon of the peer that will read this object.
		 *
		 * Set from the controller hello version before a list
		 * reply or notification. Not stored, and omitted on the wire.
		 */
		public OLLMrpc.Daemon peer { get; set; default = new OLLMrpc.Daemon(); }

		// Joined columns for the controller list, not stored on monitor_state.
		/**
		 * Machine facts from ''system_info''. On the wire from **0.1.158**;
		 * see {@link bin_write_prop}.
		 */
		public string view_computer_name { get; set; default = ""; }
		public int64 view_parent_id { get; set; default = 0; }
		public string view_host { get; set; default = ""; }
		public string view_hostname { get; set; default = ""; }
		public string view_requester { get; set; default = ""; }

		/**
		 * Display name only. Derived in the controller; never serialized.
		 */
		public string view_name {
			owned get {
				var name = this.view_computer_name;
				if (name == "") {
					name = this.view_hostname;
				}
				if (name == "") {
					name = this.view_requester;
				}
				if (name == "") {
					name = this.agent_id.to_string();
				}
				return name;
			}
		}

		/**
		 * Shipped hostname fallback string from SQL (`view-machine` before
		 * **0.1.158**). Not a wire name — storage for the setter only.
		 */
		private string view_machine_legacy { get; set; default = ""; }

		/**
		 * Machine column. **0.1.158+** formats from factual fields; older
		 * controllers use {@link view_machine_legacy} as today.
		 */
		public string view_machine {
			owned get {
				if (this.view_computer_name != "" || this.view_parent_id != 0 ||
					this.view_hostname != "" || this.view_requester != "") {
					if (this.view_parent_id != 0 && this.view_host != "") {
						return this.view_host + " · " + this.view_name;
					}
					return this.view_name;
				}
				return this.view_machine_legacy;
			}
			set {
				this.view_machine_legacy = value;
			}
		}
		public string view_check_name { get; set; default = ""; }
		public string view_service_description { get; set; default = ""; }

		/**
		 * Global timing for this check. Zero before the list fills them.
		 */
		public int64 view_interval { get; set; default = 0; }
		public int64 view_timeout { get; set; default = 0; }
		public int64 view_retry { get; set; default = 0; }
		public int64 view_attempts { get; set; default = 0; }

		/**
		 * True when this machine stores its own description or timing.
		 * A disable row that still has the column defaults is not one.
		 */
		public bool view_overriding { get; set; default = false; }
		public string view_override_description { get; set; default = ""; }
		public int64 view_override_interval { get; set; default = 0; }
		public int64 view_override_timeout { get; set; default = 0; }
		public int64 view_override_retry { get; set; default = 0; }
		public int64 view_override_attempts { get; set; default = 0; }

		/**
		 * True when the global default is on and this agent has no disable.
		 */
		public bool view_enabled { get; set; default = false; }

		/**
		 * True when the global default for this check name is on.
		 */
		public bool view_global_enabled { get; set; default = false; }

		/**
		 * True when this agent has a saved disable.
		 */
		public bool view_forced_off { get; set; default = false; }

		/**
		 * ''task_target.started'', or ''task.scheduled'' while the
		 * task has not started. Zero when {@link task_id} is unset.
		 */
		public int64 view_resolution_runtime { get; set; default = 0; }

		/**
		 * True when the latest check is OK and {@link task_id} is
		 * still set, so the UI can see that a task was run.
		 */
		public bool view_clean_last_check { get; set; default = false; }

		/**
		 * Prefer the description, with the check name as a fallback.
		 *
		 * A fallback that starts with ''check_'' drops that prefix.
		 */
		public string view_check_label {
			owned get {
				var description = this.view_service_description.strip();
				if (description != "") {
					return description;
				}
				if (this.view_check_name.has_prefix("check_")) {
					return this.view_check_name.substring(6);
				}
				return this.view_check_name;
			}
		}

		/**
		 * Tooltip for the latest NRPE status in the monitoring grid.
		 */
		public string tooltip_current_state {
			get {
				return ((Monitoring.CheckStatus) this.current_state).label();
			}
		}

		/**
		 * First line of the reported output, without a line ending.
		 */
		public string view_status_output {
			owned get {
				var end = this.plugin_output.index_of_char('\n');
				return end < 0 ? this.plugin_output : this.plugin_output.substring(0, end).chomp();
			}
		}

		/**
		 * Start timestamp used by the Duration column.
		 */
		public int64 view_issue_since_ts {
			get {
				if (this.issue_since_ts > 0) {
					return this.issue_since_ts;
				}
				return this.last_state_change_ts > 0 ? this.last_state_change_ts : this.last_hard_change_ts;
			}
		}

		/**
		 * Duration column text from {@link view_issue_since_ts}.
		 *
		 * Empty when that stamp is unset. Same units as the
		 * monitoring Duration renderer.
		 */
		public string view_elapsed {
			owned get {
				if (this.view_issue_since_ts < 1) {
					return "";
				}
				var diff = new GLib.DateTime.now_local().to_unix() - this.view_issue_since_ts;
				if (diff < 0) {
					diff = 0;
				}
				if (diff < 60) {
					return diff.to_string() + "s";
				}
				if (diff < 3600) {
					return (diff / 60).to_string() + "m";
				}
				if (diff < 86400) {
					var hours = (diff / 3600).to_string() + "h";
					var rem_mins = (diff % 3600) / 60;
					if (rem_mins > 0) {
						return hours + " " + rem_mins.to_string() + "m";
					}
					return hours;
				}
				var days = (diff / 86400).to_string() + "d";
				var rem_hours = (diff % 86400) / 3600;
				if (rem_hours > 0) {
					return days + " " + rem_hours.to_string() + "h";
				}
				return days;
			}
		}

		/**
		 * Dashboard issue line.
		 *
		 * Machine, check label, elapsed in brackets when set,
		 * then the first output line.
		 */
		public string view_issue_line {
			owned get {
				var line = this.view_machine + " · " + this.view_check_label;
				if (this.view_elapsed != "") {
					line = line + " (" + this.view_elapsed + ")";
				}
				if (this.view_status_output != "") {
					line = line + " " + this.view_status_output;
				}
				return line;
			}
		}

		/**
		 * Timestamp used by the Last Report column.
		 */
		public int64 view_received_ts {
			get { return this.received_ts; }
		}

		/**
		 * Keep the agent report unchanged and derive grid labels locally.
		 *
		 * Controllers at 0.1.158 or newer receive factual machine fields.
		 * Older controllers still receive ''view-machine''.
		 *
		 * @param ctx active binary RPC stream
		 * @param prop property to serialize
		 * @throws GLib.Error if writing the property fails
		 */
		public override void bin_write_prop(OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			if ((prop.flags & GLib.ParamFlags.WRITABLE) == 0) {
				return;
			}
			// Agent ''report'' rows: joined list fields never leave the server.
			if ((prop.name.has_prefix("view") || prop.name == "issue-since-ts") &&
				this.view_check_name == "") {
				return;
			}
			switch (prop.name) {
				case "display-status":
				case "view-name":
				case "peer":
					return;

				case "view-machine":
					if (this.peer.compare("0.1.158", 3) >= 0) {
						return;
					}
					var val = GLib.Value(GLib.Type.STRING);
					val.set_string(this.view_machine_legacy);
					ctx.write_tag(prop.name);
					OLLMrpc.Bin.StreamValue.write(ctx, val);
					return;

				case "view-computer-name":
				case "view-parent-id":
				case "view-host":
				case "view-hostname":
				case "view-requester":
					if (this.peer.compare("0.1.158", 3) < 0) {
						return;
					}
					break;

				default:
					break;
			}
			this.bin_default_write_prop(ctx, prop);
		}

		/**
		 * Register the wire name for a monitoring result.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.MonitorState", typeof(MonitorState));
		}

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
		 */
		public static void init_db(SQ.Database db)
		{
			db.exec("""
				CREATE TABLE IF NOT EXISTS monitor_state (
					id                   INTEGER PRIMARY KEY AUTOINCREMENT,
					agent_id             INT64 NOT NULL CHECK (agent_id > 0),
					service_id           INT64 NOT NULL REFERENCES monitor_service(id) ON DELETE CASCADE,
					current_state        INTEGER NOT NULL DEFAULT -1 CHECK (current_state BETWEEN -1 AND 3),
					hard_state           INTEGER NOT NULL DEFAULT -1 CHECK (hard_state BETWEEN -1 AND 3),
					attempt              INT64 NOT NULL DEFAULT 0,
					last_report_seq      INT64 NOT NULL DEFAULT 0,
					observed_ts          INT64 NOT NULL DEFAULT 0,
					received_ts          INT64 NOT NULL DEFAULT 0,
					last_state_change_ts INT64 NOT NULL DEFAULT 0,
					last_hard_change_ts  INT64 NOT NULL DEFAULT 0,
					issue_since_ts       INT64 NOT NULL DEFAULT 0,
					task_id              INT64 NOT NULL DEFAULT 0,
					execution_time_ms    INT64 NOT NULL DEFAULT 0,
					plugin_output        TEXT NOT NULL DEFAULT '',
					last_perfdata        TEXT NOT NULL DEFAULT '',
					UNIQUE (agent_id, service_id)
				);

				CREATE INDEX IF NOT EXISTS monitor_state_problem
					ON monitor_state(hard_state) WHERE hard_state > 0;
				CREATE INDEX IF NOT EXISTS monitor_state_current_problem
					ON monitor_state(current_state) WHERE current_state > 0;
				""");
			Argus.Shared.init_db_audit(db, "monitor_state");
			var has_issue_since = false;
			var has_task = false;
			foreach (var column in new SQ.Schema(db).load("monitor_state")) {
				if (column.name == "issue_since_ts") {
					has_issue_since = true;
				}
				if (column.name == "task_id") {
					has_task = true;
				}
			}
			if (!has_issue_since) {
				db.exec("ALTER TABLE monitor_state ADD COLUMN issue_since_ts INT64 NOT NULL DEFAULT 0;");
			}
			if (!has_task) {
				db.exec("ALTER TABLE monitor_state ADD COLUMN task_id INT64 NOT NULL DEFAULT 0;");
			}
			if (!has_issue_since || !has_task) {
				db.schema_cache.unset("monitor_state");
			}
		}
	}
}
