# Bulk registration stores a new row for every ping from the same machine

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 When the Windows machine starts, it tries to bulk register.
- 🔷 The server accepts every ping and creates a new registration record.
- 🔷 It should have stopped.
- 🔷 The server should have responded to the first registration.
- 🔷 The Windows machine should have stopped sending new registrations.
- 🔷 The server should not accept another registration from the same machine.
- 🔷 After unregister, the server receives a registration request. That part is correct.
- 🔷 The window says disconnected. It is pending registration.
- 🔷 Reject shows up almost at once.
- 🔷 After that reject, the machine must not send another registration while this bulk registration stays open.
- 🔷 Another registration is allowed only after bulk registration is shut down and started again.
- 🔷 After a restart, the machine looks for registration. The window says disconnected and offers reset.
- 🔷 After reset, the window still says trying to connect.
- 🔷 Reset has cleared the server, so the window should say listening for connections.
- 🔷 A reinstall that still has the old registration keeps trying that registration.
- 🔷 Reset is what clears it. After a reset, it must not keep trying.
- 🔷 2026-12-04 16:08, agent 0.1.100. Does not follow **2.3**, **2.7**, and **6.6** in [`docs/windows-registration.md`](../windows-registration.md).

### Still open — 2026-12-04 16:08 on `snappr-win` (agent 0.1.100)

- Does not follow **2.7** or **6.6**. The hover stays on **2.1**, a left click does not open the waiting window, that menu has no **Reset registration**, and a restart stores another row.

### Success scenario

- One Windows machine that hears bulk registration is queued once.
- A later enroll from that same machine gets `pending` again, with the certificate already stored.
- The pending list does not grow a second row for that machine.
- After the first `pending` reply, that Windows agent does not send another enroll.
- It stays on waiting for approval until the controller accepts or rejects it.
- The 🔺 lines in [`docs/windows-registration.md`](../windows-registration.md) are the rest of the pass. A miss cites the number, for example **2.7**. It does not describe the window again.

### Current behavior

- Bulk registration is open.
- The Windows agent enrolls, then enrolls again, and after the approval wait it enrolls again.
- Each enroll becomes another pending registration.
- The later reports are the 🔺 lines in [`docs/windows-registration.md`](../windows-registration.md).

### Codebase observed behavior

- [`server/Offering/Certificate.vala`](../../server/Offering/Certificate.vala) puts a random serial on every signed certificate, then hashes that certificate for `fingerprint`.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `enroll`, when the `0000` batch is queued, looks up an accepted agent by that new fingerprint and otherwise inserts `agent_pending`.
- [`shared/AgentPending.vala`](../../shared/AgentPending.vala) unique key is `fingerprint`, which changes on every sign of the same request.
- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `browse_enroll_thread` calls `try_connection`, then `try_batch`.
- [`shared/Register.vala`](../../shared/Register.vala) `try_batch` calls `try_connection` again, then polls `RPC-Daemon.hello` on the app socket.
- When that wait ends without approval, the tray sets listening again and `browse_poll` enrolls on the next tick.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ Phase 1 — `server/Offering/Rpc.vala` — remember the request

**Why:** the same request text is the same machine. A second enroll replies with the row already queued.

**Where:** `Rpc` fields, then `enroll` just before the new `agent_pending` row, then just after `insert`, then `enroll_success` where the reply certificate and the pending broadcast are built. `reject` and `accept` drop that memory when the row is deleted.

**Depends on:** none.

#### Add — `received`, directly after `rejected_provisional`

Holds the request text and the pending row from the first enroll.

```vala
		private Gee.HashMap<string, Argus.Shared.AgentPending> received {
			get; set; default = new Gee.HashMap<string, Argus.Shared.AgentPending>();
		}
```

#### Add — `enroll`, directly before `var pending_row = new Argus.Shared.AgentPending()`

A request already in `received` is answered with that row and does not insert.

```vala
				if (this.received.has_key(csr)) {
					this.enroll_success(
						request, signed, family, this.received.get(csr), null, false);
					return;
				}
```

#### Add — `enroll`, directly after `insert(pending_row)`

The first request is remembered.

```vala
				this.received.set(csr, pending_row);
```

#### Remove

```vala
			var reply_msg = "ok";
			if (pending_row != null) {
				reply_msg = "pending";
			}
```

#### Replace with

A repeat sends the certificate already stored on the row.

```vala
			var reply_msg = "ok";
			var client_pem = signed.crt_pem;
			if (pending_row != null) {
				reply_msg = "pending";
			}
			if (pending_row != null && !announce_done) {
				client_pem = pending_row.certificate;
			}
```

#### Remove

```vala
				pem_client_certificate = signed.crt_pem,
```

#### Replace with

```vala
				pem_client_certificate = client_pem,
```

#### Remove

