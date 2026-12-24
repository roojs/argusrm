# Bulk registration leaves some agents failing the management TLS handshake

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Bulk registration succeeded for most machines. One or two fail.
- 🔷 The server logs `ssl handshake failed: Error performing TLS handshake: Public key signature verification has failed.`
- 🔷 The agent on `sg3` logs `Connection.vala:336: Error sending data: Connection reset by peer` while connecting to `139.162.44.215:817`.
- 🔷 What identification is the server using to decide this is the same machine? Some host names might be the same, for containers.
- 🔷 It would be handy on that SSL handshake failed line to see the IP address of the machine that is trying to connect and failing.
- 🔷 A container with the same host name as the parent, both being registered, would cause problems.
- 🔷 The design has a floor. Host name can be changed and can match another machine. Same-machine identity needs something more unique.
- 🔷 The registration certificate is a unique identifier that should not really ever change.
- 🔷 That should be our unique identifier.
- 🔷 Protocol step numbers were used without saying what those steps are.
- 🔷 Phase 3 is too dense. Put a short plain-English overview of the problem and the proposed solution at the top.
- 🔷 Nobody really resets the agent and deletes the certificate. That is not a problem to solve.
- 🔷 If we do this, will it solve agents that have not been able to register, and that get connection reset by peer even when bulk registration is available?
- 🔷 The identification work was supposed to deal with agents failing the management TLS handshake.
- 🔷 The other reports from this round should be in `done/`. The fleet update-status work has been done.
- 🔷 Close this report. The bulk registration TLS handshake work has been cleaned up.

### Success scenario

- A failed management handshake names the peer address on the server log.
- Two containers with the same host name can both stay registered.
- A host name change does not make a registered machine look like a different machine, and does not make it look like another machine that now has the old name.
- The same registration request after accept is `This machine is already registered.`
- A registered agent whose certificate the server still knows completes the handshake on port 817.

### Current behavior

- What you said
  - Most bulk registrations succeeded. One or two fail.
  - Server handshake signature verification failed.
  - `sg3` is reset by the peer on `139.162.44.215:817`.
  - Host names may collide on containers.
  - The handshake failure line should show the connecting IP.
- What you said later
  - A container with the same host name as the parent, both registered, would cause problems.
  - Host name is not unique enough. It can change and it can match another machine.
  - Asked whether the registration certificate is the unique id that should stay.
  - That should be our unique identifier.
  - Asked whether that is all we need.
  - The bug reports are thin on code proposals.
  - Protocol step numbers such as 8.4 and 8.6 were used without saying what those steps are.
  - Phase 3 is too dense. Asked for a short plain-English overview of the problem and the proposed solution.
  - Nobody really resets the agent and deletes the certificate. That is not a problem to solve.
  - Asked whether this change will let the failing agents register, and stop the connection reset while bulk registration is available.
- Outcome
  - The failing agent retries the management socket every few seconds.
  - The server warning does not name the peer.

### Codebase observed behavior

- [`server/Net/SslListen.vala`](../../../server/Net/SslListen.vala) reads the incoming remote address, then logs `ssl handshake failed: %s from %s`.
- After a successful handshake, the same file looks up `agent` by certificate fingerprint and `status = 1`. The management socket identity is that fingerprint.
- [`server/Offering/Certificate.vala`](../../../server/Offering/Certificate.vala) signs the CSR and hashes the issued certificate. Each sign uses a new random serial, so a new enroll of the same CSR gets a new fingerprint.
- The same file hashes the CSR PEM as `request_hash` after a successful import.
- [`docs/registration-protocol.md`](../../../docs/registration-protocol.md): the agent creates `registration.pem` and `registration.cer` once. Reset does not delete them. Enroll sends that same request.
- [`shared/Register.vala`](../../../shared/Register.vala) `try_connection` reads `registration.cer` and sends it as the enroll CSR.
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) bulk `enroll` refuses `This machine is already registered.` when an accepted row has that `request_hash`.
```vala
"WHERE request_hash = $request_hash AND status = $status",
```
- The same file `enroll_success` sets `again` when an accepted row has that `request_hash` and a different fingerprint. That lookup runs only after a pending row is inserted.
- The same file `accept_single` deletes an older accepted row with the same `request_hash` and a different fingerprint.
- PIN `enroll` stores `signed.request_hash` on the live `agent` row. It does not look that hash up. A controller PIN enroll still replaces by username and hostname.
- [`server/Registration.vala`](../../../server/Registration.vala) `certificate` for a local agent still refuses and later deletes by hostname. That path mints a new key and certificate. It does not read `registration.cer`.
- [`server/Registration.vala`](../../../server/Registration.vala) `deregister` with `agent` still deletes accepted local agent rows by this host's hostname.
- [`docs/registration-protocol.md`](../../../docs/registration-protocol.md): if that request is already an accepted agent, the server replies `This machine is already registered.` and does not enroll it again.
- The agent treats `This machine is already registered.` as success when `client.pem` still exists.

