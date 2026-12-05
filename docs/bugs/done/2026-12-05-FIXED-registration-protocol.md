# Registration does not follow the protocol

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Address all the invalid behaviour in the registration protocol.
- 🔷 Do not write another plan. Make it a bug.
- 🔷 The numbered steps in [`docs/registration-protocol.md`](../../registration-protocol.md) are what the program should do.
- 🔷 **Current invalid behaviour** in that table is what the program does instead.
- 🔷 After the notify, wait two seconds, then drop the pending row.
- 🔷 A rejected agent says the server rejected this machine.
- 🔷 It suggests asking the server to restart registration if this machine should be let in.
- 🔷 That text is shown on the registration dialog.
- 🔷 The agent does not enroll again while this bulk registration stays open.
- 🔷 The broadcast field is `is-bulk`. The program stores a boolean. The wire value is `1` or `0`.
- 🔷 `registration.pem` and `registration.cer` are permanent once created. Reset does not delete them.
- 🔷 The ping on the open registration connection is `Offering.ping`.
- 🔷 The notification on that connection uses the same name as the call: `Offering.accept` or `Offering.reject`.

### Success scenario

- The program matches every step in [`docs/registration-protocol.md`](../../registration-protocol.md).
- Each **Current invalid behaviour** note in that table is gone after that step is fixed.
- A changed call is written in [`docs/rpc-commands.md`](../../rpc-commands.md) in the same change.

### Current behavior

- What you said
  - Address every current invalid behaviour in the registration protocol, as a bug.
- Flagged in the protocol table
  - **3.4** A dropped controller pauses bulk when pending rows remain, and closes it when the table is empty.
  - **4.1** A temporary certificate is created inside `try_connection()` when the machine enrolls.
  - A registration that stops comes back as a new machine.
  - **6.3** The broadcast does not say which kind is open.
  - The agent enrolls with no number.
  - When the server refuses that number, the agent waits for six digits.
  - **8.1** `phase = ENROLLING` is set before the pending reply.
  - **8.4** An already accepted machine is enrolled again.
  - The server broadcasts `event.pair` action `resumed`.
  - **8.7** The agent polls `Offering.status` every 20 seconds.
  - The enroll call does not stay open.
  - **8.8** `try_batch` polls hello on the management socket, then deletes the certificate.
  - **8.9** A failed reconnect does not count as rejected.
  - The wait keeps polling, or `try_batch` deletes the certificate.
  - **8.10** Accept and reject are not pushed.
  - The agent learns them by polling.
  - **8.11** Accept deletes the pending row in the same call.
  - **8.12** Reject deletes the pending row in the same call.
  - **8.13** Stop bulk withdraws the broadcast and does not notify the pending machines.

### Codebase observed behavior

- [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) `DeskState.ARM` starts a 250 millisecond watch on `supervising_connection`.
  - A dropped owner calls `update_bulk(POLLING)` when pending rows remain, otherwise `CLOSED`.

```vala
this.update_bulk(pending_rows.size > 0 ? DeskState.POLLING : DeskState.CLOSED);
GLib.debug("registration closed after controller disconnected");
```

- [`shared/Register.vala`](../../../shared/Register.vala) `try_connection()` calls `OLLMrpc.Transport.Cert.ensure()` and writes `client-key.pem`, `client.pem`, and `client.csr`.
- [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) pin open and bulk open both call `pair_publish.start(addrs, port)`.
  - The call has no pin or bulk argument.
- [`agent/windows/TrayServer.vala`](../../../agent/windows/TrayServer.vala) sets `phase = ENROLLING` and then calls `try_connection` with pin `0000`.
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `enroll()`, when the fingerprint is already `status = 1`, calls `enroll_success` and broadcasts `event.pair` action `resumed`.
- [`agent/windows/TrayServer.vala`](../../../agent/windows/TrayServer.vala) `browse_enroll_thread` sleeps 20 seconds and calls `Offering.status` on a new connection.
- [`shared/Register.vala`](../../../shared/Register.vala) `try_batch` calls `try_connection` again, then polls `RPC-Daemon.hello` on the management socket, then deletes the certificate.
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `accept()` and `reject()` call `AgentPending.deleteId` in that same call.
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `close()` with `pending` true calls `update_bulk(POLLING)` and replies `ok`.
  - It does not notify the pending machines.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Phases 1 to 3 are applied. Phases 4 to 7 are [`docs/bugs/done/2026-12-05-FIXED-bulk-registration-connection.md`](2026-12-05-FIXED-bulk-registration-connection.md).

