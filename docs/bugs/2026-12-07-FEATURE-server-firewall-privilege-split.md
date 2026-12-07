# Split the Linux server into an unprivileged worker and a root firewall broker
**Status:** ⏳

### User decisions required

- 💩 Review the Phase 1 code proposal before it is applied.

### User reported

- 🔷 Start the server as root and launch a second process as the `argusrm` user. Stop if that user does not exist.
- 🔷 Have the server packages create the user and set the correct ownership and permissions.
- 🔷 Keep the root process for firewall changes only. It listens on a Unix socket owned by `argusrm`.
- 🔷 Run the normal listeners, registration, and downloads as `argusrm`. Use RPC over the private socket whenever the worker needs to change the firewall.
- 🔷 Prefer forking if it works. Keep it as one server to start and manage.
- 🔷 Put the firewall behind the RPC interface first. Call it directly from the existing server until the process split.
- 🔷 Keep the direct firewall operations in `Net.NFTables` instead of adding a separate firewall class.

### Success scenario

- Starting the packaged service produces two processes in one service: a root firewall broker and an `argusrm` worker. The broker has no TCP listener.
- Without the `argusrm` account, daemon startup exits nonzero with a clear error before opening sockets or touching the firewall.
- The worker serves management TLS, registration TLS, downloads, and the existing local controller socket. Local certificate enrollment still works.
- Opening and closing the registration desk and refreshing the app allowlist still work. Only the broker changes nftables.
- The private firewall socket belongs to `argusrm`. Unrelated local users cannot call it, and requests cannot change unrelated host firewall rules.
- Fresh installs and upgrades start successfully on the supported package and init paths. Upgrades keep the existing database, TLS identity, and downloads without making them accessible to other users.
- Stop and restart manage both processes. Neither process continues serving alone after the other fails.

### Current behavior

- The packaged server runs the whole daemon as root. The same daemon handles registration and downloads and changes the firewall.
- There is no separate firewall RPC socket or `argusrm` service account provisioned by the server packages.

### Codebase observed behavior

- [`packaging/systemd/argusrm-server.service`](../../packaging/systemd/argusrm-server.service) starts `/usr/bin/argusrm-server` without `User=`. [`packaging/sysvinit/argusrm-server.in`](../../packaging/sysvinit/argusrm-server.in) also starts it without switching users.
- [`server/main.vala`](../../server/main.vala) immediately constructs `Application`. Its constructor in [`server/Application.vala`](../../server/Application.vala) opens `argus.sqlite` before command-line handling.
- [`server/Application.vala`](../../server/Application.vala) prepares TLS, fetches osquery installers, and starts the existing `argus.sock` before applying the initial firewall policy. It then starts the management and download listeners.
- [`server/Net/NFTables.vala`](../../server/Net/NFTables.vala) owns the libnftables context. [`server/Offering/Network.vala`](../../server/Offering/Network.vala) toggles the registration firewall for both PIN and bulk registration. [`server/Registration.vala`](../../server/Registration.vala), [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala), [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala), and [`server/SQT/Agent.vala`](../../server/SQT/Agent.vala) refresh the management allowlist.
- [`meson_options.txt`](../../meson_options.txt) defaults management, download, and registration to TCP ports `817`, `818`, and `819`. All are below Linux's usual unprivileged bind threshold.
- [`server/Offering/Network.vala`](../../server/Offering/Network.vala) starts and stops the registration listener as the desk opens and closes. [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala) binds a new socket on the next open.
- [`server/Registration.vala`](../../server/Registration.vala) checks for a root Unix peer for local enrollment. The `--give-me-a-certificate` command in [`server/Application.vala`](../../server/Application.vala) connects to `argus.sock` as a client. Neither is the proposed broker endpoint.
- [`agent/linux/Application.vala`](../../agent/linux/Application.vala) starts an elevated copy with `GLib.SubprocessLauncher` and `pkexec` for desktop registration. That is a subprocess precedent, not a persistent root parent with an unprivileged child.
- [`debian/argusrm-server.postinst`](../../debian/argusrm-server.postinst) runs debhelper actions and handles upgrade restarts. [`packaging/rpm/argusrm.spec`](../../packaging/rpm/argusrm.spec) enables and starts the server on first install.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

- None.

### Proposed fix

