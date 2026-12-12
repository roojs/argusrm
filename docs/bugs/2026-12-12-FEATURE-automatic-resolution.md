# Run the automatic resolution and show its history
**Status:** ⏳

### User decisions required

- None.

### User reported

- 🔷 Phase 6 runs that automatic script once when the check changes to a problem, and records the run on the monitor status.
- 🔷 That record is the task id on `monitor_state`. The same problem does not start another task.
- 🔷 Active Issues shows that task when one was run. The task may have failed, and the issue can still be an error. The lower view shows the task, the history, and the last resolution's logs.
- 🔷 Edit Monitor later gains **History** and **Graphs** pages. Graphs are not part of the first slice.
- 🔷 Split that work off the Edit Monitor ticket and close the Edit Monitor ticket.
- 🔷 If the global resolution is automatic and this machine turns it off, record that as a zeroed row. A row for that check is enough.
- 🔷 When the check goes back to normal, keep the task id.
- 🔷 If that task's run time is older than `issue_since_ts`, the task is not for this problem.
- 🔷 Flag that as a clean last check, so the UI can see that a task was run.
- 🔷 Once the script id is known, the script takes over running it. Use a helper or the existing run path.

### Success scenario

- A check that changes to a problem, and has one automatic resolution, starts that script once as a task.
- A machine with any resolution row uses only those rows.
- A machine row with `is_automatic` 0 does not run a script, and does not use the global automatic script.
- A machine with no resolution rows uses the global automatic script.
- That task id is stored on the `monitor_state` row.
- The same problem does not start another task.
- A task whose run time is older than `issue_since_ts` belongs to the previous problem, so the new problem starts one task.
- Returning to OK keeps that task id.
- OK with a task id is the clean last check. The UI can see that a task was run.
- A failed task leaves the issue as an error.
- Active Issues still shows that task.
- The lower view of the issue shows the task, the check history, and the last resolution's logs.
- Edit Monitor gains **History** and **Graphs** after that view works.
- Those two pages are not part of the first slice.

### Current behavior

- What you said
  - **Auto** is stored on `monitor_resolution` and does not run the script.
  - The run, the Active Issues history, and the Edit Monitor **History** and **Graphs** pages were split out of the Edit Monitor ticket.
  - Turning automatic off for one machine is a zeroed row on that machine's resolution.
  - Going back to normal keeps the task id. A clean last check tells the UI a task was run.
- Outcome
  - Ticking **Auto** and saving does not start a task.
  - Active Issues **History** is an empty page.
  - **Resolve** does nothing.
  - Edit Monitor has no **History** page and no **Graphs** page.

### Codebase observed behavior

- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) `report` writes one `monitor_state` row when the reported state changes. A change to OK clears `issue_since_ts`. A change above OK sets `issue_since_ts` when it was 0. Nothing in that path starts a task.
- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) keeps one row per agent and service. There is no task id column. There is no table of earlier reports.
- [`shared/SQT/MonitorResolution.vala`](../../shared/SQT/MonitorResolution.vala) stores an offered script. `script_id` must be greater than 0. One live row per global check, and one per machine check, can have `is_automatic` set.
- [`server/SQT/MonitorResolution.vala`](../../server/SQT/MonitorResolution.vala) `save` writes a row for every offered script, including `is_automatic` 0. A script that is not offered is deleted. An empty machine list deletes that machine's rows, which is still **Use global**.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) lower view is **Output** plus an empty **History** box. **Resolve** is a button with no handler.
- [`docs/rpc-commands.md`](../../docs/rpc-commands.md) `Task.create` stores a draft task. `Task.submit` adds targets and can name a `post_exec_check`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Three phases. Phase 1 starts the script and stores the task id. Phase 2 shows that attempt on Active Issues. Phase 3 adds **History** and **Graphs** to Edit Monitor.
- Split from [`docs/bugs/done/2026-12-12-CLOSED-edit-monitor-machine.md`](done/2026-12-12-CLOSED-edit-monitor-machine.md).

#### ✔️ Phase 1 — Run the automatic script once

- Why: **Auto** is only a stored flag. A problem does not start the script.
- Where: [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) `report`, after the state fields are set and before the row is saved.
- Depends on: the closed Edit Monitor ticket. An offered script with **Auto** off is already stored as `is_automatic` 0.
- A machine with any live `monitor_resolution` row uses only those rows.
  - The row with `is_automatic` 1 is the script to run.
  - Every such row at 0 means automatic is off for that machine.
  - That does not fall through to the global automatic script.
