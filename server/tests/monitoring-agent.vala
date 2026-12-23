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
	class MonitoringAgentTestConnection : Net.SslConnection
	{
		public OLLMrpc.Response response { get; private set; default = new OLLMrpc.Response(); }
		public Gee.ArrayList<OLLMrpc.Notification> notifications { get; private set;
			default = new Gee.ArrayList<OLLMrpc.Notification>();
		}

		public MonitoringAgentTestConnection(Application app)
		{
			GLib.Object(app: app);
		}

		public override void write(GLib.Object message, OLLMrpc.Live.Buffer? buffer = null)
		{
			if (message is OLLMrpc.Notification) {
				this.notifications.add((OLLMrpc.Notification) message);
				return;
			}
			this.response = (OLLMrpc.Response) message;
		}
	}

	private int main()
	{
		try {
			typeof(Application).class_ref();
			Application.opt_data_dir = GLib.DirUtils.make_tmp("argus-monitoring-agent-XXXXXX");
			var app = new Application();
			Argus.Shared.Agent.init_db(app.db);
			Argus.Shared.OSQuery.init_db(app.db);
			Argus.Shared.SQT.init_db(app.db);
			OLLMrpc.rpc_register();
			SQT.MonitorCheck.rpc_register();
			OLLMrpc.Request.register("MonitorCheck", new SQT.MonitorCheck.for_rpc(app));

			var office = new Argus.Shared.Agent() {
				fingerprint = "monitor-agent", hostname = "office", status = 1
			};
			Argus.Shared.Agent.query(app.db).insert(office);
			var disk = new Argus.Shared.SQT.MonitorCheck() {
				agent_id = office.id, check_name = "check_disk"
			};
			var load = new Argus.Shared.SQT.MonitorCheck() {
				agent_id = office.id, check_name = "check_load"
			};
			Argus.Shared.SQT.MonitorCheck.query(app.db).insert(disk);
			Argus.Shared.SQT.MonitorCheck.query(app.db).insert(load);
			Argus.Shared.SQT.MonitorService.query(app.db).insert(new Argus.Shared.SQT.MonitorService() {
				check_name = "check_disk", service_description = "Disk space", enabled = 1
			});
			var agent = new MonitoringAgentTestConnection(app);
			agent.cert_fingerprint = office.fingerprint;
			agent.user = office;
			agent.running = true;
			agent.set_data("argus-user", office);
			app.ssl_listen.by_id.set((int) office.id, agent);
			var controller = new MonitoringAgentTestConnection(app);

			var denied = new OLLMrpc.Request() {
				id = 1, method = "MonitorCheck.list", connection = agent,
				args = OLLMrpc.args("i", (int) office.id)
			};
			assert(denied.dispatch());
			assert(agent.response.error != null);
			assert(agent.notifications.size == 0);

			var missing = new OLLMrpc.Request() {
				id = 2, method = "MonitorCheck.list", connection = controller,
				args = OLLMrpc.args("i", 0)
			};
			assert(missing.dispatch());
			assert(controller.response.error != null);

			var state = new Argus.Shared.SQT.MonitorState() {
				check_id = disk.id,
				current_state = (int) Argus.Shared.Monitoring.CheckStatus.OK,
				hard_state = (int) Argus.Shared.Monitoring.CheckStatus.OK,
				observed_ts = 50, last_report_seq = 50,
				plugin_output = "Disk OK\n/var 20%"
			};
			var report = new OLLMrpc.Request() {
				id = 3, connection = agent, method = "MonitorCheck.report",
				args = OLLMrpc.args("o", state)
			};
			assert(report.dispatch());
			assert(agent.response.error == null);

			var listed = rows_of(dispatch_list(controller, (int) office.id));
			assert(listed.size == 2);
			assert(listed.get(0).check_id == disk.id);
			assert(listed.get(0).view_check_label == "Disk space");
			assert(listed.get(0).current_state == (int) Argus.Shared.Monitoring.CheckStatus.OK);
			assert(listed.get(0).view_enabled && listed.get(0).view_global_enabled);
			assert(!listed.get(0).view_forced_off);
			assert(listed.get(0).view_status_output == "Disk OK");
			assert(((Argus.Shared.Monitoring.CheckStatus) listed.get(0).current_state).css_class() == "status-ok");
			assert(listed.get(1).check_id == load.id);
			assert(listed.get(1).view_check_label == "check_load");
			assert(listed.get(1).current_state == (int) Argus.Shared.Monitoring.CheckStatus.UNCHECKED);
			assert(!listed.get(1).view_enabled && !listed.get(1).view_global_enabled);
			assert(!listed.get(1).view_forced_off);
			assert(issues_size(controller) == 0);
			state.current_state = (int) Argus.Shared.Monitoring.CheckStatus.WARNING;
			state.hard_state = (int) Argus.Shared.Monitoring.CheckStatus.WARNING;
			state.last_report_seq = 51;
			state.plugin_output = "Disk warning";
			assert(report.dispatch());
			assert(issues_size(controller) == 1);

			var bad_flag = new OLLMrpc.Request() {
				id = 4, method = "MonitorCheck.enable", connection = controller,
				args = OLLMrpc.args("aii", new int[] { (int) disk.id }, 1, 1)
			};
			assert(bad_flag.dispatch());
			assert(controller.response.error != null);
			assert(agent.notifications.size == 0);

			var stale = new int[] { (int) disk.id, 0 };
			var stale_call = new OLLMrpc.Request() {
				id = 5, method = "MonitorCheck.enable", connection = controller,
				args = OLLMrpc.args("aii", stale, stale.length, -1)
			};
			assert(stale_call.dispatch());
			assert(controller.response.error != null);
			assert(rows_of(dispatch_list(controller, (int) office.id)).get(0).view_enabled);

			var off = new int[] { (int) disk.id };
			var disable = new OLLMrpc.Request() {
				id = 6, method = "MonitorCheck.enable", connection = controller,
				args = OLLMrpc.args("aii", off, off.length, -1)
			};
			assert(disable.dispatch());
			assert(controller.response.error == null);
			assert(agent.notifications.size == 1);
			assert(agent.notifications.get(0).method == "agent.monitor_refresh");
			var disabled = rows_of(dispatch_list(controller, (int) office.id)).get(0);
			assert(!disabled.view_enabled && disabled.view_global_enabled && disabled.view_forced_off);
			assert(issues_size(controller) == 0);

			agent.notifications.clear();
			assert(disable.dispatch());
			assert(controller.response.error == null);
			assert(agent.notifications.size == 0);

			var enable = new OLLMrpc.Request() {
				id = 7, method = "MonitorCheck.enable", connection = controller,
				args = OLLMrpc.args("aii", off, off.length, 0)
			};
			assert(enable.dispatch());
			assert(agent.notifications.size == 1);
			var restored = rows_of(dispatch_list(controller, (int) office.id)).get(0);
			assert(restored.view_enabled && !restored.view_forced_off);
			assert(restored.current_state == (int) Argus.Shared.Monitoring.CheckStatus.WARNING);
			assert(issues_size(controller) == 1);

			var globals = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			Argus.Shared.SQT.MonitorService.query(app.db).select(
				"WHERE check_id = 0 AND check_name = 'check_disk'", globals);
			assert(globals.size == 1 && globals.get(0).enabled == 1);
			assert(globals.get(0).service_description == "Disk space");
		} catch (GLib.Error e) {
			GLib.printerr("Monitoring agent test: %s\n", e.message);
			return 1;
		}
		return 0;
	}

	private OLLMrpc.Response dispatch_list(MonitoringAgentTestConnection controller, int agent_id)
		throws GLib.Error
	{
		var request = new OLLMrpc.Request() {
			id = 10, method = "MonitorCheck.list", connection = controller,
			args = OLLMrpc.args("i", agent_id)
		};
		assert(request.dispatch());
		assert(controller.response.error == null && controller.response.msg == "ok");
		return (OLLMrpc.Response) round_trip(controller.response);
	}

	private Gee.ArrayList<Argus.Shared.SQT.MonitorState> rows_of(OLLMrpc.Response response)
	{
		assert(response.retval.type().is_a(typeof(GLib.Object)));
		return (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
	}

	private int issues_size(MonitoringAgentTestConnection controller) throws GLib.Error
	{
		var request = new OLLMrpc.Request() {
			id = 11, method = "MonitorCheck.issues", connection = controller,
			args = OLLMrpc.args("i",
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN))
		};
		assert(request.dispatch());
		var response = (OLLMrpc.Response) round_trip(controller.response);
		if (response.retval.type() == GLib.Type.INVALID) {
			return 0;
		}
		var rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
		return rows.size;
	}

	private OLLMrpc.Bin.Serializable round_trip(OLLMrpc.Bin.Serializable message) throws GLib.Error
	{
		var memory = new GLib.MemoryOutputStream.resizable();
		new OLLMrpc.Bin.Stream(null, new GLib.DataOutputStream(memory)).write(message);
		memory.close();
		var reader = new OLLMrpc.Bin.Stream(new GLib.DataInputStream(
			new GLib.MemoryInputStream.from_bytes(memory.steal_as_bytes())), null, true);
		return reader.parse();
	}
}
