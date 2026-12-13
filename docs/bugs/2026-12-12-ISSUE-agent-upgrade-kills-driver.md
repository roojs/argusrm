# Upgrading the agent or the server must not restart it from the package
**Status:** ⏳

### User decisions required

- None.

### User reported

- 🔷 The agent upgrade disconnects because the agent that drives it is killed on upgrade.
- 🔷 Do not restart an agent on upgrade.
- 🔷 The agent should check if it has been upgraded and restart itself.
- 🔷 Agent upgrade and server upgrade should follow the same design.
- 🔷 Restart self, rather than rely on the package.
- 🔷 Do not use `any_busy`. Inline that check wherever it is needed.
- 🔷 Do not propose static helpers.
- 🔷 `Posix.execv` of this binary is not a restart.
- 🔷 `--restart` on the agent and the server, handled from `main`, in `shared/linux/Restart.vala`. That option is what forks and runs the unit restart.
- 🔷 Make the restart non-static.
- 🔷 `systemctl` runs systemctl.
- 🔷 `run` runs this binary with `--restart`.
- 🔷 Remove most of the code from Command and the firewall.
- 🔷 Server `main` should use a switch case.
- 🔷 `systemctl` reads the init script constant itself. Do not pass it.
- 🔷 Do the SysV init script first. It is the shorter path.

### Success scenario

- An upgrade of the agent package, run by that agent, does not stop the agent from the package scripts.
- That upgrade task can report that it ended.
- After that, and when no command child is still running, the agent starts `argusrm-agent --restart`.
- The new process is the new binary.
- An upgrade run by hand does the same once the package locks are free and no command child is still running.
- An upgrade of the server package does not stop the server from the package scripts.
- The running server then starts `argusrm-server --restart`, once the package locks are free.
- The new server process is the new binary, on systemd and on SysV.
- A fresh install still does not start the agent.
- A fresh install still starts the server.

### Current behavior

- What you said
  - The agent that is running an upgrade is killed when the agent package is upgraded, and the connection drops.
  - Installing the new Debian package does not restart the server on a SysV install.
- Observable outcome
  - The agent package scripts restart the service during the upgrade.
  - The server records a failed task when that process stops before the command reports an end.
  - After a SysV server package upgrade, the old server process is still the one answering RPC.

### Codebase observed behavior

- [`debian/rules`](../../debian/rules) passes `--restart-after-upgrade` for `argusrm-server`.
  - It passes `--no-enable --no-start` for `argusrm-agent`.
  - Debhelper compat 13 still restarts the agent on upgrade.
  - `--no-start` does not turn that restart off.
  - `--no-restart-after-upgrade` stops the service in `prerm` and starts it in `postinst`.
  - `--no-stop-on-upgrade` does not stop the service on upgrade.
- [`debian/argusrm-agent.postinst`](../../debian/argusrm-agent.postinst) calls `restart_agent_after_upgrade` on `configure` when the package is already installed.
  - Systemd uses `deb-systemd-invoke restart argusrm-agent.service`.
  - SysV uses `invoke-rc.d argusrm-agent restart` when the init links exist, or when `status` says the service is running.
- [`debian/argusrm-server.postinst`](../../debian/argusrm-server.postinst) calls `restart_server_after_upgrade` on `configure` when the package is already installed.
  - The same systemd and SysV split as the agent.
  - The account and directory setup in that file is separate from the restart.
- [`packaging/rpm/argusrm.spec`](../../packaging/rpm/argusrm.spec) uses `%systemd_postun_with_restart` for `argusrm-server.service` and for `argusrm-agent.service`.
  - The server `%post` enables and starts the unit only when `$1` is 1.
- [`agent/linux/Command.vala`](../../agent/linux/Command.vala) `finish` sends `Command.ended` and does not look at the installed binary.
  - `Command.running` keeps each command after it ends.
  - `child_done` is private. It is what shows that the child has exited.
