# Android controller: Assets load errors, disconnect UX, and reconnect loop after registration

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Keep `2026-11-30-ISSUE-android-rdp-take-control-crash.md` open; this is a **separate** Android controller pass after registration/login succeeded.
- 🔷 Open **Assets** right after connect → dialog **could not load OS version** (or equivalent).
- 🔷 First attempt after registration may be flaky; should retry a couple of times before surfacing an error.
- 🔷 Navigating **back** leaves the app **disconnected**; **Reconnect** does not seem to recover (nothing happens).
- 🔷 While **offline**, the app still shows **Could not list machines** (and similar store failure dialogs) instead of landing on **Dashboard** with **Offline** / **Reconnecting…** only.
- 🔷 Multiple related symptoms; track here as one investigation with separate fix phases.

### Success scenario

- After PIN registration and management `hello`, opening **Assets → Machines** loads the fleet grid without error dialogs on a healthy TLS session.
- Selecting a machine loads **General** (including OS version) without **Could not load OsVersion.list** on the first good connection.
- A transient RPC or TLS glitch retries briefly; the user does not get an error dialog for a failure that auto-reconnect would fix.
- When the management session drops, the UI returns to **Dashboard**, shows **Offline** or **Reconnecting…**, and **Reconnect** (or the 5 s auto-retry) restores **hello** without modal **Could not list machines** notices.
- **Back** from a deep page does not leave the controller stuck offline with a dead **Reconnect** button.

### Current behavior

- Session (2026-11-30 ~16:06 local, server **0.1.72**, Android controller **0.1.72**, `SM-S9380` / `org.roojs.argus`)
  - PIN enroll on server **819** succeeds (`enroll reply ok`).
  - Opening **Assets** aligns with server receiving `SystemInfo.list`, `Agent.list`, then **`OsVersion.list`**, after which the phone TLS session ends (**Unexpected early end-of-stream** on the server).
  - User sees a load failure (reported as OS version; code heading is **`Could not load OsVersion.list`** or **`Could not list machines`** depending on tab/selection).
- Reconnect storm (~16:06–16:07)
  - Repeated `RPC-Daemon.hello` from the phone (`argus-controller 1 0.1.72`) with **`connection write error: Connection reset by peer`** immediately after `hello` on several attempts.
  - Stable session from ~**16:07:52** onward (`hello`, `SystemInfo.list`, full `MachineGeneral` chain including `OsVersion.list` all complete on one connection).
- UX (user-reported, not fully correlated in logs yet)
  - **Back** → disconnected; **Reconnect** appears inert.
  - Failure **Notice** dialogs while the title already shows **Offline**.
- Separate issue (unchanged)
  - RDP **Take control** crash remains in `2026-11-30-ISSUE-android-rdp-take-control-crash.md`.

### Codebase observed behavior

- [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala)
  - On map, calls `store.load()` → `SystemInfo.list`; `failed` presents `Argus.Shared.Notice` with heading **Could not list machines** (no `rpc.connected` guard).
- [`controller/tab/Asset/Machine/General.vala`](../../controller/tab/Asset/Machine/General.vala)
  - `MachineGeneral.load` chain includes `OsVersion.list`; `failed` heading **Could not load OsVersion.list** (user may read as “OS version”).
- [`controller/store/MachineGeneral.vala`](../../controller/store/MachineGeneral.vala)
  - Single attempt per section; transport `catch` or `response.error` fires `failed` immediately (no retry).
- [`controller/android/Window.vala`](../../controller/android/Window.vala)
  - `check_connection()` every 1 s: when disconnected, switches sidebar to **dashboard** if `was_connected` and current page ≠ dashboard.
  - Auto-reconnect: `rpc.disconnect()` then `connect.begin(hello)` every 5 s; title **Offline** / **Reconnecting…**; dashboard **Reconnect** button.
  - Does not cancel in-flight store loads or suppress tab failure dialogs when offline.

### Debugging

#### Current debug output

Server — `/var/log/argusrm/server.log` (enroll + Assets + drop):

```text
16:06:04.089324: enroll android controller true pin 6
16:06:04.094633: enroll reply ok cert 1009 …
16:06:06.602217: hello argus-controller 1 0.1.72
16:06:06.602266: connection write error: … Connection reset by peer
16:06:09.808493: recv … SystemInfo.list
16:06:10.867300: recv … OsVersion.list
16:06:10.870269: Unexpected early end-of-stream
16:07:09.575045: connection write error: … Connection reset by peer   (repeated ~4 s during reconnect loop)
16:07:52.729562: hello argus-controller 1 0.1.72
16:07:54–55: SystemInfo.list, Agent.list, OsVersion.list, … (all on stable conn)
```

