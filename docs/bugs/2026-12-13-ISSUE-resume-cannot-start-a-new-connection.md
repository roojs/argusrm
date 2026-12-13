# Turning on session resume stops the controller connecting

**Status:** ✔️

### User decisions required

- None.

### User reported

- 🔷 Make a new bug about why you could not apply the change.

### Success scenario

- The controller connects to a manager it has never spoken to before, with resume turned on.
- A controller waiting for approval is approved on that first connection, as it does today.
- A controller reconnecting afterwards keeps its session instead of starting over.

### Current behavior

- What you said
  - Why could the recovery change not be applied?
- Observable outcome
  - Turning on `allow_resume` stops the controller connecting to any manager.
  - The manager closes the socket without replying, so a connect sits until its five second timeout.
  - A controller waiting for approval is never approved.
  - This blocked the recovery work in `docs/bugs/2026-12-13-ISSUE-android-controller-drops-connection-on-task.md`.

### Codebase observed behavior

- [`libocrpc/Client/TlsSession.vala`](../../../OLLMchat/libocrpc/Client/TlsSession.vala) renames the first request to `RPC-Daemon.resume` whenever `allow_resume` is on, without checking whether a session exists yet. `SocketSessionBase.vala` has the same code.

```vala
			if (this.allow_resume) {
				hello_request.method = "RPC-Daemon.resume";
```

- [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala) decides whether to accept a connection by the method name. Both the approved branch and the pending-approval branch look for `hello` only.

```vala
				if (row.status == 1) {
					this.replace_existing = request.method == "RPC-Daemon.hello";
					this.user = row;
					this.replace_existing = false;
					return true;
				}
				if (row.status == 0 && row.is_controller &&
					request.method == "RPC-Daemon.hello") {
```

- The same file hangs up silently on a rejected connection, so there is no error for the controller to report.

```vala
			GLib.debug("closing connection for failed certificate %s (%s)",
				this.cert_fingerprint, request.method);
			...
			this.stop();
			return false;
```

- [`server/Daemon.vala`](../../server/Daemon.vala) did not register `resume` at all before this change, so the request could not have been answered even if it passed the gate.

### Debugging

#### Current debug output

None yet. Found by reading the code after a build that passed, not from a log.

#### Debug code added (remove when complete)

None. No instrumentation was added.

### Proposed fix

#### ✔️ Phase 1 — Accept either greeting name

`server/Net/SslConnection.vala`.

**Remove**

```vala
			if (rows.size > 0) {
				var row = rows.get(0);
				if (row.status == 1) {
					this.replace_existing = request.method == "RPC-Daemon.hello";
					this.user = row;
					this.replace_existing = false;
					return true;
				}
				if (row.status == 0 && row.is_controller &&
					request.method == "RPC-Daemon.hello") {
```

**Replace with**

```vala
			if (rows.size > 0) {
				var row = rows.get(0);
				var handshake = request.method == "RPC-Daemon.hello"
					|| request.method == "RPC-Daemon.resume";
				if (row.status == 1) {
					this.replace_existing = handshake;
					this.user = row;
					this.replace_existing = false;
					return true;
				}
				if (row.status == 0 && row.is_controller && handshake) {
```

### LLM

- ✔️ Applied. `server/argusrm-server` builds and links with the change in.
- ⏳ Untested end to end. `registration-local-login` and `registration-certificate` both refuse to run without root, and they are the only tests that open a real TLS management socket. Until one runs with resume on both ends, this stays unconfirmed.
- ℹ️ This is a bug in Argus, not in the library, and not in OLLMchat.
- ℹ️ OLLMchat's server never chooses by method name. It checks the client certificate is present, looks up the certificate row with `status = 1`, and accepts. So it takes a resume request on a first connection without caring. `grep -c 'request.method == "RPC-Daemon'` gives `0` there, `2` in Argus.
- ℹ️ Argus's check does a second job OLLMchat's does not: it promotes a `status = 0` controller row to approved. That is why the method name matters here, and why both branches need the fix.
- ℹ️ Asking to resume on a first connection is expected. An empty `session_uuid` means allocate a new one, and OLLMchat's server is written that way. A server that offers resume has to accept that.
- ℹ️ `allow_request` is `OLLMrpc.Transport.Connection.allow_request`, called at `Transport/Connection.vala:426`. Returning false skips dispatch and sends nothing, which is why there is no error for the controller to report.
- ℹ️ Argus's `stop()` also records `last_connected`, calls `connection_lost`, and tells other controllers `event.agent` action `disconnected`. A refused first connection therefore looks like a normal server-side drop in the log.
- ℹ️ Found late: the recovery change had already built cleanly with `allow_resume` on both ends before this path was traced. A build passing did not mean the connection worked.
- ℹ️ Related work, plain paths: `docs/bugs/2026-12-13-ISSUE-android-controller-drops-connection-on-task.md` in this tree turns the setting on. The library report is `docs/bugs/2026-12-13-ISSUE-reconnect-discards-wire-name-tables.md` in OLLMchat.
