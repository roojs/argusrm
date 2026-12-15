# Office controller broadcasts registration when the server is off the LAN

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Build a Windows controller.
- 🔷 When `argusrm-server.lan` is outside the local network, for example on the public internet, there is no registration broadcast.
- 🔷 Assume a controller is running in the office. That controller broadcasts the registration mDNS for the server on the office LAN.
- 🔷 Getting the Windows controller up is the libsecret equivalent, which is already another bug.
- 🔷 After that controller exists, propose what it needs to publish that mDNS locally.
- 🔷 Keep this write-up as a bug. Do not add another plan file.
- 🔷 Publishing only when none of the server's published addresses are on the controller's own interfaces is correct.
- 🔷 Only the controller that opens registration rebroadcasts. Other connected controllers do not.
- 🔷 That controller starts rebroadcast when `Offering.open` tells it the server is not on its direct network, for example reachability goes through a gateway.
- 🔷 The open reply carries the pairing UUID and the port. It does not carry `is-bulk`. Bulk versus PIN is decided by which open the initiating controller called.
- 🔷 The office rebroadcast must follow the same gateway trust as blind bulk registration in `2026-12-10-FIXED-bulk-registration-gateway-dns.md`. Agents only trust a bulk address when `argusrm-server.lan` on their gateway matches that address.
- 🔷 Leave the existing **Bulk registration** gateway warning unchanged.
- 🔷 PIN registration may use the same office rebroadcast when the initiating controller is off the server's direct network.
- 🔷 FreeRDP stays out of this report.
- 🔷 Phase 1 is complete. A Windows controller runs in the field.

### Success scenario

- A Windows controller registers to the remote server and still has its certificate after a restart.
- That certificate is not a cleartext file.
- The controller that clicked **Bulk registration** hears the server on TLS but not on the office LAN.
- After `Offering.open` succeeds, only that controller publishes `_rpc._tcp` on the office LAN until bulk registration closes or its connection drops.
- TXT `is-bulk` is `1` on that rebroadcast. TXT `id` on the wire is the same pairing UUID as in the open reply.
- The A record is an address `Route.dns_lookup("argusrm-server.lan", address)` accepts on that controller. That is the same rule Windows agents use on `lan_matches`.
- Other controllers stay connected but do not publish.
- A Windows bulk enroll in the office still joins the pending queue only when the gateway name matches the broadcast address.
- The server still accepts enrollments on its registration port.
- When an initiating controller opens the six-digit PIN window the same way off the direct network, it rebroadcasts with TXT `is-bulk` `0` instead.
- The **Blind registration will not be accepted** dialog on **Bulk registration** is unchanged.

### Current behavior

- What you said
  - A public `argusrm-server.lan` means the office hears no broadcast.
  - An office controller should broadcast the registration mDNS for that server when the operator who opened registration is off the direct network.
  - Only that initiating controller rebroadcasts, not every TLS client.
  - The rebroadcast must match gateway trust from the bulk-registration DNS work.
  - PIN open may rebroadcast the same way.
  - FreeRDP is out. There is no separate controller-installer scope for this report.
- Outcome
  - The office has nothing to browse when the server is not on that LAN.
  - No controller publishes registration mDNS.
  - `Offering.open` does not tell the initiator to rebroadcast or pass the UUID and port.

### Codebase observed behavior

- Phase 1 (Windows controller)
  - [`meson.build`](../../meson.build) always runs `subdir('controller')`, including on Windows.
  - [`controller/windows/Server.vala`](../../controller/windows/Server.vala) loads and stores PEM JSON through DPAPI (`win32/controller-credential.c`).
  - [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) local registration is still `#if LINUX` only. Remote PIN registration is the Windows path.
- Phase 2 (office rebroadcast) — code is in the tree; no lab run yet
- [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) **Bulk registration** yields `Offering.has_argusrm_dns`, may show the blind-registration warning, then yields `Offering.open` with pending true.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `has_argusrm_dns` asks `Route.dns_lookup("argusrm-server.lan", addr)` for each [`broadcast_addresses()`](../../server/Offering/Network.vala) entry.
- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `lan_matches` uses the same `dns_lookup` call before a bulk broadcast enroll.
- [`server/Offering/Network.vala`](../../server/Offering/Network.vala) `update_bulk` and `update_pin` call `pair_publish.start` on the server host only.
- That publish is Avahi in `OLLMchat/libocrpc/Transport/PairPublish.vala`.
- Bulk `Offering.open` with pending true replies `msg` `ok` only. It does not return the pairing UUID, the port, or a rebroadcast hint.
- [`shared/Register.vala`](../../shared/Register.vala) `on_mdns_poll` rejects a browse line whose first field is not a valid UUID (the pairing UUID from TXT `id`).
- [`shared/windows/Browse.vala`](../../shared/windows/Browse.vala) drops a resolved service that has no TXT `id` or no TXT `is-bulk`.
- [`win32/windns.vapi`](../../win32/windns.vapi) declares browse and resolve. It does not declare register or deregister.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✅ Phase 1 — Windows controller can stay registered