- [`agent/linux/PackageMonitor.vala`](../../agent/linux/PackageMonitor.vala) waits until the dpkg or rpm lock is free, then rescans packages.
- [`agent/linux/ServiceManager.vala`](../../agent/linux/ServiceManager.vala) `restart` runs `systemctl restart argusrm-agent.service`, or [`Argus.AGENT_SYSVINIT`](../../paths.vala.in) `restart`, and waits.
  - That call is a child of the caller. The service stop kills that child with the service.
- [`server/Application.vala`](../../server/Application.vala) `fork` leaves the original pid as the root firewall process.
  - The worker sets `PR_SET_PDEATHSIG` to `TERM`.
  - That signal fires when the parent dies. It does not fire when the parent calls `exec`.
- [`server/Net/FirewallServer.vala`](../../server/Net/FirewallServer.vala) `serve` runs the root process until the worker exits or the process receives `TERM`.
  - On `TERM` it signals the worker and quits.
- [`paths.vala.in`](../../paths.vala.in) has `AGENT_SYSVINIT` and `SERVER_EXECUTABLE`. It has no SysV path for the server.
- [`server/SQT/Task.vala`](../../server/SQT/Task.vala) `sweep` closes a running task when this server is not running that command.
  - The comment on `sweep` says a self-upgrade stops the agent process, and closing the row records a failure before the agent can report the end.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

### 1. `debian/rules` — do not stop either service on upgrade

**Why:** The package must leave the running process in place. `--no-restart-after-upgrade` still stops it in `prerm`.

**Where:** Both overrides. The agent keeps `--no-enable` and `--no-start`. The server does not gain `--no-start`, so a first install still starts it.

**Depends on:** None.

#### Remove

```make
	dh_installsystemd -pargusrm-server --restart-after-upgrade
	dh_installsystemd -pargusrm-agent --no-enable --no-start
```

```make
	dh_installinit -pargusrm-server --restart-after-upgrade
	dh_installinit -pargusrm-agent --no-enable --no-start
```

#### Replace with

```make
	dh_installsystemd -pargusrm-server --no-stop-on-upgrade
	dh_installsystemd -pargusrm-agent --no-enable --no-start --no-stop-on-upgrade
```

```make
	dh_installinit -pargusrm-server --no-stop-on-upgrade
	dh_installinit -pargusrm-agent --no-enable --no-start --no-stop-on-upgrade
```

### 2. `debian/argusrm-agent.postinst` — drop the upgrade restart

**Why:** This script restarts the service after the debhelper section, which kills the agent that is still inside apt or dnf.

**Where:** The whole file. `#DEBHELPER#` stays so install and remove snippets still run.

**Depends on:** Phase 1.

#### Remove

```sh
#!/bin/sh
set -e

#DEBHELPER#

# Restart an enabled or running service after apt upgrade (systemd or SysV).

pid1_is_systemd() {
	if [ ! -d /run/systemd/system ]; then
		return 1
	fi
	pid1="$(ps -p 1 -o comm= 2>/dev/null | tr -d '[:space:]')"
	[ "$pid1" = "systemd" ]
}

sysv_enabled() {
	name="$1"
	for pattern in "/etc/rc?.d/S??$name" "/etc/rc.d/rc?.d/S??$name"; do
		for link in $pattern; do
			if [ -e "$link" ]; then
				return 0
			fi
		done
	done
	return 1
}

restart_agent_after_upgrade() {
	if [ ! -x /etc/init.d/argusrm-agent ]; then
		return 0
	fi
	if pid1_is_systemd; then
		if systemctl is-enabled --quiet argusrm-agent.service 2>/dev/null; then
			deb-systemd-invoke restart argusrm-agent.service
		fi
		return 0
	fi
	if sysv_enabled argusrm-agent; then
		invoke-rc.d argusrm-agent restart
		return 0
	fi
	if /etc/init.d/argusrm-agent status >/dev/null 2>&1; then
		invoke-rc.d argusrm-agent restart
	fi
}

if [ "$1" = "configure" ] && [ -n "$2" ]; then
	restart_agent_after_upgrade
fi

exit 0
```

