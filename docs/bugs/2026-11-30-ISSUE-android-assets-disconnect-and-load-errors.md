# Android controller: post-enroll bin parse desync, Assets loads, reconnect storm

**Status:** ⏳ — **Phase 0 verified** on device (probe v8); **upstream fix for review only** — see OLLMchat [`2026-12-01-ISSUE-android-client-tls-enroll-style-read.md`](../../../OLLMchat/docs/bugs/2026-12-01-ISSUE-android-client-tls-enroll-style-read.md) (**no OLLMchat product edit until approved**).

**Related (same underlying TLS/bin behaviour):** [`2026-12-01-ISSUE-android-management-hello-parse-after-enroll.md`](2026-12-01-ISSUE-android-management-hello-parse-after-enroll.md)

**Not this bug:** [`2026-11-30-ISSUE-android-rdp-take-control-crash.md`](2026-11-30-ISSUE-android-rdp-take-control-crash.md)

### User decisions required

None.

### User reported

- 🔷 After **first PIN registration** on the phone, management on **817** is most unstable; opening **Assets** often fails (`Could not list machines`, **OS version**, package lists, etc.).
- 🔷 Bootstrap **login may need several retries** (hello parse garbage) before the main window opens.
- 🔷 Shortly after a “good” connect, **requests stop working**; reconnect loops with hellos failing on random root bytes (`0x00`, `0x7D`, `0x40`, …).
- 🔷 Navigating **back** / **Reconnect** UX issues (offline dialogs while disconnected) — separate fix phases below.
- 🔷 Device: Samsung `SM-S9380`, `org.roojs.argus`, server **192.168.88.132**, probes on LAN.

### Success scenario

- Enroll on **819** → Bootstrap **817** hello on **first try** (no bogus root-byte parse on hello).
- **Assets → Machines** loads fleet (`SystemInfo.list`) and deeper tabs (`DebPackages`, `OsVersion`, …) on the **first** stable session without bin parse disconnect.
- Transient TLS glitch: Dashboard **Offline** / **Reconnecting…**, no modal store errors while `!rpc.connected`; **5 s** auto-reconnect restores hello.
- Reconnect does not queue loads ahead of hello on a broken session (UI discipline).

### Investigation summary (2026-12-01)

| Question | Answer |
|----------|--------|
| Server refusing / no cert? | **No** — enroll OK; `SystemInfo.list` handler runs and **`ssl reply flush ok`** on traced repros. |
| Broken SQL / empty fleet data? | **No** — isolated device probe (`argus-debpackages-android-list-probe`) repeats hello + lists **OK**. |
| Wrong RPC queue order on wire? | **Rare on first failure** — first `SystemInfo.list` break often had **only that id** pending; later reconnects show **queue depth** while hello `(wait)` but hello still sends first. |
| Server never answers `SystemInfo.list`? | **Disproved** on **10:31** repro — phone **`replied id=4`** in ~25 ms; server **`rows=2 replying`** + flush ok. |
| What actually fails? | Android **`OLLMrpc.Client`** root parse sees **wrong first byte** (`0x00`, `0x61`, `0x40`, `0x31`, `0x0B`, …) with **`in_available=0`** — often **ASCII from inside a bin payload** or **empty read**, not a valid `Response` object tag (`0x50`). |
| When vs server reply? | Example **`DebPackages.list` id=5**: phone parse fail **~37 ms before** server **`ssl reply begin id=5`** — client not failing on a truncated server body; **parse ran too early / stream offset wrong**. |
| Second client on 817 in server logs? | **Ignore** — other `conn=` traffic is unrelated; fix targets **phone `OLLMrpc.Client` parse on TLS**, not multi-session policy. |

**Leading hypothesis:** Android **TLS + `GLib.IOChannel` socket watch + `Bin.Stream` drain** loses message boundaries after enroll or after a large list reply; parse treats **mid-message bytes** as a new root `Response`. **Not** Argus store logic or missing `SystemInfo.list` handler.

**Secondary amplifier:** After disconnect, UI still queues **`Task.all_targets` / `Agent.list`** as soon as `connected` flips true; reconnect storm worsens UX (see Phase 4).

### Codebase observed behavior

