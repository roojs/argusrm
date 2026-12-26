# Desktop Assets and Monitoring freeze when a row is selected

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Pretty much all the asset screens hang when select, and monitoring.
- 🔷 I do not need to validate it. I saw it.
- 🔷 Editing RPC is outside of scope.
- 🔷 Can we not override `TlsSession`?
- 🔷 Of course if the server sends a notification the UI must update.
- 🔷 I do not like this delegate style. It needs to be inlined and relayed into a real method.
- 🔷 Make the handler names clear, such as `on_agent_notification`, not just `on_agent`.
- 🔷 `send_head` should return early.
- 🔷 Use `#if !LINUX` with yield and return at the head of `send_head`.
- 🔷 The `libdex` pool should be cross-platform, not wrapped in `#if LINUX`.
- 🔷 The build is failing.
- 🔷 I need it to build. Why did you stop.
- 🔷 Accessing all remote servers does not work now.
- 🔷 Do not ever start the UI. Always ask, and say you need debug logs.
- 🔷 Close off Desktop Assets and Monitoring freeze when a row is selected.

### Success scenario

- Select a machine on Assets → Machines. The window still redraws while `MachineGeneral.detail` is in flight.
- Select an Active Issue. The window still redraws while `Script.resolutions` is in flight.
- `~/.cache/argusrm/controller.log` still shows `id=` then `replied id=`.
- A notification such as `event.agent` still reloads the open page.
- `libocrpc` keeps today’s `TlsSession` path. Android and Windows controller sessions use the same Dex pool.

### Current behavior

- What you said
  - Desktop Assets and Monitoring hang when a row is selected.
  - You already saw the hang. Log proof is not required.
  - Move the RPC wait off the GTK thread if that can be done without editing `libocrpc`.
  - Override `TlsSession` from the controller session if that is enough.
- Tool calls
  - Read `~/.cache/argusrm/controller.log`.
  - Read `OLLMchat/libocrpc/Client/TlsSession.vala` `send_head`.
  - Read `controller/Session.vala`.
- What you said after the Dex session landed
  - Accessing all remote servers does not work now.
- Tool calls after that report
  - Read `~/.cache/argusrm/controller.log` from the 22:25 controller start.
  - Read `ss` for the running `argusrm-controller`.
- Observable outcome
  - Selecting a machine or an Active Issue starts a management call on the GTK thread.
  - The window does not redraw until that call returns.
  - After the Dex session build, `RPC-Daemon.resume` can reply and `connect ok hello`.
  - The same log then shows no later `id=` send. The first window queued 14 calls and disconnected with those still pending.

### Codebase observed behavior

- [`controller/Session.vala`](../../../controller/Session.vala) is `Argus.Controller.Session`, a subclass of `OLLMrpc.Client.TlsSession`.

```vala
	public class Session : OLLMrpc.Client.TlsSession
```

- [`controller/tab/Asset/SystemInfo.vala`](../../../controller/tab/Asset/SystemInfo.vala) `selection_changed` calls `detail.show_machine`.
- [`controller/tab/Asset/Machine/Detail.vala`](../../../controller/tab/Asset/Machine/Detail.vala) `show_machine` loads the active machine page.
- [`controller/store/MachineGeneral.vala`](../../../controller/store/MachineGeneral.vala) `load_detail` yields `MachineGeneral.detail`.
- [`controller/tab/Monitoring/Issues.vala`](../../../controller/tab/Monitoring/Issues.vala) `show_issue` yields `offers`, which calls `Script.resolutions`. A machine offer miss then calls `Script.resolutions` again with check id 0.
- [`../../../../OLLMchat/libocrpc/Client/Session.vala`](../../../../OLLMchat/libocrpc/Client/Session.vala) `issue_call` queues the request and starts `this.send_head.begin()` on the caller thread.
- `send_head` is `protected virtual` on `Session`. `Argus.Controller.Session` can override it.
- [`../../../../OLLMchat/libocrpc/Client/TlsSession.vala`](../../../../OLLMchat/libocrpc/Client/TlsSession.vala) `send_head` writes the request, sets the socket blocking, and parses until that reply arrives.

```vala
			this.socket.socket.blocking = true;
			…
			while (head.done_response == null && this.connected
				&& this.tls_reply_in == reply_in) {
				try {
					var msg = this.bin.parse();
					this.dispatch_message(msg, null, 0);
```

- That parse runs on the GTK thread. The main loop does not redraw until the reply or the socket timeout.
- `tls_connection`, `tls_reply_in`, and `tls_idle_id` are private on `TlsSession`. A subclass cannot reimplement that parse loop.
- `dispatch_message` is a non-virtual method on `OLLMrpc.Client.Session`. A subclass cannot wrap it.
- `TlsSession.connect` arms a 50 ms idle `Timeout` on the caller thread. `disconnect` and `socket_lost` remove that source on the caller thread.
- [`controller/tab/Dashboard.vala`](../../../controller/tab/Dashboard.vala) and [`controller/Window.vala`](../../../controller/Window.vala) handle `rpc.notification` on the GTK thread.
- [`controller/meson.build`](../../../controller/meson.build) links `ocrpc`. It does not link `libdex-1`.
- Linux desktop `meson.build` defines `LINUX` for the controller. Android and Windows do not.

### Debugging

#### Current debug output

- `~/.cache/argusrm/controller.log`, desktop session starting 21:06, Assets open:

```text
21:06:31.620642: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=15 method=SystemInfo.list
21:06:33.693070: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=15
```

- Same log, earlier calls in that session. Each send is followed by a silent gap, then `replied id=`:

```text
21:06:15.237771: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=10 method=SystemInfo.list
21:06:15.965005: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=10
21:06:15.965303: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=11 method=MonitorCheck.issues
21:06:16.879729: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=11
```

- `~/.cache/argusrm/controller.log`, Dex controller start 22:25, first saved server:

```text
22:25:58.653978: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
22:25:59.682495: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=1
22:25:59.682944: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=1
22:26:17.390982: G_LOG_LEVEL_DEBUG : TlsSession.vala:201: disconnect socket_path=tcp://10.9.188.56:817 pending=14
22:26:17.391098: G_LOG_LEVEL_WARNING : Session.vala:317: disconnect abort ScriptRepository.list id=2 socket_path=tcp://10.9.188.56:817
```

- Same log, later hello to another address. The file ends at `connect ok`. No `id=2`:

```text
22:26:40.290518: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
22:26:41.346382: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=1
22:26:41.346630: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=1
```

- Same log, `127.0.0.1:817` hello:

```text
22:26:28.355377: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
22:26:28.357838: G_LOG_LEVEL_WARNING : TlsSession.vala:286: Unexpected early end-of-stream
22:26:28.357880: G_LOG_LEVEL_CRITICAL : Session.vala:341: RPC failed RPC-Daemon.resume id=1: call timed out
22:26:28.358188: G_LOG_LEVEL_WARNING : Bootstrap.vala:1051: management hello failed 127.0.0.1:817 call timed out
```