- No machine rows use the global row with `is_automatic` 1.
  - No such global row means no task.
  - An empty machine set is still **Use global**. Turning automatic off needs at least one offered row.
- `script_id` 0 is rejected by the table. The zero is `is_automatic` on a real script row.
- The run starts when the saved state is above OK.
  - A stored task whose run time is at least `issue_since_ts` already covers this problem.
  - Run time is `task_target.started` when that is set, otherwise `task.scheduled`.
  - An older run time means the task belongs to the previous problem. This problem starts one task and replaces `task_id`.
- Returning to OK does not clear `task_id`.
- `view_clean_last_check` is true when the state is OK and `task_id` is set.
  - `issue_since_ts` is 0 after OK, so the clean flag is not the run-time comparison.
  - The run-time comparison is only how a later problem decides the stored task is old.
- Once `script_id` is below 1, [`server/SQT/Script.vala`](../../server/SQT/Script.vala) `run` starts that script.
  - `run` loads the script, checks that the agent may run it, and inserts the approved task.
  - `post_exec_check` is the check name, so the finished task runs the check again.
  - One target, then the scheduler. The same insert `Task.submit` uses for one script.
  - `Task.submit` stays the controller call. `report` does not call it.
- A failed task does not clear the problem.

### 1. `shared/SQT/MonitorState.vala` — `task_id` and the clean flag

**Why:** The report has to keep a task id after the check returns to OK, and the lists have to show the UI which task that was.

**Where:** `task_id` next to `issue_since_ts`. The two view properties next to the other joined fields. `init_db` adds the column for a database created before this change. `bin_write_prop` skips the view properties on an agent report.

**Depends on:** none.

#### Add — `task_id` after `issue_since_ts`

The stored resolution task. Zero means this state has not started one.

```vala
		/**
		 * Resolution task for the latest problem, kept after the
		 * check returns to OK. Zero when none has been started.
		 */
		public int64 task_id { get; set; default = 0; }
```

#### Add — view fields after `view_forced_off`

Joined task run time, and the clean-last-check flag. Not stored columns.

```vala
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
```

#### Replace with — `bin_write_prop`

A `view` prefix covers every joined field, including the task run time and the clean flag. `issue-since-ts` keeps the same guard.

```vala
			if ((prop.flags & GLib.ParamFlags.WRITABLE) == 0 || prop.name == "display-status") {
				return;
			}
			if ((prop.name.has_prefix("view") || prop.name == "issue-since-ts") &&
				this.view_check_name == "") {
				return;
			}
			this.bin_default_write_prop(ctx, prop);
```

#### Remove

```vala
					issue_since_ts       INT64 NOT NULL DEFAULT 0,
					execution_time_ms    INT64 NOT NULL DEFAULT 0,
```

#### Replace with

`init_db` create table, so a new database has the column.

```vala
					issue_since_ts       INT64 NOT NULL DEFAULT 0,
					task_id              INT64 NOT NULL DEFAULT 0,
					execution_time_ms    INT64 NOT NULL DEFAULT 0,
```

#### Remove

```vala
			foreach (var column in new SQ.Schema(db).load("monitor_state")) {
				if (column.name == "issue_since_ts") {
					return;
				}
			}
			db.exec("ALTER TABLE monitor_state ADD COLUMN issue_since_ts INT64 NOT NULL DEFAULT 0;");
			db.schema_cache.unset("monitor_state");
```

#### Replace with

`init_db` after `init_db_audit`. An existing database that already has `issue_since_ts` still needs `task_id`.

```vala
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
```

### 2. `server/SQT/MonitorCheck.vala` — `report` keeps `task_id` and starts the script

**Why:** The agent report must not wipe `task_id`, and a new problem starts the one automatic script before that row is saved.

**Where:** `report`, the `copy_from` skip list and the line after `row.received_ts = now`.

**Depends on:** §1 and §3.

#### Remove

```vala
				row.copy_from(report, {
					"id", "check-id", "agent-id", "service-id", "received-ts", "last-state-change-ts",
					"hard-state", "last-hard-change-ts", "issue-since-ts", "added-dt", "updated-dt", "deleted-dt",
					"view-machine", "view-check-name", "view-service-description", "display-status"
				});
				row.received_ts = now;
```

#### Replace with

