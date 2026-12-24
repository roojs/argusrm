# `--request` deletes the management certificate when hello says it is not registered

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 There was already a `saved_server.remove` path. That automatic remove might need to go.
- 🔷 Do not delete the saved server without user intervention.
- 🔷 There should be an argument to clear the certificate.
- 🔷 Tell the user that clearing the certificate is the option, and that they would have to re-register.
- 🔷 You can delete the management certificate. You can never delete the registration certificate.
- 🔷 Separate the proposal into a new document.
- 🔷 That does not look like a fully expanded proposal.

### Success scenario

- A saved management certificate is present. The server replies that the certificate is not registered.
- `argusrm-agent --request --server 139.162.44.215` does not delete the management certificate. It prints:
```
This machine's management certificate is not registered.
Run argusrm-agent --clear-cert to clear the management certificate, then register again.
```
- `client.pem`, `client-key.pem`, `ollmrpc-ca.pem`, and `client.csr` stay.
- `registration.pem` and `registration.cer` stay.
- `argusrm-agent --clear-cert` then deletes the management certificate and prints:
```
Management certificate cleared.
Register again.
```
- The operator runs `--request` again. Enroll sends the same `registration.cer`.

### Current behavior

- What you said
  - There was already a `saved_server.remove` path. That automatic remove might need to go.
  - Do not delete the saved server without user intervention.
- Outcome
  - `--request` finds the saved management certificate and calls `RPC-Daemon.hello`.
  - When hello replies `certificate not registered`, the CLI deletes the management certificate.
  - Registration then continues with no `--clear-cert`.

### Codebase observed behavior

- [`agent/linux/Application.cli.vala`](../../../agent/linux/Application.cli.vala) `cli` checks a saved certificate with `RPC-Daemon.hello`. [`agent/linux/Application.vala`](../../../agent/linux/Application.vala) has the same `cli` path.
- Hello success prints `This machine is already registered and connected.`
- A failed open or a hello I/O failure tells the operator to run `--clear-cert`. Those paths leave the certificate.
- `CERT_NOT_REGISTERED` is the remaining path that still deletes the certificate.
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
				GLib.debug("certificate rejected");
```
- After that remove, `cli` falls through into registration.
- [`agent/SQT/Server.vala`](../../../agent/SQT/Server.vala) `clear_registration` deletes `client.pem`, `client-key.pem`, `ollmrpc-ca.pem`, and `client.csr`. It does not delete `registration.pem` or `registration.cer`.
- Both `cli` docblocks still say a certificate the server rejects is removed and registration continues.
```vala
		 * An existing certificate is checked with
		 * ''RPC-Daemon.hello''. A certificate the server rejects
		 * is removed and registration continues. A server that
		 * cannot be reached leaves the certificate.
		 * ''--clear-cert'' deletes the management certificate.
		 * `registration.pem` and `registration.cer` stay.
```
- `--clear-cert` already deletes that same management certificate when the operator asks.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Problem
  - `--request` still deletes the management certificate when hello says it is not registered.
  - That delete happens without `--clear-cert`.
  - The operator is not told to clear the certificate and register again.
- Proposed solution
  - Leave the management certificate in place.
  - Print that the management certificate is not registered.
  - Tell the operator to run `argusrm-agent --clear-cert`, then register again.
  - Stop. Do not continue into registration.
  - Update both `cli` docblocks so they no longer say a rejected certificate is removed.
  - Record the change in `CHANGELOG.md`.

Edits are **Remove** / **Replace with** / **Add**. Verify surrounding context before applying.

#### ✔️ Phase 1 — `CERT_NOT_REGISTERED` leaves the management certificate

**Why:** the operator chooses `--clear-cert`. Hello must not delete the certificate, and the command has to say that.

**Where:** `cli` docblock and the hello `CERT_NOT_REGISTERED` path in both Linux application files, then `CHANGELOG.md`.

**Depends on:** `--clear-cert` already in the tree.

##### `agent/linux/Application.cli.vala` — `cli` docblock

**Where:** `cli` docblock, the existing-certificate sentences.

###### Remove

```vala
		 * An existing certificate is checked with
		 * ''RPC-Daemon.hello''. A certificate the server rejects
		 * is removed and registration continues. A server that
		 * cannot be reached leaves the certificate.
		 * ''--clear-cert'' deletes the management certificate.
		 * `registration.pem` and `registration.cer` stay.