```vala
			if (pending_row != null) {
				var name = pending_row.hostname;
```

#### Replace with

A repeat does not broadcast `event.pair` `pending` again.

```vala
			if (pending_row != null) {
				if (!announce_done) {
					return;
				}
				var name = pending_row.hostname;
```

#### Add — `reject`, directly after `deleteId(id)`

The request can be queued again after the row is rejected.

```vala
				var forget = new Gee.ArrayList<string>();
				foreach (var key in this.received.keys) {
					if ((int) this.received.get(key).id == id) {
						forget.add(key);
					}
				}
				foreach (var key in forget) {
					this.received.unset(key);
				}
```

#### Add — `accept`, directly after `deleteId(row.id)`

The request can be queued again after the row is accepted.

```vala
				var forget = new Gee.ArrayList<string>();
				foreach (var key in this.received.keys) {
					if ((int) this.received.get(key).id == row.id) {
						forget.add(key);
					}
				}
				foreach (var key in forget) {
					this.received.unset(key);
				}
```

#### ✔️ Phase 2 — `agent/windows/TrayServer.vala` — `browse_enroll_thread`

**Why:** `try_batch` sends a second registration. When that wait ends, the tray goes back to listening and sends another.

**Where:** from `var code = reg.try_connection` through the branch that sets `LISTENING` when `batch_code` is not zero. The save below that branch stays.

**Depends on:** Phase 1.

`browse_poll` already starts one worker. That worker does the socket calls. Tray state changes in `Idle.add` only. The status wait stays on that same worker, in a straight loop. No second thread. No `Idle.add` inside the wait. One `Idle.add` at the end chooses listening or the save that follows.

#### Remove

```vala
			var code = reg.try_connection(host, port, "0000");
			var batch_code = -1;
			var pending_path = code == 0 && reg.pending;
			if (pending_path) {
				GLib.Idle.add(() => {
					reg.status = Argus.Shared.Register.Status.BULK_PENDING;
					app.state_changed();
					return false;
				});
				batch_code = reg.try_batch(host, port);
			}
			GLib.Idle.add(() => {
				this.browse_enroll_busy = false;
				if (reg.detail == "number rejected") {
					reg.adopt_probed_server(host, port);
					reg.status = Argus.Shared.Register.Status.NEED_PIN;
					app.state_changed();
					return false;
				}
				if (code != 0) {
					return false;
				}
				if (pending_path && batch_code != 0) {
					reg.status = Argus.Shared.Register.Status.LISTENING;
					app.state_changed();
					return false;
				}
```

#### Replace with

One registration on the worker already running. The wait is a straight loop on that worker. Tray changes are the `Idle.add` calls already used here: one to show waiting, one at the end. Accepted falls through to the save that follows this block.

```vala
			var code = reg.try_connection(host, port, "0000");
			var verdict = "";
			if (code == 0 && reg.pending) {
				GLib.Idle.add(() => {
					reg.status = Argus.Shared.Register.Status.BULK_PENDING;
					app.state_changed();
					return false;
				});
			}
			GLib.TlsCertificate? tls_cert = null;
			if (code == 0 && reg.pending && reg.server_row != null) {
				try {
					tls_cert = reg.server_row.tls_certificate();
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
			}
			while (code == 0 && reg.pending && tls_cert != null && verdict == "") {
				GLib.Thread.usleep(20 * 1000 * 1000);
				var opened = new OLLMrpc.Transport.TlsClient(host, port) {
					accept_any = true,
					tls_certificate = tls_cert
				};
				OLLMrpc.Response? response = null;
				try {
					response = opened.call(new OLLMrpc.Request() {
						method = "Offering.status"
					});
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
				if (response == null) {
					continue;
				}
				if (response.error != null) {
					GLib.warning("%s", response.error.message);
					continue;
				}
				if (response.msg == "accepted" || response.msg == "rejected") {
					verdict = response.msg;
				}
			}
			GLib.Idle.add(() => {
				this.browse_enroll_busy = false;
				if (reg.detail == "number rejected") {
					reg.adopt_probed_server(host, port);
					reg.status = Argus.Shared.Register.Status.NEED_PIN;
					app.state_changed();
					return false;
				}
				if (code != 0) {
					return false;
				}
				if (reg.pending && verdict != "accepted") {
					reg.status = Argus.Shared.Register.Status.LISTENING;
					app.state_changed();
					return false;
				}
```

#### ✔️ Phase 3 — the windows that do not match the flow

**Why:** [`docs/windows-registration.md`](../windows-registration.md) is the spec. A 🔺 line is a sentence the program does not do.

**Depends on:** Phase 1 and Phase 2 are already applied.

Reinstall keeps a saved registration. This phase does not delete it.

##### Reject holds until bulk is started again — `server/Offering/Rpc.vala`, `agent/windows/TrayServer.vala`

