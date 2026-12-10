# Windows skips the registration broadcast when argusrm-server.lan resolves
**Status:** ⏳

### User decisions required

- 💩 Approve **Proposed fix** before any code changes.
- 💩 Scope is the Windows agent. Linux and Android connect windows keep browse and the VPN /24 scan. Say if those should take the same path.
- 💩 An open registration port is either a PIN desk or bulk. The fast path calls `Offering.is_bulk` and does not send `0000` to find out. Sending `0000` on a PIN desk is `number rejected` and broadcasts `event.pair` `rejected`.

### User reported

- 🔷 We added this check on the client to double-check the LAN if available.
- 🔷 If that is available, fast-forward it. Then we do not need to listen for the broadcast. We just need to check whether it is open, a bit like the VPN stuff.
- 🔷 This means a bug report first, because it is quite a change.

### Success scenario

- When `argusrm-server.lan` resolves on this Windows machine's default gateway, the agent does not browse for a registration broadcast.
- It tries `REGISTER_PORT` on that address every twenty seconds, the same TCP check as a typed address and the VPN scan.
- The registration socket is down until the desk opens, so a refused connect leaves the tray on **Not registered — checking the management server**.
- A connect that `Offering.is_bulk` says is bulk enrolls with `0000`, the same pending queue as a matching bulk broadcast today.
- A connect that `Offering.is_bulk` says is not bulk opens the PIN window and does not send `0000`.
- A typed IP address and a PIN still register with no gateway lookup.
- When the name does not resolve, the tray still listens for a broadcast. A PIN broadcast still opens the PIN window. A bulk broadcast still enrolls only when the name matches that broadcast address.
- A broadcast for some other address is ignored while the name resolves. The agent probes the address from the name.
- Linux and Android connect windows are unchanged.

### Current behavior

- What you said
  - The Windows client already checks the LAN name after it hears a broadcast.
  - If the name is available, skip the broadcast and check whether registration is open, the way the VPN path checks a port.
  - Write the report before changing that.
- Outcome
  - No product change in this step.

### Codebase observed behavior

- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `browse_poll` runs every 500 ms. A non-bulk broadcast with no `client.pem` sets `NEED_PIN`. A bulk broadcast calls `lan_matches`, then `try_connection(host, port, "0000")`.
- `lan_matches` calls `Route.dns_lookup("argusrm-server.lan", host)` at most every 30 seconds. False leaves the tray on `LISTENING` and does not enroll.
- [`shared/linux/Net/Route.vala`](../../shared/linux/Net/Route.vala) `dns_lookup` asks the default gateway for an A record and returns whether one answer equals the address argument. It does not return the address. [`shared/windows/Net/Route.vala`](../../shared/windows/Net/Route.vala) is the same query. [`shared/android/Net/Route.vala`](../../shared/android/Net/Route.vala) returns false.
- [`server/Application.vala`](../../server/Application.vala) keeps the registration socket closed until `Offering.open`. [`server/Offering/Network.vala`](../../server/Offering/Network.vala) `update_pin` and `update_bulk` call `update_listener(true)` on open and `update_listener(false)` on close.
- [`shared/Register.vala`](../../shared/Register.vala) `probe` connects to a typed host every 20 seconds and, when the TCP connect succeeds, moves to the PIN step. [`shared/TunnelScan.vala`](../../shared/TunnelScan.vala) does that connect across the tunnel /24 and emits `server_found`. Neither call reads bulk versus PIN. The TXT flag `is-bulk` is only on the broadcast.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `enroll` with pin `0000` and `batch` true queues only while bulk is open. Any other pin while a PIN is set, including `0000` when bulk is not open, replies `number rejected` and broadcasts `event.pair` `rejected`.
- [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala) `allow_request` lets an unknown certificate call `Offering.enroll`, `Offering.status`, and `Offering.ping` only.
- [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) `show_add` sets the Windows listening line to `Listening for server broadcast`. [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `tray_tip` uses **Not registered — listening for server broadcast** for `LISTENING`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- The name stays `argusrm-server.lan`. Callers pass it.
- `Route.dns_address(name)` returns the first A record from the default gateway, or `""`. `dns_lookup` stays the any-match bool and is still what a bulk broadcast uses when the name did not resolve.
- When the name resolves, the Windows service does not start browse. Every 20 seconds it TCP-connects to that address on `REGISTER_PORT`, same timeout shape as `Register.probe`.
- A successful TCP connect calls `Offering.is_bulk` on the registration socket. True runs the existing `0000` enroll. False sets the PIN state and does not enroll.
- A failed TCP connect while the tray is on `NEED_PIN` returns to listening. A failed connect while a failed enroll is still current leaves that failure until the port closes, matching a broadcast that is still up.
- The name is refreshed every 30 seconds. When it disappears, browse starts. When it appears, browse stops.
- Hover text while the name resolves and the port is closed: **Not registered — checking the management server**. The listening window line is **Checking the management server**. PIN, pending, and rejected lines stay as they are.
- Applying phase 3 bumps the first `CHANGELOG.md` version and the same version in `meson.build`, then builds the Windows installer. That waits until the phase is applied.

#### Phase 1 — `Route.dns_address`

- Why: the fast path needs the address itself. `dns_lookup` only answers whether a known address matches.
- Where: `shared/vapi/ldns.vapi` `Rdf`, then `dns_address` before `dns_lookup` on each `Route`.
- Depends on: none.

##### `shared/vapi/ldns.vapi`

###### Add — `data` on `Rdf`, after `compare`

`ldns_rdf_data` is the four A-record octets.

```vala
		[CCode (cname = "ldns_rdf_data")]
		public unowned uint8* data();
```

##### `shared/linux/Net/Route.vala`

###### Add — `dns_address` before `dns_lookup`

```vala
		/**
		 * First A record for ''name'' on the default gateway.
		 *
		 * Asks that gateway, through ldns. Empty when there
		 * is no gateway, the query fails, or there is no A
		 * record. {@link dns_lookup} still matches any answer.
		 *
		 * @param name DNS name to ask the gateway for
		 * @return dotted quad, or ""
		 */
		public virtual string dns_address(string name)
		{
			if (name == "") {
				return "";
			}
			var gateway = this.gateway();
			if (gateway == "") {
				GLib.warning("no default gateway");
				return "";
			}
			var res = new Ldns.Resolver() {
				retrans = 2,
				retry = 1
			};
			var ns = Ldns.Rdf.from_str(Ldns.RDF_TYPE_A, gateway);
			if (ns == null) {
				return "";
			}
			if (res.push_nameserver(ns) != Ldns.STATUS_OK) {
				return "";
			}
			var qname = Ldns.Rdf.from_str(Ldns.RDF_TYPE_DNAME, name);
			if (qname == null) {
				return "";
			}
			var pkt = res.query(
				qname,
				Ldns.RR_TYPE_A,
				Ldns.RR_CLASS_IN,
				Ldns.RD);
			if (pkt == null) {
				return "";
			}
			var answers = pkt.by_type(Ldns.RR_TYPE_A, Ldns.SECTION_ANSWER);
			if (answers == null || answers.count() < 1) {
				return "";
			}
			unowned Ldns.Rdf? got = answers.rr(0).a_address();
			if (got == null) {
				return "";
			}
			unowned uint8* raw = got.data();
			var o0 = (int) raw[0];
			var o1 = (int) raw[1];
			var o2 = (int) raw[2];
			var o3 = (int) raw[3];
			return @"$(o0).$(o1).$(o2).$(o3)";
		}
```

##### `shared/windows/Net/Route.vala`

###### Add — `dns_address` before `dns_lookup`

`gateway()` on this file is the Windows route. The query matches the Linux method.

```vala
		/**
		 * First A record for ''name'' on the default gateway.
		 *
		 * Asks that gateway, through ldns. Empty when there
		 * is no gateway, the query fails, or there is no A
		 * record. {@link dns_lookup} still matches any answer.
		 *
		 * @param name DNS name to ask the gateway for
		 * @return dotted quad, or ""
		 */
		public virtual string dns_address(string name)
		{
			if (name == "") {
				return "";
			}
			var gateway = this.gateway();
			if (gateway == "") {
				GLib.warning("no default gateway");
				return "";
			}
			var res = new Ldns.Resolver() {
				retrans = 2,
				retry = 1
			};
			var ns = Ldns.Rdf.from_str(Ldns.RDF_TYPE_A, gateway);
			if (ns == null) {
				return "";
			}
			if (res.push_nameserver(ns) != Ldns.STATUS_OK) {
				return "";
			}
			var qname = Ldns.Rdf.from_str(Ldns.RDF_TYPE_DNAME, name);
			if (qname == null) {
				return "";
			}
			var pkt = res.query(
				qname,
				Ldns.RR_TYPE_A,
				Ldns.RR_CLASS_IN,
				Ldns.RD);
			if (pkt == null) {
				return "";
			}
			var answers = pkt.by_type(Ldns.RR_TYPE_A, Ldns.SECTION_ANSWER);
			if (answers == null || answers.count() < 1) {
				return "";
			}
			unowned Ldns.Rdf? got = answers.rr(0).a_address();
			if (got == null) {
				return "";
			}
			unowned uint8* raw = got.data();
			var o0 = (int) raw[0];
			var o1 = (int) raw[1];
			var o2 = (int) raw[2];
			var o3 = (int) raw[3];
			return @"$(o0).$(o1).$(o2).$(o3)";
		}
```

##### `shared/android/Net/Route.vala`

###### Add — `dns_address` before `dns_lookup`

```vala
		/**
		 * @param name DNS name
		 * @return ""
		 */
		public virtual string dns_address(string name)
		{
			return "";
		}
```

##### `server/tests/offering-registration.vala`

###### Add — `dns_address` on `FixedRoute`, after `dns_lookup`

```vala
		public override string dns_address(string name)
		{
			return "";
		}
```

#### Phase 2 — `Offering.is_bulk`

- Why: a TCP accept means the desk is open. It does not say bulk or PIN. `0000` on a PIN desk is a rejected enroll.
- Where: registration RPC, the unknown-certificate allow list, `docs/rpc-commands.md`, and the offering registration test.
- Depends on: none. Can land with phase 1.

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
				"has_argusrm_dns", "",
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
				"is_bulk", "",
				"accept", "ai",
				"reject", "ai"
			);
