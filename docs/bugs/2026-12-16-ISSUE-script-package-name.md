# A script cannot take a package name

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 A script needs to take a package name.
- 🔷 That has to be fixed before the package machines dialog.
- 🔷 The fix is arguments on the task.
- 🔷 Arguments are serialized into a string and easily unserialized.
- 🔷 An update or upgrade script reads the first argument after the script as the package name.
- 🔷 The upgrade of one package was missing from the proposal.
- 🔷 Do not change the RPC library. The controller asks for the server version when the connection opens and keeps that reply. The button toasts when it is too old and does not send the task.
- 🔷 The task is sent only when the server is new enough. An agent that is out of date fails on its own, and that line is written to its stderr file.

### Success scenario

- A task stores `args` as one string.
- That string is a variant string array. Empty means no arguments.
- The agent unserializes it and passes those values after the script.
- An apt or dnf upgrade with a package name upgrades that package.
- An apt or dnf upgrade with no name still upgrades the machine.
- The narrow package machines dialog passes this package name from the Upgrade button and from the up arrow.
- Those buttons read the server version kept on the controller. Older than `0.1.154` toasts, and they do not send the task.
- A server that is new enough still queues the other machines. An older agent is not sent the task. Its stderr file says `agent is out of date`.

### Current behavior

- What you said
  - A script needs to take a package name.
  - Fix that before starting the package machines dialog.
  - The fix is arguments on the task.
  - Arguments are serialized into a string and easily unserialized.
  - An update or upgrade script reads the first argument after the script as the package name.
  - The upgrade of one package was missing from the proposal.
  - Do not change the RPC library. The controller asks for the server version when the connection opens and keeps that reply. The button toasts when it is too old and does not send the task.
  - The task is sent only when the server is new enough. An agent that is out of date fails on its own, and that line is written to its stderr file.
- Observable outcome
  - Upgrade from the Machines page and from a machine's package list runs the apt or dnf upgrade script with no package name.
  - The package machines dialog does not queue an upgrade.

### Codebase observed behavior

- [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala) `run_script` takes a platform, an app, an action, and agent ids.
  - It searches `Script.search` and submits the task.
  - The task name is the app and the action.
  - Nothing on that call is a package name.
- [`controller/dialog/Upgrade.vala`](../../controller/dialog/Upgrade.vala) calls `run_script("linux", "apt", "upgrade", ids)` for the picked machines.
  - The RPM path uses `dnf` and `upgrade`.
- [`controller/tab/Asset/Machine/DebPackages.vala`](../../controller/tab/Asset/Machine/DebPackages.vala) calls the same apt upgrade script for the open machine.
- [`server/SQT/Task.vala`](../../server/SQT/Task.vala) `command_text` reads the library script body and sends that text.
  - [`agent/linux/Command.vala`](../../agent/linux/Command.vala) runs it as `sh -c` with no further argument.
- [`shared/SQT/Task.vala`](../../shared/SQT/Task.vala) is the task row. The wire name is `Argus.Task`.
  - Stored columns are `id`, `name`, `is_script`, `command`, `script_id`, `dist_version_id`, `run_as`, `is_template`, `is_draft`, `scheduled`, `completed`, `created_by`, `approved_by`, `controller_sig`, `server_sig`, `expires_at`, and `post_exec_check`.
  - `post_exec_check` is only added with `ALTER TABLE`. It is not in the `CREATE TABLE`.
  - `download_path`, `identifier`, `environment`, and `cwd` are on the object sent to the agent. They are not columns.
  - `environment` is a `string[]`. Nothing fills it when a script is dispatched.
  - There is no arguments field.
