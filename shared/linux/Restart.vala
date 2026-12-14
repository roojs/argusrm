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
	 * {@link run} starts this executable with ''--restart''
	 * when the binary on disk is not the one running, and the
	 * package locks are free. It logs that restart before the
	 * spawn. {@link systemctl} is that ''--restart'' process.
	 * It forks, logs the unit it is about to restart, then
	 * restarts the unit for this executable.
	 */
	public class Restart : GLib.Object
	{
		/**
		 * Fork away from the caller and restart this service.
		 *
		 * The SysV init script is the short path. It runs when
		 * systemd is not up. Otherwise the grandchild runs
		 * ''systemd-run'' so the restart is outside the
		 * service cgroup. Each path logs the unit it restarts,
		 * or why it returned.
		 *
		 * @return 0 after the intermediate child exits
		 */
		public int systemctl()
		{
			string running_exe;
			try {
				running_exe = GLib.FileUtils.read_link("/proc/self/exe");
			} catch (GLib.FileError e) {
				GLib.warning("restart could not read the running executable: %s", e.message);
				return 1;
			}
			var binary = GLib.Path.get_basename(running_exe);
			if (binary != "argusrm-agent" && binary != "argusrm-server") {
				GLib.warning("restart refused for %s", binary);
				return 1;
			}
			var unit = "argusrm-server.service";
			var init_script = Argus.SERVER_SYSVINIT;
			if (binary == "argusrm-agent") {
				unit = "argusrm-agent.service";
				init_script = Argus.AGENT_SYSVINIT;
			}
			var pid = Posix.fork();
			if (pid < 0) {
				GLib.warning("restart could not fork");
				return 1;
			}
			if (pid > 0) {
				Posix.waitpid(pid, null, 0);
				return 0;
			}
			if (Posix.setsid() < 0) {
				GLib.warning("restart could not leave the service session");
				Posix._exit(1);
			}
			if (Posix.fork() != 0) {
				Posix._exit(0);
			}
			Posix.sleep(1);
			if (!GLib.FileUtils.test("/run/systemd/system", GLib.FileTest.IS_DIR)) {
				GLib.debug("restarting %s via %s", unit, init_script);
				Posix.execv(init_script, { init_script, "restart" });
				GLib.warning("restart exec failed for %s", init_script);
				Posix._exit(1);
			}
			var ctl = GLib.Environment.find_program_in_path("systemctl");
			if (ctl == null) {
				GLib.debug("restarting %s via %s", unit, init_script);
				Posix.execv(init_script, { init_script, "restart" });
				GLib.warning("restart exec failed for %s", init_script);
				Posix._exit(1);
			}
			var systemd_run = GLib.Environment.find_program_in_path("systemd-run");
			if (systemd_run == null) {
				GLib.debug("restarting %s via %s", unit, ctl);
				Posix.execv(ctl, { ctl, "restart", unit });
				GLib.warning("restart exec failed for %s", ctl);
				Posix._exit(1);
			}
			GLib.debug("restarting %s via %s", unit, systemd_run);
			Posix.execv(systemd_run, {
				systemd_run, "--no-block", "--collect",
				ctl, "restart", unit
			});
			GLib.warning("restart exec failed for %s", systemd_run);
			Posix._exit(1);
			return 1; // Vala does not know that Posix._exit() never returns.
		}

		/**
		 * Start ''executable'' with ''--restart''.
		 *
		 * Returns without spawning when this process is already
		 * that binary, or a package lock is held. A different
		 * binary is logged before the spawn. A held lock is
		 * logged while this waits.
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
				GLib.warning("upgrade restart could not read the running executable: %s", e.message);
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
				GLib.debug("upgrade restart waiting running %s installed %s", running_exe, executable);
				return true;
			}
			GLib.debug("restarting after upgrade running %s installed %s", running_exe, executable);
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