### ✔️ Phase 1 — certificate at startup

Protocol step **4.1**.

- **Why:** a stopped registration must still be the same machine.
- **Where:** [`shared/Register.vala`](../../../shared/Register.vala) `certificate`. Startup calls that method. `try_connection` only reads the files.
- `OLLMrpc.Transport.Cert.ensure` writes the private key to `registration.pem`, a self-signed file to `registration.cer`, and the request to `registration.csr`.
- `certificate` copies that request over `registration.cer` and deletes `registration.csr`.
- A later call sees both files and does not call `ensure` again. Calling `ensure` on a request stored in `registration.cer` would delete the pair and mint a new machine.
- **7.2** and **8.1** send `registration.cer`. The private key read for the saved row is `registration.pem`.

#### Add — [`shared/Register.vala`](../../../shared/Register.vala), directly before `try_connection`

```vala
		/**
		 * Create ''registration.pem'' and ''registration.cer'' when both are absent.
		 *
		 * Startup calls this before enroll. An existing file is left in place.
		 * Reset does not delete the pair. {@link OLLMrpc.Transport.Cert.ensure}
		 * writes the key, a self-signed file, and ''registration.csr''. This
		 * copies the request over ''registration.cer'' and deletes
		 * ''registration.csr''.
		 *
		 * @param dir directory that holds the pair
		 */
		public static void certificate(string dir)
		{
			if (GLib.DirUtils.create_with_parents(dir, 0700) != 0) {
				GLib.warning("Could not create the data directory");
				return;
			}
			var reg_key = GLib.Path.build_filename(dir, "registration.pem");
			var reg_cer = GLib.Path.build_filename(dir, "registration.cer");
			if (GLib.FileUtils.test(reg_key, GLib.FileTest.EXISTS) ||
				GLib.FileUtils.test(reg_cer, GLib.FileTest.EXISTS)) {
				return;
			}
			var made = new OLLMrpc.Transport.Cert() {
				dir = dir,
				cert_pem = "registration.cer",
				key_pem = "registration.pem",
				cn = "argus-agent",
			};
			made.ensure();
			var request_text = "";
			try {
				GLib.FileUtils.get_contents(GLib.Path.build_filename(dir, "registration.csr"), out request_text);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return;
			}
			try {
				GLib.FileUtils.set_contents(reg_cer, request_text);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return;
			}
			GLib.FileUtils.remove(GLib.Path.build_filename(dir, "registration.csr"));
		}
```

#### Add — [`agent/Application.vala`](../../../agent/Application.vala) `ensure_client_db`, directly after the data directory is created

```vala
			Argus.Shared.Register.certificate(this.data_dir);
```

#### Add — [`controller/Application.vala`](../../../controller/Application.vala) `command_line`, directly before `var bootstrap = new Dialog.Bootstrap(this)`

Android passes `this.config_dir`.

```vala
				var dir = GLib.Path.build_filename(GLib.Environment.get_user_data_dir(), "argusrm");
				Argus.Shared.Register.certificate(dir);
```

#### Remove — [`shared/Register.vala`](../../../shared/Register.vala) `try_connection`

```vala
			var tls_files = new OLLMrpc.Transport.Cert() {
				dir = dir,
				cert_pem = "client.pem",
				key_pem = "client-key.pem",
				cn = "argus-agent",
			};
			tls_files.ensure();
			var csr = "";
			try {
				GLib.FileUtils.get_contents(GLib.Path.build_filename(dir, "client.csr"), out csr);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
```

#### Replace with

```vala
			var csr = "";
			try {
				GLib.FileUtils.get_contents(GLib.Path.build_filename(dir, "registration.cer"), out csr);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
```

#### Remove — the private key read later in `try_connection`

```vala
				GLib.FileUtils.get_contents(
					GLib.Path.build_filename(dir, "client-key.pem"), out key_pem);
```

#### Replace with

```vala
				GLib.FileUtils.get_contents(GLib.Path.build_filename(dir, "registration.pem"), out key_pem);
```

### ✔️ Phase 2 — broadcast says which kind

Protocol steps **2.3**, **3.3**, and **6.3**.

