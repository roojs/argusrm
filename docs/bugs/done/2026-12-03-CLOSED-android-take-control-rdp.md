# Android controller Take control does not show the Windows desktop

**Status:** ✅ closed 2026-12-03 — user closed the Android remote-desktop round. The phone can open Take control. It is a gimmick, not a usable desktop. Anything further on the phone is refinement.

### User decisions required

None.

### User reported

- 🔷 Take control of Remote Desktop from the Android controller does not show the Windows desktop.

### Success scenario

- Tapping **Take control** opens the Remote Desktop page and the Windows desktop is drawn in that page.
- The first management connection stays up through `relay.ready` and `Relay.view`.

### Current behavior

- Device
  - Samsung `SM-S9380`, package `org.roojs.argus`, wireless `adb` `192.168.88.145`.
  - Hello on the wire is `argus-controller` `0.1.84`.
- Repro (2026-12-03 16:06 local, server **192.168.88.132**, signed-in Windows share)
  - **Take control** logs status through **Connecting to Windows Remote Desktop on the machine.**
  - About 1.5s later the management socket logs `expected object type byte, got 0x00` and disconnects.
  - The process stays up. There is no tombstone.
  - The phone opens a new management connection (`RPC-Daemon.hello` id=12) and does not call `Relay.start` or `Relay.view` again.
  - The server has already accepted `Relay.ticket` and `Relay.join`, then **The machine is about to send the desktop.**
  - About 90s later **The machine could not send the desktop.** attempts 1, 2, and 3.
- Repro (2026-12-03 17:36 local, same phone, package still the 2026-12-02 install)
  - `Relay.start` id=11, then status through **Asked the machine to open Remote Desktop.**
  - No `available=` line. `Relay.start` is still logged at `TlsSession.vala:228`, which is the library already on the phone.
- Repro (2026-12-03 17:48 local, debug `libocrpc.so` installed 17:42)
  - `Relay.start` id=11. Status through **The desktop data is coming through.**
  - FreeRDP reached TLS, then `CONNECTION_STATE_NLA` failed: `SEC_E_NO_CREDENTIALS`. Log: `md4: NTLM support not available` and `rc4: assistance files with encrypted passwords`.
  - 17:57 rebuild loads an OpenSSL provider for MD4 and RC4. Process log: `ArgusOpenSSL: MD4 yes RC4 yes`.
  - 17:59 Take control stopped at **Asked the machine to open Remote Desktop.** The agent still had the failed tunnel and ignored `relay.start`. `argus-agent` was restarted at 18:01 and connected again (`0.1.93`).
  - `relay.ready` arrived. No `0x00`. No disconnect.
  - Every parse that ran logged `available=0`. When a message followed, `readable=yes` and `peek=` was empty. No peeked byte was ever non-empty.
- Probe run (2026-12-03 16:55, phone, native executable against `192.168.88.244:3389`)
  - The process reached the worker thread and printed `HOME`.
  - The worker aborted before `context_new ok`.
  - WinPR assert: `jniVm` is null in `winpr_jni_attach_thread`. There is no Java VM in this process.
- Probe run (2026-12-03 17:04, phone, app `org.roojs.argus.freerdpprobe`, activity in front, same listener)
  - `JNI_OnLoad` ran and the worker attached. `context_new ok`.
  - TLS to `192.168.88.244:3389` completed.
  - NLA then failed: `SEC_E_NO_CREDENTIALS` (`0x8009030e`) because the OpenSSL legacy provider did not load, so MD4 is missing.
  - With the screen off, the same app's socket was aborted (`ECONNABORTED`) before FreeRDP ran. The activity has to be in front.
- Repro (2026-12-03 18:14 local, same phone, OpenSSL legacy provider already loaded)
  - `Relay.start` was answered. Ticket, join, view, then a short burst of `Relay.write`.
  - FreeRDP parsed the assistance ticket, ignored the certificate, then logged `No credentials provided`, `SEC_E_NO_CREDENTIALS`, `CONNECTION_STATE_NLA`, `ERRCONNECT_CONNECT_TRANSPORT_FAILED`.
  - `freerdp_connect` did not return. There is no `desktop connect failed` line. About 90s later the machine reports that it could not send the desktop.
  - The assistance NUL warning is not the failure. The parse continues.
- Draw check (2026-12-03 17:21, same app, shadow server on this machine port 3391, TLS, no NLA)
  - The phone kept painting 1280×720 frames.
  - The picture is the top-left of this display: the dock, the file list, and the code windows.

### Codebase observed behavior

