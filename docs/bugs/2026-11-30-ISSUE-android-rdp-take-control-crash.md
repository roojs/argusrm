# Android controller crashes when Take control starts remote desktop

**Status:** ⏳ (2026-12-01 — Android render path; Windows tray flashes active before phone has desktop)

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
  - Samsung `SM-S9380`, package `org.roojs.argus`.
- Repro
  - Connected server → machine → **Take control**.
  - Relay reaches `Drawing the desktop in this window.` in `controller.log`, then the process aborts.
- logcat (`15:50:31`, pid 18074, tid 18108 `GTK Thread`)
  - `SIGABRT` abort message: `winpr_int_assert: ((jniVm))` at `winpr/libwinpr/utils/android.c:winpr_jni_attach_thread:54`.
  - Backtrace: `ConvertUtf8NToWChar` → `freerdp_getApplicationDetailsVendor` → `freerdp_settings_new` → `freerdp_context_new_ex` → `argus_controller_rdp_screen_begin` (`relay.ready` handler).

### Codebase observed behavior

- [`controller/Rdp/Screen.vala`](../../controller/Rdp/Screen.vala): `begin()` spawns the `screen` worker; `configure()` / `context_new()` run on that thread (not GTK).
- [`agent/windows/Service.vala`](../../agent/windows/Service.vala): on `share.ready`, local tunnel opens and broadcasts `agent.desktop_active` `(true)` to `argus-tray` **before** the controller reports `SUCCESS_DESKTOP_RENDERED` (that state is controller-local only; no `Relay.report` from the phone).
- [`agent/windows/tray/Tray.vala`](../../agent/windows/tray/Tray.vala): `agent.desktop_active` `(true)` calls `balloon("Remote control active", …)` immediately.
- WinPR Android (`libwinpr3.so`): global `jniVm` is set in `JNI_OnLoad` inside `libwinpr3.so`. Unicode helpers call `winpr_jni_attach_thread`, which `WINPR_ASSERT(jniVm)`.
- [`shared/android/PairBrowse.java`](../../shared/android/PairBrowse.java): `System.loadLibrary("argus-controller")` loads **only** `libargus-controller.so`. Android does **not** call `JNI_OnLoad` on dependent `.so` files such as `libwinpr3.so` (`nm -D` shows `JNI_OnLoad` exported there but it never runs).
- [`shared/android/pair-browse.c`](../../shared/android/pair-browse.c): had JNI exports for pair browse but no `JNI_OnLoad` to forward the `JavaVM` into WinPR.

### Debugging

#### Current debug output

```text
07:50:30.862322: G_LOG_LEVEL_DEBUG : Rdp.vala:212: relay.status This controller is joining the desktop. 0
07:50:30.917095: G_LOG_LEVEL_DEBUG : Rdp.vala:212: relay.status Drawing the desktop in this window. 0
```

(log ends; next line would be `freerdp_context_new` → abort)

#### Debug code added (remove when complete)

- `GLib.message` before RDP threads in `Screen.vala` / `Viewer.vala` (not reached on current build; crash is earlier on GTK thread).

### Proposed fix

#### Phase 1 — Forward `JavaVM` into WinPR when loading argus-controller

- Why: WinPR must have `jniVm` before any `freerdp_*` call on Android; only the loaded library’s `JNI_OnLoad` runs.
- Add `JNI_OnLoad` in [`shared/android/freerdp-android.c`](../../shared/android/freerdp-android.c) that `dlopen`s `libwinpr3.so` and invokes its `JNI_OnLoad(JavaVM*, void*)` with the same VM passed to argus-controller.

#### Phase 3 — Hang at “Asked the machine to open Remote Desktop” (2026-12-01)

- Phone `controller.log` and server `/var/log/argusrm/server.log` stop after `SUCCESS_ASKED_MACHINE`; no `Relay.join` / `Relay.report` from the Windows agent for ~30s, then controller ANR.
- Share takeover path called `share.start()` with no `Relay.report` until invite ready or failure — UI looked stuck on the last server step.
- Agent: emit `REQUEST_CONNECT_LOCAL_RDP` as soon as `relay_start()` enters the signed-in share path.
- Controller: run `freerdp_context_new` / `configure` on the `screen` worker thread, not the GTK thread (avoids ANR once `relay.ready` arrives).

#### Phase 2 — Set WinPR `HOME` / XDG dirs from Android `Context`

- 2026-11-30 post-JNI fix: no crash; UI appears stuck on **This controller is joining the desktop.**
- `controller.log`: `FAIL_PREPARE_RENDER` ~30ms after `Drawing the desktop…`; no `rdp screen thread starting`.
- logcat: `com.winpr.path.shell: Path KNOWN_PATH_HOME is nullptr` on same timestamp.
- Set `HOME`, `XDG_CONFIG_HOME`, `XDG_CACHE_HOME` in `nativeBind` from `getFilesDir()` / `getCacheDir()` (same pattern as FreeRDP `android_freerdp.c`).

### LLM

- ✔️ Phase 1: JNI forward — no more SIGABRT on `jniVm`.
- ✔️ Phase 2: HOME/XDG in `freerdp-android.c` (`argus_android_freerdp_bind`, from `PairBrowse.nativeBind`).
- 🚫 Ruled out: pthread inherit-sched for this hang (view thread starts; failure is `context_new` on GTK thread).

#### Phase 4 — Take control still aborts on tap (2026-12-01)

- No USB `adb` on build host; APK from 13:34 already exports `JNI_OnLoad` in `libargus-controller.so`.
- Harden WinPR/FreeRDP in [`shared/android/freerdp-android.c`](../../shared/android/freerdp-android.c); keep [`pair-browse.c`](../../shared/android/pair-browse.c) for NSD pairing only. Move `register_addin_provider` onto the `screen` worker thread.

#### Phase 5 — Windows tray flashes “taken over” when the phone has no desktop (2026-12-01)

- **Why:** Signed-in path: `relay_start` → `DesktopShare` invite ready → `Tunnel.open_windows` → `agent.desktop_active` true. Android still fails or aborts shortly after → `relay_stop` → `desktop_active` false. Tray balloon is on the true edge only, so it **flashes**.
- **Primary:** finish Phases 1–4 so the phone reaches `SUCCESS_DESKTOP_RENDERED` (real control; tray stays on).
- **Secondary (UX):** defer `agent.desktop_active` `(true)` until the controller has confirmed render — e.g. controller `Relay.report` `SUCCESS_DESKTOP_RENDERED` on app socket, server forwards to agent (extend `Relay.report` or add `relay.viewer_ready`), then agent broadcasts `desktop_active`. Document in `docs/rpc-commands.md`.
- **Optional quick soften:** tray shows tooltip + Disconnect menu on active, but **no balloon** until the first `SUCCESS_DESKTOP_RENDERED` signal (same gate as above if implemented).