- **Why:** the machine follows the broadcast. It does not choose, and it does not probe.
- **Where:** the publish in [`server/Offering/Network.vala`](../../../server/Offering/Network.vala), and the readers in [`shared/Browse.vala`](../../../shared/Browse.vala) and [`shared/windows/Browse.vala`](../../../shared/windows/Browse.vala).
- The program stores `bool bulk`. The TXT key is `is-bulk`. The value is `1` or `0`, taken from that boolean.
- `Browse.poll()` stays `"<uuid>\n<host>:819"`. The kind is `browse.bulk`. A result is returned only after `is-bulk` was present, so `false` is a pin.
- A pin continues at section **7**. Bulk continues at section **8**. The enroll call that stays open is phase 4. This phase only stops the pin wait when `bulk` is true.
- A controller that is registering follows a pin. Bulk is the agent.
- The TXT map is OLLMchat [`docs/bugs/2026-12-05-FEATURE-pair-publish-txt.md`](../../../../OLLMchat/docs/bugs/2026-12-05-FEATURE-pair-publish-txt.md). This phase calls `txt.set` before `start`. It does not add a field to `PairPublish`.
- Android browse still returns the line from `PairBrowse`. `bulk` stays false there until that side reads `is-bulk`.

#### Add — [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) `update_pin` `DeskState.OPEN`, directly before `pair_publish.start`

```vala
					this.pair_publish.txt.set("is-bulk", "0");
```

#### Add — `update_bulk` `DeskState.OPEN`, directly before `pair_publish.start`

```vala
					this.pair_publish.txt.set("is-bulk", "1");
```

#### Add — [`shared/Browse.vala`](../../../shared/Browse.vala), next to `found`

```vala
		public bool bulk = false;
```

#### Remove — the TXT walk in `found.connect`

```vala
						unowned Avahi.StringList? list = txt;
						while (list != null) {
							var entry = (string) list.text;
							var eq = entry.index_of("=");
							if (eq < 1 || entry.substring(0, eq) != "id") {
								list = list.next;
								continue;
							}
							var id = entry.substring(eq + 1);
							if (id == "") {
								list = list.next;
								continue;
							}
							this.found = id + "\n" + address.to_string() + ":" + port.to_string();
							GLib.debug("broadcast %s", this.found.replace("\n", " "));
							return;
						}
						GLib.debug("resolved %s has no id", rname);
```

#### Replace with

```vala
						unowned Avahi.StringList? list = txt;
						var id = "";
						var saw = false;
						var bulk = false;
						while (list != null) {
							var entry = (string) list.text;
							var eq = entry.index_of("=");
							if (eq > 0 && entry.substring(0, eq) == "id") {
								id = entry.substring(eq + 1);
							}
							if (eq > 0 && entry.substring(0, eq) == "is-bulk") {
								saw = true;
								bulk = entry.substring(eq + 1) == "1";
							}
							list = list.next;
						}
						if (id == "" || !saw) {
							GLib.debug("resolved %s has no id", rname);
							return;
						}
						this.bulk = bulk;
						this.found = id + "\n" + address.to_string() + ":" + port.to_string();
						GLib.debug("broadcast %s", this.found.replace("\n", " "));
```

#### Add — [`shared/windows/Browse.vala`](../../../shared/windows/Browse.vala), next to `found`

```vala
		public bool bulk = false;
```

#### Remove — the key walk in `resolve`

```vala
			var id = "";
			var index = 0;
			while (index < (int) instance.dwPropertyCount) {
				try {
					var key = ((string16) instance.keys[index]).to_utf8();
					var value = ((string16) instance.values[index]).to_utf8();
					if (key == "id" && value != "") {
						id = value;
						break;
					}
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
				index++;
			}
			if (id == "") {
				WinDns.DnsServiceFreeInstance(instance);
				this.instance = "";
				this.busy = false;
				return;
			}
```

#### Replace with

```vala
			var id = "";
			var saw = false;
			var bulk = false;
			var index = 0;
			while (index < (int) instance.dwPropertyCount) {
				try {
					var key = ((string16) instance.keys[index]).to_utf8();
					var value = ((string16) instance.values[index]).to_utf8();
					if (key == "id" && value != "") {
						id = value;
					}
					if (key == "is-bulk") {
						saw = true;
						bulk = value == "1";
					}
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
				index++;
			}
			if (id == "" || !saw) {
				WinDns.DnsServiceFreeInstance(instance);
				this.instance = "";
				this.busy = false;
				return;
			}
			this.bulk = bulk;
```

