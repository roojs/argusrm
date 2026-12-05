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
	 * Save the check names reported by a machine's NRPE audit.
	 *
	 * The server uses the registered agent's identity. Only the
	 * names are stored, not the commands or files.
	 */
	public class MonitorCheck : Argus.Shared.SQT.MonitorCheck
	{
		public Application app { get; private set; }

		public MonitorCheck.for_rpc(Application app)
		{
			Object();
			this.app = app;
		}

		/**
		 * Register ''MonitorCheck.sync'' for the report's string array.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Request.add_class("MonitorCheck", typeof(MonitorCheck), "sync", "S");
		}

		/**
		 * Apply the caller's full audit to ''monitor_check''.
		 *
		 * Existing names keep their IDs. A name missing from the
		 * audit is marked deleted, and a returning name is restored.
		 *
		 * @param request inbound RPC from a registered agent
		 * @param checks all check names found by the audit
		 */
		public void sync(OLLMrpc.Request request, string[] checks)
		{
			var agent = Argus.Shared.Agent.user(request);
			if (agent.status != 1 || agent.is_controller) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("registered agent only")
				});
				return;
			}
			if (GLib.strv_contains(checks, "")) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("check names must not be empty")
				});
				return;
			}
			var names = new Gee.HashSet<string>();
			names.add_all_array(checks);
			var now = new GLib.DateTime.now_utc().to_unix();
			var query = Argus.Shared.SQT.MonitorCheck.query(this.app.db);
			var stored = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			query.select("WHERE agent_id = " + agent.id.to_string(), stored);
			var changed = false;
			foreach (var row in stored) {
				if (!names.remove(row.check_name)) {
					if (row.deleted_dt == 0) {
						row.deleted_dt = (int) now;
						query.updateById(row);
						changed = true;
					}
					continue;
				}
				if (row.deleted_dt == 0) {
					continue;
				}
				row.deleted_dt = 0;
				row.updated_dt = (int) now;
				query.updateById(row);
				changed = true;
			}
			foreach (var name in names) {
				query.insert(new Argus.Shared.SQT.MonitorCheck() {
					agent_id = agent.id,
					check_name = name,
					added_dt = (int) now
				});
				changed = true;
			}
			if (changed) {
				this.app.db.backupDB();
			}
			request.reply(new OLLMrpc.Response() { msg = "ok" });
		}
	}
}
