# Office controller broadcasts registration when the server is off the LAN

**Status:** ⏳

### User decisions required

- 💩 Approve **Proposed fix** before any product code. The Windows certificate store stays in `2026-11-24-ISSUE-windows-controller-build.md`.
- 💩 The controller publishes only when none of the server's published addresses are on its own interfaces.
- 💩 After registration opens, the server has told the controller the id, the port, `is-bulk`, and the addresses.
- 💩 The Windows publish is `DnsServiceRegister` beside `shared/windows/Browse.vala`.
- 💩 PIN open and bulk open both publish. The gateway warning stays on bulk only.
- 💩 FreeRDP and a controller installer stay out of this report.

### User reported

- 🔷 Build a Windows controller.
- 🔷 When `argusrm-server.lan` is outside the local network, for example on the public internet, there is no registration broadcast.
- 🔷 Assume a controller is running in the office. That controller broadcasts the registration mDNS for the server on the office LAN.
- 🔷 Getting the Windows controller up is the libsecret equivalent, which is already another bug.
- 🔷 After that controller exists, propose what it needs to publish that mDNS locally.
- 🔷 Keep this write-up as a bug. Do not add another plan file.

### Success scenario

- A Windows controller registers to the remote server and still has its certificate after a restart.
- That certificate is not a cleartext file.
- While registration is open, machines in the office hear the server's registration broadcast from that controller.
- The address in the broadcast is the server's published address.
- A Windows bulk enroll still matches `argusrm-server.lan` on the office gateway.
- The server still accepts the enrollment on its registration port.
- Closing registration withdraws the office broadcast.
- Dropping the controller connection withdraws it too.

### Current behavior

- What you said
  - A public `argusrm-server.lan` means the office hears no broadcast.
  - An office controller should broadcast the registration mDNS for that server.
  - The Windows controller is the existing libsecret-equivalent bug.
  - The write-up should be a bug, not a plan.
- Outcome
  - The office has nothing to browse when the server is not on that LAN.
  - The controller does not publish registration mDNS.

### Codebase observed behavior

- [`meson.build`](../../meson.build) does not build the controller on Windows.

```meson
# The Windows installer is the agent. There is no Windows controller yet.
if host_machine.system() != 'windows'
	subdir('controller')
endif
```

- [`controller/SQT/Server.vala`](../../controller/SQT/Server.vala) stores the certificate in libsecret on Linux.
- On Windows, `load_certificates` and `store_certificates` throw `controller certificates are not supported on this platform`.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) local registration is inside `#if LINUX`.
- [`server/Offering/Network.vala`](../../server/Offering/Network.vala) `update_bulk` and `update_pin` call `pair_publish.start` on the server.
- That publish is Avahi in `OLLMchat/libocrpc/Transport/PairPublish.vala`.
- It multicasts on the server's own link.
- Bulk `Offering.open` replies `ok` only. It does not return the server id or the addresses.
- [`shared/Register.vala`](../../shared/Register.vala) `on_mdns_poll` rejects a browse line whose first field is not a UUID.
- [`shared/windows/Browse.vala`](../../shared/windows/Browse.vala) drops a resolved service that has no TXT `id` or no TXT `is-bulk`.
- [`win32/windns.vapi`](../../win32/windns.vapi) declares browse and resolve. It does not declare register or deregister.
- `DNS_SERVICE_INSTANCE` in that vapi already has the address, the port, and the TXT keys.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### Phase 1 — Windows controller can stay registered

- Finish `2026-11-24-ISSUE-windows-controller-build.md`.
- That report owns the certificate store.
- Linux keeps libsecret, schema `org.roojs.ArgusController`.
- Windows uses Credential Manager or DPAPI, one secret per server name, the same JSON payload as libsecret.
- A cleartext credential file is already rejected there.
- Building `subdir('controller')` on Windows is part of finishing that report.
- The Windows controller registers to a remote server. Local registration stays Linux only.
- GTK 4 and libadwaita have to be available on the Windows build machine. The agent build does not use them.
- An installer waits until that window runs and survives a restart.
- The remote-desktop picture stays out.

#### Phase 2 — Office registration broadcast

- The office controller publishes the server's registration mDNS while that registration is open.
- The server still opens the registration socket.
- The controller does not listen for enrollments.
- The record is the one browse already reads.
  - Service `_rpc._tcp`.
  - TXT `id` is the server's UUID.
  - TXT `is-bulk` is `1` or `0`, matching the window that was opened.
  - The address is an address the server is publishing.
  - The port is the registration port.
- For bulk, that address has to be the gateway's `argusrm-server.lan`, or the Windows machine does not join the pending queue.
- The controller does not look the name up. The server already answers `Offering.has_argusrm_dns`.
- The server returns the id, the port, `is-bulk`, and the addresses when registration opens.
- The controller publishes those on the office LAN after `Offering.open` succeeds.
- It publishes only when none of those addresses are on its own interfaces.
- It withdraws the record when that registration closes, and when the controller connection drops.
- The Windows calls are `DnsServiceRegister` and `DnsServiceDeRegister`, declared next to the existing browse in [`win32/windns.vapi`](../../win32/windns.vapi).
- The publish sits beside [`shared/windows/Browse.vala`](../../shared/windows/Browse.vala).
- The server keeps its own Avahi publish.

### LLM

- ℹ️ `docs/bug-fix-process.md`
- ℹ️ Moved here from `docs/plans/5.16-windows-controller-office-broadcast.md`. That plan file is removed.
- ℹ️ `2026-11-24-ISSUE-windows-controller-build.md` owns the certificate store. Do not design a second store in this report.
- ℹ️ `2026-12-10-ISSUE-bulk-registration-gateway-dns.md` owns the gateway check. This report does not change it.
- 🚫 Do not change `OLLMchat/libocrpc/Transport/PairPublish.vala`. It is Avahi, and it would publish the controller's own id.
- 🚫 Do not publish the controller's LAN address.
- 🚫 Do not add a gateway lookup on the controller.
- 🚫 Do not add FreeRDP, an installer, or a Linux-controller publish unless this report is updated.
- ⏳ Code fences wait until **User decisions required** is answered. The reply shape is not settled.