Phone — `~/.cache/argusrm/controller.log` (synced from device; same session):

```text
16:06:04.096035: id=332 method=Agent.list → replied
16:06:06–16:06:11: Task.all_targets / Agent.list on stable ids (desktop/other session parallel)
(gap: no client-side log lines for phone hello / SystemInfo / OsVersion on the dropped phone conn)
16:07:52+ : stable management session; later RDP exercise in same file
```

#### Debug code added (remove when complete)

None.

#### 2026-12-01 — phone **09:05**, server **17:05** (`0.1.73`, enroll then UI open)

```text
# phone controller.log
09:05:49.504865: hello id=1 → expected object type byte, got 0x00 → disconnect
09:05:50.505109: hello id=1 → connect ok (retry)
09:05:50.597066: ScriptRepository.list, Distributable.list → replied
09:05:56.402769: SystemInfo.list id=4 → expected object type byte, got 0x31 → disconnect
09:05:56.531011: hello id=5 → connect ok (auto-reconnect)

# server /var/log/argusrm/server.log
17:05:50.602908: recv id=1 RPC-Daemon.hello … 0.1.73
17:05:56.504691: recv id=4 SystemInfo.list
17:05:56.510582: closing connection 48
```

Login/enroll path OK; session drops on first **large** list reply parse (`0x31` ≈ ASCII `'1'`), not only on hello.

### Proposed fix

Investigation first; phases may split into separate commits once root cause is pinned.

#### Phase 1 — Correlation: why TLS drops during Assets load (phone conn)

- **Why:** Server shows `OsVersion.list` then immediate EOF; client may call `disconnect()` from `check_connection()` while RPCs are in flight, or a second controller session may reset the phone (dual-session hypothesis from `2026-11-22-CLOSED-android-debpackages-disconnect.md`).
- **Steps:** With only the phone connected, repro Assets once; pull `adb shell run-as org.roojs.argus cat cache/argusrm/controller.log`; match RPC ids to server `recv` lines; note whether auto-reconnect `disconnect()` overlaps `SystemInfo.list` / `OsVersion.list`.

#### Phase 2 — Offline UX: no store failure dialogs when management is down

- **Why:** User should see Dashboard + **Offline** / **Reconnecting…**, not **Could not list machines** while `!app.rpc.connected`.
- **Investigate:** Shared helper or guard at `Notice.present` sites on Assets stores (`SystemInfo`, `MachineGeneral`, …) on Android (or all controllers).

#### Phase 3 — Transient load retry (first-open after registration)

- **Why:** User expects 2–3 retries before an error dialog when the session is still settling after enroll/`hello`.
- **Investigate:** Small bounded retry in `MachineGeneral.load_section` and/or `SystemInfo.load` on transport errors only (not server business errors); align with desktop if a pattern exists.

#### Phase 4 — Reconnect / back navigation

- **Why:** User reports **Reconnect** dead after **back** while offline; may be `reconnecting` / `was_connected` / `next_reconnect` state or UI not on dashboard when reconnect runs.
- **Investigate:** Trace `check_connection()` and sidebar **back** / `chosen` signals when leaving Assets or machine detail; verify manual **Reconnect** and title tap set `next_reconnect = 0`.

### LLM

- ⏳ **Open** — separate from RDP JNI crash (`2026-11-30-ISSUE-android-rdp-take-control-crash.md`).
- ✔️ Server log proves enroll OK and `OsVersion.list` interrupted by client drop at **16:06:10**; later stable load at **16:07:55** on same build.
- 💩 Dual active controller TLS sessions (desktop + phone) may explain reset-by-peer on hello reply; confirm by reproducing with desktop controller quit.
- 💩 `check_connection()` calling `rpc.disconnect()` during in-flight lists may surface false `failed` signals — correlate timestamps on next repro.
- ℹ️ `docs/bug-fix-process.md`, `docs/rpc-commands.md` — `SystemInfo.list`, `OsVersion.list`.
- ℹ️ Prior art: `docs/bugs/done/2026-11-22-CLOSED-android-controller-offline-reconnect.md` (5 s reconnect applied); `docs/bugs/done/2026-11-22-CLOSED-android-debpackages-disconnect.md` (session desync).
- 🚫 Do not mask failures with silent swallow; retries and dialog suppression only when definitively offline or superseded epoch.