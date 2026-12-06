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
		 * Register the audit sync and schedule pull.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Request.add_class(
				"MonitorCheck", typeof(MonitorCheck),
				"sync", "S",
				"schedule", "x"
			);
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

		/**
		 * Reply with the effective schedule for the calling machine.
		 *
		 * @param request inbound RPC from a registered agent
		 * @param since last server cutoff, or zero for a full schedule
		 */
		public void schedule(OLLMrpc.Request request, int64 since)
		{
			var agent = Argus.Shared.Agent.user(request);
			if (agent.status != 1 || agent.is_controller) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("registered agent only")
				});
				return;
			}
			var cutoff = new GLib.DateTime.now_utc().to_unix();
			var checks = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.app.db).select(
				"WHERE agent_id = " + agent.id.to_string(), checks);

			var services = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			Argus.Shared.SQT.MonitorService.query(this.app.db).select(@"
				WHERE
					(
						check_id = 0 AND
						agent_group_id = 0 AND
						check_name IN (
							SELECT
								check_name
							FROM
								monitor_check
							WHERE
								agent_id = $(agent.id)
						)
					) OR
					check_id IN (
						SELECT
							id
						FROM
							monitor_check
						WHERE
							agent_id = $(agent.id)
					)
				", services);

			var defaults = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
			var overrides = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
			foreach (var service in services) {
				if (service.check_id == 0) {
					defaults.set(service.check_name, service);
					continue;
				}
				overrides.set(service.check_id.to_string(), service);
			}

			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			foreach (var check in checks) {
				var changed = check.added_dt >= since || check.updated_dt >= since || check.deleted_dt >= since;
				var row = new Argus.Shared.SQT.MonitorService() {
					check_id = check.id,
					check_name = check.check_name
				};
				if (defaults.has_key(check.check_name)) {
					var settings = defaults.get(check.check_name);
					row.copy_from(settings, {
						"id", "check-id", "check-name", "agent-group-id", "service-description",
						"anchor-dow", "anchor-min", "enabled", "added-dt", "updated-dt", "deleted-dt"
					});
					row.enabled = settings.deleted_dt == 0 ? settings.enabled : 0;
					changed = changed || settings.added_dt >= since ||
						settings.updated_dt >= since || settings.deleted_dt >= since;
				}
				var key = check.id.to_string();
				if (overrides.has_key(key)) {
					var machine = overrides.get(key);
					if (machine.deleted_dt == 0 && machine.enabled == -1) {
						row.enabled = 0;
					}
					changed = changed || machine.added_dt >= since ||
						machine.updated_dt >= since || machine.deleted_dt >= since;
				}
				if (check.deleted_dt != 0) {
					row.enabled = 0;
				}
				if ((since == 0 && row.enabled == 0) || (since > 0 && !changed)) {
					continue;
				}
				rows.add(row);
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				args = OLLMrpc.args("x", cutoff),
				retval = OLLMrpc.val("o", rows)
			});
		}
	}
}
