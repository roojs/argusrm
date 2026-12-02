# Agent worker threads share the desktop socket and connection flags with the main loop

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 The agent has been threading without considering locking, process control, or memory corruption.
- 🔷 Command threading is mostly dealt with. Look at the other threads.
- 🔷 Make a bug report and propose fixes.
- 🔷 It is working now. Close the threading review.

### Success scenario

- Stopping remote desktop does not log off the session or dial it again.
- The desktop socket used for a write is the socket captured for that write.
- `client_newer` is written on the main loop only.
- Osquery install is started only from `Application.send_inventory`.

### Current behavior

- The request was a source audit of agent threads other than the command runner.
- No device run was captured for this report.

### Codebase observed behavior

- [`agent/Rdp/Tunnel.vala`](../../agent/Rdp/Tunnel.vala) `retire` sets `dropped` and closes `plain` so the desktop thread's read returns. The comment says that thread does not dial again.
- `handle_stream` checks `dropped` only before the read. A read error with `again` clear, or a zero read, calls `redial`.
- `redial` does not read `dropped`. It calls `adapter.logoff`, then `adapter.connect`, then stores `plain`.
- `fresh_dial` does the same connect and store, then `rpc.call` for `Relay.fresh`.
- `read_lock` covers `reading` and `again` in `retire`, `reopen`, and `desktop_loop`. `handle_stream` reads `dropped` and `again` without that lock.
- `open_windows` connects `relay.data` to a handler that writes `this.plain` on whatever thread delivered the notification. The desktop thread assigns `this.plain` in `redial` and `fresh_dial`.
- [`agent/windows/Service.vala`](../../agent/windows/Service.vala) `relay_stop` calls `retire` and then drops `tunnel`.
- [`agent/Connection.vala`](../../agent/Connection.vala) `mgmt-hello` sets `this.client_newer = true` on the worker. `on_connected`, `enter_connected`, and `schedule_retry` write the same property on the main loop.
- [`agent/Application.vala`](../../agent/Application.vala) `send_inventory` starts one `osquery-init` thread and ignores later calls via `inventory_started`. [`agent/Connection.vala`](../../agent/Connection.vala) `enter_connected` calls it on non-Linux.
- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `register` starts a second `osquery-init` thread after `attach_connection`, without `inventory_started`. That idle then returns when `connection` is null. A new `Connection` is not up yet, so this thread does not start on the registration path today.
- [`agent/windows/UserMonitor.vala`](../../agent/windows/UserMonitor.vala) and [`agent/windows/PackageMonitor.vala`](../../agent/windows/PackageMonitor.vala) only `Idle.add` from the Windows event callback.
- [`agent/windows/Service.vala`](../../agent/windows/Service.vala) `control` calls `application.quit` from the service handler thread.
- [`agent/windows/Adapter.vala`](../../agent/windows/Adapter.vala) `use_wintun` is false, so `connect` does not start the accept or splice threads.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Edits are **Remove** / **Replace with** / **Add**. Apply phases in order.

### ✅ Phase 1 — Stop does not dial, and the write keeps its socket

`retire` already sets `dropped`. `redial` and `fresh_dial` return before `logoff` or `connect` when that flag is set. Flag reads and the `plain` pointer move under `read_lock`. The `relay.data` handler writes the socket it copied under that lock.

#### Remove

```vala
	private bool redial()
	{
		this.stream_tries++;
		this.report(Argus.Rdp.State.RETRY_MACHINE_STREAM, this.stream_tries);
		if (this.stream_tries >= 3) {
			return false;
		}
		try {
			this.adapter.logoff();
			this.plain = this.adapter.connect();
			this.plain.socket.timeout = 0;
		} catch (GLib.Error e) {
			GLib.warning("desktop: %s", e.message);
			return false;
		}
		try {
			this.plain.socket.set_option(6, 1, 1);
		} catch (GLib.Error e) {
			GLib.warning("nodelay: %s", e.message);
		}
		this.streaming = false;
		return true;
	}
```

#### Replace with

In [`agent/Rdp/Tunnel.vala`](../../agent/Rdp/Tunnel.vala) `redial`. Return before logoff when the desktop is stopping, and publish the new socket under `read_lock`.

```vala
	private bool redial()
	{
		this.read_lock.lock();
		var stopped = this.dropped;
		this.read_lock.unlock();
		if (stopped) {
			return false;
		}
		this.stream_tries++;
		this.report(Argus.Rdp.State.RETRY_MACHINE_STREAM, this.stream_tries);
		if (this.stream_tries >= 3) {
			return false;
		}
		this.adapter.logoff();
		GLib.SocketConnection next;
		try {
			next = this.adapter.connect();
		} catch (GLib.Error e) {
			GLib.warning("desktop: %s", e.message);
			return false;
		}
		next.socket.timeout = 0;
		try {
			next.socket.set_option(6, 1, 1);
		} catch (GLib.Error e) {
			GLib.warning("nodelay: %s", e.message);
		}
		this.read_lock.lock();
		var replaced = this.dropped;
		if (!replaced) {
			this.plain = next;
		}
		this.read_lock.unlock();
		if (!replaced) {
			this.streaming = false;
			return true;
		}
		try {
			next.close();
		} catch (GLib.Error e) {
			GLib.warning("%s", e.message);
		}
		return false;
	}
```

