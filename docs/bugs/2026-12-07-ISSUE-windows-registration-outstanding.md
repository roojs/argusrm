# Windows bulk registration tray stays on listening

**Status:** ⏳

### User decisions required

- 💩 Phases 2–5 are the other misses below. They wait until Phase 1 is verified.

### User reported

- 🔷 Reinstalled Windows, with bulk registration already active.
- 🔷 The machine appeared on bulk registration.
- 🔷 Accept did nothing.
- 🔷 That is already a known miss in the Windows registration flow.
- 🔷 The outstanding misses on that flow need a bug so they can be fixed.
- 🔷 **2.11** is critical. After accept the desktop should show connected. It does not.
- 🔷 Fresh install of 0.1.110. The dialog and the right-click both say not registered, listening for a broadcast.
- 🔷 The server already has the application. Accept or reject cannot be judged until the desktop leaves listening.
- 🔷 **2.6**, **2.7**, and **2.8** are now part of the critical workflow.

### Success scenario

- **2.6**: once the server has taken the request, a notification says **Bulk registration pending**. The tray leaves the listening sentence.
- **2.7**: right-click grey line is **Not registered — waiting for approval**. The menu has **Restart Agent** and **Reset registration**.
- **2.8**: the window shows the Argus logo. **Waiting for approval** and **Bulk registration pending** are the same size. There is no clock and no information icon. It does not say it is listening for a broadcast.
- **6.4**: each accepted row on the controller pending list drops its tick and shows **pending agent completion** until the agent connects, then the row leaves.
- **2.11**: the Windows tray leaves waiting for approval and shows **Connected to management server** on the hover, the grey menu line, the left-click window, and the balloon.
- **2.9**: a controller reject shows **Registration rejected** on the desktop, and the machine does not enroll again until bulk registration is stopped and started.
- **2.10**: after that reject, **Stop bulk registration** and a new **Bulk registration** let this machine enroll once more.
- **6.6**: one machine stays one row while this bulk registration is open.
- **3**: the first listening window's large line is **Disconnected**. The after-reset window stays **Not registered**.

### Current behavior

- What you said
  - Reinstall, bulk already active, machine appeared, Accept did nothing.
  - Fresh install of 0.1.110. Dialog and right-click stay on not registered, listening for a broadcast, after the server has the application.
- Observable outcome
  - `Offering.accept` ran.
  - The app firewall added `192.168.88.244`.
  - The desktop called `Offering.status` and did not open the app socket.
  - The agent row was then removed.
  - 2026-12-07 14:52: a fresh service heard the broadcast, enrolled once, and pinged every five seconds. The tray was still on the listening sentence.

### Codebase observed behavior

- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `accept` writes `Offering.accept` on the waiting enroll connection, replies `ok`, and calls `accept_single` two seconds later.
- `accept_single` is what inserts the `agent` row and opens the app firewall.
- The desktop that was tested called `Offering.status` and had already closed the enroll connection. `waiting` had nothing to write to.
- [`shared/Register.vala`](../../shared/Register.vala) `try_connection` sets `status` to `BULK_PENDING` when the enroll reply is `pending`, then stays on that connection until `Offering.accept` or `Offering.reject`. It does not tell the tray.
- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `browse_poll` calls `state_changed` only after `try_connection` returns. During the wait that call has not run.
- `browse_poll` is still running. When `phase` is `ENROLLING` it returns without `state_changed`.
- The tray already shows **2.6**, **2.7**, and **2.8** when an `agent.status` notification carries `BULK_PENDING`. Startup sent `LISTENING`. Nothing sent `BULK_PENDING`.
- [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala) `decide` sets `completion` and `items_changed` on the same row. It does not clear `row.picked`. The tick column reads `completion` only when the row is bound.

### Debugging

#### Current debug output

- `/var/log/argusrm/server.log`, 2026-12-07, bulk then Accept:

