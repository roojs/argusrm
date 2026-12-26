# Local server rejects desktop and Android controller certificates

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Connecting to the local server from the desktop controller and Android seems to be failing.
- 🔷 Ran the `agent` listing on `argus.sqlite` and `argus.sqlite.new`, and `ls -la /var/lib/argusrm/`.
- 🔷 Add server code that keeps the database owned by the right user. A one-off `chown` is not a long-term solution.
- 🔷 The sqlite listing in this report is broken markdown.
- 🔷 After the ownership repair, `ls -la /var/lib/argusrm/` shows `argus.sqlite` owned by `argusrm`. Connecting still fails.
- 🔷 The bug is the connect, not the ownership.
- 🔷 How did the fingerprints get lost? A recent update should not have lost them.
- 🔷 Emulator testing with this local machine started today. The database was lost instantly.
- 🔷 Do Phase 3.
- 🔷 A certificate is already registered for that IP, and maybe that machine. Registering a new one for that machine can fail because the machine already exists and must be removed, if the registration UUID already exists.
- 🔷 Do not test strings.
- 🔷 Create a bug report in OLLMchat.
- 🔷 Remove all `0.0.0` references. Clients do not send that version any more.
- 🔷 Update the bug so it shows the correct status.
- 🔷 Move to done.

### Success scenario

- The desktop controller opens the local `fastboy` server and stays on the main window.
- The Android controller opens the same local server and stays on Dashboard.
- `/var/log/argusrm/server.log` records `hello` or `resume` for `argus-controller` on those connects.
- The server log does not close those sockets with `failed certificate`.
- After a server restart, those same controller certificates still connect.
- `argus.sqlite` is owned by `argusrm`, and disk backup no longer logs `Permission denied` on that file.
- A controller whose certificate is not in `agent` tests `OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED`. The window does not say the server did not answer.
- Registering this desktop again after that rejection removes the old local controller row, then issues a new certificate.

### Current behavior

- What you said
  - Connecting to the local server from the desktop controller and Android seems to be failing.
  - Pasted the `sqlite3` listing and `ls -la /var/lib/argusrm/`.
  - Pasted `sudo ls -la /var/lib/argusrm/` after the 07:59 restart. Said this did not fix anything.
  - Said the bug is the connect, not the ownership.
  - Asked how the fingerprints were lost. A recent update should not have lost them.
  - Said emulator testing with this local machine started today, and the database was lost instantly.
  - Approved Phase 3.
  - Said a certificate is already registered for that IP, and maybe that machine, so a new registration can fail if that machine or registration UUID already exists.
  - Pointed at the Bootstrap `connect_error` string test and said not to test strings.
  - Said OLLMchat now stores the connect error object rather than a code and a string, and that the hello-storing patch is applied. Argus callers need to follow both.
- Tool calls
  - Read `~/.cache/argusrm/controller.log`, `/var/log/argusrm/server.log`, `/var/log/argusrm/server-root.log`, and `/var/log/argusrm/server.log.1`.
  - `ss`, `ps`, `systemctl status argusrm-server`, `journalctl -u argusrm-server`.
  - `adb -s emulator-5554` package, pid, `controller.log`, credentials, and `server.sqlite`.
  - Read desktop `~/.config/argusrm/server.sqlite` and libsecret controller certificates.
  - Hash the desktop `fastboy` client certificate and the Android management client certificate.
  - Convert `agent.created` values and read journal around the `argus.sqlite` mtime.
  - Read `/var/log/argusrm/server.log`, desktop `controller.log`, and journal around 17:39–17:41.
  - `adb devices`. No emulator was attached.
- Observable outcome
  - Desktop `controller.log` at 07:45:03 opened `tcp://127.0.0.1:817`, sent `RPC-Daemon.resume`, then logged `Unexpected early end-of-stream` and `management hello failed 127.0.0.1:817 call timed out`.
  - Server log at 07:45:03 received that resume and closed the socket for failed certificate `1413920e9318da98caf2a1271f4bed47b392f92d51963c5f1667da9ce2f02108`.
  - Android `controller.log` opened `tcp://192.168.0.91:817`, sent `RPC-Daemon.resume`, then logged the same early end-of-stream and hello timeout.
  - Server log closed the Android sockets for failed certificate `2eb56f299a537751d830d0aa8acefbe00ad5e6b3b42455a59eadffcded6f1fdb`.
  - Local agent `hello argus-agent 1 0.1.164` succeeded at 07:42:44.
  - Every disk backup since the 07:42:37 server start logged `Error promoting database backup` `Permission denied` on `argus.sqlite`.
  - `argus.sqlite` is `-rw-r--r-- root root`, mtime `Dec 23 21:19`.
  - `argus.sqlite.new` is `-rw-r--r-- argusrm argusrm`, mtime `Dec 26 07:42`.
  - Both files list controller id 18 fingerprint `36ab745204be08487f4c0341d97b914c4e79e8856af33d8eee3e8c3d9edbc5de` hostname `fastboy` version `0.1.145`.
  - Both files list controller id 28 fingerprint `9724047d88bcd07eba3faf56af540c7a343be6cfbd140b1bfdf58ac1e4faff69` hostname `Android SM-S9380 Samsung Galaxy S25 Ultra` version `0.1.145`.
  - Neither file contains `1413920e…`, `2eb56f29…`, or `ef12361f…`.
  - After the 07:59 restart, `argus.sqlite` is `-rw-r--r-- argusrm argusrm`, size `5750784`, mtime `Dec 26 07:59`.
  - Disk backup after that restart does not log `Permission denied`.
  - Desktop `controller.log` at 08:00:33 opened `tcp://127.0.0.1:817`, sent `RPC-Daemon.resume`, then logged `Unexpected early end-of-stream` and `management hello failed 127.0.0.1:817 call timed out`.
  - Server log at 08:00:33 closed that resume for failed certificate `1413920e9318da98caf2a1271f4bed47b392f92d51963c5f1667da9ce2f02108`.
  - Desktop `controller.log` at 08:00:26 resumed another server and opened the main window. That success is not the local `fastboy` connect.
  - Android `controller.log` at 08:02:25 opened `tcp://192.168.0.91:817`, sent `RPC-Daemon.resume`, then logged the same early end-of-stream and hello timeout.
  - Server log at 08:02:25 closed that resume for failed certificate `2eb56f299a537751d830d0aa8acefbe00ad5e6b3b42455a59eadffcded6f1fdb`.
  - Server log at 17:39:22 closed desktop resume for fingerprint `1413920e…`.
  - Journal at 17:39:31 ran `pkexec argusrm-server --give-me-a-certificate controller`.
  - Journal at 17:41:23 ran that same certificate command again.
  - Journal at 17:41:25 ran `pkexec argusrm-controller --local-reregister`.
  - Server log at 17:41:25 recorded `Registration.deregister`, then `Registration.certificate`, then `resume argus-controller 1 0.1.164`.
  - Desktop `controller.log` at 17:41:17 opened the local session and received replies through `Agent.list` and later management calls.

