# The Android controller drops its server connection and falls back to the Dashboard

**Status:** ✔️

### User decisions required

- 💩 Should the controller run an Android foreground service to keep the socket open? It is the only change that stops the drop rather than surviving it, but it shows a permanent notification while the app is open. Held at your request; not blocking the work below.

### User reported

- 🔷 After the latest Android upgrade, every time an update or anything that creates a task is sent, the app seems to crash or disconnect.
- 🔷 The phone was connected to another machine, not this one.
- 🔷 To reproduce: go to Machines, press Update at the top right, select all, press Upgrade. It crashes without doing anything.
- 🔷 It sounds like Android power saving kills sockets. Keep the socket open while the app is foreground and stop memory from killing it while active.
- 🔷 As a backup, prefer a fast reconnect rather than the current fallback to the Dashboard and then reconnecting.
- 🔷 Queue the outstanding items so they are sent later, but ideally it should not disconnect at all.
- 🔷 It should still go back to the Dashboard if there is a real issue and the autoreconnect fails.

### Success scenario

- The controller process is never killed while the app is foreground.
- Queueing a task does not drop the server connection. Tasks opens on the new run and its log appears.
- A drop reconnects without dropping back to the Dashboard first.
- The Dashboard is shown when the automatic reconnect has given up.
- A task outstanding at the moment of a drop is sent once, not twice.

### Current behavior

- What you said
  - The crash happens on a deliberate Update / select all / Upgrade, and also when doing nothing after the upgrade.
- Tool calls
  - `adb shell dumpsys activity exit-info org.roojs.argusrm_controller`
  - `adb shell ps -A | grep argusrm_controller`
  - `adb shell cat /proc/net/tcp`, repeated each second
  - `adb logcat -b crash -d`, and `adb logcat -d --pid=<controller>`
  - `adb shell input tap` on Machines, Update, Select all, Upgrade selected
  - `adb exec-out screencap -p` after each tap
- Observable outcome
  - The process never died. pid `16731` ran from `10:56:40` through the whole session.
  - No new `ApplicationExitInfo` record was written. The newest is still `10:56:33` with `reason=1 (EXIT_SELF) status=0`.
  - The crash buffer is empty, there is no tombstone, and there is no ANR later than `2026-12-06`.
  - Tasks was reached: the reproduction queued `apt upgrade` rows and opened Tasks on `roojscloud — apt upgrade` with the log reading `Waiting for the agent.`
  - The management connection dropped at `11:11:06` after roughly a minute with no requests, and the UI fell back to the Dashboard.
  - The app's socket to the management port was then left in `SYN_SENT` for at least twenty seconds.
  - Once the app was foreground again the reconnect completed on its own.

### Codebase observed behavior

- [`controller/android/Window.vala`](../../controller/android/Window.vala) runs the whole reconnect policy from a one second `GLib.Timeout`, and moves the sidebar to row 0 whenever `connected` goes false.

```vala
			if (!connected && this.was_connected
				&& this.pages.visible_child_name != "dashboard") {
				this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
			}
```

- The same method tears the session down and waits a fixed five seconds between attempts.

```vala
			this.next_reconnect = now + (int64) 5 * 1000000;
```

- The failure path only writes a warning. It does not raise UI state or retry faster.

```vala
			} catch (GLib.Error e) {
				GLib.warning("management reconnect failed %s %s", rpc.socket_path,
					rpc.connect_error != "" ? rpc.connect_error : e.message);
```

- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) creates the management session with no recovery opt-in.

```vala
			var rpc = new OLLMrpc.Client.TlsSession(
				"tcp://" + host + ":" + server.port.to_string()) {
				live_handles = true,
				call_timeout_seconds = 5,
				force_localhost_tls = true
			};
```

- [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala) builds every management connection without resume.

```vala
					var rpc = new SslConnection(conn, this.app) {
						io = tls,
						cert_fingerprint = fingerprint
					};
```

- [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala) accepts only the `hello` greeting, in both the approved and the pending branch.

```vala
				if (row.status == 1) {
					this.replace_existing = request.method == "RPC-Daemon.hello";
```

- [`server/Daemon.vala`](../../server/Daemon.vala) registers `hello` only, and replies with a bare version string.

```vala
			request.reply(new OLLMrpc.Response() {
				msg = notice,
				retval = OLLMrpc.val("s", mine.version)
			});
```

- [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala) reports a submit failure and stops. There is no queue and no retry.

