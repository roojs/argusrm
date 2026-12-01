# Android controller crashes when Take control starts remote desktop

**Status:** ⏳ (2026-12-01 — idle `relay.*` notifications on phone; agent stream retry; tray flash)

### User decisions required

None.

### User reported

- 🔷 On the Android device, trying to take control of RDP crashes pretty much every single time.
- 🔷 After TLS/disconnect work, **Take control** from the phone reaches the RS Windows machine and opens Remote Desktop, but the **Windows tray briefly shows remote control active** (“taken over”) even though the phone never actually has the desktop.

### Success scenario

- Tapping **Take control** on a Windows machine opens the RDP tab, status toasts advance, and the remote desktop renders without the app process dying.
- The signed-in Windows user does not see a false “remote control active” balloon unless this controller is actually viewing the desktop.

### Current behavior

- Device
  - Samsung `SM-S9380`, package `org.roojs.argus`, wireless `adb`.
- Repro (2026-12-01 evening, server **192.168.88.132**, RS Windows agent signed-in share path)
  - Machine → **Take control** → Remote Desktop tab opens.
  - On-screen status stays on **Asked the machine to open Remote Desktop.** for ~90s (or until user leaves).
  - Windows tray may flash **Remote control active** then clear when the session tears down.
  - Leaving the tab (`Relay.stop`) can dump a backlog of `relay.status` / `relay.ticket` / **`relay.ready`** into the client in one read (too late to start the viewer).
  - Server logs show the agent joined the relay and **The machine is about to send the desktop**, then **`The machine could not send the desktop`** at ~90s (attempts 1–3). No `Relay.view` on the server during the wait.
- Earlier repro (pre–JNI/HOME fix)
  - `controller.log` reached **Drawing the desktop in this window.**, then SIGABRT on WinPR `jniVm` during `freerdp_context_new`.

### Codebase observed behavior

- [`controller/tab/Asset/Machine/General.vala`](../../controller/tab/Asset/Machine/General.vala): **Take control** → `Relay.start` → `rdp.open` + **Remote Desktop** tab; `relay.ready` → [`Screen.begin()`](../../controller/Rdp/Screen.vala) → [`Viewer.serve`](../../controller/Rdp/Viewer.vala) → `Relay.view` on second TLS connection.
- [`controller/tab/Rdp.vala`](../../controller/tab/Rdp.vala): `relay.status` / `relay.ready` on main `app.rpc`; steps during `Relay.start` are queued until `open()`, then flushed once — steps **after** `Relay.start` replies need further notifications on the same socket.
- [`OLLMchat/libocrpc/Client.vala`](../../../OLLMchat/libocrpc/Client.vala) (Android probe build on device): after `replied id=N`, phone log often shows **no** `notification relay.*` until the **next** outbound RPC (e.g. `Relay.stop` or another `Relay.start`).
- [`server/Rdp/Relay.vala`](../../server/Rdp/Relay.vala) + [`server/Rdp/Seat.vala`](../../server/Rdp/Seat.vala): agent `Relay.report` → `relay.status` on the controller connection that called `Relay.start`; `relay.ready` when the seat can accept the viewer.
- [`agent/windows/Service.vala`](../../agent/windows/Service.vala): `share.ready` → tunnel → `agent.desktop_active` `(true)` before any controller render ack.
- [`agent/windows/tray/Tray.vala`](../../agent/windows/tray/Tray.vala): `desktop_active` true → balloon immediately.
- [`controller/Rdp/Screen.vala`](../../controller/Rdp/Screen.vala): `context_new` / `configure` on **screen** worker thread (not GTK).
- [`shared/android/freerdp-android.c`](../../shared/android/freerdp-android.c): `JNI_OnLoad` forwards WinPR VM; `argus_android_freerdp_bind` sets `HOME` / XDG from `Context`.

### Debugging

#### Current debug output

Live Take control **19:07:04** / **19:08:54** (phone log UTC+0 `11:07` / `11:08`; server local `19:07` / `19:08`). Pull: `adb shell run-as org.roojs.argus tail cache/argusrm/controller.log`; server `/var/log/argusrm/server.log`.

Phone — last `Rdp.vala` lines after first **Take control** (no further `relay.status` until **Relay.stop** ~107s later):

```text
11:07:04.040363: G_LOG_LEVEL_DEBUG : Rdp.vala:212: relay.status Asking the machine to open Remote Desktop. 0
11:07:04.040474: G_LOG_LEVEL_DEBUG : Rdp.vala:212: relay.status Asked the machine to open Remote Desktop. 0
11:07:04.041316: G_LOG_LEVEL_WARNING : Client.vala:875: probe enroll-read end id=69 pending=[]
```

Server — same session (agent ahead of phone UI):

```text
19:07:04.528002: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine is about to send the desktop. 0
19:08:34.506976: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine could not send the desktop. 1
```