```

###### Add — `is_bulk` after `has_argusrm_dns`

```vala
		/**
		 * Whether the open registration desk is bulk.
		 *
		 * The registration socket is up only while a desk
		 * is open. True when that desk is bulk. False when
		 * it is the PIN desk. This does not enroll and does
		 * not broadcast ''event.pair''.
		 *
		 * @param request registration RPC
		 */
		public void is_bulk(OLLMrpc.Request request)
		{
			var rpc = request.connection as Net.SslConnection;
			if (rpc == null) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST(
						"socket registration only")
				});
				return;
			}
			var listen = rpc.get_data<Net.SslListen>("argus-listen");
			if (listen == null || !listen.registration) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST(
						"socket registration only")
				});
				return;
			}
			var bulk = this.network.pending && !this.network.polling;
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", bulk)
			});
		}
```

##### `server/Net/SslConnection.vala`

###### Remove — the unknown-certificate allow list

```vala
			if (request.method == "Offering.enroll" ||
				request.method == "Offering.status" ||
				request.method == "Offering.ping") {
				return true;
			}
```

###### Replace with — the unknown-certificate allow list

```vala
			if (request.method == "Offering.enroll" ||
				request.method == "Offering.status" ||
				request.method == "Offering.ping" ||
				request.method == "Offering.is_bulk") {
				return true;
			}
