# Windows bulk registration trusts any broadcast
**Status:** ⏳

### User decisions required

- 💩 Approve **Phase 2** before that code changes. Phase 1 is applied.

### User reported

- 🔷 Windows bulk registration trusts whatever broadcast it gets, and that server can take over whoever it wants.
- 🔷 Windows checks the gateway IP and does a DNS lookup for Argus RM server.lan. If that name is on the gateway and points at the machine in the broadcast, it signs up through the pending queue.
- 🔷 A manually typed IP address is an exception. Manual PIN registration is an exception. This is only for bulk registration and auto registration.
- 🔷 Starting bulk registration does the same gateway and domain check. If it is not set up, say that blind bulk registration will not work unless that is set up.
- 🔷 The work is three stages: a shared lookup class, the server, and the Windows client.
- 🔷 The controller cannot do the DNS check. The check runs on the server. The controller may be on a VPN and a different network, so the server needs an RPC the controller calls to check the router.
- 🔷 The name is Argus RM-server.lan, with a dash, not one word.
- 🔷 The net lookup should not hold constant strings. It does not produce a message. It reports whether that name exists on the router.
- 🔷 No static methods on that lookup.
- 🔷 It may belong on Net.Route rather than a new class.
- 🔷 Are the Windows gateway.c and gateway.h files necessary?
- 🔷 `has` is vague. It is a DNS lookup. Name it `dns_lookup`, then the name, then the address.
- 🔷 Is there already a query that takes a gateway, a name, and an address, or is `query` a new method? It is not clear what `query` does.
- 🔷 Code blocks in the proposal have to be complete. Partial snippets and prose are not enough to review.
- 🔷 The proposal was building its own DNS query. Use a library for that.
- 🔷 The netlink read is its own method. Windows needs its own `Net.Route`. `dns_lookup` is not a pile of `#if`.
- 🔷 Do not hide the lookup in a C file. Use a DNS library. Install it if it is not there.
- 🔷 `libldns-dev` is installed.
- 🔷 Do not add a base `Net.Route` that does nothing. The compiler swaps in the platform file.
- 🔷 The blind-registration sentence belongs on the controller. Do not add a helper that only hides the lookup.
- 🔷 `router` does not say what the call answers. It is whether this machine has the argusrm DNS name. A miss is not an error.
- 🔷 The bulk registration click handler is too big. One async method, `on_bulk_registration_clicked`. `has_argusrm_dns` is yes or no. Do not treat that answer as an RPC error, and do not show the raw error text.
- 🔷 The gateway sentence is a dialog. The other bulk-registration failures are toasts.
- 🔷 PIN registration does not depend on `argusrm-server.lan`. That name is only for blind registration.
- 🔷 A missing name does not stop the controller starting registration. The **Bulk registration** button shows a warning that blind registration will not be accepted, then still calls `Offering.open`.
- 🔷 `Offering.open` does not look up the name. No caller of `open` checks it.
- 🔷 A typed IP address on Windows bypasses the gateway check. That path is `TrayServer.register` with a non-empty host and port. Only a bulk broadcast is checked.

### Success scenario

- The gateway DNS name is `argusrm-server.lan`.
- A Windows machine that hears a bulk broadcast enrolls into the pending queue when that name, looked up on its own default gateway, is the broadcast address.
- A bulk broadcast for any other address leaves that Windows machine listening. It does not join the pending queue.
- Typing an address and entering a PIN still registers, with no gateway lookup.
- A PIN broadcast still opens the PIN window, with no gateway lookup.
- **Bulk registration** asks the server. The server looks up `argusrm-server.lan` on the server's own default gateway.
- When that name is missing, or it points somewhere else, **Bulk registration** still starts. The controller shows a warning: Blind bulk registration will not work unless argusrm-server.lan is set up on the gateway and points at this machine. A closed connection, a dropped connection, or a registration port that did not open is a toast.
- `Offering.open` does not look up the name. PIN open and bulk open both publish without that check.
- PIN registration still opens with no gateway lookup. Windows machines still ignore a bulk broadcast that does not match the name.

### Current behavior

- What you said
  - A bulk broadcast is trusted as the management server.
  - The wanted check is a gateway lookup of Argus RM-server.lan, then a pending-queue enroll only when that name is the broadcast machine.
  - Typed IP registration and PIN registration stay as they are.
  - Starting bulk registration should refuse when the name is not set up.
  - The controller may be on a VPN, so it cannot look the name up itself. It needs an RPC that makes the server check the router.