- User confirmed 2026-12-11: a Windows controller runs.
- See `2026-11-24-ISSUE-windows-controller-build.md` for the credential store and build wiring. Packaging and fleet verify there are still **Phase 2** on that report.

#### ✔️ Phase 2 — Initiating-controller office rebroadcast

- **Wire:** `Offering.open` adds four trailing `as` strings on every successful open. Linux CLI callers ignore extras. PIN dialog still reads `retval[0]` as the six digits.
  - Index 0 — pairing UUID (same value as mDNS TXT `id`).
  - Index 1 — registration port as decimal text (`Argus.REGISTER_PORT`).
  - Index 2 — IPv4 address to put in the office broadcast.
  - Index 3 — `"1"` when this initiating controller should rebroadcast, `"0"` when it should not.
- **Bulk** replies are only those four strings plus `msg` `ok`.
- **PIN** replies stay `pin`, `public_ipv4`, each `open_lines` entry, then the same four strings.
- **Server** sets index 3 when the controller peer is not on the same IPv4 subnet as any server interface, using each address's netlink prefix length, not a fixed /24.
- **Controller** starts publish only on Windows when index 3 is `"1"` and `Route.dns_lookup("argusrm-server.lan", index 2)` is true. {@link RegistrationBroadcast.start} skips publish when {@link Argus.Shared.Net.Route.is_ipv4_available} is true for the open-reply address (already on a local interface; rebroadcast is only for off-LAN reachability).
- **TXT `is-bulk`** comes from the pending flag the initiator passed to `open`, not from the reply.
- **Stop** on `Offering.close` from that flow, on bulk **Stop**, on pairing dialog close, and when the management TLS connection drops.
- **`win32/`** extends `windns.vapi` and `win32.vapi` only — no Argus product logic in C under `win32/`.
- **Windows register** lives in `shared/windows/RegistrationBroadcast.vala` (same layer as `Browse.vala`, calling `WinDns` from Vala). Linux and Android link `shared/RegistrationBroadcast.vala` (no-op `stop` / `start_relay`) so the controller has no `#if G_OS_WIN32` at call sites.
- **No controller** `Rebroadcast` / `Publish` wrappers. **One** private `Rpc` method `rebroadcast_info` builds the shared pipe-packed open reply for bulk and PIN.
- **Controller** holds one {@link Argus.Controller.Window.registration_relay} per window; `start_relay` after bulk or PIN open, `stop` on close and disconnect.

### 1. `docs/rpc-commands.md` — `Offering.open` reply

**Why:** Document the new tail for implementers and tests.

**Where:** `### Offering.open` bullet list.

**Depends on:** none.

#### Remove

```markdown
- Reply `retval` `as` when `pending` is false: index 0 is the six digits. Index 1 is the public IPv4 address, or empty when that lookup fails. Each later index is one address in the broadcast, `interface address` when the name is known. When `pending` is true, `msg` is `ok` only.
```

#### Replace with

```markdown
- Reply `retval` `as` when `pending` is false: index 0 is the six digits. Index 1 is the public IPv4 address, or empty when that lookup fails. Middle indices, if any, are `interface address` lines from the server broadcast, same as today. The last four strings are always the office-rebroadcast tail: pairing UUID, registration port as decimal text, IPv4 to advertise in the office, then `1` or `0` for whether the initiator should publish that record on its LAN.
- Reply `retval` `as` when `pending` is true: the four-string tail only, in the same order, plus `msg` `ok`.
```

### 2. OLLMchat libocrpc — `PairPublish.server_uuid` (separate bug)

**Why:** `rebroadcast_info` needs the persisted TXT `id` UUID from `pair_publish` after `start`. That API lives in OLLMchat, not Argus.

**Where:** [`OLLMchat/docs/bugs/2026-12-11-FEATURE-pair-publish-server-uuid.md`](../../../OLLMchat/docs/bugs/2026-12-11-FEATURE-pair-publish-server-uuid.md) — full remove/replace fences for `libocrpc/Transport/PairPublish.vala`.

**Depends on:** none (OLLMchat track).

**Argus depends on this:** §4 below uses `net.pair_publish.server_uuid` only after that bug is applied and the Argus tree picks up the matching libocrpc revision.

