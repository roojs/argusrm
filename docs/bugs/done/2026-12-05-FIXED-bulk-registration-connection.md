# Bulk registration does not keep the waiting connection open

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 After the notify, wait two seconds, then drop the pending row.
- 🔷 A rejected agent says the server rejected this machine.
- 🔷 It suggests asking the server to restart registration if this machine should be let in.
- 🔷 That text is shown on the registration dialog.
- 🔷 The agent does not enroll again while this bulk registration stays open.
- 🔷 The ping on the open registration connection is `Offering.ping`.
- 🔷 The notification on that connection uses the same name as the call: `Offering.accept` or `Offering.reject`.

### Success scenario

- Pending, ping, reconnect, and the verdict use one registration connection.
- The server notifies `Offering.accept` or `Offering.reject` on that connection.
- Two seconds after that notify, the pending row is dropped.
- Stopping bulk notifies every waiting machine.
- A dropped controller does not pause or close bulk.

### Current behavior

- Flagged in the protocol table
  - **8.1** `phase = ENROLLING` is set before the pending reply.
  - **8.7** The agent polls `Offering.status` every 20 seconds.
  - The enroll call does not stay open.
  - **8.8** `try_batch` polls hello on the management socket, then deletes the certificate.
  - **8.9** A failed reconnect does not count as rejected.
  - **8.10** Accept and reject are not pushed.
  - The agent learns them by polling.
  - **8.11** Accept deletes the pending row in the same call.
  - **8.12** Reject deletes the pending row in the same call.
  - **8.13** Stop bulk withdraws the broadcast and does not notify the pending machines.
  - **3.4** A dropped controller pauses bulk when pending rows remain, and closes it when the table is empty.

### Codebase observed behavior

- [`agent/windows/TrayServer.vala`](../../../agent/windows/TrayServer.vala) `browse_enroll_thread` sleeps 20 seconds and calls `Offering.status` on a new connection.
- [`shared/Register.vala`](../../../shared/Register.vala) `try_batch` calls `try_connection` again, then polls `RPC-Daemon.hello` on the management socket, then deletes the certificate.
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `accept()` and `reject()` call `AgentPending.deleteId` in that same call.
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `close()` with `pending` true calls `update_bulk(POLLING)` and replies `ok`.
  - It does not notify the pending machines.
- [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) `DeskState.ARM` starts a 250 millisecond watch on `supervising_connection`.
  - A dropped owner calls `update_bulk(POLLING)` when pending rows remain, otherwise `CLOSED`.

```vala
this.update_bulk(pending_rows.size > 0 ? DeskState.POLLING : DeskState.CLOSED);
GLib.debug("registration closed after controller disconnected");
```

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

The steps are [`docs/registration-protocol.md`](../../registration-protocol.md). Apply these phases in order.

### Phase 4 — bulk connection stays open ✔️

Protocol steps **8.1**, **8.7**, **8.8**, **8.9**, and **8.10**.

