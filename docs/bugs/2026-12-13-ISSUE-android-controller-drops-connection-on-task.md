# The Android controller drops its server connection and falls back to the Dashboard

**Status:** ⏳

### User decisions required

- ✅ Answered by measurement: the frequent drop is a process freeze after the screen goes off, not Doze and not network policy. Exempting `org.roojs.argusrm_controller` from battery optimisation keeps the socket up. See **Measured on device**.
- 💩 Whether the app should offer a *Battery: unrestricted* prompt that opens the system exemption page. That is a page control, needs no manifest permission, and works today.
- ⏳ **Phase 2** (reconnect policy) is deferred, not awaiting approval. Reconnect is waiting on the library. No reconnect code is in the tree.
- 💩 Approve **Proposed fix** phases 1 and 3 before product edits. Phase 1 stops the page reset and Phase 3 is the idle keepalive; neither needs anything outside this repo.
- 💩 **Phase 4** changes the `Task.submit` signature, so it needs a deliberate yes. The replay it enables is only safe with the idempotency key in that phase.
- 💩 **Phase 5** cannot be verified from this session. It needs a real disconnect captured on the `10.9.188.77` server, which refuses the local SSH keys.
- 💩 **Phase 6** (foreground service plus wake lock) is not blocked by the manifest schema as this report first said. It is a port from OLLMchat and needs a decision on the permanent notification. Say whether it is in scope before it is attempted.

### User reported

- 🔷 After the latest Android upgrade, every time an update or anything that creates a task is sent, the app seems to crash or disconnect.
- 🔷 The phone was connected to another machine, not this one.
- 🔷 To reproduce: go to Machines, press Update at the top right, select all, press Upgrade. It crashes without doing anything.
- 🔷 It sounds like Android power saving kills sockets. Keep the socket open while the app is foreground and stop memory from killing it while active.
- 🔷 As a backup, prefer a fast reconnect rather than the current fallback to the Dashboard and then reconnecting.
- 🔷 Queue the outstanding items so they are sent later, but ideally it should not disconnect at all.

### Success scenario

- The controller process is never killed while the app is foreground.
- Queueing a task does not drop the server connection. Tasks opens on the new run and its log appears.
- If the connection does drop, the page the user is on stays put. A connection banner appears and the page reloads the data once the connection is back.
- Reconnect starts within a second of the drop, not after a fixed five second poll and a navigation reset.
- A task queued while the connection is down is delivered once the connection returns, and it is delivered once only. It is not duplicated.
- Leaving and re-entering the app does not silently lose a queued task.

### Current behavior

- What you said
  - The crash is reported for both a deliberate Update / select all / Upgrade and for doing nothing at all after the update.
- Tool calls
  - `adb shell dumpsys activity exit-info org.roojs.argusrm_controller`
  - `adb shell ps -A | grep argusrm_controller`
  - `adb shell cat /proc/net/tcp` (repeated each second)
  - `adb logcat -b crash -d` and `adb logcat -d --pid=<controller>`
  - `adb shell input tap` on Machines, Update, Select all, Upgrade selected
  - `adb exec-out screencap -p` after each tap
- Observable outcome
  - The process did not die during the reproduction. pid `16731` was running from `10:56:40` through the whole session.
  - No new `ApplicationExitInfo` entry was written during any reproduction attempt. The newest record is still `10:56:33` with `reason=1 (EXIT_SELF) status=0`.
  - The crash buffer is empty and there is no tombstone for `argusrm_controller`.
  - There is no ANR trace later than `2026-12-06`.
  - Tasks was reached: my own reproduction queued `apt upgrade` rows and opened Tasks on `roojscloud — apt upgrade` with the log pane reading `Waiting for the agent.`
  - The management connection dropped at `11:11:06` after roughly a minute with no requests, and by `11:11:26` the app was no longer the resumed activity. The app's socket to the management port was then left in `SYN_SENT` for at least twenty seconds.
  - Once the app was foreground again the reconnect completed on its own. A new socket to port 817 was established and the Dashboard showed connected again.
  - The UI falls back to the Dashboard with the logo whenever the connection is down.

### Codebase observed behavior