#### Remove — [`shared/Register.vala`](../../../shared/Register.vala) `on_mdns_poll`, the pin wait at the end

```vala
			this.server_id = hit.substring(0, nl);
			this.hostport = hit.substring(nl + 1);
			this.probe_by_address = false;
			this.detail = "Management server found at " + this.host +
				". Enter the six-digit PIN.";
			this.phase = Phase.AWAITING_PIN;
			return false;
```

#### Replace with

```vala
			this.server_id = hit.substring(0, nl);
			this.hostport = hit.substring(nl + 1);
			this.probe_by_address = false;
			if (this.browse.bulk) {
				if (this.is_controller) {
					this.detail = "This registration is for agents only.";
					this.phase = Phase.FAILED;
					return false;
				}
				return false;
			}
			this.detail = "Management server found at " + this.host + ". Enter the six-digit PIN.";
			this.phase = Phase.AWAITING_PIN;
			return false;
```

#### Add — [`agent/windows/TrayServer.vala`](../../../agent/windows/TrayServer.vala) `browse_poll`, directly before `reg.phase = ENROLLING`

```vala
			if (!this.application.browse.bulk) {
				reg.phase = Argus.Shared.Register.Phase.AWAITING_PIN;
				reg.status = Argus.Shared.Register.Status.NEED_PIN;
				this.application.state_changed();
				return true;
			}
```

### ✔️ Phase 3 — already accepted

Protocol steps **8.4**, **8.5**, and **8.6**.

