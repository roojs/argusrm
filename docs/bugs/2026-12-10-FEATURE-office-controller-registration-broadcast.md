# Office controller broadcasts registration when the server is off the LAN

**Status:** ⏳

### User decisions required

- 💩 Approve **Proposed fix → Phase 2** before product code.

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
- 🔷 The open reply carries the server id and the port. It does not carry `is-bulk`. Bulk versus PIN is decided by which open the initiating controller called.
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
- TXT `is-bulk` is `1` on that rebroadcast. TXT `id` is the server's UUID from the open reply.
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
  - `Offering.open` does not tell the initiator to rebroadcast or pass id and port.

### Codebase observed behavior

- Phase 1 (Windows controller)
  - [`meson.build`](../../meson.build) always runs `subdir('controller')`, including on Windows.
  - [`controller/windows/Server.vala`](../../controller/windows/Server.vala) loads and stores PEM JSON through DPAPI (`win32/controller-credential.c`).
  - [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) local registration is still `#if LINUX` only. Remote PIN registration is the Windows path.
- Phase 2 (office rebroadcast) — not implemented
- [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) **Bulk registration** yields `Offering.has_argusrm_dns`, may show the blind-registration warning, then yields `Offering.open` with pending true.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `has_argusrm_dns` asks `Route.dns_lookup("argusrm-server.lan", addr)` for each [`broadcast_addresses()`](../../server/Offering/Network.vala) entry.
- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `lan_matches` uses the same `dns_lookup` call before a bulk broadcast enroll.
- [`server/Offering/Network.vala`](../../server/Offering/Network.vala) `update_bulk` and `update_pin` call `pair_publish.start` on the server host only.
- That publish is Avahi in `OLLMchat/libocrpc/Transport/PairPublish.vala`.
- Bulk `Offering.open` with pending true replies `msg` `ok` only. It does not return the server UUID, the port, or a rebroadcast hint.
- [`shared/Register.vala`](../../shared/Register.vala) `on_mdns_poll` rejects a browse line whose first field is not a UUID.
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

#### Phase 2 — Initiating-controller office rebroadcast

- Only the TLS connection that called `Offering.open` may publish on the office LAN.
- Other controllers do not subscribe to a server-wide rebroadcast signal.
- `Offering.open` reply extends for that caller when the desk opens.
  - Carry the server registration UUID the agents already expect in TXT `id`.
  - Carry the registration port.
  - Carry whether this controller should rebroadcast because none of the server's published addresses are on its own interfaces, or equivalent off-direct-network signal from the server.
  - Do not carry `is-bulk`. The initiator already chose bulk versus PIN through the pending flag on `open`.
- After a positive rebroadcast hint and a successful open, the initiating controller publishes `_rpc._tcp` locally.
  - TXT `is-bulk` is `1` when `open` used pending true.
  - TXT `is-bulk` is `0` when `open` used pending false.
- Gateway alignment on the controller before publish.
  - Use `Route.dns_lookup` with the same caller-passed name `argusrm-server.lan` and the address being advertised, matching [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `lan_matches` and `2026-12-10-FIXED-bulk-registration-gateway-dns.md`.
  - Do not advertise an address the office gateway name does not resolve to. No publish is better than a broadcast Windows bulk registration would ignore.
- Do not change `Offering.has_argusrm_dns` or the **Bulk registration** warning dialog.
- Withdraw the office record when that registration closes, when the initiating controller calls `Offering.close` on the same desk, or when that TLS connection drops.
- The server keeps Avahi `pair_publish` on its own link. This record is extra on the initiator's LAN.
- Windows publish uses the same `dnsapi` DNS-SD pair as browse: `DnsServiceConstructInstance`, `DnsServiceRegister`, and `DnsServiceDeRegister`, with `unicastEnabled` false for multicast mDNS. Declarations go in [`win32/windns.vapi`](../../win32/windns.vapi). Product code sits beside [`shared/windows/Browse.vala`](../../shared/windows/Browse.vala).
- Linux initiating controllers off the direct network may need the same pattern later. This phase targets the Windows controller called out in **User reported**.

### LLM

- ℹ️ `docs/bug-fix-process.md`
- ℹ️ Moved here from `docs/plans/5.16-windows-controller-office-broadcast.md`. That plan file is removed.
- ℹ️ `2026-11-24-ISSUE-windows-controller-build.md` owns DPAPI storage and the Windows controller target.
- ✔️ 2026-12-11: user confirmed a running Windows controller. Phase 2 office rebroadcast is the remaining work here.
- ℹ️ `2026-12-10-FIXED-bulk-registration-gateway-dns.md` owns `has_argusrm_dns` and the blind-registration warning. This report does not change those.
- ℹ️ `2026-12-10-FEATURE-lan-registration-without-broadcast.md` is the Windows fast path when the name resolves without browse. Office rebroadcast is the complementary path when the server is off-LAN but the name on the office gateway should still point at it.
- 🚫 Do not change `OLLMchat/libocrpc/Transport/PairPublish.vala`.
- 🚫 Do not publish the controller's own LAN address as the server.
- 🚫 Do not rebroadcast from every connected controller.
- 🚫 Do not add FreeRDP or controller packaging/installer work to this report.
- ⏳ Phase 2 RPC reply shape and how the server tests off-direct-network for the initiator still need verbatim fences in this file before implementation.
- ℹ️ Windows mDNS publish options considered for Phase 2:
  - **DnsServiceRegister** (chosen): same Win32 API family as `DnsServiceBrowse` / `DnsServiceResolve` in [`shared/windows/Browse.vala`](../../shared/windows/Browse.vala). Already links `dnsapi`. Windows 10 1903+ for general desktop apps. Set `unicastEnabled` to false so agents see multicast `_rpc._tcp`, not unicast DNS-SD.
  - **Apple Bonjour** (`dnssd.dll` / bundled `mDNSResponder`): extra install or redistributable, second stack on the machine, cross-platform C API. Used before Microsoft exposed register/browse on Win32. Not needed here.
  - **Avahi on Windows**: no supported port in this project. Linux server publish stays on Avahi.
  - **WinRT DNS-SD**: different surface (UWP / C++ WinRT), not a natural fit next to GTK Vala and existing `windns.vapi`.
  - **Hand-built multicast on 224.0.0.251:5353**: reimplements PTR/SRV/TXT. Rejected.