#### Replace with

```sh
#!/bin/sh
set -e

#DEBHELPER#

exit 0
```

### 3. `debian/argusrm-server.postinst` — drop the upgrade restart

**Why:** The server restarts itself. This script's restart is the package path, and on SysV it does not reliably replace the running process.

**Where:** The whole file. Keep the account and directory setup. `#DEBHELPER#` stays.

**Depends on:** Phase 1.

#### Remove

```sh
#!/bin/sh
set -e

#DEBHELPER#

# Restart an enabled or running service after apt upgrade (systemd or SysV).

pid1_is_systemd() {
	if [ ! -d /run/systemd/system ]; then
		return 1
	fi
	pid1="$(ps -p 1 -o comm= 2>/dev/null | tr -d '[:space:]')"
	[ "$pid1" = "systemd" ]
}

sysv_enabled() {
	name="$1"
	for pattern in "/etc/rc?.d/S??$name" "/etc/rc.d/rc?.d/S??$name"; do
		for link in $pattern; do
			if [ -e "$link" ]; then
				return 0
			fi
		done
	done
	return 1
}

restart_server_after_upgrade() {
	if [ ! -x /etc/init.d/argusrm-server ]; then
		return 0
	fi
	if pid1_is_systemd; then
		if systemctl is-enabled --quiet argusrm-server.service 2>/dev/null; then
			deb-systemd-invoke restart argusrm-server.service
		fi
		return 0
	fi
	if sysv_enabled argusrm-server; then
		invoke-rc.d argusrm-server restart
		return 0
	fi
	if /etc/init.d/argusrm-server status >/dev/null 2>&1; then
		invoke-rc.d argusrm-server restart
	fi
}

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

exit 0
```

#### Replace with

```sh
#!/bin/sh
set -e

#DEBHELPER#

if [ "$1" = "configure" ]; then
	if ! getent passwd argusrm >/dev/null; then
		adduser --system --quiet --group --home /var/lib/argusrm --no-create-home argusrm
	fi
	mkdir -p /var/lib/argusrm /var/log/argusrm
	chmod 0700 /var/lib/argusrm
	chown -R argusrm:argusrm /var/lib/argusrm /var/log/argusrm
fi

exit 0
```

### 4. `packaging/rpm/argusrm.spec` — do not restart either unit on upgrade

**Why:** `%systemd_postun_with_restart` stops the running process during the rpm transaction.

**Where:** The server `%postun` and the agent `%postun`. The server `%post` that enables the unit on first install stays.

**Depends on:** None.

#### Remove

```spec
%postun
%systemd_postun_with_restart argusrm-server.service
```

```spec
%postun -n argusrm-agent
%systemd_postun_with_restart argusrm-agent.service
```

#### Replace with

```spec
%postun
%systemd_postun argusrm-server.service
```

```spec
%postun -n argusrm-agent
%systemd_postun argusrm-agent.service
```

### 5. `paths.vala.in` and `meson.build` — SysV path for the server

**Why:** The server restart has to name the init script the same way the agent names `AGENT_SYSVINIT`.

**Where:** The constant next to `AGENT_SYSVINIT`. The `paths_vala` configuration in [`meson.build`](../../meson.build) next to `'AGENT_SYSVINIT'`.

**Depends on:** None.

#### Add

In `paths.vala.in`, the line after `AGENT_SYSVINIT`.

```vala
	public const string SERVER_SYSVINIT = "@SERVER_SYSVINIT@";
```

#### Add

In the `paths_vala` configuration, the line after `'AGENT_SYSVINIT'`.

```meson
		'SERVER_SYSVINIT': sysconfdir / 'init.d' / 'argusrm-server',
```

### 6. `agent/linux/Command.vala` — `child_done` visible to the package monitor

