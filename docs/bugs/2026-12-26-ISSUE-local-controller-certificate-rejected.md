# Local server rejects desktop and Android controller certificates

**Status:** ⏳

### User decisions required

- 💩 Re-register the desktop controller on this machine, then register the Android emulator again. Ownership repair is on disk. Local resume still fails because fingerprint `1413920e…` is not in `agent`.

### User reported

- 🔷 Connecting to the local server from the desktop controller and Android seems to be failing.
- 🔷 Ran the `agent` listing on `argus.sqlite` and `argus.sqlite.new`, and `ls -la /var/lib/argusrm/`.
- 🔷 Add server code that keeps the database owned by the right user. A one-off `chown` is not a long-term solution.
- 🔷 The sqlite listing in this report is broken markdown.
- 🔷 After the ownership repair, `ls -la /var/lib/argusrm/` shows `argus.sqlite` owned by `argusrm`. Connecting still fails.

### Success scenario

- The desktop controller opens the local `fastboy` server and stays on the main window.
- The Android controller opens the same local server and stays on Dashboard.
- `/var/log/argusrm/server.log` records `hello` or `resume` for `argus-controller` on those connects.
- The server log does not close those sockets with `failed certificate`.
- After a server restart, those same controller certificates still connect.
- `argus.sqlite` is owned by `argusrm`, and disk backup no longer logs `Permission denied` on that file.

### Current behavior

- What you said
  - Connecting to the local server from the desktop controller and Android seems to be failing.
  - Pasted the `sqlite3` listing and `ls -la /var/lib/argusrm/`.
  - Pasted `sudo ls -la /var/lib/argusrm/` after the 07:59 restart. Said this did not fix anything.
- Tool calls
  - Read `~/.cache/argusrm/controller.log`, `/var/log/argusrm/server.log`, `/var/log/argusrm/server-root.log`, and `/var/log/argusrm/server.log.1`.
  - `ss`, `ps`, `systemctl status argusrm-server`, `journalctl -u argusrm-server`.
  - `adb -s emulator-5554` package, pid, `controller.log`, credentials, and `server.sqlite`.
  - Read desktop `~/.config/argusrm/server.sqlite` and libsecret controller certificates.
  - Hash the desktop `fastboy` client certificate and the Android management client certificate.
  - Convert `agent.created` values and read journal around the `argus.sqlite` mtime.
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

### Codebase observed behavior

- [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala) stores the peer certificate SHA-256 on the connection after the TLS handshake.
- [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala) `allow_request` looks up that fingerprint in `agent`. Status `1` is allowed. A pending controller row is allowed on `RPC-Daemon.hello` or `RPC-Daemon.resume`. Any other case logs `closing connection for failed certificate` and stops the socket.

```vala
			GLib.debug("closing connection for failed certificate %s (%s)",
				this.cert_fingerprint, request.method);
```

- [`server/Application.vala`](../../server/Application.vala) `fork` drops the child to `argusrm`. The worker opens `SQ.Database` on `/var/lib/argusrm/argus.sqlite` with autosave.
- The same constructor opens that database for every `new Application()`, including `--help` and `--give-me-a-certificate`. Shutdown then calls `this.db.backup_real()`.
- [`server/main.vala`](../../server/main.vala) runs `--help`, `--give-me-a-certificate`, and `--foreground` in the starting process and does not call `fork`. A root `--help` therefore loads the live file and can write it back as root.
- [`server/Application.vala`](../../server/Application.vala) `issue_local_certificate` requires root. That path must stay root.
- [`../../../OLLMchat/libocsqlite/Database.vala`](../../../OLLMchat/libocsqlite/Database.vala) `load_from_file` restores only `filename`. `backup_real` writes `filename.new`, then copies that file over `filename`. A failed copy leaves the warning at line 256.
- [`server/Net/FirewallServer.vala`](../../server/Net/FirewallServer.vala) `listen` already `chown`s the firewall socket to the `argusrm` uid.
- [`debian/argusrm-server.postinst`](../../debian/argusrm-server.postinst) `chown -R argusrm:argusrm /var/lib/argusrm`. A `ninja install` does not run that script.
- Desktop [`controller/linux/Server.vala`](../../controller/linux/Server.vala) loads the `fastboy` PEMs from libsecret. The stored client certificate SHA-256 is `1413920e9318da98caf2a1271f4bed47b392f92d51963c5f1667da9ce2f02108`. Subject `CN=root@fastboy`. Issuer `CN=Argus Server CA`. `notBefore=Dec 23 14:04:02 2026 GMT`.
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

#### Debug code added (remove when complete)

None.

### Proposed fix

#### Phase 1 — server keeps `argus.sqlite` owned by `argusrm`

- Why: the worker cannot persist `agent` rows while `argus.sqlite` is `root:root`. The constructor opens that file for `--help` as well, and shutdown writes it back. A service start must give the file to `argusrm` itself. A later root one-shot must not leave it root-owned.
- Where: [`server/Application.vala`](../../server/Application.vala) `fork`, constructor, shutdown, and `command_line`; [`server/main.vala`](../../server/main.vala) `--help` and `--foreground`.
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

#### Phase 2 — register the current controller certificates again