```vala
				row.copy_from(report, {
					"id", "check-id", "agent-id", "service-id", "received-ts", "last-state-change-ts",
					"hard-state", "last-hard-change-ts", "issue-since-ts", "task-id",
					"added-dt", "updated-dt", "deleted-dt",
					"view-machine", "view-check-name", "view-service-description", "display-status"
				});
				row.received_ts = now;
				this.start_resolution(row, report.check_id, checks.get(0).check_name, agent.id);
```

#### Add — `start_resolution` after `report`

Chooses the script id. A machine row with `is_automatic` 0 blocks the global script. OK leaves `task_id` as it is. `Script.run` starts the script.

```vala
		/**
		 * Start one automatic resolution when a problem begins.
		 *
		 * Machine rows replace the global set. ''is_automatic'' 0
		 * does not fall through to the global script. No machine
		 * rows use the global automatic script. A stored task
		 * whose run time is at least ''issue_since_ts'' already
		 * covers this problem. OK keeps ''task_id''.
		 *
		 * @param row state row being saved
		 * @param check_id this machine's ''monitor_check.id''
		 * @param check_name global check name
		 * @param agent_id agent that reported
		 */
		private void start_resolution(
			Argus.Shared.SQT.MonitorState row,
			int64 check_id,
			string check_name,
			int64 agent_id
		) {
			if (row.current_state <= (int) Argus.Shared.Monitoring.CheckStatus.OK) {
				return;
			}
			if (row.task_id > 0) {
				var tasks = new Gee.ArrayList<Argus.Shared.SQT.Task>();
				var task_binds = new Gee.HashMap<string, int>();
				task_binds.set("id", (int) row.task_id);
				Argus.Shared.SQT.Task.query(this.app.db).selectWhere(
					"WHERE id = $id", task_binds, null, tasks);
				if (tasks.size > 0) {
					var targets = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
					var target_binds = new Gee.HashMap<string, int>();
					target_binds.set("task_id", (int) row.task_id);
					target_binds.set("agent_id", (int) agent_id);
					Argus.Shared.SQT.TaskTarget.query(this.app.db).selectWhere(
						"WHERE task_id = $task_id AND agent_id = $agent_id",
						target_binds, null, targets);
					var runtime = tasks.get(0).scheduled;
					if (targets.size > 0 && targets.get(0).started > 0) {
						runtime = targets.get(0).started;
					}
					if (runtime >= row.issue_since_ts) {
						return;
					}
				}
			}
			var machine_rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
			Argus.Shared.SQT.MonitorResolution.query(this.app.db).select(@"
				WHERE
					deleted_dt = 0 AND
					check_id = $(check_id) AND
					check_name = ''
				", machine_rows);
			var script_id = (int64) 0;
			if (machine_rows.size > 0) {
				foreach (var resolution in machine_rows) {
					if (!resolution.is_automatic) {
						continue;
					}
					script_id = resolution.script_id;
					break;
				}
			}
			if (machine_rows.size == 0) {
				var names = new Gee.HashMap<string, string>();
				names.set("name", check_name);
				var global_rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
				Argus.Shared.SQT.MonitorResolution.query(this.app.db).selectWhere("""
					WHERE
						deleted_dt = 0 AND
						check_id = 0 AND
						check_name = $name AND
						is_automatic = 1
					""", new Gee.HashMap<string, int>(), names, global_rows);
				if (global_rows.size > 0) {
					script_id = global_rows.get(0).script_id;
				}
			}
			if (script_id < 1) {
				return;
			}
			var started = new Argus.Server.SQT.Script.for_rpc(this.app).run(
				script_id, agent_id, check_name);
			if (started > 0) {
				row.task_id = started;
			}
		}
```

### 3. `server/SQT/Script.vala` — `run` queues one script on one agent

**Why:** Finding the script id belongs to the monitor report. Loading that script, checking the agent, and inserting the task belong to the script.

**Where:** `run` after `resolutions`. Not an RPC method.

**Depends on:** none.

#### Add — `run` after `resolutions`

Returns the new `task.id`, or 0 when the script is missing or that agent may not run it. The report stays saved either way.