```vala
			} catch (GLib.Error e) {
				this.failed("Could not queue task", e.message);
				throw e;
			}
```

- [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala) sets a fifteen second socket timeout on management connections. Registration connections are exempt.

```vala
				if (!this.registration) {
					conn.socket.timeout = 15; // 15s
				}
```

- [`controller/android/Application.vala`](../../controller/android/Application.vala) has no wake lock, no keepalive, and no foreground service.

### Debugging

#### Current debug output

Server log, the session before the reproduction. TLS ends four seconds after the last request and the server reports the peer closing first.

```text
10:55:43.161420: recv id=7 method=Agent.list conn=0x5c5da9e7e380
10:55:47.351102: Connection.vala:381: Unexpected early end-of-stream
10:55:47.351154: SslConnection.vala:175: closing connection 18
```

`/proc/net/tcp`, with `16BC090A` as the phone `10.9.188.22`, `4DBC090A` as the server `10.9.188.77`, and `0331` as port 817. The socket disappears and the reconnect is left half open.

```text
11:11:04 established=1
11:11:06 established=0
...
   4: 16BC090A:C646 4DBC090A:0331 02 00000001:00000000   (state 02 = SYN_SENT)
```

From the same phone, during the `SYN_SENT` window, to the same host and port. The network was up, so the failed connect is inside the app.

```text
printf "x" | nc -w 5 10.9.188.77 817   -> rc=0
```

App foreground on Tasks, then `input keyevent KEYCODE_SLEEP`, sampling the socket every 8–15 s. `cgroup.freeze` reads `0` while the socket is up and flips to `1` on the sample it leaves.

```text
t=15s socket=[SYN]   cgroup.freeze=0
t=30s socket=[ESTAB] cgroup.freeze=0
t=45s socket=[SYN]   cgroup.freeze=0
t=60s socket=[gone]  cgroup.freeze=1
t=75s socket=[gone]  cgroup.freeze=1
t=90s socket=[gone]  cgroup.freeze=1
```

#### Debug code added (remove when complete)

None. No instrumentation was added.

### Proposed fix

#### ✔️ Phase 1 — Client opts in to resume and redial

`controller/dialog/Bootstrap.vala`, the management session.

**Remove**

```vala
				force_localhost_tls = true
```

**Replace with**

```vala
				force_localhost_tls = true,
				allow_resume = true,
				allow_reconnect = true
```

#### ✔️ Phase 2 — Server accepts and answers resume

`server/Net/SslListen.vala`, the management connection.

**Remove**

```vala
						cert_fingerprint = fingerprint
```

**Replace with**

```vala
						cert_fingerprint = fingerprint,
						allow_resume = true
```

`server/Daemon.vala`, register `resume` and the subclass alias.

**Remove**

```vala
		public static void rpc_register()
		{
			OLLMrpc.Request.add_class(
				"RPC-Daemon", typeof(Daemon),
				"hello", "iss"
			);
		}
```

**Replace with**

```vala
		public static new void rpc_register()
		{
			OLLMrpc.Daemon.rpc_register();
			OLLMrpc.Bin.register_alias("Daemon", typeof(Daemon));
			OLLMrpc.Request.add_class(
				"RPC-Daemon", typeof(Daemon),
				"hello", "iss",
				"resume", "isss"
			);
		}
```

`server/Daemon.vala`, subclass the library type, which carries `session_uuid`.

**Remove**

```vala
	public class Daemon : GLib.Object
```

**Replace with**

```vala
	public class Daemon : OLLMrpc.Daemon
```

`server/Daemon.vala`, the `hello` reply must carry the session UUID. A string cannot.

**Remove**

```vala
			request.reply(new OLLMrpc.Response() {
				msg = notice,
				retval = OLLMrpc.val("s", mine.version)
			});
```

**Replace with**

```vala
			request.reply(new OLLMrpc.Response() {
				msg = notice,
				retval = OLLMrpc.val("o", mine)
			});
```

`server/Daemon.vala`, `resume`, after `hello()`.

**Add**