### Codebase observed behavior

- [`server/Net/SslListen.vala`](../../../server/Net/SslListen.vala) stores the peer certificate SHA-256 on the connection after the TLS handshake.
- [`server/Net/SslConnection.vala`](../../../server/Net/SslConnection.vala) `allow_request` looks up that fingerprint in `agent`. Status `1` is allowed. A pending controller row is allowed on `RPC-Daemon.hello` or `RPC-Daemon.resume`. Any other case logs `closing connection for failed certificate`, replies `certificate not registered` with `CERT_NOT_REGISTERED`, and stops the socket.
- [`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `use` tests `connect_error.code`. `CERT_NOT_REGISTERED` is stored in `cert_failure`. `connect_give_up` shows that message.
- [`../../../../OLLMchat/libocrpc/Client/Session.vala`](../../../../OLLMchat/libocrpc/Client/Session.vala) `connect_error` is the last connect `OLLMrpc.Error`, or null after success. A hello error reply keeps that object, so a caller can test `connect_error.code`. `finish_hello` stores the hello daemon on `Session.hello` before the client version check. A server version refusal is `INVALID_PARAMS` and does not store that daemon. A close with no reply becomes `call timed out`.
- [`../../../../OLLMchat/libollmchat/Settings/FilesdClient.vala`](../../../../OLLMchat/libollmchat/Settings/FilesdClient.vala) calls hello itself and returns `hello.error.code`. [`agent/Connection.vala`](../../../agent/Connection.vala) tests `response.error.code == CERT_NOT_REGISTERED` on its own hello call.
- [`../../../../OLLMchat/ollmfilesd/SslConnection.vala`](../../../../OLLMchat/ollmfilesd/SslConnection.vala) replies `CERT_NOT_REGISTERED` for an unknown fingerprint. Argus `allow_request` now sends that same error, then closes.
- [`server/Registration.vala`](../../../server/Registration.vala) `certificate` refuses a local controller certificate when a `status = 1` row already exists for that username and hostname. The reply is `This machine is already registered.`
- [`controller/Application.vala`](../../../controller/Application.vala) `--local-reregister` calls `Registration.deregister` for this username, then `Registration.certificate`. That removes the old local controller row first.
- [`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) **Register on this machine** runs `--give-me-a-certificate` and does not deregister first.
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) PIN enroll for a controller replaces an active row with the same username and hostname. Bulk enroll refuses an accepted `request_hash` with `This machine is already registered.` Controllers cannot use bulk enroll.

```vala
			GLib.debug("closing connection for failed certificate %s (%s)",
				this.cert_fingerprint, request.method);
			request.reply(new OLLMrpc.Response() {
				error = new OLLMrpc.Error.CERT_NOT_REGISTERED("certificate not registered")
			});
```

- [`server/Application.vala`](../../../server/Application.vala) `fork` drops the child to `argusrm`. The worker opens `SQ.Database` on `/var/lib/argusrm/argus.sqlite` with autosave.
- The same constructor opens that database for every `new Application()`, including `--help` and `--give-me-a-certificate`. Shutdown then calls `this.db.backup_real()`.
- [`server/main.vala`](../../../server/main.vala) runs `--help`, `--give-me-a-certificate`, and `--foreground` in the starting process and does not call `fork`. A root `--help` therefore loads the live file and can write it back as root.
- [`server/Application.vala`](../../../server/Application.vala) `issue_local_certificate` requires root. That path must stay root.
- [`../../../../OLLMchat/libocsqlite/Database.vala`](../../../../OLLMchat/libocsqlite/Database.vala) `load_from_file` restores only `filename`. `backup_real` writes `filename.new`, then copies that file over `filename`. A failed copy leaves the warning at line 256.
- [`server/Net/FirewallServer.vala`](../../../server/Net/FirewallServer.vala) `listen` already `chown`s the firewall socket to the `argusrm` uid.
- [`debian/argusrm-server.postinst`](../../../debian/argusrm-server.postinst) `chown -R argusrm:argusrm /var/lib/argusrm`. A `ninja install` does not run that script.
- Desktop [`controller/linux/Server.vala`](../../../controller/linux/Server.vala) loads the `fastboy` PEMs from libsecret. The stored client certificate SHA-256 is `1413920e9318da98caf2a1271f4bed47b392f92d51963c5f1667da9ce2f02108`. Subject `CN=root@fastboy`. Issuer `CN=Argus Server CA`. `notBefore=Dec 23 14:04:02 2026 GMT`.
- Android credential `192.168.122.1.json` holds hostname `fastboy`. The client certificate SHA-256 is `2eb56f299a537751d830d0aa8acefbe00ad5e6b3b42455a59eadffcded6f1fdb`. Issuer `CN=Argus Server CA`. `notBefore=Dec 25 22:52:09 2026 GMT`.
- TLS handshake for those connects succeeded, so the running server CA still signed the presented client certificates.