- Why: the live file is writable and owned by `argusrm`. The desktop fingerprint `1413920e…` is still absent, so `allow_request` still closes local resume. The certificates issued after Dec 23 lived only in the previous process memory.
- Desktop: **Re-register this machine**, which runs `pkexec argusrm-controller --local-reregister`.
- Android emulator: register against this server again.
- Confirm `/var/log/argusrm/server.log` has `hello argus-controller` and no new `Error promoting database backup`.
- Confirm a later server restart still accepts those same certificates.

### LLM

- ℹ️ Host `fastboy`. LAN `192.168.0.91`. Emulator host alias `10.0.3.1`. Local management port `817`.
- ℹ️ Installed `/usr/bin/argusrm-server` and `/usr/bin/argusrm-controller` mtime `Dec 26 07:42`. Journal: `sudo ninja -C build install` at 07:42:02, then `argusrm-server` restart at 07:42:21 and 07:42:37.
- ℹ️ The process that ran until 07:42 was pid 319812, started `Dec 25 00:18:09`. Android certificate `notBefore=Dec 25 22:52:09 2026 GMT` is `Dec 26 06:52 HKT`, inside that process lifetime.
- ℹ️ Desktop `fastboy` certificate `notBefore=Dec 23 14:04:02 2026 GMT` is `Dec 23 22:04 HKT`. Journal shows `pkexec argusrm-controller --local-reregister` at `Dec 23 22:04:02`.
- ℹ️ `agent.created` `1795318258` is `2026-11-22 11:30:58 HKT`. `1797043256` is `2026-12-12 10:40:56 HKT`.
- ℹ️ Root cause: `argus.sqlite` is `root:root` mode `644`. The `argusrm` worker loads it, writes `argus.sqlite.new`, and cannot copy that file over the live file. Restart loads the Dec 23 live file. Controller certificates issued after that write exist only in the previous process memory.
- ℹ️ That is why agent hello still works: the local agent row is older than the Dec 23 live file. The presented controller certificates are newer, so `allow_request` finds no matching fingerprint.
- ℹ️ `.new` after 07:42 matches the live file because the restarted worker dumped the stale load. The pre-restart `.new` was overwritten.
- ℹ️ Journal at `Dec 23 21:19:20` shows `sudo su`. `argus.sqlite` mtime is `Dec 23 21:19`. Journal also shows `argusrm-server --help` as root at `Dec 23 21:19:27`. The constructor opens the database before `command_line` prints help, and shutdown `backup_real` writes the live file as the process user.
- ℹ️ `--foreground` skips `fork` and stays root. `--give-me-a-certificate` stays root and `Posix._exit`s, so shutdown may not run.
- ℹ️ Server restarts after the Dec 23 22:04 desktop certificate: Dec 24 20:39, 22:26, 23:56, Dec 25 00:18, Dec 26 07:42. No `give-me-a-certificate` or `--local-reregister` after Dec 23 22:04.
- ℹ️ Desktop 07:44:56 successful resume is absent from the local server log, so that session was a remote company.
- ℹ️ Fingerprint `ef12361f…` is not the current Android management cert and not the current desktop `fastboy` cert.
- ℹ️ Physical phone controller id 28 is still on disk. This report is about the desktop `fastboy` cert and the emulator cert.
- 🚫 Do not copy `argus.sqlite.new` over `argus.sqlite` now. Both files have the stale controller rows.
- 🚫 Do not re-issue controller certificates before `argus.sqlite` is writable by `argusrm`. A new enroll would sit in memory and vanish on the next restart.
- 🚫 Do not start the desktop controller or the Android UI from this session.
- 🚫 Do not edit OLLMchat from this report. Loading a newer `.new` would hide a failed promote. The live file has to stay writable.
- 🚫 Do not treat `allow_request` as the defect. It rejected fingerprints that are not in `agent`.
- 🚫 Do not ask for a one-off `chown`. The server has to keep the file owned by `argusrm`.
- ✔️ Phase 1 is in the tree. `meson compile -C build` succeeded.
- ✔️ `/usr/bin/argusrm-server` mtime is `Dec 26 07:58`. Parent pid 419150 and worker pid 419158 started at 07:59:06.
- ✔️ After that restart, `/var/log/argusrm/server.log` has `disk backup requested` and no `Error promoting database backup`.
- ✔️ User `sudo ls -la /var/lib/argusrm/` after the 07:59 restart: `argus.sqlite` is `argusrm argusrm`, mtime `Dec 26 07:59`, size `5750784`.
- ⏳ Desktop resume at 08:00:33 still closes for fingerprint `1413920e…`. Ownership repair did not put that certificate back in `agent`.
- ⏳ Phase 2 is re-register. The current desktop and emulator certificates are not on disk.
- ℹ️ Nested debug fences in this report closed at column 0, so the sqlite listing broke out of the list. Those fences are now top-level blocks.
- ℹ️ `docs/bug-fix-process.md`, `docs/guide-to-writing-bug-reports.md`, `docs/build.md`, `server/Application.vala`, `server/main.vala`, `server/Net/SslConnection.vala`, `server/Net/FirewallServer.vala`, `debian/argusrm-server.postinst`.
