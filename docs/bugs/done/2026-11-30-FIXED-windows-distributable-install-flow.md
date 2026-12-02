# Windows distributable install tasks fail end-to-end (OLLMchat on test Windows)

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Distributables install flow: queueing install (e.g. **OLLMchat** / Llama Chat) on the **test Windows** machine fails **every** time tried from the controller.
- 🔷 Distribution generally works. Close this. Distributing Argus over itself has not been tested.

### Success scenario

- Upload installer to Distributables, open Install, select test Windows host, **Start the task now** → task shows on **Tasks**, target runs, agent **downloads** the installer from the server, runs silent setup, task ends with success (or a clear installer error in logs), `programs` eventually shows the new version.

### Current behavior

- Repro (operator)
  - Distributables → double-click (today) product → pick machine → **Start the task now**.
  - Task is created but run **does not successfully install** on snappr-win test Windows (repeated attempts).
- UI gaps (same session)
  - **Existing** column in install dialog often **empty** even when software may be present (name match / sync — to verify per machine).
  - No navigation to Tasks after submit.
- Code path (observed in tree, not yet re-run with fresh logs on snappr-win)
  - Controller builds command `"<original-filename>.exe" /S` and sets `task.dist_version_id` — `controller/store/Distributable.vala`.
  - Server validates `dist_version_id` on submit — `server/SQT/Task.vala`.
  - Scheduler sends `Argus.Command` with **command line only** — `server/Command.vala` has `identifier`, `command`, `environment`, `cwd`; **no** download path field in the repo.
  - Windows agent runs `cmd.exe /c` with that string — `agent/windows/Command.vala`; no step fetches `packages/distributables/{sha256}.exe` from the download socket before spawn.
  - `agent/Download.vala` exists and works for osquery paths; **not** wired for distributable tasks.

### Codebase observed behavior

- [`controller/store/Distributable.vala`](../../controller/store/Distributable.vala) — `submit()` sets `command = "\"" + product.filename + "\" /S"` and `dist_version_id = product.version_id`; file lives on server under SHA256 name, not on the agent as `product.filename`.
- [`server/SQT/Distributable.vala`](../../server/SQT/Distributable.vala) — completed upload stored at `packages/distributables/{sha256}.exe`; `distributable_version.path` holds relative path for HTTP GET.
- [`server/Command.vala`](../../server/Command.vala) — no `dist_url_path` (or equivalent) on wire object.
- [`docs/bugs/done/2026-11-22-CLOSED-windows-fleet-upgrade-strategy.md`](../../docs/bugs/done/2026-11-22-CLOSED-windows-fleet-upgrade-strategy.md) — **Phase W0** documented `dist_url_path` on `Argus.Command`, server `Task.run` population, agent fetch-before-run; marked closed/parked — **not present** in current Vala (grep empty).
- [`server/SQV/DistributeMachine.vala`](../../server/SQV/DistributeMachine.vala) — `existing` from `programs` where `programs.name = $name`; wrong or missing DisplayName → empty **Existing** (separate from download failure).

### Debugging

#### Current debug output

None captured this session for the failing OLLMchat task — need snappr-win `task_target` logs and agent command stdout/stderr on next repro.

#### Debug code added (remove when complete)

None.

### Proposed fix

Split: **wire samples**, then **full proposed Vala** (reviewable, not stubs). Scheduled tasks: **`agent.task.run`** → **`Argus.Agent.SQT.Task.run`** → **`Argus.Agent.Command`**. **`agent.run`** stays for tests / legacy only.

**Design notes (per coding standards):**

- **`build_wire_task` / `dispatch_task` are out** — logic stays in **`Argus.Server.SQT.Task.run`** (same place as today’s `Command.dispatch` call), not new `build_*` helpers.
- **Why copy the row at all?** The loaded `task_row` is one object for every target in the loop. Each target needs its own log **`identifier`**. **`new Argus.Shared.SQT.Task() { command = line }`**, then **`copy_from(task_row, { "command" })`** — wire-only bolts stay default until the loop sets **`download_path`** and **`identifier`**; the SQLite row in memory is not mutated.
- **Agent task type** follows **`agent/SQT/Server.vala`**: **`Argus.Agent.SQT.Task` extends `Argus.Shared.SQT.Task`** with instance **`run`**, not a separate **`GLib.Object`** and static **`execute`**.
- **`Application.notification`**: same shape as **`agent.run`** — the arg **is** the task; call **`task.run(this.connection)`** on it. No static wrapper and no “pass a `Task` into something else” indirection.

