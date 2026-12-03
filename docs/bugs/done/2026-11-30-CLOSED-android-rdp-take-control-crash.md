# Android controller crashes when Take control starts remote desktop

**Status:** ✅ (2026-12-03 — process crash archived. Take control no longer aborts the app.)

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
  - Samsung `SM-S9380`, package `org.roojs.argus`, wireless `adb` `192.168.88.145`.
  - Installed APK `versionName` `0.1.3` / `versionCode` `1027`, `lastUpdateTime` 2026-12-02 19:07.
  - Hello on the wire is `argus-controller` `0.1.84`. Tree `meson.build` is `0.1.92`.
- Repro (2026-12-03 16:06 local, server **192.168.88.132**, signed-in Windows share path)
  - Machine → **Take control** → Remote Desktop tab opens.
  - Phone logs status through **Connecting to Windows Remote Desktop on the machine.**
  - About 1.5s later the management socket logs `expected object type byte, got 0x00` and disconnects.
  - The app process stays up (pid `28859`). No `AndroidRuntime` / `SIGABRT`.
  - Phone reconnects (`RPC-Daemon.hello` id=12) and does not call `Relay.view`.
  - Server has already taken `Relay.ticket` and `Relay.join`, then **The machine is about to send the desktop.**
  - No `Relay.view`. About 90s later **The machine could not send the desktop.** attempts 1, 2, and 3.
- Earlier repro (2026-12-01 evening, same server, same share path)
  - On-screen status stayed on **Asked the machine to open Remote Desktop.**
  - `relay.status` / `relay.ticket` / `relay.ready` arrived only when the next call (`Relay.stop`) ran.
  - Same server ending: join, **about to send the desktop**, then stream retry, no `Relay.view`.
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

2026-12-03 16:06 local. Phone `controller.log` stamps are UTC (`08:06` = 16:06). Server `/var/log/argusrm/server.log` is local. Pull: `adb -s 192.168.88.145:38771 exec-out run-as org.roojs.argus tail cache/argusrm/controller.log`.

Phone — `Relay.start` through the bad byte (no `relay.ticket`, no `relay.ready`, no `Relay.view`):

```text
08:06:02.923444: G_LOG_LEVEL_DEBUG : TlsSession.vala:228: id=11 method=Relay.start
08:06:02.981634: G_LOG_LEVEL_DEBUG : Rdp.vala:212: relay.status Asked the machine to open Remote Desktop. 0
08:06:03.095241: G_LOG_LEVEL_DEBUG : Session.vala:339: notification method=relay.status object_type=
08:06:03.095450: G_LOG_LEVEL_DEBUG : Rdp.vala:212: relay.status Connecting to Windows Remote Desktop on the machine. 0
08:06:04.651395: G_LOG_LEVEL_WARNING : TlsSession.vala:297: expected object type byte, got 0x00
08:06:04.652381: G_LOG_LEVEL_DEBUG : TlsSession.vala:188: disconnect socket_path=tcp://192.168.88.132:817 pending=0
08:06:05.373366: G_LOG_LEVEL_DEBUG : TlsSession.vala:228: id=12 method=RPC-Daemon.hello
08:06:05.421951: G_LOG_LEVEL_DEBUG : Session.vala:179: connect ok hello id=12
```

Server — same take control. Controller conn `0x5a0ae232c730`. Agent app conn `0x5a0ae1033620`. Nothing in this log writes to the controller between the first **Connecting** line and the next **Connecting** line. The phone warning sits in that gap. `closing connection 63` is the phone drop. Hello on the new socket is `0.1.84`.

