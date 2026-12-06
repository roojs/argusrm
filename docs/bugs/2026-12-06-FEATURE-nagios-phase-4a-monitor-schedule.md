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

- At startup, pull the complete schedule for the connected agent.
  - Return only the checks that machine offers and should run, with their interval, timeout, and retry settings.
  - After applying the schedule, save the server's cutoff time in memory.

##### `server/SQT/MonitorCheck.vala` — `schedule()`

- `MonitorCheck.schedule` uses the agent's app socket. Its one argument is `x`: `0` for the first pull or the previous server cutoff for a refresh.
- The reply is `ok`, with the new cutoff in `args` (`x`) and the rows in `retval` (`o`, omitted when empty).
- Reuse `Argus.MonitorService` on the wire. Set `check_id` and `check_name` from the machine's audit. In a refresh, `enabled = 0` means remove that check.
- Use two `SQ.Query.select()` calls: one for the machine's checks and one for their settings. Apply the defaults and overrides in Vala.

###### Remove — in `rpc_register()`

```vala
			OLLMrpc.Request.add_class("MonitorCheck", typeof(MonitorCheck), "sync", "S");
```

###### Replace with — register `sync` and `schedule` together

```vala
			OLLMrpc.Request.add_class(
				"MonitorCheck", typeof(MonitorCheck),
				"sync", "S",
				"schedule", "x"
			);
```

###### Add — after `sync()`, select the caller's full schedule or changed checks

```vala
		/**
		 * Reply with the effective schedule for the calling machine.
		 *
		 * @param request inbound RPC from a registered agent
		 * @param since last server cutoff, or zero for a full schedule
		 */
		public void schedule(OLLMrpc.Request request, int64 since)
		{
			var agent = Argus.Shared.Agent.user(request);
			if (agent.status != 1 || agent.is_controller) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("registered agent only")
				});
				return;
			}
			var cutoff = new GLib.DateTime.now_utc().to_unix();
			var checks = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.app.db).select(
				"WHERE agent_id = " + agent.id.to_string(), checks);

			var services = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			Argus.Shared.SQT.MonitorService.query(this.app.db).select(@"
				WHERE
					(
						check_id = 0 AND
						agent_group_id = 0 AND
						check_name IN (
							SELECT
								check_name
							FROM
								monitor_check
							WHERE
								agent_id = $(agent.id)
						)
					) OR
					check_id IN (
						SELECT
							id
						FROM
							monitor_check
						WHERE
							agent_id = $(agent.id)
					)
				", services);

			var defaults = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
			var overrides = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
			foreach (var service in services) {
				if (service.check_id == 0) {
					defaults.set(service.check_name, service);
					continue;
				}
				overrides.set(service.check_id.to_string(), service);
			}

			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			foreach (var check in checks) {
				var changed = check.added_dt >= since || check.updated_dt >= since || check.deleted_dt >= since;
				var row = new Argus.Shared.SQT.MonitorService() {
					check_id = check.id,
					check_name = check.check_name
				};
				if (defaults.has_key(check.check_name)) {
					var settings = defaults.get(check.check_name);
					row.copy_from(settings, {
						"id", "check-id", "check-name", "agent-group-id", "service-description",
						"anchor-dow", "anchor-min", "enabled", "added-dt", "updated-dt", "deleted-dt"
					});
					row.enabled = settings.deleted_dt == 0 ? settings.enabled : 0;
					changed = changed || settings.added_dt >= since ||
						settings.updated_dt >= since || settings.deleted_dt >= since;
				}
				var key = check.id.to_string();
				if (overrides.has_key(key)) {
					var machine = overrides.get(key);
					if (machine.deleted_dt == 0 && machine.enabled == -1) {
						row.enabled = 0;
					}
					changed = changed || machine.added_dt >= since ||
						machine.updated_dt >= since || machine.deleted_dt >= since;
				}
				if (check.deleted_dt != 0) {
					row.enabled = 0;
				}
				if ((since == 0 && row.enabled == 0) || (since > 0 && !changed)) {
					continue;
				}
				rows.add(row);
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				args = OLLMrpc.args("x", cutoff),
				retval = OLLMrpc.val("o", rows)
			});
		}
```

##### `agent/Connection.vala` — pull after connecting

- The first successful pull starts from `0`. Reconnects use the last cutoff from this process.
- The pull is shared by all agents. Only the existing NRPE audit stays Linux-only.
- Call `pull_schedule()` directly on connect, after the audit when there is one.

