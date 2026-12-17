# The controller reconnect loop can live on its own session

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Can we investigate extending the socket session, putting our own little wrapper there, and moving the connection checks into it?
- 🔷 Is that feasible?
- 🔷 Create a bug report about that.
- 🔷 The extra methods are not wanted. `attempt` is the one that should exist, and it should be asynchronous.
- 🔷 `greeted` stays on the RPC class and is public. That is how callers read the hello daemon.
- 🔷 Pull back the change that stored that daemon on the application.
- 🔷 The windows should lose the connection check itself. The timer, the reconnect fields, and `check_connection` come out.
- 🔷 Do not add this to the RPC library. The wrapper is how that library stays unchanged.
- 🔷 The window removals have to be the code itself. A sentence that says the method goes is not a removal.

### Success scenario

- One controller type owns the retry schedule.
- The hello daemon is `greeted` on the session that connected.
- The application does not keep a second copy.
- The desktop still dials again immediately when the link first drops, then waits 30 seconds after a failed dial.
- Android still dials again immediately when the link first drops, then waits 5 seconds after a failed dial.
- Reconnect, and the Android title press, still skip that wait.
- A drop still shows Offline, shows Reconnect, and selects the dashboard when another page was open.
- A restored link still refreshes bulk registration.
- Callers that need the server version read `greeted` on the controller session.
- The desktop still stops the office registration relay on a drop, and still toasts an open remote desktop.
- Switching company, opening the sample company, or deregistering does not leave the old session dialing.
- The sample company still does not open a socket.
- The command-line deregister path still uses a plain socket session.

### Current behavior

- What you asked
  - Extend the socket session with a small wrapper.
  - Move the connection checks into that wrapper.
  - Say whether that is feasible, and write it up as a report.
- This turn
  - Read the desktop and Android `check_connection` methods, the startup session construction, and the socket session types those calls sit on.
  - No product code changed.
- What you said about the draft
  - Drop the extra methods. `attempt` is the one method, and it is async.
  - Keep `greeted` on our session as a public property.
  - Stop storing that daemon on the application.
  - Take the connection poll, its fields, and `check_connection` out of both windows.
  - Leave the RPC library alone. The wrapper is the reason for that.
  - Show the window deletions as the code, not as a sentence about the code.

### Codebase observed behavior

- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) opens the management link as a `TlsSession`, with resume and the library reconnect flag on.
  - `app.rpc` is then that object.
  - A second `RPC-Daemon.hello` copies the daemon into `server_response`, because `connect` returns only a bool.

```vala
var rpc = new OLLMrpc.Client.TlsSession(
	"tcp://" + host + ":" + server.port.to_string()) {
	live_handles = true,
	call_timeout_seconds = 5,
	force_localhost_tls = true,
	allow_resume = true,
	allow_reconnect = true
};
```

- `OLLMchat/libocrpc/Client/Session.vala` `finish_hello` already builds that `OLLMrpc.Daemon` and then drops it.
  - The same method compares the version and stores `session_uuid`.
- [`controller/Application.vala`](../../controller/Application.vala) and [`controller/android/Application.vala`](../../controller/android/Application.vala) keep the copy as `server_response`.
  - [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala) assigns it to `task.peer`.
  - [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) compares it with `0.1.154`.

- `OLLMchat/libocrpc/Client/TlsSession.vala` extends `SocketSession` and overrides `connect` and `disconnect`.
  - The TCP handshake, the certificate check, and the TLS read loop live in that override.
- `OLLMchat/libocrpc/Client/Session.vala` `allow_reconnect` redials inside `socket_lost` up to three times, then calls `disconnect`.
  - `connected` stays true through those three tries.
  - In-flight calls are parked and sent again if a try succeeds.