```

##### `shared/Register.vala`

###### Add — `is_bulk` after `adopt_probed_server`

```vala
		/**
		 * Whether bulk registration is open on this host.
		 *
		 * Opens TLS and calls ''Offering.is_bulk''. Does not
		 * enroll. Does not keep the client.
		 *
		 * @param host registration address
		 * @param port registration port
		 * @return 1 when bulk is open, 0 when the PIN desk
		 *   is open, -1 when the call failed
		 */
		public int is_bulk(string host, uint16 port)
		{
			var connection = new OLLMrpc.Transport.TlsClient(host, port) {
				accept_any = true,
				timeout = 5
			};
			try {
				var response = connection.call(new OLLMrpc.Request() {
					method = "Offering.is_bulk"
				});
				if (response.error != null) {
					GLib.warning("%s", response.error.message);
					return -1;
				}
				if (response.retval.get_boolean()) {
					return 1;
				}
				return 0;
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return -1;
			}
		}
```

##### `docs/rpc-commands.md`

###### Add — after the `Offering.has_argusrm_dns` section

```markdown
### `Offering.is_bulk`

- Socket: the registration socket.
- Direction: agent calls the server.
- Arguments: none.
- Reply `retval` `b`: true when bulk registration is open (`pending` and not `polling`). False when the PIN desk is open. The desk is unchanged. This does not enroll and does not broadcast `event.pair`.
- A connection that is not the registration socket is `socket registration only`.
- The method is `server/Offering/Rpc.vala`. The Windows agent calls it from `shared/Register.vala` after a TCP connect to `argusrm-server.lan` succeeds.
```

##### `server/tests/offering-registration.vala`

###### Add — `desk_tls` after `enroll_tls`

```vala
		static OLLMrpc.Response? desk_tls(uint16 reg_port)
		{
			try {
				return registration_tls_call(reg_port,
					new OLLMrpc.Request() {
						method = "Offering.is_bulk"
					});
			} catch (GLib.Error e) {
				GLib.warning("is_bulk tls: %s", e.message);
				return null;
			}
		}
```

###### Add — after `pin = yield open_pin(client, false)` in `run`

```vala
			var pin_desk = desk_tls(reg_port);
			note(pin_desk != null && pin_desk.error == null &&
				pin_desk.retval.get_boolean() == false,
				"is_bulk is false while the pin window is open");
```

###### Add — after `yield open_pin(client, true)` and the "bulk open not polling yet" note

```vala
			var bulk_desk = desk_tls(reg_port);
			note(bulk_desk != null && bulk_desk.error == null &&
				bulk_desk.retval.get_boolean(),
				"is_bulk is true while bulk registration is open");
```

#### Phase 3 — Windows tray uses the name, then the port

- Why: once the gateway has the name, the broadcast is only a way to learn an address the name already gave, and to learn when the port is up.
- Where: `agent/windows/TrayServer.vala`, the tray window line, `docs/windows-registration.md`. Then the version bump and installer.
- Depends on: phase 1 and phase 2.

##### `agent/windows/TrayServer.vala`

###### Add — fields next to `lan_warned`

```vala
		private uint lan_timer = 0;
		private string lan_address = "";
		private bool lan_direct = false;
		private bool lan_busy = false;
```

###### Add — `begin_discovery` after `lan_matches`

```vala
		/**
		 * Start the twenty-second LAN check.
		 *
		 * {@link lan_round} browses only when
		 * ''argusrm-server.lan'' does not resolve.
		 */
		private void begin_discovery()
		{
			if (this.lan_timer != 0) {
				GLib.Source.remove(this.lan_timer);
				this.lan_timer = 0;
			}
			this.lan_timer = GLib.Timeout.add_seconds(20, this.lan_round);
			this.lan_round();
		}

		/**
		 * Stop browse and the LAN timer.
		 */
		private void stop_discovery()
		{
			this.lan_busy = false;
			if (this.lan_timer != 0) {
				GLib.Source.remove(this.lan_timer);
				this.lan_timer = 0;
			}
			if (this.browse_poll_id != 0) {
				GLib.Source.remove(this.browse_poll_id);
				this.browse_poll_id = 0;
			}
			this.application.browse.stop();
		}
