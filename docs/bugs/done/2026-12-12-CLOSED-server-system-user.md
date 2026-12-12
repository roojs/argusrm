# Create the argusrm system account for the server worker
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 We don't actually have an Argus user currently.

### Success scenario

- `getent passwd argusrm` returns a system account.
- `argusrm-server` stays running.
- The parent process is root.
- The child process is `argusrm`.
- `/var/lib/argusrm` and `/var/log/argusrm` are owned by that account.

### Current behavior

- What you said
  - We don't actually have an Argus user currently.
- Tool calls
  - `journalctl -u argusrm-server` after the restart.
  - `getent passwd argusrm`.
  - `ls -ld /var/lib/argusrm /etc/argusrm`.
  - `systemctl show argusrm-server`.
- Observable outcome
  - The installed server exits with `error: user argusrm does not exist`.
  - systemd restarts it every 5 seconds.
  - `getent` has no `argusrm` entry.
  - `/var/lib/argusrm` is root, mode 0700.

### Codebase observed behavior

- [`server/Application.vala`](../../../server/Application.vala) `fork()` calls `Posix.getpwnam("argusrm")` and returns 1 when that account is missing.
  ```vala
			unowned Posix.Passwd? worker = Posix.getpwnam("argusrm");
			if (worker == null) {
				GLib.printerr("error: user argusrm does not exist\n");
				return 1;
			}
  ```
- The child then calls `setgid` and `setuid` to that account and keeps `CAP_NET_BIND_SERVICE`.
- [`debian/argusrm-server.postinst`](../../../debian/argusrm-server.postinst) restarts the service on upgrade and does not create an account.
- [`debian/control`](../../../debian/control) `argusrm-server` `Depends` does not include `adduser`.
- [`packaging/systemd/argusrm-server.service`](../../../packaging/systemd/argusrm-server.service) has no `User=` and no `ExecStartPre=`. `StateDirectory=argusrm` and `LogsDirectory=argusrm` create `/var/lib/argusrm` and `/var/log/argusrm` as root. `Restart=on-failure` retries a failed start every 5 seconds, and a unit with `Restart=` set does not apply the usual start-rate limit.
- [`packaging/sysvinit/argusrm-server.in`](../../../packaging/sysvinit/argusrm-server.in) creates those directories as root and runs `chmod 0700` on the state directory.
- [`packaging/rpm/argusrm.spec`](../../../packaging/rpm/argusrm.spec) `%post` enables and starts `argusrm-server.service`. It has no `%pre` and does not call `useradd`.

### Debugging

#### Current debug output

- `journalctl -u argusrm-server` on 2026-12-12 after the restart.
  ```text
  argusrm-server[3316356]: error: user argusrm does not exist
  argusrm-server.service: Main process exited, code=exited, status=1/FAILURE
  argusrm-server.service: Failed with result 'exit-code'.
  ```

#### Debug code added (remove when complete)

- None.

### Proposed fix

- The Debian package and the RPM create the system account `argusrm` and give it the state directory and the log directory.
- The service stays root. The parent is the firewall server. The child drops to `argusrm` itself.
- `/etc/argusrm` stays root. The worker only reads it.
- SysV and systemd both refuse to start the binary when `argusrm` is missing, and both print `error: user argusrm does not exist`.

#### 1. `debian/control` — depend on `adduser`

- Why: `postinst` uses `adduser` to create the system account.
- Where: the `argusrm-server` `Depends` line.
- Depends on: None.

##### Remove

```
Depends: libocrpc1, libocsqlite1, libosinfo-bin, osinfo-db, ${shlibs:Depends}, ${misc:Depends}
```

##### Replace with

```
Depends: adduser, libocrpc1, libocsqlite1, libosinfo-bin, osinfo-db, ${shlibs:Depends}, ${misc:Depends}
```

#### 2. `debian/argusrm-server.postinst` — create the account on configure

- Why: The worker uid comes from this account. The state directory is mode 0700, so the worker cannot read it while root owns it.
- Where: the configure condition at the bottom of the script.
- Depends on: §1.

##### Remove

```sh
if [ "$1" = "configure" ] && [ -n "$2" ]; then
	restart_server_after_upgrade
fi
```

##### Replace with

```sh
if [ "$1" = "configure" ]; then
	if ! getent passwd argusrm >/dev/null; then
		adduser --system --quiet --group --home /var/lib/argusrm --no-create-home argusrm
	fi
	mkdir -p /var/lib/argusrm /var/log/argusrm
	chmod 0700 /var/lib/argusrm
	chown -R argusrm:argusrm /var/lib/argusrm /var/log/argusrm
	if [ -n "$2" ]; then
		restart_server_after_upgrade
	fi
fi
```

- `adduser` runs only when the account is missing.
- An existing `/var/lib/argusrm` is kept and then given to `argusrm`.
- The restart stays limited to upgrades.

#### 3. `packaging/sysvinit/argusrm-server.in` — stop before the daemon when the account is missing

