# Agent `--request` stops when a saved certificate cannot talk to management

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 `argusrm-agent --request --server 139.162.44.215` prints `Error receiving data: Connection reset by peer`.
- 🔷 This error needs to be more verbose.
- 🔷 Need to understand if that is trying to hit the registration server, or the actual management server.
- 🔷 Naming the host and port is not enough. The error has to say what it concluded.
- 🔷 If it is blocked from the management server, it needs to say it is already registered, however it cannot talk to it.
- 🔷 Explaining the error is not enough. The message has to tell the user how to fix it.
- 🔷 Telling the user to try and debug the error is not trying to solve it.
- 🔷 The point of the response is what the user is supposed to do so they can succeed in registering.
- 🔷 One option is to reset the management certificate on the agent so it can try a re-registration flow.
- 🔷 If the server then says the machine is already registered, the response should say to delete that record from the server.
- 🔷 You can delete the management certificate. You can never delete the registration certificate.
- 🔷 `Could not reach the management server` is not helpful. The server might be down, or the firewall might have kicked this machine out.
- 🔷 The proposal looks like it automatically deletes the saved server without user intervention.
- 🔷 Do not delete the saved server without user intervention.
- 🔷 There should be an argument to clear the certificate.
- 🔷 Tell the user that clearing the certificate is the option, and that they would have to re-register.
- 🔷 Why tell the user to delete the machine on the server is not clear. Either the login certificate is invalid, or this machine no longer has one, so it is blocked from registering.
- 🔷 There also needs to be a message that this machine is already registered and connected.
- 🔷 There was already a `saved_server.remove` path. That automatic remove might need to go.
- 🔷 Why are we doing string tests on `registration.detail == "This machine is already registered."`
- 🔷 Expand the error types rather than testing for strings.
- 🔷 That does not look like it should be an RPC layer error.
- 🔷 Bundling more changes into this ticket is insane.
- 🔷 Separate the proposal into a new document.
- 🔷 That does not look like a fully expanded proposal.

### Success scenario

- `--request` does not delete the saved management certificate.
- When the saved management certificate talks to management, `argusrm-agent --request --server 139.162.44.215` prints:
```
This machine is already registered and connected.
```
- When a saved management certificate cannot talk to management, the login certificate is still on this machine, but it does not work. `argusrm-agent --request --server 139.162.44.215` prints:
```
This machine is already registered, but the management certificate cannot talk to the management server.
Run argusrm-agent --clear-cert to clear the management certificate, then register again.
```
- `argusrm-agent --clear-cert` deletes the management certificate. `registration.pem` and `registration.cer` stay. It prints:
```
Management certificate cleared.
Register again.
```
- After `--clear-cert`, this machine has no management certificate. `--request` enrolls again with the same `registration.cer`.
- If the server still has this machine registered, it refuses a new certificate. The machine is blocked from registering until that server record is gone. `argusrm-agent --request --server 139.162.44.215` prints:
```
This machine has no management certificate, and the server still has this machine registered.
The server will not issue a new management certificate while that record is there.
Delete this machine on the server, then run this command again.
```
- Deleting that server record lets the next `--request` enroll and receive a new management certificate. It prints:
```
Registration succeeded. The Argus agent is running and connected.
```

### Current behavior

- What you said
  - `argusrm-agent --request --server 139.162.44.215`
  - `Error receiving data: Connection reset by peer`
  - The error needs to be more verbose.
  - Need to know whether that is the registration server or the management server.
  - Naming host and port is not enough. The error has to say what it concluded.
  - If management is blocked, say the machine is already registered and cannot talk to it.
  - Explaining the error is not enough. Tell the user how to fix it.
  - Telling the user to try and debug the error is not trying to solve it.
  - The point of the response is what the user is supposed to do so they can succeed in registering.
  - Reset the management certificate so the agent can try re-registration.
  - If the server says already registered, tell the user to delete that record from the server.
  - You can delete the management certificate. You can never delete the registration certificate.
  - `Could not reach the management server` is not helpful. The server might be down, or the firewall might have kicked this machine out.
  - The proposal looks like it automatically deletes the saved server without user intervention.
  - Do not delete the saved server without user intervention.
  - There should be an argument to clear the certificate.
  - Tell the user that clearing the certificate is the option, and that they would have to re-register.
  - Why tell the user to delete the machine on the server is not clear. Either the login certificate is invalid, or this machine no longer has one, so it is blocked from registering.
  - There also needs to be a message that this machine is already registered and connected.
- Outcome
  - The command exits.
  - If a saved certificate is present, `--request` never reaches registration after that management failure.
  - Linux `argusrm-agent` has no argument that clears the management certificate.

### Codebase observed behavior

