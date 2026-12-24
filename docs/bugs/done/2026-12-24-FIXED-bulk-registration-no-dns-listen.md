# Bulk registration hangs when the gateway has no argusrm-server.lan

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 A 0.1.159 server is running on a public machine. The desktop controller is connected to it. Every time bulk registration is started, `Offering.has_argusrm_dns` times out and the controller reports that the server connection dropped.
- 🔷 Connect. There are no DNS records for that name to look up on this one, so the failure has to be handled and registration should carry on.
- 🔷 If there are no DNS records, bulk registration should not start the mDNS broadcast. It should still listen.
- 🔷 This only affects bulk registration. A single registration using a PIN still uses mDNS.
- 🔷 This is not a material design change. This is the design that was originally intended.
- 🔷 Remove the C timeout wrapper. Set the ldns socket timeout from Vala.

### Success scenario

- **Bulk registration** on a server whose gateway has no `argusrm-server.lan` record returns from `Offering.has_argusrm_dns` before the controller call timeout.
- That reply is false. The controller shows the blind-registration warning and still calls `Offering.open`.
- Bulk open binds the registration socket and leaves it listening.
- Bulk open does not start the mDNS broadcast when that name is missing or points somewhere else.
- A machine can still enroll on the registration port while bulk registration is open.
- PIN registration still publishes mDNS.
- When the gateway name is one of the addresses bulk registration would publish, bulk open still broadcasts.

### Current behavior

- What you said
  - Bulk registration on the public 0.1.159 server times out on `Offering.has_argusrm_dns`.
  - That host has no `argusrm-server.lan` record. The lookup failure should be handled and registration should carry on.
  - Missing DNS must not start the bulk mDNS broadcast. The registration socket should still listen.
  - PIN registration still uses mDNS.
- Outcome
  - The controller logs `Offering.has_argusrm_dns id=15: call timed out` and `The server connection dropped`.
  - The server receives `Offering.has_argusrm_dns` and does not reply before the controller gives up.
  - Bulk registration does not open.

### Codebase observed behavior