```

###### Add — `lan_round` after `stop_discovery`

```vala
		private bool lan_round()
		{
			if (this.registration.status == Argus.Shared.Register.Status.REGISTERED) {
				return false;
			}
			if (this.registration.status == Argus.Shared.Register.Status.BULK_PENDING) {
				return true;
			}
			var now = GLib.get_monotonic_time();
			if (this.lan_address == "" ||
				now - this.lan_checked >= 30 * 1000 * 1000) {
				this.lan_checked = now;
				var route = new Argus.Shared.Net.Route();
				this.lan_address = route.dns_address("argusrm-server.lan");
			}
			if (this.lan_address == "") {
				this.lan_direct = false;
				if (this.browse_poll_id == 0) {
					this.application.browse.start();
					this.browse_poll_id = GLib.Timeout.add(500, this.browse_poll);
				}
				this.application.state_changed();
				return true;
			}
			this.lan_direct = true;
			if (this.browse_poll_id != 0) {
				GLib.Source.remove(this.browse_poll_id);
				this.browse_poll_id = 0;
			}
			this.application.browse.stop();
			this.application.state_changed();
			if (this.lan_busy) {
				return true;
			}
			if (this.registration.phase != Argus.Shared.Register.Phase.IDLE &&
				this.registration.phase != Argus.Shared.Register.Phase.BROWSING &&
				this.registration.phase != Argus.Shared.Register.Phase.AWAITING_PIN &&
				this.registration.phase != Argus.Shared.Register.Phase.FAILED) {
				return true;
			}
			this.lan_busy = true;
			var host = this.lan_address;
			var port = (uint16) Argus.REGISTER_PORT;
			var client = new GLib.SocketClient() {
				timeout = 5
			};
			client.connect_to_host_async.begin(host, port, null, (obj, res) => {
				this.on_lan_connect(host, port, client, res);
			});
			return true;
		}

		private void on_lan_connect(
			string host, uint16 port, GLib.SocketClient client, GLib.AsyncResult res)
		{
			this.lan_busy = false;
			if (this.lan_address != host) {
				return;
			}
			if (this.registration.status == Argus.Shared.Register.Status.REGISTERED ||
				this.registration.status == Argus.Shared.Register.Status.BULK_PENDING) {
				return;
			}
			var opened = false;
			try {
				var conn = client.connect_to_host_async.end(res);
				opened = conn != null;
				if (conn != null) {
					try {
						conn.close();
					} catch (GLib.Error close_error) {
						GLib.warning("%s", close_error.message);
					}
				}
			} catch (GLib.Error e) {
				opened = false;
			}
			if (!opened) {
				if (this.registration.phase == Argus.Shared.Register.Phase.AWAITING_PIN ||
					this.registration.phase == Argus.Shared.Register.Phase.FAILED) {
					this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
					this.registration.status = Argus.Shared.Register.Status.LISTENING;
					this.application.state_changed();
				}
				return;
			}
			if (this.registration.phase == Argus.Shared.Register.Phase.FAILED) {
				return;
			}
			var mode = this.registration.is_bulk(host, port);
			if (mode < 0) {
				return;
			}
			if (mode == 0) {
				if (this.registration.status == Argus.Shared.Register.Status.NEED_PIN &&
					this.registration.host == host &&
					this.registration.port == port) {
					return;
				}
				this.registration.hostport = host + ":" + port.to_string();
				this.registration.phase = Argus.Shared.Register.Phase.AWAITING_PIN;
				this.registration.status = Argus.Shared.Register.Status.NEED_PIN;
				this.application.state_changed();
				return;
			}
			if (this.registration.phase != Argus.Shared.Register.Phase.IDLE &&
				this.registration.phase != Argus.Shared.Register.Phase.BROWSING) {
				return;
			}
			this.finish_bulk(host, port);
		}