#### Wire — today (broken)

```text
server/SQT/Task.run → server/Command.dispatch → notification agent.run → Argus.Command
```

```text
notification agent.run:
  Argus.Command { identifier, command: "\"Upload.exe\" /S", environment, cwd }
```

#### Wire — proposed

```text
server/SQT/Task.run → (inline, same as Command.dispatch) → agent.task.run → Argus.Task
agent/Application.notification → Argus.Agent.SQT.Task.run → Argus.Agent.Command.run
```

Distributable example:

```text
notification agent.task.run:
  Argus.Task {
    id: 9001
    dist_version_id: 42
    command: "/S"
    download_path: "/distributables/a1b2c3….exe"
    environment: []
    cwd: ""
    identifier: 1204
  }
```

Plain command task:

```text
notification agent.task.run:
  Argus.Task {
    id: 9002
    dist_version_id: 0
    command: "hostname"
    download_path: ""
    environment: []
    cwd: ""
    identifier: 1205
  }
```

#### Phase 1 — `shared/SQT/Task.vala` (wire bolts, no new SQLite columns)

#### Add — after `expires_at` property, before `rpc_register` (`shared/SQT/Task.vala`)

```vala
		/**
		 * HTTPS GET path on the download socket at dispatch. Empty when
		 * there is no installer. Not stored in ''task''.
		 */
		public string download_path { get; set; default = ""; }

		/**
		 * Log identifier for this target run. Not stored in ''task''.
		 */
		public int identifier { get; set; default = 0; }

		/**
		 * Environment for the child. Not stored in ''task''.
		 */
		public string[] environment { get; set; default = {}; }

		/**
		 * Working directory for the child. Not stored in ''task''.
		 */
		public string cwd { get; set; default = ""; }
```

Dispatch uses **`new Argus.Shared.SQT.Task() { command = line }`** and **`copy_from(task_row, { "command" })`** — no named constructor; only **`command`** is excluded because construct sets the dispatch line (same spirit as **`Task.duplicate`**).

---

#### Phase 2 — `server/Command.vala`

#### Remove (`server/Command.vala` — method `allocate_identifier`)

```vala
		/**
		 * Next log identifier, above any identifier already stored.
		 *
		 * @return an identifier of at least 1
		 */
		private int allocate_identifier()
		{
			if (Command.next_identifier == 0 && this.app != null && this.app.db != null) {
				var rows = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
				Argus.Shared.SQT.TaskTarget.query(this.app.db).select("", rows);
				foreach (var row in rows) {
					if (row.identifier > Command.next_identifier) {
						Command.next_identifier = row.identifier;
					}
				}
			}
			Command.next_identifier++;
			return Command.next_identifier;
		}
```

#### Replace with

```vala
		/**
		 * Next log identifier, above any identifier already stored.
		 *
		 * @return an identifier of at least 1
		 */
		internal int allocate_identifier()
		{
			if (Command.next_identifier == 0 && this.app != null && this.app.db != null) {
				var rows = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
				Argus.Shared.SQT.TaskTarget.query(this.app.db).select("", rows);
				foreach (var row in rows) {
					if (row.identifier > Command.next_identifier) {
						Command.next_identifier = row.identifier;
					}
				}
			}
			Command.next_identifier++;
			return Command.next_identifier;
		}
```

---

#### Phase 3 — `server/SQT/Task.vala`

#### Remove (`server/SQT/Task.vala` — `command_text`, inline command branch)

```vala
			if (task.script_id < 1) {
				if (task.command == "") {
					error = "invalid task";
					return null;
				}
				return task.command;
			}
```

#### Replace with

```vala
			if (task.script_id < 1) {
				if (task.dist_version_id < 1 && task.command == "") {
					error = "invalid task";
					return null;
				}
				if (task.dist_version_id > 0) {
					return "/S";
				}
				return task.command;
			}
```

#### Remove (`server/SQT/Task.vala` — `run`, from `var line` through end of target `foreach`)

