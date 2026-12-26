# Android controller loops Connecting and disconnected after returning from another app

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Testing on mobile yesterday, to a server over VPN.
- 🔷 Connects fine normally.
- 🔷 Switch to another app.
- 🔷 Go back to Argus controller.
- 🔷 Get connecting.
- 🔷 Tries for a short time.
- 🔷 Then flickers back.
- 🔷 Then says disconnected again.
- 🔷 This repeats forever.
- 🔷 See if we can replicate this on the emulator.
- 🔷 Try a normal connection first. The emulator is set up with this machine.
- 🔷 Try airplane mode while the controller is off, to emulate a disconnect.
- 🔷 Better kill the emulator. Come up with a debug and fix plan.
- 🔷 I did not mean kill the whole emulator, just the app.
- 🔷 I have restarted it. You need to prove the fixes.
- 🔷 Is there any way to test this without a full rebuild of the RPC layer. That is a big hassle.
- 🔷 Can we write a temporary session layer fix and make sure it works first.
- 🔷 That is not success. It took ages for the connection to come back up. Can we investigate.
- 🔷 Whatever that did, it broke initial connecting. That should try all the connections one at a time, then try three or so times. It is now just stuck on one.
- 🔷 Eventually it connected at boot.
- 🔷 Have we solved the slow boot as well.
- 🔷 A 68 second boot is not acceptable.
- 🔷 Leave this fix in.
- 🔷 Create a bug in OLLMchat.
- 🔷 Bump a release.
- 🔷 Close the Android bug. Assume it was fixed.
- 🔷 Close of android loops.

### Success scenario

- After a normal connect, leaving the Android controller and returning keeps the same session, or reconnects once and stays up.
- After airplane mode drops the link and **Reconnect** is tapped, Dashboard loads and stays up.
- The window does not alternate Connecting and disconnected in a loop.
- Server log has no `name-ref token` alias mismatch on that resume.
- The emulator run records whether that loop appears.
- After resume hello succeeds, the wait overlay clears and Dashboard is usable without a long extra wait.

### Current behavior

- What you said
  - Mobile controller connected over VPN.
  - After switching away and back, it showed connecting, tried briefly, flickered, then disconnected.
  - That cycle repeated forever.
  - Asked to try the same on the emulator.
  - Asked to try a normal connection first. The emulator is set up with this machine.
  - Asked whether switch apps then back had been tried.
  - Asked to try airplane mode while the controller is off, to emulate a disconnect.
  - Asked to kill the emulator and write a debug and fix plan.
  - Said the kill should have been the app, not the emulator.
  - Restarted the emulator and asked to prove the fixes.
  - Asked whether this can be tested without a full RPC rebuild.
  - Asked for a temporary session layer fix, then proof that it works.
  - Said that was not success because the connection took ages to come back, and asked to investigate.
  - Said the debug APK broke initial connecting. It should try all connections one at a time, then try three or so times. It was stuck on one.
  - Said it eventually connected at boot.
  - Asked whether the slow boot had been solved as well.
  - Said a 68 second boot is not acceptable.
  - Asked to leave this fix in, create a bug in OLLMchat, and bump a release.
- Tool calls
  - `adb devices -l`
  - `adb -s emulator-5554` package, focus, ping, screenshot, and `controller.log`
  - `KEYCODE_HOME`, wait 8 seconds, then bring `org.roojs.argusrm_controller` back
  - HOME, `cmd connectivity airplane-mode enable`, return, then airplane-mode disable, then tap **Reconnect**
  - After the emulator restart: `adb devices -l`, package version, pid, focus, and `controller.log`
  - `ninja -C build controller/argusrm-controller`
  - `packaging/android/build-apk.sh`
  - `adb -s emulator-5554 install -r` of the 0.1.163 APK
  - Launch, HOME, airplane mode, **Reconnect**
  - After the delay report: HOME for 8 seconds, return, screenshot, `controller.log`, `/var/log/argusrm/server.log`
  - Debug APK rebuild, install, force-stop, launch, screenshot while Connecting stayed up, then HOME resume after Dashboard appeared
  - Phase 4 APK rebuild, install, force-stop, launch, HOME resume, then a second APK with the temporary debug removed