- Why: The start branch should report the missing account and return before `start-stop-daemon`. When the account exists, the state directory and the log directory have to belong to it, because `chmod 0700` would otherwise leave them readable only by root.
- Where: the `start` branch, before `log_daemon_msg`, and the `mkdir` lines.
- Depends on: §2.

##### Remove

```sh
	start)
		log_daemon_msg "Starting $DESC" "$NAME"
		mkdir -p @SERVER_DATA_DIR@ @SERVER_SYSCONFDIR@ "$ARGUS_LOG_DIR"
		chmod 0700 @SERVER_DATA_DIR@
```

##### Replace with

```sh
	start)
		if ! getent passwd argusrm >/dev/null; then
			log_failure_msg "error: user argusrm does not exist"
			exit 1
		fi
		log_daemon_msg "Starting $DESC" "$NAME"
		mkdir -p @SERVER_DATA_DIR@ @SERVER_SYSCONFDIR@ "$ARGUS_LOG_DIR"
		chmod 0700 @SERVER_DATA_DIR@
		chown -R argusrm:argusrm @SERVER_DATA_DIR@ "$ARGUS_LOG_DIR"
```

#### 4. `packaging/rpm/argusrm.spec` — create the account before the service starts

- Why: An RPM install enables and starts the server in `%post`. The account has to exist before that start, and the state directory has to belong to it.
- Where: the server package `Requires`, a new `%pre`, and the start of `%post`.
- Depends on: None.

##### Add — after `Requires: osinfo-db`

```
Requires(pre): shadow-utils
```

##### Add — before `%post`

```
%pre
getent group argusrm >/dev/null || groupadd -r argusrm
getent passwd argusrm >/dev/null || \
	useradd -r -g argusrm -d /var/lib/argusrm -M -s /sbin/nologin argusrm
```

##### Remove

```
%post
%systemd_post argusrm-server.service
```

##### Replace with

```
%post
mkdir -p /var/lib/argusrm /var/log/argusrm
chmod 0700 /var/lib/argusrm
chown -R argusrm:argusrm /var/lib/argusrm /var/log/argusrm
%systemd_post argusrm-server.service
```

- `useradd -r` creates a system account and does not create the home directory.
- `chown` runs on install and upgrade, before `systemctl enable --now`.

#### 5. `packaging/systemd/argusrm-server.service` — fail before the binary

- Why: There is no unit setting that means "another account must exist" while this process stays root. `User=argusrm` would refuse the start, and it would also run the firewall parent as `argusrm`. `ExecStartPre=` runs first. A non-zero status fails the unit and the shell's message goes to the journal.
- Where: immediately before `ExecStart=`.
- Depends on: None.

##### Remove

```
ExecStart=/usr/bin/argusrm-server
```

##### Replace with

```
ExecStartPre=/bin/sh -c 'getent passwd argusrm >/dev/null || { echo "error: user argusrm does not exist" >&2; exit 1; }'
ExecStart=/usr/bin/argusrm-server
```

- `Restart=on-failure` still schedules another try 5 seconds later. A unit that sets `Restart=` does not use the default start-rate limit, so a missing account keeps the retry going. The binary itself does not start.

### LLM

- ℹ️ The firewall fork and the callers are `docs/bugs/done/2026-12-12-CLOSED-server-firewall-callers.md`.
- ✅ Confirmed 2026-12-12. `argusrm` is uid 139, gid 145, home `/var/lib/argusrm`, shell `/usr/sbin/nologin`. `/var/lib/argusrm` is mode 0700 and owned by `argusrm`. `/var/log/argusrm` is owned by `argusrm`. The unit has no `User=`. The parent is root and the service is active.
- ℹ️ `docs/bugs/done/2026-12-12-CLOSED-server-firewall-broker.md` left account creation and directory ownership out of that change.
- ℹ️ The systemd unit must not gain `User=`. The parent has to stay root to keep the nftables capability and drop the child. The missing-account check is `ExecStartPre=`.
- ℹ️ Applied 2026-12-12 in `debian/control`, `debian/argusrm-server.postinst`, `packaging/sysvinit/argusrm-server.in`, `packaging/rpm/argusrm.spec`, and `packaging/systemd/argusrm-server.service`.
- ℹ️ `StateDirectory=` and `LogsDirectory=` are removed from the server unit. With no `User=`, systemd chowns those directories to root on every start and sets the state directory to mode `0700`. The install scripts create them and give them to `argusrm`. The worker still sets the state directory to mode `0700` after it can open it. `LogsDirectory=argusrm` is also removed from the agent unit, which runs as root and would otherwise take `/var/log/argusrm` back.
- ℹ️ `postinst` and `%pre` run when the package is installed. `ninja install` copies the unit and the SysV script and does not create the account. At apply time this machine's installed unit was still the previous one, and `argusrm` did not exist yet.
- 🚫 Do not run `registration-certificate` or `registration-local-login`.