- [`controller/store/MachineGeneral.vala`](../../controller/store/MachineGeneral.vala) `start_desktop`: one `Relay.start`. Nothing calls it again after reconnect.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) `check_connection`: a drop while off the dashboard selects the dashboard row. The next open connection sets the title and returns. It does not call `Relay.start` for an open screen.
- [`server/Rdp/Relay.vala`](../../server/Rdp/Relay.vala) `start`: when `seat.agent_conn` is already set, it reports **The desktop is already open.**, then writes `relay.ticket` and `relay.ready` without asking the machine again. That shortcut is the 2026-11-30 stale seat.
- [`server/Rdp/Seat.vala`](../../server/Rdp/Seat.vala) `joined`: writes `relay.ready` on `asked`, then clears `asked`. A dropped controller is not a new `asked` until the next `Relay.start`.
- [`OLLMchat/libocrpc/Client/TlsSession.vala`](../../../OLLMchat/libocrpc/Client/TlsSession.vala) idle read after `Relay.start`: `parse()` throws `expected object type byte, got 0x00` and `disconnect()` drops the socket. That byte is not a bin object (`GLib.Type.OBJECT` is `0x50`). The server log has no controller write in that gap.

### Debugging

#### Current debug output

Phone `controller.log` stamps are UTC (`08:06` = 16:06 local). Server `/var/log/argusrm/server.log` is local.

```text
08:06:02.923444: G_LOG_LEVEL_DEBUG : TlsSession.vala:228: id=11 method=Relay.start
08:06:03.095450: G_LOG_LEVEL_DEBUG : Rdp.vala:212: relay.status Connecting to Windows Remote Desktop on the machine. 0
08:06:04.651395: G_LOG_LEVEL_WARNING : TlsSession.vala:297: expected object type byte, got 0x00
08:06:04.652381: G_LOG_LEVEL_DEBUG : TlsSession.vala:188: disconnect socket_path=tcp://192.168.88.132:817 pending=0
08:06:05.373366: G_LOG_LEVEL_DEBUG : TlsSession.vala:228: id=12 method=RPC-Daemon.hello
08:06:05.421951: G_LOG_LEVEL_DEBUG : Session.vala:179: connect ok hello id=12
```

```text
16:06:03.161877: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status Connecting to Windows Remote Desktop on the machine. 0
16:06:04.645858: G_LOG_LEVEL_DEBUG : Connection.vala:389: recv id=0 method=Relay.ticket conn=0x5a0ae1033620
16:06:04.718941: G_LOG_LEVEL_DEBUG : Connection.vala:389: recv id=0 method=Relay.join conn=0x5a0ae05ea3d0
16:06:04.724652: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine is about to send the desktop. 0
16:06:04.759899: G_LOG_LEVEL_DEBUG : SslConnection.vala:168: closing connection 63
16:06:05.523830: G_LOG_LEVEL_DEBUG : Daemon.vala:68: hello argus-controller 1 0.1.84
16:07:34.758542: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine could not send the desktop. 1
16:09:04.084012: G_LOG_LEVEL_DEBUG : Relay.vala:287: relay.status The machine could not send the desktop. 3
```

```text
09:48:14.627620: G_LOG_LEVEL_DEBUG : TlsSession.vala:273: id=11 method=Relay.start
09:48:14.761706: G_LOG_LEVEL_DEBUG : TlsSession.vala:338: idle available=0 readable=yes peek=
09:48:14.762224: G_LOG_LEVEL_DEBUG : Rdp.vala:212: relay.status Connecting to Windows Remote Desktop on the machine. 0
09:48:15.027020: G_LOG_LEVEL_DEBUG : TlsSession.vala:296: reply available=0 readable=yes peek=
09:48:15.027442: G_LOG_LEVEL_DEBUG : Session.vala:339: notification method=relay.ready object_type=
09:48:15.059049: G_LOG_LEVEL_DEBUG : Rdp.vala:212: relay.status Drawing the desktop in this window. 0
09:48:15.140150: G_LOG_LEVEL_DEBUG : Rdp.vala:212: relay.status The desktop data is coming through. 0
```

```text
freerdp probe: using placeholder credentials
freerdp probe: worker home=/data/user/0/org.roojs.argus/files
Abort message: '[pid=11314:tid=00002c33] - [winpr_int_assert]: ((jniVm)) [winpr/libwinpr/utils/android.c:winpr_jni_attach_thread:54]'
```

#### Debug code added (remove when complete)

- Throwaway copy `/tmp/argusrm-android-libocrpc-probe/libocrpc/Client/TlsSession.vala`. Not the OLLMchat tree.
- `read_state` logs buffered byte count, whether the TLS stream is readable, and up to 16 peeked bytes.
- Logged before `parse()` on the reply read, the connect idle, and the post-reply idle, and again in those failure catches.
- Android `libocrpc.so` built from that copy. Controller symbols it imports are all present. Installed 2026-12-03 17:42. The running library contains `available=`.

### Proposed fix

