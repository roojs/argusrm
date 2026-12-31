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
	class MonitoringDefaultsTestConnection : Net.SslConnection
	{
		public OLLMrpc.Response response { get; private set; default = new OLLMrpc.Response(); }

		public MonitoringDefaultsTestConnection(Application app)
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
			Application.opt_data_dir = GLib.DirUtils.make_tmp("argus-monitoring-defaults-XXXXXX");
			var app = new Application();
			Argus.Shared.Agent.init_db(app.db);
			Argus.Shared.OSQuery.init_db(app.db);
			Argus.Shared.SQT.init_db(app.db);
			OLLMrpc.rpc_register();
			Argus.Shared.SQV.MonitorAsset.rpc_register();
			SQV.MonitorSummary.rpc_register();
			SQT.MonitorService.rpc_register();
			OLLMrpc.Request.register("MonitorSummary", new SQV.MonitorSummary.for_rpc(app));
			OLLMrpc.Request.register("MonitorService", new SQT.MonitorService.for_rpc(app));

			var agents = Argus.Shared.Agent.query(app.db);
			var first = agents.insert(new Argus.Shared.Agent() {
				fingerprint = "monitor-one", hostname = "office", status = 1
			});
			var second = agents.insert(new Argus.Shared.Agent() {
				fingerprint = "monitor-two", requester = "branch", status = 1
			});
			var checks = Argus.Shared.SQT.MonitorCheck.query(app.db);
			var disk = new Argus.Shared.SQT.MonitorCheck() { agent_id = second, check_name = "check_disk" };
			checks.insert(disk);
			var first_disk = checks.insert(new Argus.Shared.SQT.MonitorCheck() {
				agent_id = first, check_name = "check_disk"
			});
			checks.insert(new Argus.Shared.SQT.MonitorCheck() { agent_id = first, check_name = "check_load" });
			checks.insert(new Argus.Shared.SQT.MonitorCheck() {
				agent_id = second, check_name = "check_old", deleted_dt = 1
			});
			var services = Argus.Shared.SQT.MonitorService.query(app.db);
			var other_service = services.insert(new Argus.Shared.SQT.MonitorService() {
				check_name = "check_old", deleted_dt = 1
			});
			var defaults = new Argus.Shared.SQT.MonitorService() {
				check_name = "check_disk", service_description = "Disabled",
				check_interval_sec = 120, timeout_sec = 4294967295L,
				retry_interval_sec = 30, max_check_attempts = 5, enabled = 1
			};
			var disabled = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();
			disabled.add(new Argus.Shared.SQV.MonitorAsset() { check_id = first_disk, enabled = -1 });
			disabled.add(new Argus.Shared.SQV.MonitorAsset() { check_id = disk.id, enabled = -1 });
			var reset = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();
			reset.add(new Argus.Shared.SQV.MonitorAsset() { check_id = first_disk });
			var invalid = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();
			invalid.add(new Argus.Shared.SQV.MonitorAsset() { check_id = 99999, enabled = -1 });
			var default_off = new Argus.Shared.SQT.MonitorService();
			default_off.copy_from(defaults, { "enabled" });
			var forced_on = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();
			forced_on.add(new Argus.Shared.SQV.MonitorAsset() { check_id = disk.id, enabled = 1 });
			var reset_branch = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();
			reset_branch.add(new Argus.Shared.SQV.MonitorAsset() { check_id = disk.id });
			var no_changes = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();

			var requests = new OLLMrpc.Request[] {
				new OLLMrpc.Request() { method = "MonitorSummary.list" },
				new OLLMrpc.Request() {
					method = "MonitorService.save",
					args = OLLMrpc.args("oo", new Argus.Shared.SQT.MonitorService() {
						check_name = "check_disk", check_interval_sec = 0
					}, no_changes)
				},
				new OLLMrpc.Request() {
					method = "MonitorService.save",
					args = OLLMrpc.args("oo", new Argus.Shared.SQT.MonitorService() {
						check_name = "check_disk", service_description = "Disk space",
						check_interval_sec = 120, timeout_sec = 4294967295L, retry_interval_sec = 30,
						enabled = 1, id = other_service, check_id = first_disk,
						anchor_min = 60, deleted_dt = 1
					}, no_changes)
				},
				new OLLMrpc.Request() { method = "MonitorSummary.list" },
				new OLLMrpc.Request() {
					method = "MonitorService.save",
					args = OLLMrpc.args("oo", new Argus.Shared.SQT.MonitorService() {
						check_name = "check_disk", service_description = "Disabled",
						check_interval_sec = 120, timeout_sec = 4294967295L, retry_interval_sec = 30,
						max_check_attempts = 5, enabled = 0,
						id = other_service, check_id = first_disk, agent_group_id = 1,
						anchor_dow = 2, anchor_min = 60, added_dt = 1
					}, no_changes)
				},
				new OLLMrpc.Request() { method = "MonitorSummary.list" },
				new OLLMrpc.Request() { method = "MonitorSummary.list" },
				new OLLMrpc.Request() {
					method = "MonitorService.save",
					args = OLLMrpc.args("oo", new Argus.Shared.SQT.MonitorService() {
						check_name = "check_load"
					}, no_changes)
				},
				new OLLMrpc.Request() {
					method = "MonitorService.save",
					args = OLLMrpc.args("oo", new Argus.Shared.SQV.MonitorSummary(), no_changes)
				},
				new OLLMrpc.Request() {
					method = "MonitorService.save",
					args = OLLMrpc.args("oo", new Argus.Shared.SQT.MonitorService() {
						check_name = "check_disk", timeout_sec = 0
					}, no_changes)
				},
				new OLLMrpc.Request() {
					method = "MonitorSummary.assets", args = OLLMrpc.args("s", "check_disk")
				},
				new OLLMrpc.Request() {
					method = "MonitorService.save", args = OLLMrpc.args("oo", defaults, disabled)
				},
				new OLLMrpc.Request() { method = "MonitorSummary.list" },
				new OLLMrpc.Request() {
					method = "MonitorSummary.assets", args = OLLMrpc.args("s", "check_disk")
				},
				new OLLMrpc.Request() {
					method = "MonitorService.save", args = OLLMrpc.args("oo", defaults, invalid)
				},
				new OLLMrpc.Request() { method = "MonitorSummary.list" },
				new OLLMrpc.Request() {
					method = "MonitorService.save", args = OLLMrpc.args("oo", defaults, reset)
				},
				new OLLMrpc.Request() { method = "MonitorSummary.list" },
				new OLLMrpc.Request() {
					method = "MonitorSummary.assets", args = OLLMrpc.args("s", "check_disk")
				},
				new OLLMrpc.Request() {
					method = "MonitorService.save", args = OLLMrpc.args("oo", defaults, no_changes)
				},
				new OLLMrpc.Request() {
					method = "MonitorSummary.assets", args = OLLMrpc.args("s", "check_missing")
				},
				new OLLMrpc.Request() {
					method = "MonitorSummary.assets", args = OLLMrpc.args("s", "check_disk")
				},
				new OLLMrpc.Request() {
					method = "MonitorService.save", args = OLLMrpc.args("oo", defaults, disabled)
				},
				new OLLMrpc.Request() {
					method = "MonitorService.save", args = OLLMrpc.args("oo", default_off, reset_branch)
				},
				new OLLMrpc.Request() { method = "MonitorSummary.list" },
				new OLLMrpc.Request() {
					method = "MonitorSummary.assets", args = OLLMrpc.args("s", "check_disk")
				},
				new OLLMrpc.Request() {
					method = "MonitorService.save", args = OLLMrpc.args("oo", defaults, forced_on)
				},
				new OLLMrpc.Request() { method = "MonitorSummary.list" },
			};
			var connection = new MonitoringDefaultsTestConnection(app);
			var service_id = (int64) 0;
			for (var i = 0; i < requests.length; i++) {
				connection.cert_fingerprint = i == 6 || i == 7 || i == 21 || i == 22 ? "monitor-one" : "";
				if (i == 5) {
					disk.deleted_dt = 1;
					checks.updateById(disk);
				}
				if (i == 10) {
					disk.deleted_dt = 0;
					checks.updateById(disk);
				}
				var memory = new GLib.MemoryOutputStream.resizable();
				requests[i].id = i + 1;
				new OLLMrpc.Bin.Stream(null, new GLib.DataOutputStream(memory)).write(requests[i]);
				memory.close();
				var reader = new OLLMrpc.Bin.Stream(new GLib.DataInputStream(
					new GLib.MemoryInputStream.from_bytes(memory.steal_as_bytes())), null, true);
				var rpc = (OLLMrpc.Request) reader.parse();
				rpc.connection = connection;
				assert(rpc.dispatch());
				assert(connection.response.id == i + 1);
				if (i == 1 || (i >= 6 && i <= 9) || i == 14 || i == 21 || i == 22 || i == 26) {
					assert(connection.response.error != null);
					if (i == 8) {
						assert(connection.response.error.message == "monitor settings are required");
					}
					continue;
				}
				assert(connection.response.error == null && connection.response.msg == "ok");
				if (i == 19) {
					var overrides = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
					services.select("WHERE check_id > 0", overrides);
					assert(overrides.size == 1 && overrides.get(0).check_id == disk.id);
					assert(overrides.get(0).enabled == -1 && overrides.get(0).deleted_dt == 0);
				}
				if (rpc.method == "MonitorService.save") {
					continue;
				}
				memory = new GLib.MemoryOutputStream.resizable();
				new OLLMrpc.Bin.Stream(null, new GLib.DataOutputStream(memory)).write(connection.response);
				memory.close();
				reader = new OLLMrpc.Bin.Stream(new GLib.DataInputStream(
					new GLib.MemoryInputStream.from_bytes(memory.steal_as_bytes())), null, true);
				var response = (OLLMrpc.Response) reader.parse();
				if (rpc.method == "MonitorSummary.assets") {
					var assets = (Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>) response.retval.get_object();
					if (i == 20) {
						assert(assets.size == 0);
						continue;
					}
					assert(assets.size == 2 && assets.get(0).view_machine == "branch");
					assert(assets.get(0).enabled == (i == 13 || i == 18 ? -1 : 0));
					assert(assets.get(0).current_state == -1 && assets.get(1).current_state == -1);
					assert(assets.get(1).view_machine == "office" && assets.get(1).check_id == first_disk);
					assert(assets.get(1).enabled == (i == 13 ? -1 : 0));
					continue;
				}
				var rows = (Gee.ArrayList<Argus.Shared.SQV.MonitorSummary>) response.retval.get_object();
				assert(rows.size == 2);
				assert(rows.get(0).check_name == "check_disk" && rows.get(1).check_name == "check_load");
				assert(rows.get(1).settings.id == 0 && rows.get(1).settings.timeout_sec == 10);
				assert(rows.get(1).settings.enabled == 0 && rows.get(1).enabled_count == 0);
				assert(rows.get(1).service_description == "");
				var row = rows.get(0);
				assert(row.machine_count == (i == 5 ? 1 : 2));
				assert(row.service_description == row.settings.service_description);
				if (i >= 10) {
					assert(row.enabled_count == (i == 17 ? 1 : 0));
					assert(row.settings.enabled == (i >= 24 ? 0 : 1));
					continue;
				}
				assert(row.enabled_count == (i == 3 ? 2 : 0));
				if (i == 0) {
					assert(row.settings.id == 0 && row.settings.timeout_sec == 10);
					assert(row.settings.enabled == 0);
					continue;
				}
				assert(row.settings.id > 0 && row.settings.timeout_sec == 4294967295L);
				assert(row.settings.id != other_service);
				assert(row.settings.anchor_dow == -1 && row.settings.anchor_min == -1);
				assert(row.settings.check_interval_sec == 120 && row.settings.retry_interval_sec == 30);
				if (i == 3) {
					service_id = row.settings.id;
					assert(row.settings.enabled == 1 && row.settings.service_description == "Disk space");
					continue;
				}
				assert(row.settings.id == service_id);
				assert(row.settings.enabled == 0 && row.settings.service_description == "Disabled");
				assert(row.settings.max_check_attempts == 5);
			}
			var saved = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			services.select("WHERE check_id = 0 AND deleted_dt = 0", saved);
			assert(saved.size == 1 && saved.get(0).id == service_id);
			assert(saved.get(0).timeout_sec == 4294967295L && saved.get(0).max_check_attempts == 5);
			assert(saved.get(0).agent_group_id == 0 && saved.get(0).added_dt > 1);
			saved.clear();
			services.select("WHERE check_id > 0", saved);
			assert(saved.size == 0);
			connection.cert_fingerprint = "";
			var machine_disable = new OLLMrpc.Request() {
				method = "MonitorService.machine",
				args = OLLMrpc.args("o", new Argus.Shared.SQT.MonitorService() {
					check_id = disk.id, service_description = "Disk space", enabled = -1,
					check_interval_sec = 120, timeout_sec = 10, retry_interval_sec = 30,
					max_check_attempts = 3
				})
			};
			machine_disable.id = 100;
			var machine_memory = new GLib.MemoryOutputStream.resizable();
			new OLLMrpc.Bin.Stream(null, new GLib.DataOutputStream(machine_memory)).write(machine_disable);
			machine_memory.close();
			var machine_reader = new OLLMrpc.Bin.Stream(new GLib.DataInputStream(
				new GLib.MemoryInputStream.from_bytes(machine_memory.steal_as_bytes())), null, true);
			var machine_rpc = (OLLMrpc.Request) machine_reader.parse();
			machine_rpc.connection = connection;
			assert(machine_rpc.dispatch());
			assert(connection.response.error == null && connection.response.msg == "ok");
			saved.clear();
			services.select("WHERE check_id = " + disk.id.to_string(), saved);
			assert(saved.size == 1 && saved.get(0).enabled == -1);
			var machine_follow = new OLLMrpc.Request() {
				method = "MonitorService.machine",
				args = OLLMrpc.args("o", new Argus.Shared.SQT.MonitorService() {
					check_id = disk.id, service_description = "Disk space", enabled = 0,
					check_interval_sec = 120, timeout_sec = 10, retry_interval_sec = 30,
					max_check_attempts = 3
				})
			};
			machine_follow.id = 101;
			machine_memory = new GLib.MemoryOutputStream.resizable();
			new OLLMrpc.Bin.Stream(null, new GLib.DataOutputStream(machine_memory)).write(machine_follow);
			machine_memory.close();
			machine_reader = new OLLMrpc.Bin.Stream(new GLib.DataInputStream(
				new GLib.MemoryInputStream.from_bytes(machine_memory.steal_as_bytes())), null, true);
			machine_rpc = (OLLMrpc.Request) machine_reader.parse();
			machine_rpc.connection = connection;
			assert(machine_rpc.dispatch());
			assert(connection.response.error == null && connection.response.msg == "ok");
			saved.clear();
			services.select("WHERE check_id = " + disk.id.to_string(), saved);
			assert(saved.size == 1 && saved.get(0).enabled == 0);
		} catch (GLib.Error e) {
			GLib.printerr("Monitoring defaults test: %s\n", e.message);
			return 1;
		}
		return 0;
	}
}