Phone — notifications drained only when starting **Relay.stop** `11:08:51` (includes **`relay.ready`**):

```text
11:08:51.078599: G_LOG_LEVEL_WARNING : Client.vala:1508: probe session=1 notification relay.ticket in_available_after=0 pending=[id=70 Relay.stop (sent 2ms), ...]
11:08:51.078843: G_LOG_LEVEL_WARNING : Client.vala:1508: probe session=1 notification relay.ready in_available_after=0 pending=[id=70 Relay.stop (sent 2ms), ...]
```

#### Debug code added (remove when complete)

- None (thread-start `GLib.message` lines removed 2026-12-01).
- Device still runs **probe** `OLLMrpc.Client` (`probe session=`, `probe enroll-read` warnings) from TLS/assets investigation — useful for RDP notification timing; remove when client fix is verified.

### Proposed fix

#### Phase 1 — Forward `JavaVM` into WinPR when loading argus-controller

- Why: WinPR must have `jniVm` before any `freerdp_*` call on Android; only the loaded library’s `JNI_OnLoad` runs.
- Add `JNI_OnLoad` in [`shared/android/freerdp-android.c`](../../shared/android/freerdp-android.c) that `dlopen`s `libwinpr3.so` and invokes its `JNI_OnLoad(JavaVM*, void*)` with the same VM passed to argus-controller.

#### Phase 2 — Set WinPR `HOME` / XDG dirs from Android `Context`

- Set `HOME`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME` in `nativeBind` from `getFilesDir()` / `getCacheDir()` (same pattern as FreeRDP `android_freerdp.c`).

#### Phase 3 — Early `Relay.report` on signed-in share path (agent)

- Agent: emit `REQUEST_CONNECT_LOCAL_RDP` as soon as `relay_start()` enters the signed-in share path (reduces “stuck before connect” on **other** controllers; server already receives full reports on RS in live repro).

#### Phase 4 — FreeRDP worker thread + addins (controller)

- Run `freerdp_context_new` / `configure` on the `screen` worker thread; `register_addin_provider` on that thread.
- Harden [`shared/android/freerdp-android.c`](../../shared/android/freerdp-android.c); keep [`pair-browse.c`](../../shared/android/pair-browse.c) for NSD only.

#### Phase 6 — Drain inbound RPC notifications after `Relay.start` (Android client) ⏳

- Why (2026-12-01 live): server emits `relay.status` / `relay.ticket` / `relay.ready` on the management TLS socket while the phone UI sits on **Asked the machine…**; those frames are not delivered to [`Rdp.vala`](../../controller/tab/Rdp.vala) until the next `call` (e.g. **Relay.stop**). Without timely **`relay.ready`**, [`Screen.begin()`](../../controller/Rdp/Screen.vala) never runs, **`Relay.view`** never hits the server, agent reports **`RETRY_MACHINE_STREAM`** ~90s later.
- Investigate [`OLLMchat/libocrpc/Client.vala`](../../../OLLMchat/libocrpc/Client.vala) Android read watch / post-reply idle path (same family as enroll-style parse issues on probe builds).
- Target: after any reply, keep reading the TLS stream for notifications until the outbound queue sends the next request; ensure `notification` signal fires on GTK/main loop for `relay.*` without requiring another user RPC.
- Verify: phone `Rdp.vala` logs continue past **Asked the machine…** within ~1s of server lines; server sees `Relay.view`; then exercise Phase 4 FreeRDP path.

#### Phase 5 — Windows tray flashes “taken over” when the phone has no desktop

- Defer `agent.desktop_active` `(true)` until controller render ack (or drop tray balloon until then). Document any new wire in `docs/rpc-commands.md`.

### LLM

- ✔️ Phase 1: JNI forward — no more SIGABRT on `jniVm`.
- ✔️ Phase 2: HOME/XDG in `freerdp-android.c` (`argus_android_freerdp_bind`, from `PairBrowse.nativeBind`).
- 🚫 Ruled out: pthread inherit-sched for old hang (view thread starts; failure was `context_new` on GTK thread).
- 🚫 Ruled out (2026-12-01 RS repro): “agent silent after **Asked the machine**” — server shows full agent `Relay.report` / `Relay.join` sequence; failure is **phone notification delivery** + **no viewer join**, then agent stream retry.
- ℹ️ Correlated repros on device: **19:02:12**, **19:07:04**, **19:08:54** (second tap flushed stale **could not send desktop. 2** from prior drain).
- ℹ️ `docs/bug-fix-process.md`; client change likely **E** cross-repo in OLLMchat unless user approves editing `libocrpc` there in the same pass as Argus probe removal.
- ⏳ **Leading hypothesis:** Android `OLLMrpc.Client` does not process server-pushed notifications on an otherwise idle management connection; RDP is the user-visible symptom; FreeRDP phases matter only after **`relay.ready`** is timely.