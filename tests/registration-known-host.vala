/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

/**
 * Same ''server'' host lookup as {@link Argus.Shared.Register.on_mdns_poll}.
 * Run: ''meson test -C build registration-known-host --print-errorlogs''
 * Probe a live DB: ''ARGUS_SERVER_SQLITE=$HOME/.config/argusrm/server.sqlite
 * meson test -C build registration-known-host --print-errorlogs''
 */
class RegistrationKnownHostTest
{
	static int failures = 0;

	static void note(bool ok, string message)
	{
		if (ok) {
			GLib.print("ok %s\n", message);
			return;
		}
		failures++;
		GLib.printerr("fail %s\n", message);
	}

	static int known_rows(SQ.Database db, string host)
	{
		var known = new Gee.ArrayList<Argus.Shared.SQT.Server>();
		var int_binds = new Gee.HashMap<string, int>();
		var text_binds = new Gee.HashMap<string, string>();
		text_binds.set("host", host);
		text_binds.set("addr_start", host + ":%");
		text_binds.set("addr_mid", "%\n" + host + ":%");
		Argus.Shared.SQT.Server.query(db).selectWhere("""
			WHERE deleted_dt = 0 AND (
				name = $host OR last_host = $host OR hostname = $host
				OR addresses LIKE $addr_start OR addresses LIKE $addr_mid)
			LIMIT 1
			""", int_binds, text_binds, known);
		return known.size;
	}

	static int main()
	{
		var root = "";
		try {
			root = GLib.DirUtils.make_tmp("argus-known-host-XXXXXX");
		} catch (GLib.Error e) {
			GLib.printerr("fail temp dir: %s\n", e.message);
			return 1;
		}
		var db_path = GLib.Path.build_filename(root, "server.sqlite");
		var db = new SQ.Database(db_path, true);
		Argus.Shared.SQT.Server.init_db(db);
		var row = new Argus.Test.StoreServer() {
			store_dir = GLib.Path.build_filename(root, "certs"),
			name = "10.9.188.56",
			hostname = "Texon",
			last_host = "10.9.188.56",
			port = Argus.SOCKET_PORT,
			addresses = "192.168.10.3:817\n192.168.10.14:817\n10.9.188.56:817",
			pem_private_key = "-----BEGIN PRIVATE KEY-----\ntest\n-----END PRIVATE KEY-----\n",
			pem_client_certificate = "-----BEGIN CERTIFICATE-----\ntest\n-----END CERTIFICATE-----\n",
			pem_ca_certificate = "-----BEGIN CERTIFICATE-----\nca\n-----END CERTIFICATE-----\n"
		};
		try {
			row.save(db);
		} catch (GLib.Error e) {
			note(false, "seed row (" + e.message + ")");
			return 1;
		}
		note(known_rows(db, "192.168.10.3") == 1, "LAN address from addresses");
		note(known_rows(db, "10.9.188.56") == 1, "registered name and last_host");
		note(known_rows(db, "Texon") == 1, "hostname");
		note(known_rows(db, "192.168.99.1") == 0, "unknown host");

		var live = GLib.Environment.get_variable("ARGUS_SERVER_SQLITE");
		if (live != null && live != "") {
			GLib.print("live sqlite %s\n", live);
			SQ.Database? live_db = null;
			try {
				live_db = new SQ.Database(live, false);
			} catch (GLib.Error e) {
				note(false, "open live db (" + e.message + ")");
				return failures > 0 ? 1 : 0;
			}
			foreach (var probe in new string[] {
				"192.168.10.3", "192.168.10.14", "10.9.188.56", "Texon"
			}) {
				var n = known_rows(live_db, probe);
				GLib.print("live probe host=%s rows=%d\n", probe, n);
			}
			var extra = GLib.Environment.get_variable("ARGUS_PROBE_HOST");
			if (extra != null && extra != "") {
				GLib.print("live probe host=%s rows=%d\n", extra, known_rows(live_db, extra));
			}
		}

		return failures > 0 ? 1 : 0;
	}
}