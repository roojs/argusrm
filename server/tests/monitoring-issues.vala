/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or modify
 * it under the terms of the GNU Lesser General Public License as published
 * by the Free Software Foundation; either version 3 of the License, or
 * (at your option) any later version.
 */

namespace Argus.Server
{
	class MonitoringIssuesTestConnection : Net.SslConnection
	{
		public OLLMrpc.Response response { get; private set; default = new OLLMrpc.Response(); }

		public MonitoringIssuesTestConnection(Application app)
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
			Application.opt_data_dir = GLib.DirUtils.make_tmp("argus-monitoring-issues-XXXXXX");
			var app = new Application();
			Argus.Shared.Agent.init_db(app.db);
			Argus.Shared.SQT.init_db(app.db);
			OLLMrpc.rpc_register();
			SQT.MonitorCheck.rpc_register();
			OLLMrpc.Request.register("MonitorCheck", new SQT.MonitorCheck.for_rpc(app));

			var machine = new Argus.Shared.Agent() {
				fingerprint = "monitor-agent", hostname = "office", status = 1
			};
			Argus.Shared.Agent.query(app.db).insert(machine);
			var checks = Argus.Shared.SQT.MonitorCheck.query(app.db);
			var check = new Argus.Shared.SQT.MonitorCheck() {
				agent_id = machine.id, check_name = "check_disk"
			};
			checks.insert(check);
			var services = Argus.Shared.SQT.MonitorService.query(app.db);
			var settings = new Argus.Shared.SQT.MonitorService() {
				check_name = "check_disk", service_description = "Disk space", enabled = 1
			};
			services.insert(settings);

			var agent = new MonitoringIssuesTestConnection(app);
			agent.cert_fingerprint = machine.fingerprint;
			agent.set_data("argus-user", machine);
			var controller = new MonitoringIssuesTestConnection(app);
			var denied = new OLLMrpc.Request() {
				id = 1, method = "MonitorCheck.issues", connection = agent
			};
			assert(denied.dispatch());
			assert(agent.response.error != null);

			var disabled = new Argus.Shared.SQT.MonitorService() {
				check_id = check.id, enabled = -1
			};
			var current_states = new int[] { 1, 1, 2, 2, 2, 2, 2, 0, 3, 3 };
			var hard_states = new int[] { -1, 1, 1, 2, 2, 2, 2, 0, 0, 3 };
			var names = new string[] { "OK", "Warning", "Critical", "Unknown" };
			var dots = new int[] { 1, 2, 0, 2 };
			for (var pass = 0; pass < hard_states.length; pass++) {
				switch (pass) {
					case 4:
						services.insert(disabled);
						break;

					case 5:
						disabled.deleted_dt = 1;
						services.updateById(disabled);
						check.deleted_dt = 1;
						checks.updateById(check);
						break;

					case 6:
						check.deleted_dt = 0;
						checks.updateById(check);
						settings.enabled = 0;
						services.updateById(settings);
						break;

					case 7:
						settings.enabled = 1;
						services.updateById(settings);
						break;
				}
				if (pass < 4 || pass > 6) {
					var report = new OLLMrpc.Request() {
						id = pass + 2, method = "MonitorCheck.report", connection = agent,
						args = OLLMrpc.args("o", new Argus.Shared.SQT.MonitorState() {
							check_id = check.id,
							current_state = current_states[pass],
							hard_state = hard_states[pass],
							observed_ts = 100 + pass, last_report_seq = 100 + pass,
							plugin_output = "Disk usage\n/var is full"
						})
					};
					assert(report.dispatch());
					assert(agent.response.error == null && agent.response.msg == "ok");
				}
				var list = new OLLMrpc.Request() {
					id = pass + 2, method = "MonitorCheck.issues", connection = controller
				};
				assert(list.dispatch());
				assert(controller.response.error == null && controller.response.msg == "ok");
				var memory = new GLib.MemoryOutputStream.resizable();
				new OLLMrpc.Bin.Stream(null, new GLib.DataOutputStream(memory)).write(controller.response);
				memory.close();
				var reader = new OLLMrpc.Bin.Stream(new GLib.DataInputStream(
					new GLib.MemoryInputStream.from_bytes(memory.steal_as_bytes())), null, true);
				var response = (OLLMrpc.Response) reader.parse();
				if (pass >= 4 && pass <= 7) {
					assert(response.retval.type() == GLib.Type.INVALID);
					continue;
				}
				assert(response.retval.type().is_a(typeof(GLib.Object)));
				var rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
				assert(rows.size == 1);
				var row = rows.get(0);
				assert(row.id > 0 && row.check_id == check.id && row.agent_id == machine.id);
				assert(row.view_machine == "office" && row.view_check_name == "check_disk");
				assert(row.view_check_label == "Disk space");
				assert(row.current_state == current_states[pass] && row.hard_state == hard_states[pass]);
				assert(row.view_status == dots[current_states[pass]]);
				assert(row.tooltip_view_status == names[current_states[pass]]);
				assert(row.issue_since_ts == (pass >= 8 ? 108 : 100));
				assert(row.view_issue_since_ts == row.issue_since_ts);
				assert(row.view_received_ts > 0);
				assert(row.view_status_output == "Disk usage" && row.plugin_output == "Disk usage\n/var is full");
				if (pass == 0) {
					// Simulate a pending issue already stored by an older server.
					app.db.exec("UPDATE monitor_state SET issue_since_ts = 0");
				}
			}
		} catch (GLib.Error e) {
			GLib.printerr("Monitoring issues test: %s\n", e.message);
			return 1;
		}
		return 0;
	}
}