#### Debug code added (remove when complete)

- Temporary `send_head` logs are removed for 0.1.163.

### Proposed fix

Edits are **Remove** / **Replace with** / **Add**. Verify surrounding context before applying.

- Cross-platform controller `Session`. `libocrpc` stays unchanged.
- `Argus.Controller.Session` overrides `send_head` and runs `base.send_head()` on a Dex pool.
- GTK `send_head` pushes that work and returns early, so the window can redraw.
- The pool callback iterates `pool.get_main_context()` until the async wait finishes.
- A finished call resumes on the window thread. A `Gee.Promise` wait started on the window thread still completes there when another thread sets the value.
- After the Dex `send_head` landed, `Gee.Promise.set_value` on the pool thread does not return while the window thread is inside `wait_async`. `call` and `connect` therefore run `wait_async` on the pool, then complete a window-thread promise from a window-thread idle.
- After the first call, the idle read is armed on the pool. Notifications then arrive on the pool thread.
- Each management `notification` handler runs its UI update on the window thread.
- `disconnect` removes the idle source on the pool thread, then starts reconnect on the window thread.

### Phase 1 — controller links `libdex-1` on Linux desktop ✅

- Why: `Session` will construct `Dex.ThreadPoolScheduler`.
- Where: [`controller/meson.build`](../../../controller/meson.build), [`debian/control`](../../../debian/control).
- Depends on: none.

#### 1. `controller/meson.build` — Linux desktop block: add `libdex-1`

**Why:** Vala `--pkg=libdex-1` needs the matching library dependency.

**Where:** the `host_machine.system() == 'linux'` block, after `deps += dependency('libsecret-1')`.

**Depends on:** none.

#### Remove

```meson
if host_machine.system() == 'linux'
	controller_vala_args += ['-D', 'LINUX', '--pkg', 'posix', '--pkg', 'libsecret-1']
	deps += dependency('libsecret-1')
	register_policy = configure_file(
		input: 'linux/org.roojs.ArgusController.register.policy.in',
		output: 'org.roojs.ArgusController.register.policy',
		configuration: {
			'CONTROLLER_EXECUTABLE': bindir / 'argusrm-controller',
		},
	)
	install_data(
		register_policy,
		install_dir: get_option('datadir') / 'polkit-1' / 'actions',
	)
endif
```

#### Replace with

Same Linux desktop block, with `libdex-1` after `libsecret-1`.

```meson
if host_machine.system() == 'linux'
	controller_vala_args += ['-D', 'LINUX', '--pkg', 'posix', '--pkg', 'libsecret-1']
	deps += dependency('libsecret-1')
	deps += dependency('libdex-1')
	controller_vala_args += ['--pkg', 'libdex-1']
	register_policy = configure_file(
		input: 'linux/org.roojs.ArgusController.register.policy.in',
		output: 'org.roojs.ArgusController.register.policy',
		configuration: {
			'CONTROLLER_EXECUTABLE': bindir / 'argusrm-controller',
		},
	)
	install_data(
		register_policy,
		install_dir: get_option('datadir') / 'polkit-1' / 'actions',
	)
endif
```

#### 2. `debian/control` — `Build-Depends`: add `libdex-dev`

**Why:** The Debian controller build needs the Dex headers and VAPI.

**Where:** `Build-Depends`, after `libglib2.0-dev`.

**Depends on:** none.

#### Remove

```
 libglib2.0-dev,
 libgee-0.8-dev,
```

#### Replace with

```
 libglib2.0-dev,
 libdex-dev,
 libgee-0.8-dev,
```

### Phase 2 — `Session` owns the Dex pool ✅

- Why: one controller session, one RPC pool.
- Where: [`controller/Session.vala`](../../../controller/Session.vala) fields and constructor.
- Depends on: Phase 1.

#### 3. `controller/Session.vala` — fields after `pause_id`

**Why:** GTK `send_head` and the pool callback need a stable pool and mutex.

**Where:** immediately after `private uint pause_id = 0;`.

**Depends on:** Phase 1.

#### Add — `pool` and `rpc_mutex` after `pause_id`

Insert these fields after `private uint pause_id = 0;`. They hold the Dex pool and the parse mutex.

```vala
#if LINUX
		/**
		 * Pool that runs the TLS send and blocking reply parse.
		 *
		 * GTK starts ''send_head''. The wait itself runs here.
		 */
		private Dex.ThreadPoolScheduler pool;
		/**
		 * Serializes pool callbacks so two pool threads cannot parse the same socket.
		 */
		private GLib.Mutex rpc_mutex;
#endif
```

#### 4. `controller/Session.vala` — `Session` constructor: create the pool

**Why:** The mutex and pool must exist before the first `send_head`.

**Where:** `Session` constructor body.

**Depends on:** §3.

#### Remove

```vala
		public Session(string endpoint)
		{
			base(endpoint);
			// DEBUG: remove when docs/bugs/2026-12-19-ISSUE-controller-agent-list-rpc-timeout.md is closed.
			this.notification.connect((notif) => {
				if (notif.method != "event.agent") {
					return;
				}
				if (notif.args.size >= 1 && notif.args.get(0).holds(typeof(string))) {
					GLib.debug("action=%s fingerprint=%s",
						notif.action, notif.args.get(0).get_string());
					return;
				}
				GLib.debug("action=%s", notif.action);
			});
		}
```

#### Replace with

```vala
		public Session(string endpoint)
		{
			base(endpoint);
#if LINUX
			Dex.init();
			this.pool = new Dex.ThreadPoolScheduler();
			this.rpc_mutex = GLib.Mutex();
#endif
			// DEBUG: remove when docs/bugs/2026-12-19-ISSUE-controller-agent-list-rpc-timeout.md is closed.
			this.notification.connect((notif) => {
				if (notif.method != "event.agent") {
					return;
				}
				if (notif.args.size >= 1 && notif.args.get(0).holds(typeof(string))) {
					GLib.debug("action=%s fingerprint=%s",
						notif.action, notif.args.get(0).get_string());
					return;
				}
				GLib.debug("action=%s", notif.action);
			});
		}
```

### Phase 3 — `send_head` runs on the Dex pool ✅

- Why: the blocking reply parse is the GTK freeze.
- Where: [`controller/Session.vala`](../../../controller/Session.vala).
- Depends on: Phase 2.

#### 5. `controller/Session.vala` — override `send_head`

**Why:** `issue_call` starts `send_head` on the GTK thread. The wait must not stay there.

**Where:** new override on `Argus.Controller.Session`, immediately after `call`.

**Depends on:** Phase 2.

#### Add — `send_head` after `call`

Insert this override after the closing brace of `call`. GTK pushes the wait onto `pool` and returns early. The pool entry yields `base.send_head()`.