**Why:** The package monitor has to see whether a command child is still running. That test stays at the call site. `Restart` does not see `Command.running`.

**Where:** The `child_done` field.

**Depends on:** None.

#### Remove

```vala
		private bool child_done = false;
```

#### Replace with

```vala
		internal bool child_done = false;
```

### 7. `shared/linux/Restart.vala` — `run` starts `--restart`, `systemctl` restarts the unit

**Why:** The service calls `run`. That starts this binary with `--restart` when the running image has been replaced and the package locks are free. `main` calls `systemctl` on that process and returns before the service starts. `systemctl` reads the init script and the unit from this executable. The SysV exec is first, and it exits. That is the short path. When `/run/systemd/system` exists, the grandchild continues to `systemd-run`, because a `setsid` child is still in the service cgroup.

**Where:** New file, compiled only on Linux, next to `shared/linux/Net/Route.vala`.

**Depends on:** Phase 5.

#### Add

New file `shared/linux/Restart.vala`.

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Shared
{
	/**
	 * Replace this process after its package has been upgraded.
	 *
	 * {@link run} starts this executable with {@code --restart}
	 * when the binary on disk is not the one running, and the
	 * package locks are free. {@link systemctl} is that
	 * {@code --restart} process. It forks, then restarts the
	 * unit for this executable.
	 */
	public class Restart : GLib.Object
	{
		/**
		 * Fork away from the caller and restart this service.
		 *
		 * The SysV init script is the short path. It runs when
		 * systemd is not up. Otherwise the grandchild runs
		 * {@code systemd-run} so the restart is outside the
		 * service cgroup.
		 *
		 * @return 0 after the intermediate child exits
		 */
		public int systemctl()
		{
			string running_exe;
			try {
				running_exe = GLib.FileUtils.read_link("/proc/self/exe");
			} catch (GLib.FileError e) {
				return 1;
			}
			var base = GLib.Path.get_basename(running_exe);
			if (base != "argusrm-agent" && base != "argusrm-server") {
				return 1;
			}
			var unit = "argusrm-server.service";
			var init_script = Argus.SERVER_SYSVINIT;
			if (base == "argusrm-agent") {
				unit = "argusrm-agent.service";
				init_script = Argus.AGENT_SYSVINIT;
			}
			var pid = Posix.fork();
			if (pid < 0) {
				return 1;
			}
			if (pid > 0) {
				Posix.waitpid(pid, null, 0);
				return 0;
			}
			if (Posix.setsid() < 0) {
				Posix._exit(1);
			}
			if (Posix.fork() != 0) {
				Posix._exit(0);
			}
			Posix.sleep(1);
			if (!GLib.FileUtils.test("/run/systemd/system", GLib.FileTest.IS_DIR)) {
				Posix.execv(init_script, { init_script, "restart" });
				Posix._exit(1);
			}
			var ctl = GLib.Environment.find_program_in_path("systemctl");
			if (ctl == null) {
				Posix.execv(init_script, { init_script, "restart" });
				Posix._exit(1);
			}
			var systemd_run = GLib.Environment.find_program_in_path("systemd-run");
			if (systemd_run == null) {
				Posix.execv(ctl, { ctl, "restart", unit });
				Posix._exit(1);
			}
			Posix.execv(systemd_run, {
				systemd_run, "--no-block", "--collect",
				ctl, "restart", unit
			});
			Posix._exit(1);
		}

		/**
		 * Start ''executable'' with {@code --restart}.
		 *
		 * Returns without spawning when this process is already
		 * that binary, or a package lock is held.
		 *
		 * @param executable installed path of this program
		 * @return true when the caller should try again later
		 */
		public bool run(string executable)
		{
			string running_exe;
			try {
				running_exe = GLib.FileUtils.read_link("/proc/self/exe");
			} catch (GLib.FileError e) {
				return true;
			}
			if (running_exe == executable) {
				return true;
			}
			var blocked = false;
			var fds = new Gee.ArrayList<int>();
			string[] locks = {
				"/var/lib/dpkg/lock",
				"/var/lib/dpkg/lock-frontend",
				"/var/lib/rpm/.rpm.lock"
			};
			foreach (var path in locks) {
				var fd = Posix.open(path, Posix.O_RDWR);
				if (fd < 0) {
					if (Posix.errno != Posix.ENOENT) {
						blocked = true;
						break;
					}
					continue;
				}
				Posix.fcntl(fd, Posix.F_SETFD, Posix.FD_CLOEXEC);
				var flock = Posix.Flock();
				flock.l_type = Posix.F_WRLCK;
				flock.l_whence = Posix.SEEK_SET;
				flock.l_start = 0;
				flock.l_len = 0;
				if (Posix.fcntl(fd, Posix.F_SETLK, flock) != 0) {
					Posix.close(fd);
					blocked = true;
					break;
				}
				fds.add(fd);
			}
			foreach (var fd in fds) {
				Posix.close(fd);
			}
			if (blocked) {
				return true;
			}
			try {
				GLib.Process.spawn_async(null,
					{ executable, "--restart" },
					null,
					GLib.SpawnFlags.DO_NOT_REAP_CHILD |
						GLib.SpawnFlags.STDOUT_TO_DEV_NULL |
						GLib.SpawnFlags.STDERR_TO_DEV_NULL,
					null, null);
			} catch (GLib.SpawnError e) {
				GLib.warning("%s", e.message);
				return true;
			}
			return false;
		}
	}
}
```

#### Remove

```meson
	shared_core_sources += files('linux/Net/Route.vala')