- [`controller/android/Window.vala`](../../controller/android/Window.vala) runs the whole reconnect policy from a one second `GLib.Timeout`. When `app.rpc.connected` is false it moves the sidebar selection back to row 0, which is the Dashboard.

```vala
if (!connected && this.was_connected
	&& this.pages.visible_child_name != "dashboard") {
	this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
}
```

- The same method tears the old session down itself and then waits a fixed five seconds between attempts. Nothing else in the tree retries a connection.

```vala
/* Monotonic time is microseconds. Retry every 5 seconds on Android. */
this.next_reconnect = now + (int64) 5 * 1000000;
```

- The reconnect failure path only writes a warning. It does not raise any UI state, back off, or retry faster after a short outage.

```vala
} catch (GLib.Error e) {
	GLib.warning("management reconnect failed %s %s", rpc.socket_path,
		rpc.connect_error != "" ? rpc.connect_error : e.message);
}
```

- The ocrpc client session turns every in flight request into a failed reply when the socket goes away. The request is dropped, not held. The source is the OLLMchat `libocrpc` package that pixiewood links against, not a file in this tree.

```vala
GLib.warning("disconnect abort %s id=%d socket_path=%s",
	entry.request.method, entry.request.id, socket_path);
entry.done_response = new Response() {
	id = entry.request.id,
	error = new Error.INTERNAL_ERROR("Client: disconnected")
};
```

- [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala) reports that error and stops. There is no queue and no retry, so a `Task.submit` in flight at the moment of a drop is lost.

```vala
} catch (GLib.Error e) {
	this.failed("Could not queue task", e.message);
	throw e;
}
```

- [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala) sets a fifteen second socket timeout on every management connection. Registration connections are exempt.

```vala
if (this.registration) {
	conn.socket.timeout = 0;
}
if (!this.registration) {
	conn.socket.timeout = 15; // 15s
}
```

- [`controller/dialog/Upgrade.vala`](../../controller/dialog/Upgrade.vala) closes the dialog and selects Tasks only after `submitted` arrives. A failed submit leaves the dialog open while the window navigates itself back to the Dashboard.
- [`controller/android/Application.vala`](../../controller/android/Application.vala) has no wake lock, no keepalive, and no foreground service. The `rpc` property is a plain `OLLMrpc.Client.SocketSession` created in [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala).
- [`packaging/android/pixiewood-argus.xml`](../../packaging/android/pixiewood-argus.xml) declares no service and no permission. [`packaging/android/build-apk.sh`](../../packaging/android/build-apk.sh) `patch_argus_manifest` already adds permissions and the application class to the generated manifest with `sed`, and OLLMchat's copy of that script adds a `<service>` element the same way. The schema limitation is not what blocks a foreground service.

### Debugging

#### Current debug output

`/var/log/argusrm/server.log` on this machine, the phone session that ended before the reproduction. The TLS session ends four seconds after the last request, and the server reports the peer closing first.

```text
10:55:43.161420: recv id=7 method=Agent.list conn=0x5c5da9e7e380
10:55:47.351102: Connection.vala:381: Unexpected early end-of-stream
10:55:47.351154: SslConnection.vala:175: closing connection 18
```

`adb shell dumpsys activity exit-info org.roojs.argusrm_controller`, after every reproduction attempt. No new record was added by the attempts; the newest is still the session that ended at `10:56:33`.

```text
ApplicationExitInfo #0:
  timestamp=2026-12-13 10:56:33.801 pid=14137
  process=org.roojs.argusrm_controller reason=1 (EXIT_SELF) subreason=0 status=0
```

`adb shell cat /proc/net/tcp`, decoding `16BC090A` as the phone `10.9.188.22` and `4DBC090A` as the server `10.9.188.77`, with `0331` as the management port 817. The management socket disappears and the reconnect is left half open.

```text
11:11:04 established=1
11:11:06 established=0
...
   4: 16BC090A:C646 4DBC090A:0331 02 00000001:00000000   (state 02 = SYN_SENT)
```

`adb shell` from the same phone to the same server during the `SYN_SENT` window. The network was up and the server was reachable, so the failed connect is inside the app.

```text
printf "x" | nc -w 5 10.9.188.77 817   -> rc=0
```

#### Debug code added (remove when complete)

None. No product code was changed for this report.

