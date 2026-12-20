/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Server.SQV
{
	/**
	 * Controller list of checks and their saved global settings.
	 *
	 * Extends the {@link Argus.Shared.SQV.MonitorSummary} reply row.
	 */
	public class MonitorSummary : Argus.Shared.SQV.MonitorSummary
	{
		private Application app;

		/**
		 * Create the handler for the server database.
		 *
		 * @param app running server
		 */
		public MonitorSummary.for_rpc(Application app)
		{
			this.app = app;
		}

		/**
		 * Register the reply types and the controller list call.
		 */
		public static new void rpc_register()
		{
			Argus.Shared.SQV.MonitorSummary.rpc_register();
			OLLMrpc.Request.add_class(
				"MonitorSummary", typeof(MonitorSummary),
				"list", "",
				"assets", "s"
			);
		}

		/**
		 * List available checks, overlaid with defaults by name.
		 *
		 * @param request inbound RPC from a controller
		 */
		public void list(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQV.MonitorSummary>();
			new SQ.Query<Argus.Shared.SQV.MonitorSummary>(this.app.db, "monitor_check").selectQuery(@"
				SELECT
					monitor_check.check_name,
					COUNT(DISTINCT monitor_check.agent_id) AS machine_count,
					SUM(CASE WHEN monitor_service.enabled = -1 THEN 0 ELSE COALESCE((
						SELECT
							monitor_service.enabled
						FROM
							monitor_service
						WHERE
							monitor_service.check_id = 0 AND
							monitor_service.agent_group_id = 0 AND
							monitor_service.check_name = monitor_check.check_name AND
							monitor_service.deleted_dt = 0
					), 0) END) AS enabled_count
				FROM
					monitor_check
				JOIN
					agent ON agent.id = monitor_check.agent_id
				LEFT JOIN
					monitor_service ON monitor_service.check_id = monitor_check.id AND
						monitor_service.deleted_dt = 0
				WHERE
					monitor_check.deleted_dt = 0
				GROUP BY
					monitor_check.check_name
				ORDER BY
					monitor_check.check_name
				", rows);
			var settings = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			Argus.Shared.SQT.MonitorService.query(this.app.db).select(
				"WHERE check_id = 0 AND agent_group_id = 0 AND deleted_dt = 0", settings);
			var by_name = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
			foreach (var row in settings) {
				by_name.set(row.check_name, row);
			}
			foreach (var row in rows) {
				if (by_name.has_key(row.check_name)) {
					row.settings = by_name.get(row.check_name);
					row.service_description = row.settings.service_description;
				}
			}
			var response = new OLLMrpc.Response() { msg = "ok" };
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}

		/**
		 * List machines that offer one check, with their enabled choices.
		 *
		 * @param request inbound RPC from a controller
		 * @param check_name exact check name
		 */
		public void assets(OLLMrpc.Request request, string check_name)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();
			var query = new SQ.Query<Argus.Shared.SQV.MonitorAsset>(this.app.db, "monitor_check");
			var stmt = query.selectPrepare("""
				SELECT
					monitor_check.id AS check_id,
					COALESCE(NULLIF(agent.hostname, ''), NULLIF(agent.requester, ''),
						CAST(agent.id AS TEXT)) AS machine,
					monitor_check.agent_id AS agent_id,
					COALESCE(system_info.computer_name, '') AS view_computer_name,
					agent.parent_id AS view_parent_id,
					CASE
						WHEN parent_agent.id IS NULL THEN ''
						WHEN parent_system_info.computer_name != '' THEN parent_system_info.computer_name
						WHEN parent_agent.hostname != '' THEN parent_agent.hostname
						WHEN parent_agent.requester != '' THEN parent_agent.requester
						ELSE CAST(parent_agent.id AS TEXT)
					END AS view_host,
					agent.hostname AS view_hostname,
					agent.requester AS view_requester,
					CASE WHEN monitor_service.enabled = -1 THEN -1 ELSE 0 END AS enabled,
					CASE
						WHEN monitor_service.id IS NULL THEN 0
						WHEN monitor_service.service_description = '' AND
							monitor_service.check_interval_sec = 300 AND
							monitor_service.timeout_sec = 10 AND
							monitor_service.retry_interval_sec = 60 AND
							monitor_service.max_check_attempts = 3 THEN 0
						ELSE 1
					END AS overriding,
					COALESCE(monitor_service.service_description, '') AS override_description,
					COALESCE(monitor_service.check_interval_sec, 0) AS override_interval,
					COALESCE(monitor_service.timeout_sec, 0) AS override_timeout,
					COALESCE(monitor_service.retry_interval_sec, 0) AS override_retry,
					COALESCE(monitor_service.max_check_attempts, 0) AS override_attempts
				FROM
					monitor_check
				JOIN
					agent ON agent.id = monitor_check.agent_id
				LEFT JOIN
					system_info ON system_info.agent_id = agent.id AND
						system_info.deleted_dt = 0
				LEFT JOIN
					agent AS parent_agent ON parent_agent.id = agent.parent_id
				LEFT JOIN
					system_info AS parent_system_info ON
						parent_system_info.agent_id = parent_agent.id AND
						parent_system_info.deleted_dt = 0
				LEFT JOIN
					monitor_service ON monitor_service.check_id = monitor_check.id AND
						monitor_service.deleted_dt = 0
				WHERE
					monitor_check.check_name = $name AND monitor_check.deleted_dt = 0
				ORDER BY
					view_hostname COLLATE NOCASE,
					view_computer_name COLLATE NOCASE,
					check_id
				""");
			stmt.bind_text(stmt.bind_parameter_index("$name"), check_name);
			query.selectExecute(stmt, rows);
			var heard = new OLLMrpc.Daemon() {
				version = request.connection.cert_fingerprint == "" ?
					Argus.VERSION : Argus.Shared.Agent.user(request).version
			};
			foreach (var row in rows) {
				row.peer = heard;
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", rows)
			});
		}
	}
}