```

#### Replace with

In [`shared/meson.build`](../../shared/meson.build), the Linux source line.

```meson
	shared_core_sources += files('linux/Net/Route.vala', 'linux/Restart.vala')
```

#### Add

In [`docs/meson.build`](../../docs/meson.build), the line after `../shared/linux/Net/Route.vala`.

```meson
  '../shared/linux/Restart.vala',
```

### 8. `agent/linux/main.vala` — `--restart` returns before the application

**Why:** The option must not start the service. This process calls `systemctl` and returns.

**Where:** Start of `main`, after `prefer_hybrid` and before `new Linux.Application`.

**Depends on:** Phase 7.

#### Remove

```vala
	int main(string[] args)
	{
		Argus.Shared.Tls.prefer_hybrid();
		var app = new Linux.Application();
		return app.run(args);
	}
```

#### Replace with

```vala
	int main(string[] args)
	{
		Argus.Shared.Tls.prefer_hybrid();
		foreach (var arg in args) {
			if (arg == "--restart") {
				return new Argus.Shared.Restart().systemctl();
			}
		}
		var app = new Linux.Application();
		return app.run(args);
	}
```

### 9. `server/main.vala` — `--restart` is a case in the existing switch

**Why:** The same option on the server. It must not construct the worker. This process calls `systemctl` and returns. The option belongs in the switch that already handles `--foreground`.

**Where:** The `switch` in `main`.

**Depends on:** Phases 5 and 7.

#### Remove

```vala
		foreach (var arg in args) {
			switch (arg) {
				case "--help":
				case "-h":
				case "--give-me-a-certificate":
				case "--foreground":
					var app = new Application();
					return app.run(args);
				default:
					break;
			}
		}
```

#### Replace with

```vala
		foreach (var arg in args) {
			switch (arg) {
				case "--help":
				case "-h":
				case "--give-me-a-certificate":
				case "--foreground":
					var app = new Application();
					return app.run(args);
				case "--restart":
					return new Argus.Shared.Restart().systemctl();
				default:
					break;
			}
		}
