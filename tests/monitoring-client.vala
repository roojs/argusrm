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
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA
 * 02110-1301 USA
 */

private int main(string[] args)
{
	var plaintext = args.length > 1 && args[1] == "-n";
	var first = plaintext ? 2 : 1;
	if (args.length < first + 1 || args.length > first + 3) {
		GLib.printerr("Usage: %s [-n] CHECK [PORT [TIMEOUT_SECONDS]]\n", args[0]);
		return 64;
	}

	var client = new Argus.Agent.Monitoring.Client() {
		plaintext = plaintext
	};
	if (args.length >= first + 2) {
		var port = 0U;
		if (!uint.try_parse(args[first + 1], out port, null, 10) || port == 0 || port > 65535) {
			GLib.printerr("Port must be between 1 and 65535\n");
			return 64;
		}
		client.port = (uint16)port;
	}
	if (args.length == first + 3) {
		var timeout_sec = 0U;
		if (!uint.try_parse(args[first + 2], out timeout_sec, null, 10) || timeout_sec == 0) {
			GLib.printerr("Timeout must be a positive number of seconds\n");
			return 64;
		}
		client.timeout_sec = timeout_sec;
	}

	var loop = new GLib.MainLoop();
	var status = 4;
	GLib.Idle.add(() => {
		client.run.begin(args[first], (obj, result) => {
			try {
				status = client.run.end(result);
			} catch (GLib.Error e) {
				GLib.printerr("Exchange failed: %s\n", e.message);
				loop.quit();
				return;
			}
			GLib.print("Status: %d\nOutput: %s\nPerfdata: %s\n", status, client.summary, client.perfdata);
			loop.quit();
		});
		return GLib.Source.REMOVE;
	});
	loop.run();
	return status;
}