#### Remove

```vala
	private bool fresh_dial()
	{
		try {
			this.plain = this.adapter.connect();
			this.plain.socket.timeout = 0;
		} catch (GLib.Error e) {
			GLib.warning("desktop: %s", e.message);
			this.report(Argus.Rdp.State.RETRY_STREAM_FRESH_CUT, 1);
			return false;
		}
		try {
			this.plain.socket.set_option(6, 1, 1);
		} catch (GLib.Error e) {
			GLib.warning("nodelay: %s", e.message);
		}
		this.stream_tries = 0;
		this.streaming = false;
```

#### Replace with

In [`agent/Rdp/Tunnel.vala`](../../agent/Rdp/Tunnel.vala) `fresh_dial`, through the line that clears `streaming`. The `Relay.fresh` call below this region stays.

```vala
	private bool fresh_dial()
	{
		this.read_lock.lock();
		var stopped = this.dropped;
		this.read_lock.unlock();
		if (stopped) {
			return false;
		}
		GLib.SocketConnection next;
		try {
			next = this.adapter.connect();
		} catch (GLib.Error e) {
			GLib.warning("desktop: %s", e.message);
			this.report(Argus.Rdp.State.RETRY_STREAM_FRESH_CUT, 1);
			return false;
		}
		next.socket.timeout = 0;
		try {
			next.socket.set_option(6, 1, 1);
		} catch (GLib.Error e) {
			GLib.warning("nodelay: %s", e.message);
		}
		this.read_lock.lock();
		var replaced = this.dropped;
		if (!replaced) {
			this.plain = next;
		}
		this.read_lock.unlock();
		if (replaced) {
			try {
				next.close();
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
			}
			this.report(Argus.Rdp.State.RETRY_STREAM_FRESH_CUT, 1);
			return false;
		}
		this.stream_tries = 0;
		this.streaming = false;
```

#### Remove

```vala
	private bool handle_stream()
	{
		if (this.dropped) {
			return false;
		}
		ssize_t n = 0;
		try {
			n = this.plain.input_stream.read(this.buf);
		} catch (GLib.Error e) {
			if (!this.again) {
				GLib.warning("desktop read: %s", e.message);
				return this.redial();
			}
		}
		if (this.again && !this.dropped) {
			this.again = false;
			return this.fresh_dial();
		}
		if (n <= 0) {
			GLib.warning("desktop read ended");
			return this.redial();
		}
```

#### Replace with

In [`agent/Rdp/Tunnel.vala`](../../agent/Rdp/Tunnel.vala) `handle_stream`, through the zero-read return. The chunk copy below this region stays.

```vala
	private bool handle_stream()
	{
		this.read_lock.lock();
		var stopped = this.dropped;
		this.read_lock.unlock();
		if (stopped) {
			return false;
		}
		var n = (ssize_t) 0;
		try {
			n = this.plain.input_stream.read(this.buf);
		} catch (GLib.Error e) {
			this.read_lock.lock();
			var failed_stopped = this.dropped;
			var failed_cut = this.again;
			this.read_lock.unlock();
			if (failed_stopped) {
				return false;
			}
			if (!failed_cut) {
				GLib.warning("desktop read: %s", e.message);
				return this.redial();
			}
		}
		this.read_lock.lock();
		var after_stopped = this.dropped;
		var cut = this.again;
		if (cut && !after_stopped) {
			this.again = false;
		}
		this.read_lock.unlock();
		if (after_stopped) {
			return false;
		}
		if (cut) {
			return this.fresh_dial();
		}
		if (n <= 0) {
			GLib.warning("desktop read ended");
			return this.redial();
		}
```

#### Remove

```vala
			this.rpc.notification.connect((notif) => {
				if (notif.method != "relay.data" || notif.args.size < 1 || this.plain == null) {
					return;
				}
				var blob = (GLib.Bytes) notif.args.get(0).get_boxed();
				unowned uint8[] data = blob.get_data();
				if (data == null) {
					return;
				}
				size_t off = 0;
				while (off < data.length) {
					try {
						off += this.plain.output_stream.write(data[off:data.length]);
					} catch (GLib.Error e) {
						GLib.warning("desktop write: %s", e.message);
						return;
					}
				}
			});
```

#### Replace with

In [`agent/Rdp/Tunnel.vala`](../../agent/Rdp/Tunnel.vala) `open_windows`. Copy `plain` under `read_lock` and write that object.