- [`server/resources/scripts/linux.json`](../../server/resources/scripts/linux.json) `apt` `upgrade` runs `apt-get upgrade`. `dnf` `upgrade` runs `dnf -y upgrade`. Neither takes a package name.
- [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) says a script cannot take the package name, so the dialog does not queue an upgrade.
- [`CHANGELOG.md`](../../CHANGELOG.md) records the same reason for dropping Upgrade all from that dialog.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- `task.args` is a text column. Empty means no arguments.
- A `string[]` is stored with `GLib.Variant.strv(...).print(false)`. `['firefox']` is one package name.
- The agent reads it back with `GLib.Variant.parse` as type `as`, in the method that already runs the task.
- The string is not written into the script body.
- The controller calls `RPC-Daemon.hello` when the connection opens, and again after a reconnect, and keeps the reply on the application. The Upgrade button and the up arrow read that. Older than `0.1.154` toasts `The server is not new enough to upgrade one package` and does not send the task.
- `Task.submit` still stores the task. At dispatch, an agent older than `0.1.154` is not sent a task that has `args`. That target ends failed, and its stderr file is `agent is out of date`. The other targets run.
- An agent at `0.1.154` or newer is sent `args`, including when the string is empty.
- An older agent is not sent the property. A task with no arguments still runs on that agent.
- Linux runs `sh -c` on the script, then the arguments. Nothing is inserted between the script and those arguments.
- `sh -c` names the first of those arguments `$0`. With no arguments, `$0` is `sh`.
- Windows appends the same arguments, quoted, after the command line.
- [`server/resources/scripts/linux.json`](../../server/resources/scripts/linux.json) is the apt and dnf update and upgrade scripts.
- The upgrade scripts install that one package when `$0` is not `sh`.
- `apt-get upgrade` upgrades every package. One package is `apt-get install --only-upgrade`.
- `dnf -y upgrade` with the name upgrades that package.
- The update scripts refresh the package lists. They do not install a package.
- The narrow dialog's Upgrade button upgrades this package on every waiting machine. The up arrow upgrades it on that row's machine.

##### `shared/SQT/Task.vala`

#### Add

```vala
		/**
		 * Script arguments, stored as a variant string array.
		 *
		 * Empty means the script has no arguments.
		 */
		public string args { get; set; default = ""; }
```

After `command`.

#### Add

```vala
		/**
		 * Daemon of the peer that will read this object.
		 *
		 * Not stored, and not a property.
		 */
		public OLLMrpc.Daemon peer = new OLLMrpc.Daemon();

		/**
		 * Leave {@link args} off the wire when the peer is older than 0.1.154.
		 *
		 * An older peer rejects a property it does not know.
		 */
		public override void bin_write_prop(
			OLLMrpc.Bin.Stream ctx,
			GLib.ParamSpec prop
		) throws GLib.Error {
			if (prop.name == "args" && this.peer.compare("0.1.154", 3) < 0) {
				return;
			}
			this.bin_default_write_prop(ctx, prop);
		}
```

After `script()`. The compare is on that peer, in this write. There is no flag. The wire does not carry `peer`. There is no pack or unpack method.

#### Add

```vala
			db.db.exec(
				"ALTER TABLE task ADD COLUMN args TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
```

After the `post_exec_check` alter. Same pattern: the column is not in the `CREATE TABLE`.

##### `controller/store/TaskTarget.vala`

#### Remove

```vala
		public void run_script(
			string platform,
			string app,
			string action,
			Gee.ArrayList<int32> agent_ids
		) {
```

#### Replace with

```vala
		public void run_script(
			string platform,
			string app,
			string action,
			Gee.ArrayList<int32> agent_ids,
			string[] args = {}
		) {
```

#### Remove

```vala
				var task = new Argus.Shared.SQT.Task() {
					name = app + " " + action,
					is_script = true,
					script_id = script.id,
					scheduled = now
				};
```

#### Replace with

```vala
				var stored = "";
				if (args.length > 0) {
					stored = new GLib.Variant.strv(args).print(false);
				}
				var task = new Argus.Shared.SQT.Task() {
					name = app + " " + action,
					is_script = true,
					script_id = script.id,
					scheduled = now,
					args = stored
				};
```

In `submit`, on the line before the `Task.submit` request.

#### Add

```vala
			task.peer = this.app.server_response;
```

##### `server/SQT/Task.vala`

An older agent is not sent `args`. A task with no arguments still runs. A task that has arguments fails that target only, and writes the line to its stderr file.

#### Remove

```vala
				var wire = new Argus.Shared.SQT.Task() {
					command = line
				};
				wire.copy_from(task_row, { "command" });
```

#### Replace with