```

###### Remove — the bulk hit in `browse_poll`, from `this.registration.batch = true` through the poll's `return true`

```vala
			this.registration.batch = true;
			GLib.Timeout.add(0, () => {
				if (this.registration.status == Argus.Shared.Register.Status.BULK_PENDING) {
					this.application.state_changed();
				}
				return false;
			});
			var code = this.registration.try_connection(host, port, "0000");
			var signed = GLib.Path.build_filename(this.application.data_dir, "client.pem");
			if (code != 0 &&
				this.registration.detail == "This machine is already registered." &&
				GLib.FileUtils.test(signed, GLib.FileTest.EXISTS)) {
				if (this.browse_poll_id != 0) {
					GLib.Source.remove(this.browse_poll_id);
					this.browse_poll_id = 0;
				}
				this.registration.phase = Argus.Shared.Register.Phase.SUCCEEDED;
				this.registration.status = Argus.Shared.Register.Status.REGISTERED;
				this.application.state_changed();
				GLib.Idle.add(() => {
					this.application.attach_connection();
					return false;
				});
				return true;
			}
			GLib.Idle.add(() => {
				if (this.registration.detail == "number rejected") {
					this.registration.adopt_probed_server(host, port);
					this.registration.phase = Argus.Shared.Register.Phase.AWAITING_PIN;
					this.registration.status = Argus.Shared.Register.Status.NEED_PIN;
					this.application.state_changed();
					return false;
				}
				if (this.registration.detail == "The server rejected this machine. Ask the server to restart registration if it should be let in.") {
					this.application.state_changed();
					return false;
				}
				if (this.registration.detail == "Registration failed") {
					this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
					this.registration.status = Argus.Shared.Register.Status.LISTENING;
					this.application.state_changed();
					return false;
				}
				if (code != 0) {
					this.registration.phase = Argus.Shared.Register.Phase.FAILED;
					this.registration.status = Argus.Shared.Register.Status.LISTENING;
					this.application.state_changed();
					return false;
				}
				var row = new Argus.Agent.SQT.Server() {
					data_dir = this.application.data_dir,
				};
				if (!this.registration.save(row)) {
					return false;
				}
				if (this.browse_poll_id != 0) {
					GLib.Source.remove(this.browse_poll_id);
					this.browse_poll_id = 0;
				}
				this.registration.phase = Argus.Shared.Register.Phase.SUCCEEDED;
				this.registration.status = Argus.Shared.Register.Status.REGISTERED;
				this.application.state_changed();
				this.application.attach_connection();
				return false;
			});
			return true;
```

###### Replace with — the bulk hit calls `finish_bulk`

```vala
			this.finish_bulk(host, port);
			return true;
```

###### Add — `finish_bulk` after `on_lan_connect`

Same enroll as the removed bulk hit. Both success paths call `stop_discovery`.

```vala
		private void finish_bulk(string host, uint16 port)
		{
			this.registration.batch = true;
			GLib.Timeout.add(0, () => {
				if (this.registration.status == Argus.Shared.Register.Status.BULK_PENDING) {
					this.application.state_changed();
				}
				return false;
			});
			var code = this.registration.try_connection(host, port, "0000");
			var signed = GLib.Path.build_filename(this.application.data_dir, "client.pem");
			if (code != 0 &&
				this.registration.detail == "This machine is already registered." &&
				GLib.FileUtils.test(signed, GLib.FileTest.EXISTS)) {
				this.stop_discovery();
				this.registration.phase = Argus.Shared.Register.Phase.SUCCEEDED;
				this.registration.status = Argus.Shared.Register.Status.REGISTERED;
				this.application.state_changed();
				GLib.Idle.add(() => {
					this.application.attach_connection();
					return false;
				});
				return;
			}
			GLib.Idle.add(() => {
				if (this.registration.detail == "number rejected") {
					this.registration.adopt_probed_server(host, port);
					this.registration.phase = Argus.Shared.Register.Phase.AWAITING_PIN;
					this.registration.status = Argus.Shared.Register.Status.NEED_PIN;
					this.application.state_changed();
					return false;
				}
				if (this.registration.detail == "The server rejected this machine. Ask the server to restart registration if it should be let in.") {
					this.application.state_changed();
					return false;
				}
				if (this.registration.detail == "Registration failed") {
					this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
					this.registration.status = Argus.Shared.Register.Status.LISTENING;
					this.application.state_changed();
					return false;
				}
				if (code != 0) {
					this.registration.phase = Argus.Shared.Register.Phase.FAILED;
					this.registration.status = Argus.Shared.Register.Status.LISTENING;
					this.application.state_changed();
					return false;
				}
				var row = new Argus.Agent.SQT.Server() {
					data_dir = this.application.data_dir,
				};
				if (!this.registration.save(row)) {
					return false;
				}
				this.stop_discovery();
				this.registration.phase = Argus.Shared.Register.Phase.SUCCEEDED;
				this.registration.status = Argus.Shared.Register.Status.REGISTERED;
				this.application.state_changed();
				this.application.attach_connection();
				return false;
			});
		}