```vala
			var line_error = "";
			var line = this.command_text(tasks.get(0), out line_error);
			var sender = new Argus.Server.Command.for_rpc(this.app);
			foreach (var target in targets) {
				if (busy_agents.has_key((int) target.agent_id)) {
					target.scheduled = now + 60;
					Argus.Shared.SQT.TaskTarget.query(this.app.db).updateById(target);
					rescheduled = true;
					continue;
				}
				if (line == null) {
					this.fail_target(target, 1, line_error);
					continue;
				}
				var order = new Argus.Server.Command() {
					command = line
				};
				OLLMrpc.Transport.Connection? controller = null;
				if (target.is_watched) {
					controller = Argus.Server.Command.watcher((int) target.id);
				}
				var send_error = "";
				if (!sender.dispatch(target.agent_id, order, controller, out send_error)) {
					if (controller != null && controller.running) {
						this.fail_target(target, 127, send_error);
					} else {
						target.scheduled = now + 60;
						Argus.Shared.SQT.TaskTarget.query(this.app.db).updateById(target);
						rescheduled = true;
					}
					continue;
				}
				busy_agents.set((int) target.agent_id, true);
				target.started = now;
				target.identifier = order.identifier;
				if (Argus.Server.Command.logs != null &&
					Argus.Server.Command.logs.has_key(order.identifier)) {
					target.log_dir = Argus.Server.Command.logs.get(order.identifier);
				}
				Argus.Shared.SQT.TaskTarget.query(this.app.db).updateById(target);
				started = true;
				GLib.debug("task %d target %s started %d",
					task_id, target.agent_id.to_string(), order.identifier);
			}
```

#### Replace with

```vala
			var line_error = "";
			var task_row = tasks.get(0);
			var line = this.command_text(task_row, out line_error);
			var dist_path = "";
			if (task_row.dist_version_id > 0) {
				var versions = new Gee.ArrayList<Argus.Shared.SQT.DistributableVersion>();
				var version_binds = new Gee.HashMap<string, int>();
				version_binds.set("id", (int) task_row.dist_version_id);
				Argus.Shared.SQT.DistributableVersion.query(this.app.db).selectWhere(
					"WHERE id = $id AND deleted_dt = 0", version_binds, null, versions);
				if (versions.size == 0) {
					line = null;
					line_error = "unknown distributable version";
				} else {
					var rel = versions.get(0).path.strip();
					if (rel == "") {
						line = null;
						line_error = "unknown distributable version";
					} else {
						dist_path = rel.has_prefix("/") ? rel : "/" + rel;
					}
				}
			}
			var commands = new Argus.Server.Command.for_rpc(this.app);
			foreach (var target in targets) {
				if (busy_agents.has_key((int) target.agent_id)) {
					target.scheduled = now + 60;
					Argus.Shared.SQT.TaskTarget.query(this.app.db).updateById(target);
					rescheduled = true;
					continue;
				}
				if (line == null) {
					this.fail_target(target, 1, line_error);
					continue;
				}
				var wire = new Argus.Shared.SQT.Task() {
					command = line
				};
				wire.copy_from(task_row, { "command" });
				if (dist_path != "") {
					wire.download_path = dist_path;
				}
				OLLMrpc.Transport.Connection? controller = null;
				if (target.is_watched) {
					controller = Argus.Server.Command.watcher((int) target.id);
				}
				var send_error = "unknown agent";
				if (target.agent_id < 1 || this.app == null || this.app.ssl_listen == null) {
					if (controller != null && controller.running) {
						this.fail_target(target, 127, send_error);
					} else {
						target.scheduled = now + 60;
						Argus.Shared.SQT.TaskTarget.query(this.app.db).updateById(target);
						rescheduled = true;
					}
					continue;
				}
				var connection = this.app.ssl_listen.by_id.get((int) target.agent_id);
				if (connection == null || !connection.running) {
					if (controller != null && controller.running) {
						this.fail_target(target, 127, send_error);
					} else {
						target.scheduled = now + 60;
						Argus.Shared.SQT.TaskTarget.query(this.app.db).updateById(target);
						rescheduled = true;
					}
					continue;
				}
				var log_now = new GLib.DateTime.now_local();
				var dir = GLib.Path.build_filename(Argus.LOG_DIR, "commands",
					log_now.format("%Y"), log_now.format("%m"), log_now.format("%d"));
				if (GLib.DirUtils.create_with_parents(dir, 0755) != 0) {
					this.fail_target(target, 127, "could not store output");
					continue;
				}
				wire.identifier = commands.allocate_identifier();
				connection.write(new OLLMrpc.Notification() {
					method = "agent.task.run",
					args = OLLMrpc.args("o", wire)
				});
				Argus.Server.Command.agents.set(wire.identifier, connection);
				Argus.Server.Command.logs.set(wire.identifier, dir);
				if (controller != null) {
					Argus.Server.Command.controllers.set(wire.identifier, controller);
				}
				busy_agents.set((int) target.agent_id, true);
				target.started = now;
				target.identifier = wire.identifier;
				if (Argus.Server.Command.logs != null &&
					Argus.Server.Command.logs.has_key(wire.identifier)) {
					target.log_dir = Argus.Server.Command.logs.get(wire.identifier);
				}
				Argus.Shared.SQT.TaskTarget.query(this.app.db).updateById(target);
				started = true;
				GLib.debug("task %d target %s started %d",
					task_id, target.agent_id.to_string(), wire.identifier);
			}
```

