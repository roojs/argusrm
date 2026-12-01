# Android controller: enroll OK, management hello fails (bin parse)

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 After PIN enroll on the phone, management connection on port **817** fails; prior analysis was too long and not filed as a bug report.

### Success scenario

- Remote PIN on **819** completes.
- Bootstrap opens **817**, `RPC-Daemon.hello` succeeds, main window opens (same as Linux desktop).

### Current behavior

- Device
  - Samsung `SM-S9380`, `org.roojs.argus` **0.1.3** (`versionCode` 1027).
- Enroll (this host **10.9.188.9**, phone VPN **10.9.188.22**)
  - Phone **08:31:13** / server **16:31:13** — `Offering.enroll` OK; firewall add `10.9.188.22` on **817**.
  - Enroll reply addresses lead with `192.168.88.132:817` (LAN); phone post-enroll TCP probe → **Connection refused** before VPN address.
- Management connect (phone **10.9.188.9:817**, server **16:30:47–51**)
  - TCP + TLS + `RPC-Daemon.hello` sent on phone.
  - Phone ~216 ms later: `expected object type byte, got 0x0B`.
  - Server logs `hello argus-controller 1 0.1.73` then **Unexpected early end-of-stream** (client already disconnected).
  - **No** `closing connection without client certificate` / `failed certificate` in server log.

### Codebase observed behavior

- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) — enroll `addresses` from `TcpListen.ifaces()` (LAN and VPN); order not dial-host-first.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) — post-enroll **2 s** delay then `probe()`; cleared `answered` so enroll dial host was not reused (fix in tree: dial `use()`).
- [`OLLMchat/libocrpc/Bin/Stream.vala`](../../../OLLMchat/libocrpc/Bin/Stream.vala) — root parse expects `GLib.Type.OBJECT`; `0x0B` is `G_TYPE_UINT64`, not a hello `Response`.

### Debugging

#### Current debug output

Correlated window (phone local **08:30:49** = server **16:30:49**):

```text
# phone
08:30:49.292650: Client.vala:716: id=1 method=RPC-Daemon.hello
08:30:49.508711: Client.vala:798: expected object type byte, got 0x0B
08:30:49.509393: Bootstrap.vala:1029: management hello failed 10.9.188.9:817

# server /var/log/argusrm/server.log
16:30:49.553802: Connection.vala:389: recv id=1 method=RPC-Daemon.hello
16:30:49.554103: Daemon.vala:68: hello argus-controller 1 0.1.73
16:30:49.665437: Connection.vala:381: Unexpected early end-of-stream
```

#### Debug code added

- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) — `probe …`, `management hello …`, `post-enroll management …` (`GLib.debug`; remove when closed).

### Standalone probe (throwaway)

- `tests/management-android-rpc-probe.vala` → `argus-management-android-rpc-probe` (Pixiewood `tests/` target); `rpc.debug = true`.
- Temporary libocrpc hacks: **`/tmp/argusrm-android-libocrpc-probe/libocrpc/`** (delete when done). Pixie/APK libocrpc untouched.
- **2026-12-01:** minimal probe hello + lists OK on device; in-app `0x31` still open.

### Proposed fix

- **Phase 1 — correlate** ✔️ Server accepts hello; client fails before or without reading a valid bin `Response`. Auth-reject lines ruled out for this window.
- **Phase 2 — post-enroll path** ✔️ After PIN, `use()` via registration dial host + `last_host` (skip LAN-first TCP probe).
- **Phase 3 — hello parse** ⏳ Android `OLLMrpc.Client` bin read desync on **817** (`0x0B`, `0x00` on hello; `0x31` on `SystemInfo.list` after successful hello — see [`2026-11-30-ISSUE-android-assets-disconnect-and-load-errors.md`](2026-11-30-ISSUE-android-assets-disconnect-and-load-errors.md) **2026-12-01** window).

### LLM

- **ℹ️** Bootstrap reconnect: [`docs/bugs/2026-12-01-ISSUE-bootstrap-reconnect-last-server.md`](2026-12-01-ISSUE-bootstrap-reconnect-last-server.md).
- **🚫** libocrpc `ReplyInputStream` mid-message without proof; first byte wrong rules that out for this repro.