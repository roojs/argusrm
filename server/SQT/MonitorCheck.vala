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
		 * Register audit sync, schedule, reporting, and issue listing.
		 */
		public static void rpc_register()
		{
			Argus.Shared.SQT.MonitorState.rpc_register();
			OLLMrpc.Request.add_class(
				"MonitorCheck", typeof(MonitorCheck),
				"sync", "S",
				"schedule", "x",
				"report", "o",
				"issues", ""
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
		 * An empty schedule leaves {@link OLLMrpc.Response.retval}
		 * unset. Packing an empty list aborts inside ''g_value_init''.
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
			var response = new OLLMrpc.Response() {
				msg = "ok",
				args = OLLMrpc.args("x", cutoff)
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}

		/**
		 * Store the latest result for an enabled check on this agent.
		 *
		 * @param request inbound RPC from a registered agent
		 * @param data result snapshot from the agent
		 */
		public void report(OLLMrpc.Request request, GLib.Object? data)
		{
			var agent = Argus.Shared.Agent.user(request);
			if (agent.status != 1 || agent.is_controller) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("registered agent only")
				});
				return;
			}
			var report = data as Argus.Shared.SQT.MonitorState;
			if (report == null || report.current_state < 0 || report.current_state > 3 ||
					report.hard_state < -1 || report.hard_state > 3 || report.last_report_seq < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Invalid monitoring result")
				});
				return;
			}

			var reply = new OLLMrpc.Response() {
				msg = "ok"
			};
			var checks = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.app.db).select(@"
				WHERE
					id = $(report.check_id) AND agent_id = $(agent.id) AND deleted_dt = 0
				", checks);
			if (checks.size == 0) {
				request.reply(reply);
				return;
			}

			var names = new Gee.HashMap<string, string>();
			names.set("name", checks.get(0).check_name);
			var global_default = "check_id = 0 AND agent_group_id = 0 AND check_name = $name AND enabled = 1";
			var services = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			Argus.Shared.SQT.MonitorService.query(this.app.db).selectWhere(@"
				WHERE
					deleted_dt = 0 AND (
						($(global_default)) OR
						(check_id = $(report.check_id) AND enabled = -1)
					)
				ORDER BY
					check_id DESC
				LIMIT
					1
				", new Gee.HashMap<string, int>(), names, services);
			if (services.size == 0 || services.get(0).enabled == -1) {
				request.reply(reply);
				return;
			}

			var service_id = services.get(0).id;
			var query = Argus.Shared.SQT.MonitorState.query(this.app.db);
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			query.select(@"
				WHERE
					agent_id = $(agent.id) AND service_id = $(service_id)
				", rows);
			var now = GLib.get_real_time() / GLib.TimeSpan.SECOND;
			if (rows.size == 0) {
				rows.add(new Argus.Shared.SQT.MonitorState() {
					agent_id = agent.id,
					service_id = service_id,
					added_dt = (int) now
				});
			}
			var row = rows.get(0);
			if (row.last_report_seq == report.last_report_seq) {
				request.reply(reply);
				return;
			}
			if (report.current_state == 0) {
				row.issue_since_ts = 0;
			}
			if (report.current_state > 0 && row.issue_since_ts == 0) {
				row.issue_since_ts = row.current_state > 0 && row.view_issue_since_ts > 0 ?
					row.view_issue_since_ts : report.observed_ts;
			}
			if (row.current_state != report.current_state) {
				row.last_state_change_ts = report.observed_ts;
			}
			if (report.hard_state >= 0 && row.hard_state != report.hard_state) {
				row.hard_state = report.hard_state;
				row.last_hard_change_ts = report.observed_ts;
			}
			row.copy_from(report, {
				"id", "check-id", "agent-id", "service-id", "received-ts", "last-state-change-ts",
				"hard-state", "last-hard-change-ts", "issue-since-ts", "added-dt", "updated-dt", "deleted-dt",
				"view-machine", "view-check-name", "view-service-description"
			});
			row.received_ts = now;
			if (row.id != 0) {
				row.updated_dt = (int) now;
				query.updateById(row);
				request.reply(reply);
				return;
			}
			query.insert(row);
			request.reply(reply);
		}

		/**
		 * List current non-OK results for checks that are still enabled.
		 *
		 * @param request inbound RPC from a controller
		 */
		public void issues(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			Argus.Shared.SQT.MonitorState.query(this.app.db).selectQuery(@"
				SELECT
					monitor_state.id,
					monitor_state.agent_id,
					monitor_state.service_id,
					monitor_check.id AS check_id,
					COALESCE(NULLIF(agent.hostname, ''), NULLIF(agent.requester, ''),
						CAST(agent.id AS TEXT)) AS view_machine,
					monitor_service.check_name AS view_check_name,
					monitor_service.service_description AS view_service_description,
					monitor_state.current_state,
					monitor_state.hard_state,
					monitor_state.issue_since_ts,
					monitor_state.last_state_change_ts,
					monitor_state.last_hard_change_ts,
					monitor_state.received_ts,
					monitor_state.plugin_output
				FROM
					monitor_state
				JOIN
					agent ON agent.id = monitor_state.agent_id
				JOIN
					monitor_service ON monitor_service.id = monitor_state.service_id
				JOIN
					monitor_check ON monitor_check.agent_id = monitor_state.agent_id AND
						monitor_check.check_name = monitor_service.check_name
				WHERE
					monitor_state.current_state > 0 AND monitor_state.deleted_dt = 0 AND
					agent.status = 1 AND monitor_check.deleted_dt = 0 AND
					monitor_service.check_id = 0 AND monitor_service.agent_group_id = 0 AND
					monitor_service.enabled = 1 AND monitor_service.deleted_dt = 0 AND
					monitor_check.id NOT IN (
						SELECT
							check_id
						FROM
							monitor_service
						WHERE
							enabled = -1 AND deleted_dt = 0
					)
				ORDER BY
					view_machine COLLATE NOCASE, monitor_service.check_name
				", rows);
			var response = new OLLMrpc.Response() { msg = "ok" };
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}
	}
}