```vala
				var agents = new Gee.ArrayList<Argus.Shared.Agent>();
				var agent_binds = new Gee.HashMap<string, int>();
				agent_binds.set("id", (int) target.agent_id);
				Argus.Shared.Agent.query(this.app.db).selectWhere(
					"WHERE id = $id", agent_binds, null, agents);
				if (agents.size < 1) {
					OLLMrpc.Transport.Connection? missing = null;
					if (target.is_watched) {
						missing = Argus.Server.Command.watcher((int) target.id);
					}
					if (missing != null && missing.running) {
						this.fail_target(target, 127, "unknown agent");
						continue;
					}
					target.scheduled = now + 60;
					Argus.Shared.SQT.TaskTarget.query(this.app.db).updateById(target);
					rescheduled = true;
					continue;
				}
				var heard = new OLLMrpc.Daemon() {
					version = agents.get(0).version
				};
				if (heard.compare("0.1.154", 3) < 0 &&
					task_row.args != "") {
					var log_now = new GLib.DateTime.now_local();
					var dir = GLib.Path.build_filename(Argus.LOG_DIR, "commands",
						log_now.format("%Y"), log_now.format("%m"), log_now.format("%d"));
					if (GLib.DirUtils.create_with_parents(dir, 0755) != 0) {
						this.fail_target(target, 127, "could not store output");
						continue;
					}
					var identifier = commands.allocate_identifier();
					target.identifier = identifier;
					target.log_dir = dir;
					target.started = now;
					var name = target.agent_id.to_string() + "-" +
						identifier.to_string() + ".stderr";
					var path = GLib.Path.build_filename(dir, name);
					var stream = GLib.FileStream.open(path, "a");
					if (stream != null) {
						stream.puts("agent is out of date\n");
						stream.flush();
					}
					this.fail_target(target, 1, "agent is out of date");
					continue;
				}
				var wire = new Argus.Shared.SQT.Task() {
					command = line
				};
				wire.copy_from(task_row, { "command" });
				wire.peer = heard;
```

`copy_from` copies properties. `peer` is the object the version check just used, and `bin_write_prop` compares it when it writes `args`. Do not add `args` to the skip list. Do not reply from `Task.submit` for one old agent. The other targets on that task still run. `Task.logs` reads this stderr file.

##### `controller/Application.vala`

The same property goes in `controller/android/Application.vala`. The connect callbacks store it. Do not put the hello call on the application.

#### Add

```vala
		/**
		 * Server response from the last hello.
		 */
		public OLLMrpc.Daemon server_response { get; set; default = new OLLMrpc.Daemon(); }
```

After the `rpc` property.

##### `controller/dialog/Bootstrap.vala`

`connect.end()` does not return the hello reply.

#### Add

```vala
				app.rpc = rpc;
				/* connect() does not return the hello reply. */
				rpc.call.begin(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				}, (obj, res) => {
					try {
						var response = rpc.call.end(res);
						if (response.error != null) {
							return;
						}
						if (!response.retval.holds(typeof(OLLMrpc.Daemon))) {
							return;
						}
						app.server_response = (OLLMrpc.Daemon) response.retval.get_object();
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
				});
```

In place of `app.rpc = rpc`.

##### `controller/Window.vala`

#### Remove

```vala
				try {
					rpc.connect.end(res);
				} catch (GLib.Error e) {
					GLib.debug("%s", e.message);
				}
```

#### Replace with

```vala
				var opened = false;
				try {
					opened = rpc.connect.end(res);
				} catch (GLib.Error e) {
					GLib.debug("%s", e.message);
				}
				if (!opened) {
					return;
				}
				/* connect() does not return the hello reply. */
				rpc.call.begin(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				}, (obj, res) => {
					try {
						var response = rpc.call.end(res);
						if (response.error != null) {
							return;
						}
						if (!response.retval.holds(typeof(OLLMrpc.Daemon))) {
							return;
						}
						this.app.server_response = (OLLMrpc.Daemon) response.retval.get_object();
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
				});
```

The reconnect callback.

##### `controller/android/Window.vala`

#### Remove

```vala
				try {
					rpc.connect.end(res);
				} catch (GLib.Error e) {
					GLib.warning("management reconnect failed %s %s", rpc.socket_path, 
						rpc.connect_error != "" ? rpc.connect_error : e.message);
				}
```