```

###### Replace with

```vala
		 * An existing certificate is checked with
		 * ''RPC-Daemon.hello''. A certificate the server rejects
		 * stays until ''--clear-cert''. A server that cannot be
		 * reached also leaves the certificate.
		 * ''--clear-cert'' deletes the management certificate.
		 * `registration.pem` and `registration.cer` stay.
```

##### `agent/linux/Application.cli.vala` — hello `CERT_NOT_REGISTERED`

**Where:** `cli`, from the `CERT_NOT_REGISTERED` check through `certificate rejected`.

###### Remove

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
				GLib.debug("certificate rejected");
```

###### Replace with

```vala
				if (response.error.code != (int) OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED) {
					command_line.printerr("%s\n", response.error.message);
					return 1;
				}
				command_line.printerr(@"This machine's management certificate is not registered.
Run argusrm-agent --clear-cert to clear the management certificate, then register again.
");
				return 1;
```

##### `agent/linux/Application.vala` — `cli` docblock

**Where:** `cli` docblock, the existing-certificate sentences.

###### Remove

```vala
		 * An existing certificate is checked with
		 * ''RPC-Daemon.hello''. A certificate the server rejects
		 * is removed and registration continues. A server that
		 * cannot be reached leaves the certificate.
		 * ''--clear-cert'' deletes the management certificate.
		 * `registration.pem` and `registration.cer` stay.
```

###### Replace with

```vala
		 * An existing certificate is checked with
		 * ''RPC-Daemon.hello''. A certificate the server rejects
		 * stays until ''--clear-cert''. A server that cannot be
		 * reached also leaves the certificate.
		 * ''--clear-cert'' deletes the management certificate.
		 * `registration.pem` and `registration.cer` stay.
```

##### `agent/linux/Application.vala` — hello `CERT_NOT_REGISTERED`

**Where:** `cli`, from the `CERT_NOT_REGISTERED` check through `certificate rejected`.

###### Remove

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
				GLib.debug("certificate rejected");
```

###### Replace with

```vala
				if (response.error.code != (int) OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED) {
					command_line.printerr("%s\n", response.error.message);
					return 1;
				}
				command_line.printerr(@"This machine's management certificate is not registered.
Run argusrm-agent --clear-cert to clear the management certificate, then register again.
");
				return 1;
```

##### `CHANGELOG.md` — `--request` leaves a rejected management certificate

**Where:** `## [0.1.160]` **Fixed**, first bullet.

###### Add — first bullet under **Fixed**

```markdown
- `argusrm-agent --request` leaves the management certificate when the server says it is not registered. It tells the operator to run `--clear-cert` and register again.
```

### LLM

- ℹ️ Parent report: [`docs/bugs/done/2026-12-24-FIXED-request-error-names-socket.md`](2026-12-24-FIXED-request-error-names-socket.md).
- ℹ️ This file is only the `saved_server.remove` proposal.
- 🚫 Do not delete `registration.pem` or `registration.cer`.
- 🚫 Do not continue into registration after `CERT_NOT_REGISTERED`.
- ✔️ Applied in [`agent/linux/Application.cli.vala`](../../../agent/linux/Application.cli.vala), [`agent/linux/Application.vala`](../../../agent/linux/Application.vala), and `CHANGELOG.md`.
- ⏳ `ninja -C build` stopped: `Error writing to deps log: Permission denied.` Compile is unverified.
- Coding standards read: `temporary-variables`, `this-prefix`, `reducing-nesting`, `switch-case`, `method-names-new-methods`, `line-length-breaking`, `docblocks`, `string-interpolation`, `try-catch-scope`, `debug-warning-statements`, `agent-compliance-gate`