```

###### Remove — browse start in `start` when the machine is not known

```vala
			if (!known) {
				this.browse_poll_id = GLib.Timeout.add(500, this.browse_poll);
				this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
				this.registration.status = Argus.Shared.Register.Status.LISTENING;
				this.application.state_changed();
			} else {
```

###### Replace with — `begin_discovery` when the machine is not known

```vala
			if (!known) {
				this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
				this.registration.status = Argus.Shared.Register.Status.LISTENING;
				this.begin_discovery();
				this.application.state_changed();
			} else {
```

###### Remove — browse start at the end of `reset_registration`

```vala
			if (this.browse_poll_id == 0) {
				this.browse_poll_id = GLib.Timeout.add(500, this.browse_poll);
			}
```

###### Replace with — `begin_discovery` at the end of `reset_registration`

```vala
			this.begin_discovery();
```

###### Remove — the `LISTENING` tip

```vala
				case Argus.Shared.Register.Status.LISTENING:
					return "Not registered — listening for server broadcast";
```

###### Replace with — the `LISTENING` tip

```vala
				case Argus.Shared.Register.Status.LISTENING:
					if (this.lan_direct) {
						return "Not registered — checking the management server";
					}
					return "Not registered — listening for server broadcast";
```

###### Remove — the tunnel bit in `status` and in the `state_changed` handler

Both sites are this block. Apply the replace to each.

```vala
			if (this.service.tunnel != null) {
				flags |= 256;
			}
```

###### Replace with — the tunnel bit and the direct-LAN bit

`512` is the direct-LAN bit. The tray reads it for the listening line.

```vala
			if (this.service.tunnel != null) {
				flags |= 256;
			}
			if (this.lan_direct) {
				flags |= 512;
			}
```

##### `agent/windows/tray/Tray.vala`

###### Add — field next to `register_status`

```vala
		private bool lan_direct = false;
```

###### Remove — the tunnel bit in `apply_service_status`

```vala
			this.remote_active = (flags & 256) != 0;
			this.tip_text = resp.msg;
```

###### Replace with — the tunnel bit and the direct-LAN bit in `apply_service_status`

```vala
			this.remote_active = (flags & 256) != 0;
			this.lan_direct = (flags & 512) != 0;
			this.tip_text = resp.msg;
```

###### Remove — the tunnel bit in the `agent.status` handler

```vala
			this.remote_active = (flags & 256) != 0;
			this.tip_text = notif.args.get(1).get_string();
```

###### Replace with — the tunnel bit and the direct-LAN bit in the `agent.status` handler

```vala
			this.remote_active = (flags & 256) != 0;
			this.lan_direct = (flags & 512) != 0;
			this.tip_text = notif.args.get(1).get_string();
```

###### Add — `note_listen_line` after `sync_open_window`

```vala
		/**
		 * Set the listening line from the direct-LAN bit.
		 */
		private void note_listen_line()
		{
			if (this.registration == null) {
				return;
			}
			this.registration.listen_line = "Listening for server broadcast";
			if (this.lan_direct) {
				this.registration.listen_line =
					"Checking the management server";
			}
		}
```

###### Add — `note_listen_line` at the start of `sync_open_window`, after the null window return

```vala
			this.note_listen_line();
```

That call sits immediately after:

```vala
			if (this.dialog != Dialog.REGISTRATION || this.registration == null) {
				return;
			}
```

###### Add — `note_listen_line` after the registration window is constructed

Immediately after `this.registration.listen_heading = "Not registered";` in the click handler that constructs `RegisterWindow`.

```vala
				this.note_listen_line();
```

##### `shared/RegisterWindow.vala`

###### Add — property next to `listen_heading`

```vala
		/**
		 * Line under the heading while the Windows window is listening.
		 */
		public string listen_line {
			get; set; default = "Listening for server broadcast";
		}
```

###### Remove — the listening label assignment in `show_add`

```vala
				this.listen_label.label = "Listening for server broadcast";
```

###### Replace with — the listening label assignment in `show_add`

```vala
				this.listen_label.label = this.listen_line;
```

The approval and rejected assignments below that line still replace it.

##### `docs/windows-registration.md`

###### Add — at the end of **2.3**

```markdown
When `argusrm-server.lan` on this machine's default gateway has an A record, the service does not listen for a broadcast. Every twenty seconds it tries the registration port on that address. While the port is closed, the hover text is **Not registered — checking the management server**. A PIN desk opens the PIN window. A bulk desk enrolls as in **2.6**. When the name is missing, the broadcast check in this section is what runs.
```

###### Add — after the first paragraph of **3. Listening window**

```markdown
When the service is checking `argusrm-server.lan` instead of the broadcast, the line under **Not registered** is **Checking the management server**. **Manual connect** stays.
```

##### Version and installer

- Bump the first version in `CHANGELOG.md` and the same version in `meson.build`.
- Changelog bullet: Windows checks `argusrm-server.lan` on the default gateway and, when that name resolves, probes the registration port instead of listening for a broadcast.
- Reconfigure, rebuild, and run `scripts/ci/snappr-win-build-installer.sh`. The installer is copied into this repo's `dist-windows/`.

### LLM

- ℹ️ The LAN check today is `TrayServer.lan_matches` after a bulk broadcast. This report inverts that: resolve the name first, and browse only when it is missing.
- ℹ️ `Register.probe` and `TunnelScan.connect` are the port check. Both close the TCP connection and do not enroll. The registration listener is started in `Network.update_listener` from `Offering.open` and stopped on close, so a refused connect means the desk is not open.
- ℹ️ `dns_lookup` stays match-any. `dns_address` returns the first A record only. A name with several addresses is probed at the first one.
- ℹ️ `Offering.is_bulk` is the bulk-versus-PIN bit the TXT flag `is-bulk` carries today. It is allowed for an unknown certificate, same as `enroll`, `status`, and `ping`.
- ℹ️ `is_bulk` on `Register` uses a local `TlsClient` and does not assign `Register.connection`.
- ℹ️ Flag bit `512` is free. Bits in use are 1 connected, 2 server newer, status shifted by 2, 128 reconnect, 256 tunnel.
- ℹ️ `adopt_probed_server` still says "Found on the VPN" when the tray opens the PIN step with a host. That sentence is already what a broadcast PIN does once `attempt_host` is set. This report does not change it.
- ℹ️ Linux `shared/Register.vala` `on_mdns_poll` still stops on a bulk browse and does not send `0000`. Android is the same file.
- ℹ️ Phase 3 is a Windows agent change, so the version bump and `scripts/ci/snappr-win-build-installer.sh` run when that phase is applied.
- ℹ️ `docs/rpc-commands.md`
- ℹ️ `docs/windows-registration.md`
- ℹ️ `agent/windows/TrayServer.vala`
- ℹ️ `agent/windows/tray/Tray.vala`
- ℹ️ `shared/Register.vala`
- ℹ️ `shared/RegisterWindow.vala`
- ℹ️ `shared/linux/Net/Route.vala`
- ℹ️ `shared/windows/Net/Route.vala`
- ℹ️ `shared/android/Net/Route.vala`
- ℹ️ `server/Offering/Rpc.vala`
- ℹ️ `server/Net/SslConnection.vala`