```vala
		/**
		 * Send the next queued management request.
		 *
		 * On the Linux desktop the TLS wait runs on {@link pool}.
		 * GTK returns to the main loop until the reply promise completes.
		 */
		protected override async void send_head()
		{
#if !LINUX
			yield base.send_head();
			return;
#endif
#if LINUX
			if (GLib.MainContext.get_thread_default() == this.pool.get_main_context()) {
				yield base.send_head();
				return;
			}
			this.pool.push(() => {
				this.rpc_mutex.lock();
				this.pool.get_main_context().push_thread_default();
				var finished = false;
				this.send_head.begin((obj, res) => {
					this.send_head.end(res);
					finished = true;
				});
				while (!finished) {
					this.pool.get_main_context().iteration(true);
				}
				this.pool.get_main_context().pop_thread_default();
				this.rpc_mutex.unlock();
			});
#endif
		}
```

### Phase 4 — notification UI updates run on the window thread ✅

- Why: after Phase 3 the idle read and the call wait parse on the pool. Those handlers update widgets.
- Where: management `notification` handlers, and `Session.disconnect`.
- Depends on: Phase 3.

- Each current `notification` lambda becomes a named method on that class, such as `on_agent_notification`.
- The connect site calls that method.
- The method starts with the window-thread hop. If this process does not own the window main context, an idle source calls the same method again on the window context.
- The pool does not wait for that idle, so `disconnect` cannot deadlock against a notification hop.
- The rest of the method is the current handler body.

#### 6. `controller/Session.vala` — debug `notification` handler and `disconnect`

**Why:** The constructor handler logs `event.agent`. `disconnect` must remove the pool idle source, then reconnect on the window thread.

**Where:** constructor `notification.connect`, and `disconnect`.

**Depends on:** Phase 2.

#### Remove

```vala
			this.notification.connect((notif) => {
				if (notif.method != "event.agent") {
					return;
				}
				if (notif.args.size >= 1 && notif.args.get(0).holds(typeof(string))) {
					GLib.debug("action=%s fingerprint=%s",
						notif.action, notif.args.get(0).get_string());
					return;
				}
				GLib.debug("action=%s", notif.action);
			});
```

#### Replace with

```vala
			this.notification.connect(this.on_agent_notification);
```

#### Add — `on_agent_notification` after the constructor

Insert this method after the constructor, still inside `Session`. It logs `event.agent` on the window thread.

```vala
		/**
		 * Log one ''event.agent'' notification.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notif server notification
		 */
		private void on_agent_notification(OLLMrpc.Notification notif)
		{
			if (!GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_agent_notification(notif);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notif.method != "event.agent") {
				return;
			}
			if (notif.args.size >= 1 && notif.args.get(0).holds(typeof(string))) {
				GLib.debug("action=%s fingerprint=%s",
					notif.action, notif.args.get(0).get_string());
				return;
			}
			GLib.debug("action=%s", notif.action);
		}
```

#### Remove

```vala
		public override void disconnect()
		{
			var retry = this.watching && this.link != Link.DIALING &&
				this.link != Link.DOWN;
			base.disconnect();
			if (!retry) {
				return;
			}
			this.attempt.begin();
		}
```

#### Replace with

```vala
		public override void disconnect()
		{
#if LINUX
			if (!this.pool.get_main_context().is_owner() &&
				GLib.MainContext.default().is_owner()) {
				this.pool.get_main_context().invoke(() => {
					this.disconnect();
					return false;
				});
				return;
			}
#endif
			var retry = this.watching && this.link != Link.DIALING &&
				this.link != Link.DOWN;
			base.disconnect();
			if (!retry) {
				return;
			}
#if LINUX
			if (!GLib.MainContext.default().is_owner()) {
				GLib.MainContext.default().invoke(() => {
					this.attempt.begin();
					return false;
				});
				return;
			}
#endif
			this.attempt.begin();
		}
```

#### 7. `controller/Window.vala` — `event.osquery` handler

**Why:** That handler calls `db_changed`, which reloads open pages.

**Where:** `notification.connect` after `show_link`.

**Depends on:** §6.

#### Remove

```vala
			this.app.rpc.notification.connect((notification) => {
				if (notification.method != "event.osquery") {
					return;
				}
				if (notification.args.size < 1 || notification.action == "") {
					return;
				}
				this.app.db_changed(
					notification.action,
					notification.args.get(0).get_int());
			});
```

#### Replace with

```vala
			this.app.rpc.notification.connect(this.on_osquery_notification);
```

#### Add — `on_osquery_notification` after the `Window` constructor

Insert this method after the constructor, still inside `Window`. It reloads pages from `event.osquery` on the window thread.

```vala
		/**
		 * Reload open pages from one ''event.osquery'' notification.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_osquery_notification(OLLMrpc.Notification notification)
		{
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_osquery_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notification.method != "event.osquery") {
				return;
			}
			if (notification.args.size < 1 || notification.action == "") {
				return;
			}
			this.app.db_changed(
				notification.action,
				notification.args.get(0).get_int());
		}
```

#### 8. `controller/tab/Dashboard.vala` — `event.agent` handler

**Why:** Accepted or removed agents refill the dashboard.

**Where:** `notification.connect` in the dashboard map setup.

**Depends on:** §6.

#### Remove

```vala
			this.window.app.rpc.notification.connect((notification) => {
				if (!this.get_mapped()) {
					return;
				}
				if (notification.method != "event.agent") {
					return;
				}
				if (notification.action != "accepted" &&
					notification.action != "removed") {
					return;
				}
				this.fill.begin();
			});
```

#### Replace with

```vala
			this.window.app.rpc.notification.connect(this.on_agent_notification);
```

#### Add — `on_agent_notification` after the `Dashboard` constructor

Insert this method after the constructor, still inside `Dashboard`. It refills the dashboard on the window thread.

```vala
		/**
		 * Refill the dashboard after an agent is accepted or removed.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_agent_notification(OLLMrpc.Notification notification)
		{
			var live = this.window.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_agent_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (!this.get_mapped()) {
				return;
			}
			if (notification.method != "event.agent") {
				return;
			}
			if (notification.action != "accepted" &&
				notification.action != "removed") {
				return;
			}
			this.fill.begin();
		}
```

#### 9. `controller/store/Monitoring/Issues.vala` — `controller.monitor_checked` handler

**Why:** A finished check updates the issues grid.

**Where:** `Issues` constructor `notification.connect`.

**Depends on:** §6.

#### Remove

```vala
			this.app.rpc.notification.connect((notification) => {
				if (notification.method != "controller.monitor_checked") {
					return;
				}
				var result = (Argus.Shared.SQT.MonitorState) notification.args.get(0).get_object();
				int id = (int) result.check_id;
				if (!this.pending.contains(id) || this.arrived.contains(id)) {
					return;
				}
				this.arrived.add(id);
				this.check_revision++;
				int64 left = 2 * GLib.TimeSpan.SECOND -
					(GLib.get_monotonic_time() - this.spin_from);
				// Keep the status spinner up for at least two seconds.
				if (left >= 1000) {
					GLib.Timeout.add((uint) (left / 1000), () => {
						this.apply(result);
						return GLib.Source.REMOVE;
					});
					return;
				}
				this.apply(result);
			});
```