- Outcome
  - Hearing a bulk broadcast enrolls the Windows machine to that address.
  - **Bulk registration** starts that broadcast with no gateway check.

### Codebase observed behavior

- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `browse_poll` reads the broadcast line. A broadcast that is not bulk, and has no `client.pem` yet, sets `NEED_PIN` and returns. Every other hit sets `batch` and calls `try_connection(host, port, "0000")`.
- That `0000` path is the pending queue. [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) queues it when `batch` is true, the pin is `0000`, and bulk registration is open.
- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `register` is the PIN call. A non-empty `hostport` is the address the user typed. An empty `hostport` uses the current broadcast. It sends the typed pin. It never calls a gateway lookup.
- [`shared/windows/Browse.vala`](../../shared/windows/Browse.vala) stores an IPv4 address from `DnsServiceResolve` and the TXT flag `is-bulk`.
- [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) **Bulk registration** calls `Offering.open` with pending true. An error is shown as **Could not start bulk registration** plus `response.error.message`.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `open` with pending true calls `update_bulk(DeskState.OPEN)` and replies `ok`. There is no gateway or DNS step.
- [`server/Offering/Network.vala`](../../server/Offering/Network.vala) `update_bulk` publishes `TcpListen.ifaces()` when the registration endpoint host is `0.0.0.0`, otherwise that one host.
- [`shared/linux/Net/Route.vala`](../../shared/linux/Net/Route.vala) is `Argus.Shared.Net.Route`, compiled on every OS. `can_route_to` and `preferred_source` are static. On Linux they ask libnl for a preferred source, and `can_route_to` resolves a hostname with `GLib.Resolver.get_default().lookup_by_name`, which is the system resolver, not a chosen gateway. The `#else` branches return true or null. There is no `shared/windows/Net/Route.vala`. [`win32/adapter-row.c`](../../win32/adapter-row.c) writes a route for the virtual adapter. It does not read the default gateway.
- Nothing in the tree takes a gateway address, a DNS name, and an address to match. [`server/Offering/Network.vala`](../../server/Offering/Network.vala) `lookup_ip` and [`server/Net/Interfaces.vala`](../../server/Net/Interfaces.vala) also use `GLib.Resolver.get_default()`, for `ifconfig.me`.
- The vapi in [`server/vapi/libnl-3.0.vapi`](../../server/vapi/libnl-3.0.vapi) has `rtnl_route_lookup` and `get_pref_src`. It does not bind the nexthop gateway.
- [`win32/win32.vapi`](../../win32/win32.vapi) is the Windows binding the agent already compiles. [`agent/meson.build`](../../agent/meson.build) already links `iphlpapi`. There is no `GetBestRoute` declaration.
- [`win32/windns.vapi`](../../win32/windns.vapi) is the DNS-SD browse. It has no A-record query and no gateway table.
- The controller, the server, and the Windows agent share [`shared/meson.build`](../../shared/meson.build) `shared_core_sources`. The server library is that list. The Windows agent links the client library, which includes it.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- The name the callers pass is `argusrm-server.lan`.
- The lookup is a DNS A query for the name the caller passes, sent to this machine's default IPv4 gateway on port 53.
- The system resolver is the wrong place. A controller on a VPN would ask the wrong network. A laptop using a public resolver would miss a name that exists only on the router.
- Phase 1 adds an instance method on `Argus.Shared.Net.Route`. Phase 2 is the server query and the warning on the **Bulk registration** button. Phase 3 is the Windows bulk enroll. `Offering.open` does not look up the name.
- PIN open, a typed address, and `TrayServer.register` do not call the lookup.
- No new class. `Route` already owns "how do I reach the network." The new method asks that gateway a name. The existing static methods stay as they are.
- No constant strings on `Route`. The caller passes the name and the address. The method returns a bool.
- No static methods for this check.
- No `gateway.c` and no `gateway.h`. `GetIpForwardTable` needs a variable-size buffer, which is why a C helper looked useful. `GetBestRoute` returns one fixed `MIB_IPFORWARDROW`. That declaration belongs in [`win32/win32.vapi`](../../win32/win32.vapi). The agent already links `iphlpapi`.

#### ✔️ Phase 1 — `Route.dns_lookup`