###### Add — after `tls_client`, keep the pull state and settings

```vala
		private int64 schedule_cutoff = 0;
		internal Gee.HashMap<string, Argus.Shared.SQT.MonitorService> monitor_schedule {
			get; private set; default = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
		}
```

###### Add — after `enter_connected()`, fetch and apply the schedule

```vala
		/**
		 * Fetch and apply schedule changes on the current connection.
		 */
		internal void pull_schedule()
		{
			var opened = this.client();
			if (opened == null) {
				return;
			}
			var response = (OLLMrpc.Response?) null;
			try {
				response = opened.call(new OLLMrpc.Request() {
					method = "MonitorCheck.schedule",
					args = OLLMrpc.args("x", this.schedule_cutoff)
				});
			} catch (GLib.Error e) {
				GLib.warning("Could not pull the monitoring schedule: %s", e.message);
				return;
			}
			if (response.error != null) {
				GLib.warning("Monitoring schedule was not returned: %s", response.error.message);
				return;
			}
			if (response.retval.type() != GLib.Type.INVALID) {
				foreach (var row in (Gee.ArrayList<Argus.Shared.SQT.MonitorService>)
						response.retval.get_object()) {
					if (row.enabled == 0) {
						this.monitor_schedule.unset(row.check_name);
						continue;
					}
					this.monitor_schedule.set(row.check_name, row);
				}
			}
			this.schedule_cutoff = response.args.get(0).get_int64();
		}
```

###### Remove — in `enter_connected()`, inside the Linux audit block

```vala
			var audit = new Monitoring.Audit();
			if (!audit.scan() || audit.checks.length == 0) {
				return;
			}
			try {
				response = opened.call(new OLLMrpc.Request() {
					method = "MonitorCheck.sync",
					args = OLLMrpc.args("as", audit.checks)
				});
				if (response.error != null) {
					GLib.warning("Monitoring audit was not saved: %s", response.error.message);
				}
			} catch (GLib.Error e) {
				GLib.warning("Could not send monitoring audit: %s", e.message);
				return;
			}
```

###### Replace with — send the audit if there are checks, then let connection setup continue

```vala
			var audit = new Monitoring.Audit();
			if (audit.scan() && audit.checks.length > 0) {
				try {
					var response = opened.call(new OLLMrpc.Request() {
						method = "MonitorCheck.sync",
						args = OLLMrpc.args("as", audit.checks)
					});
					if (response.error != null) {
						GLib.warning("Monitoring audit was not saved: %s", response.error.message);
					}
				} catch (GLib.Error e) {
					GLib.warning("Could not send monitoring audit: %s", e.message);
				}
			}
```

###### Add — in `enter_connected()`, after the Linux audit's `#endif`

```vala
			this.pull_schedule();
```

#### ✔️ 2. Notify agents and pull changes

- After saving a configuration change, the server notifies agents to refresh. The notification does not carry the settings.
- On notification or reconnect, the agent sends the timestamp from its last successful pull.
  - Use `added_dt`, `updated_dt`, and `deleted_dt` from the configuration and audit rows to find affected checks for that agent.
  - Return the current effective settings for each affected check, or an explicit removal if it should no longer run.
  - When **Use Default** removes an override, update the owning `monitor_check.updated_dt` so the change is still visible to that machine.
  - Only advance the global settings date when global settings change. A machine-only edit must not make the other machines pull that check again.
- A successful pull with no changes leaves the schedule untouched.
  - Return the server's cutoff time for the pull even when there are no changes.
  - Include the cutoff second in the next pull so two saves in one second are not missed.
  - After applying each successful reply, save its cutoff time for the next refresh. A failed pull leaves the saved time alone.

##### `server/SQT/MonitorService.vala` — `save()`

- Keep the validated audit rows so the owning check can be stamped when its override is deleted.
- Notify connected agents after saving. For a machine-only change, notify only the affected machines.

###### Add — beside `overrides`, keep the audit rows by check ID

```vala
			var checks_by_id = new Gee.HashMap<string, Argus.Shared.SQT.MonitorCheck>();
```

###### Add — in the `foreach (var check in checks)` loop, after `available.add(...)`

```vala
					checks_by_id.set(check.id.to_string(), check);
```

