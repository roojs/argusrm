# Agent `--request --server` rejects a domain name

**Status:** ✅

### User decisions required

- 💩 The existing `build/` directory refused a ninja deps-log write. Rebuild needs that directory writable.
- 💩 Verify on `jp3` as root: `sudo argusrm-agent --request --server sgdb1.media-outreach.com`.

### User reported

- 🔷 `argusrm-agent --request --server sgdb1.media-outreach.com` prints `registration needs an IP address`.
- 🔷 We should attempt to resolve the domain.

### Success scenario

- `sudo argusrm-agent --request --server sgdb1.media-outreach.com` resolves that name and continues registration.
- An IPv4 `--server` or `--host` still registers with that address.
- A name that does not resolve prints the resolver error and exits.
- `--server` with a PIN, and `--host` with a PIN, also resolve a domain.
- The registration window still accepts an IP address or a domain.

### Current behavior

- What you said
  - `argusrm-agent --request --server sgdb1.media-outreach.com`
  - `registration needs an IP address`
  - We should attempt to resolve the domain.
  - Stop running the command line.
- Outcome
  - The command exits before registration starts.
  - The same name is a public DNS name for the management server.

### Codebase observed behavior

- [`agent/linux/Application.cli.vala`](../../../agent/linux/Application.cli.vala) `cli` parses `--server` with `GLib.InetAddress.from_string`. A null, any, or multicast result prints `registration needs an IP address` and returns 1.
```vala
if (opt_server != "") {
	var inet = new GLib.InetAddress.from_string(opt_server.strip());
	if (inet == null || inet.is_any || inet.is_multicast) {
		command_line.printerr("registration needs an IP address\n");
		return 1;
	}
	host = inet.to_string();
}
```
- The same file parses `--host` the same way. `--request` with an empty host then prints `--request needs an IP address`.
- [`agent/linux/Application.vala`](../../../agent/linux/Application.vala) `cli` is the same parse for the desktop binary when root registers from the terminal.
- [`agent/Application.vala`](../../../agent/Application.vala) `command_line` parses `--server` with `from_string` and the same error. `--host` is copied through without that parse.
- [`shared/Register.vala`](../../../shared/Register.vala) `try_connection` opens `OLLMrpc.Transport.TlsClient(host, port)`. That client can take a hostname. The CLI never reaches it when `--server` is a domain.
- [`shared/RegisterWindow.vala`](../../../shared/RegisterWindow.vala) Connect accepts an IP address or a domain and calls `reg.connect(host, port)` with the typed text.
- [`shared/linux/Net/Route.vala`](../../../shared/linux/Net/Route.vala) `can_route_to` already resolves a non-IP host with `GLib.Resolver.get_default().lookup_by_name` and takes the first address.
- [`server/Net/Interfaces.vala`](../../../server/Net/Interfaces.vala) looks up a public name with `lookup_by_name_with_flags(..., IPV4_ONLY, ...)`.
- [`docs/setup.md`](../../../docs/setup.md) says `--server` is the IPv4 address. Public registration uses IPv4 only.

### Debugging

#### Current debug output

- User repro on `jp3` as root
```
argusrm-agent --request --server sgdb1.media-outreach.com
registration needs an IP address
```

- Earlier office lookup of the same name, before command-line runs were stopped
```
139.162.44.215  sgdb1.media-outreach.com
```

#### Debug code added (remove when complete)

None.

### ✔️ Proposed fix

- Root cause
  - `cli` treats `--server` as an IP literal.
  - `from_string` returns null for `sgdb1.media-outreach.com`.
  - The command never looks the name up.
- Change
  - Keep `from_string` for an IP.
  - When that parse is null, resolve the name with the system resolver, IPv4 only.
  - Use the first A record as the registration host, the same way `can_route_to` takes the first resolved address.
  - Keep the any and multicast reject after a successful parse or lookup.
  - Print the resolver error when the lookup fails.
  - Inline that lookup at each existing parse. Do not add a helper.
- Files
  - `agent/linux/Application.cli.vala` `--server` and `--host`
  - `agent/linux/Application.vala` `--server` and `--host`
  - `agent/Application.vala` `--server`
  - Help text, `cli` docblocks, `CHANGELOG.md`, `docs/setup.md`

#### `agent/linux/Application.cli.vala` — `cli` `--server`

##### Replace with