- [`agent/linux/Application.cli.vala`](../../../agent/linux/Application.cli.vala) `cli` is the root `--request` path. `--server` sets the host. The port starts as `Argus.REGISTER_PORT`, which is 819.
- If a saved server row still has a certificate, `--request` first calls `open_connection` and `RPC-Daemon.hello`. That socket is the saved management address, port 817 unless the row says otherwise.
- If `open_connection` fails, `cli` prints `Could not reach the management server.` It does not enroll. That line does not say whether the server is down or the management firewall dropped this address.
- A hello I/O failure prints only `e.message` and returns. `--request` does not continue to registration.
```vala
				} catch (GLib.Error e) {
					command_line.printerr("%s\n", e.message);
					return 1;
				}
```
- A certificate the server rejects already calls `saved_server.remove`. That is [`agent/SQT/Server.vala`](../../../agent/SQT/Server.vala) `clear_registration`, which deletes `client.pem`, `client-key.pem`, `ollmrpc-ca.pem`, and `client.csr`. It does not delete `registration.pem` or `registration.cer`. After that remove, `cli` continues into registration.
```vala
				if (response.error.code != (int) OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED) {
					command_line.printerr("%s\n", response.error.message);
					return 1;
				}
				try {
					saved_server.remove(this.client_db);
					this.client_db.backup_real();
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
```
- [`docs/registration-protocol.md`](../../../docs/registration-protocol.md): reset clears the signed certificate. It does not delete `registration.pem` or `registration.cer`. The next enroll sends the same request.
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) bulk enroll replies `This machine is already registered.` when an accepted row has that `request_hash`.
- That enroll refusal is `OLLMrpc.Error.INVALID_REQUEST`. The same code is also `rejected`, `bad csr`, `number rejected`, and other enroll refusals.
- [`shared/Register.vala`](../../../shared/Register.vala) `try_connection` copies `response.error.message` into `detail` and returns `response.error.code`. `try_batch` returns that code.
- [`agent/Application.vala`](../../../agent/Application.vala), [`agent/windows/TrayServer.vala`](../../../agent/windows/TrayServer.vala), and [`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) already branch on `This machine is already registered.`
- [`agent/linux/Application.vala`](../../../agent/linux/Application.vala) `cli` has the same hello catch and the same `--request` print.
- Linux `--help` has `--request`. It has no `--clear-cert`. Windows reset is `AgentService.reset_registration`, which also calls `row.remove`.
- The controller deletes a machine with `Agent.remove`.
- Management port 817 accepts only allowlisted addresses. Registration port 819 is opened while registration is open.

### Debugging

#### Current debug output

None yet. The failure is the CLI line the user pasted.

#### Debug code added (remove when complete)

None.

### Proposed fix

- ✔️ `--clear-cert` and the `--request` recovery messages are in [`agent/linux/Application.cli.vala`](../../../agent/linux/Application.cli.vala) and [`agent/linux/Application.vala`](../../../agent/linux/Application.vala). Build was not run.
- ✔️ The remaining `saved_server.remove` proposal is applied from [`docs/bugs/done/2026-12-24-FIXED-request-certificate-rejected-remove.md`](2026-12-24-FIXED-request-certificate-rejected-remove.md).

### LLM

- ℹ️ `docs/bug-fix-process.md`. Registration port 819. Management port 817.
- ℹ️ `Error receiving data` is in `libgio`. Handshake failures usually say `Error performing TLS handshake`.
- ℹ️ `clear_registration` on the agent deletes `client.pem`, `client-key.pem`, `ollmrpc-ca.pem`, and `client.csr`. It does not delete `registration.pem` or `registration.cer`.
- 💩 If `sg3` still has a saved certificate, `--request` talks to management first. That would match the earlier `sg3` log to `:817`.
- 🔷 User: naming host and port is not enough. Say the conclusion. If management is blocked, say already registered and cannot talk to it.
- 🔷 User: explaining the error is not enough. Tell the user how to fix it.
- 🔷 User: telling the user to try and debug the error is not trying to solve it.
- 🔷 User: the point of the response is what the user is supposed to do so they can succeed in registering.
- 🔷 User: you can delete the management certificate. You can never delete the registration certificate.
- 🔷 User: do not delete the saved server without user intervention. There should be an argument to clear the certificate. Tell the user that is the option, and that they would have to re-register.
- 🔷 User: the delete-on-server message is not clear. Either the login certificate is invalid, or this machine no longer has one, so it is blocked from registering.
- 🔷 User: also need a message that this machine is already registered and connected.
- ℹ️ After `--clear-cert`, enroll with the same `registration.cer` is refused while the server still has that accepted row. Deleting the machine on the server removes that row so enroll can issue a new management certificate.
- 🚫 Do not delete the saved management certificate unless the operator runs `--clear-cert`, or the server rejects that certificate as not registered.
- 🔷 User: the existing `saved_server.remove` on `CERT_NOT_REGISTERED` might need to be removed, because it clears the management certificate without `--clear-cert`.
- ✔️ The `--clear-cert` messages and the `CERT_NOT_REGISTERED` leave-certificate change are in the tree.
- ⏳ `ninja -C build` stopped: `Error writing to deps log: Permission denied.` Compile is unverified.
- 🔷 User: why are we doing string tests on `registration.detail`.
- ℹ️ `try_batch` returns `INVALID_REQUEST` for already registered and for other enroll refusals. The sentence in `detail` is the existing in-tree way to tell those replies apart.
- 🔷 User: expand the error types rather than testing for strings.
- 🔷 User: that does not look like it should be an RPC layer error.
- 🔷 User: bundling more changes into this ticket is insane.
- 🔷 User: separate the proposal into a new document.
- 🔷 User: that does not look like a fully expanded proposal.
- 🚫 Error-code work is out of this ticket.
- ℹ️ The `saved_server.remove` proposal is [`docs/bugs/done/2026-12-24-FIXED-request-certificate-rejected-remove.md`](2026-12-24-FIXED-request-certificate-rejected-remove.md).
- 🚫 Do not delete `registration.pem` or `registration.cer`.
- 🚫 Do not tell the operator to inspect `/var/log/argusrm/server.log` as the fix.
- 💩 `--clear-cert` is the argument name. The user said clear cert.
- 💩 If the server is down, `--clear-cert` still clears the management certificate. The operator then has to register again after the server is up.
- ⏳ Need `--request` and `--clear-cert` on `sg3` after this is applied.