#### Measured on device (2026-12-13)

Method. The app was left foreground on Tasks, then `adb shell input keyevent KEYCODE_SLEEP` with no further input. `cat /proc/net/tcp` was sampled every 8 to 15 seconds for the socket to `10.9.188.77:817`, alongside `dumpsys deviceidle`, `dumpsys netpolicy`, and `dumpsys activity processes`. Device settings changed for the test were restored afterwards.

- Screen on, app foreground, idle 90 s: `ESTABLISHED` on every sample. No drop.
- Screen off, app foreground, app **not** exempt from battery optimisation: the socket leaves the table entirely after 15 to 30 s and stays gone for the rest of the run. The process stays alive; it is never killed.
- Screen off, app foreground, app **exempt** from battery optimisation: `ESTABLISHED` on every sample for 120 s, twice over.
- The result flips back when the exemption is removed. Two exempt runs kept the socket; three non exempt runs lost it.
- The socket vanishing and not returning for two minutes is the whole mechanism. [`controller/android/Window.vala`](../../controller/android/Window.vala) polls once a second and would reconnect within six seconds. It did not, so the main loop was not running: the process was frozen, the one second timer was not ticking, and nothing retried until the app was foreground again.
- Freeze confirmed directly, not inferred. `/sys/fs/cgroup/apps/uid_10668/pid_16731/cgroup.freeze` reads `0` while the socket is up, then flips to `1` on the same sample the socket leaves the table, and stays `1` while it is gone:

```text
t=15s socket=[SYN]   cgroup.freeze=0
t=30s socket=[ESTAB] cgroup.freeze=0
t=45s socket=[SYN]   cgroup.freeze=0
t=60s socket=[gone]  cgroup.freeze=1
t=75s socket=[gone]  cgroup.freeze=1
t=90s socket=[gone]  cgroup.freeze=1
```

- Two distinct failure modes, both real. The `SYN_SENT` wedge happens first, while the process is still running (`cgroup.freeze=0`), and it sometimes clears by itself on the next retry: the `t=15s` `SYN` became `ESTAB` at `t=30s`. The freeze then arrives and clears the socket entirely. So the reconnect needs to survive both, and the wedge is the one that can be fixed in the app.
- It is not Doze and not a network policy. `dumpsys deviceidle` reported `mState=INACTIVE`, never `IDLE`. `dumpsys netpolicy` reported `Device idle: false`. `dumpsys deviceidle disable` did not change the result. The `UID=10668` policy line read `blocked_state={blocked=APP_BACKGROUND,...} effective=NONE` while the app was top, so background data was not blocked.
- Routing was identical for the app and for the shell that could still reach the server. `ip route get 10.9.188.77 uid 10668` and `uid 2000` both resolve to `dev tun0 table 1062 src 10.9.188.22`.
- The half open socket wedges permanently. One `SYN_SENT` to `10.9.188.77:817` stayed in the table for over twenty minutes, still retransmitting, while `nc -w 5 10.9.188.77 817` from the same phone returned `rc=0` immediately.
- That wedge explains itself. `reconnecting` is set before `rpc.connect.begin` and cleared only in the callback. A freeze during the attempt means the callback never runs, so `reconnecting` stays true and `check_connection` returns early at `if (connected || rpc == null || this.reconnecting)`. The client is also built without a connect timeout in the OLLMchat `libocrpc` transport, so the half open connect never fails on its own either. One freeze during a reconnect therefore leaves the controller offline until it is restarted.
- The phone's screen timeout is 600000 ms, so ten minutes. That fits the user's "it disconnects even doing nothing": the screen sleeps on its own while the app is the resumed activity, and the drop follows the screen, not the user.

### Proposed fix

#### Phase 0 — Stop the drop with a device setting (no product edit)

- The drop is the process being frozen after the screen goes off, so the cheapest fix is the setting that exempts this app from battery optimisation. It is measured in **Measured on device** and needs no code.
- Manual form, for the user to apply on the phone now:

```text
Settings → Apps → Argus RM → Battery → Unrestricted
```

- Equivalent command, and the one used for the measurement:

```bash
adb shell cmd deviceidle whitelist +org.roojs.argusrm_controller
```