### Debugging

#### Current debug output

- `/home/alan/.cache/argusrm/controller.log`, 2026-12-26, desktop controller.

```
07:45:03.330617: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
07:45:03.333216: G_LOG_LEVEL_WARNING : TlsSession.vala:286: Unexpected early end-of-stream
07:45:03.333267: G_LOG_LEVEL_CRITICAL : Session.vala:341: RPC failed RPC-Daemon.resume id=1: call timed out
07:45:03.333859: G_LOG_LEVEL_DEBUG : TlsSession.vala:201: disconnect socket_path=tcp://127.0.0.1:817 pending=0
07:45:03.339995: G_LOG_LEVEL_WARNING : Bootstrap.vala:1051: management hello failed 127.0.0.1:817 call timed out
```

  - The local resume to `127.0.0.1:817` failed.
- `/var/log/argusrm/server.log`, same morning, after `ninja -C build install` and server restart at 07:42.

```
07:42:37.291566: G_LOG_LEVEL_WARNING : Database.vala:256: Error promoting database backup /var/lib/argusrm/argus.sqlite.new → /var/lib/argusrm/argus.sqlite: Error opening file “/var/lib/argusrm/argus.sqlite”: Permission denied
07:42:44.698721: G_LOG_LEVEL_DEBUG : Daemon.vala:71: hello argus-agent 1 0.1.164
07:44:30.015468: G_LOG_LEVEL_DEBUG : SslConnection.vala:146: closing connection for failed certificate 2eb56f299a537751d830d0aa8acefbe00ad5e6b3b42455a59eadffcded6f1fdb (RPC-Daemon.resume)
07:45:03.332275: G_LOG_LEVEL_DEBUG : SslConnection.vala:146: closing connection for failed certificate 1413920e9318da98caf2a1271f4bed47b392f92d51963c5f1667da9ce2f02108 (RPC-Daemon.resume)
```

  - Agent hello succeeded. Each controller handshake then closed on the fingerprint check.
- `emulator-5554` `cache/argusrm/controller.log`, same morning. Emulator clock is UTC.

```
23:44:29.465687: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
23:44:29.540162: G_LOG_LEVEL_WARNING : TlsSession.vala:286: Unexpected early end-of-stream
23:45:58.528373: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
23:45:58.539674: G_LOG_LEVEL_WARNING : TlsSession.vala:286: Unexpected early end-of-stream
```

  - Android reached the local server and lost the socket on resume.
- User `ls -la /var/lib/argusrm/`, 2026-12-26.

```
-rw-r--r--   1 root    root    5746688 Dec 23 21:19 argus.sqlite
-rw-r--r--   1 argusrm argusrm 5750784 Dec 26 07:42 argus.sqlite.new
```

  - The live file is root-owned and last written on Dec 23. The worker can read it and cannot replace it.
- User `sqlite3` listing of both files, 2026-12-26.

```
18  36ab745204be08487f4c0341d97b914c4e79e8856af33d8eee3e8c3d9edbc5de  1       1              fastboy                                    root      0.1.145  1795318258
28  9724047d88bcd07eba3faf56af540c7a343be6cfbd140b1bfdf58ac1e4faff69  1       1              Android SM-S9380 Samsung Galaxy S25 Ultra  u0_a668   0.1.145  1797043256
```

  - The loaded controller rows are the older certificates. The certificates presented this morning are absent.
- `/var/log/argusrm/server.log`, after install of the ownership repair and restart at 07:59:06.

```
07:59:07.217996: G_LOG_LEVEL_DEBUG : Database.vala:181: disk backup requested
07:59:13.627884: G_LOG_LEVEL_DEBUG : Daemon.vala:71: hello argus-agent 1 0.1.164
07:59:21.921536: G_LOG_LEVEL_DEBUG : SslConnection.vala:146: closing connection for failed certificate 1413920e9318da98caf2a1271f4bed47b392f92d51963c5f1667da9ce2f02108 (RPC-Daemon.resume)
07:59:44.124670: G_LOG_LEVEL_DEBUG : SslConnection.vala:146: closing connection for failed certificate 1413920e9318da98caf2a1271f4bed47b392f92d51963c5f1667da9ce2f02108 (RPC-Daemon.resume)
```

  - Disk backup no longer logs `Permission denied`. The desktop controller fingerprint is still rejected.
- `/home/alan/.cache/argusrm/controller.log`, 07:59:44, after that restart.

```
07:59:44.122084: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
07:59:44.125570: G_LOG_LEVEL_WARNING : TlsSession.vala:286: Unexpected early end-of-stream
07:59:44.125631: G_LOG_LEVEL_CRITICAL : Session.vala:341: RPC failed RPC-Daemon.resume id=1: call timed out
07:59:44.126595: G_LOG_LEVEL_WARNING : Bootstrap.vala:1051: management hello failed 127.0.0.1:817 call timed out
```

  - The desktop controller still loses the local resume.
