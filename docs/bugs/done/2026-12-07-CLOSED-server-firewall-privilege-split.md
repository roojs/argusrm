# Report firewall enable and disable results to the caller
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Put the firewall behind the RPC interface first. Call it directly from the existing server until the process split.
- 🔷 Keep the direct firewall operations in `Net.NFTables` instead of adding a separate firewall class.

### Success scenario

- `enable()` and `disable()` return the same kind of success result that `apply()` already returns.
- Startup uses those results and still stops when the firewall transaction fails.
- The nftables fixture checks the enable result, the disable result, and a failed allowlist update.
- The server stays one process. Callers other than startup still call `Net.NFTables` directly.

### Current behavior

- `enable()` and `disable()` returned void. Startup checked the `enabled` flag after the call.
- A failed nftables transaction was only a warning. The caller could not see it except through that flag.

### Codebase observed behavior

- [`packaging/systemd/argusrm-server.service`](../../../packaging/systemd/argusrm-server.service) starts `/usr/bin/argusrm-server` without `User=`. [`packaging/sysvinit/argusrm-server.in`](../../../packaging/sysvinit/argusrm-server.in) also starts it without switching users.
- [`server/main.vala`](../../../server/main.vala) immediately constructs `Application`. Its constructor in [`server/Application.vala`](../../../server/Application.vala) opens `argus.sqlite` before command-line handling.
- [`server/Application.vala`](../../../server/Application.vala) prepares TLS, fetches osquery installers, and starts the existing `argus.sock` before applying the initial firewall policy. It then starts the management and download listeners.
- [`server/Net/NFTables.vala`](../../../server/Net/NFTables.vala) owns the libnftables context. [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) toggles the registration firewall for both PIN and bulk registration. [`server/Registration.vala`](../../../server/Registration.vala), [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala), [`server/Net/SslConnection.vala`](../../../server/Net/SslConnection.vala), and [`server/SQT/Agent.vala`](../../../server/SQT/Agent.vala) refresh the management allowlist.
- [`meson_options.txt`](../../../meson_options.txt) defaults management, download, and registration to TCP ports `817`, `818`, and `819`. All are below Linux's usual unprivileged bind threshold.
- [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) starts and stops the registration listener as the desk opens and closes. [`server/Net/SslListen.vala`](../../../server/Net/SslListen.vala) binds a new socket on the next open.
- [`server/Registration.vala`](../../../server/Registration.vala) checks for a root Unix peer for local enrollment. The `--give-me-a-certificate` command in [`server/Application.vala`](../../../server/Application.vala) connects to `argus.sock` as a client. Neither is the proposed broker endpoint.
- [`agent/linux/Application.vala`](../../../agent/linux/Application.vala) starts an elevated copy with `GLib.SubprocessLauncher` and `pkexec` for desktop registration. That is a subprocess precedent, not a persistent root parent with an unprivileged child.
- [`debian/argusrm-server.postinst`](../../../debian/argusrm-server.postinst) runs debhelper actions and handles upgrade restarts. [`packaging/rpm/argusrm.spec`](../../../packaging/rpm/argusrm.spec) enables and starts the server on first install.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

- None.

### Proposed fix

- `enable()` and `disable()` report success or failure the way `apply()` already does. Startup uses that result.

#### ✅ Phase 1 — Use `Net.NFTables` directly as the firewall interface

- `Net.NFTables` already owns the rules and exposes the typed operations the broker needs: `apply(addresses)`, `enable()`, and `disable()`. Make the last two return the same kind of success result that `apply()` already returns.
- Keep the existing management and registration instances. Callers still compute allowlists and call the same methods directly. Registration keeps its established-connection exception.
- This report adds no forwarding class, serialization, `Request.add_class` entries, or sockets.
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

- Build the server, the standalone nftables test, and Valadoc.
- Run `argus-nftables-test` in an isolated network namespace with nftables privileges.
- `registration-certificate` and `registration-local-login` call `enable()` and ignore the result. They are local enrollment tests, not this report.

### LLM

- ℹ️ The older plan refers to iptables and TCP ports 817 and 818. The current implementation uses nftables and adds the dedicated registration port 819.
- ✔️ 2026-12-12: Phase 1 is in the tree.
  - `enable()` and `disable()` return bool.
  - Startup uses those results.
  - The nftables fixture checks the enable, disable, and failed-apply results.
- ℹ️ `ninja -C build` linked the server, the registration harnesses, and `argus-nftables-test`.
- ℹ️ Unprivileged `meson test`: `allowlist` and `registration-register-tls` passed.
- ℹ️ `offering-registration` failed unprivileged at `Offering.status accepted after accept`, with nftables `Operation not permitted` warnings.
- ✔️ 2026-12-12: `sudo unshare --net build/server/argus-nftables-test` passed, including `enable reported success`, `disable reported success`, and `apply reported a failed allowlist update`.
- ℹ️ `sudo meson test -C build registration-certificate registration-local-login` failed before TLS.
  - Both clients got `Could not connect: No such file or directory` for the temp `argus.sock`.
  - `new Application()` runs class init, which sets `opt_data_dir` back to `""` after the test assigns the temp directory.
  - The constructor then uses `/var/lib/argusrm`.
  - That directory's mtime is 08:24:30. Each temp dir only has the `tls` subdirectory the test created itself.
- 🚫 Those two failures are not the Phase 1 firewall result.
- ℹ️ 08:24:30 and 08:32:40 runs of `registration-certificate` and `registration-local-login` updated `/var/lib/argusrm`. Restart `argusrm-server` once after the last of those runs.
- 🚫 Do not run those two tests again until `opt_data_dir` survives `new Application()`.
