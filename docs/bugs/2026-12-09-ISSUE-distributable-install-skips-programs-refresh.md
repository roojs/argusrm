# A distributable install does not refresh that machine's programs

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 After installing a distributable we need to trigger a refresh of the OS programs.
- 🔷 The task links to a distributable, and that is the flag.
- 🔷 We send a need-a-refresh that turns into a notification to the agent.
- 🔷 The agent then sends back the updated programs.
- 🔷 Is this not currently how it works?
- 🔷 That is a bug. Create a report about it.
- 🔷 `agent.packages_refresh` is not a location. It should be on the SQT.
- 🔷 Where is the other package data? It is on programs.
- 🔷 Rename `Programs.later` to `later_id`. Source ids use that `_id` suffix.

### Success scenario

- A task with a distributable file, once the installer process has ended, asks that agent for a new `programs` snapshot.
- The agent posts that snapshot on the app socket.
- The snapshot includes the product just installed.
- The server stores those rows.
- Software, while open, shows the new program without leaving the page.
- A machine's Windows programs page, while open on that agent, shows it too.
- Opening that Windows programs page later also shows it.
- A task with no distributable file does not ask for this snapshot.
- The next install dialog reads the new Existing version from that snapshot.

### Current behavior

- What you said: a distributable install should flag a programs refresh, the server should notify the agent, and the agent should send the updated programs back. That does not happen.
- Tool calls: search for distributable task dispatch, `Command.ended`, `send_packages`, and `PackageMonitor`.
- Tool calls: read of [`agent/windows/Task.vala`](../../agent/windows/Task.vala), [`agent/windows/PackageMonitor.vala`](../../agent/windows/PackageMonitor.vala), [`agent/OSQuery/Execute.vala`](../../agent/OSQuery/Execute.vala), [`server/Command.vala`](../../server/Command.vala), and [`server/SQT/Task.vala`](../../server/SQT/Task.vala) `finish`.
- Observable outcome: the installer exit is stored, and the programs list stays on the last startup snapshot or the last MSI log event.

### Codebase observed behavior

- SQT is the task. [`shared/SQT/Task.vala`](../../shared/SQT/Task.vala) stores `dist_version_id` on `task`. It does not store installed software.
- Windows software is the `programs` table. The class is [`shared/OSQuery/Programs.vala`](../../shared/OSQuery/Programs.vala). The agent post is [`agent/windows/Programs.vala`](../../agent/windows/Programs.vala) `send`, through `OSQuery.sync` with class name `Programs`.
- Debian software is `DebPackages`. RPM software is `RpmPackages`. Those are the other package lists. A Windows distributable does not land in them.
- The Linux agent compiles [`agent/linux/Programs.vala`](../../agent/linux/Programs.vala) as a stand-in. `send` returns zero. A Linux agent is APT or DNF.
- [`server/SQT/Task.vala`](../../server/SQT/Task.vala) `command_text` turns a distributable task into the shell text `/S`, and dispatch sends `agent.task.run`.
- [`agent/windows/Task.vala`](../../agent/windows/Task.vala) `run` downloads when `download_path` is set, starts the installer, and returns. It does not read programs.

```vala
				new Argus.Agent.Command() {
					identifier = this.identifier,
					command = installer,
					environment = this.environment,
					cwd = this.cwd,
					service = true
				}.run(connection);
```

- The agent sends `Command.ended` when that child exits. Nothing in that path calls `send_packages`.
- [`server/Command.vala`](../../server/Command.vala) `ended` stores the exit code through `Task.finish`, replies to the agent, and writes `controller.ended` to a watching controller.
- [`server/SQT/Task.vala`](../../server/SQT/Task.vala) `finish` writes `success`, completes the task when every target has ended, broadcasts `event.task` `ended`, and reschedules. It does not look at `dist_version_id` and it does not write to the agent.

```vala
			this.app.broadcast(new OLLMrpc.Notification() {
				method = "event.task",
				action = "ended"
			});
			this.app.scheduler.reschedule();
```