- [`controller/Window.vala`](../../controller/Window.vala) `check_connection` runs once a second.
  - It paints the title, the Reconnect button, the dashboard jump, the registration relay, and the remote-desktop toasts.
  - The first time `connected` becomes false it dials immediately.
  - A failed dial waits 30 seconds.
  - The Reconnect button clears that wait.
  - The dial is `disconnect`, then `connect` of `RPC-Daemon.hello`, then a second hello into `server_response`.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) `check_connection` is the same loop.
  - The wait is 5 seconds.
  - A press on the offline title clears that wait.
  - It does not stop the registration relay and it does not toast remote desktops.
  - A failed dial logs `management reconnect failed` with the socket path.
- [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala) is already a `SocketSession` subclass stored in the same `app.rpc` property.
  - `connect` marks it connected and does not dial.
- [`controller/Application.vala`](../../controller/Application.vala) still constructs a plain `SocketSession` for local deregister.
  - That path has no window and no one-second check.
- These call `rpc.disconnect()` while a window can still be watching:
  - [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) before it replaces `app.rpc`
  - [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) on deregister, and on leaving the sample company
  - [`controller/Demo/Setup.vala`](../../controller/Demo/Setup.vala) and [`controller/android/Demo/Setup.vala`](../../controller/android/Demo/Setup.vala) before they install the sample session

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Feasible. The wrapper subclasses `TlsSession`, which is the `SocketSession` the live controller already holds.

- `app.rpc` stays a `SocketSession`.
  - The sample company and the local deregister path still assign into it.
- The library still does its three immediate redials.
  - The wrapper starts only when those have finished and `disconnect` runs.
- The first drop dials immediately.
  - A failed dial waits, 30 seconds on the desktop and 5 on Android.
- The windows keep every Gtk update.
  - They listen for a signal instead of polling.
- `attempt` is the only new method.
  - `watch`, `quiet`, `retry`, and `arm` are not methods.
  - Callers set `watching` and `pause`, then call `attempt`.
- `greeted` is a public property on `Argus.Controller.Session`.
  - `connect` on that class stores the daemon after the library hello.
  - The RPC library is not edited.
- `Application.server_response` is removed.
  - Readers use the controller session.
- Both windows lose the poll.
  - `connection_check_id`, `reconnecting`, `next_reconnect`, and `check_connection` come out.
  - The one-second timeout, the wait arithmetic, and the second hello come out with them.

### Phase 1 — Add the controller session

The new type is compiled for the desktop and for Android. `disconnect` starts `attempt` when the window still wants the link. A failed `attempt` waits, then starts again. Setting `watching` false is what stops that. The Reconnect button and the Android title press call `attempt` themselves, which cancels a wait already scheduled.

#### [`controller/meson.build`](../../controller/meson.build)

#### Add

```meson
	'Session.vala',
```

Add that name in the shared `sources = files(` list, beside `dialog/Bootstrap.vala`.

#### [`docs/meson.build`](../../docs/meson.build)

#### Add

```meson
  '../controller/Session.vala',
```

Add that path in the controller valadoc list.

#### [`controller/Session.vala`](../../controller/Session.vala)

#### Add