- [`controller/tab/Register/Current.vala`](../../../controller/tab/Register/Current.vala) `on_bulk_registration_clicked` yields `Offering.has_argusrm_dns`. A thrown call shows **The server connection dropped** and returns. A false reply shows the blind-registration warning, then yields `Offering.open` with pending true.
- [`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) sets `call_timeout_seconds = 5`.
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) `has_argusrm_dns` calls `Route.dns_lookup("argusrm-server.lan", addr)` once for each [`broadcast_addresses()`](../../../server/Offering/Network.vala) entry, and replies only after that loop.
- `open` with pending true calls `update_bulk(DeskState.OPEN)` and does not look up the name.
- [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) `update_bulk` `OPEN` binds the registration socket, then always calls `pair_publish.start`. `update_pin` `OPEN` also publishes mDNS.
- [`shared/linux/Net/Route.vala`](../../../shared/linux/Net/Route.vala) `dns_lookup` asks the default gateway through ldns. The resolver sets `retrans = 2` and `retry = 1`. ldns `retry` is the number of tries. The socket timeout stays at the ldns default of 5 seconds. [`shared/windows/Net/Route.vala`](../../../shared/windows/Net/Route.vala) uses the same resolver settings.
- A Vala setter for `ldns_resolver_set_timeout` passes `struct timeval` by pointer. The C function takes that struct by value.

### Debugging

#### Current debug output

- Controller, desktop, bulk registration on the public server
```
12:01:59.363339: G_LOG_LEVEL_DEBUG :  : TlsSession.vala:255: id=15 method=Offering.has_argusrm_dns
12:02:04.367947: G_LOG_LEVEL_WARNING :  : TlsSession.vala:286: Socket I/O timed out
12:02:04.367993: G_LOG_LEVEL_CRITICAL :  : Session.vala:341: RPC failed Offering.has_argusrm_dns
12:02:04.368192: G_LOG_LEVEL_WARNING :  : Session.vala:514: Offering.has_argusrm_dns id=15: call timed out
```

- Server, same click
```
12:01:59.548835: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=15 method=Offering.has_argusrm_dns conn=0x5591b62c0e80
12:02:14.564886: G_LOG_LEVEL_WARNING : Connection.vala:407: Unexpected early end-of-stream
```

- `sgdb1` (`argusrm-server` 0.1.159-1), SSH after the report
```
default via 139.162.44.1 dev eth0 onlink
eth0 139.162.44.215/24
br-lxc 192.168.252.1/24
lxcbr0 10.0.3.1/24
```
```
;; communications error to 139.162.44.1#53: timed out
;; no servers could be reached
```
```
lookup_sec 5.007 pkt False
```
- One ldns query to that gateway, with the same `retrans = 2` and `retry = 1` as `Route.dns_lookup`, takes 5.007 seconds and returns no packet. Three published addresses make `has_argusrm_dns` hold the reply for about 15 seconds. That matches the server gap from `recv id=15` to `Unexpected early end-of-stream`.

- Office desktop, `build/server/argusrm-dns-lookup`
```
gateway 192.168.88.1
dns_lookup(argusrm-server.lan, 192.168.88.132) true
elapsed 0.01 sec
```

#### Debug code added (remove when complete)

None.

### Proposed fix

- `Route.dns_lookup` sets a 1 second ldns socket timeout through `Ldns.Resolver.set_timeout`. `Ldns.TimeVal` is a `[SimpleType]` so Vala passes `struct timeval` by value. A silent gateway then returns false inside the controller's 5 second call timeout.
- The same name and gateway reuse the last answer list for one second, so `has_argusrm_dns` does not wait once per published address.
- Bulk `Offering.open` still binds the registration socket. It starts mDNS only when `argusrm-server.lan` is one of the addresses bulk registration would publish.
- PIN `update_pin` is unchanged and still publishes mDNS.
- The controller warning and the later `Offering.open` stay as they are.

#### ✔️ Phase 1 — `Route.dns_lookup` returns a miss without holding the RPC

- Why: a gateway that does not answer DNS currently holds `has_argusrm_dns` for 5 seconds per published address.
- Where: `shared/vapi/ldns.vapi`, Linux and Windows `dns_lookup`.
- Depends on: none.

##### `shared/vapi/ldns.vapi` — `TimeVal` and `set_timeout`

###### Keep

```vala
	[CCode (cname = "LDNS_SECTION_ANSWER")]
	public const int SECTION_ANSWER;

	[Compact]
	[CCode (cname = "ldns_resolver", free_function = "ldns_resolver_deep_free")]
	public class Resolver {
```

###### Add — by-value `struct timeval`

**Where:** After `SECTION_ANSWER`, before `Resolver`.

```vala
	[SimpleType]
	[CCode (cname = "struct timeval", cheader_filename = "ldns/ldns.h", has_type_id = false)]
	public struct TimeVal {
		public time_t tv_sec;
		public long tv_usec;
	}
```

###### Keep

```vala
		public uint8 retry {
			[CCode (cname = "ldns_resolver_set_retry")]
			set;
		}
		[CCode (cname = "ldns_resolver_query")]
		public Pkt? query(Rdf name, int type, int klass, uint16 flags);
```

###### Add — `set_timeout` on `Resolver`

**Where:** After the `retry` setter, before `query`.

```vala
		[CCode (cname = "ldns_resolver_set_timeout")]
		public void set_timeout(TimeVal timeout);
```

##### `shared/vapi/ldns.vapi` — `rdf2str`

###### Keep

```vala
		[CCode (cname = "ldns_rdf_compare")]
		public static int compare(Rdf a, Rdf b);
	}
```

###### Add — `rdf2str` on `Rdf`

**Where:** Inside `Rdf`, after `compare`, before the class close.

```vala
		[CCode (cname = "ldns_rdf2str")]
		public static string? rdf2str(Rdf rdf);
```

##### `shared/linux/Net/Route.vala` — last answer cache fields

###### Keep

```vala
	public class Route : GLib.Object
	{
		/**
		 * @param host destination hostname or IP
		 * @return false when there is no routable path
		 */
		public static bool can_route_to(string host)
```

###### Add — last answer cache fields

**Where:** After the class opening, before `can_route_to`.

```vala
		private string dns_name = "";
		private string dns_gateway = "";
		private string[] dns_answers = {};
		private int64 dns_when = 0;
```

##### `shared/linux/Net/Route.vala` — `dns_lookup` docblock

###### Keep

```vala
		 * DNS lookup of ''name'' on the default gateway.
		 *
		 * Asks that gateway, through ldns, for an A record.
		 * True when one answer is ''address''. The caller
```

###### Remove

```vala
		 * passes both strings.
```

###### Replace with — miss and one-second reuse

```vala
		 * passes both strings. A gateway that does not
		 * answer returns false. The same name on the same
		 * gateway reuses that answer list for one second.
```

###### Keep

```vala
		 *
		 * @param name DNS name to ask the gateway for
		 * @param address IPv4 that record must be
		 * @return true when one answer equals ''address''
		 */
```

##### `shared/linux/Net/Route.vala` — `dns_lookup` query

###### Keep

```vala
		public virtual bool dns_lookup(string name, string address)
		{
			if (name == "" || address == "") {
				return false;
			}
			var gateway = this.gateway();
			if (gateway == "") {
				GLib.warning("no default gateway");
				return false;
			}
```

###### Remove

```vala
			var res = new Ldns.Resolver() {
				retrans = 2,
				retry = 1
			};
			var ns = Ldns.Rdf.from_str(Ldns.RDF_TYPE_A, gateway);
			if (ns == null) {
				return false;
			}
			if (res.push_nameserver(ns) != Ldns.STATUS_OK) {
				return false;
			}
			var qname = Ldns.Rdf.from_str(Ldns.RDF_TYPE_DNAME, name);
			if (qname == null) {
				return false;
			}
			var pkt = res.query(
				qname,
				Ldns.RR_TYPE_A,
				Ldns.RR_CLASS_IN,
				Ldns.RD);
			if (pkt == null) {
				return false;
			}
			var answers = pkt.by_type(Ldns.RR_TYPE_A, Ldns.SECTION_ANSWER);
			if (answers == null) {
				return false;
			}
			var want = Ldns.Rdf.from_str(Ldns.RDF_TYPE_A, address);
			if (want == null) {
				return false;
			}
			size_t i = 0;
			while (i < answers.count()) {
				unowned Ldns.Rdf? got = answers.rr(i).a_address();
				if (got != null && Ldns.Rdf.compare(got, want) == 0) {
					return true;
				}
				i++;
			}
```

###### Replace with — 1 second timeout, one-second reuse, miss on no packet

```vala
			var now = GLib.get_monotonic_time();
			if (name == this.dns_name && gateway == this.dns_gateway &&
				now - this.dns_when < 1000000) {
				foreach (var got in this.dns_answers) {
					if (got == address) {
						return true;
					}
				}
				return false;
			}
			this.dns_name = name;
			this.dns_gateway = gateway;
			this.dns_answers = {};
			this.dns_when = now;
			var res = new Ldns.Resolver() {
				retrans = 2,
				retry = 1
			};
			var timeout = Ldns.TimeVal() {
				tv_sec = 1
			};
			res.set_timeout(timeout);
			var ns = Ldns.Rdf.from_str(Ldns.RDF_TYPE_A, gateway);
			if (ns == null) {
				return false;
			}
			if (res.push_nameserver(ns) != Ldns.STATUS_OK) {
				return false;
			}
			var qname = Ldns.Rdf.from_str(Ldns.RDF_TYPE_DNAME, name);
			if (qname == null) {
				return false;
			}
			var pkt = res.query(qname, Ldns.RR_TYPE_A, Ldns.RR_CLASS_IN, Ldns.RD);
			if (pkt == null) {
				return false;
			}
			var answers = pkt.by_type(Ldns.RR_TYPE_A, Ldns.SECTION_ANSWER);
			if (answers == null) {
				return false;
			}
			size_t i = 0;
			while (i < answers.count()) {
				unowned Ldns.Rdf? got = answers.rr(i).a_address();
				i++;
				if (got == null) {
					continue;
				}
				var text = Ldns.Rdf.rdf2str(got);
				if (text == null || text == "") {
					continue;
				}
				this.dns_answers += text;
			}
			foreach (var got in this.dns_answers) {
				if (got == address) {
					return true;
				}
			}
```

###### Keep

```vala
			return false;
		}
```

##### `shared/windows/Net/Route.vala` — last answer cache fields

###### Keep

```vala
	public class Route : Object {
		/**
		 * @param host destination hostname or IP
		 * @return true
		 */
		public static bool can_route_to(string host)
```

###### Add — last answer cache fields

**Where:** After the class opening, before `can_route_to`.

```vala
		private string dns_name = "";
		private string dns_gateway = "";
		private string[] dns_answers = {};
		private int64 dns_when = 0;
```

##### `shared/windows/Net/Route.vala` — `dns_lookup` docblock

###### Keep

```vala
		 * DNS lookup of ''name'' on the default gateway.
		 *
		 * Asks that gateway, through ldns, for an A record.
		 * True when one answer is ''address''. The caller
```

###### Remove

```vala
		 * passes both strings.
```

###### Replace with — miss and one-second reuse

```vala
		 * passes both strings. A gateway that does not
		 * answer returns false. The same name on the same
		 * gateway reuses that answer list for one second.
```

###### Keep

```vala
		 *
		 * @param name DNS name to ask the gateway for
		 * @param address IPv4 that record must be
		 * @return true when one answer equals ''address''
		 */
```

##### `shared/windows/Net/Route.vala` — `dns_lookup` query

###### Keep

```vala
		public virtual bool dns_lookup(string name, string address)
		{
			if (name == "" || address == "") {
				return false;
			}
			var gateway = this.gateway();
			if (gateway == "") {
				GLib.warning("no default gateway");
				return false;
			}
```

###### Remove

```vala
			var res = new Ldns.Resolver() {
				retrans = 2,
				retry = 1
			};
			var ns = Ldns.Rdf.from_str(Ldns.RDF_TYPE_A, gateway);
			if (ns == null) {
				return false;
			}
			if (res.push_nameserver(ns) != Ldns.STATUS_OK) {
				return false;
			}
			var qname = Ldns.Rdf.from_str(Ldns.RDF_TYPE_DNAME, name);
			if (qname == null) {
				return false;
			}
			var pkt = res.query(
				qname,
				Ldns.RR_TYPE_A,
				Ldns.RR_CLASS_IN,
				Ldns.RD);
			if (pkt == null) {
				return false;
			}
			var answers = pkt.by_type(Ldns.RR_TYPE_A, Ldns.SECTION_ANSWER);
			if (answers == null) {
				return false;
			}
			var want = Ldns.Rdf.from_str(Ldns.RDF_TYPE_A, address);
			if (want == null) {
				return false;
			}
			size_t i = 0;
			while (i < answers.count()) {
				unowned Ldns.Rdf? got = answers.rr(i).a_address();
				if (got != null && Ldns.Rdf.compare(got, want) == 0) {
					return true;
				}
				i++;
			}
```

###### Replace with — 1 second timeout, one-second reuse, miss on no packet

```vala
			var now = GLib.get_monotonic_time();
			if (name == this.dns_name && gateway == this.dns_gateway &&
				now - this.dns_when < 1000000) {
				foreach (var got in this.dns_answers) {
					if (got == address) {
						return true;
					}
				}
				return false;
			}
			this.dns_name = name;
			this.dns_gateway = gateway;
			this.dns_answers = {};
			this.dns_when = now;
			var res = new Ldns.Resolver() {
				retrans = 2,
				retry = 1
			};
			var timeout = Ldns.TimeVal() {
				tv_sec = 1
			};
			res.set_timeout(timeout);
			var ns = Ldns.Rdf.from_str(Ldns.RDF_TYPE_A, gateway);
			if (ns == null) {
				return false;
			}
			if (res.push_nameserver(ns) != Ldns.STATUS_OK) {
				return false;
			}
			var qname = Ldns.Rdf.from_str(Ldns.RDF_TYPE_DNAME, name);
			if (qname == null) {
				return false;
			}
			var pkt = res.query(qname, Ldns.RR_TYPE_A, Ldns.RR_CLASS_IN, Ldns.RD);
			if (pkt == null) {
				return false;
			}
			var answers = pkt.by_type(Ldns.RR_TYPE_A, Ldns.SECTION_ANSWER);
			if (answers == null) {
				return false;
			}
			size_t i = 0;
			while (i < answers.count()) {
				unowned Ldns.Rdf? got = answers.rr(i).a_address();
				i++;
				if (got == null) {
					continue;
				}
				var text = Ldns.Rdf.rdf2str(got);
				if (text == null || text == "") {
					continue;
				}
				this.dns_answers += text;
			}
			foreach (var got in this.dns_answers) {
				if (got == address) {
					return true;
				}
			}
```

###### Keep

```vala
			return false;
		}
```

#### ✔️ Phase 2 — bulk open listens and skips mDNS when the name is missing

- Why: bulk registration on a host with no gateway record still has to accept enrolls on the registration port. PIN registration still publishes.
- Where: `Network.update_bulk` `OPEN`, `Rpc.open` pending true, docs, test, changelog.
- Depends on: Phase 1.

##### `server/Offering/Network.vala`

###### Keep

```vala
					if (!this.update_listener(true)) {
						this.pin = "";
						this.accepting = false;
						this.pending = false;
						return false;
					}
```

###### Remove

```vala
					var addrs = this.broadcast_addresses();
					GLib.debug("publishing %s port %d",
						string.joinv(" ", addrs), Argus.REGISTER_PORT);
					this.pair_publish.txt.set("is-bulk", "1");
					this.pair_publish.start(addrs, (uint16) Argus.REGISTER_PORT);
```

###### Keep

```vala
					this.app.firewall_send.begin("Firewall.disable_registration", OLLMrpc.args(""));
					return true;
```

##### `server/Offering/Rpc.vala` — `open` docblock

###### Keep

```vala
		 * Open the registration desk.
		 *
		 * ''pending'' false opens the six-digit PIN window.
```

###### Remove

```vala
		 * ''pending'' true opens bulk registration. Neither
		 * path looks up argusrm-server.lan.
```

###### Replace with — bulk publishes only when the gateway name matches

```vala
		 * ''pending'' true opens bulk registration. Bulk
		 * publishes mDNS only when ''argusrm-server.lan''
		 * on the default gateway is an address this server
		 * would publish. The registration socket still
		 * listens when that name is missing.
```

###### Keep

```vala
		 *
		 * @param request controller RPC
		 * @param pending true for bulk registration
		 */
```

##### `server/Offering/Rpc.vala` — bulk `open`

###### Keep

```vala
				if (!net.update_bulk(DeskState.OPEN)) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INTERNAL_ERROR(
							"registration socket did not bind")
					});
					return;
				}
