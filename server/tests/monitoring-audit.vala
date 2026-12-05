/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Server
{
	class MonitoringAuditTestConnection : Net.SslConnection
	{
		public OLLMrpc.Response response { get; private set; default = new OLLMrpc.Response(); }

		public MonitoringAuditTestConnection(Application app)
		{
			GLib.Object(app: app);
		}

		public override void write(GLib.Object message, OLLMrpc.Live.Buffer? buffer = null)
		{
			this.response = (OLLMrpc.Response) message;
		}
	}

	private int main()
	{
		try {
			typeof(Application).class_ref();
			Application.opt_data_dir = GLib.DirUtils.make_tmp("argus-monitoring-audit-XXXXXX");
			var app = new Application();
			assert(app.db.filename == GLib.Path.build_filename(Application.opt_data_dir, "argus.sqlite"));
			Argus.Shared.SQT.init_db(app.db);
			OLLMrpc.rpc_register();
			SQT.MonitorCheck.rpc_register();
			OLLMrpc.Request.register("MonitorCheck", new SQT.MonitorCheck.for_rpc(app));

			var query = Argus.Shared.SQT.MonitorCheck.query(app.db);
			var other = query.insert(new Argus.Shared.SQT.MonitorCheck() {
				agent_id = 4, check_name = "check_load", added_dt = 1
			});
			var connection = new MonitoringAuditTestConnection(app);
			connection.user = new Argus.Shared.Agent() { id = 5, status = 1 };
			connection.cert_fingerprint = "audit-test";
			connection.set_data("argus-user", connection.user);
			var disk_id = (int64) 0;
			var load_id = (int64) 0;
			var batches = new GLib.Variant[] {
				new GLib.Variant.strv({"check_disk", "check_load"}),
				new GLib.Variant.strv({"check_disk", "check_ping", "check_ping"}),
				new GLib.Variant.strv({"check_load", ""}),
				new GLib.Variant.strv({"check_ping"}),
				new GLib.Variant.strv({"check_load"}),
				new GLib.Variant.strv({}),
				new GLib.Variant.strv({"check_disk"})
			};
			for (var pass = 0; pass < batches.length; pass++) {
				connection.user.is_controller = pass == 3;
				connection.user.status = pass == 6 ? 0 : 1;
				var mem = new GLib.MemoryOutputStream.resizable();
				var writer = new OLLMrpc.Bin.Stream(null, new GLib.DataOutputStream(mem));
				writer.write(new OLLMrpc.Request() {
					id = pass + 1,
					method = "MonitorCheck.sync",
					args = OLLMrpc.args("as", batches[pass].dup_strv())
				});
				mem.close();
				var reader = new OLLMrpc.Bin.Stream(new GLib.DataInputStream(
					new GLib.MemoryInputStream.from_bytes(mem.steal_as_bytes())), null, true);
				var request = (OLLMrpc.Request) reader.parse();
				request.connection = connection;
				assert(request.dispatch());
				assert(connection.response.id == pass + 1);
				var rejected = pass == 2 || pass == 3 || pass == 6;
				assert((connection.response.error != null) == rejected);
				if (!rejected) {
					assert(connection.response.error == null && connection.response.msg == "ok");
				}
				var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
				query.select("ORDER BY agent_id, check_name", rows);
				assert(rows.size == (pass == 0 ? 3 : 4));
				assert(rows.get(0).id == other && rows.get(0).deleted_dt == 0 && rows.get(0).updated_dt == 0);
				var disk = rows.get(1);
				var load = rows.get(2);
				if (pass == 0) {
					disk_id = disk.id;
					load_id = load.id;
				}
				assert(disk.check_name == "check_disk" && disk.id == disk_id && disk.updated_dt == 0);
				assert(load.check_name == "check_load" && load.id == load_id);
				assert((load.updated_dt > 0) == (pass >= 4));
				assert((disk.deleted_dt != 0) == (pass >= 4));
				assert((load.deleted_dt != 0) == ((pass >= 1 && pass <= 3) || pass >= 5));
				if (pass > 0) {
					var ping = rows.get(3);
					assert(ping.check_name == "check_ping" && (ping.deleted_dt != 0) == (pass >= 4));
				}
			}
		} catch (GLib.Error e) {
			GLib.printerr("Monitoring audit test: %s\n", e.message);
			return 1;
		}
		GLib.print("Monitoring RPC adds, removes, and restores checks for only the calling agent.\n");
		return 0;
	}
}