- This is per device and does not ship with the app. It is worth doing first because it removes the drop while the rest is built, and it is the only lever here that stops the freeze rather than surviving it.
- What it does not do: it does not cover a process the user swipes away, and it does not stop Android reclaiming memory under real pressure. Phase 6 is still the only complete answer.
- If the app should ask, that is a prompt on the Settings page that opens the system page for this package. The intent is `Settings.ACTION_APPLICATION_DETAILS_SETTINGS` with the package URI, or `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS` to land on the list. No permission is needed for either, so it fits today's manifest.

#### Phase 1 — Stop navigating the user back to the Dashboard

- [`controller/android/Window.vala`](../../controller/android/Window.vala) moves the sidebar selection to row 0 whenever the connection drops. That is the "crash" the user sees: the page they were on disappears and the Dashboard logo fills the screen.
- The page should stay where the user left it. The `Offline` title, the title tap retry, and the Dashboard reconnect button already cover the connection affordances.

#### Remove

```vala
if (!connected && this.was_connected
	&& this.pages.visible_child_name != "dashboard") {
	this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
}
```

- Nothing replaces this block. The connection state is already shown by the title and the reconnect button.

#### Phase 2 — Reconnect policy: deferred, awaiting the library

- **Not to be implemented here yet.** Reconnect is being left as it is until `libocrpc` says how a reconnect should work. Anything written against the current client would have to be rewritten when that lands.
- What is already measured and worth keeping, because it will constrain whatever the library decides:
  - As written today this phase cannot work. Its cap runs on the same one second timer that is frozen, so a cap placed there never fires during a freeze.
  - The retry delay is a fixed five seconds counted from a one second poll, so a drop costs up to six seconds before the first attempt.
  - A connect attempt has no deadline of its own. `connected` is only set after the TLS handshake, and in the observed drop the socket sat in `SYN_SENT` while the retry flag stayed set, so the poll returned early and nothing ever restarted the attempt.
  - `OLLMrpc.Client.SocketSession.disconnect` returns immediately when `connected` is false, so the client cannot close a half open attempt itself.
  - `reconnecting` is set before `rpc.connect.begin` and cleared only in its callback, so a freeze during an attempt latches the controller offline until restart.
- These are properties of the current client API, not of this window, so the fix belongs wherever the library decides to put reconnect. Carry the measurements over; do not re-derive them.
- Library side of the same problem: `docs/bugs/2026-12-13-ISSUE-reconnect-discards-wire-name-tables.md` in the OLLMchat tree, which also covers the name-table rebuild that makes a reconnect expensive.

#### Phase 3 — Keep the session alive while the window is on screen

- Nothing is sent on the management socket between user actions, so a socket that Android or the server has already dropped looks healthy until the next call fails.
- Send `RPC-Daemon.hello` every twenty seconds while the window is mapped, and stop on `unmap`. The method is already registered, returns the server version, and writes nothing. No new RPC method is added.
- This also separates the two candidate causes. If the socket survives idle keepalives in the foreground, the drop is Android freezing the process or the server timing out an idle connection. If it drops mid-keepalive, the server is closing it.
- The measurement already answered this: the process is frozen, so the keepalive cannot run either. Keep this phase as the diagnostic for the server side and as an idle timeout guard, not as a cure for the freeze. A keepalive sent from a frozen main loop is never sent.

#### Add

- Field beside the other connection fields in [`controller/android/Window.vala`](../../controller/android/Window.vala).

```vala
private uint keepalive_id = 0;
```

#### Add

- In `open()`, beside the existing `connection_check_id` setup.

```vala
this.map.connect(() => {
	if (this.keepalive_id != 0) {
		return;
	}
	this.keepalive_id = GLib.Timeout.add_seconds(20, () => {
		var live = this.app.rpc;
		if (live == null || !live.connected) {
			return true;
		}
		live.call.begin(new OLLMrpc.Request() {
			method = "RPC-Daemon.hello",
			args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
		}, null, (obj, res) => {
			try {
				live.call.end(res);
			} catch (GLib.Error e) {
				GLib.debug("keepalive failed %s", e.message);
			}
		});
		return true;
	});
});
this.unmap.connect(() => {
	if (this.keepalive_id == 0) {
		return;
	}
	GLib.Source.remove(this.keepalive_id);
	this.keepalive_id = 0;
});
```