#### Replace with

```vala
				var opened = false;
				try {
					opened = rpc.connect.end(res);
				} catch (GLib.Error e) {
					GLib.warning("management reconnect failed %s %s", rpc.socket_path,
						rpc.connect_error != "" ? rpc.connect_error : e.message);
				}
				if (!opened) {
					return;
				}
				/* connect() does not return the hello reply. */
				rpc.call.begin(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				}, (obj, res) => {
					try {
						var response = rpc.call.end(res);
						if (response.error != null) {
							return;
						}
						if (!response.retval.holds(typeof(OLLMrpc.Daemon))) {
							return;
						}
						this.app.server_response = (OLLMrpc.Daemon) response.retval.get_object();
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
				});
```

The reconnect callback.

##### `agent/linux/Command.vala`

#### Remove

```vala
		public void run(OLLMrpc.Transport.TlsClient connection)
		{
			this.connection = connection;
			string[] argv = { "sh", "-c", this.command };
```

#### Replace with

```vala
		public void run(OLLMrpc.Transport.TlsClient connection, string[] args = {})
		{
			this.connection = connection;
			var argv = new string[3 + args.length];
			argv[0] = "sh";
			argv[1] = "-c";
			argv[2] = this.command;
			for (var i = 0; i < args.length; i++) {
				argv[3 + i] = args[i];
			}
```

No arguments leaves three slots, the same as `{ "sh", "-c", this.command }`. The first value in `args` is `$0`.

##### `agent/SQT/Task.vala`

At the start of `run`, before the download branch.

#### Add

```vala
			var script_args = new string[] {};
			if (this.args != "") {
				try {
					script_args = GLib.Variant.parse(
						new GLib.VariantType("as"), this.args).get_strv();
				} catch (GLib.Error e) {
					script_args = {};
				}
			}
```

Both `Command` constructions pass `script_args`.

#### Remove

```vala
					command = this.command,
					environment = this.environment,
					cwd = this.cwd
				}.run(connection);
```

#### Replace with

```vala
					command = this.command,
					environment = this.environment,
					cwd = this.cwd
				}.run(connection, script_args);
```

The installer path uses the same call.

#### Remove

```vala
				environment = this.environment,
				cwd = this.cwd
			}.run(connection);
```

#### Replace with

```vala
				environment = this.environment,
				cwd = this.cwd
			}.run(connection, script_args);
```

##### `agent/windows/Command.vala`

A field, not a property. `Argus.Command` is on the wire, and a new property would break `agent.run`.

#### Add

```vala
		/**
		 * Arguments after {@link command}. Not sent on the wire.
		 */
		private string[] passed = {};
```

#### Remove

```vala
		public void run(OLLMrpc.Transport.TlsClient connection)
		{
			new GLib.Thread<int>("command", () => {
				this.spawn(connection);
				return 0;
			});
		}
```

#### Replace with

```vala
		public void run(OLLMrpc.Transport.TlsClient connection, string[] args = {})
		{
			this.passed = args;
			new GLib.Thread<int>("command", () => {
				this.spawn(connection);
				return 0;
			});
		}
```

`spawn` builds the command line before `start_in_session`, because that method is where CreateProcess runs. The stdin log uses the same string. CreateProcess takes a Windows command line. The quotes are double quotes. `GLib.Shell.quote` would put single quotes on that line.

#### Remove

```vala
			string[] argv;
```

#### Replace with

```vala
			var command_line = this.command;
			foreach (var arg in this.passed) {
				command_line += " \"" + arg.replace("\"", "\\\"") + "\"";
			}
			string[] argv;
```

#### Remove

```vala
				this.start_in_session(argv, out child, out stdin_fd, out stdout_fd, out stderr_fd);
```

#### Replace with

```vala
				this.start_in_session(argv, command_line, out child, out stdin_fd, out stdout_fd, out stderr_fd);
```

#### Remove

```vala
			var shown = this.command;
```

#### Replace with

```vala
			var shown = command_line;
```

#### Remove

```vala
		private void start_in_session(string[] argv, out GLib.Pid child, out int stdin_fd, out int stdout_fd, out int stderr_fd) throws GLib.Error
```