- `dns_lookup(name, address)` is an instance method. It returns true when the default gateway has an A record for `name` whose address is `address`.
- A missing gateway, a failed query, or no matching A record returns false. ldns's socket timeout stays at its 5 second default. The resolver is built with `retrans = 2` and `retry = 1`. `set_timeout` takes `struct timeval` by value, and Vala passes that struct as a pointer, so the binding does not call it.
- The user-facing sentence is the **Bulk registration** warning. `Route` does not build it. `Offering.open` does not build it.
- IPv6 is out of this method. The Windows broadcast address is IPv4.
- `gateway()` reads the default route. `dns_lookup` calls it, then ldns. Meson compiles one `Route` class: `shared/linux/Net/Route.vala`, `shared/windows/Net/Route.vala`, or `shared/android/Net/Route.vala`. None of them is a parent of the others. None of those files has a `#if`.
- `GLib.Resolver` cannot take a DNS server. ldns 1.8.4 can: `ldns_resolver_push_nameserver`, then `ldns_resolver_query`. `libldns-dev` is installed. The pkg-config name is `ldns`. On snappr-win and in the Windows GitHub build, the package is `mingw-w64-ucrt-x86_64-ldns`.
- `dns_lookup` is virtual so the offering tests can supply a fixed answer without a static stand-in.

#### Phase 2 — Server check and controller RPC

- The controller calls `Offering.has_argusrm_dns`. The server asks `Route.dns_lookup` for each address bulk registration would publish, passing `argusrm-server.lan`.
- The reply is `retval` `b`. True when one published address is that name. False when it is not. A miss is not an error.
- A false reply is a warning dialog on the **Bulk registration** button. The heading is **Blind registration will not be accepted**. The body is the gateway sentence. The button then calls `Offering.open`.
- `Offering.open` does not call `dns_lookup`. PIN open and bulk open are unchanged aside from the button that leads into bulk open.
- **Bulk registration** runs `on_bulk_registration_clicked`. That async method yields `Offering.has_argusrm_dns` and reads the bool. It does not read `response.error` for that call. False shows the warning and continues. Either answer yields `Offering.open`.
- A closed connection says "The server connection is not open." A dropped connection says "The server connection dropped." The registration port failing to open says "The registration port on this machine did not open." Any other `Offering.open` refusal says "This connection cannot open bulk registration." Those four are toasts. None of them show `e.message` or `error.message`.
- There is no `gateway_ready`. Only `has_argusrm_dns` calls `dns_lookup`. `on_bulk_registration_clicked` is the button flow. It does not hide the lookup.
- The controller does not resolve a name and does not read its own gateway.

##### `server/Offering/Network.vala`

###### Add — `broadcast_addresses` next to `update_bulk`

```vala
		/**
		 * Addresses a registration broadcast would publish.
		 *
		 * Same host choice as {@link update_bulk}: every interface
		 * when the endpoint is ''0.0.0.0'', otherwise that host.
		 *
		 * @return dotted quads
		 */
		public string[] broadcast_addresses()
		{
			var host = this.endpoint;
			var colon = host.last_index_of(":");
			if (colon > 0) {
				host = host.substring(0, colon);
			}
			if (host == "" || host == "0.0.0.0") {
				return OLLMrpc.Transport.TcpListen.ifaces();
			}
			return { host };
		}
```

###### Remove — from `var host` through `return true` in `DeskState.OPEN`

```vala
					var host = this.endpoint;
					var colon = host.last_index_of(":");
					if (colon > 0) {
						host = host.substring(0, colon);
					}
					if (host == "") {
						host = "0.0.0.0";
					}
					string[] addrs = {};
					if (host == "0.0.0.0") {
						addrs = OLLMrpc.Transport.TcpListen.ifaces();
					}
					if (host != "0.0.0.0") {
						addrs = { host };
					}
					GLib.debug("publishing %s port %d",
						string.joinv(" ", addrs), Argus.REGISTER_PORT);
					this.pair_publish.txt.set("is-bulk", "1");
					this.pair_publish.start(addrs, (uint16) Argus.REGISTER_PORT);
					this.firewall.disable();
					return true;
```

###### Replace with — from `var host` through `return true` in `DeskState.OPEN`

```vala
					var addrs = this.broadcast_addresses();
					GLib.debug("publishing %s port %d",
						string.joinv(" ", addrs), Argus.REGISTER_PORT);
					this.pair_publish.txt.set("is-bulk", "1");
					this.pair_publish.start(addrs, (uint16) Argus.REGISTER_PORT);
					this.firewall.disable();
					return true;
```