### 3. `server/Net/Address.vala`, `Interfaces.vala`, `libnl` vapi — IPv4 prefix

**Why:** `Offering.open` must compare the controller peer to each server address with that interface's mask. [`Interfaces`](../../server/Net/Interfaces.vala) today keeps the address only. A fixed /24 is wrong on /23, /16, and /32 LANs.

**Where:** `Address` field, netlink read loop in `Interfaces`, `rtnl_addr_get_prefixlen` on `Nl.Addr`.

**Depends on:** none.

#### Add — `server/vapi/libnl-3.0.vapi` on `Nl.Addr`

```vala
		[CCode (cname = "rtnl_addr_get_prefixlen")]
		public int get_prefixlen();
```

#### Add — `server/Net/Address.vala` after the `address` property

```vala
		/**
		 * IPv4 prefix length from netlink. Zero when unknown or not IPv4.
		 */
		public uint8 ipv4_prefix { get; set; default = 0; }
```

#### Add — `server/Net/Interfaces.vala` in the netlink walk, before `addr = addr.next()`

```vala
				var prefix_len = addr.get_prefixlen();
```

#### Add — same loop, after `item.address = …` and before `addresses.add`

```vala
				if (family == GLib.SocketFamily.IPV4 && prefix_len > 0 &&
					prefix_len <= 32) {
					item.ipv4_prefix = (uint8) prefix_len;
				}
```

### 4. `server/Offering/Rpc.vala` — open reply wire

**Why:** Bulk and PIN share the same office tail (`server_uuid|port|publish|rebroadcast`) and subnet test. One private method builds the full pipe-separated string; `open` splits it for `retval as`.

**Where:** new `rebroadcast_info` on `Rpc`; bulk success path and PIN `lookup_ip.begin` callback.

**Depends on:** OLLMchat [`pair-publish-server-uuid`](../../../OLLMchat/docs/bugs/2026-12-11-FEATURE-pair-publish-server-uuid.md) bug, §3 (`pair_publish.start` already ran; subnet test uses `row.ipv4_prefix`).

#### Add — private method on `Rpc` (before `open` or after `has_argusrm_dns`)

Bulk passes `pin_prefix` `""`. PIN passes `pin|public_ipv4` plus `|joinv(open_lines)` when needed. Field delimiter is `|` (`open_lines` rows may contain spaces).

```vala
		/**
		 * Pipe-separated {@link open} ''retval as'' (bulk, or PIN plus prefix).
		 *
		 * Ends with rebroadcast tail ''server_uuid|port|publish|rebroadcast''.
		 * ''rebroadcast'' is ''1'' only when UUID and publish address exist
		 * and the controller peer is IPv4-off-subnet per
		 * {@link Argus.Server.Net.Address.ipv4_prefix}.
		 *
		 * @param net registration desk
		 * @param request initiating controller
		 * @param pin_prefix PIN fields before the tail; "" for bulk
		 * @return pipe-separated reply; split on ''|'' for ''OLLMrpc.val''
		 */
		private string rebroadcast_info(
			Network net,
			OLLMrpc.Request request,
			string pin_prefix)
		{
			var addrs = net.broadcast_addresses();
			var packed = pin_prefix;
			if (pin_prefix != "") {
				packed += "|";
			}
			packed += net.pair_publish.server_uuid + "|" +
				Argus.REGISTER_PORT.to_string() + "|" +
				(addrs.length > 0 ? addrs[0] : "");
			if (net.pair_publish.server_uuid == "" ||
				addrs.length < 1 || addrs[0] == "") {
				return packed + "|0";
			}
			var peer = "";
			if (request.connection != null &&
				request.connection.stream != null) {
				try {
					var remote = request.connection.stream
						.get_remote_address() as GLib.InetSocketAddress;
					if (remote != null) {
						peer = remote.get_address().to_string();
					}
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
			}
			GLib.InetAddress peer_addr;
			try {
				peer_addr = new GLib.InetAddress.from_string(peer);
			} catch (GLib.Error e) {
				return packed + "|0";
			}
			if (peer_addr.get_family() != GLib.SocketFamily.IPV4 ||
				peer_addr.to_bytes().length < 4) {
				return packed + "|0";
			}
			unowned uint8[] peer_b = peer_addr.to_bytes();
			uint32 peer_host = (uint32) (peer_b[0] << 24 | peer_b[1] << 16 |
				peer_b[2] << 8 | peer_b[3]);
			foreach (var row in this.app.interfaces.addresses) {
				if (row.address.get_family() != GLib.SocketFamily.IPV4 ||
					row.ipv4_prefix < 1) {
					continue;
				}
				var local_b = row.address.to_bytes();
				if (local_b.length < 4) {
					continue;
				}
				uint32 local_host = (uint32) (local_b[0] << 24 | local_b[1] << 16 |
					local_b[2] << 8 | local_b[3]);
				uint32 mask = row.ipv4_prefix == 32 ? 0xffffffffu :
					(~(uint32) 0) << (32 - row.ipv4_prefix);
				if ((local_host & mask) == (peer_host & mask)) {
					return packed + "|0";
				}
			}
			return packed + "|1";
		}
```