- Programs are posted by [`agent/OSQuery/Execute.vala`](../../agent/OSQuery/Execute.vala) `send_packages`. On Windows that is [`agent/windows/Programs.vala`](../../agent/windows/Programs.vala) `send`, which calls `OSQuery.sync`.
- That post runs from startup, and again from [`agent/windows/PackageMonitor.vala`](../../agent/windows/PackageMonitor.vala).
- The Windows watch subscribes to Application log source `MsiInstaller`, events 1033, 11707, 1034, and 11724. A match waits 60 seconds, then calls `send_packages`.
- A distributable exe is not an MSI event. The watch does not run for it.
- [`controller/tab/Asset/Programs.vala`](../../controller/tab/Asset/Programs.vala) loads `Programs.list` when the page is mapped. It does not listen for `db_changed`.
- [`controller/tab/Asset/DebPackages.vala`](../../controller/tab/Asset/DebPackages.vala) does listen, and reloads when `event.osquery` names `DebPackages`.
- [`controller/tab/Asset/Machine/Detail.vala`](../../controller/tab/Asset/Machine/Detail.vala) loads the Windows programs page once per machine visit. `windows_loaded` skips a later visit to that same page.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

The flag stays on the task: `dist_version_id` greater than zero, in [`server/SQT/Task.vala`](../../server/SQT/Task.vala) `finish`. The rows it asks for are `Programs`. When that installer process ends, the server writes `Programs.refresh` on that agent's app socket. The agent runs `Programs.send`. An open programs grid reloads from the broadcast that post already causes.

Any exit code asks for the snapshot. A failed installer can still have changed the machine. The ask happens when the child is already dead, so there is no extra 60 second wait.

### ✔️ Phase 1 — Tell the agent when a distributable task ends

#### Replace with — `server/SQT/Task.vala` `finish` docblock

The method stores the exit code, and a distributable task also asks the agent for a package snapshot.

```vala
		/**
		 * Store the exit code for one sent target.
		 *
		 * When no target on that task is still open, the task is
		 * completed. A task with ''dist_version_id'' greater than
		 * zero then writes ''Programs.refresh'' on that agent's
		 * app socket.
		 *
		 * @param identifier log identifier written by {@link run}
		 * @param exit_code process exit code
		 */
```

#### Remove — `server/SQT/Task.vala` `finish` docblock

```vala
		/**
		 * Store the exit code for one sent target.
		 *
		 * When no target on that task is still open, the task is completed.
		 *
		 * @param identifier log identifier written by {@link run}
		 * @param exit_code process exit code
		 */
```

#### Add — `server/SQT/Task.vala` `finish`, after `this.app.scheduler.reschedule();`

A distributable task notifies the agent that just ended it. No distributable, a missing socket, or a closed socket returns.

```vala
			var tasks = new Gee.ArrayList<Argus.Shared.SQT.Task>();
			var task_binds = new Gee.HashMap<string, int>();
			task_binds.set("id", (int) rows.get(0).task_id);
			Argus.Shared.SQT.Task.query(this.app.db).selectWhere(
				"WHERE id = $id", task_binds, null, tasks);
			if (tasks.size == 0 || tasks.get(0).dist_version_id < 1) {
				return;
			}
			if (this.app.ssl_listen == null) {
				return;
			}
			var connection = this.app.ssl_listen.by_id.get((int) rows.get(0).agent_id);
			if (connection == null || !connection.running) {
				return;
			}
			connection.write(new OLLMrpc.Notification() {
				method = "Programs.refresh"
			});
```

#### Add — `docs/rpc-commands.md`, after `Programs.list`

```markdown
### `Programs.refresh`

- Socket: the connected agent's app socket. Direction: server to agent.
- Arguments: none. Reply: none.
- Sent from `Task.finish` when the ended target belongs to a task whose `dist_version_id` is greater than zero. The agent runs `Programs.send`. That posts `OSQuery.sync` for class `Programs`. The Linux stand-in returns without a query.
```

### ✔️ Phase 2 — `Programs` posts the snapshot

The note is handled on the agent `Programs` class. `Application.notification` only forwards it, the same way `agent.task.run` forwards to `Task`.

#### Add — `agent/windows/Programs.vala`, on `Programs`

A second note while one snapshot is already queued does nothing. One `send` is the whole `programs` list.

```vala
		/**
		 * Queue one programs snapshot.
		 *
		 * ''Programs.refresh'' calls this. A second call while
		 * the idle is waiting does nothing. The idle calls
		 * {@link send}.
		 *
		 * @param application agent that holds the connection
		 */
		public void refresh(Application application)
		{
			if (this.later_id != 0) {
				return;
			}
			this.later_id = GLib.Idle.add(() => {
				this.later_id = 0;
				this.send(application);
				return false;
			});
		}

		/**
		 * Source id of the queued snapshot.
		 *
		 * Zero when none is waiting.
		 */
		private uint later_id = 0;
```

#### Add — `agent/linux/Programs.vala`, on `Programs`