```vala
			if (opt_server != "") {
				var text = opt_server.strip();
				var inet = new GLib.InetAddress.from_string(text);
				if (inet == null) {
					try {
						var resolved = GLib.Resolver.get_default().lookup_by_name_with_flags(
							text, GLib.ResolverNameLookupFlags.IPV4_ONLY, null);
						if (resolved.length() > 0) {
							inet = resolved.nth_data(0);
						}
					} catch (GLib.Error e) {
						command_line.printerr("%s\n", e.message);
						return 1;
					}
				}
				if (inet == null || inet.is_any || inet.is_multicast) {
					command_line.printerr("registration needs an IP address\n");
					return 1;
				}
				host = inet.to_string();
			}
```

#### `agent/linux/Application.cli.vala` — `cli` `--host`

##### Replace with

```vala
			if (opt_host != "") {
				var named = new GLib.InetAddress.from_string(opt_host);
				if (named == null) {
					try {
						var resolved = GLib.Resolver.get_default().lookup_by_name_with_flags(
							opt_host, GLib.ResolverNameLookupFlags.IPV4_ONLY, null);
						if (resolved.length() > 0) {
							named = resolved.nth_data(0);
						}
					} catch (GLib.Error e) {
						command_line.printerr("%s\n", e.message);
						return 1;
					}
				}
				if (named == null || named.is_any || named.is_multicast) {
					command_line.printerr("registration needs an IP address\n");
					return 1;
				}
				host = named.to_string();
			}
```

#### `agent/linux/Application.vala` — `cli` `--server` and `--host`

- Same two replacements as `Application.cli.vala`.

#### `agent/Application.vala` — `command_line` `--server`

##### Replace with

```vala
			if (opt_server != "") {
				var text = opt_server.strip();
				var inet = new GLib.InetAddress.from_string(text);
				if (inet == null) {
					try {
						var resolved = GLib.Resolver.get_default().lookup_by_name_with_flags(
							text, GLib.ResolverNameLookupFlags.IPV4_ONLY, null);
						if (resolved.length() > 0) {
							inet = resolved.nth_data(0);
						}
					} catch (GLib.Error e) {
						command_line.printerr("%s\n", e.message);
						return 1;
					}
				}
				if (inet == null || inet.is_any || inet.is_multicast) {
					command_line.printerr("registration needs an IP address\n");
					return 1;
				}
				this.host = inet.to_string();
				if (this.port <= 0) {
					this.port = Argus.REGISTER_PORT;
				}
				if (this.port > 65535) {
					command_line.printerr("registration needs an IP address\n");
					return 1;
				}
			}
```

#### Help and docs

- `--server` option description becomes `Argus Remote Manager server address`, metavar `ADDRESS`.
- `cli` and `command_line` docblocks say `--server` is the management address. A domain is resolved to IPv4.
- `CHANGELOG.md` **Fixed**: `--request --server` with a domain name resolves that name and continues registration.
- `docs/setup.md`: `--server` may be that IPv4 address or a domain that resolves to it.

### LLM

- ℹ️ `docs/bug-fix-process.md`, `docs/guide-to-writing-bug-reports.md`
- ℹ️ User ran this on `jp3` as root. This office session is not root. Non-root `argusrm-agent` on a desktop starts `argusrm-agent-gtk` and returns 0, which is why a local run did not print the error.
- ℹ️ User then asked to stop running the command line. Further repro stays on `jp3`.
- ℹ️ `from_string` returning null is the GLib contract for a non-IP string, not a defensive extra check.
- 💩 IPv4-only lookup matches `docs/setup.md` public registration. User did not name IPv6.
- 🚫 Do not add a resolve helper. Coding standards ban a new method without permission.
- 🚫 Do not pass the unresolved hostname through `TlsClient` for this CLI path. The user asked to resolve the domain. The current CLI already stores `inet.to_string()`.
- ✔️ Parse, help, changelog, and setup text are in the tree. Command-line runs on this machine were stopped at the user's request. Verify on `jp3` with `sudo argusrm-agent --request --server sgdb1.media-outreach.com`.
- ⏳ `ninja -C build agent/argusrm-agent agent/argusrm-agent-gtk` stopped: `Error writing to deps log: Permission denied`. Vala compile of the shared CLI library succeeded. The agent binaries were not relinked. Windows installer was not built.
- ℹ️ Coding standards compliance: `var` locals, no new methods, lookup inlined, `this.` not needed in static option parse, try only around `lookup_by_name_with_flags`.
- Coding standards read: `docblocks`, `string-interpolation`, `temporary-variables`, `this-prefix`, `reducing-nesting`, `defensive-code-null-checks`, `method-names-new-methods`, `line-length-breaking`, `brace-placement`, `try-catch-scope`, `glib-namespace-prefix`, `avoiding-nullable-types`, `agent-compliance-gate`