- This follows up the [server section of the security plan](../plans/6.0-security-issues.md#server-daemon) with a root-first launch and a private Unix socket in place of its D-Bus broker proposal.

#### Phase 1 — Use `Net.NFTables` directly as the firewall interface

- `Net.NFTables` already owns the rules and exposes the typed operations the broker needs: `apply(addresses)`, `enable()`, and `disable()`. Make the last two return the same kind of success result that `apply()` already returns.
- Keep the existing management and registration instances. Callers still compute allowlists and call the same methods directly. Registration keeps its established-connection exception.
- Phase 1 adds no forwarding class, serialization, `Request.add_class` entries, or sockets. Phase 2 adds the actual RPC dispatch.
- Keep the existing single-process service, UID, ports, and registration behavior unchanged in this phase.
- Use the result at startup to keep the current failure checks. Runtime callers that currently rely on nftables logging retain that behavior in this phase.

##### 1. `server/Net/NFTables.vala` — report `enable()` and `disable()` results

- Why: The direct call and the future RPC reply both need to distinguish success from a failed transaction or unavailable backend.
- Where: Replace the docblock endings and bodies of `enable()` and `disable()` in order.
- Depends on: None. The rules, cached state, and logging stay the same.

###### Remove — `enable()` return type and initial guard

```vala
		 * on TCP connections that already exist.
		 */
		public void enable()
		{
			if (!this.ready || this.enabled) {
				return;
			}
```

###### Replace with — distinguish unavailable from already enabled

```vala
		 * on TCP connections that already exist.
		 *
		 * @return true when enforcement is enabled
		 */
		public bool enable()
		{
			if (!this.ready) {
				return false;
			}
			if (this.enabled) {
				return true;
			}
```

###### Remove — the end of `enable()`

```vala
				GLib.warning("could not enable nftables for port %u: %s",
					(uint) this.port, this.context.get_error_buffer().strip());
				return;
			}
			this.enabled = true;
			GLib.debug("firewall enforced on port %u", (uint) this.port);
```

###### Replace with — return the transaction outcome

```vala
				GLib.warning("could not enable nftables for port %u: %s",
					(uint) this.port, this.context.get_error_buffer().strip());
				return false;
			}
			this.enabled = true;
			GLib.debug("firewall enforced on port %u", (uint) this.port);
			return true;
```

###### Remove — `disable()` return type and initial guard

```vala
		 * Repeated calls leave the input chain empty.
		 */
		public void disable()
		{
			if (!this.ready || !this.enabled) {
				return;
			}
```

###### Replace with — distinguish unavailable from already disabled

```vala
		 * Repeated calls leave the input chain empty.
		 *
		 * @return true when enforcement is disabled
		 */
		public bool disable()
		{
			if (!this.ready) {
				return false;
			}
			if (!this.enabled) {
				return true;
			}
```

###### Remove — the end of `disable()`

```vala
				GLib.warning("could not disable nftables for port %u: %s",
					(uint) this.port, this.context.get_error_buffer().strip());
				return;
			}
			this.enabled = false;
			GLib.debug("firewall open on port %u", (uint) this.port);
```

###### Replace with — return the transaction outcome

```vala
				GLib.warning("could not disable nftables for port %u: %s",
					(uint) this.port, this.context.get_error_buffer().strip());
				return false;
			}
			this.enabled = false;
			GLib.debug("firewall open on port %u", (uint) this.port);
			return true;
```

##### 2. `server/Application.vala` — check the direct call results at startup

- Why: Startup keeps applying and enabling both policies before management TLS starts.
- Where: Replace the two `enable()` calls and following state checks in `command_line()`.
- Depends on: §1.

###### Remove — after the successful management allowlist update

```vala
			this.firewall.enable();
			if (!this.firewall.enabled) {
```

###### Replace with — use the management operation result

```vala
			if (!this.firewall.enable()) {
```

###### Remove — after the successful registration allowlist update

```vala
			this.offering.firewall.enable();
			if (!this.offering.firewall.enabled) {
```

###### Replace with — use the registration operation result

```vala
			if (!this.offering.firewall.enable()) {
```

##### 3. `server/tests/nftables.vala` — verify the results against the existing ruleset fixture

- Why: Check the result returned to the caller as well as the actual ruleset.
- Where: In `run()`, after constructing `restarted`.
- Depends on: §1.

###### Remove — the first `enable()` call and its following assertion

```vala
			restarted.enable();
			expect_quiet("enable installs the port jump");
```

###### Replace with — check the successful enable reply as well as the existing rule checks

```vala
			check(restarted.enable(), "enable reported success", "");
			expect_quiet("enable installs the port jump");
```

###### Remove — the first `disable()` call

```vala
			restarted.disable();
			expect_quiet("disable removes the port jump");
```

###### Replace with — check the successful disable reply

```vala
			check(restarted.disable(), "disable reported success", "");
			expect_quiet("disable removes the port jump");
```

###### Remove — the allowlist call after deleting an expected IPv4 set member

```vala
			restarted.apply(allowlist({ "192.0.2.52", "2001:db8::51" }));
```

###### Replace with — require the direct call to report the transaction failure

```vala
			check(!restarted.apply(allowlist({ "192.0.2.52", "2001:db8::51" })),
				"apply reported a failed allowlist update", "");
```

##### Phase 1 verification after application

- Build the server, registration harnesses, standalone nftables test, and Valadoc.
- Run `allowlist`, `offering-registration`, `registration-register-tls`, `registration-certificate`, and `registration-local-login`.
- Run `argus-nftables-test` in an isolated network namespace with nftables privileges. Verify that PIN and bulk flows still relax and restore the registration policy while management stays on its allowlist.

#### Phase 2 — Split the daemon and carry firewall RPC over a private Unix socket

- Keep one executable and one service. The root parent supervises the `argusrm` child and runs the firewall broker.
- Prefer a direct `fork()` if the split can happen in single-threaded startup before `Application` construction, GLib/GIO main-loop setup, and opening server state. If that cannot be guaranteed, spawn or fork-and-exec the same binary in an internal worker mode so it starts with fresh runtime state.
- Resolve the account before startup work. In the child, switch supplementary groups and GID, then drop UID permanently before constructing `Application`. Do not retain root identity or `CAP_NET_ADMIN`.
- The privilege check for a low TCP port is at `bind()`, not at `listen()` or `accept()`.
  - For the always-on management and download ports, root could bind the sockets at startup and hand them to the child. The child can drop root immediately and start listening only after TLS and firewall setup.
  - A one-time bind does not preserve the registration port's current behavior. Closing the socket releases the port, so the next opening needs another bind.
  - To keep the current ports and registration behavior while keeping the parent firewall-only, prefer letting the worker bind all three as `argusrm` with only `CAP_NET_BIND_SERVICE` where the host requires it. If the worker must have no capabilities at all, revisit how registration gets its socket on each open.
- Keep help and the existing local certificate command separate from daemon startup.
- Use a separate Unix socket in a root-controlled runtime directory. Give the socket node to `argusrm` with mode `0600` and check the connecting UID using kernel peer credentials. Keep this endpoint separate from `argus.sock` and from all public listeners.
- Move the two `Net.NFTables` instances into the broker. Dispatch private RPC calls to the same methods and allow `disable()` only for registration. The worker no longer calls `Net.NFTables` directly.
- Accept only explicit Argus operations and validated addresses. Take the allowed ports from trusted startup configuration, not from RPC arguments. Do not accept shell commands or raw nftables input.
- Have the worker wait for successful initial firewall setup before serving. Propagate later firewall failures to the caller rather than reporting a successful change.
- Preserve the PIN timeout and bulk registration transitions. Have the broker restore registration enforcement when its worker disconnects, and reconcile the closed policy before a restart serves traffic again.
- Document any added RPC methods, argument letters, socket, and replies in [`docs/rpc-commands.md`](../rpc-commands.md) with the implementation.

#### Phase 3 — Package and verify the split service

- Publish the split service with its packaging changes. Provision a non-login `argusrm` system user and group in the Debian and RPM server packages before any initial start or upgrade restart.
- Migrate existing writable server state to `argusrm`, including SQLite files, package and script storage, and the current TLS files. Keep state, private keys, and `argus.sock` private. Keep `/etc/argusrm` root-owned and readable by the worker where needed.
- Give the worker access to its server log without transferring ownership of agent logs in the shared log directory. Check log rotation and directory ownership on both systemd and SysV starts.
- Keep the root parent as the tracked service PID. Test forwarding shutdown, reaping the child, stale socket cleanup, and failure of either process on both init paths.

### LLM

- ℹ️ The older plan refers to iptables and TCP ports 817 and 818. The current implementation uses nftables and adds the dedicated registration port 819.
- ℹ️ The Phase 1 hunks are a source-based proposal. They have not been applied or run. The fork and low-port bind investigation stays in Phase 2.
