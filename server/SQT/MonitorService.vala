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
				"save", "oo"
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
			names.set("name", settings.check_name);
			if (edits.size > 0) {
				var checks = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
				Argus.Shared.SQT.MonitorCheck.query(this.app.db).selectWhere(
					"WHERE check_name = $name AND deleted_dt = 0 AND agent_id IN (SELECT id FROM agent)",
					new Gee.HashMap<string, int>(), names, checks);
				var available = new Gee.HashSet<string>();
				foreach (var check in checks) {
					available.add(check.id.to_string());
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
			foreach (var item in edits) {
				var edit = (Argus.Shared.SQV.MonitorAsset) item;
				var key = edit.check_id.to_string();
				if (edit.enabled == 0) {
					if (overrides.has_key(key)) {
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
					continue;
				}
				var machine = overrides.get(key);
				machine.deleted_dt = 0;
				machine.updated_dt = now;
				machine.enabled = edit.enabled;
				query.updateById(machine);
			}
			this.app.db.backupDB();
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
	}
}