```

###### Add — publish mDNS only when the gateway name matches

**Where:** After a successful `update_bulk(DeskState.OPEN)`, before `supervising_connection`.

```vala
				var ready = false;
				var addrs = net.broadcast_addresses();
				foreach (var addr in addrs) {
					if (this.route.dns_lookup("argusrm-server.lan", addr)) {
						ready = true;
						break;
					}
				}
				if (ready) {
					GLib.debug("publishing %s port %d",
						string.joinv(" ", addrs), Argus.REGISTER_PORT);
					net.pair_publish.txt.set("is-bulk", "1");
					net.pair_publish.start(addrs, (uint16) Argus.REGISTER_PORT);
				}
```

###### Keep

```vala
				net.supervising_connection = request.connection;
				net.update_bulk(DeskState.ARM);
```

##### `docs/rpc-commands.md` — `Offering.open`

###### Keep

```
- Arguments `b`: `pending` false opens the six-digit PIN window; `pending` true opens the bulk provisional window.
```

###### Remove

```
- Opens the registration socket and publishes that port when not already polling. The app socket stays as it is.
```

###### Replace with — PIN publishes, bulk publishes only on a matching name

```
- Opens the registration socket. PIN open publishes that port. Bulk open publishes that port only when `argusrm-server.lan` on the default gateway is an address this server would publish. The app socket stays as it is.
```

###### Keep

```
- Reply `retval` `as` when `pending` is false: index 0 is the six digits. Index 1 is the public IPv4 address, or empty when that lookup fails. Middle indices, if any, are `interface address` lines from the server broadcast, same as today. The last four strings are always the office-rebroadcast tail: pairing UUID, registration port as decimal text, IPv4 to advertise in the office, then `1` or `0` for whether the initiator should publish that record on its LAN.
```

##### `docs/rpc-commands.md` — `Offering.has_argusrm_dns`

###### Keep

```
- Reply `retval` `b`: true when one published address is that name, false when it is not. A miss is not an error. The registration desk is unchanged.
```

###### Remove

```
- **Bulk registration** calls it from `controller/tab/Register/Current.vala`, then calls `Offering.open` either way. A false reply is a warning that blind registration will not be accepted. `Offering.open` does not look up the name. PIN open does not call this.
```

###### Replace with — bulk `open` looks up the same name

```
- **Bulk registration** calls it from `controller/tab/Register/Current.vala`, then calls `Offering.open` either way. A false reply is a warning that blind registration will not be accepted. Bulk `Offering.open` looks up the same name and skips mDNS when it is missing. PIN open does not call this and still publishes mDNS.
```

###### Keep

```
- A caller that is not a controller is `controller only`.
```

##### `docs/registration-protocol.md`

###### Keep

```
**3.3 Server broadcasts bulk registration**
```

###### Remove

```
The record is the same one as **2.3**, with the kind set to bulk. The registration firewall is then opened.
```

###### Replace with — listen when the name is missing

```
When `argusrm-server.lan` on the default gateway is an address this server would publish, the record is the same one as **2.3**, with the kind set to bulk. When that name is missing, or it points somewhere else, mDNS is not started. The registration socket stays listening. The registration firewall is then opened.
```

###### Keep

```
pair_publish.start(addresses, 819)
```

##### `server/tests/offering-registration.vala`

###### Keep

```vala
			note(bulk_desk.error == null &&
				bulk_desk.retval.get_boolean() == true,
				"is_bulk_open is true while bulk registration is open");