```vala
namespace Argus.Controller
{
	/**
	 * Management-server session for one controller window.
	 *
	 * Startup still constructs this with the same TLS flags as
	 * today. The window sets {@link watching} while it wants the
	 * link kept up. {@link attempt} dials. A failed dial waits
	 * {@link pause} seconds, then dials again. {@link greeted}
	 * is the hello daemon from the last {@link connect}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var session = new Argus.Controller.Session("tcp://10.0.0.8:9090");
	 * session.pause = 30;
	 * session.watching = true;
	 * session.attempt.begin();
	 * }}}
	 */
	public class Session : OLLMrpc.Client.TlsSession
	{
		/**
		 * True while the open window wants this session kept up.
		 *
		 * Set this false before {@link disconnect} when the
		 * window is leaving this server.
		 */
		public bool watching { get; set; default = false; }
		/**
		 * Seconds to wait after a failed dial.
		 *
		 * The desktop sets 30. Android sets 5.
		 */
		public int pause { get; set; default = 30; }
		/**
		 * True while {@link attempt} is in flight.
		 */
		public bool dialing { get; private set; default = false; }
		/**
		 * The link painted by the window.
		 *
		 * ''connected'' follows {@link OLLMrpc.Client.Session.connected}.
		 * ''dialing'' is true only while a retry dial is in flight.
		 */
		public signal void state(bool connected, bool dialing);
		/**
		 * Daemon from the hello that followed the last
		 * successful {@link connect}.
		 *
		 * Empty until that hello returns a daemon.
		 */
		public OLLMrpc.Daemon greeted { get; set; default = new OLLMrpc.Daemon(); }
		private uint pause_id = 0;

		/**
		 * @param endpoint ''tcp://'' host and port
		 */
		public Session(string endpoint)
		{
			base(endpoint);
		}

		/**
		 * A finished library redial gives up here.
		 *
		 * The first drop dials at once. {@link attempt} sets
		 * {@link dialing} before it disconnects, so that call
		 * does not dial a second time.
		 */
		public override void disconnect()
		{
			base.disconnect();
			if (!this.watching || this.dialing) {
				return;
			}
			this.attempt.begin();
		}

		/**
		 * Open the link and store the hello daemon.
		 *
		 * The library hello does not hand the daemon back.
		 * This asks again and keeps it on {@link greeted}.
		 * Bootstrap and both windows drop their own copies
		 * of that second ask.
		 *
		 * @param hello_request the first hello
		 * @param boot ignored on this TCP session
		 * @return true when the library hello succeeded
		 */
		public override async bool connect(
			OLLMrpc.Request hello_request,
			OLLMrpc.ClientBoot? boot = null
		) {
			var opened = yield base.connect(hello_request, boot);
			if (!opened) {
				return false;
			}
			try {
				var response = yield this.call(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				});
				if (response.error != null) {
					return true;
				}
				if (!response.retval.holds(typeof(OLLMrpc.Daemon))) {
					return true;
				}
				this.greeted = (OLLMrpc.Daemon) response.retval.get_object();
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
			}
			return true;
		}

		/**
		 * Dial the management server again.
		 *
		 * The first drop, the Reconnect button, and the Android
		 * title press all call this. A dial already in flight
		 * stays in flight. A wait already scheduled is cancelled.
		 * {@link connect} stores {@link greeted}.
		 */
		public async void attempt()
		{
			if (this.dialing || !this.watching || this.connected) {
				return;
			}
			if (this.pause_id != 0) {
				GLib.Source.remove(this.pause_id);
				this.pause_id = 0;
			}
			this.dialing = true;
			this.state(false, true);
			this.disconnect();
			var opened = false;
			try {
				opened = yield this.connect(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				});
			} catch (GLib.Error e) {
#if ANDROID
				GLib.warning("management reconnect failed %s %s",
					this.socket_path,
					this.connect_error != "" ? this.connect_error : e.message);
#else
				GLib.debug("%s", e.message);
#endif
			}
			this.dialing = false;
			if (!this.watching) {
				return;
			}
			if (opened) {
				this.state(true, false);
				return;
			}
			this.state(false, false);
			this.pause_id = GLib.Timeout.add_seconds((uint) this.pause, () => {
				this.pause_id = 0;
				this.attempt.begin();
				return false;
			});
		}
	}
}
```

### Phase 2 — Open that session, and stop it before a replace

`connect` fills `greeted`. Bootstrap does not send a second hello.

Every site that drops a live session sets `watching` false first. A sample-company session is not this type, so the cast does nothing and `disconnect` runs as it does today.

#### [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala)

#### Replace with

```vala
			var rpc = new Argus.Controller.Session(
				"tcp://" + host + ":" + server.port.to_string()) {
				live_handles = true,
				call_timeout_seconds = 5,
				force_localhost_tls = true,
				allow_resume = true,
				allow_reconnect = true
			};
```

#### Replace with

```vala
				if (replace) {
					var old = app.rpc as Argus.Controller.Session;
					if (old != null) {
						old.watching = false;
					}
					app.rpc.disconnect();
				}
```

#### [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala)

On deregister, and on leaving the sample company, set `watching` false before `disconnect`.

#### Replace with

