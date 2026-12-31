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
		public Gee.ArrayList<OLLMrpc.Notification> notifications { get; private set;
			default = new Gee.ArrayList<OLLMrpc.Notification>();
		}

		public MonitoringIssuesTestConnection(Application app)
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
			Application.opt_data_dir = GLib.DirUtils.make_tmp("argus-monitoring-issues-XXXXXX");
			var app = new Application();
			Argus.Shared.Agent.init_db(app.db);
			Argus.Shared.OSQuery.init_db(app.db);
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
				id = 1, method = "MonitorCheck.issues", connection = agent,
				args = OLLMrpc.args("i",
					(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
					(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
					(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN))
			};
			assert(denied.dispatch());
			assert(agent.response.error != null);

			var disabled = new Argus.Shared.SQT.MonitorService() {
				check_id = check.id, enabled = -1
			};
			var current_states = new int[] { 1, 1, 2, 2, 2, 2, 2, 0, 3, 3 };
			var hard_states = new int[] { -1, 1, 1, 2, 2, 2, 2, 0, 0, 3 };
			var names = new string[] { "OK", "Warning", "Critical", "Unknown" };
			var css_classes = new string[] { "status-ok", "status-warn", "status-bad", "status-warn" };
			for (var code = 0; code < names.length; code++) {
				var status = (Argus.Shared.Monitoring.CheckStatus) code;
				assert(status.label() == names[code]);
				assert(status.css_class() == css_classes[code]);
			}
			assert(Argus.Shared.Monitoring.CheckStatus.UNCHECKED.label() == "");
			assert(Argus.Shared.Monitoring.CheckStatus.UNCHECKED.css_class() == "");
			assert(Argus.Shared.Monitoring.CheckStatus.CHECKING.label() == "Checking…");
			assert(Argus.Shared.Monitoring.CheckStatus.CHECKING.css_class() == "");
			assert(Argus.Shared.Monitoring.CheckStatus.OK.asset_class() == "status-ok");
			assert(Argus.Shared.Monitoring.CheckStatus.WARNING.asset_class() == "status-warn");
			assert(Argus.Shared.Monitoring.CheckStatus.CRITICAL.asset_class() == "status-bad");
			assert(Argus.Shared.Monitoring.CheckStatus.UNKNOWN.asset_class() == "status-all");
			assert(Argus.Shared.Monitoring.CheckStatus.UNCHECKED.asset_class() == "status-all");
			assert(Argus.Shared.Monitoring.CheckStatus.CHECKING.asset_class() == "status-all");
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
					id = pass + 2, method = "MonitorCheck.issues", connection = controller,
					args = OLLMrpc.args("i",
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN))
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
				assert(row.view_enabled && row.view_global_enabled && !row.view_forced_off);
				assert(row.view_check_label == "Disk space");
				assert(row.current_state == current_states[pass] && row.hard_state == hard_states[pass]);
				assert(row.tooltip_current_state == names[current_states[pass]]);
				assert(row.issue_since_ts == (pass >= 8 ? 108 : 100));
				assert(row.view_issue_since_ts == row.issue_since_ts);
				assert(row.view_received_ts > 0);
				assert(row.view_status_output == "Disk usage" && row.plugin_output == "Disk usage\n/var is full");
				if (pass == 0) {
					// Simulate a pending issue already stored by an older server.
					app.db.exec("UPDATE monitor_state SET issue_since_ts = 0");
				}
			}
			check_rpc(app, agent, controller, check);
		} catch (GLib.Error e) {
			GLib.printerr("Monitoring issues test: %s\n", e.message);
			return 1;
		}
		return 0;
	}

	private void check_rpc(
		Application app,
		MonitoringIssuesTestConnection first,
		MonitoringIssuesTestConnection controller,
		Argus.Shared.SQT.MonitorCheck check
	) throws GLib.Error {
		first.running = true;
		controller.running = true;
		first.user = first.get_data<Argus.Shared.Agent>("argus-user");
		app.ssl_listen.by_id.set((int) check.agent_id, first);
		var ids = new int[] { (int) check.id, 0, 0 };
		var peers = new Gee.ArrayList<MonitoringIssuesTestConnection>();
		for (var i = 1; i < ids.length; i++) {
			var machine = new Argus.Shared.Agent() {
				fingerprint = "monitor-agent-" + i.to_string(), status = 1
			};
			Argus.Shared.Agent.query(app.db).insert(machine);
			var sibling = new Argus.Shared.SQT.MonitorCheck() {
				agent_id = machine.id, check_name = check.check_name
			};
			Argus.Shared.SQT.MonitorCheck.query(app.db).insert(sibling);
			ids[i] = (int) sibling.id;
			var peer = new MonitoringIssuesTestConnection(app);
			peer.cert_fingerprint = machine.fingerprint;
			peer.user = machine;
			peer.set_data("argus-user", machine);
			peers.add(peer);
			if (i == 1) {
				peer.running = true;
				app.ssl_listen.by_id.set((int) machine.id, peer);
			}
			var initial = new OLLMrpc.Request() {
				id = 100, connection = peer, method = "MonitorCheck.report",
				args = OLLMrpc.args("o", new Argus.Shared.SQT.MonitorState() {
					check_id = sibling.id,
					current_state = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN,
					hard_state = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN,
					last_report_seq = 100, observed_ts = 100
				})
			};
			assert(initial.dispatch());
			assert(peer.response.error == null);
		}

		var request = (OLLMrpc.Request) round_trip(new OLLMrpc.Request() {
			id = 101, method = "MonitorCheck.check",
			args = OLLMrpc.args("ai", ids, ids.length)
		});
		assert(request.args.get(0).dup_variant().n_children() == 3);
		request.connection = first;
		assert(request.dispatch());
		assert(first.response.error != null);
		assert(first.notifications.size == 0);

		request.connection = controller;
		assert(request.dispatch());
		var reply = (OLLMrpc.Response) round_trip(controller.response);
		assert(reply.error == null);
		var returned = reply.retval.dup_variant();
		assert(returned.is_of_type(new GLib.VariantType("ai")) && returned.n_children() == 2);
		var accepted = new Gee.HashSet<int>();
		for (var i = 0; i < returned.n_children(); i++) {
			accepted.add(returned.get_child_value(i).get_int32());
		}
		assert(accepted.contains(ids[0]) && accepted.contains(ids[1]));
		for (var i = 0; i < 2; i++) {
			var target = i == 0 ? first : peers.get(0);
			assert(target.notifications.size == 1);
			var notification = (OLLMrpc.Notification) round_trip(target.notifications.get(0));
			assert(notification.method == "agent.monitor_check" && notification.args.size == 1);
			assert(notification.args.get(0).get_int() == ids[i]);
		}
		assert(peers.get(1).notifications.size == 0);

		var state = new Argus.Shared.SQT.MonitorState() {
			check_id = check.id,
			current_state = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN,
			hard_state = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN,
			last_report_seq = 200, observed_ts = 200
		};
		var routine = new OLLMrpc.Request() {
			id = 102, connection = first, method = "MonitorCheck.report",
			args = OLLMrpc.args("o", state)
		};
		state.current_state = (int) Argus.Shared.Monitoring.CheckStatus.CHECKING;
		assert(routine.dispatch());
		assert(first.response.error != null);
		state.current_state = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN;
		assert(routine.dispatch());
		assert(first.response.error == null);
		assert(controller.notifications.size == 1);
		var completion = (OLLMrpc.Notification) round_trip(controller.notifications.get(0));
		assert(completion.method == "controller.monitor_checked" && completion.args.size == 1);
		var updated = (Argus.Shared.SQT.MonitorState) completion.args.get(0).get_object();
		assert(updated.check_id == check.id && updated.current_state == state.current_state);

		state.last_report_seq = 201;
		state.plugin_output = "Updated check output";
		state.display_status = Argus.Shared.Monitoring.CheckStatus.CHECKING;
		var result = (OLLMrpc.Request) round_trip(new OLLMrpc.Request() {
			id = 103, method = "MonitorCheck.report",
			args = OLLMrpc.args("o", state)
		});
		var reported = (Argus.Shared.SQT.MonitorState) result.args.get(0).get_object();
		assert(reported.display_status == Argus.Shared.Monitoring.CheckStatus.UNCHECKED);
		result.connection = peers.get(0);
		assert(result.dispatch());
		assert(controller.notifications.size == 1);
		result.connection = first;
		assert(result.dispatch());
		assert(first.response.error == null);
		assert(controller.notifications.size == 1);
		assert(updated.plugin_output != "Updated check output");
		assert(result.dispatch());
		assert(first.response.error == null);
		assert(controller.notifications.size == 1);

		app.ssl_listen.by_id.set((int) check.agent_id, first);
		var again = new OLLMrpc.Request() {
			id = 104, connection = controller, method = "MonitorCheck.check",
			args = OLLMrpc.args("ai", new int[] { (int) check.id }, 1)
		};
		assert(again.dispatch());
		assert(controller.response.error == null);
		state.last_report_seq = 202;
		state.plugin_output = "Updated check output";
		var waiting = new OLLMrpc.Request() {
			id = 105, connection = first, method = "MonitorCheck.report",
			args = OLLMrpc.args("o", state)
		};
		assert(waiting.dispatch());
		assert(first.response.error == null);
		assert(controller.notifications.size == 2);
		var refreshed = (Argus.Shared.SQT.MonitorState)
			controller.notifications.get(1).args.get(0).get_object();
		assert(refreshed.check_id == check.id && refreshed.plugin_output == "Updated check output");
		assert(refreshed.view_check_name == check.check_name && refreshed.view_machine == "office");
		assert(refreshed.issue_since_ts == 108);

		var unknown_ids = new int[] { ids[0] + 1000000 };
		var inactive = new OLLMrpc.Request() {
			id = 106, connection = controller, method = "MonitorCheck.check",
			args = OLLMrpc.args("ai", unknown_ids, unknown_ids.length)
		};
		assert(inactive.dispatch());
		assert(controller.response.error == null);
		assert(controller.response.retval.type() == GLib.Type.INVALID);

		again = new OLLMrpc.Request() {
			id = 107, connection = controller, method = "MonitorCheck.check",
			args = OLLMrpc.args("ai", new int[] { ids[1] }, 1)
		};
		assert(again.dispatch());
		state.check_id = ids[1];
		state.current_state = (int) Argus.Shared.Monitoring.CheckStatus.OK;
		state.hard_state = state.current_state;
		state.last_report_seq = 203;
		var recovery = new OLLMrpc.Request() {
			id = 108, connection = peers.get(0), method = "MonitorCheck.report",
			args = OLLMrpc.args("o", state)
		};
		assert(recovery.dispatch());
		assert(peers.get(0).response.error == null);
		assert(controller.notifications.size == 3);
		var recovered = (Argus.Shared.SQT.MonitorState)
			controller.notifications.get(2).args.get(0).get_object();
		assert(recovered.check_id == state.check_id && recovered.current_state == state.current_state);
		var remaining = new OLLMrpc.Request() {
			id = 109, connection = controller, method = "MonitorCheck.issues",
			args = OLLMrpc.args("i",
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN))
		};
		assert(remaining.dispatch());
		var rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) controller.response.retval.get_object();
		assert(rows.size == 2 && rows.get(0).check_id == ids[2] && rows.get(1).check_id == ids[0]);
		var all_list = new OLLMrpc.Request() {
			id = 110, connection = controller, method = "MonitorCheck.issues",
			args = OLLMrpc.args("i", 0)
		};
		assert(all_list.dispatch());
		assert(controller.response.error == null && controller.response.msg == "ok");
		var all_rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) controller.response.retval.get_object();
		assert(all_rows.size == 3);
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