- User `sudo ls -la /var/lib/argusrm/`, after the 07:59 restart.

```
-rw-r--r--   1 argusrm argusrm 5750784 Dec 26 07:59 argus.sqlite
```

  - The live file is owned by `argusrm` and was written at restart.
- `/var/log/argusrm/server.log` and desktop `controller.log`, 08:00:33.

```
08:00:33.797966: G_LOG_LEVEL_DEBUG : SslConnection.vala:146: closing connection for failed certificate 1413920e9318da98caf2a1271f4bed47b392f92d51963c5f1667da9ce2f02108 (RPC-Daemon.resume)
```

```
08:00:33.795217: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
08:00:33.798878: G_LOG_LEVEL_WARNING : TlsSession.vala:286: Unexpected early end-of-stream
08:00:33.802227: G_LOG_LEVEL_WARNING : Bootstrap.vala:1051: management hello failed 127.0.0.1:817 call timed out
```

  - Local connect still fails on the missing fingerprint. Ownership repair did not restore that row.
- Android emulator `controller.log`, 08:02:25 HKT. Emulator clock is UTC.

```
00:02:25.278477: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
00:02:25.290052: G_LOG_LEVEL_WARNING : TlsSession.vala:286: Unexpected early end-of-stream
00:02:25.434324: G_LOG_LEVEL_WARNING : Bootstrap.vala:1051: management hello failed 192.168.0.91:817 call timed out
```

- `/var/log/argusrm/server.log`, same connect.

```
08:02:25.797775: G_LOG_LEVEL_DEBUG : SslConnection.vala:146: closing connection for failed certificate 2eb56f299a537751d830d0aa8acefbe00ad5e6b3b42455a59eadffcded6f1fdb (RPC-Daemon.resume)
```

  - Android local connect still fails on the missing emulator fingerprint.
- `/var/log/argusrm/server.log`, 17:39–17:41, after the 17:24 server start.

```
17:39:22.414439: G_LOG_LEVEL_DEBUG : SslConnection.vala:146: closing connection for failed certificate 1413920e9318da98caf2a1271f4bed47b392f92d51963c5f1667da9ce2f02108 (RPC-Daemon.resume)
17:39:31.417801: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=2 method=Registration.certificate conn=0x556e339b1280
17:41:24.060265: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=2 method=Registration.certificate conn=0x556e335df6c0
17:41:25.750490: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=2 method=Registration.deregister conn=0x556e335df530
17:41:25.775768: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=3 method=Registration.certificate conn=0x556e335df530
17:41:25.991176: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.164
```

  - Resume still failed on the old fingerprint. Two certificate commands ran. Re-register then removed the old row, issued a new certificate, and resume succeeded.
- Desktop `controller.log`, 17:41:17, after that re-register.

```
17:41:16.737347: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=1 method=RPC-Daemon.resume
17:41:17.622027: G_LOG_LEVEL_DEBUG : Session.vala:443: replied id=1
17:41:17.622226: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=1
```

  - The desktop controller opened the local server.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✅ Phase 1 — server keeps `argus.sqlite` owned by `argusrm`

- Why: the worker cannot persist `agent` rows while `argus.sqlite` is `root:root`. The constructor opens that file for `--help` as well, and shutdown writes it back. A service start must give the file to `argusrm` itself. A later root one-shot must not leave it root-owned.
- Where: [`server/Application.vala`](../../../server/Application.vala) `fork`, constructor, shutdown, and `command_line`; [`server/main.vala`](../../../server/main.vala) `--help` and `--foreground`.
- Depends on: none. This does not restore certificates that are already missing from the file.
- No new method.
- `--give-me-a-certificate` stays root. `--help` and `--foreground` drop to `argusrm` after the files are given to that user.

#### Add — `fork` parent gives the data directory and sqlite files to the worker

Place after `Posix.close(pipe_fds[0])` and before `Application.debug_log_name`.

```vala
			if (GLib.FileUtils.test(Argus.SERVER_DATA_DIR, GLib.FileTest.IS_DIR) &&
				Posix.chown(Argus.SERVER_DATA_DIR, worker.pw_uid, worker.pw_gid) != 0) {
				GLib.printerr("error: could not give %s to argusrm\n", Argus.SERVER_DATA_DIR);
				return 1;
			}
			var sqlite = GLib.Path.build_filename(Argus.SERVER_DATA_DIR, "argus.sqlite");
			if (GLib.FileUtils.test(sqlite, GLib.FileTest.EXISTS) &&
				Posix.chown(sqlite, worker.pw_uid, worker.pw_gid) != 0) {
				GLib.printerr("error: could not give %s to argusrm\n", sqlite);
				return 1;
			}
			var sqlite_new = sqlite + ".new";
			if (GLib.FileUtils.test(sqlite_new, GLib.FileTest.EXISTS) &&
				Posix.chown(sqlite_new, worker.pw_uid, worker.pw_gid) != 0) {
				GLib.printerr("error: could not give %s to argusrm\n", sqlite_new);
				return 1;
			}
```

#### Add — constructor gives the same files to `argusrm` when the process is root

Place after the `scripts` directory exists and before `this.db = new SQ.Database`. Repeat the sqlite `chown` after the database opens, in case that open created the file.