#### Add — `rejected_request`, directly after `received`

A rejected request is remembered until the next bulk open.

```vala
		private Gee.HashSet<string> rejected_request {
			get; set; default = new Gee.HashSet<string>();
		}
```

#### Add — `open`, when `pending` is true, directly before `update_bulk`

Starting bulk registration allows that machine to enroll again.

```vala
				this.rejected_request.clear();
```

#### Add — `enroll`, directly before `this.received.has_key(csr)`

A request rejected in this bulk opening does not insert a row.

```vala
				if (this.rejected_request.contains(csr)) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INVALID_REQUEST("rejected")
					});
					return;
				}
```

#### Remove

```vala
				foreach (var key in forget) {
					this.received.unset(key);
				}
```

This remove is the loop in `reject` only. The same loop in `accept` stays.

#### Replace with

```vala
				foreach (var key in forget) {
					this.rejected_request.add(key);
					this.received.unset(key);
				}
```

#### Remove — `docs/rpc-commands.md`, the batch sentence inside `Offering.enroll`

```markdown
  - The batch flag with pin `0000`, while the registration window is open, appends `agent_pending` and replies `msg` `pending`. The reply object is the same as a finished registration. The first of those clears the issued number and broadcasts `event.pair` with action `pending`. The registration socket stays open. A later enroll with the same certificate request replies `pending` again, sends the certificate already stored on that row, and does not insert another row or broadcast `pending` again. A different request still queues. `Offering.accept` and `Offering.reject` drop that remembered request. The server restart drops it too. A typed pin after the first queued enroll is `number rejected`. The app firewall is not changed. `0000` without the flag is `number rejected`.
```

#### Replace with

```markdown
  - The batch flag with pin `0000`, while the registration window is open, appends `agent_pending` and replies `msg` `pending`. The reply object is the same as a finished registration. The first of those clears the issued number and broadcasts `event.pair` with action `pending`. The registration socket stays open. A later enroll with the same certificate request replies `pending` again, sends the certificate already stored on that row, and does not insert another row or broadcast `pending` again. A different request still queues. `Offering.reject` remembers that request until the next `Offering.open` with `pending` true. A repeat enroll until then is `rejected` and does not insert a row. `Offering.accept` drops the remembered request. The server restart drops it too. A typed pin after the first queued enroll is `number rejected`. The app firewall is not changed. `0000` without the flag is `number rejected`.
```

#### Add — `bulk_rejected`, directly after `browse_enroll_busy`

```vala
		private bool bulk_rejected { get; set; default = false; }
```

#### Add — `browse_poll`, directly after the `NEED_PIN` block

While the broadcast is still up, a rejected machine does not enroll. The broadcast going away clears the hold. The next bulk open can enroll.

```vala
			if (this.bulk_rejected) {
				var line = this.application.browse.poll();
				if (line == "" || line == "none") {
					this.bulk_rejected = false;
				}
				return true;
			}
```

#### Remove

```vala
				if (reg.pending && verdict != "accepted") {
					reg.status = Argus.Shared.Register.Status.LISTENING;
					app.state_changed();
					return false;
				}
```

#### Replace with

```vala
				if (verdict == "rejected" || reg.detail == "rejected") {
					this.bulk_rejected = true;
					reg.status = Argus.Shared.Register.Status.LISTENING;
					app.state_changed();
					return false;
				}
				if (reg.pending && verdict != "accepted") {
					reg.status = Argus.Shared.Register.Status.LISTENING;
					app.state_changed();
					return false;
				}
```

##### Connecting hover — `agent/windows/TrayServer.vala`, `agent/windows/tray/Tray.vala`

The hover says **Connecting** only while `reconnect_until` is still ahead. That is the dial. Any other state keeps its own sentence. After reset that timer is cleared before the tray is told, so the hover does not say **Connecting**.

#### Remove

```vala
					return "Trying to reconnect";
```

#### Replace with

```vala
					return "Connecting";
```

#### Remove

```vala
						this.status_notice = new Argus.Shared.Notice(
							"Trying to reconnect",
```

#### Replace with

```vala
						this.status_notice = new Argus.Shared.Notice(
							"Connecting",
```

#### Remove — `on_notification`

```vala
				if (this.attempt_host != "") {
					host_line = "Trying to reconnect to " + this.attempt_host + "\n\n";
				}
```

#### Replace with

```vala
				if (this.attempt_host != "") {
					host_line = "Trying to connect to " + this.attempt_host + "\n\n";
				}
```

#### Remove — `on_timer`, where the notice is created

```vala
						if (this.attempt_host != "") {
							host_line = "Trying to reconnect to " + this.attempt_host + "\n\n";
						}
```

#### Replace with

```vala
						if (this.attempt_host != "") {
							host_line = "Trying to connect to " + this.attempt_host + "\n\n";
						}
```

#### Remove