### Debugging

#### Current debug output

- Server, bulk registration
```
13:10:09.132685: G_LOG_LEVEL_WARNING : SslListen.vala:205: ssl handshake failed: Error performing TLS handshake: Public key signature verification has failed.
13:10:09.209897: G_LOG_LEVEL_WARNING : SslListen.vala:205: ssl handshake failed: Error performing TLS handshake: Public key signature verification has failed.
13:10:09.252099: G_LOG_LEVEL_WARNING : SslListen.vala:205: ssl handshake failed: Error performing TLS handshake: Public key signature verification has failed.
13:10:15.132656: G_LOG_LEVEL_WARNING : SslListen.vala:205: ssl handshake failed: Error performing TLS handshake: Public key signature verification has failed.
13:10:15.206589: G_LOG_LEVEL_WARNING : SslListen.vala:205: ssl handshake failed: Error performing TLS han
```

- Agent `sg3` `/var/log/argusrm/agent.log`
```
2026-12-24 13:09:57.206960: G_LOG_LEVEL_DEBUG : px_manager_get_proxies_sync: url=none://139.162.44.215:817 online=1
2026-12-24 13:09:57.247869: G_LOG_LEVEL_WARNING : Connection.vala:336: Error sending data: Connection reset by peer
2026-12-24 13:10:01.196917: G_LOG_LEVEL_DEBUG : Application.vala:615: waiting for connection
2026-12-24 13:10:03.197947: G_LOG_LEVEL_DEBUG : px_manager_get_proxies_sync: url=none://139.162.44.215:817 online=1
2026-12-24 13:10:03.205597: G_LOG_LEVEL_WARNING : Connection.vala:336: Error sending data: Connection reset by peer
2026-12-24 13:10:09.198110: G_LOG_LEVEL_DEBUG : px_manager_get_proxies_sync: url=none://139.162.44.215:817 online=1
2026-12-24 13:10:09.208910: G_LOG_LEVEL_WARNING : Connection.vala:336: Error sending data: Connection reset by peer
```

#### Debug code added (remove when complete)

None. The handshake warning now includes the peer address.

### Proposed fix

Edits are **Remove** / **Replace with** / **Add**. Verify surrounding context before applying.

- Problem
  - The server used host name to decide two registrations were the same machine.
  - Host name can change, and two containers can share one.
- Lasting id
  - Each machine keeps `registration.cer` for life. Reset does not delete it.
  - The signed certificate is a new file every enroll, so that fingerprint is not the lasting id.
  - Bulk registration now hashes `registration.cer` and uses that hash as the same-machine key.
- Same request after accept
  - Bulk enroll replies `This machine is already registered.`
  - That is the intended reply. Resetting the agent and deleting the signed certificate is not a case this change needs to handle.
- Still open
  - Local enroll on the server host, PIN enroll, and controller replace still use host name in places.

#### ✅ Phase 1 — handshake warning names the peer

**Why:** the failure line did not say which machine failed.

**Where:** [`server/Net/SslListen.vala`](../../../server/Net/SslListen.vala) `listen` incoming handler, after the registration timeout, before `TlsServerConnection`.

**Depends on:** none.

##### `server/Net/SslListen.vala` — read the peer, then name it on the warning

###### Add — after `conn.socket.timeout = 15`

Read the remote address the same way registration enroll reads it. Keep the local name `address` so the later certificate `peer` is not shadowed.