```
11:51:02.951093: recv id=0 method=Offering.enroll
11:51:02.957922: disk backup requested
11:51:02.998775: Unexpected early end-of-stream
11:51:18.129448: recv id=11 method=Offering.accept
11:51:20.733586: disk backup requested
11:51:20.736978: firewall add element inet argusrm_817 allowed_ipv4 { 192.168.88.244 }
11:51:23.059100: recv id=0 method=Offering.status
11:52:06.279240: recv id=17 method=Agent.remove
11:52:06.283023: firewall delete element inet argusrm_817 allowed_ipv4 { 192.168.88.244 }
```

- Takeaway: the server stored the machine. The desktop did not connect.

- `/var/log/argusrm/server.log` and the Windows service `agent.log`, 2026-12-07 14:52, fresh install, bulk already open:

```
14:52:41.409405: Application.vala:536: browsing
14:52:42.698384: TrayServer.vala:635: starting tray
14:52:54.144129: Browse.vala:227: broadcast 8d368d09-40aa-4d3c-a5a2-1ef5aee015a7 192.168.88.132:819
14:52:54.249225: recv id=0 method=Offering.enroll
14:52:54.268428: recv id=0 method=Offering.ping
14:52:59.282983: recv id=0 method=Offering.ping
```

- The Windows log has nothing after the broadcast line. The server kept receiving `Offering.ping` every five seconds.
- Takeaway: the agent is waiting on the enroll connection. The tray was never told.

- Windows service `agent.log`, 2026-12-07 15:04. The file stops here. It was last written at 15:04:49 and has not grown.

```
15:04:34.649293: Application.vala:536: browsing
15:04:48.931940: Browse.vala:227: broadcast 8d368d09-40aa-4d3c-a5a2-1ef5aee015a7 192.168.88.132:819
15:04:49.031544: _g_io_module_get_default: Found default implementation gnutls (GTlsBackendGnutls) for gio-tls-backend
```

- `argus-agent.exe` pid 9092 is still running. Its only server socket is `192.168.88.244:52282 -> 192.168.88.132:819`, and that socket stays `CLOSE_WAIT`. There is no connection to port 817.
- The server process that accepted that registration restarted at 15:13:01. The new log has no `Offering.enroll` and it is not listening on 819.
- Takeaway: the server has closed the registration connection. The agent has not read that close, so it has not closed its side, and it has written nothing since the TLS handshake started.

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✔️ Phase 1 — 6.4 and 2.11

- **6.4** is the controller pending list after **Accept**.
  - The tick clears.
  - The status is **pending agent completion** until the agent connects.
  - Then the row leaves and the machine is live.
- **2.11** is the Windows tray for that accept.
  - Hover, grey menu line, left-click window, and balloon all say **Connected to management server**.
  - The left-click window is **Argus agent is running**, with **Restart** and no **Register** button.

The agent row has to exist before the desktop is told it was accepted. The pending list has to bind the status text onto a new row object, because the tick lives on the old one.

#### Remove

```vala
			foreach (var id in ids) {
				if (!pending_by_id.has_key(id)) {
					continue;
				}
				var row = pending_by_id.get(id);
				var live = this.waiting.get(id);
				if (live != null && live.running) {
					live.write(new OLLMrpc.Notification() {
						method = "Offering.accept"
					});
				}
				GLib.Timeout.add_seconds(2, () => {
					this.accept_single(row);
					return false;
				});
			}
```