```vala
			if (Posix.geteuid() == 0) {
				unowned Posix.Passwd? worker = Posix.getpwnam("argusrm");
				if (worker == null) {
					GLib.printerr("error: user argusrm does not exist\n");
					Process.exit(1);
				}
				if (Posix.chown(data_dir, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", data_dir);
					Process.exit(1);
				}
				if (Posix.chown(git_dir, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", git_dir);
					Process.exit(1);
				}
				if (Posix.chown(scripts_dir, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", scripts_dir);
					Process.exit(1);
				}
				var sqlite = GLib.Path.build_filename(data_dir, "argus.sqlite");
				if (GLib.FileUtils.test(sqlite, GLib.FileTest.EXISTS) &&
					Posix.chown(sqlite, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", sqlite);
					Process.exit(1);
				}
				var sqlite_new = sqlite + ".new";
				if (GLib.FileUtils.test(sqlite_new, GLib.FileTest.EXISTS) &&
					Posix.chown(sqlite_new, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", sqlite_new);
					Process.exit(1);
				}
			}
```

#### Add — shutdown gives the sqlite files back after a root backup

Place after `this.db.backup_real()`.

```vala
				if (Posix.geteuid() == 0) {
					unowned Posix.Passwd? worker = Posix.getpwnam("argusrm");
					if (worker != null) {
						if (GLib.FileUtils.test(this.db.filename, GLib.FileTest.EXISTS) &&
							Posix.chown(this.db.filename, worker.pw_uid, worker.pw_gid) != 0) {
							GLib.printerr("error: could not give %s to argusrm\n", this.db.filename);
						}
						if (GLib.FileUtils.test(this.db.filename + ".new", GLib.FileTest.EXISTS) &&
							Posix.chown(this.db.filename + ".new", worker.pw_uid, worker.pw_gid) != 0) {
							GLib.printerr("error: could not give %s to argusrm\n",
								this.db.filename + ".new");
						}
					}
				}
```

#### Add — `--give-me-a-certificate` gives the sqlite files back before `_exit`

Place after `issue_local_certificate` and before `Posix._exit(code)`.

```vala
				if (Posix.geteuid() == 0) {
					unowned Posix.Passwd? worker = Posix.getpwnam("argusrm");
					if (worker != null) {
						if (GLib.FileUtils.test(this.db.filename, GLib.FileTest.EXISTS) &&
							Posix.chown(this.db.filename, worker.pw_uid, worker.pw_gid) != 0) {
							GLib.printerr("error: could not give %s to argusrm\n", this.db.filename);
						}
						if (GLib.FileUtils.test(this.db.filename + ".new", GLib.FileTest.EXISTS) &&
							Posix.chown(this.db.filename + ".new", worker.pw_uid, worker.pw_gid) != 0) {
							GLib.printerr("error: could not give %s to argusrm\n",
								this.db.filename + ".new");
						}
					}
				}
```

#### Replace with — `main` drops `--help` and `--foreground` to `argusrm` when root

`--give-me-a-certificate` stays on the root path.

```vala
			switch (arg) {
				case "--help":
				case "-h":
				case "--foreground":
					if (Posix.geteuid() == 0) {
						unowned Posix.Passwd? worker = Posix.getpwnam("argusrm");
						if (worker == null) {
							GLib.printerr("error: user argusrm does not exist\n");
							return 1;
						}
						if (GLib.FileUtils.test(Argus.SERVER_DATA_DIR, GLib.FileTest.IS_DIR) &&
							Posix.chown(Argus.SERVER_DATA_DIR, worker.pw_uid, worker.pw_gid) != 0) {
							GLib.printerr("error: could not give %s to argusrm\n",
								Argus.SERVER_DATA_DIR);
							return 1;
						}
						var sqlite = GLib.Path.build_filename(Argus.SERVER_DATA_DIR, "argus.sqlite");
						if (GLib.FileUtils.test(sqlite, GLib.FileTest.EXISTS) &&
							Posix.chown(sqlite, worker.pw_uid, worker.pw_gid) != 0) {
							GLib.printerr("error: could not give %s to argusrm\n", sqlite);
							return 1;
						}
						var sqlite_new = sqlite + ".new";
						if (GLib.FileUtils.test(sqlite_new, GLib.FileTest.EXISTS) &&
							Posix.chown(sqlite_new, worker.pw_uid, worker.pw_gid) != 0) {
							GLib.printerr("error: could not give %s to argusrm\n", sqlite_new);
							return 1;
						}
						Posix.gid_t[] groups = { worker.pw_gid };
						if (Linux.setgroups(groups) != 0 ||
							Posix.setgid(worker.pw_gid) != 0 ||
							Posix.setuid(worker.pw_uid) != 0) {
							GLib.printerr("error: could not drop to argusrm\n");
							return 1;
						}
					}
					var app = new Application();
					return app.run(args);
				case "--give-me-a-certificate":
					var cert_app = new Application();
					return cert_app.run(args);
				case "--restart":
					return new Argus.Shared.Restart().systemctl();
				default:
					break;
			}
```

#### ✅ Phase 2 — restore connect by registering the current controllers again

- Why: connect fails because `allow_request` closes `RPC-Daemon.resume` for fingerprints that are not in `agent`. The desktop fingerprint is `1413920e…`. The emulator fingerprint is `2eb56f29…`. Those certificates were issued after the Dec 23 live file and were never written to disk. Re-register writes new rows now that the worker can persist them.
- Desktop: **Re-register this machine**, which runs `pkexec argusrm-controller --local-reregister`.
- Android emulator: register against this server again.
- Confirm `/var/log/argusrm/server.log` has `hello argus-controller` for those connects.
- Confirm a later server restart still accepts those same certificates.
- Desktop **Register on this machine** is `Registration.certificate`. That call refuses while a `status = 1` controller row still exists for this username and hostname. The window then says `This machine is already registered.` **Re-register this machine** deletes that row first.
- Local `Registration.certificate` does not store `request_hash`. The local already-registered check is username and hostname. Bulk agent enroll is the path that refuses an existing registration request hash.

