# Fetch and run the monitoring schedule on the agent

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Focus Phase 4A on running the schedule and applying service changes.
- 🔷 Pull the schedule when the agent starts. Check for changes on reconnect.
- 🔷 Use the same schedule pull and refresh on every platform. Windows has no checks to schedule initially.
- 🔷 When the server saves a configuration change, notify the agents to pull changes by modification and deletion date.
- 🔷 Send an agent only changes that affect its checks. The reply can be empty.
- 🔷 Save the timestamp after the initial pull and each update. Send it with the next refresh request.
- 🔷 Adjust the running schedule from the data returned.
- 🔷 Keep a reference and next check time for each service. Sort by next check time and wait only until the first one is due.
- 🔷 Leave reporting and how to show a disconnected agent as a service failure to Phase 4.5.

### Success scenario

- A Linux agent fetches its schedule at startup and runs an enabled check through its local NRPE daemon.
- A Windows agent uses the same RPC and receives an empty schedule until Windows checks are supported.
- Saving a new interval changes that check's next run without restarting the agent or resetting its other timers.
- Disabling a check stops future runs. Restoring **Use Default** schedules it again if it is enabled globally.
- An update for another machine can return no changes and leave the schedule alone.
- When two checks are due, the agent runs them one at a time in due-time order. With no check due, it waits without polling.
- The agent applies the service's timeout and retries and keeps the latest status locally.
- If the connection drops, the agent keeps running its last schedule. Reconnecting fetches the latest settings.

### Current behavior

- The desktop controller can save monitoring settings. Agents do not yet run those settings on a schedule.

### Codebase observed behavior

- [`agent/Connection.vala`](../../agent/Connection.vala) sends the Linux agent's check inventory when it connects. It does not fetch a schedule.
- [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) runs one named check asynchronously against NRPE.
- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) marks checks missing from the audit with `deleted_dt`.
- [`server/SQT/MonitorService.vala`](../../server/SQT/MonitorService.vala) saves the global defaults and per-machine disables. It does not notify agents of those changes.
  - Restoring **Use Default** deletes the override row outright, so that row cannot provide a `deleted_dt` for a later refresh.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ 1. Pull the initial schedule

