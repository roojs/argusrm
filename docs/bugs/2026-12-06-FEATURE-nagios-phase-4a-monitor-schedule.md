# Fetch and run the monitoring schedule on the agent

**Status:** ✔️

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
- 🔷 When a check finishes, update only the service that just ran.
- 🔷 Leave result reporting to Phase 4.5.
- 🔷 Move agent-side history to a later phase and use a local SQL database. Do not write code for it now.
- 🔷 Limit how many times the agent tries to send the same result.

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

- Before sections 3 and 4, agents could fetch monitoring settings but did not yet run the checks or report results.

### Codebase observed behavior

- [`agent/Connection.vala`](../../agent/Connection.vala) sends the Linux agent's check inventory and fetches the schedule on connect.
- [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) runs one named check asynchronously against NRPE.
- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) marks checks missing from the audit with `deleted_dt`.
- [`server/SQT/MonitorService.vala`](../../server/SQT/MonitorService.vala) notifies agents when settings change. Restoring **Use Default** marks the override deleted so the agent can pick up the change.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ 1. Pull the initial schedule

- Applied in [`agent/Monitoring/Schedule.vala`](../../agent/Monitoring/Schedule.vala) and [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala). See [`MonitorCheck.schedule`](../rpc-commands.md#monitorcheckschedule).

#### ✔️ 2. Notify agents and pull changes

- Applied in [`server/SQT/MonitorService.vala`](../../server/SQT/MonitorService.vala) and [`agent/Application.vala`](../../agent/Application.vala). See [`agent.monitor_refresh`](../rpc-commands.md#agentmonitor_refresh).

#### ✔️ 3. Scheduling

- Implemented in [`agent/Monitoring/Schedule.vala`](../../agent/Monitoring/Schedule.vala). The approved proposal is below.

- Keep one list of `MonitorService` objects. Each service holds its next check time.
- `pull()` fetches schedule changes, saves the server cutoff, and applies the changes to the existing list.
  - It replaces the wake-up only if the queue or a due time changed.
- `run()` takes no arguments. It sorts the list in place and picks the first service itself.
  - If it is due, run that check. Otherwise, set one timer to call `run()` when it is due.
  - Update only that service's result and next check time, then call `run()` again.
  - Stop if the queue is empty. If a check is already in flight, let it finish before picking another.
- Checks keep running while disconnected.
- `stop()` cancels the wake-up and discards the old registration's queue, pending reports, and cutoff.

##### `shared/SQT/MonitorService.vala` — keep runtime state on the service

- Use plain fields so scheduling state stays out of the database, RPC payload, and `copy_from()`.

###### Add — after `deleted_dt`, keep the agent's scheduling state

```vala
		// Agent runtime state, not database columns or wire properties.
		public int64 finished_at = 0;
		public int64 due_at = 0;
		public int64 attempt = 0;
		public int current_state = -1;
		public int hard_state = -1;
		public string summary = "";
		public string perfdata = "";
```

##### `agent/Monitoring/Schedule.vala` — keep and run the due list

###### Add — new file in `Argus.Agent.Monitoring`

```vala
namespace Argus.Agent.Monitoring
{
	/**
	 * Run one downloaded check at a time through the local NRPE client.
	 *
	 * {@link pull} applies the services from the server's reply.
	 * The schedule keeps running while disconnected.
	 */
	internal class Schedule : GLib.Object
	{
		private Gee.ArrayList<Argus.Shared.SQT.MonitorService> services {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
		}
		private int64 cutoff = 0;
		private uint wake_id = 0;
		private bool running = false;

		/**
		 * Fetch and apply schedule changes on the current connection.
		 */
		internal void pull()
		{
			var opened = this.connection.client();
			if (opened == null) {
				return;
			}
			var request = new OLLMrpc.Request() {
				method = "MonitorCheck.schedule",
				args = OLLMrpc.args("x", this.cutoff)
			};
			var response = (OLLMrpc.Response?) null;
			try {
				response = opened.call(request);
			} catch (GLib.Error e) {
				GLib.warning("Could not pull the monitoring schedule: %s", e.message);
				return;
			}
			if (response.error != null) {
				GLib.warning("Monitoring schedule was not returned: %s", response.error.message);
				return;
			}
			this.cutoff = response.args.get(0).get_int64();
			if (response.retval.type() == GLib.Type.INVALID) {
				return;
			}
			var reschedule = false;
			foreach (var row in (Gee.ArrayList<Argus.Shared.SQT.MonitorService>) response.retval.get_object()) {
				var index = 0;
				while (index < this.services.size && this.services.get(index).check_name != row.check_name) {
					index++;
				}
				if (row.enabled == 0) {
					if (index < this.services.size) {
						this.services.remove_at(index);
						reschedule = true;
					}
					continue;
				}
				if (index == this.services.size) {
					row.due_at = GLib.get_monotonic_time();
					this.services.add(row);
					reschedule = true;
					continue;
				}
				var service = this.services.get(index);
				if (service.check_id != row.check_id) {
					row.due_at = GLib.get_monotonic_time();
					this.services.set(index, row);
					reschedule = true;
					continue;
				}
				var previous_interval = service.check_interval_sec;
				var interval = row.check_interval_sec;
				if (service.current_state != service.hard_state) {
					previous_interval = service.retry_interval_sec;
					interval = row.retry_interval_sec;
				}
				service.copy_from(row, {});
				if (service.finished_at == 0 || interval == previous_interval) {
					continue;
				}
				service.due_at = service.finished_at + int64.min(interval,
					(int64.MAX - service.finished_at) / GLib.TimeSpan.SECOND) * GLib.TimeSpan.SECOND;
				reschedule = true;
			}
			if (!reschedule) {
				return;
			}
			if (this.wake_id != 0) {
				GLib.Source.remove(this.wake_id);
				this.wake_id = 0;
			}
			this.run.begin();
		}

		/**
		 * Take the next check from the queue, or wait until it is due.
		 */
		private async void run()
		{
			if (this.running || this.services.size == 0) {
				return;
			}
			this.services.sort((a, b) => {
				if (a.due_at < b.due_at) {
					return -1;
				}
				return a.due_at == b.due_at ? 0 : 1;
			});
			var service = this.services.get(0);
			if (service.due_at > GLib.get_monotonic_time()) {
				var wake = new GLib.TimeoutSource(0);
				wake.set_ready_time(service.due_at);
				wake.set_callback(() => {
					this.wake_id = 0;
					this.run.begin();
					return GLib.Source.REMOVE;
				});
				this.wake_id = wake.attach(null);
				return;
			}
			this.running = true;
			// avoid async vala ctor bug
			var client = new Client();
			client.timeout_sec = (uint) service.timeout_sec;
			var status = 3;
			var failure = "";
			try {
				status = yield client.run(service.check_name);
			} catch (GLib.Error e) {
				failure = e.message;
			}
			if (!this.services.contains(service)) {
				this.running = false;
				this.run.begin();
				return;
			}
			var attempt = (int64) 1;
			if (status == service.current_state && status != service.hard_state) {
				attempt = service.attempt + 1;
			}
			service.current_state = status;
			service.attempt = attempt;
			if (status == 0 || attempt >= service.max_check_attempts) {
				service.hard_state = status;
			}
			service.summary = failure != "" ? failure : client.summary;
			service.perfdata = client.perfdata;
			service.finished_at = GLib.get_monotonic_time();
			var interval = service.current_state != service.hard_state ?
				service.retry_interval_sec : service.check_interval_sec;
			service.due_at = service.finished_at + int64.min(interval,
				(int64.MAX - service.finished_at) / GLib.TimeSpan.SECOND) * GLib.TimeSpan.SECOND;
			this.running = false;
			this.run.begin();
		}
	}
}
```

##### Agent lifecycle

- [`Connection.vala`](../../agent/Connection.vala) keeps one `monitor`. On connect it calls `monitor.pull()`, then `monitor.send()`.
- [`Application.vala`](../../agent/Application.vala) queues `monitor.pull()` when the server asks for a refresh.
- Connection shutdown for registration or a permanent disconnect calls `monitor.stop()`. An ordinary reconnect leaves the monitor running.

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

#### ✅ 4. Result reporting (Phase 4.5)

- Implemented in [`Schedule.vala`](../../agent/Monitoring/Schedule.vala) and [`MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala). See [`MonitorCheck.report`](../rpc-commands.md#monitorcheckreport). The approved proposal is below.

- Send new problems, state changes, and recoveries. Do not send routine results when the state is unchanged.
- Track which checks still need to report. On reconnect, send only the latest state for each pending check.
  - Clear the pending state when the server replies `ok`. Leave a newer state pending if it changed while the reply was in flight.
  - Drop the pending result and log a warning after three failed sends. Being disconnected does not use an attempt. A new state starts with a fresh count.
- Keep only the latest state on the server. Retrying a report after a lost `ok` is not a new state change.
- Agent-side history belongs to [Phase 4.9](../plans/8.0-nagios.md#phase-49--keep-check-state-history-on-each-agent). The reporting changes below do not write history or prune it.

##### `agent/Monitoring/Schedule.vala` — queue and send results

- Keep the latest pending result per check in memory.
- A new state replaces the pending result for that check. A retry keeps the original report sequence.

###### Add — below `running`, keep the connection and pending results

```vala
		private unowned Connection connection;
		private Gee.HashMap<string, Argus.Shared.SQT.MonitorState> pending_reports {
			get; set; default = new Gee.HashMap<string, Argus.Shared.SQT.MonitorState>();
		}
		private int64 report_seq = 0;

		/**
		 * Create the schedule and give it access to the agent's RPC.
		 *
		 * @param connection the connection that owns this schedule
		 */
		internal Schedule(Connection connection)
		{
			this.connection = connection;
		}
```

###### Add — before `try` in `run()`, measure this run

```vala
			var started_at = GLib.get_monotonic_time();
```

###### Add — before `service.current_state = status`, remember what the run changed

```vala
			var state_changed = status != service.current_state;
			var previous_hard_state = service.hard_state;
```

###### Add — after setting `service.due_at` in `run()`, report only transitions

```vala
			if (state_changed || previous_hard_state != service.hard_state) {
				this.result_changed(service, (service.finished_at - started_at) / GLib.TimeSpan.MILLISECOND);
			}
```

###### Add — after `run()`, queue the transition and try to send it

```vala
		/**
		 * Queue the latest result and try to send it.
		 *
		 * @param service the service whose result changed
		 * @param elapsed_ms how long the check took in milliseconds
		 */
		private void result_changed(Argus.Shared.SQT.MonitorService service, int64 elapsed_ms)
		{
			var observed = GLib.get_real_time();
			this.report_seq = int64.max(observed, this.report_seq + 1);
			var report = new Argus.Shared.SQT.MonitorState() {
				check_id = service.check_id,
				current_state = service.current_state,
				hard_state = service.hard_state,
				attempt = service.attempt,
				last_report_seq = this.report_seq,
				observed_ts = observed / GLib.TimeSpan.SECOND,
				execution_time_ms = elapsed_ms,
				plugin_output = service.summary.make_valid(),
				last_perfdata = service.perfdata.make_valid()
			};
			this.pending_reports.set(report.check_id.to_string(), report);
			this.send();
		}
```

###### Add — after `result_changed()`, send pending results with a per-result attempt limit

```vala
		/**
		 * Send queued results, with at most three attempts per result.
		 */
		internal void send()
		{
			var opened = this.connection.client();
			if (opened == null) {
				return;
			}
			foreach (var key in this.pending_reports.keys.to_array()) {
				var report = this.pending_reports.get(key);
				var request = new OLLMrpc.Request() {
					method = "MonitorCheck.report",
					args = OLLMrpc.args("o", report)
				};
				var response = (OLLMrpc.Response?) null;
				report.send_attempts++;
				try {
					response = opened.call(request);
				} catch (GLib.Error e) {
					GLib.warning("Could not send a monitoring result: %s", e.message);
				}
				if (response != null && response.error != null) {
					GLib.warning("Monitoring result was not saved: %s", response.error.message);
				}
				var acknowledged = response != null && response.error == null && response.msg == "ok";
				if ((acknowledged || report.send_attempts == 3) &&
						this.pending_reports.get(key) == report) {
					this.pending_reports.unset(key);
					if (!acknowledged) {
						GLib.warning("Monitoring result for check %s was dropped after three attempts", key);
					}
				}
				if (response == null) {
					return;
				}
			}
		}
```

##### `shared/SQT/MonitorState.vala` — use the existing latest-state row on the wire and in the database

- [`MonitorState`](../../shared/SQT/MonitorState.vala) already implements the [schema plan's latest reported state](../plans/8.2-nagios-monitoring-schema.md#latest-reported-state). It represents one latest result per machine and service, not a history.
- Reuse this class for RPC. This proposal does not add a separate report class.
- `monitor_state` is not installed yet. Add `id` for `SQ.Query.insert()` and `updateById()`. Keep `(agent_id, service_id)` unique.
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

###### Add — after `deleted_dt`, count send attempts only on the agent

```vala
		// Agent-only delivery count, not stored or sent over RPC.
		public int send_attempts = 0;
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
- Look up the active check by ID on the calling agent.
- Look up the enabled global default and any active machine disable in `monitor_service`. A machine disable takes priority.
- Acknowledge and drop reports for checks that are no longer scheduled.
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

			var reply = new OLLMrpc.Response() {
				msg = "ok"
			};
			var checks = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.app.db).select(@"
				WHERE
					id = $(report.check_id) AND agent_id = $(agent.id) AND deleted_dt = 0
				", checks);
			if (checks.size == 0) {
				request.reply(reply);
				return;
			}

			var names = new Gee.HashMap<string, string>();
			names.set("name", checks.get(0).check_name);
			var global_default = "check_id = 0 AND agent_group_id = 0 AND check_name = $name AND enabled = 1";
			var services = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			Argus.Shared.SQT.MonitorService.query(this.app.db).selectWhere(@"
				WHERE
					deleted_dt = 0 AND (
						($(global_default)) OR
						(check_id = $(report.check_id) AND enabled = -1)
					)
				ORDER BY
					check_id DESC
				LIMIT 1
				", new Gee.HashMap<string, int>(), names, services);
			if (services.size == 0 || services.get(0).enabled == -1) {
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

- ℹ️ See [Phase 4A](../plans/8.0-nagios.md#phase-4a--fetch-and-run-the-monitoring-schedule) and [Phase 4.5](../plans/8.0-nagios.md#-phase-45--report-monitoring-status) for the phase split.