#### ✅ Phase 3 — reply `certificate not registered` instead of closing with no RPC error

- Why: the controller currently logs `call timed out` and `did not answer`. The server already knows the certificate is not in `agent`. [`../../../../OLLMchat/ollmfilesd/SslConnection.vala`](../../../../OLLMchat/ollmfilesd/SslConnection.vala) replies `CERT_NOT_REGISTERED` in that case.
- Where: [`server/Net/SslConnection.vala`](../../../server/Net/SslConnection.vala) `allow_request`, [`docs/rpc-commands.md`](../../rpc-commands.md), [`docs/rpc-upgrades.md`](../../rpc-upgrades.md), and `CHANGELOG.md`. Bootstrap tests `connect_error.code`. Version mismatch reads `Session.hello` when the daemon was stored, and `INVALID_PARAMS` when the server refused the hello.
- This does not restore connect by itself. Connect still needs the new `agent` rows from Phase 2.
- The reply is sent, then the existing firewall refresh and socket close still run.
- No new method.
- 🚫 Do not test `connect_error` against `certificate not registered`.

##### `server/Net/SslConnection.vala` — `allow_request` replies `CERT_NOT_REGISTERED`

**Where:** `allow_request` docblock, and the failed-certificate block after the fingerprint lookup.

###### Remove

```vala
		 * A pending controller row becomes active on its first
		 * ''RPC-Daemon.hello''. That hello replaces a live socket
		 * for the same id. ''Relay.join'' and ''Relay.view'' do not.
```

###### Replace with

```vala
		 * A pending controller row becomes active on its first
		 * ''RPC-Daemon.hello''. That hello replaces a live socket
		 * for the same id. ''Relay.join'' and ''Relay.view'' do not.
		 * An unknown certificate receives ''certificate not registered''.
```

###### Remove

```vala
			GLib.debug("closing connection for failed certificate %s (%s)",
				this.cert_fingerprint, request.method);
			string[] values = {};
```

###### Replace with

```vala
			GLib.debug("closing connection for failed certificate %s (%s)",
				this.cert_fingerprint, request.method);
			request.reply(new OLLMrpc.Response() {
				error = new OLLMrpc.Error.CERT_NOT_REGISTERED("certificate not registered")
			});
			string[] values = {};
```

##### `controller/dialog/Bootstrap.vala` — show `certificate not registered`

**Where:** the `version_failure` field, `check` reset, `use` hello failure, and `connect_give_up` body.

**Depends on:** `OLLMrpc.Client.Session.connect_error` as `OLLMrpc.Error`, and `Session.hello`.

###### Add — after `version_failure`

```vala
		private string cert_failure = "";
```

###### Add — in `check`, after `this.version_failure = "";`

```vala
			this.cert_failure = "";
```

###### Add — in `use`, after `this.opened = true;`

```vala
			this.cert_failure = "";
```

###### Remove — `use` hello failure

```vala
					GLib.warning("management hello failed %s:%u %s",
						host, (uint) server.port, rpc.connect_error);
					var mismatch = rpc.connect_error.has_prefix("The server is ") &&
						rpc.connect_error.contains(". This client is ");
					if (mismatch) {
						var detail = rpc.connect_error;
						if (server.name != "" && server.name != host) {
							detail = server.name + "\n" + rpc.connect_error;
						}
						this.version_failure = detail;
					}
```

###### Replace with — `use` hello failure

```vala
					GLib.warning("management hello failed %s:%u %s",
						host, (uint) server.port, rpc.connect_error.message);
					if (rpc.connect_error.code == (int) OLLMrpc.RpcErrorCode.INVALID_PARAMS ||
						(rpc.hello.session_uuid != "" &&
						rpc.hello.compare(Argus.VERSION, 2) < 0)) {
						var detail = rpc.connect_error.message;
						if (server.name != "" && server.name != host) {
							detail = server.name + "\n" + rpc.connect_error.message;
						}
						this.version_failure = detail;
					}
					if (rpc.connect_error.code ==
						(int) OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED) {
						this.cert_failure = rpc.connect_error.message;
					}
```

###### Add — in `connect_give_up`, after the `did not answer` body is chosen

```vala
			if (this.cert_failure != "") {
				body = this.cert_failure;
			}
```

##### Callers that print `connect_error`

**Why:** the field is no longer a string. Each read uses `connect_error.message`. A failed `connect` leaves that object set.

**Where:** each Argus read of session `connect_error`.

###### Replace with — [`controller/Session.vala`](../../../controller/Session.vala) pool wait failure

```vala
				this.connect_error = new OLLMrpc.Error.from_glib(e);
```

###### Replace with — [`controller/Session.vala`](../../../controller/Session.vala) reconnect warning

```vala
					this.connect_error != null ? this.connect_error.message : e.message);
```

###### Replace with — remaining prints and throws

Each remaining `connect_error` read becomes `connect_error.message`. [`server/tests/registration-local-login.vala`](../../../server/tests/registration-local-login.vala) prints that message when TLS hello fails. [`tests/controller-cli-hello.vala`](../../../tests/controller-cli-hello.vala) uses `rpc.connect_error.message` as the failure text.

##### `docs/rpc-commands.md` — hello and resume unknown certificate

**Where:** `RPC-Daemon.hello`, before `The method is server/Daemon.vala`. Same sentence on `RPC-Daemon.resume`.

###### Add — last bullet of `RPC-Daemon.hello`

```markdown
- An unknown certificate on the app socket is `certificate not registered` with `OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED`. The server then closes that socket.
```

###### Add — last bullet of `RPC-Daemon.resume`