#### Remove — bulk success reply inside `open`

```vala
				net.supervising_connection = request.connection;
				net.update_bulk(DeskState.ARM);
				request.reply(new OLLMrpc.Response() {
					msg = "ok"
				});
				return;
```

#### Replace with — bulk success reply inside `open`

```vala
				net.supervising_connection = request.connection;
				net.update_bulk(DeskState.ARM);
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("as",
						this.rebroadcast_info(net, request, "").split("|")),
					msg = "ok"
				});
				return;
```

#### Remove — PIN async reply body inside `open`

```vala
				string[] retval = {};
				retval += net.pin;
				retval += ipv4;
				foreach (var line in net.open_lines) {
					retval += line;
				}
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("as", retval),
					msg = "ok"
				});
```

#### Replace with — PIN async reply body inside `open`

```vala
				var pin_prefix = net.pin + "|" + ipv4;
				if (net.open_lines.length > 0) {
					pin_prefix += "|" + string.joinv("|", net.open_lines);
				}
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("as",
						this.rebroadcast_info(net, request, pin_prefix).split("|")),
					msg = "ok"
				});
```

### 5. `win32/windns.vapi` — DNS-SD register bindings

**Why:** Browse already uses `WinDns` from Vala. Register belongs in the same binding layer, not a new `win32/*.c` product shim.

**Where:** [`win32/windns.vapi`](../../win32/windns.vapi), beside `DnsServiceBrowse`.

**Depends on:** none.

#### Add — register callback, request struct, and APIs (names match `windns.h`)

```vala
	[CCode (cname = "PDNS_SERVICE_REGISTER_COMPLETE", cheader_filename = "windns-include.h", has_target = false)]
	public delegate void DNS_SERVICE_REGISTER_COMPLETE (uint32 status, void* context, DNS_SERVICE_INSTANCE* instance);

	[CCode (cheader_filename = "windns-include.h", has_type_id = false,
		has_construct_function = false, destroy_function = "")]
	public struct DNS_SERVICE_REGISTER_REQUEST {
		public uint32 Version;
		public uint32 InterfaceIndex;
		public DNS_SERVICE_INSTANCE* pServiceInstance;
		[CCode (delegate_target = false)]
		public unowned DNS_SERVICE_REGISTER_COMPLETE pRegisterCompletionCallback;
		public void* pQueryContext;
		public bool unicastEnabled;

		/**
		 * Vala-side fill for ''DnsServiceRegister'' / ''DnsServiceDeRegister''.
		 * Defaults match browse: all interfaces, multicast DNS-SD.
		 */
		public DNS_SERVICE_REGISTER_REQUEST (
			DNS_SERVICE_INSTANCE* instance,
			unowned DNS_SERVICE_REGISTER_COMPLETE callback,
			void* context = null,
			uint32 interface_index = 0,
			bool unicast_enabled = false)
		{
			this.Version = DNS_QUERY_REQUEST_VERSION1;
			this.InterfaceIndex = interface_index;
			this.pServiceInstance = instance;
			this.pRegisterCompletionCallback = callback;
			this.pQueryContext = context;
			this.unicastEnabled = unicast_enabled;
		}
	}

	[CCode (cheader_filename = "windns-include.h")]
	public DNS_SERVICE_INSTANCE* DnsServiceConstructInstance (string16 pszInstanceName,
		string16 pszHostName, uint32* ip4Address, void* ip6Address, uint16 wPort,
		uint16 wPriority, uint16 wWeight, uint32 dwPropertyCount,
		[CCode (array_length = false)] string16[]? keys,
		[CCode (array_length = false)] string16[]? values);

	[CCode (cheader_filename = "windns-include.h")]
	public int DnsServiceRegister (ref DNS_SERVICE_REGISTER_REQUEST request, ref DNS_SERVICE_CANCEL cancel);

	[CCode (cheader_filename = "windns-include.h")]
	public int DnsServiceDeRegister (ref DNS_SERVICE_REGISTER_REQUEST request, ref DNS_SERVICE_CANCEL cancel);
```

