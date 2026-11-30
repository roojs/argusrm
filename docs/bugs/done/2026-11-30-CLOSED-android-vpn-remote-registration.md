# Android: remote / VPN controller registration still unreliable

**Status:** ✅ closed 2026-11-30 — parked; not claimed fixed; reopen on VPN PIN / Bootstrap regression.

### User decisions required

None.

### User reported

- 🔷 PIN registration over VPN / against the remote management server is still unreliable; LAN registration works.
- 🔷 **2026-11-30:** Not fixed end-to-end — do not treat isolated log wins as closed.

### Success scenario

- On the phone (`org.roojs.argus`), PIN against the VPN registration host (`10.9.188.77:819` or equivalent) completes every time.
- `controller.log` shows `enroll reply ok ArgusSharedSQTServer`, credentials save, and the app reaches the main window without hangs or misleading failures.
- After save, management on **817** connects without unnecessary LAN probe failures when VPN is the intended path (`connect ok hello` / `replied id=1`).

### Current behavior

- On **0.1.72** (management server upgraded)
  - VPN enroll can return `enroll reply ok ArgusSharedSQTServer` (e.g. **07:31:40** phone on `10.9.188.77:819`).
  - User states overall VPN / remote registration is still not dependable.
- Post-save Bootstrap (rotated log **07:34:41**, already registered — not a PIN repro)
  - `GSocketClient` probe to `192.168.254.88` → **Socket I/O timed out**.
  - Next attempt on VPN path → TCP success → `connect ok hello id=1` on **817**.
  - Suggests address ordering / probe timing over VPN matters even when enroll once succeeded.
- **2026-11-30**
  - User asked to close the investigation for now and move on — no product fix landed in this pass.

### Codebase observed behavior

- Enroll — [`shared/Register.vala`](../../shared/Register.vala): `OLLMrpc.Transport.TlsClient`, port **819**, `Offering.enroll`; expects `Argus.Shared.SQT.Server` in `retval`.
- After enroll — [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala): probes saved `address_list` hosts, then TLS `RPC-Daemon.hello` on **817**.
- Android reconnect — [`controller/android/Window.vala`](../../controller/android/Window.vala): same management client on **817**.

### Debugging

#### Current debug output

Phone pull: `adb shell run-as org.roojs.argus cat cache/argusrm/controller.log` (`cache/argusrm/controller.log`).

**VPN enroll on 0.1.72** (same day; enroll accepted — not user-done for whole flow):

```text
07:31:39 … enroll 10.9.188.77:819 android csr …
07:31:40 … enroll reply ok ArgusSharedSQTServer
```

**Post-save connect** (log rotated; no enroll lines — cold start with saved creds):

```text
07:34:45 … Could not connect to 192.168.254.88: Socket I/O timed out
07:34:50 … GSocketClient: Connection successful!
07:34:50 … id=1 method=RPC-Daemon.hello
07:34:50 … connect ok hello id=1
```

#### Debug code added

- [`shared/Register.vala`](../../shared/Register.vala): `GLib.warning` on invalid enroll `retval` (type name + host).
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala): `GLib.warning` on management `rpc.connect` failure.
- [`controller/android/Window.vala`](../../controller/android/Window.vala): `GLib.warning` on reconnect hello failure.

### Proposed fix

⏳ None — parked **2026-11-30**; next work starts with VPN-only PIN repro on **0.1.72+** if reopened.

### Related (closed — not in scope for this ticket)

| Topic | File |
| -------- | ----- |
| Enroll TLS `root parse` / ReplyInputStream | `docs/bugs/done/2026-11-28-FIXED-android-enroll-root-parse.md` |
| Desktop VPN stops after PIN number | `docs/bugs/done/2026-11-24-FIXED-vpn-registration-stops-after-number.md` |
| mDNS / tunnel scan | `docs/bugs/done/2026-11-26-FIXED-vpn-broadcast-tunnel-scan.md` |

### LLM

- 🚫 **Out of scope:** `enroll reply ok GStrv` / **Invalid registration reply** against server **0.1.71** — do not cite when reopening.
- ℹ️ Parked **2026-11-30** at user request; active copy was `docs/bugs/2026-11-30-ISSUE-android-vpn-remote-registration.md`.
- ℹ️ Reopen: copy back to `docs/bugs/` as **⏳** ISSUE if VPN registration regresses.