in [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `accept`.

#### Replace with

```vala
			foreach (var id in ids) {
				if (!pending_by_id.has_key(id)) {
					continue;
				}
				var row = pending_by_id.get(id);
				var live = this.waiting.get(id);
				this.accept_single(row);
				if (live != null && live.running) {
					live.write(new OLLMrpc.Notification() {
						method = "Offering.accept"
					});
				}
			}
```

#### Remove

```text
- Writes `Offering.accept` on each ticked row's open registration connection and replies `ok`. Two seconds later each row becomes an `agent` row with `status` `1`, that fingerprint, and that address. The pending row is deleted. The app firewall is rebuilt from the allowlist. The registration window stays open.
```

in [`docs/rpc-commands.md`](../rpc-commands.md) `Offering.accept`.

#### Replace with

```text
- Each ticked row becomes an `agent` row with `status` `1`, that fingerprint, and that address. The pending row is deleted. The app firewall is rebuilt from the allowlist. `Offering.accept` is then written on that row's open registration connection. The reply is `ok`. The registration window stays open.
```

#### Remove

```vala
					var pending_id = (int) ids[i];
					this.queue.store.completion.set(pending_id,
						"pending agent completion");
					this.queue.store.picked.unset(pending_id);
					for (var row_at = 0; row_at < this.queue.store.items.size; row_at++) {
						if ((int) this.queue.store.items.get(row_at).id != pending_id) {
							continue;
						}
						this.queue.store.items_changed((uint) row_at, 1, 1);
						break;
					}
```

in [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala) `decide`.

#### Replace with

```vala
					var pending_id = (int) ids[i];
					var ip = "";
					var name = "";
					var fingerprint = "";
					var again = false;
					for (var row_at = 0; row_at < this.queue.store.items.size; row_at++) {
						var row = this.queue.store.items.get(row_at);
						if ((int) row.id != pending_id) {
							continue;
						}
						ip = row.ip;
						name = row.hostname;
						fingerprint = row.fingerprint;
						again = row.again;
						break;
					}
					this.queue.store.completion.set(pending_id,
						"pending agent completion");
					this.queue.store.drop((int64) pending_id);
					this.queue.add_machine((int64) pending_id, ip, name);
					var last = this.queue.store.items.size - 1;
					if (last < 0) {
						continue;
					}
					this.queue.store.items.get(last).fingerprint = fingerprint;
					this.queue.store.items.get(last).again = again;
```

The Windows machine that was tested does not contain the current enroll wait. Applying Phase 1 includes that agent installer, per the Windows release rule.

### Phase 2 — 2.9

- **2.9** is the Windows desktop after the controller presses **Reject**.
  - A notification says **Registration rejected**.
  - If the waiting window is open, its large line is **Registration rejected**.
  - Under that, the line is **The server rejected this machine. Ask the server to restart registration if it should be let in.**
  - The window stays on that text.
  - The machine does not enroll again while this bulk registration stays open.
- ✔️ `try_connection` sets `Status.REJECTED`. The tray hover and notification say **Registration rejected**. An open window uses that heading and the reject sentence. `Phase.FAILED` still blocks another enroll while this bulk registration stays open.
- [`shared/Register.vala`](../../shared/Register.vala) sets a reject sentence, `Phase.FAILED`, and `Status.REJECTED`.
- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) calls `state_changed` for that sentence. The tip is **Registration rejected**.
- Fences for the tray text wait until Phase 1 is verified.

### Phase 3 — 2.10

- **2.10** is the next bulk registration after a reject.
  - **Stop bulk registration**, then **Bulk registration** again.
  - This machine hears that new broadcast and waits for approval once more.
  - It is one new request, still one row.
- ⏳ After a reject, that stop and start do not let this agent register.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `close` with `pending` true calls `reject_single` on every waiting row.
- **6.7** now says **Stop bulk registration** clears every temporary row, including **pending agent completion**. The controller list still keeps that row.
- Fences wait until Phase 1 is verified.

### Phase 4 — 6.6

- **6.6** is one machine, one row, for as long as this bulk registration stays open.
  - A second enroll from that machine does not add a row.
- ⏳ A rejected machine enrolls again while bulk registration is still open.
- ⏳ A restart stores a second row for the same machine.
- Fences wait until Phase 1 is verified.

### Phase 5 — 3

- **3** is the listening window before any registration has been sent.
  - The large line is **Disconnected**.
  - Under it, a timer sits beside **Listening for server broadcast**.
- **10.2** is the window after **Reset registration**.
  - The large line there is **Not registered**.
- 💩 The program uses **Not registered** for both.
- No new field unless this phase is approved on its own.

### ✔️ Phase 6 — 2.6, 2.7, and 2.8

- **2.6** is the notification once the server has taken the request.
  - It says **Bulk registration pending**.
  - The tray leaves **Not registered — listening for server broadcast**.
- **2.7** is the right-click menu while that request is waiting.
  - The grey line is **Not registered — waiting for approval**.
  - **Restart Agent** and **Reset registration** are both there.