#### Replace with

```vala
		private void start_in_session(string[] argv, string command_line, out GLib.Pid child, out int stdin_fd, out int stdout_fd, out int stderr_fd) throws GLib.Error
```

#### Remove

```vala
			this.append_wide(line, this.command.to_utf16());
```

#### Replace with

```vala
			this.append_wide(line, command_line.to_utf16());
```

`shown` may gain a newline for the stdin log. `command_line` is what CreateProcess receives.

##### `agent/windows/Task.vala`

At the start of the idle handler in `run`, before the download branch.

#### Add

```vala
				var script_args = new string[] {};
				if (this.args != "") {
					try {
						script_args = GLib.Variant.parse(
							new GLib.VariantType("as"), this.args).get_strv();
					} catch (GLib.Error e) {
						script_args = {};
					}
				}
```

Both `Command` constructions pass `script_args`.

#### Remove

```vala
						command = this.command,
						environment = this.environment,
						cwd = this.cwd
					}.run(connection);
```

#### Replace with

```vala
						command = this.command,
						environment = this.environment,
						cwd = this.cwd
					}.run(connection, script_args);
```

#### Remove

```vala
					command = installer,
					environment = this.environment,
					cwd = this.cwd,
					service = true
				}.run(connection);
```

#### Replace with

```vala
					command = installer,
					environment = this.environment,
					cwd = this.cwd,
					service = true
				}.run(connection, script_args);
```

##### `server/resources/scripts/linux.json`

`sh -c` with no extra argument sets `$0` to `sh`. A package name replaces that.

#### Remove

```json
    "body": "#!/bin/sh\nset -e\nDEBIAN_FRONTEND=noninteractive apt-get update\nDEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold -y upgrade\n"
```

#### Replace with

```json
    "body": "#!/bin/sh\nset -e\nDEBIAN_FRONTEND=noninteractive apt-get update\nif [ \"$0\" != \"sh\" ]; then\n\tDEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold -y install --only-upgrade \"$0\"\n\texit 0\nfi\nDEBIAN_FRONTEND=noninteractive apt-get -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold -y upgrade\n"
```

The `apt` `upgrade` entry.

#### Remove

```json
    "body": "#!/bin/sh\nset -e\ndnf -y upgrade\n"
```

#### Replace with

```json
    "body": "#!/bin/sh\nset -e\nif [ \"$0\" != \"sh\" ]; then\n\tdnf -y upgrade \"$0\"\n\texit 0\nfi\ndnf -y upgrade\n"
```

The `dnf` `upgrade` entry.

##### `controller/dialog/PackageMachines.vala`

The Upgrade button and the up arrow are proposed in `2026-12-16-ISSUE-package-machines-dialog.md`. Debian uses `apt`. RPM uses `dnf`. Windows has no upgrade script here.

On the Upgrade button, after it is created.

#### Add

```vala
			this.upgrade_button.clicked.connect(() => {
				if (this.kind != "deb" && this.kind != "rpm") {
					return;
				}
				var ids = new Gee.ArrayList<int32>();
				for (uint i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.PackageMachine) this.store.get_item(i);
					if (row.update_since > 0) {
						ids.add((int32) row.agent_id);
					}
				}
				if (ids.size < 1) {
					return;
				}
				if (this.app.server_response.compare("0.1.154", 3) < 0) {
					this.toasts.add_toast(new Adw.Toast(
						"The server is not new enough to upgrade one package"));
					return;
				}
				var app = "apt";
				if (this.kind == "rpm") {
					app = "dnf";
				}
				this.tasks.run_script("linux", app, "upgrade", ids, { this.package_name });
			});
```

On the up arrow, in `setup`, after the button is created. The click reads the row then, the same way remove does.

#### Add

```vala
					button.clicked.connect(() => {
						if (item.item == null) {
							return;
						}
						if (this.kind != "deb" && this.kind != "rpm") {
							return;
						}
						var row = (Argus.Shared.SQV.PackageMachine) item.item;
						if (row.update_since < 1) {
							return;
						}
						var ids = new Gee.ArrayList<int32>();
						ids.add((int32) row.agent_id);
						if (this.app.server_response.compare("0.1.154", 3) < 0) {
							this.toasts.add_toast(new Adw.Toast(
								"The server is not new enough to upgrade one package"));
							return;
						}
						var app = "apt";
						if (this.kind == "rpm") {
							app = "dnf";
						}
						this.tasks.run_script(
							"linux", app, "upgrade", ids, { this.package_name });
					});
```

