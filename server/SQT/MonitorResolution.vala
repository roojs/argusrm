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
	 * Save the scripts offered as resolutions for one check.
	 */
	public class MonitorResolution : Argus.Shared.SQT.MonitorResolution
	{
		private Application app;

		/**
		 * Create the handler for the server database.
		 *
		 * @param app running server
		 */
		public MonitorResolution.for_rpc(Application app)
		{
			this.app = app;
		}

		/**
		 * Register the resolution row and the controller save call.
		 */
		public static new void rpc_register()
		{
			Argus.Shared.SQT.MonitorResolution.rpc_register();
			OLLMrpc.Request.add_class(
				"MonitorResolution", typeof(MonitorResolution),
				"save", "sio"
			);
		}

		/**
		 * Replace the live resolutions for one check.
		 *
		 * ''check_id'' zero writes the global rows for ''check_name''.
		 * A positive id writes that machine's rows and stores an empty
		 * check name. Each list entry is one offered script. A script
		 * that is left out is a deleted row. At most one entry has
		 * ''is_automatic'' set.
		 *
		 * @param request inbound RPC from the controller
		 * @param check_name global check name, used when ''check_id'' is zero
		 * @param check_id ''monitor_check.id'', or zero for the global rows
		 * @param data offered resolution rows
		 */
		public void save(
			OLLMrpc.Request request,
			string check_name,
			int check_id,
			GLib.Object? data
		) {
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (check_id < 0 || (check_id < 1 && check_name == "")) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("check name is required")
				});
				return;
			}
			if (!(data is Gee.ArrayList)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("resolutions are required")
				});
				return;
			}
			if (check_id > 0) {
				var checks = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
				Argus.Shared.SQT.MonitorCheck.query(this.app.db).select(@"
					WHERE
						id = $(check_id) AND deleted_dt = 0
					", checks);
				if (checks.size == 0) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INVALID_PARAMS("The machine check list has changed or contains invalid choices.")
					});
					return;
				}
			}
			var pending = new Gee.HashMap<string, Argus.Shared.SQT.MonitorResolution>();
			var seen = new Gee.HashSet<string>();
			var autos = 0;
			foreach (var item in (Gee.ArrayList<GLib.Object>) data) {
				var row = item as Argus.Shared.SQT.MonitorResolution;
				if (row == null || row.script_id < 1) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INVALID_PARAMS("The script list has changed or contains invalid choices.")
					});
					return;
				}
				var key = row.script_id.to_string();
				if (seen.contains(key)) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INVALID_PARAMS("The script list has changed or contains invalid choices.")
					});
					return;
				}
				seen.add(key);
				if (row.is_automatic) {
					autos++;
				}
				pending.set(key, row);
			}
			if (autos > 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Only one resolution can run automatically.")
				});
				return;
			}
			if (pending.size > 0) {
				var parts = new string[pending.size];
				var i = 0;
				foreach (var key in pending.keys) {
					parts[i] = key;
					i++;
				}
				var scripts = new Gee.ArrayList<Argus.Shared.SQT.Script>();
				Argus.Shared.SQT.Script.query(this.app.db).select(@"
					WHERE
						id IN ($(string.joinv(",", parts))) AND deleted_dt = 0
					", scripts);
				if (scripts.size != pending.size) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INVALID_PARAMS("The script list has changed or contains invalid choices.")
					});
					return;
				}
			}
			var live_rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
			var query = Argus.Shared.SQT.MonitorResolution.query(this.app.db);
			var stmt = query.selectPrepare("""
				SELECT
					monitor_resolution.id,
					monitor_resolution.check_id,
					monitor_resolution.check_name,
					monitor_resolution.script_id,
					monitor_resolution.is_automatic,
					monitor_resolution.added_dt,
					monitor_resolution.updated_dt,
					monitor_resolution.deleted_dt
				FROM
					monitor_resolution
				WHERE
					monitor_resolution.deleted_dt = 0 AND
					(($check_id > 0 AND
						monitor_resolution.check_id = $check_id AND
						monitor_resolution.check_name = '') OR
					($check_id = 0 AND
						monitor_resolution.check_id = 0 AND
						monitor_resolution.check_name = $check_name))
				""");
			stmt.bind_int(stmt.bind_parameter_index("$check_id"), check_id);
			stmt.bind_text(stmt.bind_parameter_index("$check_name"), check_name);
			query.selectExecute(stmt, live_rows);
			var now = (int) new GLib.DateTime.now_utc().to_unix();
			var changed = false;
			foreach (var existing in live_rows) {
				if (pending.has_key(existing.script_id.to_string())) {
					continue;
				}
				existing.is_automatic = false;
				existing.deleted_dt = now;
				existing.updated_dt = now;
				query.updateById(existing);
				changed = true;
			}
			foreach (var existing in live_rows) {
				var key = existing.script_id.to_string();
				if (!pending.has_key(key)) {
					continue;
				}
				if (!existing.is_automatic || pending.get(key).is_automatic) {
					continue;
				}
				existing.is_automatic = false;
				existing.updated_dt = now;
				query.updateById(existing);
				changed = true;
			}
			foreach (var existing in live_rows) {
				var key = existing.script_id.to_string();
				if (!pending.has_key(key)) {
					continue;
				}
				var wanted = pending.get(key);
				pending.unset(key);
				if (existing.is_automatic == wanted.is_automatic) {
					continue;
				}
				existing.is_automatic = wanted.is_automatic;
				existing.updated_dt = now;
				query.updateById(existing);
				changed = true;
			}
			var stored_name = check_name;
			if (check_id > 0) {
				stored_name = "";
			}
			foreach (var row in pending.values) {
				query.insert(new Argus.Shared.SQT.MonitorResolution() {
					check_id = check_id,
					check_name = stored_name,
					script_id = row.script_id,
					is_automatic = row.is_automatic,
					added_dt = now,
					updated_dt = now
				});
				changed = true;
			}
			if (changed) {
				this.app.db.backupDB();
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}
	}
}