```

### 10. `agent/linux/Command.vala` — `finish` calls `run`

**Why:** `Command.ended` is already sent. The busy walk stays here. `run` starts `--restart` when the binary has been replaced and the package locks are free. This process stays the service until the unit restart stops it.

**Where:** End of `finish`, after `Command.send_lock` is unlocked.

**Depends on:** Phases 6 and 7.

#### Remove

```vala
			Command.send_lock.unlock();
		}
```

#### Replace with

```vala
			Command.send_lock.unlock();
			var busy = false;
			if (Command.running != null) {
				foreach (var command in Command.running.values) {
					if (!command.child_done) {
						busy = true;
						break;
					}
				}
			}
			if (busy) {
				return;
			}
			new Argus.Shared.Restart().run(Argus.AGENT_EXECUTABLE);
		}
```

### 11. `agent/linux/PackageMonitor.vala` — call `run` after the package lock is free

**Why:** An upgrade that this agent did not start still has to call `run`. The lock-free path is after dpkg or rpm has finished. The busy walk stays here.

**Where:** In `apt` and in `rpm`, after the lock fds are closed, before `this.later = 0`.

**Depends on:** Phases 6 and 7.

Apply this pair once in `apt` and once in `rpm`.

#### Remove

```vala
					this.later = 0;
					return false;
```

#### Replace with

```vala
					var busy = false;
					if (Argus.Agent.Command.running != null) {
						foreach (var command in Argus.Agent.Command.running.values) {
							if (!command.child_done) {
								busy = true;
								break;
							}
						}
					}
					if (!busy) {
						new Argus.Shared.Restart().run(Argus.AGENT_EXECUTABLE);
					}
					this.later = 0;
					return false;
```

### 12. `server/Net/FirewallServer.vala` — root process calls `run`

**Why:** The pidfile and the systemd main pid are this root process. The worker does not call `run`. `run` waits until the package locks are free, then starts `--restart`. The unit restart stops this pid. The worker then gets `TERM` from `PR_SET_PDEATHSIG`.

**Where:** `serve`, after the `TERM` handler is added and before `loop.run()`.

**Depends on:** Phase 7.

#### Remove

```vala
			GLib.Unix.signal_add(Posix.Signal.TERM, () => {
				Posix.kill((Posix.pid_t) this.child, Posix.Signal.TERM);
				loop.quit();
				return false;
			});
			loop.run();
```

#### Replace with

```vala
			GLib.Unix.signal_add(Posix.Signal.TERM, () => {
				Posix.kill((Posix.pid_t) this.child, Posix.Signal.TERM);
				loop.quit();
				return false;
			});
			GLib.Timeout.add_seconds(60, () => {
				return new Argus.Shared.Restart().run(Argus.SERVER_EXECUTABLE);
			});
			loop.run();
```

### LLM

- ℹ️ `Restart` is an instance. `run` starts this binary with `--restart`. `main` calls `systemctl` on that process and returns. The service does not fork and does not `exec` its own binary.
- ℹ️ `systemctl` takes no arguments. It reads `AGENT_SYSVINIT` or `SERVER_SYSVINIT` from the basename of `/proc/self/exe`.
- ℹ️ The SysV exec is the first branch, and it exits. That runs when `/run/systemd/system` is missing, or when `systemctl` is not on `PATH`.
- ℹ️ `setsid` alone stays in the systemd service cgroup. When systemd is running, the grandchild uses `systemd-run` so the unit restart is not killed with the service.
- ℹ️ The busy walk stays written out in `finish` and in both package-monitor callbacks. `child_done` becomes `internal`. There is no `any_busy`.
- ℹ️ `run` returns true when the caller should try again. The server timer uses that. `finish` does not retry. The package monitor calls `run` again after the next lock-free rescan.
- ℹ️ Windows install still stops the service before it replaces files. Out of scope.
- ℹ️ `readlink("/proc/self/exe")` after a replace is the installed path plus ` (deleted)`.
- ℹ️ The rpm lock check uses `/var/lib/rpm/.rpm.lock` and does not resolve a symlink. `open` follows it. The agent monitor still resolves that directory for its watch.