```markdown
- An unknown certificate on the app socket is `certificate not registered` with `OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED`. The server then closes that socket.
```

##### `docs/rpc-upgrades.md` — unknown certificate reply

**Where:** `### Changes`, first entry.

###### Add — first entry under `### Changes`

```markdown
#### `RPC-Daemon.hello` / `RPC-Daemon.resume` unknown certificate — 0.1.164

An unknown certificate on the app socket used to close with no reply. The server now replies `certificate not registered` with `OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED`, then closes. Arguments stay the same. A client older than **0.1.164** already reads a hello error message. An agent already treats `CERT_NOT_REGISTERED` as not registered.
```

##### `CHANGELOG.md` — unknown certificate reply

**Where:** `## [0.1.164]` **Fixed**, first bullet.

###### Add — first bullet under **Fixed**

```markdown
- The server replies `certificate not registered` when the management certificate is not in `agent`.
```

### LLM

- ℹ️ Host `fastboy`. LAN `192.168.0.91`. Emulator host alias `10.0.3.1`. Local management port `817`.
- ℹ️ Installed `/usr/bin/argusrm-server` and `/usr/bin/argusrm-controller` mtime `Dec 26 07:42`. Journal: `sudo ninja -C build install` at 07:42:02, then `argusrm-server` restart at 07:42:21 and 07:42:37.
- ℹ️ Earlier Argus installs that restarted the server after the freeze: Dec 23 21:30, 21:31, 21:35, 21:40, 21:51, 22:00, Dec 24 20:37, 22:19, 22:23, 22:25, 23:55, Dec 25 00:17, Dec 26 07:42.
- ℹ️ The process that ran until 07:42 was pid 319812, started `Dec 25 00:18:09`. Android certificate `notBefore=Dec 25 22:52:09 2026 GMT` is `Dec 26 06:52 HKT`, inside that process lifetime.
- ℹ️ Desktop `fastboy` certificate `notBefore=Dec 23 14:04:02 2026 GMT` is `Dec 23 22:04 HKT`. Journal shows `pkexec argusrm-controller --local-reregister` at `Dec 23 22:04:02`.
- ℹ️ `agent.created` `1795318258` is `2026-11-22 11:30:58 HKT`. `1797043256` is `2026-12-12 10:40:56 HKT`.
- ℹ️ The connect bug: TLS succeeds, then `allow_request` closes `RPC-Daemon.resume` because the presented controller fingerprint is not in `agent`. The controller reports a timeout.
- ℹ️ Why those fingerprints are missing: `argus.sqlite` was `root:root` mode `644`. The `argusrm` worker loaded it, wrote `argus.sqlite.new`, and could not copy that file over the live file. Restart loaded the Dec 23 live file. Controller certificates issued after that write existed only in the previous process memory.
- ℹ️ That is why agent hello still works: the local agent row is older than the Dec 23 live file. The presented controller certificates are newer, so `allow_request` finds no matching fingerprint.
- ℹ️ Ownership repair made the live file writable. It did not put the missing controller fingerprints back. Connect stays closed until those controllers register again.
- ℹ️ `.new` after 07:42 matches the live file because the restarted worker dumped the stale load. The pre-restart `.new` was overwritten.
- ℹ️ The loss seen today was the `07:42` restart. The emulator had already connected to local `fastboy` this morning. After that restart the same certificate was rejected.
- ℹ️ 2026-12-26-ISSUE-android-resume-reconnect-loop.md records emulator `RPC-Daemon.resume` success at `06:52` HKT, Dashboard **fastboy**, and server `resume argus-controller 1 0.1.159` at `06:54:38`. That was pid 319812, started `Dec 25 00:18`.
- ℹ️ `07:42:02` `sudo ninja -C build install`. Server restart `07:42:21` and `07:42:37`. Emulator resume at `07:44` HKT then failed. Desktop local resume at `07:45:03` failed the same way.
- ℹ️ The live file had already stopped updating on `Dec 23 21:19`. The `07:42` restart loaded that frozen file. The emulator row from this morning was only in pid 319812 memory, so the restart dropped it at once.
- ℹ️ The recent update did not delete fingerprints from a healthy live file. It restarted a server whose live file could not be replaced.
- ℹ️ `Dec 23 21:18:38` `pkexec argusrm-server --give-me-a-certificate controller` ran as root. `Dec 23 21:19:20` `sudo su`. `Dec 23 21:19:27` `argusrm-server --help` ran as uid 0. The constructor opens the database before help is printed. Shutdown `backup_real` then wrote the live file as root, mode `644`.
- ℹ️ After that write, the `argusrm` worker could still read `argus.sqlite` and could not replace it. `backup_real` wrote `argus.sqlite.new` and left the live file at the Dec 23 snapshot. Each later restart loaded that snapshot.
- ℹ️ Desktop `fastboy` row id 10 was deleted at `Dec 23 22:03:16`. `pkexec argusrm-controller --local-reregister` ran at `Dec 23 22:04:02` and issued fingerprint `1413920e…`. That row lived in the running server. It was never on the frozen live file.
- ℹ️ Emulator fingerprint `2eb56f29…` was issued `Dec 26 06:52` while pid 319812 was running. Local connect to **fastboy** succeeded until the `07:42` restart. That row stayed in memory only.
- ℹ️ Restarts after the live file froze: Dec 23 21:31, 21:35, 21:40, 21:51, 22:00, Dec 24 20:39, 22:26, 23:56, Dec 25 00:18, Dec 26 07:42. Local re-register ran at Dec 23 21:35, 21:40, and 22:04, which put a new desktop certificate back into memory after those Dec 23 restarts. No local re-register after Dec 23 22:04.
- ℹ️ `/var/log/argusrm/server.log` is opened with mode `w`, so each server start replaces the previous worker log. The Dec 24 and Dec 25 worker logs are gone. Desktop also has saved companies `Texon` and `sgdb1`, so a successful controller window on those days does not prove local `fastboy` resume succeeded after the freeze.
- ℹ️ `--foreground` skips `fork` and stays root. `--give-me-a-certificate` stays root and `Posix._exit`s, so shutdown may not run.
- ℹ️ Desktop 07:44:56 successful resume is absent from the local server log, so that session was a remote company.
- ℹ️ Fingerprint `ef12361f…` is not the current Android management cert and not the current desktop `fastboy` cert.
- ℹ️ Physical phone controller id 28 is still on disk. This report is about the desktop `fastboy` cert and the emulator cert.
- 🚫 Do not copy `argus.sqlite.new` over `argus.sqlite` now. Both files have the stale controller rows.
- 🚫 Do not re-issue controller certificates before `argus.sqlite` is writable by `argusrm`. A new enroll would sit in memory and vanish on the next restart.
- 🚫 Do not start the desktop controller or the Android UI from this session.
- 🚫 Do not edit OLLMchat from this report. Loading a newer `.new` would hide a failed promote. The live file has to stay writable.
- 🚫 Do not treat ownership as the remaining bug. The remaining bug is local connect.
- 🚫 Do not treat `allow_request` as a mistaken reject. It closed fingerprints that are not in `agent`.
- 🚫 Do not ask for a one-off `chown`. The server has to keep the file owned by `argusrm`.
- ✔️ Phase 1 is in the tree. `meson compile -C build` succeeded.
- ✔️ `/usr/bin/argusrm-server` mtime is `Dec 26 07:58`. Parent pid 419150 and worker pid 419158 started at 07:59:06.
- ✔️ After that restart, `/var/log/argusrm/server.log` has `disk backup requested` and no `Error promoting database backup`.
- ✔️ User `sudo ls -la /var/lib/argusrm/` after the 07:59 restart: `argus.sqlite` is `argusrm argusrm`, mtime `Dec 26 07:59`, size `5750784`.
- ℹ️ Desktop resume at 08:00:33 closed for fingerprint `1413920e…`. Android resume at 08:02:25 closed for fingerprint `2eb56f29…`. Those fingerprints were not in `agent` yet.
- ℹ️ At 17:39:22 desktop resume still closed for `1413920e…`.
- ℹ️ Journal at 17:39:31 and 17:41:23 ran `--give-me-a-certificate controller`. That is **Register on this machine**. `Registration.certificate` refuses while the old `fastboy` controller row is still `status = 1`.
- ℹ️ Journal at 17:41:25 ran `--local-reregister`. Server log then shows deregister, certificate, and `resume argus-controller`. Desktop `controller.log` shows `connect ok hello`.
- ✔️ Desktop Phase 2 succeeded after re-register. The Android emulator was not attached at this check.
- ℹ️ Local already-registered is username and hostname on `Registration.certificate`. It is not `request_hash`. `--local-reregister` deletes that username row first.
- ℹ️ Android PIN enroll replaces an active controller row with the same username and hostname. Bulk `request_hash` refusal does not apply to controllers.
- ✔️ Phase 3 server reply and Bootstrap `CERT_NOT_REGISTERED` handling are in the tree.
- 🚫 Bootstrap must not test `connect_error` against `certificate not registered`. That string test was removed.
- ℹ️ OLLMchat 1.4.29 stores `connect_error` as `OLLMrpc.Error`. `Session.hello` already keeps the daemon from a successful hello.
- ℹ️ Server `Daemon.hello` and `resume` refuse a newer client with `INVALID_PARAMS`. That reply does not store `Session.hello`. Client `finish_hello` stores the daemon, then refuses an older server.
- ℹ️ Phase 3 names the rejected certificate. It does not make resume succeed.
- ✅ 2026-12-27: User asked to move this report to done. Android emulator re-register was not re-checked from this session.
- ℹ️ OLLMchat report: 2026-12-26-FEATURE-session-connect-hello-error-code.md.
- ℹ️ Installed `libocrpc` on this machine is still 1.4.28. `build-default` in OLLMchat already has the 1.4.29 vapi.
- ✔️ Argus callers now read `connect_error.message` and `connect_error.code`. Bootstrap version mismatch uses `INVALID_PARAMS`, or a stored resume daemon whose `session_uuid` is set.
- ✔️ Hello and resume use the client version the caller sent. Bootstrap treats a stored resume daemon as the older-server case. Live code no longer names `0.0.0`.
- ⏳ `meson compile -C build` failed. Installed `/usr/share/vala/vapi/ocrpc.vapi` still has `public string connect_error`. First error: `controller/cli/Application.vala:201` `The name 'message' does not exist in the context of 'string'`.
- ℹ️ Compile against installed 1.4.28 `libocrpc` still needs 1.4.29. The user closed this report without that install from this session.
- 🚫 Do not treat local **Register on this machine** as the recovery while the old controller row is still present. Use **Re-register this machine**.
- ℹ️ Nested debug fences in this report closed at column 0, so the sqlite listing broke out of the list. Those fences are now top-level blocks.
- ℹ️ `docs/bug-fix-process.md`, `docs/guide-to-writing-bug-reports.md`, `docs/build.md`, `server/Application.vala`, `server/main.vala`, `server/Net/SslConnection.vala`, `server/Net/FirewallServer.vala`, `debian/argusrm-server.postinst`.