- **2.8** is the left-click window for that same wait.
  - The large line is **Waiting for approval**.
  - Under it, a clock character sits beside **Bulk registration pending**.
- ⏳ The dialog and the right-click stay on listening. The server already has the request, and the agent is pinging it.
- The tray already changes all three when `agent.status` carries `BULK_PENDING`. `browse_poll` is the main-loop timer that is still running during the wait, and it already reads that status. It does not tell the tray.

#### Remove

```vala
		private bool browse_poll()
		{
			var reg = this.registration;
			var line = this.application.browse.poll();
```

in [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `browse_poll`.

#### Replace with

```vala
		private bool browse_poll()
		{
			var reg = this.registration;
			if (reg.status == Argus.Shared.Register.Status.BULK_PENDING) {
				this.application.state_changed();
			}
			var line = this.application.browse.poll();
```

### ✔️ Phase 7 — the registration read never returns

- `Offering.ping` replies `ok` and leaves the socket open. The registration code does not close it after an answer.
- The socket ended because the server process exited. At 15:12:54 the Linux agent on that same server got `TLS connection closed unexpectedly`, then connection refused. At 15:13:01 a new server started. Shutdown closes every TLS socket, including the Windows registration one. That is the `CLOSE_WAIT`: the server sent the close, and the agent has not read it.
- The Windows agent opens the registration connection with no timeout. After the server has gone, the read does not return, so the log stays at the TLS handshake and the tray stays on waiting for approval. The timeout below is how the agent notices. It does not stop the server from exiting.
- `TlsClient.timeout` is already there. `open` copies it onto the socket. It is a whole number of seconds, so the shortest it can be is 1. A ping the server answers still comes back at once. 1s is only the cap on a read that has gone dead. The loop then checks again. If the server has already accepted this machine, the next enroll is `This machine is already registered.` and the tray connects.

#### Remove

```vala
			this.connection = new OLLMrpc.Transport.TlsClient(host, port) {
				accept_any = true
			};
```

in [`shared/Register.vala`](../../shared/Register.vala) `try_connection`.

#### Replace with

```vala
			this.connection = new OLLMrpc.Transport.TlsClient(host, port) {
				accept_any = true,
				timeout = 1
			};
```

#### Remove

```vala
				this.connection = new OLLMrpc.Transport.TlsClient(again_host, again_port) {
					accept_any = true
				};
```

in [`shared/Register.vala`](../../shared/Register.vala) `try_connection`, the reconnect after a failed ping.

#### Replace with

```vala
				this.connection = new OLLMrpc.Transport.TlsClient(again_host, again_port) {
					accept_any = true,
					timeout = 1
				};
```

### ✔️ Phase 8 — 2.11 read the accept notification while idle

- **2.11** is the desktop after the controller accepts.
  - The tray leaves waiting for approval.
  - Hover, grey line, left-click, and balloon say **Connected to management server**.
- ⏳ 2026-12-07 15:38, agent **0.1.112**. The server stored the machine and opened the firewall for `192.168.88.244`. It wrote `Offering.accept` on the open registration connection. The ping reply stayed `ok`. The agent was asleep between pings, so it did not read that notification. The next ping wrote a request while the notification was still unread, and that read never returned. No later ping. No connection to port 817. The service log has no error after the TLS line. The socket is still established and the server has nothing left to send.
- **8.10** is unchanged. The server notifies `Offering.accept` or `Offering.reject` on that connection. The ping does not carry the verdict.
- The idle read already exists: `TlsClient.watch` parses notifications while no call is waiting. `await_verdict` sleeps 5s instead of using it. The service main loop is already running, so `watch` can take the notification as soon as it is written. The next ping is only sent when the verdict is still unset. A ping the server answers still returns at once.

#### Remove

```vala
			if (this.verdict != 0) {
				return 0;
			}
			GLib.Thread.usleep(5 * 1000 * 1000); // 5s
			return 0;
```

in [`shared/Register.vala`](../../shared/Register.vala) `await_verdict`.

#### Replace with

```vala
			if (this.verdict != 0) {
				return 0;
			}
			connection.watch();
			var until = GLib.get_monotonic_time() + 5 * 1000 * 1000; // 5s
			while (this.verdict == 0 && GLib.get_monotonic_time() < until) {
				// Enrollment thread. Main loop reads Offering.accept or Offering.reject.
				GLib.Thread.usleep(50 * 1000); // 50ms
			}
			return 0;
```

### ✔️ Phase 9 — do not close a waiting registration connection after 15s

- **8.7** is the open registration connection after the server has queued the machine.
  - The agent pings on that connection.
  - The connection stays open until the server notifies **8.10**, or the connection drops for a reason the design allows.
- **8.10** is `Offering.accept` or `Offering.reject` on that same connection. The ping reply stays `ok`.
- **8.13** shuts bulk registration down.
  - Every waiting machine is notified `Offering.reject`.
  - The registration socket stays up.
- A PIN enrollment is finished when that enroll reply has been sent, or when the PIN window is closed. Those clients are disconnected. That is the other allowed drop.
- ⏳ `SslListen` set `socket.timeout` to 15 on every accepted socket, including registration. A registration client with nothing to send was closed after 15s. That is not **8.7**, **8.13**, or the end of the PIN process. The application socket keeps 15s. The replacement below is already in the source.

#### Remove

```vala
			this.service.incoming.connect((conn) => {
				conn.socket.timeout = 15;
```

in [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala) `listen`.

#### Replace with

```vala
			this.service.incoming.connect((conn) => {
				if (this.registration) {
					conn.socket.timeout = 0;
				}
				if (!this.registration) {
					conn.socket.timeout = 15; // 15s
				}
```

#### Remove

```vala
			if (live != null && live.running) {
				live.write(new OLLMrpc.Notification() {
					method = "Offering.reject"
				});
			}
```

in [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `reject_single`. Bulk shutdown and a single reject both use this. The notification is written, then the client is disconnected.

#### Replace with

```vala
			if (live != null && live.running) {
				live.write(new OLLMrpc.Notification() {
					method = "Offering.reject"
				});
				live.stop();
			}
```

#### Remove

```vala
			this.enroll_success(request, signed, family, null, agent_row);
		}
```

in [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `enroll`, the PIN path. The reply is already written. The PIN process for that client is finished, so the registration connection closes. The registration socket stays up.

#### Replace with

```vala
			this.enroll_success(request, signed, family, null, agent_row);
			request.connection.stop();
		}
```

### 🚫 Phase 10 — held ping rejected

- **2.11** is the desktop after the controller accepts.
- 🚫 The user rejected holding `Offering.ping` and writing the notification before that reply. The reply stays an immediate `ok`. The notification stays a notification.

#### Remove

```vala
			if (this.verdict != 0) {
				return 0;
			}
			connection.watch();
			var until = GLib.get_monotonic_time() + 5 * 1000 * 1000; // 5s
			while (this.verdict == 0 && GLib.get_monotonic_time() < until) {
				// Enrollment thread. Main loop reads Offering.accept or Offering.reject.
				GLib.Thread.usleep(50 * 1000); // 50ms
			}
			return 0;
```

in [`shared/Register.vala`](../../shared/Register.vala) `await_verdict`.

#### Replace with

```vala
			return 0;
```

#### Remove

```vala
		public void ping(OLLMrpc.Request request)
		{
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
```

in [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala).

#### Replace with

```vala
		public void ping(OLLMrpc.Request request)
		{
			var live = request.connection;
			var pending = live.get_data<string?>("registration-notify");
			if (pending != null && pending != "") {
				live.set_data<string?>("registration-notify", null);
				live.write(new OLLMrpc.Notification() {
					method = pending
				});
				request.reply(new OLLMrpc.Response() {
					msg = "ok"
				});
				if (pending == "Offering.reject") {
					live.stop();
				}
				return;
			}
			request.ref();
			live.set_data("registration-ping", request);
			GLib.Timeout.add(500, () => { // 500ms
				var held = live.get_data<OLLMrpc.Request>("registration-ping");
				if (held == request) {
					live.set_data<OLLMrpc.Request?>("registration-ping", null);
					if (live.running) {
						request.reply(new OLLMrpc.Response() {
							msg = "ok"
						});
					}
				}
				request.unref();
				return false;
			});
		}
```

#### Remove

```vala
				if (live != null && live.running) {
					live.write(new OLLMrpc.Notification() {
						method = "Offering.accept"
					});
				}
```

in [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `accept`.

#### Replace with

```vala
				if (live != null && live.running) {
					this.notify_waiting(live, "Offering.accept");
				}
```

#### Remove

```vala
			if (live != null && live.running) {
				live.write(new OLLMrpc.Notification() {
					method = "Offering.reject"
				});
				live.stop();
			}
```

in [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `reject_single`.

#### Replace with

```vala
			if (live != null && live.running) {
				if (this.notify_waiting(live, "Offering.reject")) {
					live.stop();
				}
			}
```

### ✔️ Phase 11 — 2.11 let the connection read the notification

- **2.11** is the desktop after the controller accepts.
- `TlsClient.call` already emits a notification that arrives during the ping.
- `TlsClient.watch` reads one that arrives before the next ping. 0.1.113 ran that read on the service main loop while `win-browse-enroll` owned the connection.
- The ping reply stays `ok`.

#### Remove

```vala
			var tray = this;
			new GLib.Thread<int>("win-browse-enroll", () => {
				tray.browse_enroll_thread(host, port);
				return 0;
			});
```

in [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `browse_poll`.

#### Replace with

The body of that helper, in `browse_poll`. There is no enroll thread and no helper.

#### Remove

```vala
			return 0;
		}
```

the end of [`shared/Register.vala`](../../shared/Register.vala) `await_verdict`, after the ping returns and `verdict` is still 0.

#### Replace with

```vala
			connection.watch();
			var until = GLib.get_monotonic_time() + 5 * 1000 * 1000; // 5s
			while (this.verdict == 0 && GLib.get_monotonic_time() < until) {
				// This thread owns the connection. watch() reads Offering.accept or Offering.reject.
				GLib.MainContext.@default().iteration(true);
			}
			return 0;
		}
```

### LLM

- ℹ️ Spec clocks: **2.9**, **2.10**, **2.11**, **3**, **6.4**, **6.6**, **6.7** in [`docs/windows-registration.md`](../windows-registration.md).
- ✔️ The user said 0.1.111 cured the tray staying on listening. **2.6**, **2.7**, and **2.8** clocks are cleared.
- ✔️ Phase 6 tells the tray from `browse_poll` while `status` is `BULK_PENDING`. No new method or field.
- ℹ️ Earlier same-machine work stays in [`docs/bugs/2026-12-04-ISSUE-bulk-registration-same-machine.md`](2026-12-04-ISSUE-bulk-registration-same-machine.md). Do not mark that file done from this report.
- ℹ️ Today's server process logged `Offering.status`. Current `TrayServer.browse_poll` does not call it. The tested desktop is an older agent.
- ℹ️ `accept_single` already broadcasts `event.agent` `accepted` and applies the firewall. Phase 1 only moves that call before the notification.
- 🚫 Do not read `/var/lib/argusrm/argus.sqlite` from the agent session. A database copy has to come from the user.
- 🚫 Do not add a method or a field in Phase 1.
- ℹ️ 2026-12-09 tidy. Phases 1, 6, 7, 8, 9, and 11 are in the tree. 2.6, 2.7, and 2.8 were confirmed on 0.1.111. 2.11 was still failing on 0.1.112; Phase 11 is the later read of `Offering.accept` on the enroll thread. The 0.1.125 changelog says the tray leaves pending after accept. That pass is not recorded here. Phase 2's reject text is in the tray and in that same changelog. Still open: Phase 3 (2.10, enroll again after stop and start), Phase 4 (6.6, one row per machine), Phase 5 (first listening heading is **Disconnected**, after reset it is **Not registered**; the program uses **Not registered** for both, and that phase was not approved). Phase 10 stays rejected.