```vala
		/**
		 * Alternative to hello when the client set allow_resume.
		 *
		 * An empty session_uuid allocates a new UUID. A UUID this
		 * server still holds reuses that name table after this reply.
		 *
		 * @param request the inbound call
		 * @param protocol client protocol number
		 * @param client client name
		 * @param version client version
		 * @param session_uuid UUID from the previous resume, or empty
		 */
		public void resume(
			OLLMrpc.Request request,
			int protocol,
			string client,
			string version,
			string session_uuid
		) {
			var theirs = version == "" ? "0.0.0" : version;
			GLib.debug("resume %s %d %s", client, protocol, theirs);
			var mine = new OLLMrpc.Daemon();
			mine.version = Argus.VERSION;
			var notice = "ok";
			var order = mine.compare(theirs, 2);
			if (order < 0) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS(
						"The server is " + mine.version + ". This client is " + theirs + ".")
				});
				return;
			}
			if (order > 0) {
				notice = "This client is " + theirs + ". The server is " + mine.version + ".";
				GLib.warning("%s", notice);
			}
			var parked = (OLLMrpc.Bin.Stream) null;
			var bins = OLLMrpc.Transport.Connection.resume_bins;
			if (request.connection.allow_resume && session_uuid != ""
				&& bins != null && bins.has_key(session_uuid)) {
				var seen = OLLMrpc.Transport.Connection.resume_seen.get(session_uuid);
				var now = (int) (GLib.get_monotonic_time() / 1000000);
				if (now - seen <= 1800) {
					parked = bins.get(session_uuid);
				}
				bins.unset(session_uuid);
				OLLMrpc.Transport.Connection.resume_seen.unset(session_uuid);
			}
			var uuid = GLib.Uuid.string_random();
			if (parked != null) {
				uuid = session_uuid;
			}
			if (request.connection.allow_resume) {
				request.connection.session_uuid = uuid;
			}
			mine.session_uuid = uuid;
			request.reply(new OLLMrpc.Response() {
				msg = notice,
				retval = OLLMrpc.val("o", mine)
			});
			if (parked == null) {
				return;
			}
			parked.in_stream = request.connection.bin.in_stream;
			parked.out_stream = request.connection.bin.out_stream;
			parked.connection = request.connection;
			parked.live_handles = request.connection.live_handles;
			request.connection.bin = parked;
		}
```

`controller/Application.vala` and `controller/android/Application.vala`, register the `Daemon` alias on the client, beside the other `rpc_register` calls.

**Add**

```vala
			OLLMrpc.Daemon.rpc_register();
```

#### ✔️ Phase 3 — Certificate gate accepts resume

`server/Net/SslConnection.vala`. Both greeting names must pass, because with `allow_resume` set the first connection asks to resume too.

**Remove**

```vala
			if (rows.size > 0) {
				var row = rows.get(0);
				if (row.status == 1) {
					this.replace_existing = request.method == "RPC-Daemon.hello";
					this.user = row;
					this.replace_existing = false;
					return true;
				}
				if (row.status == 0 && row.is_controller &&
					request.method == "RPC-Daemon.hello") {
```

**Replace with**

```vala
			if (rows.size > 0) {
				var row = rows.get(0);
				var handshake = request.method == "RPC-Daemon.hello"
					|| request.method == "RPC-Daemon.resume";
				if (row.status == 1) {
					this.replace_existing = handshake;
					this.user = row;
					this.replace_existing = false;
					return true;
				}
				if (row.status == 0 && row.is_controller && handshake) {
```

#### ✔️ Phase 4 — Document resume

`docs/rpc-commands.md`, the `hello` reply is an object now.

**Remove**

```text
- Reply `retval` `s`: the server version. A missing or empty reply is `0.0.0`. The client refuses when the server's first two numbers are older than its own, with the same sentence. An older client still connects and logs the warning.
```

**Replace with**

```text
- Reply `retval` `o`: an `OLLMrpc.Daemon` carrying the server version and, when the connection set `allow_resume`, the session UUID. The client refuses when the server's first two numbers are older than its own, with the same sentence. An older client still connects and logs the warning.
```

`docs/rpc-commands.md`, after the `RPC-Daemon.hello` entry.

**Add**

```text
### `RPC-Daemon.resume`

- Socket: the management socket. Sent instead of `RPC-Daemon.hello` when the client set `allow_resume`. This includes the first connection, where the session UUID is empty.
- Direction: a controller or an agent calls the server. The first call on that socket.
- Arguments `isss`: the protocol number, the client name, the client version, and the session UUID from the previous resume, or empty.
- An empty UUID allocates a new one. A UUID this server still holds reuses its wire-name table, so the reconnect does not rebuild it.
- Reply `msg`: `ok`, or the version warning sentence.
- Reply `retval` `o`: an `OLLMrpc.Daemon` carrying the server version and the session UUID to send next time.
- The method is `server/Daemon.vala`.
```