#### Replace with

```vala
			this.app.rpc.notification.connect(this.on_checked_notification);
```

#### Add — `on_checked_notification` after the `Issues` constructor

Insert this method after the constructor, still inside `Issues`. It applies one finished check on the window thread.

```vala
		/**
		 * Apply one finished check from ''controller.monitor_checked''.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_checked_notification(OLLMrpc.Notification notification)
		{
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_checked_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notification.method != "controller.monitor_checked") {
				return;
			}
			var result = (Argus.Shared.SQT.MonitorState) notification.args.get(0).get_object();
			int id = (int) result.check_id;
			if (!this.pending.contains(id) || this.arrived.contains(id)) {
				return;
			}
			this.arrived.add(id);
			this.check_revision++;
			int64 left = 2 * GLib.TimeSpan.SECOND -
				(GLib.get_monotonic_time() - this.spin_from);
			// Keep the status spinner up for at least two seconds.
			if (left >= 1000) {
				GLib.Timeout.add((uint) (left / 1000), () => {
					this.apply(result);
					return GLib.Source.REMOVE;
				});
				return;
			}
			this.apply(result);
		}
```

#### 10. `controller/tab/Tasks.vala` — task notification handler

**Why:** Task list, stdin, stdout, stderr, and ended all paint the Tasks page.

**Where:** `notification.connect` in the Tasks constructor.

**Depends on:** §6.

#### Remove

```vala
			this.window.app.rpc.notification.connect((notification) => {
				switch (notification.method) {
					case "event.task":
					case "event.agent":
						if (!this.get_mapped()) {
							this.dirty = true;
							break;
						}
						if (this.store.busy) {
							this.dirty = true;
							break;
						}
						this.dirty = false;
						this.store.load();
						break;

					case "controller.stdin":
						if (this.watched_identifier < 1 || notification.args.size < 2 ||
							notification.args.get(0).get_int() != this.watched_identifier) {
							break;
						}
						var command_text = notification.args.get(1).get_string();
						if (command_text == "") {
							break;
						}
						Gtk.TextIter in_start;
						Gtk.TextIter in_end;
						term_view.buffer.get_bounds(out in_start, out in_end);
						if (term_view.buffer.get_text(in_start, in_end, false).has_prefix(command_text)) {
							break;
						}
						term_view.buffer.get_start_iter(out in_start);
						term_view.buffer.insert_with_tags_by_name(
							ref in_start, command_text, -1, "stdin");
						break;

					case "controller.stdout":
						if (this.watched_identifier < 1 || notification.args.size < 2 ||
							notification.args.get(0).get_int() != this.watched_identifier) {
							break;
						}
						Gtk.TextIter out_end;
						term_view.buffer.get_end_iter(out out_end);
						term_view.buffer.insert(
							ref out_end, notification.args.get(1).get_string(), -1);
						break;

					case "controller.stderr":
						if (this.watched_identifier < 1 || notification.args.size < 2 ||
							notification.args.get(0).get_int() != this.watched_identifier) {
							break;
						}
						Gtk.TextIter err_end;
						term_view.buffer.get_end_iter(out err_end);
						term_view.buffer.insert_with_tags_by_name(
							ref err_end, notification.args.get(1).get_string(), -1, "stderr");
						break;

					case "controller.ended":
						if (this.watched_identifier < 1 || notification.args.size < 1 ||
							notification.args.get(0).get_int() != this.watched_identifier) {
							break;
						}
						if (!this.get_mapped()) {
							this.dirty = true;
							break;
						}
						if (this.store.busy) {
							this.dirty = true;
							break;
						}
						this.dirty = false;
						this.store.load();
						break;

					default:
						break;
				}
			});
```

#### Replace with

```vala
			this.window.app.rpc.notification.connect(this.on_task_notification);
```

#### Add — `on_task_notification` after the `Tasks` constructor

Insert this method after the constructor, still inside `Tasks`. It paints task list and terminal output on the window thread.

```vala
		/**
		 * Apply one task or agent notification to the Tasks page.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_task_notification(OLLMrpc.Notification notification)
		{
			var live = this.window.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_task_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			switch (notification.method) {
				case "event.task":
				case "event.agent":
					if (!this.get_mapped()) {
						this.dirty = true;
						break;
					}
					if (this.store.busy) {
						this.dirty = true;
						break;
					}
					this.dirty = false;
					this.store.load();
					break;

				case "controller.stdin":
					if (this.watched_identifier < 1 || notification.args.size < 2 ||
						notification.args.get(0).get_int() != this.watched_identifier) {
						break;
					}
					var command_text = notification.args.get(1).get_string();
					if (command_text == "") {
						break;
					}
					Gtk.TextIter in_start;
					Gtk.TextIter in_end;
					term_view.buffer.get_bounds(out in_start, out in_end);
					if (term_view.buffer.get_text(in_start, in_end, false).has_prefix(command_text)) {
						break;
					}
					term_view.buffer.get_start_iter(out in_start);
					term_view.buffer.insert_with_tags_by_name(
						ref in_start, command_text, -1, "stdin");
					break;

				case "controller.stdout":
					if (this.watched_identifier < 1 || notification.args.size < 2 ||
						notification.args.get(0).get_int() != this.watched_identifier) {
						break;
					}
					Gtk.TextIter out_end;
					term_view.buffer.get_end_iter(out out_end);
					term_view.buffer.insert(
						ref out_end, notification.args.get(1).get_string(), -1);
					break;

				case "controller.stderr":
					if (this.watched_identifier < 1 || notification.args.size < 2 ||
						notification.args.get(0).get_int() != this.watched_identifier) {
						break;
					}
					Gtk.TextIter err_end;
					term_view.buffer.get_end_iter(out err_end);
					term_view.buffer.insert_with_tags_by_name(
						ref err_end, notification.args.get(1).get_string(), -1, "stderr");
					break;

				case "controller.ended":
					if (this.watched_identifier < 1 || notification.args.size < 1 ||
						notification.args.get(0).get_int() != this.watched_identifier) {
						break;
					}
					if (!this.get_mapped()) {
						this.dirty = true;
						break;
					}
					if (this.store.busy) {
						this.dirty = true;
						break;
					}
					this.dirty = false;
					this.store.load();
					break;

				default:
					break;
			}
		}
```

#### 11. `controller/tab/Register/Current.vala` — agent and pair handler

**Why:** `event.agent` and pair done reload the current agents page.

**Where:** `notification.connect` on that page.

**Depends on:** §6.

#### Remove

```vala
			this.window.app.rpc.notification.connect((notification) => {
				var refresh = notification.method == "event.agent";
				if (notification.method == "event.pair" && notification.action == "done") {
					refresh = true;
				}
				if (!refresh) {
					return;
				}
				if (!this.get_mapped()) {
					this.dirty = true;
					return;
				}
				if (this.store.busy) {
					this.dirty = true;
					return;
				}
				this.dirty = false;
				this.store.load();
			});
```