#### Phase 4 — Deliver a queued task after the connection returns

- A `Task.submit` in flight when the socket drops is failed and thrown away, so the queued run never exists.
- The root fix is an idempotency key, not a blind retry. `Task.submit` is not idempotent, and the disconnected error proves only that the reply was lost.
- Add a key argument to `Task.submit`, record it on the server, and have the controller replay a held submission after the session reports connected. A replay that the server has already seen returns the existing targets instead of queueing a second run.
- The signature change is a new argument, so [`docs/rpc-commands.md`](../../docs/rpc-commands.md) is updated in the same change.

#### Replace with

- In [`server/SQT/Task.vala`](../../server/SQT/Task.vala), the submit registration gains the key.

```vala
"submit", "oaibs",
```

#### Replace with

- In the same file, `submit` takes the key and returns the existing targets when that key was already seen.

```vala
public void submit(
	OLLMrpc.Request request,
	Argus.Shared.SQT.Task row,
	int[] agent_ids,
	bool watch,
	string key = ""
) {
```

#### Replace with

- In [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala), `submit` passes a key generated once per queued task, and the disconnected error keeps the task for replay instead of reporting failure.

```vala
request.args = OLLMrpc.args("oaibs", task, ids, count, false, key);
```

#### Phase 5 — Measure what closes the server session

- [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala) sets `conn.socket.timeout = 15` on management connections only. On a blocking operation that turns a stall into a closed socket.
- Whether that is what closes these sessions is unproven. With Phase 3 running, reproduce the drop and read that server's `/var/log/argusrm/server.log` at the moment of the close.
- Do not remove the timeout until that log shows it firing. The timeout may be protecting the server from a dead client.

#### Phase 6 — Keep the process alive while the app is active

- A foreground service with a partial wake lock is the Android answer for a socket that must stay open, and it also stops the process being frozen while the user is using it.
- **Correction to the earlier note in this report: the manifest schema is not a blocker.** [`packaging/android/pixiewood-argus.xml`](../../packaging/android/pixiewood-argus.xml) has no service element and [`.android-tools/gtk-android-builder/pixiewood.xsd`](../../.android-tools/gtk-android-builder/pixiewood.xsd) defines none, but the build never relies on the schema for this. [`packaging/android/build-apk.sh`](../../packaging/android/build-apk.sh) `patch_argus_manifest` already rewrites the generated `.pixiewood/android/app/src/main/AndroidManifest.xml` with `sed` for `ACCESS_WIFI_STATE`, `NEARBY_WIFI_DEVICES`, the application class, and `launchMode`. A `<service>` element is one more `sed` line there.
- The sibling OLLMchat project already ships this exact shape, so it is a port rather than new work:
  - `android/PartialWakeLock.java` acquires a `PARTIAL_WAKE_LOCK`.
  - `android/StreamingForegroundService.java` is a `dataSync` foreground service with a low importance channel.
  - `android/StreamingForeground.java` starts and stops it through `startForegroundService`.
  - `ollmapp/android/android-partial-wake-lock.c` calls both over JNI from Vala, attaching to the VM that GTK already created and reading the activity from `gdk_android_toplevel_get_activity`.
  - `scripts/android/build-pixiewood-apk.sh` injects `WAKE_LOCK`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `POST_NOTIFICATIONS`, and the `<service>` element into the generated manifest.
- The cost for Argus is the Java class pair, the C glue, a `sed` block in `patch_argus_manifest`, and a Vala call on window map and unmap. That is the same surface as OLLMchat's, and it is the only change that stops the freeze rather than surviving it.
- Two caveats before it is attempted. A `dataSync` foreground service needs a `POST_NOTIFICATIONS` permission on API 33+ and shows a permanent notification, which is a visible product decision. And a partial wake lock holds the CPU awake, so it should cover only the mapped window, not the whole process lifetime.
- This stays last because Phase 1 to Phase 3 make the drop survivable without it, and Phase 0 removes it on a device where the user has exempted the app.


### LLM