- Applied in [`agent/Connection.vala`](../../agent/Connection.vala) and [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala). See [`MonitorCheck.schedule`](../rpc-commands.md#monitorcheckschedule).

#### ✔️ 2. Notify agents and pull changes

- Applied in [`server/SQT/MonitorService.vala`](../../server/SQT/MonitorService.vala) and [`agent/Application.vala`](../../agent/Application.vala). See [`agent.monitor_refresh`](../rpc-commands.md#agentmonitor_refresh).

#### 3. Scheduling

- Keep a list with one entry per check. Each entry holds its service settings, last result, retry count, and next due time.
  - Use the agent's monotonic clock for due times. The server timestamp is only for pulling changes.
- Sort the list by next due time after a check finishes or the schedule changes. Look at the first entry.
  - If it is due, run it asynchronously through NRPE. Run only one check at a time.
  - If it is not due, set one timer to wake at its due time. With an empty list, set no timer.
  - When a check finishes, record its result and set its next due time from completion. Use the retry interval while retrying and the normal interval otherwise.
- Apply service changes to the list.
  - Add newly enabled checks as due now. Remove disabled or deleted checks so they do not run again.
  - Recalculate the next due time when timing changes. Leave unchanged entries alone, including ones received again at the timestamp boundary.
  - Replace any waiting timer if the earliest due time changes. If a check is running, pick the next one after it finishes.
  - A check that finishes after its entry was removed must not put itself back on the schedule.
- Keep using the last schedule while disconnected.

##### `agent/Monitoring/Schedule.vala` — keep and run the due list

###### Add — new file in `Argus.Agent.Monitoring`

```vala
namespace Argus.Agent.Monitoring
{
	/**
	 * Run one downloaded check at a time through the local NRPE client.
	 *
	 * Apply the rows from the server with {@link apply}. The schedule
	 * keeps running without the management connection.
	 */
	internal class Schedule : GLib.Object
	{
		internal class Entry : GLib.Object
		{
			internal Argus.Shared.SQT.MonitorService settings {
				get; set; default = new Argus.Shared.SQT.MonitorService();
			}
			internal int64 finished_at = 0;
			internal int64 attempt = 0;
			internal int current_state = -1;
			internal int hard_state = -1;
			internal string summary = "";
			internal string perfdata = "";

			internal int64 due_at {
				get {
					if (this.finished_at == 0) {
						return 0;
					}
					var interval = this.settings.check_interval_sec;
					if (this.current_state != this.hard_state) {
						interval = this.settings.retry_interval_sec;
					}
					return this.finished_at + int64.min(interval,
						(int64.MAX - this.finished_at) / GLib.TimeSpan.SECOND) * GLib.TimeSpan.SECOND;
				}
			}
		}

		private Gee.HashMap<string, Entry> entries { get; set; default = new Gee.HashMap<string, Entry>(); }
		private uint wake_id = 0;
		private bool running = false;

		/**
		 * Apply the changed rows from a schedule reply.
		 *
		 * @param rows enabled settings and explicit removals
		 */
		internal void apply(Gee.ArrayList<Argus.Shared.SQT.MonitorService> rows)
		{
			var changed = false;
			foreach (var row in rows) {
				if (row.enabled == 0) {
					changed = this.entries.unset(row.check_name) || changed;
					continue;
				}
				if (!this.entries.has_key(row.check_name) ||
						this.entries.get(row.check_name).settings.check_id != row.check_id) {
					this.entries.set(row.check_name, new Entry() {
						settings = row
					});
					changed = true;
					continue;
				}
				var entry = this.entries.get(row.check_name);
				if (entry.settings.check_interval_sec == row.check_interval_sec &&
						entry.settings.retry_interval_sec == row.retry_interval_sec &&
						entry.settings.timeout_sec == row.timeout_sec &&
						entry.settings.max_check_attempts == row.max_check_attempts) {
					continue;
				}
				entry.settings = row;
				changed = true;
			}
			if (changed) {
				this.arm();
			}
		}

		/**
		 * Stop scheduling checks after registration is stood down.
		 */
		internal void clear()
		{
			this.entries.clear();
			this.arm();
		}

		private void arm()
		{
			if (this.wake_id != 0) {
				GLib.Source.remove(this.wake_id);
				this.wake_id = 0;
			}
			if (this.running || this.entries.size == 0) {
				return;
			}
			var due = new Gee.ArrayList<Entry>();
			due.add_all(this.entries.values);
			due.sort((a, b) => {
				if (a.due_at < b.due_at) {
					return -1;
				}
				return a.due_at == b.due_at ? 0 : 1;
			});
			var entry = due.get(0);
			var wake = new GLib.TimeoutSource(0);
			wake.set_ready_time(entry.due_at);
			wake.set_callback(() => {
				this.wake_id = 0;
				this.running = true;
				this.run.begin(entry);
				return GLib.Source.REMOVE;
			});
			this.wake_id = wake.attach(null);
		}

		private async void run(Entry entry)
		{
			// avoid async vala ctor bug
			var client = new Client();
			client.timeout_sec = (uint) entry.settings.timeout_sec;
			var status = 3;
			var failure = "";
			try {
				status = yield client.run(entry.settings.check_name);
			} catch (GLib.Error e) {
				failure = e.message;
			}
			this.running = false;
			if (this.entries.get(entry.settings.check_name) != entry) {
				this.arm();
				return;
			}
			var attempt = (int64) 1;
			if (status == entry.current_state && status != entry.hard_state) {
				attempt = entry.attempt + 1;
			}
			entry.current_state = status;
			entry.attempt = attempt;
			if (status == 0 || attempt >= entry.settings.max_check_attempts) {
				entry.hard_state = status;
			}
			entry.summary = failure != "" ? failure : client.summary;
			entry.perfdata = client.perfdata;
			entry.finished_at = GLib.get_monotonic_time();
			this.arm();
		}
	}
}
```

##### `agent/Connection.vala` — hand schedule replies to `Monitoring.Schedule`

###### Remove — the `monitor_schedule` map declaration

```vala
		internal Gee.HashMap<string, Argus.Shared.SQT.MonitorService> monitor_schedule {
			get; private set; default = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
		}
```

###### Replace with — keep one schedule for the lifetime of the connection manager

```vala
		internal Monitoring.Schedule monitor_schedule { get; private set; default = new Monitoring.Schedule(); }
```

###### Remove — the row loop inside the `retval` check in `pull_schedule()`

```vala
				foreach (var row in (Gee.ArrayList<Argus.Shared.SQT.MonitorService>)
						response.retval.get_object()) {
					if (row.enabled == 0) {
						this.monitor_schedule.unset(row.check_name);
						continue;
					}
					this.monitor_schedule.set(row.check_name, row);
				}
```

###### Replace with — apply the complete batch before saving the cutoff

```vala
				this.monitor_schedule.apply(
					(Gee.ArrayList<Argus.Shared.SQT.MonitorService>) response.retval.get_object());
```

###### Add — first in `stand_down()`, clear the schedule when intentionally stopping the connection manager

```vala
			this.monitor_schedule.clear();
			this.schedule_cutoff = 0;
```

###### Add — first in `enter_dead()`, clear the schedule when the connection manager stops permanently

```vala
			this.monitor_schedule.clear();
			this.schedule_cutoff = 0;
```

##### `agent/meson.build` and `docs/meson.build` — include the runner

- `Monitoring.Client` uses GIO on all platforms. Windows has no audit rows initially, so there is no timer or NRPE traffic there.

###### Remove — from the Linux-only desktop source list in `agent/meson.build`

```meson
		'Monitoring/Client.vala',
```

###### Add — after `Connection.vala` in the common source list in `agent/meson.build`

```meson
	'Monitoring/Client.vala',
	'Monitoring/Schedule.vala',
```

###### Add — after `Monitoring/Client.vala` for `argusrm-agent` in `agent/meson.build`

```meson
				'Monitoring/Schedule.vala',
```

###### Add — after `../agent/Monitoring/Client.vala` in `docs/meson.build`

```meson
  '../agent/Monitoring/Schedule.vala',
```

#### 4. Result reporting (Phase 4.5)

- Send new problems, state changes, and recoveries. Do not send routine results when the state is unchanged.
- Track which checks still need to report. On reconnect, send only the latest state for each pending check.
  - Clear the pending state when the server replies `ok`. Leave a newer state pending if it changed while the reply was in flight.
- Keep history on the agent and only the latest state on the server. Retrying a report after a lost `ok` is not a new state change.
- Treat a disconnected agent as a service failure. How to show it alongside check failures is still open.

##### `agent/Monitoring/Schedule.vala` — report state changes from completed checks

###### Add — below `running`, signal a change in the observed or confirmed state

```vala
		/**
		 * A completed check changed its observed or confirmed state.
		 *
		 * @param entry the updated check entry
		 * @param elapsed_ms duration of the check in milliseconds
		 */
		internal signal void result_changed(Entry entry, int64 elapsed_ms);
```

###### Add — before `try` in `run()`, measure this run

```vala
			var started_at = GLib.get_monotonic_time();
```

###### Add — before `entry.current_state = status`, remember what the run changed

```vala
			var state_changed = status != entry.current_state;
			var previous_hard_state = entry.hard_state;
```

###### Add — after the last `this.arm()` in `run()`, emit only for a transition

```vala
			if (state_changed || previous_hard_state != entry.hard_state) {
				this.result_changed(entry, (entry.finished_at - started_at) / GLib.TimeSpan.MILLISECOND);
			}
```

##### `agent/Connection.vala` — keep only the latest pending result per check

- The pending list is in memory. Append state changes to local `monitor-results.log` independently of delivery.
- A new state replaces the pending snapshot for that check. The same snapshot keeps the same report sequence across retries.

###### Add — after `monitor_schedule`, store the pending snapshots

```vala
		private Gee.HashMap<string, Argus.Shared.SQT.MonitorState> monitor_reports {
			get; set; default = new Gee.HashMap<string, Argus.Shared.SQT.MonitorState>();
		}
		private int64 monitor_report_seq = 0;
```

###### Add — after assigning `this.app` in the constructor, record and queue each change

```vala
			this.monitor_schedule.result_changed.connect((entry, elapsed_ms) => {
				var observed = GLib.get_real_time();
				this.monitor_report_seq = int64.max(observed, this.monitor_report_seq + 1);
				var report = new Argus.Shared.SQT.MonitorState() {
					check_id = entry.settings.check_id,
					current_state = entry.current_state,
					hard_state = entry.hard_state,
					attempt = entry.attempt,
					last_report_seq = this.monitor_report_seq,
					observed_ts = observed / GLib.TimeSpan.SECOND,
					execution_time_ms = elapsed_ms,
					plugin_output = entry.summary.make_valid(),
					last_perfdata = entry.perfdata.make_valid()
				};
				this.monitor_reports.set(report.check_id.to_string(), report);

				var history = GLib.File.new_for_path(
					GLib.Path.build_filename(this.app.data_dir, "monitor-results.log"));
				var line = new GLib.Variant("(sxiiss)", entry.settings.check_name, report.observed_ts,
					report.current_state, report.hard_state, report.plugin_output, report.last_perfdata);
				try {
					var output = new GLib.DataOutputStream(history.append_to(GLib.FileCreateFlags.PRIVATE));
					output.put_string(line.print(false) + "\n");
					output.close();
				} catch (GLib.Error e) {
					GLib.warning("Could not save local monitoring history: %s", e.message);
				}
				this.send_monitor_reports();
			});
```

###### Add — after each `monitor_schedule.clear()` in `stand_down()` and `enter_dead()`, discard the old registration's pending reports

```vala
			this.monitor_reports.clear();
```

###### Add — after `pull_schedule()` in `enter_connected()`, resend the remaining reports

```vala
			this.send_monitor_reports();
```

###### Add — after `pull_schedule()`, send pending snapshots and remove only those acknowledged

```vala
		private void send_monitor_reports()
		{
			var opened = this.client();
			if (opened == null) {
				return;
			}
			foreach (var key in this.monitor_reports.keys.to_array()) {
				var report = this.monitor_reports.get(key);
				var response = (OLLMrpc.Response?) null;
				try {
					response = opened.call(new OLLMrpc.Request() {
						method = "MonitorCheck.report",
						args = OLLMrpc.args("o", report)
					});
				} catch (GLib.Error e) {
					GLib.warning("Could not send a monitoring result: %s", e.message);
					return;
				}
				if (response.error != null) {
					GLib.warning("Monitoring result was not saved: %s", response.error.message);
					continue;
				}
				if (response.msg == "ok" && this.monitor_reports.get(key) == report) {
					this.monitor_reports.unset(key);
				}
			}
		}
```

##### `shared/SQT/MonitorState.vala` — use the existing latest-state row on the wire and in the database

- `monitor_state` is not installed yet. Add `id` so the row works with the existing `SQ.Query.insert()` and `updateById()` methods. Keep `(agent_id, service_id)` unique.
- `check_id` is for the wire only. The server resolves it against the calling agent's audit.

###### Remove — the class declaration

```vala
	public class MonitorState : GLib.Object, SQ.Interface
```

###### Replace with — make the result row serializable

```vala
	public class MonitorState : GLib.Object, SQ.Interface, OLLMrpc.Bin.Serializable
```

###### Add — before `agent_id` in the class body, declare the row ID and wire check ID

```vala
		public int64 id { get; set; default = 0; }
		public int64 check_id { get; set; default = 0; }
```

###### Add — before `query()`, register the shared result row

```vala
		/**
		 * Register the wire name for a monitoring result.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.MonitorState", typeof(MonitorState));
		}
```

###### Remove — `init_db()` signature and opening DDL

```vala
		 * @throws GLib.Error if table or index creation fails
		 */
		public static void init_db(SQ.Database db) throws GLib.Error
		{
			var errmsg = "";
			var ddl = @"
				CREATE TABLE IF NOT EXISTS monitor_state (
```

###### Replace with — create the table through `SQ.Database` and give it an ID

```vala
		 */
		public static void init_db(SQ.Database db)
		{
			db.exec("""
				CREATE TABLE IF NOT EXISTS monitor_state (
					id                   INTEGER PRIMARY KEY AUTOINCREMENT,
```

###### Remove — the following numeric columns in `init_db()`

```vala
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
```

###### Replace with — use `INT64` for the properties `SQ.Query` must write at full width

```vala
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
					execution_time_ms    INT64 NOT NULL DEFAULT 0,
```

###### Remove — the composite primary key and the direct SQLite call in `init_db()`

```vala
					PRIMARY KEY (agent_id, service_id)
				) WITHOUT ROWID;

				CREATE INDEX IF NOT EXISTS monitor_state_problem
					ON monitor_state(hard_state) WHERE hard_state > 0;
				";
			if (db.db.exec(ddl, null, out errmsg) != Sqlite.OK) {
				throw new GLib.IOError.FAILED("Could not create monitor_state or its index: %s", errmsg);
			}
```

###### Replace with — retain the unique machine/service pair and problem index

```vala
					UNIQUE (agent_id, service_id)
				);

				CREATE INDEX IF NOT EXISTS monitor_state_problem
					ON monitor_state(hard_state) WHERE hard_state > 0;
				""");
```

##### `shared/SQT/namespace.vala` — register and initialize the result row

###### Add — after `MonitorService.rpc_register()` in `rpc_register()`

```vala
		MonitorState.rpc_register();
```

###### Add — after `MonitorService.init_db(db)` in `init_db()`

```vala
		MonitorState.init_db(db);
```

##### `server/SQT/MonitorCheck.vala` — accept and save the agent's latest result

- `MonitorCheck.report` uses the agent's app socket. Argument `o` is one `Argus.MonitorState`; reply `msg` is `ok`.
- Check ownership and current enablement before writing. A check that's no longer scheduled can be acknowledged and dropped.
- An exact retry is acknowledged without rewriting the row. The server sets its own receipt time and changes the state timestamps only when the corresponding statuses change.

###### Add — before `Request.add_class` in `rpc_register()`, register the shared wire row

```vala
			Argus.Shared.SQT.MonitorState.rpc_register();
```

###### Remove — the last pair in `Request.add_class` in `rpc_register()`

```vala
				"schedule", "x"
```

###### Replace with — register the report method

```vala
				"schedule", "x",
				"report", "o"
```

###### Add — after `schedule()`, save an authenticated report

```vala
		/**
		 * Store the latest result for an enabled check on this agent.
		 *
		 * @param request inbound RPC from a registered agent
		 * @param data result snapshot from the agent
		 */
		public void report(OLLMrpc.Request request, GLib.Object? data)
		{
			var agent = Argus.Shared.Agent.user(request);
			if (agent.status != 1 || agent.is_controller) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("registered agent only")
				});
				return;
			}
			var report = data as Argus.Shared.SQT.MonitorState;
			if (report == null || report.current_state < 0 || report.current_state > 3 ||
					report.hard_state < -1 || report.hard_state > 3 || report.last_report_seq < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Invalid monitoring result")
				});
				return;
			}

			var services = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			Argus.Shared.SQT.MonitorService.query(this.app.db).selectQuery(@"
				SELECT
					monitor_service.id
				FROM
					monitor_service
				JOIN
					monitor_check
				ON
					monitor_check.check_name = monitor_service.check_name
				WHERE
					monitor_check.id = $(report.check_id) AND
					monitor_check.agent_id = $(agent.id) AND
					monitor_check.deleted_dt = 0 AND
					monitor_service.check_id = 0 AND
					monitor_service.agent_group_id = 0 AND
					monitor_service.deleted_dt = 0 AND
					monitor_service.enabled = 1 AND
					NOT EXISTS (
						SELECT
							id
						FROM
							monitor_service
						WHERE
							check_id = monitor_check.id AND deleted_dt = 0 AND enabled = -1
					)
				", services);
			var reply = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (services.size == 0) {
				request.reply(reply);
				return;
			}

			var service_id = services.get(0).id;
			var query = Argus.Shared.SQT.MonitorState.query(this.app.db);
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			query.select(@"
				WHERE
					agent_id = $(agent.id) AND service_id = $(service_id)
				", rows);
			var now = GLib.get_real_time() / GLib.TimeSpan.SECOND;
			if (rows.size == 0) {
				rows.add(new Argus.Shared.SQT.MonitorState() {
					agent_id = agent.id,
					service_id = service_id,
					added_dt = (int) now
				});
			}
			var row = rows.get(0);
			if (row.last_report_seq == report.last_report_seq) {
				request.reply(reply);
				return;
			}
			if (row.current_state != report.current_state) {
				row.last_state_change_ts = report.observed_ts;
			}
			if (row.hard_state != report.hard_state) {
				row.last_hard_change_ts = report.observed_ts;
			}
			row.copy_from(report, {
				"id", "check-id", "agent-id", "service-id", "received-ts", "last-state-change-ts",
				"last-hard-change-ts", "added-dt", "updated-dt", "deleted-dt"
			});
			row.received_ts = now;
			if (row.id != 0) {
				row.updated_dt = (int) now;
				query.updateById(row);
				request.reply(reply);
				return;
			}
			query.insert(row);
			request.reply(reply);
		}
```

##### `docs/rpc-commands.md` — record the new call

###### Add — after `MonitorCheck.schedule`

```markdown
### `MonitorCheck.report`

- Socket: the agent's app socket. The client certificate selects the agent.
- Argument `o`: one `Argus.MonitorState` with the check ID, latest status, and report sequence.
- Reply `msg`: `ok` after storing the result or acknowledging a duplicate or obsolete check.
```

##### `docs/plans/8.2-nagios-monitoring-schema.md` — keep the schema plan aligned

###### Remove — the numeric column declarations at the start of `CREATE TABLE monitor_state`

```sql
    agent_id              INTEGER NOT NULL CHECK (agent_id > 0),
    service_id            INTEGER NOT NULL REFERENCES monitor_service(id) ON DELETE CASCADE,
    current_state         INTEGER NOT NULL DEFAULT -1 CHECK (current_state BETWEEN -1 AND 3),
    hard_state            INTEGER NOT NULL DEFAULT -1 CHECK (hard_state BETWEEN -1 AND 3),
    attempt               INTEGER NOT NULL DEFAULT 0,
    last_report_seq       INTEGER NOT NULL DEFAULT 0,
    observed_ts           INTEGER NOT NULL DEFAULT 0,
    received_ts           INTEGER NOT NULL DEFAULT 0,
    last_state_change_ts  INTEGER NOT NULL DEFAULT 0,
    last_hard_change_ts   INTEGER NOT NULL DEFAULT 0,
    execution_time_ms     INTEGER NOT NULL DEFAULT 0,
```

###### Replace with — give each row an ID and use `INT64` where needed

```sql
    id                    INTEGER PRIMARY KEY AUTOINCREMENT,
    agent_id              INT64 NOT NULL CHECK (agent_id > 0),
    service_id            INT64 NOT NULL REFERENCES monitor_service(id) ON DELETE CASCADE,
    current_state         INTEGER NOT NULL DEFAULT -1 CHECK (current_state BETWEEN -1 AND 3),
    hard_state            INTEGER NOT NULL DEFAULT -1 CHECK (hard_state BETWEEN -1 AND 3),
    attempt               INT64 NOT NULL DEFAULT 0,
    last_report_seq       INT64 NOT NULL DEFAULT 0,
    observed_ts           INT64 NOT NULL DEFAULT 0,
    received_ts           INT64 NOT NULL DEFAULT 0,
    last_state_change_ts  INT64 NOT NULL DEFAULT 0,
    last_hard_change_ts   INT64 NOT NULL DEFAULT 0,
    execution_time_ms     INT64 NOT NULL DEFAULT 0,
```

###### Remove — the composite primary key and `WITHOUT ROWID`

```sql
    PRIMARY KEY (agent_id, service_id)
) WITHOUT ROWID;
```

###### Replace with — preserve the unique machine/service pair

```sql
    UNIQUE (agent_id, service_id)
);
```

### LLM

- ℹ️ See [Phase 4A](../plans/8.0-nagios.md#phase-4a--fetch-and-run-the-monitoring-schedule) and [Phase 4.5](../plans/8.0-nagios.md#phase-45--report-monitoring-status) for the phase split.