- Observable outcome
  - Installed controller is now **0.1.163**. Pixie `ocrpc` stayed 1.4.28.
  - First launch after install reached Dashboard **fastboy**, Assets **1**, **1 Ubuntu**, Critical **2**, Warnings **1**.
  - HOME drop logged `disconnect`, then `RPC-Daemon.resume` id=10. Server log has no alias mismatch. A later `event.agent` `action=connected` parsed.
  - After that HOME resume, the wait overlay stayed on **The server went away. Trying to connect**.
  - Airplane mode while backgrounded failed three dials. Dashboard hid the tiles and showed **Reconnect**.
  - After network restore, **Reconnect** sent one `RPC-Daemon.resume` id=13. Hello succeeded. Server log has no alias mismatch. Dashboard tiles returned. A later `event.agent` `action=connected` parsed.
  - The hello / `is_bulk_open` / early-end-of-stream loop did not appear.
  - After that **Reconnect**, the same wait overlay stayed up.
  - Resume hello id=13 succeeded. `Offering.is_bulk_open` id=14 replied about two minutes later. The overlay then cleared.
  - A later HOME resume hello id=15 succeeded. The overlay was still up about 10 seconds later. `Offering.is_bulk_open` id=16 replied about 31 seconds after hello. The overlay then cleared.
  - Debug APK boot tried `192.168.0.91`, timed out, then opened `10.0.3.1`. Hello id=1 succeeded. The Connecting page stayed on **Opening 10.0.3.1…** with the seconds clock still counting. Dashboard appeared about 83 seconds after hello.
  - After that boot, HOME resume hello id=10 succeeded. The wait overlay stayed up. About 4 seconds later `link` became `UP` and `Offering.is_bulk_open` replied.
  - After the invoke hop, boot hello succeeded and `ScriptRepository.list` started about 0.5 seconds later. Dashboard **fastboy** was up. HOME resume hello then `Offering.is_bulk_open` replied in the same second. The wait overlay was gone.
  - On the earlier 0.1.159 run, **Reconnect** looped hello / `is_bulk_open` / early-end-of-stream, and the server logged `name-ref token 10 alias mismatch`.

### Codebase observed behavior