- **Client (shipped + probe)** — [`OLLMchat/libocrpc/Client.vala`](../../../OLLMchat/libocrpc/Client.vala): one request on wire at a time; `disconnect()` clears pending/bin/TLS; `connect()` early-returns if `connected` (watch for stale state — **not seen** in logs yet). Android uses socket **read watch** on fd; TLS on `DataInputStream`.
- **Throwaway probe** — `/tmp/argusrm-android-libocrpc-probe/libocrpc/` (`Client.vala`, `Bin/Stream.vala`): `probe session=`, `tail=`, queue depth warnings. Copy `libocrpc.so` → [`argus-pixiewood`](../../../argus-pixiewood) `jniLibs` + pixie; `gradlew assembleDebug`; `adb install -r app-arm64-v8a-debug.apk`.
- **Isolated test** — [`tests/debpackages-android-list-probe.vala`](../../tests/debpackages-android-list-probe.vala): same chain as Assets, **no Gtk** — passes on device.
- **Bootstrap** — [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala): post-enroll `use()` dial host; hello retries on parse fail.
- **Android reconnect** — [`controller/android/Window.vala`](../../controller/android/Window.vala): `rpc.disconnect()` then `connect.begin(hello)` every 5 s; does not pause store loads.
- **Stores** — [`controller/store/SystemInfo.vala`](../../controller/store/SystemInfo.vala), Assets tabs: immediate `failed` dialogs, no offline guard.
- **Server trace (temporary)** — [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala) `write()` + `stop()`; [`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala) pre-reply log. Remove when closed.

### Correlated repros

#### A — Phone **10:26** / server **18:26** (first clean probe APK + server trace)

- Enroll OK → hello **id=1** OK → `ScriptRepository` / `Distributable` OK.
- **`SystemInfo.list` id=4** → **`0x00`**, `pending=[id=4 only]`.
- Server: **`recv id=4`** then **`closing connection 51`** ~12 ms later — **before** server trace had `SystemInfo.list … replying` lines (older server build).

#### B — Phone **10:31** / server **18:31** (server trace + probe APK; login retries)

**Post-enroll hello retries**

```text
# phone — Bootstrap hello fails then succeeds
10:31:15  hello → root 0x00
10:31:19  hello → root 0x7D
10:31:20  hello → root 0x18
10:31:21  hello id=1 → connect ok

# server — same windows, example first attempt (conn=0x5afae5afdc70)
18:31:15  recv id=1 hello → ssl reply begin/flush id=1
18:31:15  closing connection agent_id=52 conn=0x5afae5afdc70  (~3 ms after flush; client already aborted)
```

**Stable conn `0x5afae5b76450` (phone)**

| id | method | Phone | Server |
|----|--------|-------|--------|
| 1–3 | hello, ScriptRepository, Distributable | OK | flush ok |
| **4** | **SystemInfo.list** | **`replied id=4`** ~25 ms | **`rows=2 replying`**, flush ok |
| **5** | **DebPackages.list** | send 10:31:34.124, fail **`0x61`** 10:31:34.495 | recv 18:31:34.253; **reply begin 34.532** (~279 ms query); closing same conn during id=5 flush |
| — | reconnect | hello 6 OK; **Task.all_targets** fail **`0x40`** | flush id=7 then close new conn |

**Note:** Other server `conn=` lines are **not** part of this investigation.

#### D — Phone **10:37** / server **18:37** (clean app restart; Bootstrap never opens main window)

- Enroll **10:37:26** OK → management **`10.9.188.9:817`** ~8 s later.
- **Seven** hello attempts: each **`0x0B`**, **`head_sent_ms` ~215–241**, `in_available=0`; Bootstrap **management hello failed**.
- Server **`ssl reply begin/flush id=1`** on phone `conn=` **after** client parse abort on same attempts (e.g. phone fail **35.418**, server recv hello **35.444**).

#### C — Earlier windows (same device)

- **09:05 / 17:05:** hello retry OK; **`SystemInfo.list` `0x31`** (`'1'`).
- **08:30:** post-enroll hello **`0x0B`** (see hello-parse doc).
- **16:06 (11-30):** enroll OK; phone Assets **`OsVersion.list`** then EOF on server — see historical block below.

### Parse-failure byte patterns (phone `controller.log`)

| Byte | ASCII | Typical RPC context |
|------|-------|---------------------|
| `0x00` | NUL | Empty / EOF at root; early hello post-enroll |
| `0x0B` | — | `G_TYPE_UINT64` tag (hello mis-read) |
| `0x18` | — | Flaky hello |
| `0x7D` | `}` | JSON/bin string interior? (hello) |
| `0x31` | `1` | After hello OK, list parse |
| `0x61` | `a` | **DebPackages** while server still building reply |
| `0x40` | `@` | **Task.all_targets** after reconnect |

### Debugging

#### Pull logs

```bash
adb shell run-as org.roojs.argus cat cache/argusrm/controller.log
grep -E 'probe session|probe bin parse|SystemInfo|DebPackages|management hello' …
grep -E 'SystemInfo\.list|ssl reply|closing connection agent_id|recv id=' /var/log/argusrm/server.log
```

Match **RPC id** and **`conn=%p`** between phone and server (phone local +8 h = server in these repros).

#### Phone probe lines (APK with `/tmp/…/libocrpc.so`)

| Prefix | Meaning |
|--------|---------|
| `probe session=N transport open` | New TCP/TLS session |
| `probe session=N connect skipped already connected` | Stale `connect()` no-op |
| `probe session=N queue depth=…` | Extra RPCs queued |
| `build=android-tls-poll-vN` | Throwaway libocrpc probe generation |
| `probe parse defer schedule` / `probe parse skip once after send` | v5: timer defer + no parse on send wake |
| `probe bin parse root reject … tail=` | Failure byte + buffered tail |
| `management auto-reconnect page=…` | Needs **full** controller rebuild (not libocrpc-only APK) |

#### Server trace lines (rebuild argusrm server)

| Prefix | Meaning |
|--------|---------|
| `SystemInfo.list … replying` | Handler reached `request.reply` |
| `ssl reply begin id=N conn=…` | Outbound `Response` write started |
| `ssl reply flush ok id=N` | Flush completed |
| `closing connection agent_id=… conn=…` | `SslConnection.stop()` |

**Interpretation:** `recv id=N` → **`… replying`** → **`begin`/`flush ok`** → client should see `replied id=N`. Parse fail **before** `begin` on server → **client-side stream/timing**, not slow handler.

#### Debug code added (remove when closed)

- [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala) — `ssl reply begin/flush ok`; `closing connection … conn=%p`.
- [`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala) — replying / not-a-controller warnings.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) — `management auto-reconnect page=…`.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) — `management hello`, `post-enroll management` (`GLib.debug`).
- `/tmp/argusrm-android-libocrpc-probe/libocrpc/` — probe `Client.vala`, `Bin/Stream.vala` (do **not** commit; delete when done).