```vala
			this.rpc.notification.connect((notif) => {
				if (notif.method != "relay.data" || notif.args.size < 1) {
					return;
				}
				this.read_lock.lock();
				var desktop = this.plain;
				this.read_lock.unlock();
				if (desktop == null) {
					return;
				}
				var blob = (GLib.Bytes) notif.args.get(0).get_boxed();
				unowned uint8[] data = blob.get_data();
				if (data == null) {
					return;
				}
				size_t off = 0;
				while (off < data.length) {
					try {
						off += desktop.output_stream.write(data[off:data.length]);
					} catch (GLib.Error e) {
						GLib.warning("desktop write: %s", e.message);
						return;
					}
				}
			});
```

### ✅ Phase 2 — `client_newer` is set on the main loop

The hello thread records the comparison in a local. The idle that already owns the state change writes the property.

#### Add

In [`agent/Connection.vala`](../../agent/Connection.vala) `on_connection_check`, immediately before `new GLib.Thread<int>("mgmt-hello"`.

```vala
			var newer = false;
```

#### Remove

```vala
					if (order < 0) {
						this.client_newer = true;
						retry = false;
```

#### Replace with

In the `mgmt-hello` thread, still inside `if (order < 0)`.

```vala
					if (order < 0) {
						newer = true;
						retry = false;
```

#### Add

In the `GLib.Idle.add` callback in `on_connection_check`, after the `this.state != State.CONNECTION_CHECK` return and before `this.connect_attempt_until = 0`.

```vala
					if (newer) {
						this.client_newer = true;
					}
```

### ✅ Phase 3 — One osquery thread

`enter_connected` already calls `send_inventory`. The tray copy does not.

#### Remove

```vala
			GLib.Idle.add(() => {
				this.application.attach_connection();
				if (this.application.connection == null) {
					return false;
				}
				new GLib.Thread<int>("osquery-init", () => {
					var init_code = new Argus.Agent.OSQuery.Initialize(this.application).run();
					GLib.Idle.add(() => {
						if (init_code != 0 || this.application.connection == null) {
							return false;
						}
						this.application.osquery.send_startup();
						this.application.monitor = new Argus.Agent.PackageMonitor(this.application);
						this.application.monitor.start();
						this.application.user_monitor = new Argus.Agent.UserMonitor(this.application);
						this.application.user_monitor.start();
						return false;
					});
					return 0;
				});
				return false;
			});
```

#### Replace with

In [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `register`, after `status_notice` is cleared.

```vala
			GLib.Idle.add(() => {
				this.application.attach_connection();
				return false;
			});
```

### LLM

- ℹ️ Command runner threads were left out of this report.
- ℹ️ `mgmt-connect` and `mgmt-hello` already publish the socket with `Idle.add` and `attempt_generation`. The hello thread does not install the notification handler. That part stays.
- ℹ️ Windows event callbacks and `Service.control` → `application.quit` stay. `GApplication.quit` schedules the quit on the main loop.
- 🚫 [`agent/windows/Adapter.vala`](../../agent/windows/Adapter.vala) splice thread. `use_wintun` is false, so those threads do not start.
- ℹ️ `client_db` queries found on the agent run on the main loop. `WinFileIdentity.replace_row` already takes `db_mutex`. No second database user on a worker.
- ℹ️ `retire` still closes `plain` from the main loop to wake the read. Phase 1 stops the follow-up dial. It does not replace that wake.
- ℹ️ `handle_stream` and `fresh_dial` still call `this.rpc.call` on the desktop thread. `rpc.watch` runs on the main loop. `TlsClient` holds its mutex across parse, but `call` sets blocking mode and removes the watch source before that lock. That is [`OLLMchat/libocrpc/Transport/TlsClient.vala`](../../../OLLMchat/libocrpc/Transport/TlsClient.vala) `call`. Not edited here.
- 🚫 Moving `Relay.write` onto an idle from the desktop thread. `retire` waits on the main loop, so that idle would not run until `retire` gave up.
- ℹ️ [`agent/Rdp/Tunnel.vala`](../../agent/Rdp/Tunnel.vala) `run` / `carry` is the test entry used from `server/tests/rdp-relay.vala`. The service uses `open_windows`.
- 🚫 A mutex around `debug_log`. GLib 2.84 locks `g_messages_lock` only to look up the handler, then unlocks before calling it. Same-thread re-entry is already `G_LOG_FLAG_RECURSION`, and each `FILE` write is locked by the C library.
- ℹ️ Phase 3 does not skip inventory. Non-Linux `enter_connected` calls `send_inventory`.
- ✅ User confirmed 2026-12-02. Remote desktop works. The threading review is closed.
- 🚫 Do not open an OLLMchat report for `TlsClient.call` unless asked again. The desktop thread still calls the relay client.