```vala
				var address = "";
				try {
					var remote = conn.get_remote_address() as GLib.InetSocketAddress;
					if (remote != null) {
						address = remote.get_address().to_string();
					}
				} catch (GLib.Error addr_error) {
					GLib.warning("%s", addr_error.message);
				}
```

###### Remove

```vala
							GLib.warning("ssl handshake failed: %s", e.message);
```

###### Replace with

```vala
							GLib.warning("ssl handshake failed: %s from %s", e.message, address);
```

#### ✅ Phase 2 — registration request as the bulk same-machine id

**Why:** hostname can change and can match another machine. `registration.cer` stays.

**Where:** Certificate, Agent, AgentPending, Rpc bulk enroll / again / accept, docs, test.

**Depends on:** none.

##### `server/Offering/Certificate.vala` — `request_hash`

###### Add — after `fingerprint`

```vala
		/**
		 * SHA256 of the registration request PEM.
		 *
		 * The same request is the same machine. Reset does not
		 * change that request.
		 */
		public string request_hash { get; private set; default = ""; }
```

###### Add — after a successful CSR import, before `var crt = GnuTLS.X509.Certificate.create()`

```vala
			this.request_hash = GLib.Checksum.compute_for_string(
				GLib.ChecksumType.SHA256, csr);
```

##### `shared/Agent.vala` — column, property, wire omit

###### Add — after `hostname`

```vala
		/**
		 * SHA256 of the registration request PEM.
		 *
		 * Empty on a row accepted before that hash was stored.
		 * The same request is the same machine.
		 */
		public string request_hash { get; set; default = ""; }
```

###### Add — `bin_write_prop`, after the `defer-source` skip

```vala
			if (prop.name == "request-hash") {
				return;
			}
```

###### Remove — `CREATE TABLE` last column

```vala
					parent_id     INTEGER NOT NULL DEFAULT 0
```

###### Replace with

```vala
					parent_id     INTEGER NOT NULL DEFAULT 0,
					request_hash  TEXT NOT NULL DEFAULT ''
```

###### Add — after the `parent_id` `ALTER TABLE`

```vala
			db.db.exec("ALTER TABLE agent ADD COLUMN request_hash TEXT NOT NULL DEFAULT '';", null, out errmsg);
```

##### `shared/AgentPending.vala` — column and property

###### Add — after `hostname`

```vala
		/**
		 * SHA256 of the registration request PEM.
		 *
		 * The same request is the same machine.
		 */
		public string request_hash { get; set; default = ""; }
```

###### Remove — `CREATE TABLE` last column

```vala
					created     INT64 NOT NULL DEFAULT 0
```

###### Replace with

```vala
					created     INT64 NOT NULL DEFAULT 0,
					request_hash TEXT NOT NULL DEFAULT ''
```

###### Add — after the create, before the closing of `init_db`

```vala
			db.db.exec("ALTER TABLE agent_pending ADD COLUMN request_hash TEXT NOT NULL DEFAULT '';", null, out errmsg);
```

##### `server/Offering/Rpc.vala` — bulk already-registered

###### Remove

```vala
				if (hostname != "") {
					var same_host = new Gee.ArrayList<Argus.Shared.Agent>();
					var host_int = new Gee.HashMap<string, int>();
					var host_text = new Gee.HashMap<string, string>();
					host_int.set("status", 1);
					host_text.set("hostname", hostname);
					try {
						Argus.Shared.Agent.query(this.app.db).selectWhere(
							"WHERE hostname = $hostname AND status = $status",
							host_int, host_text, same_host);
```

Keep the catch and the already-registered reply. Only the lookup key changes.

###### Replace with

```vala
				if (signed.request_hash != "") {
					var same_request = new Gee.ArrayList<Argus.Shared.Agent>();
					var request_int = new Gee.HashMap<string, int>();
					var request_text = new Gee.HashMap<string, string>();
					request_int.set("status", 1);
					request_text.set("request_hash", signed.request_hash);
					try {
						Argus.Shared.Agent.query(this.app.db).selectWhere(
							"WHERE request_hash = $request_hash AND status = $status",
							request_int, request_text, same_request);
```

###### Remove

```vala
					if (same_host.size > 0) {
```

###### Replace with

```vala
					if (same_request.size > 0) {
```

##### `server/Offering/Rpc.vala` — store the hash on insert

###### Add — pending insert, after `hostname = hostname,`