(Adjust `DnsServiceConstructInstance` pointer types to match what the Vala compiler accepts against the installed `windns.h`; keep bindings generic, no Argus strings in `win32/`.)

### 6. `win32/win32.vapi` — `GetAdaptersAddresses` for local IPv4

**Why:** The controller must not relay an address on its own NICs. That check is product logic in Vala; only the API belongs in `win32/`.

**Where:** beside existing `GetBestRoute` in [`win32/win32.vapi`](../../win32/win32.vapi).

**Depends on:** none.

#### Add — beside `GetBestRoute` (field order matches `iphlpapi.h` / `ws2def.h` on the build SDK)

```vala
	[CCode (cname = "AF_INET", cheader_filename = "ws2def.h")]
	public const int AF_INET;

	[CCode (cname = "ERROR_BUFFER_OVERFLOW", cheader_filename = "winerror.h")]
	public const uint32 ERROR_BUFFER_OVERFLOW;

	[CCode (cname = "ERROR_SUCCESS", cheader_filename = "winerror.h")]
	public const uint32 ERROR_SUCCESS;

	[CCode (cname = "GAA_FLAG_SKIP_ANYCAST", cheader_filename = "iphlpapi.h")]
	public const uint32 GAA_FLAG_SKIP_ANYCAST;

	[CCode (cname = "GAA_FLAG_SKIP_MULTICAST", cheader_filename = "iphlpapi.h")]
	public const uint32 GAA_FLAG_SKIP_MULTICAST;

	[CCode (cname = "IN_ADDR", cheader_filename = "ws2def.h", has_type_id = false, destroy_function = "")]
	public struct InAddr {
		public uint32 S_addr;
	}

	[CCode (cname = "SOCKADDR_IN", cheader_filename = "ws2def.h", has_type_id = false, destroy_function = "")]
	public struct SockaddrIn {
		public int16 sin_family;
		public uint16 sin_port;
		public InAddr sin_addr;
		[CCode (array_length = false)]
		public uint8[8] sin_zero;
	}

	[CCode (cname = "SOCKET_ADDRESS", cheader_filename = "ws2def.h", has_type_id = false, destroy_function = "")]
	public struct SocketAddress {
		public void* lpSockaddr;
		public int iSockaddrLength;
	}

	[CCode (cname = "IP_ADAPTER_UNICAST_ADDRESS", cheader_filename = "iphlpapi.h", has_type_id = false, destroy_function = "")]
	public struct IpAdapterUnicastAddress {
		[CCode (cname = "Length")]
		public uint32 length;
		[CCode (cname = "Flags")]
		public uint32 flags;
		public IpAdapterUnicastAddress* Next;
		public SocketAddress Address;
	}

	[CCode (cname = "IP_ADAPTER_ADDRESSES", cheader_filename = "iphlpapi.h", has_type_id = false, destroy_function = "")]
	public struct IpAdapterAddresses {
		public uint32 Length;
		public uint64 Luid;
		public uint32 IfIndex;
		public IpAdapterAddresses* Next;
		public uint8* AdapterName;
		public void* FirstAnycastAddress;
		public IpAdapterUnicastAddress* FirstUnicastAddress;
	}

	[CCode (cname = "GetAdaptersAddresses", cheader_filename = "iphlpapi.h")]
	public uint32 get_adapters_addresses(uint32 family, uint32 flags, void* reserved,
		IpAdapterAddresses* adapter_addresses, uint32* size_pointer);
```

### 7. `shared/windows/Net/Route.vala` — `is_ipv4_available`

**Why:** Office rebroadcast relays a **remote** registration reachability address onto the LAN. If that IPv4 is already on **any** local interface, publish would be wrong. {@link RegistrationBroadcast.start} must reject that case. {@link is_ipv4_available} walks **all** adapters (§6) and tests whether **address** is in their unicast lists.

**Where:** static method on existing [`Route`](../../shared/windows/Net/Route.vala).

**Depends on:** §6.

#### Add — in `Argus.Shared.Net.Route`