#### Replace with

```vala
			this.window.app.rpc.notification.connect(this.on_agent_notification);
```

#### Add — `on_agent_notification` after the `Current` constructor

Insert this method after the constructor, still inside `Current`. It reloads the current agents page on the window thread.

```vala
		/**
		 * Reload current agents after ''event.agent'' or pair done.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_agent_notification(OLLMrpc.Notification notification)
		{
			var live = this.window.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_agent_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			var refresh = notification.method == "event.agent";
			if (notification.method == "event.pair" && notification.action == "done") {
				refresh = true;
			}
			if (!refresh) {
				return;
			}
			if (!this.get_mapped()) {
				this.dirty = true;
				return;
			}
			if (this.store.busy) {
				this.dirty = true;
				return;
			}
			this.dirty = false;
			this.store.load();
		}
```

#### 12. `controller/tab/Register/Pending.vala` — pair and agent handler

**Why:** Pending registration rows change from those notifications.

**Where:** `notification.connect` on the pending page.

**Depends on:** §6.

#### Remove

```vala
			this.window.app.rpc.notification.connect((notification) => {
				if (notification.method == "event.pair" &&
					notification.action == "closed") {
					if (!this.window.register_page.bulk_on) {
						return;
					}
					this.window.registration_relay.stop();
					this.window.bulk_stamp++;
					this.queue.store.completion.clear();
					this.queue.clear();
					this.window.register_page.bulk_on = false;
					return;
				}
				if (notification.method == "event.agent" &&
					notification.action == "connected" &&
					notification.args.size >= 1) {
					var fp = notification.args.get(0).get_string();
					var row_at = 0;
					while (row_at < this.queue.store.items.size) {
						if (this.queue.store.items.get(row_at).fingerprint != fp) {
							row_at++;
							continue;
						}
						var pending_id = (int) this.queue.store.items.get(row_at).id;
						this.queue.store.completion.unset(pending_id);
						this.queue.store.drop(pending_id);
					}
					return;
				}
				if (notification.method != "event.pair") {
					return;
				}
				if ((notification.action == "stalled" ||
					notification.action == "resumed") &&
					notification.args.size >= 1) {
					var fp = notification.args.get(0).get_string();
					var status = "failed";
					if (notification.action == "resumed") {
						status = "pending agent completion";
					}
					for (var row_at = 0; row_at < this.queue.store.items.size; row_at++) {
						if (this.queue.store.items.get(row_at).fingerprint != fp) {
							continue;
						}
						var pending_id = (int) this.queue.store.items.get(row_at).id;
						this.queue.store.completion.set(pending_id, status);
						this.queue.store.picked.unset(pending_id);
						this.queue.store.items_changed((uint) row_at, 1, 1);
					}
					return;
				}
				if (notification.action == "auto") {
					if (notification.args.size < 1) {
						return;
					}
					this.show_auto(notification.args.get(0).get_boolean());
					return;
				}
				if (notification.action != "pending" &&
					notification.action != "completing") {
					return;
				}
				if (notification.args.size < 2) {
					return;
				}
				var id = (int64) notification.args.get(0).get_int();
				var ip = notification.args.get(1).get_string();
				var name = "";
				if (notification.args.size > 2) {
					name = notification.args.get(2).get_string();
				}
				if (notification.action == "completing") {
					this.queue.store.completion.set((int) id,
						"pending agent completion");
				}
				this.queue.add_machine(id, ip, name);
				if (notification.args.size > 3 && this.queue.store.items.size > 0) {
					this.queue.store.items.get(this.queue.store.items.size - 1).fingerprint =
							notification.args.get(3).get_string();
				}
				if (notification.args.size > 4 && this.queue.store.items.size > 0) {
					this.queue.store.items.get(this.queue.store.items.size - 1).again = 
							notification.args.get(4).get_boolean();
				}
			});
```

#### Replace with

```vala
			this.window.app.rpc.notification.connect(this.on_pair_notification);
```

#### Add — `on_pair_notification` after the `Pending` constructor

Insert this method after the constructor, still inside `Pending`. It updates pending registration rows on the window thread.

```vala
		/**
		 * Apply one pair or agent notification to the pending queue.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_pair_notification(OLLMrpc.Notification notification)
		{
			var live = this.window.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_pair_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notification.method == "event.pair" &&
				notification.action == "closed") {
				if (!this.window.register_page.bulk_on) {
					return;
				}
				this.window.registration_relay.stop();
				this.window.bulk_stamp++;
				this.queue.store.completion.clear();
				this.queue.clear();
				this.window.register_page.bulk_on = false;
				return;
			}
			if (notification.method == "event.agent" &&
				notification.action == "connected" &&
				notification.args.size >= 1) {
				var fp = notification.args.get(0).get_string();
				var row_at = 0;
				while (row_at < this.queue.store.items.size) {
					if (this.queue.store.items.get(row_at).fingerprint != fp) {
						row_at++;
						continue;
					}
					var pending_id = (int) this.queue.store.items.get(row_at).id;
					this.queue.store.completion.unset(pending_id);
					this.queue.store.drop(pending_id);
				}
				return;
			}
			if (notification.method != "event.pair") {
				return;
			}
			if ((notification.action == "stalled" ||
				notification.action == "resumed") &&
				notification.args.size >= 1) {
				var fp = notification.args.get(0).get_string();
				var status = "failed";
				if (notification.action == "resumed") {
					status = "pending agent completion";
				}
				for (var row_at = 0; row_at < this.queue.store.items.size; row_at++) {
					if (this.queue.store.items.get(row_at).fingerprint != fp) {
						continue;
					}
					var pending_id = (int) this.queue.store.items.get(row_at).id;
					this.queue.store.completion.set(pending_id, status);
					this.queue.store.picked.unset(pending_id);
					this.queue.store.items_changed((uint) row_at, 1, 1);
				}
				return;
			}
			if (notification.action == "auto") {
				if (notification.args.size < 1) {
					return;
				}
				this.show_auto(notification.args.get(0).get_boolean());
				return;
			}
			if (notification.action != "pending" &&
				notification.action != "completing") {
				return;
			}
			if (notification.args.size < 2) {
				return;
			}
			var id = (int64) notification.args.get(0).get_int();
			var ip = notification.args.get(1).get_string();
			var name = "";
			if (notification.args.size > 2) {
				name = notification.args.get(2).get_string();
			}
			if (notification.action == "completing") {
				this.queue.store.completion.set((int) id,
					"pending agent completion");
			}
			this.queue.add_machine(id, ip, name);
			if (notification.args.size > 3 && this.queue.store.items.size > 0) {
				this.queue.store.items.get(this.queue.store.items.size - 1).fingerprint =
						notification.args.get(3).get_string();
			}
			if (notification.args.size > 4 && this.queue.store.items.size > 0) {
				this.queue.store.items.get(this.queue.store.items.size - 1).again = 
						notification.args.get(4).get_boolean();
			}
		}
```