```vala
								tick_host = "Trying to reconnect to " + this.attempt_host + "\n\n";
```

#### Replace with

```vala
								tick_host = "Trying to connect to " + this.attempt_host + "\n\n";
```

##### After reset — `agent/Connection.vala`, `agent/windows/TrayServer.vala`, `shared/RegisterWindow.vala`, `agent/windows/tray/Tray.vala`

Reset clears the reconnect timer and sets listening. The open connect window is closed and the **Not registered** window is shown. The certificate clear already in `reset_registration` is what a later start sees. A reinstall that was not reset still has that registration.

#### Add — `listen_heading`, directly after `listening_ui`

```vala
		public string listen_heading { get; set; default = "Not registered"; }
```

#### Add — `show_add`, in the `use_pipe && listening_ui` branch, directly before `this.status_heading.visible = true`

```vala
				this.status_heading.label = this.listen_heading;
```

#### Remove

```vala
					case Argus.Shared.Register.Status.LISTENING:
						if (this.window_up && this.registration.reg.phase ==
							Argus.Shared.Register.Phase.AWAITING_PIN) {
							this.registration.listening_ui = true;
							this.registration.show_add();
						}
						break;
```

#### Replace with

```vala
					case Argus.Shared.Register.Status.LISTENING:
						if (this.notice_up && this.attempt_open) {
							this.attempt_open = false;
							this.status_notice.close();
							this.present(true);
						}
						if (this.window_up) {
							this.registration.listen_heading = "Not registered";
							this.registration.listening_ui = true;
							this.registration.show_add();
						}
						break;
```

#### Remove

```vala
				this.registration.use_pipe = true;
				this.registration.listening_ui =
					this.register_status == Argus.Shared.Register.Status.LISTENING;
```

#### Replace with

```vala
				this.registration.use_pipe = true;
				this.registration.listen_heading = "Not registered";
				this.registration.listening_ui =
					this.register_status == Argus.Shared.Register.Status.LISTENING;
```

#### Remove

```vala
			if (this.scheduler_source_id != 0) {
				GLib.Source.remove(this.scheduler_source_id);
				this.scheduler_source_id = 0;
			}
		}
```

#### Replace with

```vala
			if (this.scheduler_source_id != 0) {
				GLib.Source.remove(this.scheduler_source_id);
				this.scheduler_source_id = 0;
			}
			this.reconnect_until = 0;
			this.app.status_notice = "";
		}
```

#### Remove

```vala
			if (this.browse_poll_id == 0) {
				this.browse_poll_id = GLib.Timeout.add(200, this.browse_poll);
				this.registration.status = Argus.Shared.Register.Status.LISTENING;
			}
			this.application.state_changed();
```

#### Replace with

```vala
			this.registration.status = Argus.Shared.Register.Status.LISTENING;
			if (this.browse_poll_id == 0) {
				this.browse_poll_id = GLib.Timeout.add(200, this.browse_poll);
			}
			this.application.status_notice = "";
			this.application.state_changed();
```

### LLM

- ℹ️ `docs/bug-fix-process.md`, `docs/rpc-commands.md`, `server/Offering/Rpc.vala`, `server/Offering/Certificate.vala`, `shared/AgentPending.vala`, `agent/windows/TrayServer.vala`, `shared/Register.vala`.
- 🚫 The first edit parsed every pending certificate inside `enroll`, added a static helper, and replaced the Windows wait with a status loop. That is reverted. No product files from that edit remain.
- ℹ️ 2026-12-04: user decision. Match the request. Keep that set in memory. No new column. The certificate serial is not the check.
- ℹ️ A server restart drops the memory set. A repeat after that can insert another row until the set is filled again.
- ℹ️ 2026-12-04: user decision. Windows sends one registration, then only asks if it was accepted or rejected.
- ✔️ 2026-12-04: applied. `server/Offering/Rpc.vala` remembers the request. `agent/windows/TrayServer.vala` enrolls once, then polls `Offering.status`. `docs/rpc-commands.md` describes the repeat reply.
- ✔️ `meson test -C build offering-registration` — 1/1 OK. A second enroll of the same request stays one pending row and returns the first certificate.
- ✔️ 2026-12-04: Phase 3 applied. Reject holds until the next bulk open. Connecting is only the live dial. Reset clears that dial and shows Not registered.
- ✔️ 2026-12-04: reset left a connection-failed notice up, because only the connect countdown was closed. Listening now closes whatever notice is open.
- ✔️ 2026-12-04: snappr-win after reset. The server row is soft-deleted. `client.pem`, `client-key.pem`, and `client.csr` from 14:45 are still in the SYSTEM profile `AppData\Local\argus`. The agent log says `no saved server` every five seconds and the tray says Connecting, because a leftover certificate counts as registered. A start with no live row now deletes those files and listens, and does not dial.