```vala
		/**
		 * Whether an IPv4 is available on a local interface.
		 *
		 * Scans every adapter from ''GetAdaptersAddresses'': IPv4
		 * unicast only (anycast and multicast skipped). True when
		 * ''address'' matches one of those assignments. Office
		 * rebroadcast must not mDNS-advertise an address the
		 * controller already has locally.
		 *
		 * @param address IPv4 in dotted decimal (open-reply publish address)
		 * @return true when ''address'' is on a local interface here
		 */
		public static bool is_ipv4_available(string address)
		{
			if (address == "") {
				return false;
			}
			uint32 want = 0;
			if (Posix.inet_pton(Posix.AF_INET, address, &want) != 1) {
				return false;
			}
			uint32 buflen = 15000;
			uint8[] buffer = new uint8[buflen];
			var flags = Win32.GAA_FLAG_SKIP_ANYCAST | Win32.GAA_FLAG_SKIP_MULTICAST;
			var status = Win32.get_adapters_addresses(Win32.AF_INET, flags, null,
				(Win32.IpAdapterAddresses*) buffer, &buflen);
			if (status == Win32.ERROR_BUFFER_OVERFLOW) {
				buffer = new uint8[buflen];
				status = Win32.get_adapters_addresses(Win32.AF_INET, flags, null,
					(Win32.IpAdapterAddresses*) buffer, &buflen);
			}
			if (status != Win32.ERROR_SUCCESS) {
				GLib.warning("get adapters addresses failed: %u", status);
				return false;
			}
			unowned Win32.IpAdapterAddresses* adapter =
				(Win32.IpAdapterAddresses*) buffer;
			while (adapter != null) {
				unowned Win32.IpAdapterUnicastAddress* uni =
					adapter.FirstUnicastAddress;
				while (uni != null) {
					if (uni.Address.lpSockaddr != null &&
							uni.Address.iSockaddrLength >=
							(int) sizeof(Win32.SockaddrIn)) {
						unowned Win32.SockaddrIn* sa =
							(Win32.SockaddrIn*) uni.Address.lpSockaddr;
						if (sa.sin_family == Win32.AF_INET &&
								sa.sin_addr.S_addr == want) {
							return true;
						}
					}
					uni = uni.Next;
				}
				adapter = adapter.Next;
			}
			return false;
		}
```

### 8. `shared/windows/RegistrationBroadcast.vala` — office `_rpc._tcp` publish

**Why:** Same role as [`Browse.vala`](../../shared/windows/Browse.vala) for resolve/browse: hold `DNS_SERVICE_CANCEL`, call `WinDns` from Vala. One static desk per process (controller initiator only).

**Where:** new file under `shared/windows/`.

**Depends on:** §5, §7.

**Instance naming:** Same shape as OLLMchat [`PairPublish.commit`](../../../OLLMchat/libocrpc/Transport/PairPublish.vala): short host label from {@link GLib.Environment.get_host_name}, SRV target ''label-rpc.local'', instance ''label._rpc._tcp.local''. TXT ''id'' is the open-reply pairing UUID; ''is-bulk'' is ''1'' or ''0''.