```vala
					var old = this.window.app.rpc as Argus.Controller.Session;
					if (old != null) {
						old.watching = false;
					}
					this.window.app.rpc.disconnect();
```

Use that in both hold-button handlers. The sample-company handler keeps its `rpc != null` guard around it.

#### [`controller/Demo/Setup.vala`](../../controller/Demo/Setup.vala)

#### Replace with

```vala
				if (replace && app.rpc != null) {
					var old = app.rpc as Argus.Controller.Session;
					if (old != null) {
						old.watching = false;
					}
					app.rpc.disconnect();
				}
```

#### [`controller/android/Demo/Setup.vala`](../../controller/android/Demo/Setup.vala)

#### Replace with

```vala
				if (this.app.running_window && this.app.rpc != null) {
					var old = this.app.rpc as Argus.Controller.Session;
					if (old != null) {
						old.watching = false;
					}
					this.app.rpc.disconnect();
				}
```

#### [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala)

#### Remove

```vala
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

### Phase 3 — Read the daemon from the controller session

#### [`controller/Application.vala`](../../controller/Application.vala) and [`controller/android/Application.vala`](../../controller/android/Application.vala)

#### Remove

```vala
		/**
		 * Server response from the last hello.
		 */
		public OLLMrpc.Daemon server_response { get; set; default = new OLLMrpc.Daemon(); }
```

#### [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala)

#### Replace with

```vala
			task.peer = new OLLMrpc.Daemon();
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null) {
				task.peer = live.greeted;
			}
