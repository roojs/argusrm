# Android controller: enroll OK, management hello / bin parse after enroll

**Status:** ⏳ — **consolidated investigation:** [`2026-11-30-ISSUE-android-assets-disconnect-and-load-errors.md`](2026-11-30-ISSUE-android-assets-disconnect-and-load-errors.md) (same root cause: Android TLS bin read desync on 817, not enroll or server auth).

### User decisions required

None.

### User reported

- 🔷 After PIN enroll, management on **817** may fail hello or first lists; login often needs **retries**.
- 🔷 Same failure family as Assets disconnect (`0x00`, `0x0B`, `0x7D`, … at bin root).

### Success scenario

- Remote PIN on **819** completes.
- Bootstrap opens **817**, `RPC-Daemon.hello` succeeds on **first attempt**, main window opens.

### Enroll-specific behavior (addressed)

- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) — post-enroll **2 s** delay, then `use()` on registration dial host + `last_host` (skip LAN-first probe when dial host known). **Phase 2 ✔️**
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) — enroll `addresses` from all interfaces; order may list LAN before VPN.

### Hello / parse (still open — see main report)

| Symptom | Example |
|---------|---------|
| Hello garbage byte | `0x0B`, `0x00`, `0x7D`, `0x18` right after enroll |
| Hello OK, list fails | `0x31`, `0x61`, `0x40` on `SystemInfo` / `DebPackages` / `Task.all_targets` |
| Server | Often **`ssl reply flush ok`** on hello while phone already disconnected on parse |

**Example (VPN, 2026-12-01 early):**

```text
# phone 08:30:49 / server 16:30:49
hello id=1 → expected object type byte, got 0x0B
server: recv hello → Unexpected early end-of-stream
```

**Example (post-enroll retries, 2026-12-01 **10:31**):**

```text
hello → 0x00, 0x7D, 0x18 → fourth attempt connect ok
server: flush hello then closing connection ~3 ms later (client aborted first)
```

Full timelines, server `ssl reply` trace, isolated probe pass/fail, and hypothesis table: **main bug report § Correlated repros / Investigation summary**.

### Debugging

Shared with main report:

- Phone: probe APK + `controller.log` grep patterns.
- Server: [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala), [`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala) temporary warnings.
- Standalone: [`tests/debpackages-android-list-probe.vala`](../../tests/debpackages-android-list-probe.vala) on device — **OK** (no Gtk).

### Proposed fix

- **Phase 1 — correlate** ✔️ Server accepts hello; client parse fails on wrong root byte; auth-reject ruled out.
- **Phase 2 — post-enroll path** ✔️ Dial-host `use()` after enroll.
- **Phase 3 — bin parse on Android** ✔️ verified (probe v8) — product patch **proposed in OLLMchat** [`2026-12-01-ISSUE-android-client-tls-enroll-style-read.md`](../../../OLLMchat/docs/bugs/2026-12-01-ISSUE-android-client-tls-enroll-style-read.md); awaiting review (**not** applied in OLLMchat tree).

### LLM

- ℹ️ [`docs/bugs/2026-12-01-ISSUE-bootstrap-reconnect-last-server.md`](2026-12-01-ISSUE-bootstrap-reconnect-last-server.md) — cold start server pick (✔️ closed).
- 🚫 `ReplyInputStream` on enroll without proof; enroll stream bug was [`done/2026-11-28-FIXED-android-enroll-root-parse.md`](done/2026-11-28-FIXED-android-enroll-root-parse.md).