```vala
					request_hash = signed.request_hash,
```

###### Add — live PIN insert, after `hostname = hostname,`

```vala
				request_hash = signed.request_hash,
```

##### `server/Offering/Rpc.vala` — `enroll_success` `again`

###### Remove

```vala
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
```

###### Replace with

```vala
				if (pending_row.request_hash != "") {
					var old_rows = new Gee.ArrayList<Argus.Shared.Agent>();
					var old_int = new Gee.HashMap<string, int>();
					var old_text = new Gee.HashMap<string, string>();
					old_int.set("status", 1);
					old_text.set("request_hash", pending_row.request_hash);
					old_text.set("fingerprint", pending_row.fingerprint);
					try {
						Argus.Shared.Agent.query(this.app.db).selectWhere(
							"WHERE request_hash = $request_hash AND status = $status AND fingerprint != $fingerprint",
```

##### `server/Offering/Rpc.vala` — `accept_single` replace

###### Remove — docblock sentence

```vala
		 * Deletes an older accepted row with the same hostname.
```

###### Replace with

```vala
		 * Deletes an older accepted row with the same registration request.
```

###### Remove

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
```

###### Replace with

```vala
			if (row.request_hash != "") {
				var old_rows = new Gee.ArrayList<Argus.Shared.Agent>();
				var old_int = new Gee.HashMap<string, int>();
				var old_text = new Gee.HashMap<string, string>();
				old_int.set("status", 1);
				old_text.set("request_hash", row.request_hash);
				old_text.set("fingerprint", row.fingerprint);
				Argus.Shared.Agent.query(this.app.db).selectWhere(
					"WHERE request_hash = $request_hash AND status = $status AND fingerprint != $fingerprint",
```

###### Remove — live insert

```vala
					hostname = row.hostname
```

###### Replace with

```vala
					hostname = row.hostname,
					request_hash = row.request_hash
```

##### Docs and test

###### Remove — [`docs/registration-protocol.md`](../../../docs/registration-protocol.md), the already-registered step, first sentence

```
That fingerprint is already an agent with `status = 1`. Registration was completed and accepted. The server replies that the machine is already registered. It does not enroll it again.
```

###### Replace with

```
That registration request is already an agent with `status = 1`. Registration was completed and accepted. The server replies that the machine is already registered. It does not enroll it again. A different request with the same host name is a different machine.
```

###### Remove — the re-registration-after-reset sentence

```
The agent has lost its signed certificate. Reset clears that saved certificate and listens again, **11.1**. It does not delete `registration.pem` or `registration.cer`. The next enroll sends the same request, **8.1**. The server still has the old row. The controller shows a re-registration, highlighted in red. The admin decides. Accept deletes the old registration and replaces it.
```

###### Replace with

```
The agent has lost its signed certificate. Reset clears that saved certificate and listens again, **11.1**. It does not delete `registration.pem` or `registration.cer`. The next enroll sends the same request, **8.1**. The server still has the old row for that request. The controller shows a re-registration, highlighted in red. The admin decides. Accept deletes the old registration and replaces it.
```

###### Remove — [`docs/rpc-commands.md`](../../../docs/rpc-commands.md) `event.pair` `again` and already-registered lines

```
- Arguments `isssb` for action `done`, `rejected`, or `pending`: the `agent_pending` id, the peer address, the machine name, the certificate fingerprint, and true when this request replaces an accepted agent with the same hostname.
```

```
- An already stored fingerprint is not enrolled again. The enroll reply is `This machine is already registered.`
```

###### Replace with

```
- Arguments `isssb` for action `done`, `rejected`, or `pending`: the `agent_pending` id, the peer address, the machine name, the certificate fingerprint, and true when this request replaces an accepted agent with the same registration request.
```

```
- An already stored registration request is not enrolled again. The enroll reply is `This machine is already registered.`
```

###### Add — [`server/tests/offering-registration.vala`](../../../server/tests/offering-registration.vala), after `csr_bulk_d`

```vala
			var csr_bulk_e = make_csr(tls_dir, "bulk-e");
```

###### Add — after auto-accept is turned off, before the controller PIN open

```vala
			var same_request = enroll_tls(reg_port, "0000", csr_bulk_d,
				"auto-agent", true, false, "debian", "", "auto-desk");
			note(same_request != null && same_request.error != null &&
				same_request.error.message == "This machine is already registered.",
				"accepted registration request is already registered");
			var same_host = enroll_tls(reg_port, "0000", csr_bulk_e,
				"other-agent", true, false, "debian", "", "auto-desk");
			note(same_host != null && same_host.error == null &&
				same_host.msg == "pending",
				"same hostname with a different request still queues");
```

#### Phase 3 — remaining hostname same-machine matches

- Local enroll on the server host still matches by host name. That path has no `registration.cer`.
- PIN agent enroll stores the request hash and does not look it up.
- Controller replace still uses username and host name.

These are outside the bulk container case. Leave them unless they show up as a real registration failure.

### LLM

- ℹ️ `docs/bug-fix-process.md`, `docs/registration-protocol.md`: lasting request pair, same request stays one queue row, already registered, re-registration after reset, local already registered.
- ℹ️ Management identity after connect is the client certificate fingerprint. Bulk queue identity for a retry is the CSR text in `received`. Hostname was a second bulk check added so one Linux host did not queue twice.
- ℹ️ The original already-registered check was fingerprint. A new sign of the same CSR gets a new fingerprint, so that check does not catch reset re-enroll. Re-registration after reset then queued a new request whose hostname matched an accepted row.
- ℹ️ 2026-12-10 added hostname already-registered so a Linux CLI would not queue twice after accept. That return runs before re-registration can queue.
- 💩 Hostname match is the container collision risk. A deleted accepted row would make hello fail with an unknown certificate. The reported error is handshake signature verification, which happens before that lookup.
- ✔️ User confirmed the parent/container same-hostname case is a real concern. Two accepted agents cannot keep that shared name: the later accept deletes the earlier row. If the parent is already accepted, the container enroll is refused as already registered.
- 🔷 User: hostname can be randomly changed and can match something else. Need a more unique same-machine id.
- ℹ️ `system_info.uuid` exists after inventory. Enroll happens before that.
- 🚫 Do not keep hostname as the bulk uniqueness key.
- ⏳ Need the new handshake line with the peer IP, and whether the failing machines share a host name.
- 🔷 User: the registration request is the unique identifier.
- 🚫 Hostname fallback for old rows. Empty `request_hash` does not match.
- ✔️ Phase 1 and Phase 2 are in the tree. Hostname is no longer the bulk same-machine key.
- 🔷 User: asked whether that is all we need, and said the reports are thin on code proposals.
- 🔷 User: protocol step numbers were used without saying what those steps are.
- 🔷 User: Phase 3 needs a short plain-English overview of the problem and the proposed solution.
- 🔷 User: nobody really resets the agent and deletes the certificate. That is not a problem to solve.
- 🚫 Do not queue a re-registration when the same request is already accepted. Keep `This machine is already registered.`
- 🔷 User: asked whether the request-hash change will fix agents that cannot register and that get connection reset by peer.
- ℹ️ `sg3` is talking to `139.162.44.215:817`. That is the management socket. The server line is `Public key signature verification has failed.` That handshake runs before the fingerprint lookup, and before any hostname or request-hash match.
- 🚫 Request hash does not fix that handshake failure or the connection reset. It only stops two machines with the same host name from being treated as one registration.
- ℹ️ Local `Registration.certificate` and `deregister` `agent` still match hostname. PIN agent enroll stores `request_hash` and does not look it up. Controller replace still uses username and hostname.
- ⏳ `ninja -C build server/argusrm-server server/argus-offering-registration` stopped: `Error writing to deps log: Permission denied`. Shared Vala compiled. The server binary and `offering-registration` test were not rebuilt.
- 🔷 User: the identification work was supposed to deal with agents failing the management TLS handshake.
- ℹ️ Request hash is the bulk same-machine key. The handshake on port 817 checks `client.pem` and does not read that hash.
- ✅ 2026-12-24: User said this report can close. The bulk registration TLS handshake work has been cleaned up.
- Coding standards read: `temporary-variables`, `this-prefix`, `reducing-nesting`, `defensive-code-null-checks`, `method-names-new-methods`, `line-length-breaking`, `sql-table-aliases`, `property-initialization`, `docblocks`, `agent-compliance-gate`