The Linux class is the stand-in. `send` already returns zero.

```vala
		/**
		 * No Windows programs on this agent.
		 *
		 * @param application agent that would hold the connection
		 */
		public void refresh(Application application)
		{
			this.send(application);
		}
```

#### Remove — `agent/Application.vala` `notification` docblock sentences

```vala
		 * ''agent.monitor_refresh'' queues a schedule
		 * pull. ''agent.monitor_check'' queues one selected check.
		 * Any other method returns.
```

#### Replace with — `agent/Application.vala` `notification` docblock sentences

```vala
		 * ''agent.monitor_refresh'' queues a schedule
		 * pull. ''agent.monitor_check'' queues one selected check.
		 * ''Programs.refresh'' queues one programs snapshot.
		 * Any other method returns.
```

#### Add — `agent/Application.vala` `notification`, before `default:`

```vala
				case "Programs.refresh":
					new Argus.Agent.OSQuery.Programs().refresh(this);
					return;
```

### ✔️ Phase 3 — Open programs grids reload

`OSQuery.sync` already broadcasts `event.osquery`. The programs pages do not use it.

#### Add — `controller/tab/Asset/Programs.vala`, after the `map` handler that calls `this.store.load(0)`

A mapped Software page reloads. A hidden page reloads the next time it is mapped.

```vala
			this.window.app.db_changed.connect((table, agent_id) => {
				if (table != "Programs" || !this.get_mapped()) {
					return;
				}
				this.store.load(0);
			});
```

#### Add — `controller/tab/Asset/Machine/Detail.vala` constructor, after `this.append(this.pages);`

The Windows programs page loads once per visit. A later snapshot for this machine loads again when that page is showing, and clears `windows_loaded` when it is not. `Detail` has no window field. The handler uses the constructor parameter `window`.

```vala
			window.app.db_changed.connect((table, agent_id) => {
				if (table != "Programs") {
					return;
				}
				if (agent_id > 0 && this.current_agent_id > 0 &&
					agent_id != this.current_agent_id) {
					return;
				}
				this.windows_loaded = false;
				if (this.pages.visible_child_name != "windows" ||
					this.current_agent_id < 1) {
					return;
				}
				this.windows_loaded = true;
				this.windows.load(this.current_agent_id);
			});
```

### LLM

- ℹ️ `dist_version_id` is only the download and the `/S` (or `msiexec /qn`) run. It is not read again after `Command.ended`.
- ℹ️ The Windows package watch is `MsiInstaller` events only. An NSIS distributable does not write those events, so the 60 second `send_packages` never runs for it.
- ℹ️ An `.msi` distributable can hit that watch by accident, because `msiexec` writes those events. That is the Windows installer log, not the task.
- ℹ️ This ask is immediate. The child has already exited. The 60 second wait stays on the MSI log, where the event fires during the install.
- ℹ️ A download that fails still calls `Command.ended` (exit 127) and would ask for a snapshot. The list comes back unchanged.
- ℹ️ An installer that stops the agent before `Command.ended` never gets this note. Startup already posts packages when that agent connects again.
- ℹ️ `Task.agent_boot` is the other way a distributable target can end. It does not send `Programs.refresh`. A replacement process posts programs from startup.
- ℹ️ `agent.packages_refresh` was the wrong name. There is no packages class. SQT holds the task. The Windows list is `Programs`. Debian is `DebPackages`. RPM is `RpmPackages`.
- ℹ️ The queued snapshot source is `later_id`. The same suffix is `monitor_refresh_id`, `tick_id`, `wake_id`, and `pending_id`.
- ✔️ `refresh` is an instance method. The note does `new Programs().refresh(application)`. `later_id` is a field on that object.
- ℹ️ `send_packages` still posts Debian or RPM from the package watch and from startup. This note does not call it. A distributable is a Windows installer, and Existing is `programs.name`.
- ℹ️ `DistributeMachine.machines` reads `programs.version` live. No dialog change. The next open shows the new Existing version after the snapshot is stored.
- ℹ️ No device log was captured for this report.
- ✔️ Applied. `Detail` uses the constructor `window` parameter. There is no `this.window` on that class.
- ℹ️ Product paths: `server/SQT/Task.vala`, `agent/Application.vala`, `agent/windows/Programs.vala`, `agent/linux/Programs.vala`, `controller/tab/Asset/Programs.vala`, `controller/tab/Asset/Machine/Detail.vala`, `docs/rpc-commands.md`.