#### 13. `controller/Command.vala` — command output handler

**Why:** stdout, stderr, and ended update the command view.

**Where:** `notification.connect` in `run`.

**Depends on:** §6.

#### Remove

```vala
			this.app.rpc.notification.connect((notification) => {
				if (notification.method == "controller.ended") {
					this.ended();
					return;
				}
				if (notification.args.size < 2) {
					return;
				}
				var text = notification.args.get(1).get_string();
				if (notification.method == "controller.stdout") {
					this.stdout(text);
					return;
				}
				if (notification.method == "controller.stderr") {
					this.stderr(text);
				}
			});
```

#### Replace with

```vala
			this.app.rpc.notification.connect(this.on_output_notification);
```

#### Add — `on_output_notification` after `run`

Insert this method after `run`, still inside `Command`. It applies command output on the window thread.

```vala
		/**
		 * Apply one command stdout, stderr, or ended notification.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_output_notification(OLLMrpc.Notification notification)
		{
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_output_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notification.method == "controller.ended") {
				this.ended();
				return;
			}
			if (notification.args.size < 2) {
				return;
			}
			var text = notification.args.get(1).get_string();
			if (notification.method == "controller.stdout") {
				this.stdout(text);
				return;
			}
			if (notification.method == "controller.stderr") {
				this.stderr(text);
			}
		}
```

#### 14. `controller/dialog/Pairing.vala` — `event.pair` handler

**Why:** Pair pending, rejected, and done change the pairing dialog.

**Where:** `rpc.notification.connect` in `begin`.

**Depends on:** §6.

#### Remove

```vala
			rpc.notification.connect((notification) => {
				if (this.finished) {
					return;
				}
				if (notification.method != "event.pair") {
					return;
				}
				if (notification.action == "rejected") {
					this.note.label = "number rejected";
					return;
				}
				if (notification.action == "done") {
					this.finished = true;
					this.close();
					return;
				}
				if (notification.action != "pending") {
					return;
				}
				if (notification.args.size < 2 || !this.pairing) {
					return;
				}
				var id = (int64) notification.args.get(0).get_int();
				var ip = notification.args.get(1).get_string();
				var name = "";
				if (notification.args.size > 2) {
					name = notification.args.get(2).get_string();
				}
				if (this.listing) {
					this.queue.add_machine(id, ip, name);
					return;
				}
				this.listing = true;
				if (this.tick_id != 0) {
					GLib.Source.remove(this.tick_id);
					this.tick_id = 0;
				}
				this.generation++;
				this.pages.visible_child_name = "queue";
				this.queue.add_machine(id, ip, name);
			});
```

#### Replace with

```vala
			rpc.notification.connect(this.on_pair_notification);
```

#### Add — `on_pair_notification` after `begin`

Insert this method after `begin`, still inside `Pairing`. It updates the pairing dialog on the window thread.

```vala
		/**
		 * Apply one ''event.pair'' notification to the pairing dialog.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_pair_notification(OLLMrpc.Notification notification)
		{
			var live = this.window.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_pair_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (this.finished) {
				return;
			}
			if (notification.method != "event.pair") {
				return;
			}
			if (notification.action == "rejected") {
				this.note.label = "number rejected";
				return;
			}
			if (notification.action == "done") {
				this.finished = true;
				this.close();
				return;
			}
			if (notification.action != "pending") {
				return;
			}
			if (notification.args.size < 2 || !this.pairing) {
				return;
			}
			var id = (int64) notification.args.get(0).get_int();
			var ip = notification.args.get(1).get_string();
			var name = "";
			if (notification.args.size > 2) {
				name = notification.args.get(2).get_string();
			}
			if (this.listing) {
				this.queue.add_machine(id, ip, name);
				return;
			}
			this.listing = true;
			if (this.tick_id != 0) {
				GLib.Source.remove(this.tick_id);
				this.tick_id = 0;
			}
			this.generation++;
			this.pages.visible_child_name = "queue";
			this.queue.add_machine(id, ip, name);
		}
```

#### 15. `controller/tab/Rdp.vala` — relay notification handler

**Why:** Relay status, ticket, and ready update the Take Control page.

**Where:** `notification.connect` in the Rdp page constructor.

**Depends on:** §6.

#### Remove

```vala
			this.window.app.rpc.notification.connect((notification) => {
				if (notification.method == "relay.status" && notification.args.size >= 3) {
					var agent_id = notification.args.get(0).get_int();
					var state = (Argus.Rdp.State) notification.args.get(1).get_int();
					var attempt = notification.args.get(2).get_int();
					this.toast(agent_id, state, attempt);
					return;
				}
				if (notification.method == "relay.ticket" && notification.args.size >= 3) {
					var ticket_id = notification.args.get(0).get_int();
					var invite = notification.args.get(1).get_string();
					var password = notification.args.get(2).get_string();
					if (this.screens.has_key(ticket_id)) {
						var target = this.screens.get(ticket_id);
						target.invite = invite;
						target.ticket_pass = password;
					}
					if (this.armed.contains(ticket_id) || this.screens.has_key(ticket_id)) {
						this.ticket_invites.set(ticket_id, invite);
						this.ticket_passwords.set(ticket_id, password);
					}
					return;
				}
				if (notification.method != "relay.ready" || notification.args.size < 1) {
					return;
				}
				var id = notification.args.get(0).get_int();
				if (!this.screens.has_key(id)) {
					if (!this.armed.contains(id)) {
						return;
					}
					this.ready.add(id);
					return;
				}
				var screen = this.screens.get(id);
				if (screen.started) {
					return;
				}
				if (this.ticket_invites.has_key(id)) {
					screen.invite = this.ticket_invites.get(id);
					screen.ticket_pass = this.ticket_passwords.get(id);
				}
				screen.started = true;
				screen.begin();
				var label = this.status.get(id);
				if (label != null && screen.problem != "") {
					label.label = screen.problem;
					label.visible = true;
				}
			});
```

#### Replace with

```vala
			this.window.app.rpc.notification.connect(this.on_relay_notification);
```

#### Add — `on_relay_notification` after the `Rdp` constructor

Insert this method after the constructor, still inside `Rdp`. It updates Take Control on the window thread.