#### ⏳ Phase 5 — Android foreground service (held)

Held at your request. No fences written.

- ℹ️ A foreground service with a `PARTIAL_WAKE_LOCK` is the only change that stops Android freezing the process, so it is the only thing that stops the drop rather than surviving it.
- ℹ️ OLLMchat ships a working version to port: `android/PartialWakeLock.java`, `android/StreamingForegroundService.java`, `android/StreamingForeground.java`, `ollmapp/android/android-partial-wake-lock.c`.
- ℹ️ `patch_argus_manifest` in `packaging/android/build-apk.sh` already rewrites the generated manifest with `sed`, so the `<service>` element and permissions go there. The pixiewood schema is not a blocker.
- 💩 Needs `POST_NOTIFICATIONS` on API 33+ and shows a permanent notification while the app is open.

### LLM

#### What the measurements showed

- ℹ️ Screen on, app foreground, idle 90 s: `ESTABLISHED` on every sample. No drop.
- ℹ️ Screen off, not exempt from battery optimisation: the socket leaves the table after 15–30 s and stays gone. The process stays alive.
- ℹ️ Screen off, exempt: `ESTABLISHED` on every sample for 120 s, twice over.
- ℹ️ The result flips when the exemption is removed. Two exempt runs kept the socket; three non-exempt runs lost it.
- ℹ️ Two failure modes. The `SYN_SENT` wedge comes first while the process runs, and sometimes clears on the next retry. The freeze then clears the socket entirely.
- ℹ️ Not Doze: `dumpsys deviceidle` reported `mState=INACTIVE`, never `IDLE`. Not network policy: `Device idle: false`, and the uid policy line read `effective=NONE`.
- ℹ️ Routing identical for app and shell: `ip route get 10.9.188.77 uid 10668` and `uid 2000` both resolve to `dev tun0 table 1062 src 10.9.188.22`.
- ℹ️ One socket in `SYN_SENT` survived over twenty minutes, still retransmitting, while `nc -w 5` to the same host and port returned `rc=0`.
- ℹ️ Tab switching does not cause the drop. Every `rpc.disconnect()` caller is explicit, and `tabs.chosen` touches only the page stack and title. Tabs load on `map`, so switching surfaces a socket that is already wedged.
- ℹ️ A 1472 byte ping failed once then passed twenty consecutive times, so path MTU is not a steady fault. Do not re-test it.
- ℹ️ `ApplicationExitInfo #2` and `#4` say `AL_Kill : over 1 slots`, Android killing a stale background process during launches, not a crash under load.
- ℹ️ Phone screen timeout is 600000 ms, so ten minutes. The screen sleeps on its own while the app is the resumed activity.

#### Why the Dashboard fallback needs no change

- ℹ️ `allow_reconnect` redials up to three times and keeps `connected` true while it does. When the redial gives up it calls `disconnect()`, which sets `connected` false.
- ℹ️ The existing block already moves to the Dashboard when `connected` goes false, so it fires on a genuine give-up rather than a blip. No code change.
- ℹ️ The five second retry timer stays as the fallback after a give-up.

#### Why Phase 3 exists

- ℹ️ Found by reading the code after a build that passed. `allow_resume` makes `TlsSession.connect` send `RPC-Daemon.resume` on the first connect too, because it rewrites the method whenever the flag is set. Argus's gate only accepted `hello`, so a controller with the flag on would have been refused and a pending row never approved.
- ℹ️ Argus-specific. OLLMchat's `ollmfilesd/SslConnection.vala` never tests the method name; `grep -c 'request.method == "RPC-Daemon'` is `0` there and `2` here.
- ℹ️ `allow_request` returning false skips dispatch and sends nothing, so the client sees a dead socket, not an error.
- ℹ️ Argus's `stop()` also records `last_connected`, calls `connection_lost`, and broadcasts `event.agent` action `disconnected`, so a refused first connect looks like a normal server-side drop in the log.
- ℹ️ Separate report with the reasoning: `docs/bugs/2026-12-13-ISSUE-resume-cannot-start-a-new-connection.md`.

#### Redial-hang chain, in the library source