```vala
		/**
		 * Queue this script on one agent and return the task id.
		 *
		 * The task is approved and scheduled now, with one target.
		 * ''post_exec_check'' is run when the target finishes.
		 * A missing script or an agent that may not run it returns 0.
		 *
		 * @param script_id ''script.id''
		 * @param agent_id agent that will run it
		 * @param post_exec_check monitor check name, or empty
		 * @return the new ''task.id'', or 0 when it was not queued
		 */
		public int64 run(int64 script_id, int64 agent_id, string post_exec_check)
		{
			var scripts = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var script_binds = new Gee.HashMap<string, int>();
			script_binds.set("id", (int) script_id);
			Argus.Shared.SQT.Script.query(this.db).selectWhere(
				"WHERE id = $id AND deleted_dt = 0", script_binds, null, scripts);
			if (scripts.size == 0) {
				GLib.warning(@"resolution script $(script_id) is missing");
				return 0;
			}
			var script = scripts.get(0);
			if (!script.allow_all) {
				var perms = new Gee.ArrayList<Argus.Shared.SQT.ScriptPerm>();
				var perm_binds = new Gee.HashMap<string, int>();
				perm_binds.set("script_id", (int) script.id);
				perm_binds.set("agent_id", (int) agent_id);
				Argus.Shared.SQT.ScriptPerm.query(this.db).selectWhere(
					"WHERE script_id = $script_id AND agent_id = $agent_id",
					perm_binds, null, perms);
				if (perms.size == 0) {
					GLib.warning(@"script $(script.id) is not enabled on agent $(agent_id)");
					return 0;
				}
			}
			var now = new GLib.DateTime.now_utc().to_unix();
			var task_name = script.action;
			if (task_name == "") {
				task_name = post_exec_check;
			}
			var task = new Argus.Shared.SQT.Task() {
				name = task_name,
				is_script = true,
				script_id = script.id,
				post_exec_check = post_exec_check,
				is_draft = false,
				is_template = false,
				scheduled = now,
				created_by = agent_id,
				approved_by = agent_id
			};
			Argus.Shared.SQT.Task.query(this.db).insert(task);
			Argus.Shared.SQT.TaskTarget.query(this.db).insert(new Argus.Shared.SQT.TaskTarget() {
				task_id = task.id,
				agent_id = agent_id
			});
			this.db.backupDB();
			this.app.broadcast(new OLLMrpc.Notification() {
				method = "event.task",
				action = "queued"
			});
			this.app.scheduler.reschedule();
			return task.id;
		}
```

### 4. `server/SQT/MonitorCheck.vala` — `issues` and `list` expose the task

**Why:** Active Issues and the machine list need the task id, its run time, and the clean flag. Active Issues still lists only open problems, so the clean flag is for the machine list.

**Where:** both `selectQuery` column lists, and a join to `task` and `task_target` before each `WHERE`.

**Depends on:** §1.

#### Remove

```vala
					monitor_state.received_ts,
					monitor_state.plugin_output
				FROM
					monitor_state
				JOIN
					agent ON agent.id = monitor_state.agent_id
				JOIN
					monitor_service ON monitor_service.id = monitor_state.service_id
				JOIN
					monitor_check ON monitor_check.agent_id = monitor_state.agent_id AND
						monitor_check.check_name = monitor_service.check_name
				LEFT JOIN
					monitor_service AS override ON override.check_id = monitor_check.id AND
						override.deleted_dt = 0
				WHERE
```

#### Replace with

`issues`. The clean flag stays 0 here because this query already excludes OK.

```vala
					monitor_state.received_ts,
					monitor_state.plugin_output,
					COALESCE(monitor_state.task_id, 0) AS task_id,
					CASE
						WHEN task_target.started > 0 THEN task_target.started
						ELSE COALESCE(task.scheduled, 0)
					END AS view_resolution_runtime,
					CASE
						WHEN monitor_state.current_state = 0 AND
							COALESCE(monitor_state.task_id, 0) > 0 THEN 1
						ELSE 0
					END AS view_clean_last_check
				FROM
					monitor_state
				JOIN
					agent ON agent.id = monitor_state.agent_id
				JOIN
					monitor_service ON monitor_service.id = monitor_state.service_id
				JOIN
					monitor_check ON monitor_check.agent_id = monitor_state.agent_id AND
						monitor_check.check_name = monitor_service.check_name
				LEFT JOIN
					monitor_service AS override ON override.check_id = monitor_check.id AND
						override.deleted_dt = 0
				LEFT JOIN
					task ON task.id = monitor_state.task_id
				LEFT JOIN
					task_target ON task_target.task_id = task.id AND
						task_target.agent_id = monitor_state.agent_id
				WHERE
```

#### Remove