```vala
		/**
		 * Apply one relay status, ticket, or ready notification.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_relay_notification(OLLMrpc.Notification notification)
		{
			var live = this.window.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_relay_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notification.method == "relay.status" && notification.args.size >= 3) {
				var agent_id = notification.args.get(0).get_int();
				var state = (Argus.Rdp.State) notification.args.get(1).get_int();
				var attempt = notification.args.get(2).get_int();
				this.toast(agent_id, state, attempt);
				return;
			}
			if (notification.method == "relay.ticket" && notification.args.size >= 3) {
				var ticket_id = notification.args.get(0).get_int();
				var invite = notification.args.get(1).get_string();
				var password = notification.args.get(2).get_string();
				if (this.screens.has_key(ticket_id)) {
					var target = this.screens.get(ticket_id);
					target.invite = invite;
					target.ticket_pass = password;
				}
				if (this.armed.contains(ticket_id) || this.screens.has_key(ticket_id)) {
					this.ticket_invites.set(ticket_id, invite);
					this.ticket_passwords.set(ticket_id, password);
				}
				return;
			}
			if (notification.method != "relay.ready" || notification.args.size < 1) {
				return;
			}
			var id = notification.args.get(0).get_int();
			if (!this.screens.has_key(id)) {
				if (!this.armed.contains(id)) {
					return;
				}
				this.ready.add(id);
				return;
			}
			var screen = this.screens.get(id);
			if (screen.started) {
				return;
			}
			if (this.ticket_invites.has_key(id)) {
				screen.invite = this.ticket_invites.get(id);
				screen.ticket_pass = this.ticket_passwords.get(id);
			}
			screen.started = true;
			screen.begin();
			var label = this.status.get(id);
			if (label != null && screen.problem != "") {
				label.label = screen.problem;
				label.visible = true;
			}
		}
```

#### 16. `controller/cli/Pin.vala` — pair done handler

**Why:** Pair done prints the PIN result and quits the CLI loop.

**Where:** `notification.connect` in `run`.

**Depends on:** §6.

#### Remove

```vala
			this.app.rpc.notification.connect((notification) => {
				if (notification.method != "event.pair" || notification.action != "done") {
					return;
				}
				this.app.cli.print("Registration PIN has been used.\n");
				this.app.code = 0;
				this.app.loop.quit();
			});
```

#### Replace with

```vala
			this.app.rpc.notification.connect(this.on_pair_notification);
```

#### Add — `on_pair_notification` after `run`

Insert this method after `run`, still inside `Pin`. It finishes the PIN wait on the CLI main thread.

```vala
		/**
		 * Finish the PIN wait when pairing is done.
		 *
		 * A pool delivery is relayed onto the main thread first.
		 *
		 * @param notification server notification
		 */
		private void on_pair_notification(OLLMrpc.Notification notification)
		{
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_pair_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notification.method != "event.pair" || notification.action != "done") {
				return;
			}
			this.app.cli.print("Registration PIN has been used.\n");
			this.app.code = 0;
			this.app.loop.quit();
		}
```

#### 17. `controller/android/Window.vala` — `event.osquery` handler

**Why:** The Android window uses the same `event.osquery` reload. The hop is a no-op while that build still waits on the window thread.

**Where:** `notification.connect` after `show_link`.

**Depends on:** §6.

#### Remove

```vala
			this.app.rpc.notification.connect((notification) => {
				if (notification.method != "event.osquery") {
					return;
				}
				if (notification.args.size < 1 || notification.action == "") {
					return;
				}
				this.app.db_changed(
					notification.action,
					notification.args.get(0).get_int());
			});
```

#### Replace with

```vala
			this.app.rpc.notification.connect(this.on_osquery_notification);
```

#### Add — `on_osquery_notification` after the Android `Window` constructor

Insert this method after the constructor, still inside the Android `Window`. It reloads pages from `event.osquery` on the window thread.

```vala
		/**
		 * Reload open pages from one ''event.osquery'' notification.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_osquery_notification(OLLMrpc.Notification notification)
		{
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_osquery_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notification.method != "event.osquery") {
				return;
			}
			if (notification.args.size < 1 || notification.action == "") {
				return;
			}
			this.app.db_changed(
				notification.action,
				notification.args.get(0).get_int());
		}
```

#### 18. `controller/cli/Pin.vala` and `controller/Command.vala` — hop without `Session`

**Why:** `argusrm-controller-cli` compiles `Pin.vala` and `Command.vala`. It does not compile `Session.vala`. The hop only needs the window or CLI main context.

**Where:** `on_pair_notification` in `Pin.vala`, and `on_output_notification` in `Command.vala`.

**Depends on:** §13, §16.

#### Remove

```vala
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
```

#### Replace with

Same two methods. Drop the `Session` cast. Hop when this thread does not own the default main context, matching `Session.on_agent_notification`.

```vala
			if (!GLib.MainContext.default().is_owner()) {
```

### Phase 6 — `call` and `connect` wait on the pool ✅

- Why: `Gee.Promise.set_value` on the pool does not return while the window thread is inside `wait_async`. Hello can finish, then the next call never starts.
- Where: [`controller/Session.vala`](../../../controller/Session.vala).
- Depends on: Phase 3.

#### 19. `controller/Session.vala` — override `call` and `connect`

**Why:** `wait_response` starts `wait_async` on the caller thread. That wait must start on the same pool thread that later calls `set_value`.

**Where:** existing `call` override, and a new `connect` override immediately after it.

**Depends on:** Phase 3.

#### Remove — current `call`

```vala
		public override async OLLMrpc.Response call(
			OLLMrpc.Request request
		) throws GLib.Error {
			try {
				return yield base.call(request);
			} catch (GLib.Error e) {
				if (!this.connected) {
					if (this.link == Link.UP) {
						this.link = Link.WAITING;
					}
				}
				throw e;
			}
		}
```

#### Replace with — `call` hops the library wait onto the pool

```vala
		public override async OLLMrpc.Response call(
			OLLMrpc.Request request
		) throws GLib.Error {
			var on_pool = GLib.MainContext.get_thread_default() == this.pool.get_main_context();
			if (on_pool) {
				try {
					return yield base.call(request);
				} catch (GLib.Error e) {
					if (!this.connected) {
						if (this.link == Link.UP) {
							this.link = Link.WAITING;
						}
					}
					throw e;
				}
			}
			var done = new Gee.Promise<bool>();
			var reply = new OLLMrpc.Response();
			GLib.Error? fail = null;
			this.pool.push(() => {
				this.rpc_mutex.lock();
				this.pool.get_main_context().push_thread_default();
				var finished = false;
				this.call.begin(request, (obj, res) => {
					try {
						reply = this.call.end(res);
					} catch (GLib.Error e) {
						fail = e;
					}
					finished = true;
				});
				while (!finished) {
					this.pool.get_main_context().iteration(true);
				}
				this.pool.get_main_context().pop_thread_default();
				this.rpc_mutex.unlock();
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					done.set_value(true);
					return false;
				});
				hop.attach(GLib.MainContext.default());
			});
			yield done.future.wait_async();
			if (fail != null) {
				throw fail;
			}
			return reply;
		}

		/**
		 * Open the management TLS session.
		 *
		 * The window thread starts this. The hello wait runs on {@link pool}.
		 *
		 * @param hello_request first call after the socket opens
		 * @param boot optional local daemon boot, unused for the management TCP session
		 * @return true when hello succeeds
		 */
		public override async bool connect(
			OLLMrpc.Request hello_request,
			OLLMrpc.ClientBoot? boot = null
		) {
			var on_pool = GLib.MainContext.get_thread_default() == this.pool.get_main_context();
			if (on_pool) {
				return yield base.connect(hello_request, boot);
			}
			var done = new Gee.Promise<bool>();
			var opened = false;
			this.pool.push(() => {
				this.rpc_mutex.lock();
				this.pool.get_main_context().push_thread_default();
				var finished = false;
				this.connect.begin(hello_request, boot, (obj, res) => {
					opened = this.connect.end(res);
					finished = true;
				});
				while (!finished) {
					this.pool.get_main_context().iteration(true);
				}
				this.pool.get_main_context().pop_thread_default();
				this.rpc_mutex.unlock();
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					done.set_value(opened);
					return false;
				});
				hop.attach(GLib.MainContext.default());
			});
			try {
				return yield done.future.wait_async();
			} catch (GLib.Error e) {
				this.connect_error = e.message;
				return false;
			}
		}
```