#### Historical debug output (2026-11-30)

```text
# server 16:06
enroll ok → hello → SystemInfo.list → OsVersion.list → Unexpected early end-of-stream
# phone — parallel Agent.list on other session; stable phone session ~16:07:52+
```

### Proposed fix (phased)

Investigation **Phase 0** continues before libocrpc product change.

#### Phase 0 — Android TLS read path (blocker) ✔️ verified (probe); product ⏳

- **Repro:** enroll → connect / Assets on phone.
- **Fix shape:** same as enroll — **`ReplyInputStream`**, blocking socket, **no** socket-fd parse-on-wakeup; **read loop after each send** until that RPC completes (throwaway probe **v8**, user confirmed stable).
- **Product:** proposal in OLLMchat **`docs/bugs/2026-12-01-ISSUE-android-client-tls-enroll-style-read.md`** — review before merge; Argus Pixie pin after OLLMchat ships.
- **Probe history (rejected approaches):** ms defer (v4–v7), peek gate (v6), pollable-only (v2–v3) — details in **LLM** / earlier log grep notes.
- **Hypothesis tests:** read from **TLS input stream** vs socket fd readiness; ensure no parse until complete frame; compare desktop controller same server.
- **🚫** Do not merge `ReplyInputStream` hacks without proof (see hello-parse doc).

#### Phase 1 — Correlation / environment

- ✔️ Server delivers `SystemInfo.list` on traced repro **B**.
- ⏳ Confirm dual controller (`afd140`) eliminated or benign.
- ⏳ Map `closing connection agent_id=52` immediately after flaky hello flush (client abort vs server policy).

#### Phase 2 — Offline UX (store dialogs while down)

- Guard `Notice` in Assets stores when `!app.rpc.connected` or `reconnecting`.

#### Phase 3 — Transient retry (post-enroll only)

- Bounded transport retry on `SystemInfo` / `MachineGeneral` first load after bootstrap.

#### Phase 4 — Reconnect / load gating

- Do not `call.begin` from stores while `reconnecting` or until hello completes after `connect.begin`.
- Session epoch for stores on disconnect.

### Open questions (in scope)

- Why does root `parse()` run on Android with a lone **`0x0B`** (~**220 ms** after hello send) while hello response is not yet a complete bin `Response`?
- Why does parse sometimes run **before** server **`ssl reply begin`** for the same RPC id (timestamp correlation on **10:37** / **10:36** Bootstrap loops)?
- After a good list reply, does the TLS/`DataInputStream` offset drift on the next message (`0x61`, `0x40`, …)?

### LLM / pointers

- ℹ️ [`docs/bug-fix-process.md`](../bug-fix-process.md), [`docs/rpc-commands.md`](../rpc-commands.md).
- ℹ️ [`done/2026-11-22-CLOSED-android-controller-offline-reconnect.md`](done/2026-11-22-CLOSED-android-controller-offline-reconnect.md); [`done/2026-11-22-CLOSED-android-debpackages-disconnect.md`](done/2026-11-22-CLOSED-android-debpackages-disconnect.md).
- ℹ️ Post-enroll dial host: [`2026-12-01-ISSUE-android-management-hello-parse-after-enroll.md`](2026-12-01-ISSUE-android-management-hello-parse-after-enroll.md) Phase 2 ✔️.
- 🚫 Masking with silent retries without fixing parse desync.