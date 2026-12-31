/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Server.SQT
{
	/**
	 * Save global settings for a check name from the desktop controller.
	 */
	public class MonitorService : Argus.Shared.SQT.MonitorService
	{
		private Application app;

		/**
		 * Create the handler for the server database.
		 *
		 * @param app running server
		 */
		public MonitorService.for_rpc(Application app)
		{
			this.app = app;
		}

		/**
		 * Register the settings row and controller save call.
		 */
		public static new void rpc_register()
		{
			Argus.Shared.SQT.MonitorService.rpc_register();
			OLLMrpc.Request.add_class(
				"MonitorService", typeof(MonitorService),
				"save", "oo",
				"machine", "o"
			);
		}

		/**
		 * Save defaults together with changes to machine enablement.
		 *
		 * @param request inbound RPC from a controller
		 * @param data monitor settings object sent by the dialog
		 * @param assets changed machine choices, or an empty list
		 */
		public void save(OLLMrpc.Request request, GLib.Object? data, GLib.Object? assets)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			// The RPC 'o' argument does not enforce the object's type.
			if (!(data is Argus.Shared.SQT.MonitorService)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("monitor settings are required")
				});
				return;
			}
			var settings = (Argus.Shared.SQT.MonitorService) data;
			if (settings.check_name == "") {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("check name is required")
				});
				return;
			}
			if (settings.enabled < 0 || settings.enabled > 1 || !(assets is Gee.ArrayList)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Invalid monitor enabled settings.")
				});
				return;
			}
			if (settings.check_interval_sec < 1 || settings.timeout_sec < 1 ||
					settings.timeout_sec > uint.MAX || settings.retry_interval_sec < 1 || 
					settings.max_check_attempts < 1) {
						
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Use positive timing values and a timeout of at most 4294967295 seconds.")
				});
				return;
			}
			var query = Argus.Shared.SQT.MonitorService.query(this.app.db);
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			var names = new Gee.HashMap<string, string>();
			var edits = (Gee.ArrayList<GLib.Object>) assets;
			var overrides = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
			var checks_by_id = new Gee.HashMap<string, Argus.Shared.SQT.MonitorCheck>();
			names.set("name", settings.check_name);
			if (edits.size > 0) {
				var checks = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
				Argus.Shared.SQT.MonitorCheck.query(this.app.db).selectWhere(
					"WHERE check_name = $name AND deleted_dt = 0 AND agent_id IN (SELECT id FROM agent)",
					new Gee.HashMap<string, int>(), names, checks);
				var available = new Gee.HashSet<string>();
				foreach (var check in checks) {
					available.add(check.id.to_string());
					checks_by_id.set(check.id.to_string(), check);
				}
				foreach (var item in edits) {
					var edit = item as Argus.Shared.SQV.MonitorAsset;
					if (edit == null || edit.enabled < -1 || edit.enabled > 0 ||
						!available.remove(edit.check_id.to_string())) {
						request.reply(new OLLMrpc.Response() {
							error = new OLLMrpc.Error.INVALID_PARAMS("The machine check list has changed or contains invalid choices.")
						});
						return;
					}
				}
				query.selectWhere("""
					WHERE check_id IN (SELECT id FROM monitor_check WHERE check_name = $name)
					""", new Gee.HashMap<string, int>(), names, rows);
				foreach (var row in rows) {
					overrides.set(row.check_id.to_string(), row);
				}
				rows.clear();
			}
			query.selectWhere("WHERE check_id = 0 AND agent_group_id = 0 AND check_name = $name",
				new Gee.HashMap<string, int>(), names, rows);
			var now = (int) new GLib.DateTime.now_utc().to_unix();
			if (rows.size == 0) {
				rows.add(new Argus.Shared.SQT.MonitorService() {
					added_dt = now
				});
			}
			var row = rows.get(0);
			var defaults_changed = row.id == 0 || row.deleted_dt != 0 ||
				row.enabled != settings.enabled || row.service_description != settings.service_description ||
				row.check_interval_sec != settings.check_interval_sec ||
				row.timeout_sec != settings.timeout_sec ||
				row.retry_interval_sec != settings.retry_interval_sec ||
				row.max_check_attempts != settings.max_check_attempts;
			if (defaults_changed) {
				row.copy_from(settings, {
					"id", "check-id", "agent-group-id", "anchor-dow", "anchor-min",
					"added-dt", "updated-dt", "deleted-dt"
				});
				if (row.id == 0) {
					query.insert(row);
				} else {
					row.deleted_dt = 0;
					row.updated_dt = now;
					query.updateById(row);
				}
			}
			var changed_agents = new Gee.HashSet<int>();
			foreach (var item in edits) {
				var edit = (Argus.Shared.SQV.MonitorAsset) item;
				var key = edit.check_id.to_string();
				if (edit.enabled == 0) {
					if (overrides.has_key(key)) {
						var check = checks_by_id.get(key);
						check.updated_dt = now;
						Argus.Shared.SQT.MonitorCheck.query(this.app.db).updateById(check);
						changed_agents.add((int) check.agent_id);
						query.deleteId(overrides.get(key).id);
					}
					continue;
				}
				if (!overrides.has_key(key)) {
					query.insert(new Argus.Shared.SQT.MonitorService() {
						check_id = edit.check_id,
						enabled = edit.enabled,
						added_dt = now
					});
					changed_agents.add((int) checks_by_id.get(key).agent_id);
					continue;
				}
				var machine = overrides.get(key);
				if (machine.enabled == edit.enabled && machine.deleted_dt == 0) {
					continue;
				}
				machine.deleted_dt = 0;
				machine.updated_dt = now;
				machine.enabled = edit.enabled;
				query.updateById(machine);
				changed_agents.add((int) checks_by_id.get(key).agent_id);
			}
			this.app.db.backupDB();
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
			if (!defaults_changed && changed_agents.size == 0) {
				return;
			}
			foreach (var connection in this.app.ssl_listen.by_id.values.to_array()) {
				if (connection.user.is_controller ||
						(!defaults_changed && !changed_agents.contains((int) connection.user.id))) {
					continue;
				}
				connection.write(new OLLMrpc.Notification() {
					method = "agent.monitor_refresh"
				});
			}
		}

		/**
		 * Save one machine's description, timing, and enablement.
		 *
		 * An interval below 1 clears that override. A disable row
		 * stays, with the column defaults. Any other call stores the
		 * description and timing. ''enabled'' `-1` disables the check
		 * on that machine. Any other value lets it follow the global
		 * setting.
		 *
		 * @param request inbound RPC from a controller
		 * @param data machine settings, with check_id set and an empty check name
		 */
		public void machine(OLLMrpc.Request request, GLib.Object? data)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var settings = data as Argus.Shared.SQT.MonitorService;
			if (settings == null || settings.check_id < 1 || settings.check_name != "") {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("check id is required")
				});
				return;
			}
			var checks = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.app.db).select(@"
				WHERE
					id = $(settings.check_id) AND deleted_dt = 0
				", checks);
			if (checks.size == 0) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("The machine check list has changed or contains invalid choices.")
				});
				return;
			}
			var clearing = settings.check_interval_sec < 1;
			if (settings.enabled < -1 || settings.enabled > 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Invalid monitor enabled settings.")
				});
				return;
			}
			if (!clearing && (settings.timeout_sec < 1 || settings.timeout_sec > uint.MAX ||
					settings.retry_interval_sec < 1 || settings.max_check_attempts < 1)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Use positive timing values and a timeout of at most 4294967295 seconds.")
				});
				return;
			}
			var query = Argus.Shared.SQT.MonitorService.query(this.app.db);
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			query.select(@"
				WHERE
					check_id = $(settings.check_id)
				", rows);
			var now = (int) new GLib.DateTime.now_utc().to_unix();
			var agent_id = (int) checks.get(0).agent_id;
			if (clearing) {
				if (rows.size == 0) {
					request.reply(new OLLMrpc.Response() { msg = "ok" });
					return;
				}
				var row = rows.get(0);
				if (row.enabled == -1 && row.service_description == "" &&
						row.check_interval_sec == 300 && row.timeout_sec == 10 &&
						row.retry_interval_sec == 60 && row.max_check_attempts == 3) {
					request.reply(new OLLMrpc.Response() { msg = "ok" });
					return;
				}
				if (row.enabled == -1) {
					row.service_description = "";
					row.check_interval_sec = 300;
					row.timeout_sec = 10;
					row.retry_interval_sec = 60;
					row.max_check_attempts = 3;
					row.deleted_dt = 0;
					row.updated_dt = now;
					query.updateById(row);
				} else {
					query.deleteId(row.id);
				}
			} else if (rows.size == 0) {
				query.insert(new Argus.Shared.SQT.MonitorService() {
					check_id = settings.check_id,
					service_description = settings.service_description,
					check_interval_sec = settings.check_interval_sec,
					timeout_sec = settings.timeout_sec,
					retry_interval_sec = settings.retry_interval_sec,
					max_check_attempts = settings.max_check_attempts,
					enabled = settings.enabled == -1 ? -1 : 0,
					added_dt = now
				});
			} else {
				var row = rows.get(0);
				row.copy_from(settings, {
					"id", "enabled", "agent-group-id", "anchor-dow", "anchor-min",
					"added-dt", "updated-dt", "deleted-dt"
				});
				row.enabled = settings.enabled == -1 ? -1 : 0;
				row.deleted_dt = 0;
				row.updated_dt = now;
				query.updateById(row);
			}
			checks.get(0).updated_dt = now;
			Argus.Shared.SQT.MonitorCheck.query(this.app.db).updateById(checks.get(0));
			this.app.db.backupDB();
			request.reply(new OLLMrpc.Response() { msg = "ok" });
			foreach (var connection in this.app.ssl_listen.by_id.values.to_array()) {
				if (connection.user.is_controller || (int) connection.user.id != agent_id) {
					continue;
				}
				connection.write(new OLLMrpc.Notification() {
					method = "agent.monitor_refresh"
				});
			}
		}
	}
}