#### Add — new file

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Shared
{
	/**
	 * Windows mDNS publish for office registration rebroadcast.
	 *
	 * The initiating controller advertises ''_rpc._tcp'' with the
	 * pairing UUID and listen port the server returned from
	 * ''Offering.open''. {@link stop} withdraws the registration.
	 * Linux publish stays on the server Avahi desk.
	 */
	public class RegistrationBroadcast : GLib.Object
	{
		private static WinDns.DNS_SERVICE_REGISTER_REQUEST register_request;
		private static WinDns.DNS_SERVICE_CANCEL register_cancel;
		private static WinDns.DNS_SERVICE_INSTANCE* service_instance;
		private static bool register_up = false;
		private static bool register_ok = false;

		private static WinDns.DNS_SERVICE_REGISTER_COMPLETE register_proc =
			(status, context, instance) => {
				RegistrationBroadcast.register_done(status);
			};

		private static void register_done(uint32 status)
		{
			if (status == WinDns.ERROR_CANCELLED) {
				return;
			}
			if (status != WinDns.ERROR_SUCCESS) {
				GLib.warning("office registration publish failed: %u", status);
				RegistrationBroadcast.register_ok = false;
				return;
			}
			RegistrationBroadcast.register_ok = true;
			GLib.debug("office registration publish active");
		}

		/**
		 * Withdraw any office ''_rpc._tcp'' advertisement.
		 */
		public static void stop()
		{
			RegistrationBroadcast.register_ok = false;
			if (!RegistrationBroadcast.register_up &&
					RegistrationBroadcast.service_instance == null) {
				return;
			}
			if (RegistrationBroadcast.register_up) {
				RegistrationBroadcast.register_up = false;
				var status = WinDns.DnsServiceDeRegister(
					ref RegistrationBroadcast.register_request,
					ref RegistrationBroadcast.register_cancel);
				if (status != WinDns.ERROR_SUCCESS &&
						status != WinDns.DNS_REQUEST_PENDING) {
					GLib.warning("office registration deregister failed: %d",
						status);
				}
			}
			if (RegistrationBroadcast.service_instance == null) {
				return;
			}
			WinDns.DnsServiceFreeInstance(
				RegistrationBroadcast.service_instance);
			RegistrationBroadcast.service_instance = null;
		}

		/**
		 * Apply the trailing four ''Offering.open'' strings.
		 *
		 * Stops any prior publish. Starts office mDNS when the last
		 * string is ''1'', the UUID and publish address are valid,
		 * and ''argusrm-server.lan'' on the gateway resolves to that
		 * address. No-op when rebroadcast is not requested.
		 *
		 * @param lines full open ''retval'' (bulk or PIN)
		 * @param bulk TXT ''is-bulk'' when publish starts
		 */
		public static void start_relay(string[] lines, bool bulk)
		{
			RegistrationBroadcast.stop();
			if (lines.length < 4 || lines[lines.length - 1] != "1") {
				return;
			}
			var uuid = lines[lines.length - 4];
			var port_text = lines[lines.length - 3];
			var publish = lines[lines.length - 2];
			if (!GLib.Uuid.string_is_valid(uuid) || publish == "") {
				return;
			}
			if (!new Argus.Shared.Net.Route().dns_lookup(
					"argusrm-server.lan", publish)) {
				return;
			}
			int64 port_val;
			if (!int64.try_parse(port_text, out port_val) || port_val < 1 ||
					port_val > 65535) {
				return;
			}
			RegistrationBroadcast.start(uuid, bulk, publish, (uint16) port_val);
		}

		/**
		 * Advertise registration on the office LAN.
		 *
		 * @param pairing_uuid TXT ''id'' from the open reply
		 * @param bulk TXT ''is-bulk'' ''1'' for bulk, ''0'' for PIN
		 * @param ipv4 A record address (gateway-trusted server reachability)
		 * @param port ''_rpc._tcp'' port from the open reply
		 * @return false when {@link Argus.Shared.Net.Route.is_ipv4_available}
		 *     is true for the publish address,
		 *     Win32 rejects the record, or the IPv4 string does not parse
		 */
		public static bool start(string pairing_uuid, bool bulk, string ipv4,
				uint16 port)
		{
			RegistrationBroadcast.stop();
			if (!GLib.Uuid.string_is_valid(pairing_uuid) || ipv4 == "" ||
					port < 1024) {
				return false;
			}
			if (Argus.Shared.Net.Route.is_ipv4_available(ipv4)) {
				return false;
			}
			uint32 raw = 0;
			if (Posix.inet_pton(Posix.AF_INET, ipv4, &raw) != 1) {
				return false;
			}
			uint32[] ip4 = { raw, 0 };
			var label = GLib.Environment.get_host_name();
			var dot = label.index_of(".");
			if (dot > 0) {
				label = label.substring(0, dot);
			}
			var bulk_text = bulk ? "1" : "0";
			var instance_name = (label + "._rpc._tcp.local").to_utf16();
			var host_name = (label + "-rpc.local").to_utf16();
			var keys = new string16[] {
				"id".to_utf16(),
				"is-bulk".to_utf16()
			};
			var values = new string16[] {
				pairing_uuid.to_utf16(),
				bulk_text.to_utf16()
			};
			RegistrationBroadcast.service_instance =
				WinDns.DnsServiceConstructInstance(instance_name, host_name,
					ip4, null, port, 0, 0, 2, keys, values);
			if (RegistrationBroadcast.service_instance == null) {
				GLib.warning("office registration construct failed");
				return false;
			}
			RegistrationBroadcast.register_request =
				WinDns.DNS_SERVICE_REGISTER_REQUEST (
					RegistrationBroadcast.service_instance,
					RegistrationBroadcast.register_proc);
			RegistrationBroadcast.register_cancel =
				WinDns.DNS_SERVICE_CANCEL();
			var status = WinDns.DnsServiceRegister(
				ref RegistrationBroadcast.register_request,
				ref RegistrationBroadcast.register_cancel);
			if (status != WinDns.DNS_REQUEST_PENDING &&
					status != WinDns.ERROR_SUCCESS) {
				GLib.warning("office registration register failed: %d", status);
				RegistrationBroadcast.stop();
				return false;
			}
			RegistrationBroadcast.register_up = true;
			return true;
		}
	}
}
```

### 9. `shared/RegistrationBroadcast.vala` and `shared/meson.build`

**Why:** Same pattern as `Browse` / `TunnelScan`: one real Windows file, one shared stub elsewhere. Controller always calls `RegistrationBroadcast.stop` / `start_relay` without platform ifdefs.

**Where:** stub at [`shared/RegistrationBroadcast.vala`](../../shared/RegistrationBroadcast.vala); Windows desk in §8; `shared_register_sources` on each OS branch.

**Depends on:** §8.

#### Add — stub (Linux and Android `shared_register_sources`)

Empty `stop` and `start_relay`.

#### Add — Windows `shared_register_sources`

```meson
		'windows/RegistrationBroadcast.vala',