```vala
					COALESCE(override.max_check_attempts, 0) AS view_override_attempts
				FROM
					monitor_check
				LEFT JOIN
					agent ON agent.id = monitor_check.agent_id
				LEFT JOIN
					monitor_service AS global_service ON global_service.check_id = 0 AND
						global_service.agent_group_id = 0 AND
						global_service.check_name = monitor_check.check_name AND
						global_service.deleted_dt = 0
				LEFT JOIN
					monitor_service AS override ON override.check_id = monitor_check.id AND
						override.deleted_dt = 0
				LEFT JOIN
					monitor_state ON monitor_state.agent_id = monitor_check.agent_id AND
						monitor_state.service_id = global_service.id AND
						monitor_state.deleted_dt = 0
				WHERE
```

#### Replace with

`list`. OK rows with a task id set `view_clean_last_check`.

```vala
					COALESCE(override.max_check_attempts, 0) AS view_override_attempts,
					COALESCE(monitor_state.task_id, 0) AS task_id,
					CASE
						WHEN task_target.started > 0 THEN task_target.started
						ELSE COALESCE(task.scheduled, 0)
					END AS view_resolution_runtime,
					CASE
						WHEN COALESCE(monitor_state.current_state, -1) = 0 AND
							COALESCE(monitor_state.task_id, 0) > 0 THEN 1
						ELSE 0
					END AS view_clean_last_check
				FROM
					monitor_check
				LEFT JOIN
					agent ON agent.id = monitor_check.agent_id
				LEFT JOIN
					monitor_service AS global_service ON global_service.check_id = 0 AND
						global_service.agent_group_id = 0 AND
						global_service.check_name = monitor_check.check_name AND
						global_service.deleted_dt = 0
				LEFT JOIN
					monitor_service AS override ON override.check_id = monitor_check.id AND
						override.deleted_dt = 0
				LEFT JOIN
					monitor_state ON monitor_state.agent_id = monitor_check.agent_id AND
						monitor_state.service_id = global_service.id AND
						monitor_state.deleted_dt = 0
				LEFT JOIN
					task ON task.id = monitor_state.task_id
				LEFT JOIN
					task_target ON task_target.task_id = task.id AND
						task_target.agent_id = monitor_state.agent_id
				WHERE
```

#### Phase 2 — Show the attempt on Active Issues

- Why: the task id is useless until the issue can show it.
- Where: [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala), the lower view.
- Depends on: Phase 1.
- The task stays visible when it failed and the issue is still an error.
- **History** stops being an empty box.
  - It lists that check's earlier results.
  - [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) keeps only the latest row, so this phase has to keep each report.
- The same lower view shows the resolution task and that task's logs.
- **Output** stays the current plugin output.

#### Phase 3 — History and Graphs on Edit Monitor

- Why: the same history belongs on the check, after Active Issues can show it.
- Where: [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala).
- Depends on: Phase 2.
- Not the first slice. Do not build this with Phase 1.
- The left list gains **History** and **Graphs**.
- **History** is that check's earlier results.
- **Graphs** plots that history. The series are not drawn in this report.

### LLM

- ℹ️ Split from the Edit Monitor ticket when that ticket was closed.
- ℹ️ `issue_since_ts` is the existing mark of one problem. OK clears it. The next rise is a new problem.
- ℹ️ No history table exists. Phase 2 cannot list earlier results from `monitor_state` alone.
- ℹ️ The zero on a machine row is `is_automatic`, not `script_id`. The table rejects `script_id` 0.
- ℹ️ Clearing **Use global** and leaving **Auto** off stores that zero, as long as one script stays offered. Offering nothing deletes the rows and the global automatic script applies again.
- ℹ️ OK sets `issue_since_ts` to 0, so a clean check cannot be detected by comparing the task run time with `issue_since_ts`. That comparison is only for the next problem. `view_clean_last_check` is OK plus a stored `task_id`.
- 🚫 Calling `Task.submit` from `report`. That call returns unless the request is a controller.
- 🚫 Inserting the task inside `start_resolution`. `Script.run` owns that once `script_id` is known.
- ✔️ Phase 1 is in the tree. `bin_write_prop` uses `has_prefix("view")` instead of one case per joined field. The global lookup keeps `$name` in a plain string so it stays a SQL placeholder.
- ⏳ Phase 2 and Phase 3 are not started. Restart the server so `monitor_state.task_id` is added.
- ℹ️ **Graphs** has no series chosen yet. Phase 3 waits until Phase 2 has the history.
- 🚫 Do not start this from the controller dialog. The run is the server `report` path.
- 🚫 An empty machine override marker. That stayed closed with the Edit Monitor ticket. No rows still means **Use global**.