- Follow the Linux assistance connect. No Windows user password. The ticket is the credential.
- Linux FreeRDP 3.14.0 defaults `ExtSecurity` false. Android FreeRDP 3.33.1 defaults it true. `Screen.configure` already sets `NlaSecurity` false. With extended security left on, the phone still offers HYBRID_EX, the server selects NLA, and `authenticate` returns false because the invite is set. That return is `AUTH_NO_CREDENTIALS` on 3.33.
- [`controller/Rdp/Screen.vala`](../../controller/Rdp/Screen.vala) now sets `ExtSecurity` false next to `NlaSecurity`. [`server/vapi/freerdp.vapi`](../../server/vapi/freerdp.vapi) names that setting. `authenticate` is unchanged.
- The Android controller did not rebuild. Pixie `ocrpc.vapi` has no `OLLMrpc.Client.SocketSession`, and `shared/Register.vala` `remove` needs it. The phone APK is the previous controller with `libfreerdp3.so` changed so both `set_bool(ExtSecurity, true)` defaults are false. Installed 2026-12-03 18:28 as `/tmp/argus-controller-apk/ext.apk`. The phone was on the lock screen, so Take control was not run.

#### Offline test app — FreeRDP on the phone

- Its own app, [`tests/freerdp-android-app`](../../tests/freerdp-android-app). Package `org.roojs.argus.freerdpprobe`. Not a page in the controller. Not **Take control**.
- The activity loads `libargus-freerdp-android-probe.so`, which includes [`shared/android/freerdp-android.c`](../../shared/android/freerdp-android.c). That is what gives WinPR a Java VM. A native executable has no VM, and that is the 16:55 abort.
- It loads the phone's FreeRDP the way the controller does.
  - `JNI_OnLoad` in [`shared/android/freerdp-android.c`](../../shared/android/freerdp-android.c) forwards WinPR `jniVm`.
  - `HOME` and the XDG dirs are set before `freerdp_context_new`.
  - `freerdp_context_new` runs on a worker thread, not the process main thread.
- Then it dials the known listener `192.168.88.244:3389`. No management socket. No `Relay.start`.
- Pass
  - The process stays up through `freerdp_context_new`.
  - `freerdp_connect` gets past that startup. A frame, or a clean NLA logon error, both count. `STATUS_LOGON_FAILURE` on this listener is already recorded in `2026-11-26-FIXED-windows-desktop-tcp-reset.md`.
- Fail
  - SIGABRT on WinPR `jniVm` during `freerdp_context_new`. That was the archived crash in `2026-11-30-CLOSED-android-rdp-take-control-crash.md`.
- Listener check, 2026-12-03
  - TCP `3389` on `192.168.88.1`–`254` found one open host: `192.168.88.244`.
  - Negotiation selected protocol `0x00000002` (CredSSP / NLA).

### LLM

- ℹ️ Crash report archived as `2026-11-30-CLOSED-android-rdp-take-control-crash.md`. This file is the open take-control failure.
- ℹ️ `docs/bug-fix-process.md`.
- ℹ️ Stale-seat history: `2026-11-30-FIXED-rdp-relay-stale-seat-and-close-crash.md`. Server log `15:47:40` second `Relay.start` → **The desktop is already open.** → one `Relay.write` → silence.
- 🚫 A second `Relay.start` while `seat.agent_conn` is set. [`Relay.start`](../../server/Rdp/Relay.vala) logs **The desktop is already open.** and returns. That is the stale seat in `2026-11-30-FIXED-rdp-relay-stale-seat-and-close-crash.md`. It is not a step in this fix.
- 🚫 Do not ignore `expected object type byte, got 0x00` inside `TlsSession`.
- ℹ️ Phone clock is ahead of the server log. The `0x00` line is before the server's next controller write (`relay.status` at 16:06:04.673). It is not the `relay.ticket` body.
- ⏳ The first management socket has to stay up through `relay.ready`. The `0x00` read in `Client/TlsSession.vala` is what drops it. That change is in OLLMchat.
- ℹ️ 2026-12-03 LAN check: only `192.168.88.244:3389` accepted TCP. Negotiation response bytes `030000130ed00000123400021f080002000000`. Selected protocol word is `02 00 00 00`.
- 🚫 Do not add a controller page that dials `192.168.88.244`. The FreeRDP check is a throwaway under `tests/`.
- 🚫 Pixiewood, the controller APK, `ArgusApplication`, and `jniLibs` are not part of this test. A 2026-12-03 edit that added an `RdpProbe` activity there was reverted.
- ℹ️ 2026-12-03 16:55 native executable: exit 134, `jniVm` null. 17:04 app run: `context_new ok`, TLS up, NLA `SEC_E_NO_CREDENTIALS` because the OpenSSL legacy provider (MD4) did not load. No desktop.
- ℹ️ 2026-12-03 17:42 `org.roojs.argus` was no longer installed. Installed `/tmp/argus-controller-apk/signed.apk`. `lastUpdateTime=2026-12-03 17:42:56`. The installed `libocrpc.so` contains `idle fail %s`. Saved server data from the previous package was already gone with that package.