- **Why:** pending, ping, reconnect, and the verdict all use one registration connection.
- **Where:** [`shared/Register.vala`](../../../shared/Register.vala) `try_connection` and `try_batch`, [`agent/windows/TrayServer.vala`](../../../agent/windows/TrayServer.vala) `browse_enroll_thread`, [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `ping`, [`server/Net/SslConnection.vala`](../../../server/Net/SslConnection.vala) `allow_request`. The accept and reject writes are in phase 5.
- The agent is not registering until the pending reply.
- After `pending`, the connection stays open and the agent calls `Offering.ping` on it.
- A dropped connection sends the bulk enroll again.
  - The agent is not registering until the reply.
  - A request that is still queued is answered `pending`.
- A reconnect that cannot reach the server counts as rejected.
  - An agent that is listening goes back to waiting.
  - The registration dialog ends with `Registration failed`.
- The server notifies `Offering.accept` or `Offering.reject` on that open connection.
- A rejected agent shows `The server rejected this machine. Ask the server to restart registration if it should be let in.`
- The registration dialog shows that same text.
- The agent does not enroll again while this bulk registration stays open.
- Five seconds between `Offering.ping` calls. The sleep is marked `// 5s`.
- The notification handler is attached when the client is constructed. It sets `verdict` to `1` for accept and `-1` for reject. `0` is still waiting.
- The loop stays in `try_connection`. Each pass calls `await_verdict`. A non-zero return enrolls again.
- `pin`, `csr`, `device`, `family`, and `connection` are fields on `Register`. `await_verdict` takes no arguments.

#### Add — [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala), directly after `rejected_request`

```vala
		/**
		 * Registration connection for each waiting pending id.
		 *
		 * ''Offering.enroll'' stores it. Accept, reject, and close
		 * write the notification on it.
		 */
		private Gee.HashMap<int, OLLMrpc.Transport.Connection> waiting {
			get; set; default = new Gee.HashMap<int, OLLMrpc.Transport.Connection>();
		}

		/**
		 * Certificate request for each pending id.
		 *
		 * ''received'' is keyed by that request. Accept and reject
		 * use this id to drop the entry.
		 */
		private Gee.HashMap<int, string> request_key {
			get; set; default = new Gee.HashMap<int, string>();
		}
```

#### Remove — `rpc_register`, the `add_class` list

```vala
				"enroll", "ssssbbss",
				"status", "",
				"accept", "ai",
				"reject", "ai"
```

#### Replace with

```vala
				"enroll", "ssssbbss",
				"status", "",
				"ping", "",
				"accept", "ai",
				"reject", "ai"
```

#### Add — `ping`, directly after `status`

```vala
		/**
		 * Keep the registration connection that is waiting.
		 *
		 * The agent calls this on the same connection that
		 * received ''pending''. The reply is ''ok''.
		 *
		 * @param request the ping call
		 */
		public void ping(OLLMrpc.Request request)
		{
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
```

#### Remove — the repeat pending reply in `enroll`

```vala
				if (this.received.has_key(csr)) {
					this.enroll_success(
						request, signed, family, this.received.get(csr), null, false);
					return;
				}
```

#### Replace with

```vala
				if (this.received.has_key(csr)) {
					var queued_row = this.received.get(csr);
					this.waiting.set((int) queued_row.id, request.connection);
					this.enroll_success(
						request, signed, family, queued_row, null, false);
					return;
				}
```

#### Add — directly before `enroll_success` for the new pending row

```vala
				this.request_key.set((int) pending_row.id, csr);
				this.waiting.set((int) pending_row.id, request.connection);
```

#### Add — [`docs/rpc-commands.md`](../../rpc-commands.md), directly after `Offering.status`

```markdown
### `Offering.ping`

- Socket: the registration connection that received `pending`.
- Direction: agent calls the server.
- Arguments: none.
- Reply `msg`: `ok`.
- The same connection stays open. Accept and reject write `Offering.accept` or `Offering.reject` on it.
- ℹ️ The method is `server/Offering/Rpc.vala`.
```

#### Remove — [`shared/Register.vala`](../../../shared/Register.vala) `try_connection`, the enroll call

```vala
			OLLMrpc.Response response;
			try {
				var connection = new OLLMrpc.Transport.TlsClient(host, port) {
					accept_any = true
				};
				response = connection.call(new OLLMrpc.Request() {
					method = "Offering.enroll",
					args = OLLMrpc.args("ssssbbss", pin, csr, device,
						family, this.is_controller, this.batch, this.username, this.hostname)
				});
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				this.detail = e.message;
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
```

#### Replace with

```vala
			this.pin = pin;
			this.csr = csr;
			this.device = device;
			this.family = family;
			this.verdict = 0;
			this.connection = new OLLMrpc.Transport.TlsClient(host, port) {
				accept_any = true
			};
			this.connection.notification.connect((notif) => {
				if (notif.method == "Offering.accept") {
					this.verdict = 1;
				}
				if (notif.method == "Offering.reject") {
					this.verdict = -1;
				}
			});
			OLLMrpc.Response response;
			try {
				response = this.connection.call(new OLLMrpc.Request() {
					method = "Offering.enroll",
					args = OLLMrpc.args("ssssbbss", this.pin, this.csr, this.device,
						this.family, this.is_controller, this.batch, this.username, this.hostname)
				});
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				this.detail = e.message;
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
```

#### Remove — the pending flag at the end of `try_connection`

```vala
			if (response.msg == "pending") {
				this.pending = true;
			}
			return 0;
```

#### Replace with

```vala
			if (response.msg != "pending") {
				return 0;
			}
			this.pending = true;
			this.phase = Phase.ENROLLING;
			this.status = Status.BULK_PENDING;
			while (this.verdict == 0) {
				var code = this.await_verdict();
				if (code == 0) {
					continue;
				}
				var again_host = this.connection.host;
				var again_port = this.connection.port;
				this.connection = new OLLMrpc.Transport.TlsClient(again_host, again_port) {
					accept_any = true
				};
				this.connection.notification.connect((notif) => {
					if (notif.method == "Offering.accept") {
						this.verdict = 1;
					}
					if (notif.method == "Offering.reject") {
						this.verdict = -1;
					}
				});
				try {
					response = this.connection.call(new OLLMrpc.Request() {
						method = "Offering.enroll",
						args = OLLMrpc.args("ssssbbss", this.pin, this.csr, this.device,
							this.family, this.is_controller, this.batch, this.username, this.hostname)
					});
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					this.detail = "Registration failed";
					this.pending = false;
					return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
				}
				if (response.error != null) {
					this.detail = response.error.message;
					this.pending = false;
					return response.error.code;
				}
				if (response.msg != "pending" && this.verdict == 0) {
					this.verdict = 1;
				}
			}
			if (this.verdict < 0) {
				this.detail = "The server rejected this machine. Ask the server to restart registration if it should be let in.";
				this.phase = Phase.FAILED;
				this.pending = false;
				return (int) OLLMrpc.RpcErrorCode.INVALID_REQUEST;
			}
			this.pending = false;
			this.phase = Phase.SUCCEEDED;
			this.status = Status.REGISTERED;
			return 0;
```

#### Remove — `try_connection`, the pending sentence in the docblock

```vala
		 * A stored certificate is replaced. A ''pending'' reply
		 * stores those files and sets {@link pending}.
		 * {@link try_batch} polls the normal port after that.
```

#### Replace with

```vala
		 * A stored certificate is replaced. A ''pending'' reply
		 * stores those files and sets {@link pending}.
		 * Each pass calls {@link await_verdict}.
```

#### Add — [`shared/Register.vala`](../../../shared/Register.vala) `await_verdict`, directly before `try_connection`

```vala
		/**
		 * Ping the open registration connection once.
		 *
		 * Returns when {@link verdict} is already set. Otherwise
		 * sleeps five seconds. A missed call returns an error code.
		 *
		 * @return zero to keep waiting, otherwise an
		 *   {@link OLLMrpc.RpcErrorCode} value
		 */
		private int await_verdict()
		{
			var connection = this.connection;
			if (connection == null) {
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			try {
				var ping = connection.call(new OLLMrpc.Request() {
					method = "Offering.ping"
				});
				if (ping.error != null) {
					GLib.warning("%s", ping.error.message);
					return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
				}
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			if (this.verdict != 0) {
				return 0;
			}
			GLib.Thread.usleep(5 * 1000 * 1000); // 5s
			return 0;
		}
```

#### Add — [`shared/Register.vala`](../../../shared/Register.vala), directly after `pending`

```vala
		/**
		 * 0 waiting, 1 accepted, -1 rejected.
		 *
		 * The handler on the registration client sets this when
		 * the client is constructed.
		 */
		public int verdict = 0;

		/**
		 * Open registration client for this attempt.
		 */
		private OLLMrpc.Transport.TlsClient? connection = null;

		/**
		 * Pin sent with the enroll.
		 */
		private string pin = "";

		/**
		 * Certificate request sent with the enroll.
		 */
		private string csr = "";

		/**
		 * Requester name sent with the enroll.
		 */
		private string device = "";

		/**
		 * Operating-system family sent with the enroll.
		 */
		private string family = "";
```

#### Remove — [`shared/Register.vala`](../../../shared/Register.vala) `pending`

```vala
		 * The certificate files are stored. This attempt does not
		 * call the registration port again. {@link try_batch}
		 * polls the normal port when this is set.
```

#### Replace with

```vala
		 * The certificate files are stored. The same registration
		 * connection stays open until accept or reject.
```

#### Remove — `try_batch`, the open-retry check

```vala
				if (code == 0) {
					break;
				}
				if (code != (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR) {
					GLib.stderr.printf("Registration failed: %d\n", code);
					return code;
				}
```

#### Replace with

```vala
				if (code == 0) {
					break;
				}
				if (this.detail == "Registration failed") {
					GLib.stderr.printf("Registration failed: %d\n", code);
					return code;
				}
				if (code != (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR) {
					GLib.stderr.printf("Registration failed: %d\n", code);
					return code;
				}
```

#### Remove — `try_batch`, the docblock sentences about the poll

```vala
		 * about three minutes. A pending reply is polled on the
		 * stored normal port every twenty seconds, fifteen times.
		 * Stdout is one line, rewritten in place. If none of those
		 * connects, the stored certificate is deleted.
		 *
		 * @param host Argus Remote Manager address
		 * @param port registration port
		 * @param requester device string stored with the machine
		 * @return zero when the certificate is accepted, otherwise
		 *   an {@link OLLMrpc.RpcErrorCode} value, or 1 when the
		 *   wait ends without approval
```

#### Replace with

```vala
		 * about three minutes. A pending reply stays on that
		 * connection until accept or reject.
		 *
		 * @param host Argus Remote Manager address
		 * @param port registration port
		 * @param requester device string stored with the machine
		 * @return zero when the certificate is accepted, otherwise
		 *   an {@link OLLMrpc.RpcErrorCode} value
```

#### Remove — `try_batch`, the hello poll

```vala
			if (!this.pending) {
				return 0;
			}
			if (this.server_row == null || !this.server_row.has_certificate) {
				GLib.stderr.printf("Registration was not approved.\n");
				return 1;
			}
			GLib.InetSocketAddress poll;
			try {
				poll = this.server_row.socket(0);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				GLib.stderr.printf("Registration was not approved.\n");
				return 1;
			}
			var poll_host = poll.get_address().to_string();
			var poll_port = poll.get_port();
			GLib.TlsCertificate tls_cert;
			try {
				tls_cert = this.server_row.tls_certificate();
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				GLib.stderr.printf("Registration was not approved.\n");
				return 1;
			}
			var approved = false;
			var attempt = 0;
			var polled = GLib.get_monotonic_time();
			while (attempt < 15) {
				attempt++;
				GLib.stdout.printf(
					"\rWaiting for registration to be approved, try %d of 15",
					attempt);
				GLib.stdout.flush();
				var opened = new OLLMrpc.Transport.TlsClient(poll_host, (uint16) poll_port) {
					accept_any = true,
					tls_certificate = tls_cert
				};
				opened.timeout = 5;
				var connected = false;
				try {
					opened.open();
					connected = true;
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
				OLLMrpc.Response? response = null;
				if (connected) {
					try {
						response = opened.call(new OLLMrpc.Request() {
							method = "RPC-Daemon.hello",
							args = OLLMrpc.args("iss", 1, "argus-agent", Argus.VERSION)
						});
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
				}
				if (response != null && response.error != null) {
					GLib.warning("%s", response.error.message);
				} else if (response != null) {
					var daemon = new OLLMrpc.Daemon();
					daemon.version = response.retval.get_string();
					var order = daemon.compare(Argus.VERSION, 2);
					if (order < 0) {
						GLib.stdout.printf("\n");
						GLib.stderr.printf("The server is %s. This client is %s.\n", daemon.version, Argus.VERSION);
						this.server_row = null;
						return 1;
					}
					if (order > 0) {
						GLib.warning("This client is %s. The server is %s.", Argus.VERSION, daemon.version);
					}
					approved = true;
				}
				if (approved) {
					break;
				}
				if (attempt >= 15) {
					break;
				}
				var wait_until = polled + (int64) attempt * 20 * 1000 * 1000;
				var now = GLib.get_monotonic_time();
				if (now >= wait_until) {
					continue;
				}
				GLib.Thread.usleep((ulong) (wait_until - now));
			}
			GLib.stdout.printf("\n");
			GLib.stdout.flush();
			if (!approved) {
				this.server_row = null;
				GLib.stderr.printf("Registration was not approved.\n");
				return 1;
			}
			return 0;
```

#### Replace with

```vala
			return 0;
```

#### Remove — [`agent/windows/TrayServer.vala`](../../../agent/windows/TrayServer.vala) `browse_poll`, the enroll phase before the thread

```vala
			reg.phase = Argus.Shared.Register.Phase.ENROLLING;
```

#### Remove — [`server/Net/SslConnection.vala`](../../../server/Net/SslConnection.vala) `allow_request`

```vala
			if (request.method == "Offering.enroll" ||
				request.method == "Offering.status") {
				return true;
			}
```

#### Replace with

```vala
			if (request.method == "Offering.enroll" ||
				request.method == "Offering.status" ||
				request.method == "Offering.ping") {
				return true;
			}
```

#### Remove — the class docblock

```vala
	 * An unknown certificate may only call
	 * ''Offering.enroll'' and ''Offering.status''.
```

#### Replace with

```vala
	 * An unknown certificate may only call ''Offering.enroll'',
	 * ''Offering.status'', and ''Offering.ping''.
```

#### Remove — `allow_request`, the method docblock

```vala
		 * Unknown certificates may only call
		 * ''Offering.enroll'' and ''Offering.status''.
```

#### Replace with

```vala
		 * Unknown certificates may only call ''Offering.enroll'',
		 * ''Offering.status'', and ''Offering.ping''.
```

#### Remove — `browse_enroll_thread`, from `var verdict` through the idle that saves

```vala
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
				if (reg.detail == "number rejected") {
					reg.adopt_probed_server(host, port);
					reg.phase = Argus.Shared.Register.Phase.AWAITING_PIN;
					reg.status = Argus.Shared.Register.Status.NEED_PIN;
					app.state_changed();
					return false;
				}
				if (code != 0) {
					reg.phase = Argus.Shared.Register.Phase.FAILED;
					reg.status = Argus.Shared.Register.Status.LISTENING;
					app.state_changed();
					return false;
				}
				if (verdict == "rejected" || reg.detail == "rejected") {
					reg.phase = Argus.Shared.Register.Phase.FAILED;
					reg.status = Argus.Shared.Register.Status.LISTENING;
					app.state_changed();
					return false;
				}
				if (reg.pending && verdict != "accepted") {
					reg.phase = Argus.Shared.Register.Phase.ENROLLING;
					reg.status = Argus.Shared.Register.Status.BULK_PENDING;
					app.state_changed();
					return false;
				}
				var row = new Argus.Agent.SQT.Server() {
					data_dir = app.data_dir,
				};
				if (!reg.save(row)) {
					return false;
				}
				if (this.browse_poll_id != 0) {
					GLib.Source.remove(this.browse_poll_id);
					this.browse_poll_id = 0;
				}
				reg.phase = Argus.Shared.Register.Phase.SUCCEEDED;
				reg.status = Argus.Shared.Register.Status.REGISTERED;
				app.attach_connection();
				return false;
			});
```

#### Replace with

```vala
			GLib.Idle.add(() => {
				if (reg.detail == "number rejected") {
					reg.adopt_probed_server(host, port);
					reg.phase = Argus.Shared.Register.Phase.AWAITING_PIN;
					reg.status = Argus.Shared.Register.Status.NEED_PIN;
					app.state_changed();
					return false;
				}
				if (reg.detail == "The server rejected this machine. Ask the server to restart registration if it should be let in.") {
					app.state_changed();
					return false;
				}
				if (reg.detail == "Registration failed") {
					reg.phase = Argus.Shared.Register.Phase.BROWSING;
					reg.status = Argus.Shared.Register.Status.LISTENING;
					app.state_changed();
					return false;
				}
				if (code != 0) {
					reg.phase = Argus.Shared.Register.Phase.FAILED;
					reg.status = Argus.Shared.Register.Status.LISTENING;
					app.state_changed();
					return false;
				}
				var row = new Argus.Agent.SQT.Server() {
					data_dir = app.data_dir,
				};
				if (!reg.save(row)) {
					return false;
				}
				if (this.browse_poll_id != 0) {
					GLib.Source.remove(this.browse_poll_id);
					this.browse_poll_id = 0;
				}
				reg.phase = Argus.Shared.Register.Phase.SUCCEEDED;
				reg.status = Argus.Shared.Register.Status.REGISTERED;
				app.state_changed();
				app.attach_connection();
				return false;
			});
```

### Phase 5 — drop the row after the machine has the result ✔️

Protocol steps **8.11** and **8.12**. Each ticked row is notified, then that row waits two seconds. The controller reply is immediate.

- **Why:** the machine needs time to process the notification before the row is gone.
- **Where:** [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `accept()`, `accept_single()`, `reject()`, and `reject_single()`, and [`server/tests/offering-registration.vala`](../../../server/tests/offering-registration.vala).

#### Remove — `accept`

```vala
		public void accept(OLLMrpc.Request request, int[] ids)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (ids.length < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("nothing selected")
				});
				return;
			}
			var changed = false;
			var pending_rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
			Argus.Shared.AgentPending.query(this.app.db).select("", pending_rows);
			var pending_by_id = new Gee.HashMap<int, Argus.Shared.AgentPending>();
			foreach (var pending_row in pending_rows) {
				pending_by_id.set((int) pending_row.id, pending_row);
			}
			foreach (var id in ids) {
				if (!pending_by_id.has_key(id)) {
					continue;
				}
				var row = pending_by_id.get(id);
				if (row.hostname != "") {
					var old_rows = new Gee.ArrayList<Argus.Shared.Agent>();
					var old_int = new Gee.HashMap<string, int>();
					var old_text = new Gee.HashMap<string, string>();
					old_int.set("status", 1);
					old_text.set("hostname", row.hostname);
					old_text.set("fingerprint", row.fingerprint);
					Argus.Shared.Agent.query(this.app.db).selectWhere(
						"WHERE hostname = $hostname AND status = $status AND fingerprint != $fingerprint",
						old_int, old_text, old_rows);
					foreach (var old in old_rows) {
						var live = this.app.ssl_listen.by_id.get((int) old.id);
						if (live != null) {
							live.write(new OLLMrpc.Notification() {
								method = "agent.removed"
							});
							live.stop();
						}
						Argus.Shared.Agent.query(this.app.db).deleteId((int) old.id);
					}
				}
				var existing = new Gee.ArrayList<Argus.Shared.Agent>();
				var have_int = new Gee.HashMap<string, int>();
				var have_text = new Gee.HashMap<string, string>();
				have_text.set("fingerprint", row.fingerprint);
				Argus.Shared.Agent.query(this.app.db).selectWhere(
					"WHERE fingerprint = $fingerprint",
					have_int, have_text, existing);
				if (existing.size < 1) {
					Argus.Shared.Agent.query(this.app.db).insert(new Argus.Shared.Agent() {
						fingerprint = row.fingerprint,
						status = 1,
						ip = row.ip,
						created = new GLib.DateTime.now_utc().to_unix(),
						requester = row.requester,
						hostname = row.hostname
					});
				}
				Argus.Shared.AgentPending.query(this.app.db).deleteId(row.id);
				var forget = new Gee.ArrayList<string>();
				foreach (var key in this.received.keys) {
					if ((int) this.received.get(key).id == row.id) {
						forget.add(key);
					}
				}
				foreach (var key in forget) {
					this.received.unset(key);
				}
				if (row.fingerprint != "") {
					var stalled_fingerprint = row.fingerprint;
					GLib.Timeout.add_seconds(30 * 60, () => {
						this.app.broadcast(new OLLMrpc.Notification() {
							method = "event.pair",
							action = "stalled",
							args = OLLMrpc.args("s", stalled_fingerprint)
						});
						return false;
					});
				}
				changed = true;
			}
			if (!changed) {
				request.reply(new OLLMrpc.Response() {
					msg = "ok"
				});
				return;
			}
			this.app.db.backupDB();
			this.app.firewall.apply(
				SQT.Agent.allowlist(this.app.db, this.app.interfaces));
			this.app.broadcast(new OLLMrpc.Notification() {
				method = "event.agent",
				action = "accepted"
			});
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
```

#### Replace with

```vala
		public void accept(OLLMrpc.Request request, int[] ids)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (ids.length < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("nothing selected")
				});
				return;
			}
			var pending_rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
			Argus.Shared.AgentPending.query(this.app.db).select("", pending_rows);
			var pending_by_id = new Gee.HashMap<int, Argus.Shared.AgentPending>();
			foreach (var pending_row in pending_rows) {
				pending_by_id.set((int) pending_row.id, pending_row);
			}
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
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
```

#### Add — `accept_single`, directly before `accept`

```vala
		/**
		 * Turn one pending row into an agent.
		 *
		 * Deletes an older accepted row with the same hostname.
		 * Drops this pending row. An empty fingerprint returns
		 * after that. A fingerprint arms the stalled timer.
		 *
		 * @param row the pending machine
		 */
		private void accept_single(Argus.Shared.AgentPending row)
		{
			if (row.hostname != "") {
				var old_rows = new Gee.ArrayList<Argus.Shared.Agent>();
				var old_int = new Gee.HashMap<string, int>();
				var old_text = new Gee.HashMap<string, string>();
				old_int.set("status", 1);
				old_text.set("hostname", row.hostname);
				old_text.set("fingerprint", row.fingerprint);
				Argus.Shared.Agent.query(this.app.db).selectWhere(
					"WHERE hostname = $hostname AND status = $status AND fingerprint != $fingerprint",
					old_int, old_text, old_rows);
				foreach (var old in old_rows) {
					var old_live = this.app.ssl_listen.by_id.get((int) old.id);
					if (old_live != null) {
						old_live.write(new OLLMrpc.Notification() {
							method = "agent.removed"
						});
						old_live.stop();
					}
					Argus.Shared.Agent.query(this.app.db).deleteId((int) old.id);
				}
			}
			var existing = new Gee.ArrayList<Argus.Shared.Agent>();
			var have_int = new Gee.HashMap<string, int>();
			var have_text = new Gee.HashMap<string, string>();
			have_text.set("fingerprint", row.fingerprint);
			Argus.Shared.Agent.query(this.app.db).selectWhere(
				"WHERE fingerprint = $fingerprint",
				have_int, have_text, existing);
			if (existing.size < 1) {
				Argus.Shared.Agent.query(this.app.db).insert(new Argus.Shared.Agent() {
					fingerprint = row.fingerprint,
					status = 1,
					ip = row.ip,
					created = new GLib.DateTime.now_utc().to_unix(),
					requester = row.requester,
					hostname = row.hostname
				});
			}
			Argus.Shared.AgentPending.query(this.app.db).deleteId(row.id);
			if (this.request_key.has_key((int) row.id)) {
				var csr = this.request_key.get((int) row.id);
				this.received.unset(csr);
				this.request_key.unset((int) row.id);
			}
			this.app.db.backupDB();
			this.app.firewall.apply(
				SQT.Agent.allowlist(this.app.db, this.app.interfaces));
			this.app.broadcast(new OLLMrpc.Notification() {
				method = "event.agent",
				action = "accepted"
			});
			if (row.fingerprint == "") {
				return;
			}
			var stalled_fingerprint = row.fingerprint;
			GLib.Timeout.add_seconds(30 * 60, () => {
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.pair",
					action = "stalled",
					args = OLLMrpc.args("s", stalled_fingerprint)
				});
				return false;
			});
		}
```

#### Remove — `reject`

```vala
		public void reject(OLLMrpc.Request request, int[] ids)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (ids.length < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("nothing selected")
				});
				return;
			}
			var pending_rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
			Argus.Shared.AgentPending.query(this.app.db).select("", pending_rows);
			var pending_by_id = new Gee.HashMap<int, Argus.Shared.AgentPending>();
			foreach (var pending_row in pending_rows) {
				pending_by_id.set((int) pending_row.id, pending_row);
			}
			foreach (var id in ids) {
				if (!pending_by_id.has_key(id)) {
					continue;
				}
				var row = pending_by_id.get(id);
				if (row.fingerprint != "") {
					this.rejected_provisional.add(row.fingerprint);
				}
				Argus.Shared.AgentPending.query(this.app.db).deleteId(id);
				var forget = new Gee.ArrayList<string>();
				foreach (var key in this.received.keys) {
					if ((int) this.received.get(key).id == id) {
						forget.add(key);
					}
				}
				foreach (var key in forget) {
					this.rejected_request.add(key);
					this.received.unset(key);
				}
			}
			this.app.db.backupDB();
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
```

#### Replace with

```vala
		public void reject(OLLMrpc.Request request, int[] ids)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (ids.length < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("nothing selected")
				});
				return;
			}
			var pending_rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
			Argus.Shared.AgentPending.query(this.app.db).select("", pending_rows);
			var pending_by_id = new Gee.HashMap<int, Argus.Shared.AgentPending>();
			foreach (var pending_row in pending_rows) {
				pending_by_id.set((int) pending_row.id, pending_row);
			}
			foreach (var id in ids) {
				if (!pending_by_id.has_key(id)) {
					continue;
				}
				this.reject_single(pending_by_id.get(id));
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
```

#### Add — `reject_single`, directly before `reject`

```vala
		/**
		 * Reject one pending row.
		 *
		 * Writes ''Offering.reject'' on its open connection.
		 * Two seconds later the row is dropped. An empty
		 * fingerprint returns after that drop. A fingerprint is
		 * remembered until the next bulk open.
		 *
		 * @param row the pending machine
		 */
		private void reject_single(Argus.Shared.AgentPending row)
		{
			var live = this.waiting.get((int) row.id);
			if (live != null && live.running) {
				live.write(new OLLMrpc.Notification() {
					method = "Offering.reject"
				});
			}
			GLib.Timeout.add_seconds(2, () => {
				Argus.Shared.AgentPending.query(this.app.db).deleteId(row.id);
				if (this.request_key.has_key((int) row.id)) {
					var csr = this.request_key.get((int) row.id);
					this.rejected_request.add(csr);
					this.received.unset(csr);
					this.request_key.unset((int) row.id);
				}
				this.app.db.backupDB();
				if (row.fingerprint == "") {
					return false;
				}
				this.rejected_provisional.add(row.fingerprint);
				return false;
			});
		}
```

#### Remove — [`docs/rpc-commands.md`](../../rpc-commands.md) `Offering.reject`

```markdown
- Deletes those rows. The registration window stays open. The app firewall is not changed.
```

#### Replace with

```markdown
- Writes `Offering.reject` on each ticked row's open registration connection, replies `ok`, then deletes those rows two seconds later. The certificate request is remembered until the next bulk open. The registration window stays open. The app firewall is not changed.
```

#### Remove — `Offering.accept`

```markdown
- Each row becomes an `agent` row with `status` `1`, that fingerprint, and that address. The pending row is deleted. The app firewall is rebuilt from the allowlist. The registration window stays open.
```

#### Replace with

```markdown
- Writes `Offering.accept` on each ticked row's open registration connection and replies `ok`. Two seconds later each row becomes an `agent` row with `status` `1`, that fingerprint, and that address. The pending row is deleted. The app firewall is rebuilt from the allowlist. The registration window stays open.
```

#### Remove — [`server/tests/offering-registration.vala`](../../../server/tests/offering-registration.vala), after the accept call

```vala
			note(accept.error == null, "Offering.accept");
			agents.clear();
```

#### Replace with

```vala
			note(accept.error == null, "Offering.accept");
			GLib.Timeout.add_seconds(2, () => {
				run.callback();
				return false;
			});
			yield;
			agents.clear();
```

#### Remove — after the reject call

```vala
			note(reject.error == null, "Offering.reject");
			pending = pending_rows(server.app.db);
```

#### Replace with

```vala
			note(reject.error == null, "Offering.reject");
			GLib.Timeout.add_seconds(2, () => {
				run.callback();
				return false;
			});
			yield;
			pending = pending_rows(server.app.db);
```

### Phase 6 — stop bulk tells the waiting machines ✔️

Protocol step **8.13**. **8.10** already waits two seconds before the row drop in **8.12**, so this close notifies every open connection, enters polling immediately, and drops those pending rows two seconds later.

- **Why:** a waiting machine must hear that bulk stopped.
- **Where:** [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `close()` with `pending` true. Each pending row calls `reject_single`.

#### Remove — `close`

```vala
		public void close(OLLMrpc.Request request, bool pending)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var net = this.network;
			net.supervising_connection = null;
			if (pending) {
				net.update_bulk(DeskState.POLLING);
			} else {
				net.update_pin(DeskState.CLOSED);
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
```

#### Replace with

```vala
		public void close(OLLMrpc.Request request, bool pending)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var net = this.network;
			net.supervising_connection = null;
			if (!pending) {
				net.update_pin(DeskState.CLOSED);
				request.reply(new OLLMrpc.Response() {
					msg = "ok"
				});
				return;
			}
			var pending_rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
			Argus.Shared.AgentPending.query(this.app.db).select("", pending_rows);
			foreach (var row in pending_rows) {
				this.reject_single(row);
			}
			this.waiting.clear();
			net.update_bulk(DeskState.POLLING);
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
```

#### Remove — [`docs/rpc-commands.md`](../../rpc-commands.md) `Offering.close`

```markdown
- Arguments `b`: `pending` false closes the PIN window; `pending` true closes bulk broadcast and enters polling (registration TLS stays up; `agent_pending` rows are kept).
```

#### Replace with

```markdown
- Arguments `b`: `pending` false closes the PIN window. `pending` true writes `Offering.reject` on every open registration connection, withdraws the broadcast, and leaves the registration socket up. Those pending rows are deleted two seconds later.
```

### Phase 7 — a dropped controller does not end bulk ✔️

Protocol step **3.4**. The PIN arm in `update_pin` keeps its own watch.

- **Why:** bulk stays open until **8.13**.
- **Where:** [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) `update_bulk`, `DeskState.ARM`.

#### Remove — `update_bulk`, `DeskState.ARM`

```vala
				case DeskState.ARM:
					GLib.Timeout.add(250, () => {
						if (this.pin == "" && !this.accepting) {
							return false;
						}
						var owner = this.supervising_connection;
						if (owner != null && owner.running) {
							return true;
						}
						var pending_rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
						Argus.Shared.AgentPending.query(this.app.db).select("", pending_rows);
						this.update_bulk(pending_rows.size > 0 ? DeskState.POLLING : DeskState.CLOSED);
						GLib.debug("registration closed after controller disconnected");
						return false;
					});
					return true;
```

#### Replace with

```vala
				case DeskState.ARM:
					return true;
```

### LLM

- ℹ️ Split from [`docs/bugs/done/2026-12-05-FIXED-registration-protocol.md`](2026-12-05-FIXED-registration-protocol.md). That report applied the certificate, the broadcast kind, and the already-accepted reply.
- ℹ️ Phases 6 and 7 came with 4 and 5 so they stay open. Phase 6 writes `Offering.reject` on the waiting map from phase 4.
- ℹ️ A changed `Request.add_class` method or notification method is written in [`docs/rpc-commands.md`](../../rpc-commands.md) in the same change. `Offering.ping` is the phase 4 entry. Accept, reject, and close are updated in phases 5 and 6.
