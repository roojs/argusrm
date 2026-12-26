/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Server
{
	int main(string[] args)
	{
		Argus.Shared.Tls.prefer_hybrid();
		foreach (var arg in args) {
			switch (arg) {
				case "--help":
				case "-h":
				case "--foreground":
					if (Posix.geteuid() != 0) {
						var app = new Application();
						return app.run(args);
					}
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
		}
		return Application.fork(args);
	}
}
