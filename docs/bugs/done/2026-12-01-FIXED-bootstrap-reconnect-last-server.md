# Bootstrap: cold start probes every saved server instead of last used

**Status:** ✅ — cold start probes only the saved server with the latest `updated_dt`, and tries `last_host` before the other addresses. **Choose a server** stays on the Settings disconnect path (`prefer` `choose`).

### User decisions required

None.

### User reported

- 🔷 Phone and desktop have multiple registered management servers; on startup the app walks all of them, shows **Choose a server**, and wastes time on stale addresses before the VPN host the user last used.

### Success scenario

- Cold start (`prefer` empty): probe **only** the most recently connected saved server (`updated_dt`), then open it when hello succeeds.
- Within that row, try `last_host` before other `addresses` lines.
- **Choose a server** appears only after explicit disconnect via Settings (`prefer` `choose`), not on every launch.

### Current behavior

- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) `check()` loads all PEM rows and `probe()` with **empty** `prefer` visits every server.
- Every row that answers TCP joins `reached` → **Choose a server** when more than one answers.
- `last_host` column exists in [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) but was never read or written in controller code.
- Phone credentials example: `addresses` `192.168.254.88:817` before `10.9.188.77:817` → long timeouts before VPN.

### Codebase observed behavior

- Startup: [`controller/Application.vala`](../../controller/Application.vala), [`controller/android/Application.vala`](../../controller/android/Application.vala) — `new Dialog.Bootstrap(this)` with no `prefer`.
- Settings disconnect: `new Bootstrap(app, "choose")` — multi-server picker is intentional there.

### Debugging

#### Current debug output

- Phone `06:37` — probe loop alternates `192.168.254.88` timeout and `10.9.188.77` timeout; no `prefer` in log.

#### Debug code added

- None.

### Proposed fix

#### Phase 1 — last server + last host ✔️

- `check()`: when `prefer == ""` and not `choose`, set `prefer` to the saved row with greatest `updated_dt`.
- `probe()`: put `last_host` first in the address list when set.
- `use()`: on successful hello, set `last_host` to the working host and `server.save(client_db)`.

### LLM

- ℹ️ Related: [`2026-12-01-FIXED-android-management-hello-parse-after-enroll.md`](2026-12-01-FIXED-android-management-hello-parse-after-enroll.md) — hello/parse on **817**, fixed with `TlsSession`.