##### `server/Offering/Rpc.vala`

###### Remove — the `add_class` call in `rpc_register`

```vala
			OLLMrpc.Request.add_class(
				"Offering", typeof(Rpc),
				"open", "b",
				"close", "b",
				"enroll", "ssssbbss",
				"status", "",
				"ping", "",
				"accept", "ai",
				"reject", "ai"
			);
```

###### Replace with — `rpc_register`

```vala
			OLLMrpc.Request.add_class(
				"Offering", typeof(Rpc),
				"open", "b",
				"close", "b",
				"enroll", "ssssbbss",
				"status", "",
				"ping", "",
				"has_argusrm_dns", "",
				"accept", "ai",
				"reject", "ai"
			);
```

###### Add — `route` next to `network`

```vala
		internal Argus.Shared.Net.Route route {
			get; set; default = new Argus.Shared.Net.Route();
		}
```

###### Add — `has_argusrm_dns`

```vala
		/**
		 * Whether this server's gateway has argusrm-server.lan
		 * pointing at an address bulk registration would publish.
		 *
		 * The controller may be on another network, so the
		 * lookup stays here. The notice text stays on the
		 * controller. A miss is false, not an error.
		 *
		 * @param request controller RPC
		 */
		public void has_argusrm_dns(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var ready = false;
			foreach (var addr in this.network.broadcast_addresses()) {
				if (this.route.dns_lookup("argusrm-server.lan", addr)) {
					ready = true;
					break;
				}
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", ready)
			});
		}
```

##### `controller/tab/Register/Current.vala`

###### Remove — the **Bulk registration** `clicked` handler

```vala
			this.bulk_registration.clicked.connect(() => {
				if (this.store.busy) {
					return;
				}
				var rpc = this.window.app.rpc;
				if (rpc == null || !rpc.connected) {
					var down = new Argus.Shared.Notice(
						"Could not start bulk registration",
						"The server connection is not open.");
					down.add_response("ok", "OK");
					down.present(this.window);
					return;
				}
				this.bulk_registration.sensitive = false;
				this.agent_registration.sensitive = false;
				this.controller_registration.sensitive = false;
				rpc.call.begin(new OLLMrpc.Request() {
					method = "Offering.open",
					args = OLLMrpc.args("b", true)
				}, (obj, res) => {
					OLLMrpc.Response response;
					try {
						response = rpc.call.end(res);
					} catch (GLib.Error e) {
						this.bulk_registration.sensitive = true;
						this.agent_registration.sensitive = true;
						this.controller_registration.sensitive = true;
						var failed = new Argus.Shared.Notice(
							"Could not start bulk registration", e.message);
						failed.add_response("ok", "OK");
						failed.present(this.window);
						return;
					}
					if (response.error != null) {
						this.bulk_registration.sensitive = true;
						this.agent_registration.sensitive = true;
						this.controller_registration.sensitive = true;
						var failed = new Argus.Shared.Notice(
							"Could not start bulk registration",
							response.error.message);
						failed.add_response("ok", "OK");
						failed.present(this.window);
						return;
					}
					this.bulk_registration.sensitive = true;
					this.window.register_page.bulk_on = true;
				});
			});
```

###### Replace with — the **Bulk registration** `clicked` handler

```vala
			this.bulk_registration.clicked.connect(() => {
				this.on_bulk_registration_clicked.begin();
			});
```

###### Add — `on_bulk_registration_clicked` after the constructor