---

#### Phase 4 — `agent/SQT/Task.vala` (extends shared row — same pattern as `agent/SQT/Server.vala`)

#### Add — new file `agent/SQT/Task.vala`

```vala
namespace Argus.Agent.SQT
{
	/**
	 * Wire {@link Argus.Shared.SQT.Task} on the agent: download when
	 * needed, then {@link Argus.Agent.Command.run}.
	 */
	public class Task : Argus.Shared.SQT.Task
	{
		/**
		 * Register the wire name ''Argus.Task'' for the agent subclass.
		 */
		public static new void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.Task", typeof(Task));
		}

		/**
		 * Run this task from an ''agent.task.run'' notification.
		 *
		 * @param connection app socket already open
		 */
		public void run(OLLMrpc.Transport.TlsClient connection)
		{
			var line = this.command;
			var path = this.download_path.strip();
			if (path == "") {
				var order = new Argus.Agent.Command() {
					identifier = this.identifier,
					command = line,
					environment = this.environment,
					cwd = this.cwd
				};
				order.run(connection);
				return;
			}
			if (!path.has_prefix("/")) {
				path = "/" + path;
			}
			var download = new Argus.Agent.Download();
			if (download.fetch(path) != 0) {
				var text = "could not download the installer\n";
				Argus.Agent.Command.send_lock.lock();
				try {
					connection.call(new OLLMrpc.Request() {
						method = "Command.stderr",
						args = OLLMrpc.args("is", this.identifier, text)
					});
					connection.call(new OLLMrpc.Request() {
						method = "Command.ended",
						args = OLLMrpc.args("ii", this.identifier, 127)
					});
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
				Argus.Agent.Command.send_lock.unlock();
				return;
			}
#if WINDOWS
			if (download.path.has_suffix(".msi")) {
				line = "msiexec.exe /i \"" + download.path + "\" /qn";
			} else {
#endif
				var tail = this.command.strip();
				if (tail == "") {
					tail = "/S";
				}
				line = "\"" + download.path + "\" " + tail;
#if WINDOWS
			}
#endif
			var order = new Argus.Agent.Command() {
				identifier = this.identifier,
				command = line,
				environment = this.environment,
				cwd = this.cwd
			};
			order.run(connection);
		}
	}
}
```

---

#### Phase 5 — `agent/Application.vala`

#### Remove (`agent/Application.vala` — `command_line`, single line)

```vala
			Command.rpc_register();
```

#### Replace with

```vala
			Command.rpc_register();
			Argus.Agent.SQT.Task.rpc_register();
```

#### Remove (`agent/Application.vala` — `notification` docblock, opening lines)

```vala
		 * Run a command notification, or follow up on one.
		 *
		 * ''agent.run'' hands the ''Argus.Command'' to
		 * {@link Command.run}. ''agent.send'' writes its text to
```

#### Replace with

```vala
		 * Run a task or command notification, or follow up on one.
		 *
		 * ''agent.task.run'' hands an ''Argus.Task'' to
		 * {@link Argus.Agent.SQT.Task.run}. ''agent.run'' hands
		 * ''Argus.Command'' to {@link Command.run}. ''agent.send'' writes its text to
```

#### Add — `agent/Application.vala`, `notification` switch immediately before `case "agent.run"`

```vala
				case "agent.task.run":
					if (notification.args.size == 0) {
						GLib.warning("no argument");
						return;
					}
					var value = notification.args.get(0);
					var obj = value.get_object();
					if (!(obj is Argus.Agent.SQT.Task)) {
						GLib.warning("%s", value.type().name());
						return;
					}
					var task = (Argus.Agent.SQT.Task) obj;
					task.run(this.connection);
					return;
```

#### Phase 6 — `docs/rpc-commands.md`