- [`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) sets `allow_resume = true`. Current tree sets `allow_reconnect = false`. Commit `61eb0a0` on 2026-12-25 wrote that false. The installed 0.1.159 APK still takes the library redial path: HOME abort starts TCP with no `disconnect` line.
- [`controller/Session.vala`](../../../controller/Session.vala) `disconnect` calls `base.disconnect()`, then starts `attempt` while `watching` is true. `attempt` calls `disconnect` again, then `connect`.
- Same file `attempt` sets `link` to `UP` only after `yield connect` returns.
- Same file `connect` runs the hello wait on the Dex pool, then hops an idle onto `MainContext.default()` to finish the window-thread promise.
- [`controller/android/Window.vala`](../../../controller/android/Window.vala) `show_link` hides the wait overlay only when `link` is `UP`. That same branch starts `check_bulk_open`.
- [`controller/android/Window.vala`](../../../controller/android/Window.vala) `check_bulk_open` sends `Offering.is_bulk_open` after the window attaches the session. That is the first call after a successful resume on **Reconnect**.
- [`../../../../OLLMchat/libocrpc/Client/TlsSession.vala`](../../../../OLLMchat/libocrpc/Client/TlsSession.vala) `connect` stashes `this.bin` into `resume_bin` only when `resume_bin` is still null, then `wire_bin` allocates a fresh stream for `RPC-Daemon.resume`.
- Same file `disconnect` sets `this.bin = null` and does not copy that stream into `resume_bin`.

```vala
			this.read_channel = null;
			this.bin = null;
			this.input = null;
			this.output = null;
```

- [`../../../../OLLMchat/libocrpc/Client/SocketSessionBase.vala`](../../../../OLLMchat/libocrpc/Client/SocketSessionBase.vala) `disconnect` also sets `this.bin = null` with no stash.
- Same file `socket_lost` redials with `connect` while `allow_reconnect` is true, and leaves `bin` in place. After three failed redials it calls `disconnect`. When `allow_reconnect` is false it calls `disconnect` at once.
- [`../../../../OLLMchat/libocrpc/Client/Session.vala`](../../../../OLLMchat/libocrpc/Client/Session.vala) `finish_hello` restores `resume_bin` only when the offered UUID matches and `resume_bin` is not null. It then sets `resume_bin` null.

```vala
				if (offered != "" && offered == daemon.session_uuid && this.resume_bin != null) {
					this.resume_bin.in_stream = this.bin.in_stream;
					this.resume_bin.out_stream = this.bin.out_stream;
					this.resume_bin.live_handles = this.live_handles;
					this.resume_bin.client = this;
					this.bin = this.resume_bin;
				}
				this.resume_bin = null;
```

- [`../../../../OLLMchat/libocrpc/Transport/Connection.vala`](../../../../OLLMchat/libocrpc/Transport/Connection.vala) `close` parks the server `bin` in `resume_bins` under `session_uuid`.
- [`server/Daemon.vala`](../../../server/Daemon.vala) `resume` restores that parked stream after the resume reply when the UUID is still held.
- [`../../../../OLLMchat/libocrpc/Bin/Stream.vala`](../../../../OLLMchat/libocrpc/Bin/Stream.vala) `read_name_ref` throws `name-ref token %u alias mismatch` when a reused token names a different string than the table already holds. Client token 10 is local index 5.

```vala
				if (local < table.length && table[local] != name) {
					throw new StreamError.PROTOCOL(
						"name-ref token %u alias mismatch",
						assigned_id
					);
				}
```

- Android Pixie `ocrpc.pc` is **1.4.28**. Linux `libocrpc1` is **1.4.28-1+plucky**. Android must not compile `libocrpc` from the sibling tree.

### Debugging

#### Current debug output

- `emulator-5554` `cache/argusrm/controller.log`, 2026-12-26, after the user connected to this machine.
  - ```
22:52:13.897857: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
22:52:13.948083: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=1
22:52:13.951746: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=1
22:52:17.149476: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=7 method=Offering.is_bulk_open
22:52:17.154730: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=7
22:52:17.186178: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=9 method=MonitorCheck.issues
22:52:17.226806: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=9
```
  - Hello and the first Dashboard loads succeeded.
- Same log, after HOME at 22:54:29 and return.
  - ```
22:54:29.405405: G_LOG_LEVEL_WARNING : TlsSession.vala:338: Error receiving data: Software caused connection abort
22:54:29.438980: G_LOG_LEVEL_DEBUG : GSocketClient: Starting TCP connection attempt
22:54:36.586403: G_LOG_LEVEL_DEBUG : GSocketClient: TCP connection successful
22:54:37.177287: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=10 method=RPC-Daemon.resume
22:54:37.207487: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=10
22:54:37.209126: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=10
22:55:07.477060: G_LOG_LEVEL_DEBUG : Session.vala:455: notification method=event.agent object_type=
22:55:07.479225: G_LOG_LEVEL_DEBUG : Session.vala:104: action=connected
```
  - Library redial started with no `disconnect` line. Resume succeeded. A later notification parsed on that socket.
- Same controller log, airplane mode on at 22:57:16, then **Reconnect** after the network returned.
  - ```
22:57:16.841837: G_LOG_LEVEL_WARNING : TlsSession.vala:338: Error receiving data: Software caused connection abort
22:57:16.916288: G_LOG_LEVEL_CRITICAL : TlsSession.vala:81: connect tcp://10.0.3.1:817: Could not connect to 10.0.3.1: Network is unreachable
22:57:16.895095: G_LOG_LEVEL_DEBUG : TlsSession.vala:201: disconnect socket_path=tcp://10.0.3.1:817 pending=0
22:57:27.368398: G_LOG_LEVEL_CRITICAL : TlsSession.vala:81: connect tcp://10.0.3.1:817: Could not connect to 10.0.3.1: Network is unreachable
22:58:41.917988: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=17 method=RPC-Daemon.resume
22:58:41.961236: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=17
22:58:41.964948: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=18 method=Offering.is_bulk_open
22:58:42.067709: G_LOG_LEVEL_WARNING : TlsSession.vala:338: Unexpected early end-of-stream
22:58:42.189893: G_LOG_LEVEL_DEBUG : TlsSession.vala:201: disconnect socket_path=tcp://10.0.3.1:817 pending=0
```
  - Give-up called `disconnect`. **Reconnect** hello succeeded. The next call saw the socket already closed.
- Same log after the emulator restart request, still the old process capture.
  - ```
23:01:09.642301: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=397 method=RPC-Daemon.resume
23:01:09.652300: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=397
23:01:09.653240: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=398 method=Offering.is_bulk_open
23:01:09.656100: G_LOG_LEVEL_WARNING : TlsSession.vala:286: Unexpected early end-of-stream
```
  - The loop was still running until that process died.
- `/var/log/argusrm/server.log`, same run.
  - ```
06:54:38.394557: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=10 method=RPC-Daemon.resume conn=0x56613c9309e0
06:54:38.395492: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.159
06:58:43.139444: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.159
06:58:43.174155: G_LOG_LEVEL_WARNING : Connection.vala:407: name-ref token 10 alias mismatch
06:58:43.174233: G_LOG_LEVEL_DEBUG : SslConnection.vala:176: closing connection 29
06:59:59.752819: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.159
06:59:59.811545: G_LOG_LEVEL_WARNING : Connection.vala:407: name-ref token 10 alias mismatch
06:59:59.811607: G_LOG_LEVEL_DEBUG : SslConnection.vala:176: closing connection 29
07:01:16.317132: G_LOG_LEVEL_WARNING : Connection.vala:407: name-ref token 10 alias mismatch
07:01:34.884968: G_LOG_LEVEL_WARNING : Connection.vala:407: TLS connection closed unexpectedly
```
  - The HOME resume at 06:54:38 stayed up. After airplane mode, each resume is followed by `name-ref token 10 alias mismatch` and the server closes the connection. The last mismatch is 07:01:16. The emulator then dropped.
- `emulator-5554` `cache/argusrm/controller.log`, 0.1.163 with the temporary stash, HOME drop.
  - ```
23:10:54.900550: G_LOG_LEVEL_WARNING : TlsSession.vala:338: Error receiving data: Software caused connection abort
23:10:54.912415: G_LOG_LEVEL_DEBUG : TlsSession.vala:201: disconnect socket_path=tcp://10.0.3.1:817 pending=0
23:10:58.590540: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=10 method=RPC-Daemon.resume
23:10:58.608019: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=10
23:11:29.313323: G_LOG_LEVEL_DEBUG : Session.vala:455: notification method=event.agent object_type=
23:11:29.314238: G_LOG_LEVEL_DEBUG : Session.vala:137: action=connected
```
  - Resume succeeded. A later notification parsed. No second hello.
- Same log, airplane give-up, then **Reconnect**.
  - ```
23:14:13.660780: G_LOG_LEVEL_CRITICAL : TlsSession.vala:81: connect tcp://10.0.3.1:817: Could not connect to 10.0.3.1: Network is unreachable
23:14:46.378372: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=13 method=RPC-Daemon.resume
23:14:46.405119: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=13
23:15:16.191269: G_LOG_LEVEL_DEBUG : Session.vala:455: notification method=event.agent object_type=
23:15:16.191654: G_LOG_LEVEL_DEBUG : Session.vala:137: action=connected
```
  - One resume. No `is_bulk_open` early-end-of-stream. No later hello.
- `/var/log/argusrm/server.log`, same 0.1.163 run.
  - ```
07:10:59.062241: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=10 method=RPC-Daemon.resume conn=0x56613c930f50
07:10:59.062752: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.163
07:14:46.828845: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=13 method=RPC-Daemon.resume conn=0x56613cd26f80
07:14:46.830779: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.163
```
  - Both resumes stayed up. No `name-ref token` alias mismatch.
- `emulator-5554` `cache/argusrm/controller.log`, 0.1.163, **Reconnect** after airplane mode. Hello, then the first later call.
  - ```
23:14:46.378372: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=13 method=RPC-Daemon.resume
23:14:46.405119: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=13
23:15:16.191269: G_LOG_LEVEL_DEBUG : Session.vala:455: notification method=event.agent object_type=
23:15:16.191654: G_LOG_LEVEL_DEBUG : Session.vala:137: action=connected
23:17:01.622257: G_LOG_LEVEL_DEBUG : Session.vala:137: action=disconnected
23:17:01.631835: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=14 method=Offering.is_bulk_open
23:17:01.640075: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=14
```
  - Hello succeeded. The first later management call is about 135 seconds later.
- `/var/log/argusrm/server.log`, same **Reconnect**.
  - ```
07:14:46.828845: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=13 method=RPC-Daemon.resume conn=0x56613cd26f80
07:14:46.830779: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.163
07:17:02.051658: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=14 method=Offering.is_bulk_open conn=0x56613cd26f80
```
  - The server had no call between resume and `is_bulk_open`.
- `emulator-5554` `cache/argusrm/controller.log`, same APK, HOME drop and return.
  - ```
23:18:20.145284: G_LOG_LEVEL_WARNING : TlsSession.vala:338: Error receiving data: Software caused connection abort
23:18:20.152312: G_LOG_LEVEL_DEBUG : TlsSession.vala:201: disconnect socket_path=tcp://10.0.3.1:817 pending=0
23:18:23.758898: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=15 method=RPC-Daemon.resume
23:18:23.779984: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=15
23:18:54.289435: G_LOG_LEVEL_DEBUG : Session.vala:455: notification method=event.agent object_type=
23:18:54.289804: G_LOG_LEVEL_DEBUG : Session.vala:137: action=connected
23:18:54.674796: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=16 method=Offering.is_bulk_open
23:18:54.685918: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=16
```
  - Hello succeeded. The wait overlay was still on screen about 10 seconds later. The first later call is about 31 seconds after hello.
- `/var/log/argusrm/server.log`, same HOME resume.
  - ```
07:18:24.183837: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=15 method=RPC-Daemon.resume conn=0x56613c9538c0
07:18:24.184411: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.163
07:18:55.099742: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=16 method=Offering.is_bulk_open conn=0x56613c9538c0
```
  - Resume stayed up. The next client call arrived about 31 seconds later.
- `emulator-5554` `cache/argusrm/controller.log`, debug APK boot.
  - ```
23:21:18.697942: G_LOG_LEVEL_DEBUG : GSocketClient: Connection failed: Could not connect to 192.168.0.91: Socket I/O timed out
23:21:19.011032: G_LOG_LEVEL_DEBUG : GSocketClient: TCP connection successful
23:21:19.643948: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
23:21:19.791576: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=1
23:21:50.221790: G_LOG_LEVEL_DEBUG : Session.vala:455: notification method=event.agent object_type=
23:21:50.222303: G_LOG_LEVEL_DEBUG : Session.vala:137: action=connected
23:22:42.402007: G_LOG_LEVEL_DEBUG : Session.vala:278: opened=true
23:22:42.418293: G_LOG_LEVEL_DEBUG : Session.vala:286: opened=true
23:22:43.045914: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=2 method=ScriptRepository.list
```
  - Hello succeeded. The window-thread hop ran about 83 seconds later. `wait_async` then returned at once, and the first Dashboard call started.
- Same log, debug APK HOME resume.
  - ```
23:23:34.818191: G_LOG_LEVEL_DEBUG : TlsSession.vala:201: disconnect socket_path=tcp://10.0.3.1:817 pending=0
23:23:34.819870: G_LOG_LEVEL_DEBUG : Window.vala:547: link=1
23:23:38.534979: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=10 method=RPC-Daemon.resume
23:23:38.697568: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=10
23:23:42.825526: G_LOG_LEVEL_DEBUG : Session.vala:278: opened=true
23:23:42.826108: G_LOG_LEVEL_DEBUG : Session.vala:286: opened=true
23:23:42.826676: G_LOG_LEVEL_DEBUG : Session.vala:361: opened=true connected=true
23:23:42.828279: G_LOG_LEVEL_DEBUG : Window.vala:547: link=0
23:23:42.833905: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=11 method=Offering.is_bulk_open
23:23:42.844788: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=11
```
  - Hello succeeded. The hop, `attempt`, `link` `UP`, and `is_bulk_open` all ran about 4 seconds later, within a few milliseconds of each other.
- `emulator-5554` `cache/argusrm/controller.log`, second debug APK boot, with pool-loop `opened=` lines.
  - ```
23:26:19.923855: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=1
23:26:19.924575: G_LOG_LEVEL_DEBUG : Session.vala:270: opened=true
23:26:19.926286: G_LOG_LEVEL_DEBUG : Session.vala:277: opened=true
23:26:50.161126: G_LOG_LEVEL_DEBUG : Session.vala:455: notification method=event.agent object_type=
23:26:50.161809: G_LOG_LEVEL_DEBUG : Session.vala:137: action=connected
23:27:27.736380: G_LOG_LEVEL_DEBUG : Session.vala:280: opened=true
23:27:27.740811: G_LOG_LEVEL_DEBUG : Session.vala:288: opened=true
23:27:28.184735: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=2 method=ScriptRepository.list
```
  - The pool hello wait finished in 3 ms. The hop idle was attached. The Connecting clock kept counting. A later `event.agent` idle ran on the window thread at 23:26:50. The connect hop idle ran at 23:27:27, about 68 seconds after hello.
- `emulator-5554` `cache/argusrm/controller.log`, invoke-hop APK boot.
  - ```
23:32:54.084531: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=1
23:32:54.085226: G_LOG_LEVEL_DEBUG : Session.vala:268: opened=true
23:32:54.086789: G_LOG_LEVEL_DEBUG : Session.vala:275: opened=true
23:32:54.116399: G_LOG_LEVEL_DEBUG : Session.vala:277: opened=true
23:32:54.116706: G_LOG_LEVEL_DEBUG : Session.vala:284: opened=true
23:32:54.557386: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=2 method=ScriptRepository.list
```
  - Hello, pool wait, invoke hop, and the first Dashboard call all landed within half a second.
- Same log, HOME resume.
  - ```
23:33:12.652250: G_LOG_LEVEL_DEBUG : TlsSession.vala:201: disconnect socket_path=tcp://10.0.3.1:817 pending=0
23:33:16.333499: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=10 method=RPC-Daemon.resume
23:33:16.354917: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=10
23:33:16.380137: G_LOG_LEVEL_DEBUG : Session.vala:277: opened=true
23:33:16.380888: G_LOG_LEVEL_DEBUG : Window.vala:547: link=0
23:33:16.383942: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=11 method=Offering.is_bulk_open
23:33:16.395013: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=11
```
  - Resume hello, hop, `link` `UP`, and `is_bulk_open` reply all landed in the same second.
- `/var/log/argusrm/server.log`, same HOME resume.
  - ```
07:33:16.813108: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=10 method=RPC-Daemon.resume conn=0x56613cd26c00
07:33:16.813539: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.163
07:33:16.861632: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=11 method=Offering.is_bulk_open conn=0x56613cd26c00
```
  - No `name-ref token` alias mismatch.
- Same controller log, APK after the temporary debug was removed.
  - ```
23:34:44.061692: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=1
23:34:44.704864: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=2 method=ScriptRepository.list
23:34:47.123222: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=7 method=Offering.is_bulk_open
```
  - Boot still left hello and started Dashboard loads in under a second.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### Why

- Library `connect` keeps the old name tables only when `this.bin` is still alive, or when `resume_bin` was already stashed.
- Library `allow_reconnect` redial calls `connect` before `disconnect`, so HOME resume on 0.1.159 kept the tables.
- `disconnect` throws `bin` away. After give-up, **Reconnect** calls `connect` with `bin` already null, so `resume_bin` stays null.
- The client still offers the old `session_uuid`. The server restores the parked tables. The client keeps the fresh tables from `wire_bin`.
- The next name the client introduces is local index 5, token 10. The server already has a different string in that slot and closes.
- Close parks those same server tables again. The next resume repeats the mismatch. Hello success resets controller `try_n`, so the overlay stays on attempt 1.
- Current tree `allow_reconnect = false` makes the first drop call `disconnect` before `attempt`. HOME resume on 0.1.163 will hit the same hole unless `disconnect` keeps the tables.
- Root cause is `libocrpc` `disconnect` dropping the stream that resume needs.
- `resume_bin` is protected on `OLLMrpc.Client.Session`. Controller `Session` can stash `this.bin` before `base.disconnect()`.
- That temporary stash proves the diagnosis with an Argus APK rebuild only. Pixie `ocrpc` stays 1.4.28.
- The library `disconnect` still needs the same stash later. Other `allow_resume` clients do not go through Argus `Session`.

#### ✅ Phase 1 — temporary stash in controller `Session.disconnect`

- Where: [`controller/Session.vala`](../../../controller/Session.vala) `disconnect`, after the pool hop and before `base.disconnect()`.
- Leave an existing `resume_bin` alone. A failed `connect` already stashed the tables.
- `connect` already leaves a stashed `resume_bin` in place. `finish_hello` already restores it when the UUID matches.
- No new method.
- Mark the stash as temporary in the docblock. Remove it when `libocrpc` `disconnect` keeps the tables.

##### 1. `controller/Session.vala` — `disconnect`

**Why:** library `TlsSession.disconnect` sets `bin` null. The next `connect` then has nothing to stash. Controller `Session` still holds `bin` until that call.

**Where:** immediately before `base.disconnect()`.

#### Add — stash `bin` before the library clears it

```vala
			if (this.allow_resume && this.resume_bin == null) {
				this.resume_bin = this.bin;
			}
			base.disconnect();
```

##### 2. `CHANGELOG.md`

- Under **Fixed** for 0.1.164: a management `disconnect` keeps the resume name tables so the next `RPC-Daemon.resume` can restore them. Temporary until `libocrpc` does the same.

#### ✅ Phase 2 — prove on the emulator

- Build a controller APK from the current Argus tree. Do not rebuild `libocrpc` or refresh Pixie.
- Install that APK on `emulator-5554`.
- Force-stop `org.roojs.argusrm_controller` only. Leave the emulator running.
- Connect to this machine. Confirm Dashboard **fastboy**.
- HOME for 8 seconds, return, confirm Dashboard stays up and a later call replies.
- HOME, airplane mode on, return, airplane mode off, tap **Reconnect**.
- Pass: `controller.log` shows resume, then `Offering.is_bulk_open` replied. Server log has no `name-ref token` alias mismatch. The window stays on Dashboard.
- Fail: hello / `is_bulk_open` / early-end-of-stream repeats.

#### Phase 3 — library `disconnect` keeps the tables

- After the emulator proof, the same stash belongs in OLLMchat `libocrpc/Client/TlsSession.vala` and `SocketSessionBase.vala` `disconnect`, immediately before `this.bin = null`.
- Then remove the temporary controller stash.
- That phase needs a later OK to edit OLLMchat, then a Pixie `ocrpc` refresh.

#### ✅ Phase 4 — finish `call` and `connect` on the window thread with `invoke`

- Where: [`controller/Session.vala`](../../../controller/Session.vala) `call` and `connect`, the hop after the pool wait.
- `disconnect` already returns to the window thread with `GLib.MainContext.default().invoke`.
- Keep the temporary `opened=` debug until the emulator boot and HOME resume are prompt. Then remove that debug.
- No new method.

##### 1. `controller/Session.vala` — `call`

**Why:** the pool wait finishes, then an `IdleSource` on `MainContext.default()` is meant to complete the window-thread promise. On Android that idle can sit while other window-thread work still runs.

**Where:** the hop after `rpc_mutex.unlock()`.

#### Remove — idle hop after the pool call

```vala
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					done.set_value(true);
					return false;
				});
				hop.attach(GLib.MainContext.default());