```vala
		/**
		 * Bulk registration was clicked.
		 *
		 * Yields ''Offering.has_argusrm_dns'', warns when
		 * that answer is no, then yields ''Offering.open''.
		 * A no does not stop registration starting.
		 */
		private async void on_bulk_registration_clicked()
		{
			if (this.store.busy) {
				return;
			}
			var rpc = this.window.app.rpc;
			if (rpc == null || !rpc.connected) {
				this.toasts.add_toast(new Adw.Toast(
					"The server connection is not open."));
				return;
			}
			this.bulk_registration.sensitive = false;
			this.agent_registration.sensitive = false;
			this.controller_registration.sensitive = false;
			var ask = new OLLMrpc.Request();
			ask.method = "Offering.has_argusrm_dns";
			OLLMrpc.Response ready;
			try {
				ready = yield rpc.call(ask);
			} catch (GLib.Error e) {
				this.bulk_registration.sensitive = true;
				this.agent_registration.sensitive = true;
				this.controller_registration.sensitive = true;
				this.toasts.add_toast(new Adw.Toast(
					"The server connection dropped."));
				return;
			}
			if (!ready.retval.get_boolean()) {
				var missing = new Argus.Shared.Notice(
					"Blind registration will not be accepted",
					"Blind bulk registration will not work " +
					"unless argusrm-server.lan is set up on the " +
					"gateway and points at this machine.");
				missing.add_response("ok", "OK");
				missing.present(this.window);
			}
			var open = new OLLMrpc.Request();
			open.method = "Offering.open";
			open.args = OLLMrpc.args("b", true);
			OLLMrpc.Response opened;
			try {
				opened = yield rpc.call(open);
			} catch (GLib.Error e) {
				this.bulk_registration.sensitive = true;
				this.agent_registration.sensitive = true;
				this.controller_registration.sensitive = true;
				this.toasts.add_toast(new Adw.Toast(
					"The server connection dropped."));
				return;
			}
			if (opened.error == null) {
				this.bulk_registration.sensitive = true;
				this.agent_registration.sensitive = true;
				this.controller_registration.sensitive = true;
				this.window.register_page.bulk_on = true;
				return;
			}
			this.bulk_registration.sensitive = true;
			this.agent_registration.sensitive = true;
			this.controller_registration.sensitive = true;
			var message =
				"This connection cannot open bulk registration.";
			if (opened.error.message ==
				"registration socket did not bind") {
				message = "The registration port on this " +
					"machine did not open.";
			}
			this.toasts.add_toast(new Adw.Toast(message));
		}
```

##### `docs/rpc-commands.md`

###### Add — after the `Offering.open` section

```markdown
### `Offering.has_argusrm_dns`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- The server asks its default IPv4 gateway whether `argusrm-server.lan` is an address this server would publish.
- Reply `retval` `b`: true when one published address is that name, false when it is not. A miss is not an error. The registration desk is unchanged.
- **Bulk registration** calls it from `controller/tab/Register/Current.vala`, then calls `Offering.open` either way. A false reply is a warning that blind registration will not be accepted. `Offering.open` does not look up the name. PIN open does not call this.
- A caller that is not a controller is `controller only`.
- The method is `server/Offering/Rpc.vala`.
```

##### `server/tests/offering-registration.vala`

###### Add — next to `OfferingRegistrationTest`

```vala
	private class FixedRoute : Argus.Shared.Net.Route
	{
		public bool answer { get; set; default = false; }

		public override bool dns_lookup(string name, string address)
		{
			return this.answer;
		}
	}
```

###### Remove — the first `yield open_pin(client, true)`, the one before "bulk open not polling yet"

```vala
			yield open_pin(client, true);
			note(server.app.offering.polling == false, "bulk open not polling yet");
```

###### Replace with — the first `yield open_pin(client, true)`

```vala
			var handler = OLLMrpc.Request.handlers.get("Offering") as Offering.Rpc;
			var fixed_route = new FixedRoute();
			handler.route = fixed_route;
			var denied = yield client.call(new OLLMrpc.Request() {
				method = "Offering.has_argusrm_dns"
			});
			note(denied.error == null &&
				denied.retval.get_boolean() == false,
				"has_argusrm_dns is false without the gateway name");
			note(server.app.offering.pending == false,
				"has_argusrm_dns does not open bulk registration");
			yield open_pin(client, true);
			note(server.app.offering.polling == false, "bulk open not polling yet");
```

#### Phase 3 — Windows bulk enroll

- The lookup runs only in `browse_poll`, and only when `browse.bulk` is true. `browse.bulk` false still takes the PIN path, or the existing certificate path, with no lookup.
- `register` is not edited. A non-empty `hostport` is the typed IP. It calls `try_connection` with that host, that port, and the PIN the user entered. It does not call `lan_matches`. An empty `hostport` is a PIN for the broadcast already heard, and that call does not use the lookup either.
- A bulk address that fails `Route.dns_lookup` stays on `LISTENING` and `BROWSING`. It does not call `try_connection`. It does not set `FAILED` or `REJECTED`, because those block another try while this broadcast is still up.
- Remember the host, the result, and the time. Query again when the host changes, or after 30 seconds, so a name added while bulk registration is open can still match. Warn once per host that fails.
- The 500 ms poll must not query DNS on every tick.
- When the phase is applied, bump the version in `CHANGELOG.md` and `meson.build` and build the Windows installer. The agent change is the bulk enroll gate.