```

beside `windows/Browse.vala` and `windows/TunnelScan.vala` (not the shared stub).

### 10. `controller/tab/Register/Current.vala` — bulk open

**Why:** Initiating bulk registration starts office publish. Gateway check stays in the controller.

**Where:** `on_bulk_registration_clicked`, inside `if (opened.error == null)` before `bulk_on = true`.

**Depends on:** §8.

#### Add

```vala
				this.window.registration_relay.start_relay(
					(string[]) opened.retval, true);
```

### 11. `controller/dialog/Pairing.vala` — PIN open and close

**Why:** After PIN `Offering.open`, call {@link RegistrationBroadcast.start_relay} with bulk false. Stop publish when the dialog closes. PIN display, timer, and queue behavior are unchanged — only Windows rebroadcast hooks.

**Where:** `arm` after successful open response; start of `closed` before `finished = true`.

**Depends on:** §8 (`start_relay` with bulk false for PIN TXT).

#### Add — after successful `response` in `arm`, before the pin timer

```vala
					this.window.registration_relay.start_relay(
						(string[]) response.retval, false);
```

#### Add — start of `closed` handler

```vala
				this.window.registration_relay.stop();
```

### 12. `controller/Window.vala` and `controller/tab/Register/Pending.vala` — stop publish

**Why:** {@link Argus.Controller.Window.registration_relay} stops when TLS drops or bulk **Stop** runs.

**Where:** reconnect tick when `connected` becomes false; `Pending` successful `Offering.close` with pending true.

**Depends on:** §8.

#### Add — `Window.vala` when the server goes offline

```vala
				this.registration_relay.stop();
```

#### Add — `Pending.vala` before `bulk_on = false` on successful close

```vala
					this.window.registration_relay.stop();
```

### LLM

- ✅ 2026-12-15: User closed the report without a field test. Presumed working.
- ℹ️ `docs/bug-fix-process.md`
- ✔️ 2026-12-12: Phase 2 is in the tree (`rebroadcast_info`, open-reply tail, `RegistrationBroadcast`, start on the initiating controller, stop on close and disconnect). User asked to treat it as applied without a lab run. Closed 2026-12-15 without that office run.
- ℹ️ Phase 2 fences added 2026-12-11 after user asked to review proposed code.
- ℹ️ `2026-11-24-ISSUE-windows-controller-build.md` owns DPAPI storage and the Windows controller target.
- ✔️ 2026-12-11: user confirmed a running Windows controller.
- ℹ️ `2026-12-10-FIXED-bulk-registration-gateway-dns.md` owns `has_argusrm_dns`. This phase does not change it.
- ℹ️ `PairPublish.server_uuid` is proposed in OLLMchat `2026-12-11-FEATURE-pair-publish-server-uuid.md`, not inline in this report (§2 is a dependency link only).
- ℹ️ Argus `Register.server_id` is the browse TXT UUID on agents; renaming that field is a separate Argus cleanup.
- 🚫 Do not rebroadcast from every connected controller.
- 🚫 No `Publish.vala` or `Rebroadcast.vala` on the controller. `rebroadcast_info` on `Rpc` is the only open-reply helper. Win32 register is `RegistrationBroadcast.vala` + `windns.vapi`, not `win32/*.c` product code.
- ℹ️ 2026-12-12: GitHub Release windows job on `a523e22` failed with valac 0.56.19: `windns.vapi:117` `Creation method implementation in binding must be chained up`. A constructor body in a vapi is a binding creation method. `RegistrationBroadcast.start` builds `DNS_SERVICE_REGISTER_REQUEST` with a struct initializer.
- 🚫 Do not call `Posix.inet_pton` from Windows sources. valac emits `arpa/inet.h`, which the MSYS2 compiler does not have. Release `f35eb47` failed on that include in `RegistrationBroadcast.c` and `Net/Route.c`. The publish address in `RegistrationBroadcast` is parsed with `GLib.InetAddress.from_string`.
- 🚫 Do not put the adapter scan in `win32/*.c`. `Route.is_ipv4_available` owns it. Release `799e27f` failed because `iphlpapi.h` was included before `winsock2.h`, and MinGW then skips `IP_ADAPTER_ADDRESSES`. The binding cheader is `iphlpapi-include.h`, which includes `winsock2.h` first. `InAddr.S_addr` binds to `S_un.S_addr`.