### Phase 5 — desktop verify ✅

- Why: the hang is selecting Assets and Monitoring rows.
- Where: Linux desktop `argusrm-controller`.
- Depends on: Phases 1–4.

- Select a machine on Assets → Machines. The window still redraws while `MachineGeneral.detail` is in flight.
- Select an Active Issue. The window still redraws while `Script.resolutions` is in flight.
- `~/.cache/argusrm/controller.log` still shows `id=` then `replied id=`.
- A notification such as `event.agent` still reloads the open page.

### LLM

- ℹ️ Desktop controller log is `~/.cache/argusrm/controller.log`.
- ℹ️ Blocking wait is `OLLMchat/libocrpc/Client/TlsSession.vala` `send_head`.
- ℹ️ Earlier freeze with no timeout: 2026-12-03-FIXED-controller-rpc-blocks-ui.md.
- ✔️ A `Gee.Promise` wait started on the main thread still ran its callback on that thread when another thread called `set_value`.
- ℹ️ `flush_async` inside `base.send_head` needs the pool thread to iterate `pool.get_main_context()`. Phase 3 does that.
- ℹ️ GTK `send_head` pushes the wait onto `pool` and returns early. Only the pool thread yields `base.send_head()`.
- ℹ️ `ThreadPoolScheduler` may use more than one thread. `rpc_mutex` keeps one parse at a time.
- ℹ️ `connect` still arms the first idle timeout on the window thread. `send_head` re-arms that timeout on the pool.
- ℹ️ `controller/Rdp/Viewer.vala` listens on a relay `TlsClient`, not the management session.
- 🚫 Do not edit `OLLMchat/libocrpc`.
- 🚫 Do not move Argus store `load` methods onto Dex in this report. The freeze under review is the TLS wait.
- 🚫 Do not change `docs/rpc-commands.md`. The wire calls stay the same.
- 🚫 Do not drive the desktop window with click automation.
- ℹ️ Each management `notification` lambda is a named method such as `on_agent_notification`. The window-thread hop is inlined at the top of that method. The idle source calls the same method again.
- ✔️ Phases 1–4 source edits are in the tree.
- ⏳ `ninja -C build` stopped on `argusrm-controller-cli`:
  - `cli/Pin.vala:106` `The type name Argus.Controller.Session could not be found`
  - `Command.vala:98` same error
  - That CLI target does not compile `Session.vala`.
- ⏳ Desktop `argusrm-controller` compile and the hang check are unverified.
- ✔️ `Session` pool, mutex, `send_head`, and `disconnect` no longer sit behind `#if LINUX`. `controller/meson.build` links `libdex-1` for every host.
- ℹ️ The Android sysroot pkg-config list in this tree has no `libdex-1`.
- 🔷 Libdex Pixie packages are published. The Android build should include those.
- ℹ️ `release.pins` `1.261224` now lists `libdex` `1.2.1` and `libucontext` `1.5.2`. `libdex-1.so` needs `libucontext.so`.
- ✔️ Android Pixie files now name `libdex` and `libucontext`. `fetch-pixie-deps.sh` unpacked `libdex` `1.2.1` and `libucontext` `1.5.2`.
- ⏳ `fetch-pixie-deps.sh` stopped: Pixie sysroot is missing `libdex-1.vapi`. The published `libdex-arm-v31-1.2.1.pixie` has headers, `libdex-1.pc`, and `libdex-1.so`. It has no `share/vala/vapi`.
- ⏳ After that change, `ninja -C build` still stopped on `argusrm-controller-cli` with the same `Argus.Controller.Session` errors in `Pin.vala` and `Command.vala`.
- ✔️ `Pin.vala` and `Command.vala` hop on `!GLib.MainContext.default().is_owner()` with no `Session` cast. `argusrm-controller-cli` linked.
- ⏳ `ninja -C build` then stopped on `controller/tab/Tasks.vala`: `The name term_view does not exist in the context of Argus.Controller.Tab.Tasks.on_task_notification`. That name was a constructor local in the old lambda.
- ℹ️ The previous stop followed the build-failure rule: report the first remaining error and wait.
- ✔️ `Tasks.term_view` is a page field. `on_task_notification` appends live stdin, stdout, and stderr on `this.term_view`.
- ✔️ `ninja -C build` linked `controller/argusrm-controller`.
- ⏳ Phase 5 hang check is unverified. Desktop click automation is out of scope.
- ℹ️ After hello, `issue_call` queued `ScriptRepository.list` id=2 and 13 more calls. None of those ids appear as `TlsSession` `id=` sends.
- ℹ️ `Dex.ThreadPoolScheduler.get_main_context()` on the window thread returns the default context. On a pool worker it returns that worker context.
- ℹ️ `GLib.Timeout.add` and `GLib.Idle.add` from a pool worker attach to the default context, not the worker context.
- ℹ️ Nested `iteration` on a worker context dispatched a `GTask` callback and a timeout source. It did not dispatch an idle source attached to that worker context.
- ⏳ `send_head` debug is in the tree to see whether the pool wait finishes after hello.
- ✔️ Headless `Gee.Promise` probe: window-thread `wait_async` resumes when the pool calls `set_value`, and `set_value` returns only after the window loop quits.
- ✔️ Headless `Gee.Promise` probe: pool-thread `wait_async` plus pool-thread `set_value` returns at once.
- ✔️ Headless `TlsSession` probe with Dex `send_head`: hello replies, then ping never sends.
- ⏳ `ninja -C build` stopped on `controller/Session.vala:244`: `The type name OLLMrpc.Client.ClientBoot could not be found`.
- ✔️ `connect` uses `OLLMrpc.ClientBoot`. `ninja -C build` linked `controller/argusrm-controller`.
- ✔️ Headless hop probe: hello `id=1` and ping `id=2` both reply. `connect opened=true`. `ping ok`.
- ⏳ Phase 5 hang check is unverified. A new desktop controller log needs a user run.
- ℹ️ `call` and `connect` hop the library wait onto the pool, then complete a window-thread promise from a window-thread idle.
- ✅ 2026-12-26: User asked to close this report. Desktop hang check was not re-run from this session.