##### `agent/windows/TrayServer.vala`

###### Add — fields next to `browse_poll_id`

```vala
		private string lan_host = "";
		private int64 lan_checked = 0;
		private bool lan_ok = false;
		private string lan_warned = "";
```

###### Add — `lan_matches` next to `browse_line_address`

```vala
		private bool lan_matches(string host)
		{
			var now = GLib.get_monotonic_time();
			if (this.lan_host != host ||
				now - this.lan_checked >= 30 * 1000 * 1000) {
				this.lan_host = host;
				this.lan_checked = now;
				var route = new Argus.Shared.Net.Route();
				this.lan_ok = route.dns_lookup("argusrm-server.lan", host);
			}
			if (this.lan_ok) {
				this.lan_warned = "";
				return true;
			}
			if (this.lan_warned != host) {
				this.lan_warned = host;
				GLib.warning("broadcast %s is not argusrm-server.lan", host);
			}
			return false;
		}
```

###### Add — in `browse_poll`, after the non-bulk `NEED_PIN` return and before `this.registration.batch = true`

```vala
			if (this.application.browse.bulk && !this.lan_matches(host)) {
				return true;
			}
```

`register` stays as it is. A typed address is this call, and it does not reach `lan_matches`:

```vala
			var code = this.registration.try_connection(host, (uint16) port, pin.strip());
```

##### `docs/windows-registration.md`

###### Remove — the first paragraph of **2.6 A bulk broadcast**

```markdown
Hearing bulk registration enrolls this machine without asking for a number. That is one attempt, as in **2.3**. The PIN window stays closed. When the server has accepted the request into the waiting list, a notification appears.
```

###### Replace with

```markdown
Hearing bulk registration enrolls this machine without asking for a number when `argusrm-server.lan` on this machine's default gateway is the broadcast address. Any other bulk broadcast leaves the tray on **Not registered — listening for server broadcast**. Typing an IP address and a PIN registers with that address and does not use that lookup. A PIN broadcast does not use it either. That is one attempt, as in **2.3**. The PIN window stays closed. When the server has accepted the request into the waiting list, a notification appears.
```

### LLM

- ✔️ Phase 1 is applied. `ninja -C build shared/libargus-shared-server.a` linked. `dns_lookup` is on the Linux, Windows, and Android `Route` files. The code blocks for that phase are removed.

- ℹ️ The name is `argusrm-server.lan`. Callers pass it. `Route` does not store it.
- ℹ️ `gateway.c` and `gateway.h` are unnecessary. `GetBestRoute` is one fixed struct in `win32/win32.vapi`. Linux uses the nexthop already behind `rtnl_route_lookup`.
- ℹ️ The hand-written packet, `resolv.c`, and `DnsQuery_W` are withdrawn. `dns_lookup` calls ldns. `libldns-dev` 1.8.4 is installed. pkg-config name `ldns`. Windows CI and snappr-win install `mingw-w64-ucrt-x86_64-ldns`.
- ℹ️ `Route.dns_lookup(name, address)` is that lookup. Existence alone would still accept a rogue broadcast once any A record existed, so the address is an argument and the return stays a bool.
- ℹ️ The call is `Offering.has_argusrm_dns`. Reply `retval` `b`. A miss is false, not an error. `on_bulk_registration_clicked` shows the warning and still yields `Offering.open`. `Offering.open` does not call `dns_lookup`. The other failures are toasts, and those toasts do not show `e.message` or `error.message`.
- ℹ️ `shared/Register.vala` `on_mdns_poll` stops on a bulk browse and does not send `0000`. This report's client phase is the Windows service.
- ℹ️ Offering tests override `Route.dns_lookup` on the handler's `route` instance.
- ℹ️ Phase 3 checks only a bulk broadcast in `browse_poll`. `TrayServer.register` with a typed host and port calls `try_connection` and does not call `lan_matches`.
- ℹ️ Phase 3 version bump and `scripts/ci/snappr-win-build-installer.sh` wait until that phase is applied.
- ℹ️ `docs/rpc-commands.md`
- ℹ️ `docs/windows-registration.md`
- ℹ️ `agent/windows/TrayServer.vala`
- ℹ️ `server/Offering/Rpc.vala`
- ℹ️ `server/Offering/Network.vala`
- ℹ️ `controller/tab/Register/Current.vala`