```

`task.peer` stays the empty daemon it already is when the cast misses. That is the sample company.

#### [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala)

The row button and the Upgrade all button each compare the daemon.

An empty daemon still fails the compare. That is the sample company, which has no controller session.

#### Replace with

```vala
					var daemon = new OLLMrpc.Daemon();
					var live = this.app.rpc as Argus.Controller.Session;
					if (live != null) {
						daemon = live.greeted;
					}
					if (daemon.compare("0.1.154", 3) < 0) {
```

```vala
				var daemon = new OLLMrpc.Daemon();
				var live = this.app.rpc as Argus.Controller.Session;
				if (live != null) {
					daemon = live.greeted;
				}
				if (daemon.compare("0.1.154", 3) < 0) {
```

### Phase 4 — Take the connection check out of both windows

`check_bulk_open` stays. `was_connected` stays. The desktop also keeps `told_offline` and `told_wait`. Those still drive the title, the button, the dashboard jump, the relay, and the toasts, from `state` instead of a one-second poll.

The sample company never becomes this session. Its button stays hidden, and its title stays the version string set when the window is built.

#### [`controller/Window.vala`](../../controller/Window.vala)

#### Add

```vala
		private Argus.Controller.Session session;
```

#### Remove

```vala
		private uint connection_check_id = 0;
		private bool reconnecting = false;
```

```vala
		private int64 next_reconnect = 0;
```

```vala
			this.dashboard.reconnect.clicked.connect(() => {
				if (this.reconnecting || this.app.rpc == null
					|| this.app.rpc.connected) {
					return;
				}
				this.next_reconnect = 0;
				this.was_connected = true;
				this.dashboard.reconnect.sensitive = false;
				this.dashboard.reconnect.label = "Reconnecting...";
				this.title_label.label = "Reconnecting...";
			});
```

```vala
				if (this.connection_check_id != 0) {
					GLib.Source.remove(this.connection_check_id);
					this.connection_check_id = 0;
				}
```

```vala
			this.connection_check_id = GLib.Timeout.add_seconds(1, this.check_connection);
```

```vala
		/**
		 * Show whether the server connection is open, and open it
		 * again after it drops.
		 *
		 * This runs once a second and sets the sidebar title.
		 * A dropped connection clears the right-hand page back to
		 * the Dashboard and shows Reconnect. A failed open waits
		 * thirty seconds before the next try. Reconnect skips that
		 * wait.
		 *
		 * @return true while this window is open
		 */
		private bool check_connection()
		{
			if (this.closed) {
				this.connection_check_id = 0;
				return false;
			}
			var rpc = this.app.rpc;
			var connected = rpc != null && rpc.connected;
			this.dashboard.reconnect.visible = !connected;
			this.dashboard.reconnect.sensitive = !this.reconnecting;
			this.dashboard.reconnect.label = this.reconnecting
				? "Reconnecting..."
				: "Reconnect";
			if (!connected && this.was_connected
				&& this.pages.visible_child_name != "dashboard") {
				this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
			}
			if (!connected && this.was_connected) {
				this.registration_relay.stop();
			}
			if (connected) {
				this.title_label.label = "Argus RM Controller " + Argus.VERSION;
				this.title_label.css_classes = { "title" };
				if (this.told_offline) {
					foreach (var agent_id in this.rdp.screens.keys) {
						this.rdp.toast(agent_id, Argus.Rdp.State.SUCCESS_SERVER_RECONNECTED, 0);
					}
					this.told_offline = false;
					this.told_wait = false;
				}
			} else {
				this.title_label.label = this.reconnecting
					? "Reconnecting..."
					: "Offline";
				this.title_label.css_classes = { "title", "offline-title" };
				if (!this.told_offline) {
					foreach (var agent_id in this.rdp.screens.keys) {
						this.rdp.toast(agent_id, Argus.Rdp.State.RETRY_SERVER_DISCONNECTED, 1);
					}
					this.told_offline = true;
				}
			}
			if (connected || rpc == null || this.reconnecting) {
				if (connected && !this.was_connected) {
					this.check_bulk_open.begin();
				}
				if (connected) {
					this.was_connected = true;
				}
				return true;
			}
			var now = GLib.get_monotonic_time();
			if (!this.was_connected && now < this.next_reconnect) {
				if (!this.told_wait) {
					foreach (var agent_id in this.rdp.screens.keys) {
						this.rdp.toast(agent_id, Argus.Rdp.State.RETRY_SERVER_CONNECT_REFUSED, 1);
					}
					this.told_wait = true;
				}
				return true;
			}
			this.told_wait = false;
			this.was_connected = false;
			/* Monotonic time is microseconds. Try the connection again in 30 seconds. */
			this.next_reconnect = now + (int64) 30 * 1000000;
			this.reconnecting = true;
			this.title_label.label = "Reconnecting...";
			this.dashboard.reconnect.sensitive = false;
			this.dashboard.reconnect.label = "Reconnecting...";
			rpc.disconnect();
			rpc.connect.begin(new OLLMrpc.Request() {
				method = "RPC-Daemon.hello",
				args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
			}, null, (obj, res) => {
				this.reconnecting = false;
				if (this.closed) {
					return;
				}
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
			});
			return true;
		}
```

#### Replace with

```vala
			this.dashboard.reconnect.clicked.connect(() => {
				if (this.session == null) {
					return;
				}
				this.session.attempt.begin();
			});
```

```vala
			var session = this.app.rpc as Argus.Controller.Session;
			if (session != null) {
				this.session = session;
				session.state.connect(this.show_link);
				session.pause = 30;
				session.watching = true;
			}
```

#### Add

```vala
		private void show_link(bool connected, bool dialing)
		{
			this.dashboard.reconnect.visible = !connected;
			this.dashboard.reconnect.sensitive = !dialing;
			if (dialing) {
				this.dashboard.reconnect.label = "Reconnecting...";
			}
			if (!dialing) {
				this.dashboard.reconnect.label = "Reconnect";
			}
			if (!connected && this.was_connected &&
				this.pages.visible_child_name != "dashboard") {
				this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
			}
			if (!connected && this.was_connected) {
				this.registration_relay.stop();
			}
			if (!connected && this.was_connected && !this.told_offline) {
				foreach (var agent_id in this.rdp.screens.keys) {
					this.rdp.toast(agent_id,
						Argus.Rdp.State.RETRY_SERVER_DISCONNECTED, 1);
				}
				this.told_offline = true;
			}
			if (!connected && this.was_connected) {
				this.was_connected = false;
			}
			if (connected) {
				this.title_label.label = "Argus RM Controller " + Argus.VERSION;
				this.title_label.css_classes = { "title" };
			}
			if (connected && this.told_offline) {
				foreach (var agent_id in this.rdp.screens.keys) {
					this.rdp.toast(agent_id,
						Argus.Rdp.State.SUCCESS_SERVER_RECONNECTED, 0);
				}
				this.told_offline = false;
				this.told_wait = false;
			}
			if (connected && !this.was_connected) {
				this.check_bulk_open.begin();
			}
			if (connected) {
				this.was_connected = true;
			}
			if (!connected && dialing) {
				this.title_label.label = "Reconnecting...";
				this.title_label.css_classes = { "title", "offline-title" };
				this.told_wait = false;
			}
			if (!connected && !dialing) {
				this.title_label.label = "Offline";
				this.title_label.css_classes = { "title", "offline-title" };
			}
			if (!connected && !dialing && !this.told_wait && !this.was_connected) {
				foreach (var agent_id in this.rdp.screens.keys) {
					this.rdp.toast(agent_id,
						Argus.Rdp.State.RETRY_SERVER_CONNECT_REFUSED, 1);
				}
				this.told_wait = true;
			}
		}
```

#### Replace with

```vala
			this.close_request.connect(() => {
				this.closed = true;
				if (this.session != null) {
					this.session.state.disconnect(this.show_link);
					this.session.watching = false;
				}
				if (this.leaving) {
					return false;
				}
				this.app.quit();
				return false;
			});
```

#### [`controller/android/Window.vala`](../../controller/android/Window.vala)

#### Add

```vala
		private Argus.Controller.Session session;
```

#### Remove

```vala
		private uint connection_check_id = 0;
		private bool reconnecting = false;
```

```vala
		private int64 next_reconnect = 0;
```

```vala
				if (this.connection_check_id != 0) {
					GLib.Source.remove(this.connection_check_id);
					this.connection_check_id = 0;
				}
```

```vala
			this.close_request.connect(() => {
				this.closed = true;
				if (this.connection_check_id != 0) {
					GLib.Source.remove(this.connection_check_id);
					this.connection_check_id = 0;
				}
				if (this.leaving) {
					return false;
				}
				this.app.quit();
				return false;
			});
```

```vala
		public void unload()
		{
			if (this.connection_check_id != 0) {
				GLib.Source.remove(this.connection_check_id);
				this.connection_check_id = 0;
			}
			this.reconnecting = false;
			this.was_connected = true;
			this.next_reconnect = 0;
```

```vala
		public void open(
			Argus.Controller.SQT.Server server,
			string host
		) {
			if (this.connection_check_id != 0) {
				GLib.Source.remove(this.connection_check_id);
				this.connection_check_id = 0;
			}
			this.reconnecting = false;
			this.was_connected = true;
			this.next_reconnect = 0;
```

```vala
			var offline_retry = new Gtk.GestureClick();
			offline_retry.released.connect(() => {
				if (this.app.rpc == null || this.app.rpc.connected
					|| this.reconnecting) {
					return;
				}
				this.next_reconnect = 0;
				this.was_connected = true;
			});
			this.title_label.add_controller(offline_retry);
```

```vala
			this.dashboard.reconnect.clicked.connect(() => {
				if (this.reconnecting || this.app.rpc == null
					|| this.app.rpc.connected) {
					return;
				}
				this.next_reconnect = 0;
				this.was_connected = true;
				this.dashboard.reconnect.sensitive = false;
				this.dashboard.reconnect.label = "Reconnecting...";
				this.title_label.label = "Reconnecting...";
			});
```

```vala
			this.connection_check_id = GLib.Timeout.add_seconds(1, this.check_connection);
```

```vala
		/**
		 * Show whether the server connection is open, and open it
		 * again after it drops.
		 *
		 * A dropped connection clears the content page back to the
		 * Dashboard and shows Reconnect. Reconnect skips the
		 * five-second pause.
		 *
		 * @return true while this window is open
		 */
		private bool check_connection()
		{
			if (this.closed) {
				this.connection_check_id = 0;
				return false;
			}
			var rpc = this.app.rpc;
			var connected = rpc != null && rpc.connected;
			this.dashboard.reconnect.visible = !connected;
			this.dashboard.reconnect.sensitive = !this.reconnecting;
			this.dashboard.reconnect.label = this.reconnecting
				? "Reconnecting..."
				: "Reconnect";
			if (!connected && this.was_connected
				&& this.pages.visible_child_name != "dashboard") {
				this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
			}
			if (connected) {
				this.title_label.label = "Argus RM Controller " + Argus.VERSION;
				this.title_label.css_classes = { "title" };
			}
			if (!connected) {
				this.title_label.label = this.reconnecting
					? "Reconnecting..."
					: "Offline";
				this.title_label.css_classes = { "title", "offline-title" };
			}
			if (connected || rpc == null || this.reconnecting) {
				if (connected && !this.was_connected) {
					this.check_bulk_open.begin();
				}
				if (connected) {
					this.was_connected = true;
				}
				return true;
			}
			var now = GLib.get_monotonic_time();
			if (!this.was_connected && now < this.next_reconnect) {
				return true;
			}
			this.was_connected = false;
			/* Monotonic time is microseconds. Retry every 5 seconds on Android. */
			this.next_reconnect = now + (int64) 5 * 1000000;
			this.reconnecting = true;
			this.title_label.label = "Reconnecting...";
			this.dashboard.reconnect.sensitive = false;
			this.dashboard.reconnect.label = "Reconnecting...";
			rpc.disconnect();
			rpc.connect.begin(new OLLMrpc.Request() {
				method = "RPC-Daemon.hello",
				args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
			}, null, (obj, res) => {
				this.reconnecting = false;
				if (this.closed) {
					return;
				}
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
			});
			return true;
		}
```

#### Replace with

```vala
			var offline_retry = new Gtk.GestureClick();
			offline_retry.released.connect(() => {
				if (this.session == null) {
					return;
				}
				this.session.attempt.begin();
			});
			this.title_label.add_controller(offline_retry);
```

```vala
			this.dashboard.reconnect.clicked.connect(() => {
				if (this.session == null) {
					return;
				}
				this.session.attempt.begin();
			});
```

```vala
			if (this.session != null) {
				this.session.state.disconnect(this.show_link);
				this.session.watching = false;
				this.session = null;
			}
			var session = this.app.rpc as Argus.Controller.Session;
			if (session != null) {
				this.session = session;
				session.state.connect(this.show_link);
				session.pause = 5;
				session.watching = true;
			}
```

#### Add

```vala
		private void show_link(bool connected, bool dialing)
		{
			this.dashboard.reconnect.visible = !connected;
			this.dashboard.reconnect.sensitive = !dialing;
			if (dialing) {
				this.dashboard.reconnect.label = "Reconnecting...";
			}
			if (!dialing) {
				this.dashboard.reconnect.label = "Reconnect";
			}
			if (!connected && this.was_connected &&
				this.pages.visible_child_name != "dashboard") {
				this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
			}
			if (!connected && this.was_connected) {
				this.was_connected = false;
			}
			if (connected) {
				this.title_label.label = "Argus RM Controller " + Argus.VERSION;
				this.title_label.css_classes = { "title" };
			}
			if (connected && !this.was_connected) {
				this.check_bulk_open.begin();
			}
			if (connected) {
				this.was_connected = true;
			}
			if (!connected && dialing) {
				this.title_label.label = "Reconnecting...";
				this.title_label.css_classes = { "title", "offline-title" };
			}
			if (!connected && !dialing) {
				this.title_label.label = "Offline";
				this.title_label.css_classes = { "title", "offline-title" };
			}
		}
```

#### Replace with

```vala
		public void unload()
		{
			if (this.session != null) {
				this.session.state.disconnect(this.show_link);
				this.session.watching = false;
				this.session = null;
			}
			this.was_connected = true;
			this.server = new Argus.Controller.SQT.Server();
```

```vala
			this.content = split;
			if (this.session != null) {
				this.session.state.disconnect(this.show_link);
				this.session.watching = false;
				this.session = null;
			}
			var session = this.app.rpc as Argus.Controller.Session;
			if (session != null) {
				this.session = session;
				session.state.connect(this.show_link);
				session.pause = 5;
				session.watching = true;
			}
			this.app.rpc.notification.connect((notification) => {
```

```vala
			this.close_request.connect(() => {
				this.closed = true;
				if (this.session != null) {
					this.session.state.disconnect(this.show_link);
					this.session.watching = false;
				}
				if (this.leaving) {
					return false;
				}
				this.app.quit();
				return false;
			});
```

### LLM

- ✔️ Applied in tree 2026-12-17. `controller/Session.vala` added. Desktop `ninja -C build controller/argusrm-controller` linked cleanly. Android not rebuilt this turn.
- ℹ️ Feasible. The wrapper is a `TlsSession` subclass. `TlsSession` is the object Bootstrap stores in `app.rpc`. A further `SocketSession` subclass would not run the TLS `connect` and `disconnect` the live link uses.
- ℹ️ [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala) already proves a subclass can be stored in `app.rpc` and can override `connect`, `call`, and `disconnect`.
- ℹ️ `socket_lost` stays in the library. Three fast redials, parked calls, and resume stay as they are. The one-second poll only sees `connected` go false after those three fail. The wrapper uses that same `disconnect`.
- ℹ️ First drop dials immediately because `disconnect` calls `attempt` while `connected` is already false. The wait is only the timeout after that dial fails. The button calls `attempt` during the wait, and `attempt` removes the timeout. An implementation that always waits inside `disconnect` would change the first drop.
- 🚫 `watch`, `quiet`, `retry`, and `arm` were in the first draft. They are not part of the fix. `attempt` is the only new method, and it is async.
- 🚫 Do not edit OLLMchat for this. `finish_hello` already drops the daemon, and that stays. `greeted` is a public property on `Argus.Controller.Session`. The `connect` override on that class is what stores it. That is an override, not another helper.
- 🚫 Do not pass the daemon out through a signal. `Application.server_response` and both windows' second hellos are the copy being removed.
- 🚫 Do not move the title, the button, the dashboard jump, the relay, or the toasts into the session. Those need the window. The `state` signal is the split.
- 🚫 Do not change `app.rpc` to the new type. [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala) is not a `TlsSession`. [`controller/Application.vala`](../../controller/Application.vala) local deregister is a plain `SocketSession` with no window.
- ℹ️ `watching = false` has to run before `disconnect` on a session that is being replaced. `disconnect` is what starts `attempt`. Bootstrap, Settings, and both demo setup files disconnect before the old window closes. Closing afterwards and clearing `app.rpc` would clear the new session.
- ℹ️ The hello reply on the wire does not change, so `docs/rpc-upgrades.md` and `docs/rpc-commands.md` stay as they are.
- 🚫 The first draft put `greeted` on `OLLMrpc.Client.Session`. That is the change this wrapper exists to avoid.
- ℹ️ The `as` cast is the existing `rpc == null` boundary. A dummy `Session` would be a real TLS object.
- ℹ️ No log was captured. This report is the reading of the current methods.
- ℹ️ docs/guide-to-writing-bug-reports.md
- ℹ️ docs/bug-fix-process.md
- ℹ️ controller/Window.vala
- ℹ️ controller/android/Window.vala
- ℹ️ controller/dialog/Bootstrap.vala
- ℹ️ controller/Demo/Session.vala
- ℹ️ controller/tab/Settings.vala
- ℹ️ controller/Demo/Setup.vala
- ℹ️ controller/android/Demo/Setup.vala
- ℹ️ OLLMchat/libocrpc/Client/Session.vala
- ℹ️ OLLMchat/libocrpc/Client/SocketSessionBase.vala
- ℹ️ OLLMchat/libocrpc/Client/TlsSession.vala
- ✅ 2026-12-17: User confirmed done.
