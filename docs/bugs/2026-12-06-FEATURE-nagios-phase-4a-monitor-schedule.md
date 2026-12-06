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

###### Add — first in the `wipe_registration` block in `enter_dead()`, discard the old registration's schedule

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

### LLM

- ℹ️ See [Phase 4A](../plans/8.0-nagios.md#phase-4a--fetch-and-run-the-monitoring-schedule) and [Phase 4.5](../plans/8.0-nagios.md#phase-45--report-monitoring-status) for the phase split.
- ✔️ Sections 1 and 2 are applied. See [`MonitorCheck.schedule`](../rpc-commands.md#monitorcheckschedule) and [`agent.monitor_refresh`](../rpc-commands.md#agentmonitor_refresh).