- ℹ️ `socket_lost` never sets `connected = false`; only `disconnect()` does, and the redial branch does not call it.
- ℹ️ The redial does `var ok = yield this.connect(this.redial_hello);` with no deadline.
- ℹ️ `TlsSession.connect` uses `new GLib.SocketClient()` and `connect_to_host_async`; `grep "\.timeout" Client/*.vala` returns nothing.
- ℹ️ So a hung connect leaves `connected` true, `redialing` true, `redial_tries` unincremented, and the three-attempt limit unreachable. The Dashboard block then never fires.
- ℹ️ Library gap, raised in OLLMchat `docs/bugs/2026-12-13-ISSUE-reconnect-discards-wire-name-tables.md`. Not fixed here.

#### Library recovery notes

- ℹ️ `allow_resume` keeps the wire-name tables and sends `RPC-Daemon.resume` with a session UUID instead of `hello`. `allow_reconnect` redials up to three times and holds calls during the redial. Both default false. OLLMchat `CHANGELOG.md` 1.4.26, commit `e3f00f59`.
- ℹ️ Redial gives up after three attempts and emits no signal, so a give-up still lands on the Dashboard and the five second timer.
- ℹ️ `call_timeout_seconds = 5` applies to calls held across a redial; a slower redial times them out even though the library means to replay them.
- ℹ️ The session UUID is the only secret. Parked tables are keyed by UUID in a process-wide map with a 1800 s window and no peer binding. Over mutual TLS the risk is small, not zero.
- ℹ️ One resume per UUID: the parked entry is removed on use.
- ℹ️ Needs OLLMchat v1.4.26 Pixie packages. `fetch-pixie-deps.sh` tracks the `<tag>-packages` release. Android must not compile `libocrpc` from source. The local dev package is now installed and the Vala builds against it.
- ℹ️ Subclassing alone is not enough server-side: `write_reg_gtype` throws `Unregistered class type schema` for an unaliased type, so `register_alias("Daemon", ...)` is needed on top of the base registration.
- ℹ️ The client decodes into the base type: `read_gtype` throws `Unrecognized type alias` and returns `alias_to_gtype.get(...)`, matching the `as OLLMrpc.Daemon` cast in `finish_hello`.

#### Queuing is not addressed here

- ℹ️ `allow_reconnect` already holds in-flight calls and replays them after a successful redial: `socket_lost` moves `pending` into `held`, and on success sets `sent = false`, re-adds them and calls `send_head`. A `Task.submit` outstanding at the drop is retried by the library.
- ℹ️ So no signature change and no new argument are needed for the common case.
- ⏳ Open risk: the replay can duplicate. `Task.submit` is not idempotent, and the library cannot tell whether the server executed it before the socket died. That needs an idempotency key, to be taken up after the duplicate is observed or ruled out.
- 🔷 The "ideally it should not disconnect at all" half of the request is Phase 5.

#### Server socket timeout, nothing proposed

- ℹ️ `server/Net/SslListen.vala` sets `conn.socket.timeout = 15` on management connections. On a blocking operation that turns a stall into a closed socket.
- ℹ️ Unproven that this closes these sessions. Do not change it until a server log shows it firing; it may be protecting the server from a dead client.
- ℹ️ On a `GSocketService` connection the timeout only affects blocking operations, so an async read loop may never trigger it.

#### Verification

- ✔️ `controller/argusrm-controller` and `server/argusrm-server` both build and link against the installed ocrpc 1.4.26 with all four phases in.
- ⏳ No end-to-end test. `registration-local-login` and `registration-certificate` both refuse to run without root, and they are the only tests that open a real TLS management socket.
- ℹ️ Two warnings any attempt will hit: `register_alias` throws `GLib.Error` unhandled, matching 37 existing `OLLMrpc.Bin.register` call sites; and `public static new void rpc_register()` is required because it hides the base method.
- ℹ️ Pre-existing, not caused by this: `monitoring-issues-rpc` aborts at `monitoring-issues.vala:339` on a clean tree too.

#### Process notes

- 🚫 Removing the Dashboard fallback is rejected. It stays.
- 🚫 Battery-optimisation exemption and a *Battery: unrestricted* prompt are rejected. Per-device, does not ship.
- 🚫 Do not re-test the MTU theory.
- ℹ️ An earlier draft grew into a nine-item plan with a polled probe, a deadline, manual-retry guards and desktop changes, and was rejected for scope. Also rejected: a `Task.submit` idempotency key before the connection fix was in.
- ℹ️ The library report was rewritten in OLLMchat; keepalive and checksum are withdrawn there.