- ℹ️ Device `SM_S9380`, Android process `org.roojs.argusrm_controller` 0.1.147 (`versionCode=1171`, Play install, not debuggable, so the app's own `cache/argusrm/controller.log` cannot be read without root).
- ℹ️ The server the phone uses is `10.9.188.77` on ports 817 management, 818 download, 819 registration, reached over `tun3` at about 51 ms. This host is `10.9.188.16`. SSH to `.77` refuses the local keys and `argusrm` closes immediately, so the server side could not be inspected.
- 💩 The report title says "drops connection" rather than "crashes" because the process never died. The user calls it a crash; both descriptions are recorded so the log is searchable either way.
- 🚫 No `EXIT_SELF` was observed during a reproduction. `EXIT_SELF status=0` in the history is a clean shutdown path, not a fault. [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) calls `app.quit()` from the dialog-closed and no-server paths, which is the most likely source of those historical records.
- 🚫 `ApplicationExitInfo #2` and `#4` say `AL_Kill : over 1 slots`. That is Android killing a stale background process during launches, not a crash under load.
- ℹ️ The user backgrounded the app to another package during the idle watch, which is what coincided with the `11:11:06` drop and the long `SYN_SENT`. By `11:11:38` the process reported `isFrozen=false`, and the reconnect completed only once the app was foreground again. That pattern fits the window's one second timer not running while the app is in the background, not a frozen process that stayed frozen.
- ℹ️ So the reconnect logic is coupled to the window being active. If the window is not ticking, nothing retries, and the half open connect is never completed or abandoned.
- ℹ️ The phone reaches the server fine with `nc` while the app is in `SYN_SENT`, so the failure is in the app's reconnect, not in the path or the firewall.
- ℹ️ A 1472 byte ping from the phone to the server failed once and then passed twenty consecutive times, so path MTU is not a steady fault. It is recorded so it is not chased again.
- ℹ️ `conn.socket.timeout` on a `GSocketService` connection only affects blocking operations. If the server read loop is entirely async the timeout may never fire, which is why Phase 5 is a measurement, not a change.
- 🚫 Superseded, do not re-raise: an earlier note here said the pixiewood manifest schema blocks a foreground service. It does not. `patch_argus_manifest` in [`packaging/android/build-apk.sh`](../../packaging/android/build-apk.sh) already rewrites the generated manifest with `sed`, so a `<service>` element is one more line there. See Phase 6.
- ✅ Verified during this session: the Update / select all / Upgrade path itself works while the connection is up. Tasks opens on the new run and the log pane shows `Waiting for the agent.`
- ℹ️ Product paths for the next pass: [`controller/android/Window.vala`](../../controller/android/Window.vala), [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala), [`controller/dialog/Upgrade.vala`](../../controller/dialog/Upgrade.vala), [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala), [`docs/rpc-commands.md`](../../docs/rpc-commands.md).
- ✅ The frequent dropping is measured, not guessed, and it is a process freeze after the screen goes off while the app is foreground. Battery optimisation exemption for `org.roojs.argusrm_controller` is the setting that stops it. It is a device setting, not a product edit, and it is reversible with `adb shell cmd deviceidle whitelist +org.roojs.argusrm_controller`.
- ℹ️ What the app can do about it without a packaging change is the wedge, not the freeze. `ToplevelActivity` keeps the process foreground, but Android still freezes a process it considers idle once the display is off, and `cgroup.freeze=1` proves it. A foreground service with a wake lock prevents that. That is Phase 6, and it is a port from OLLMchat's `StreamingForegroundService` plus `PartialWakeLock`, not a schema problem.
- Phase 2 as written does not fix the observed wedge. Its connect cap lives in the same timer that is frozen, so it cannot fire during a freeze. That analysis now sits in **Phase 2** itself, which is deferred pending the library.
- ℹ️ The reconnect code that was drafted for this report has been removed at the user's request. Nothing of it remains in `controller/android/Window.vala`, which matches `HEAD`. Reconnect waits on the library.
- ℹ️ The queue question from the user is now separable. Drops happen when the screen is off, not during submit, so the lost `Task.submit` is the smaller half. The user's ordering holds: stop the drop, then hold the queue, then speed the reconnect.
- 🚫 Do not re-test the MTU theory. `ping -s 1472` and `nc` both succeed while the app's socket is wedged, so the path is fine and the freeze is on the app's side.