#### Remove (`docs/rpc-commands.md` — agent `Application.notification` bullet)

```markdown
- 💩 `Application.notification` in `agent/Application.vala`. Method `agent.run` runs an `Argus.Command`. Method `agent.send` follows up on one. Method `agent.removed` deletes the stored certificate. Any other method returns. After `open_connection` the process connects `TlsClient.notification` and calls `TlsClient.watch`. [2.4-DONE-listen.md](plans/done/2.4-DONE-listen.md).
```

#### Replace with

```markdown
- 💩 `Application.notification` in `agent/Application.vala`. Method `agent.task.run` runs an `Argus.Task`. Method `agent.run` runs an `Argus.Command`. Method `agent.send` follows up on one. Method `agent.removed` deletes the stored certificate. Any other method returns. After `open_connection` the process connects `TlsClient.notification` and calls `TlsClient.watch`. [2.4-DONE-listen.md](plans/done/2.4-DONE-listen.md).
```

#### Add — after Argus command property bullets (`docs/rpc-commands.md`)

```markdown
- 💩 Dispatch-only on `Argus.Task` when sent on `agent.task.run`: `download_path` `s`, `identifier` `i`, `environment` `as`, `cwd` `s`. Not SQLite columns.
```

#### Remove (`docs/rpc-commands.md`)

```markdown
- 💩 The `agent.run` notification `args` hold that one object. The bin alias is `Argus.Command`.
```

#### Replace with

```markdown
- 💩 The `agent.run` notification `args` hold one `Argus.Command` (tests / legacy). Scheduled tasks use `agent.task.run` with one `Argus.Task`.
```

#### Remove (`docs/rpc-commands.md` — `agent.run` section)

```markdown
### `agent.run`

- 🔷 Every notification has a method. `agent.run` starts the command.
- 💩 Arguments: one `Argus.Command`. `Task.run` sends it.
```

#### Replace with

```markdown
### `agent.task.run`

- 🔷 Scheduled task dispatch. `server/SQT/Task.run` sends this.
- 💩 Arguments: one `Argus.Task` with `command`, `dist_version_id`, and dispatch bolts (`download_path`, `identifier`, `environment`, `cwd`).

### `agent.run`

- 🔷 Direct command (tests / legacy). Not used by the task scheduler.
- 💩 Arguments: one `Argus.Command`.
```

#### Remove (`docs/rpc-commands.md`)

```markdown
- 🔷 `Task.run` sends `agent.run` with one `Argus.Command`.
```

#### Replace with

```markdown
- 🔷 `Task.run` sends `agent.task.run` with one `Argus.Task`.
```

---

#### Phase 7 — `controller/store/Distributable.vala`

#### Remove (`controller/store/Distributable.vala` — `submit`, installer command line)

```vala
			var command = "\"" + product.filename + "\" /S";
```

#### Replace with

```vala
			var command = "/S";
```

---

#### Phase 8 — build + tests

#### Add — `agent/meson.build`, in `sources`, immediately after `'SQT/Server.vala',`

```text
	'SQT/Task.vala',
```

#### Tests

`tests/watch.vala` and `tests/command.vala` exercise **legacy** `agent.run` + `Argus.Command` only. No Remove/Replace there unless you extend them. Add a focused test (or server integration test) that asserts `Task.run` emits `agent.task.run` with `download_path` when `dist_version_id > 0`.

#### Verify (W0.1)

- snappr-win: `agent.task.run` with `download_path`; GET on download socket; `Command.ended` not 127 for missing upload filename.

#### Phase UI

- `2026-11-30-FEATURE-distributables-installer-ui.md` — not required for download fix.

### LLM

- 💩 Failure mode on agent is likely exit code from `cmd` when executable missing — confirm with task logs on repro.
- ✔️ 2026-12-02 — W0 reverted; agent handler is **`Argus.Agent.SQT.Task`**, not a separate Run type.
- ⏳ Next debug pass: controller submit → DB `task` + `task_target` → server dispatch notification → agent log under `Argus.LOG_DIR` for that `identifier`.
- ✔️ 2026-12-02 repro: download of the installer succeeded. The Windows process still exited about 20ms after spawn. Follow-up is `2026-12-02-FIXED-distributable-task-exits-immediately.md`.
- ✅ 2026-12-02 user closed this report. A later install (task 58, agent 0.1.83) exited 0. Installing Argus over itself is `2026-12-02-ISSUE-windows-agent-self-upgrade.md`.