- **Why:** an accepted machine is not enrolled again.
- **Where:** [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `enroll()`, the prior fingerprint check.
- Reply `This machine is already registered.` `try_connection` already returns `1` for that sentence.
- The agent still has `client.pem` and is not connected. It leaves the registration socket and calls `attach_connection`, **10.1**.
- The agent has lost that signed certificate. Reset clears `client.pem` and does not delete `registration.pem` or `registration.cer`. The next enroll sends the same request. The server still has the old row.
- A new request whose hostname is already an accepted agent is a re-registration. The pending broadcast gains a bool. The controller paints that row red. Accept deletes the old row and inserts the new one.
- Same change in [`docs/rpc-commands.md`](../../rpc-commands.md) when this phase is applied: `event.pair` `pending` arguments become `isssb`. The bool is the re-registration flag.
- A repeat sign of the same request still gets a new fingerprint. `Certificate` puts a random serial on every certificate. **8.4** hits only when that new fingerprint is already stored.

#### Remove — the `resumed` branch in `enroll`

```vala
				if (prior.size > 0) {
					this.enroll_success(request, signed, family, null, null, false);
					this.app.broadcast(new OLLMrpc.Notification() {
						method = "event.pair",
						action = "resumed",
						args = OLLMrpc.args("s", signed.fingerprint)
					});
					return;
				}
```

#### Replace with

```vala
				if (prior.size > 0) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INVALID_REQUEST("This machine is already registered.")
					});
					return;
				}
```

#### Remove — [`agent/Application.vala`](../../../agent/Application.vala) `command_line`, the direct registration failure

```vala
				if (code != 0) {
					command_line.printerr("registration failed: %d\n", code);
					return code;
				}
```

#### Replace with

```vala
				if (code != 0) {
					var signed = GLib.Path.build_filename(this.data_dir, "client.pem");
					if (registration.detail == "This machine is already registered." &&
						GLib.FileUtils.test(signed, GLib.FileTest.EXISTS)) {
						this.attach_connection();
						GLib.debug("staying up");
						this.hold();
						return 0;
					}
					command_line.printerr("registration failed: %d\n", code);
					return code;
				}
```

#### Remove — the browse timeout in the same method

```vala
					if (code != 0) {
						GLib.printerr("registration failed: %d\n", code);
					}
					if (code == 0) {
```

#### Replace with

```vala
					if (code != 0) {
						var signed = GLib.Path.build_filename(this.data_dir, "client.pem");
						if (registration.detail == "This machine is already registered." &&
							GLib.FileUtils.test(signed, GLib.FileTest.EXISTS)) {
							this.attach_connection();
							return false;
						}
						GLib.printerr("registration failed: %d\n", code);
					}
					if (code == 0) {
```

#### Add — [`agent/windows/TrayServer.vala`](../../../agent/windows/TrayServer.vala) `browse_enroll_thread`, directly after `try_connection` returns

```vala
			var signed = GLib.Path.build_filename(app.data_dir, "client.pem");
			if (code != 0 &&
				reg.detail == "This machine is already registered." &&
				GLib.FileUtils.test(signed, GLib.FileTest.EXISTS)) {
				GLib.Idle.add(() => {
					app.attach_connection();
					return false;
				});
				return;
			}
```

- `clear_registration` keeps deleting `client.pem`, `client-key.pem`, `client.csr`, and `ollmrpc-ca.pem`. It does not delete `registration.pem` or `registration.cer`.

#### Add — [`shared/AgentPending.vala`](../../../shared/AgentPending.vala), directly after `picked`

```vala
		/**
		 * True when this request replaces an accepted row.
		 *
		 * The registration list sets this. It is not a column.
		 */
		public bool again { get; set; default = false; }
```

#### Remove — the pending broadcast in `enroll_success`

```vala
				var name = pending_row.hostname;
				if (name == "") {
					name = pending_row.requester;
				}
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.pair",
					action = "pending",
					args = OLLMrpc.args("isss", (int) pending_row.id,
						pending_row.ip, name, pending_row.fingerprint)
				});
```

#### Replace with

```vala
				var name = pending_row.hostname;
				if (name == "") {
					name = pending_row.requester;
				}
				var again = false;
				if (pending_row.hostname != "") {
					var old_rows = new Gee.ArrayList<Argus.Shared.Agent>();
					var old_int = new Gee.HashMap<string, int>();
					var old_text = new Gee.HashMap<string, string>();
					old_int.set("status", 1);
					old_text.set("hostname", pending_row.hostname);
					old_text.set("fingerprint", pending_row.fingerprint);
					try {
						Argus.Shared.Agent.query(this.app.db).selectWhere(
							"WHERE hostname = $hostname AND status = $status AND fingerprint != $fingerprint",
							old_int, old_text, old_rows);
						again = old_rows.size > 0;
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
				}
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.pair",
					action = "pending",
					args = OLLMrpc.args("isssb", (int) pending_row.id,
						pending_row.ip, name, pending_row.fingerprint, again)
				});
```

#### Add — [`controller/tab/Register/Pending.vala`](../../../controller/tab/Register/Pending.vala), after the fingerprint is copied off the pending notification

```vala
				if (notification.args.size > 4 && this.queue.store.items.size > 0) {
					this.queue.store.items.get(this.queue.store.items.size - 1).again = notification.args.get(4).get_boolean();
				}
```

#### Add — [`controller/tab/Pairing.vala`](../../../controller/tab/Pairing.vala) `addresses.bind`, after `label.tooltip_text = text`

```vala
				label.remove_css_class("error");
				if (row.again) {
					label.add_css_class("error");
				}
```

#### Add — [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `accept`, at the start of the id loop after `var row = pending_by_id.get(id)`

```vala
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
```

### LLM

- ℹ️ The steps are [`docs/registration-protocol.md`](../../registration-protocol.md).
- ℹ️ A changed `Request.add_class` method or notification method is written in [`docs/rpc-commands.md`](../../rpc-commands.md) in the same change.
- ℹ️ Related, already applied: [`docs/bugs/2026-12-04-ISSUE-bulk-registration-same-machine.md`](../2026-12-04-ISSUE-bulk-registration-same-machine.md). That report is the duplicate pending row. This report is the certificate, the broadcast kind, and the already-accepted reply.
- ℹ️ The draft plan `docs/plans/2.7-registration-protocol.md` was removed when this report was opened.
- ℹ️ 2026-12-05: phases 1 to 3 are applied. Phases 4 to 7 are [`docs/bugs/done/2026-12-05-FIXED-bulk-registration-connection.md`](2026-12-05-FIXED-bulk-registration-connection.md).
- ℹ️ 2026-12-05: `PairPublish.txt` is already on this machine. Pin open sets `is-bulk` to `0`. Bulk open sets it to `1`.
- ℹ️ 2026-12-05: `event.pair` `pending` arguments are `isssb`. The bool is the re-registration flag.
- ✔️ 2026-12-05: `server/argusrm-server`, `agent/argusrm-agent`, and `controller/argusrm-controller` compiled.