```

###### Add — bulk listen without the gateway name

**Where:** After `is_bulk_open is true while bulk registration is open`, before `enroll_tls` of `provisional-a`.

```vala
			note(registration_tls_handshake(reg_port),
				"bulk open without the gateway name still listens");
```

###### Keep

```vala
			var prov_a = enroll_tls(reg_port, "0000", csr_bulk_a,
				"provisional-a", true);
```

##### `CHANGELOG.md`

###### Keep

```
- A long press on a machine Debian package or a machine Windows program opens Details, then Machines. Holding Remove on a Debian Machines row queues apt remove for that package. Demo Mode hello is this controller version, so that remove is not refused as an old server. The remove task keeps the package name, and that hold no longer kills the controller.
```

###### Add — Fixed bullet under 0.1.160

**Where:** After that long-press bullet, before `## [0.1.159]`.

```
- Bulk registration on a server whose gateway has no `argusrm-server.lan` record no longer stalls `Offering.has_argusrm_dns`. The registration socket still listens. mDNS is published for bulk only when that name matches. PIN registration still publishes mDNS.
```

###### Keep

```
## [0.1.159] - 2026-12-23
```

### LLM

- ℹ️ Public host in this report is `sgdb1`. Default gateway `139.162.44.1` does not answer DNS. System resolvers are Linode addresses, not the gateway. `getent hosts argusrm-server.lan` returned nothing.
- ℹ️ Office gateway `192.168.88.1` answers `argusrm-server.lan` in 0.01 s, which is why this hang did not show on the LAN.
- ℹ️ ldns default `retry` is 3 and default socket timeout is 5 s. One silent query with those defaults took 15.015 s. `retry = 1` is one try, and that try waits on the 5 s socket timeout.
- ℹ️ `ldns_resolver_set_timeout` takes `struct timeval` by value. `Posix.timeval` is not `[SimpleType]`, so Vala emits `ldns_resolver_set_timeout(res, &_tmp2_)`. `Ldns.TimeVal` is `[SimpleType]` and emits `ldns_resolver_set_timeout(res, timeout)`.
- 🚫 Do not add a C wrapper for the ldns socket timeout.
- ℹ️ `PairPublish.server_uuid` stays set after `stop`, and the offering test opens a PIN window first, so the unpublished check is the registration TLS handshake after bulk open with `FixedRoute.answer` false.
- ℹ️ `offering-accept-notify` calls `update_bulk(OPEN)` directly. After Phase 2 that path listens and does not publish. The test enrolls on the registration port.
- 🚫 Do not treat a timed-out `has_argusrm_dns` as a dropped connection on the controller. The lookup has to return false.
- 🚫 Do not skip mDNS on PIN open.
- ✔️ Phase 1 and Phase 2 are in the tree. The C timeout wrapper is gone. `dns_lookup` returns early on a one-second cache hit, then runs the query at method level.
- ✔️ Release prep is 0.1.160. `CHANGELOG.md`, `meson.build`, `debian/changelog`, and the Android metainfo use that version. 0.1.159 is dated 2026-12-23.
- ⏳ `ninja -C build server/argusrm-server server/argus-offering-registration server/argusrm-dns-lookup shared/libargus-shared-server.a` regenerated Meson as 0.1.160 and compiled Vala, then stopped: `ninja: build stopped: Error writing to deps log: Permission denied.` `build/.ninja_deps` is owned by `nobody:nogroup`.
- ✔️ `ArgusAgent-0.1.160-Setup.exe` is in `dist-windows/`. It was not installed on the desktop.
- ⏳ `meson test -C build offering-registration` was not run. The public server still has 0.1.159 installed.