###### Remove — after `var row = rows.get(0)`, stop rewriting unchanged defaults

```vala
			row.copy_from(settings, {
				"id", "check-id", "agent-group-id", "anchor-dow", "anchor-min",
				"added-dt", "updated-dt", "deleted-dt"
			});
			if (row.id == 0) {
				query.insert(row);
			} else {
				row.deleted_dt = 0;
				row.updated_dt = now;
				query.updateById(row);
			}
```

###### Replace with — save and date the defaults only when they change

```vala
			var defaults_changed = row.id == 0 || row.deleted_dt != 0 ||
				row.enabled != settings.enabled || row.service_description != settings.service_description ||
				row.check_interval_sec != settings.check_interval_sec ||
				row.timeout_sec != settings.timeout_sec ||
				row.retry_interval_sec != settings.retry_interval_sec ||
				row.max_check_attempts != settings.max_check_attempts;
			if (defaults_changed) {
				row.copy_from(settings, {
					"id", "check-id", "agent-group-id", "anchor-dow", "anchor-min",
					"added-dt", "updated-dt", "deleted-dt"
				});
				if (row.id == 0) {
					query.insert(row);
				} else {
					row.deleted_dt = 0;
					row.updated_dt = now;
					query.updateById(row);
				}
			}
			var changed_agents = new Gee.HashSet<int>();
```

###### Add — immediately before `query.deleteId(...)` in the Use Default branch

- Stamp the check before deleting the override so an interrupted save cannot remove the only record of the change.

```vala
						var check = checks_by_id.get(key);
						check.updated_dt = now;
						Argus.Shared.SQT.MonitorCheck.query(this.app.db).updateById(check);
						changed_agents.add((int) check.agent_id);
```

###### Add — after `query.insert(...)` in the new override branch, before `continue`

```vala
					changed_agents.add((int) checks_by_id.get(key).agent_id);
```

###### Add — after `var machine = overrides.get(key)`, skip an unchanged override

```vala
				if (machine.enabled == edit.enabled && machine.deleted_dt == 0) {
					continue;
				}
```

###### Add — after `query.updateById(machine)`, remember whose override changed

```vala
				changed_agents.add((int) checks_by_id.get(key).agent_id);
```

###### Add — at the end of `save()`, after the `ok` reply

```vala
			if (!defaults_changed && changed_agents.size == 0) {
				return;
			}
			foreach (var connection in this.app.ssl_listen.by_id.values.to_array()) {
				if (connection.user.is_controller ||
						(!defaults_changed && !changed_agents.contains((int) connection.user.id))) {
					continue;
				}
				connection.write(new OLLMrpc.Notification() {
					method = "agent.monitor_refresh"
				});
			}
```

##### `agent/Application.vala` — `notification()`

- `agent.monitor_refresh` is an app-socket notification with no arguments and no reply.
- Defer the pull here because the TLS client can emit the notification while it holds the socket lock. One pending callback covers multiple notices.

###### Add — after the `process_watch` field, remember the pending notification callback

```vala
		private uint monitor_refresh_id = 0;
```

###### Add — before `default` in the notification switch

```vala
				case "agent.monitor_refresh":
					if (this.monitor_refresh_id != 0) {
						return;
					}
					this.monitor_refresh_id = GLib.Idle.add(() => {
						this.monitor_refresh_id = 0;
						this.server.pull_schedule();
						return false;
					});
					return;
```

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

#### 4. Result reporting (Phase 4.5)

- Send new problems, state changes, and recoveries. Do not send routine results when the state is unchanged.
- Track which checks still need to report. On reconnect, send only the latest state for each pending check.
  - Clear the pending state when the server replies `ok`. Leave a newer state pending if it changed while the reply was in flight.
- Keep history on the agent and only the latest state on the server. Retrying a report after a lost `ok` is not a new state change.
- Treat a disconnected agent as a service failure. How to show it alongside check failures is still open.

### LLM

- ℹ️ See [Phase 4A](../plans/8.0-nagios.md#phase-4a--fetch-and-run-the-monitoring-schedule) and [Phase 4.5](../plans/8.0-nagios.md#phase-45--report-monitoring-status) for the phase split.
- ✔️ Sections 1 and 2 are applied. See [`MonitorCheck.schedule`](../rpc-commands.md#monitorcheckschedule) and [`agent.monitor_refresh`](../rpc-commands.md#agentmonitor_refresh).