```

#### Replace with — invoke hop after the pool call

```vala
				GLib.MainContext.default().invoke(() => {
					done.set_value(true);
					return false;
				});
```

##### 2. `controller/Session.vala` — `connect`

**Why:** boot and resume both wait on this hop. Hello is already done. The Connecting page and the reconnect overlay stay up until this hop runs.

**Where:** the hop after `rpc_mutex.unlock()`.

#### Remove — idle hop after the pool connect

```vala
				GLib.debug("opened=%s", opened ? "true" : "false");
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					GLib.debug("opened=%s", opened ? "true" : "false");
					done.set_value(opened);
					return false;
				});
				hop.attach(GLib.MainContext.default());
```

#### Replace with — invoke hop after the pool connect

```vala
				GLib.debug("opened=%s", opened ? "true" : "false");
				GLib.MainContext.default().invoke(() => {
					GLib.debug("opened=%s", opened ? "true" : "false");
					done.set_value(opened);
					return false;
				});
```

##### 3. Prove on the emulator

- Rebuild the controller APK. Do not rebuild `libocrpc`.
- Install on `emulator-5554`. Force-stop the app only.
- Boot: Connecting must leave **Opening …** within a couple of seconds of `connect ok hello`. Dashboard **fastboy** must appear.
- HOME for 8 seconds, return: the wait overlay must clear within a couple of seconds of resume hello, and `Offering.is_bulk_open` must reply.
- Pass: `opened=` hop lines land immediately after the pool-loop `opened=` line.

### LLM

- ℹ️ Phone is not the first target. User asked to replicate on the emulator.
- ℹ️ Installed emulator APK is now 0.1.163 with the temporary stash. Pixie `ocrpc` is still 1.4.28.
- ℹ️ Host VPN is `tun3` `10.9.188.16`. Earlier desktop drop used `10.9.188.56:817`.
- ℹ️ Do not start the desktop controller. This pass uses `emulator-5554` only. Force-stop the app, not qemu.
- ℹ️ Android Pixie `ocrpc` is 1.4.28. Linux `libocrpc-dev` is 1.4.28-1+plucky.
- ✔️ 2026-12-26: normal emulator connect to this machine works. Dashboard **fastboy** is up.
- ✔️ 2026-12-26: HOME for 8 seconds, then return. No `disconnect` between abort and TCP. Resume hello succeeded. `event.agent` `action=connected` parsed 30 seconds later. Tables matched on that library redial.
- ✔️ 2026-12-26: airplane mode while backgrounded dropped the link. Give-up logged `disconnect`. After **Reconnect**, hello succeeded and `is_bulk_open` died. Server log: `name-ref token 10 alias mismatch`.
- ✔️ 2026-12-26: user restarted the emulator. App is not running. Installed APK is still 0.1.159. No table fix is on the device.
- ℹ️ Token 10 is client local index 5. After resume on a fresh client table, the handshake has already learned a few names, then the next introduced name lands on that slot. The parked server table already holds a different string there.
- ℹ️ One resume at 06:58:44 logged `unknown bin property 'progress-completed'` instead of the alias mismatch. Same split tables, different first decode.
- 🚫 Do not clear `session_uuid` on the client as the only repair. That would rebuild tables every drop and leave `disconnect` still throwing the stream away.
- 🚫 Do not turn `allow_reconnect` back on to paper over this. Current tree keeps library reconnect off so it does not fight controller `attempt`.
- ℹ️ User asked to prove the diagnosis with a temporary controller `Session` stash, without rebuilding `libocrpc`.
- 🚫 Do not leave the Argus stash as the permanent fix. Other `allow_resume` clients still call library `disconnect`.
- ✔️ 2026-12-26: Phase 1 stash applied. Desktop `controller/argusrm-controller` compiled. APK 0.1.163 installed on `emulator-5554`.
- ✔️ 2026-12-26: HOME resume and airplane **Reconnect** no longer mismatch name tables. The forever hello loop is gone. Later `event.agent` notifications parse.
- ℹ️ User rejected that proof. Resume hello is not enough if the wait overlay stays up for tens of seconds or minutes.
- ℹ️ After hello, the server log is idle until `Offering.is_bulk_open`. That call starts only from `show_link` when `link` becomes `UP`.
- ℹ️ `attempt` sets `link` `UP` only after `yield connect` returns. Library `connect ok hello` is earlier, on the pool thread.
- ℹ️ Boot probe still walks addresses one at a time. `192.168.0.91` timed out, then `10.0.3.1` answered. The Connecting page then stayed on **Opening 10.0.3.1…** because `Session.connect` had not returned to Bootstrap.
- ✔️ Debug APK: after hello, the hop `opened=true` is the late line. `wait_async`, `attempt`, and `show_link` follow within milliseconds.
- ℹ️ On boot, `event.agent` already hopped onto the window thread at 23:21:50, while the connect hop still had not run.
- ✔️ Second debug boot: pool callback `opened=true` and post-loop `opened=true` landed 3 ms after hello. The hop `opened=true` landed 68 seconds later. The pool loop is not the stall.
- ℹ️ During that stall the Connecting seconds clock kept counting, a screen tap did nothing, and a later `event.agent` idle did run on the window thread. The connect `IdleSource` still sat.
- ℹ️ Address probe is unchanged. Boot tried `192.168.0.91` first, timed out, then opened `10.0.3.1`. The page stayed on **Opening 10.0.3.1…** because `connect` had not returned.
- ℹ️ `Gee.Future.set_value` runs `wait_async` callbacks on the setter thread. The hop exists so that setter is the window thread.
- ✔️ 2026-12-26: Phase 4 invoke hop applied. Boot hello to Dashboard loads is under a second. HOME resume clears the overlay and `is_bulk_open` replies in the same second as hello. Temporary delay debug is removed.
- ℹ️ Airplane **Reconnect** was not re-run on this invoke-hop APK.
- ℹ️ User asked to leave the Argus stash in, open the library hole as an OLLMchat bug, and bump a release. Tree version is now 0.1.164. The Argus stash stays until library `disconnect` keeps the tables.
- ℹ️ Phase 3 library stash stays with OLLMchat. This Argus report closes with the controller stash left in.
- ✅ 2026-12-26: User asked to close the Android loops report and assume the fix holds.
- Paths: `controller/android/Application.vala`, `controller/android/Window.vala`, `controller/Session.vala`, `controller/dialog/Bootstrap.vala`, `server/Daemon.vala`, `OLLMchat/libocrpc/Client/TlsSession.vala`, `OLLMchat/libocrpc/Client/SocketSessionBase.vala`, `OLLMchat/libocrpc/Client/Session.vala`, `OLLMchat/libocrpc/Bin/Stream.vala`.