```text
16:06:03.072820: G_LOG_LEVEL_DEBUG : Connection.vala:389: recv id=11 method=Relay.start conn=0x5a0ae232c730
16:06:03.161877: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status Connecting to Windows Remote Desktop on the machine. 0
16:06:04.645858: G_LOG_LEVEL_DEBUG : Connection.vala:389: recv id=0 method=Relay.ticket conn=0x5a0ae1033620
16:06:04.673710: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status Connecting to Windows Remote Desktop on the machine. 0
16:06:04.677646: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine started the Remote Desktop connection. 0
16:06:04.680529: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine is joining the server. 0
16:06:04.718941: G_LOG_LEVEL_DEBUG : Connection.vala:389: recv id=0 method=Relay.join conn=0x5a0ae05ea3d0
16:06:04.719422: G_LOG_LEVEL_DEBUG : Seat.vala:87: relay.status The machine joined the server. 0
16:06:04.724652: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine is about to send the desktop. 0
16:06:04.759899: G_LOG_LEVEL_DEBUG : SslConnection.vala:168: closing connection 63
16:06:05.523830: G_LOG_LEVEL_DEBUG : Daemon.vala:68: hello argus-controller 1 0.1.84
16:07:34.758542: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine could not send the desktop. 1
16:09:04.080478: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine could not send the desktop. 2
16:09:04.084012: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine could not send the desktop. 3
```

Previous capture, 2026-12-01 **19:07:04** / **19:08:54** (phone log UTC `11:07` / `11:08`; server local `19:07` / `19:08`).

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

#### Phase 6 — Drain inbound RPC notifications after `Relay.start` (Android client)

- 2026-12-01: server `relay.status` / `relay.ticket` / `relay.ready` sat unread until the next `call` (`Relay.stop`). [`Screen.begin()`](../../controller/Rdp/Screen.vala) never ran. Agent then reported **`RETRY_MACHINE_STREAM`** ~90s later.
- 2026-12-03: that stall did not reproduce. `relay.status` reached [`Rdp.vala`](../../controller/tab/Rdp.vala) with no further user RPC, including one frame after the `Relay.start` reply.
- Leave the idle read in [`OLLMchat/libocrpc/Client/TlsSession.vala`](../../../OLLMchat/libocrpc/Client/TlsSession.vala) as the path that now delivers those frames. The live failure is Phase 7.

#### Phase 7 — Management socket dies on a `0x00` type byte before `relay.ready`

- Not this crash. The 2026-12-03 session left the process running.
- Continued in `2026-12-03-CLOSED-android-take-control-rdp.md`. Closed with the remote-desktop round.

#### Phase 5 — Windows tray flashes “taken over” when the phone has no desktop

- Defer `agent.desktop_active` `(true)` until controller render ack (or drop tray balloon until then). Document any new wire in `docs/rpc-commands.md`.

### LLM

- ✔️ Phase 1: JNI forward — no more SIGABRT on `jniVm`.
- ✔️ Phase 2: HOME/XDG in `freerdp-android.c` (`argus_android_freerdp_bind`, from `PairBrowse.nativeBind`).
- 🚫 Ruled out: pthread inherit-sched for old hang (view thread starts; failure was `context_new` on GTK thread).
- 🚫 Ruled out (2026-12-01): “agent silent after **Asked the machine**” — server shows full agent `Relay.report` / `Relay.join`.
- 🚫 Ruled out (2026-12-03): process crash / WinPR `jniVm` on this APK. pid `28859` stayed up. logcat had no `DEBUG` tombstone.
- 🚫 Ruled out (2026-12-03): Phase 6 idle stall. Status frames were dispatched before the bad byte. `relay.ready` never got a chance to arrive.
- ℹ️ 2026-12-01 device repros: **19:02:12**, **19:07:04**, **19:08:54**.
- ℹ️ 2026-12-03 device repro: phone UTC **08:06:02** `Relay.start`, server local **16:06:03**. Wireless adb `192.168.88.145:38771` (mDNS `adb-R5CY134DA0W-LrNhQc`).
- ℹ️ `docs/bug-fix-process.md`. The bad byte is read in OLLMchat `libocrpc` `Client/TlsSession.vala` (`Bin/Stream.vala` throws it). A code change there is cross-repo.
- ✅ 2026-12-03: user archived the crash. That session did not SIGABRT.
- ℹ️ Take control on the phone is closed in `2026-12-03-CLOSED-android-take-control-rdp.md`.