##### `docs/rpc-commands.md`

#### Remove

```markdown
- The task carries `command`, `dist_version_id`, and the dispatch fields `download_path` `s`, `identifier` `i`, `environment` `as`, and `cwd` `s`. Those four fields are not SQLite columns.
```

#### Replace with

```markdown
- The task carries `command`, `args`, `dist_version_id`, and the dispatch fields `download_path` `s`, `identifier` `i`, `environment` `as`, and `cwd` `s`. `args` is a variant string array. It is sent when the agent hello version is 0.1.154 or newer. The other four fields are not SQLite columns.
```

On `Task.submit`, after the `post_exec_check` bullet.

#### Add

```markdown
- `args` is a variant string array stored on the task. Empty means the script has no arguments. The agent passes them after the script. An update or upgrade script reads the first as the package name.
- When `args` is set and a target agent's hello version is older than 0.1.154, that target ends failed. Its stderr file is `agent is out of date`. The task is still stored, and the other targets run.
```

##### `docs/rpc-upgrades.md`

#### Add

```markdown
#### `agent.task.run` `args` — 0.1.154

`Argus.Task` gains `args` `s`, a variant string array. An agent at 0.1.154 or newer is sent `args`, including when it is empty. An older agent is not sent the property, and still runs a task that has no arguments. A task that has arguments does not run on that older agent: that target ends failed and its stderr file is `agent is out of date`. The other targets on the task still run. Controllers move with the server. An older controller omits the property, and the column stays empty. A controller keeps the server version from a hello it sends when the connection opens, and does not send a one-package upgrade when that version is older than 0.1.154.
```

At the top of `### Changes`.

### LLM

- 🚫 2026-12-16: Do not prepend the package name to the script text. The user said the fix is arguments.
- 🚫 2026-12-16: Do not add a pack or unpack method. Print and parse the variant string where the task is stored and where it is run.
- 🚫 2026-12-16: Do not build the Windows command line with a string builder. Append each quoted argument to the command.
- 💩 0.1.154 is the next patch after meson `0.1.153`. The compare string and the rpc-upgrades heading use it. Change both if the bump is different. A 0.1.153 agent does not know `args`.
- ℹ️ [`server/resources/scripts/linux.json`](../../server/resources/scripts/linux.json)
- ✔️ 2026-12-16: Applied. The PackageMachines clicks stay in this proposal. Apply them with 2026-12-16-ISSUE-package-machines-dialog.md, not against today's `PackageMachines.vala`.
- ℹ️ 2026-12-16-ISSUE-package-machines-dialog.md creates the Upgrade button and the up arrow. The clicks that pass the package name are in this proposal. Apply those clicks with that dialog, not against today's `PackageMachines.vala`.
- 🚫 2026-12-16: Do not hide the `args` write behind a flag. Compare the peer version in `bin_write_prop`.
- 🚫 2026-12-16: Do not modify `OLLMchat/libocrpc`. `connect.end()` does not return the server version.
- 🚫 2026-12-16: Do not call hello from the button. Read it when the connection opens and keep it as `Application.server_response`.
- 🚫 2026-12-16: Do not put that hello call on `Application`. The connect callbacks store the reply.
- 🚫 2026-12-16: Do not accept a hello version string. No server still replies that way. The reply is the server response.
- 🚫 2026-12-16: Do not check the agent version on the button. Do not fail `Task.submit` because one agent is old. Fail that target and write `agent is out of date` to its stderr file.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/rpc-commands.md` `Task.submit`
- ℹ️ `docs/rpc-upgrades.md`
- ℹ️ [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala)
- ℹ️ [`server/SQT/Task.vala`](../../server/SQT/Task.vala)
- ℹ️ [`shared/SQT/Task.vala`](../../shared/SQT/Task.vala)
- ℹ️ [`agent/linux/Command.vala`](../../agent/linux/Command.vala)
