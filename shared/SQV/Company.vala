/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Shared.SQV
{
	/**
	 * One platform name and how many dashboard assets use it.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.CompanyPlatform.rpc_register();
	 * }}}
	 */
	public class CompanyPlatform : GLib.Object, OLLMrpc.Bin.Serializable
	{
		public string name { get; set; default = ""; }
		public int count { get; set; default = 0; }

		/**
		 * Register the wire name ''Argus.CompanyPlatform''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register(
				"Argus.CompanyPlatform", typeof(CompanyPlatform));
		}
	}

	/**
	 * Counts and nested rows for one company.
	 *
	 * {@link platforms} is the OS name and machine count.
	 * {@link updates}, {@link critical}, and {@link warnings}
	 * are the slices that change more often.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.CompanyDetail.rpc_register();
	 * }}}
	 */
	public class CompanyDetail : GLib.Object, OLLMrpc.Bin.Serializable
	{
		public int assets { get; set; default = 0; }
		public int updates { get; set; default = 0; }
		public int critical_count { get; set; default = 0; }
		public int warning_count { get; set; default = 0; }
		public bool bulk_on { get; set; default = false; }
		public bool auto_accept { get; set; default = false; }
		public int waiting { get; set; default = 0; }
		public Gee.ArrayList<CompanyPlatform> platforms {
			get; set; default = new Gee.ArrayList<CompanyPlatform>();
		}
		public Gee.ArrayList<Argus.Shared.SQT.MonitorState> critical {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
		}
		public Gee.ArrayList<Argus.Shared.SQT.MonitorState> warnings {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
		}

		/**
		 * Register the wire name ''Argus.CompanyDetail''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register(
				"Argus.CompanyDetail", typeof(CompanyDetail));
		}
	}

	/**
	 * Company reads for the dashboard.
	 *
	 * Not a table. {@link fill} is the first fill.
	 * {@link fill_assets}, {@link fill_updates}, and {@link fill_issues}
	 * are the later partial fills. RPC handlers are {@link load},
	 * {@link assets}, {@link updates}, and {@link issues}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.Company.rpc_register();
	 * Argus.Shared.SQV.Company.init_db(db);
	 * OLLMrpc.Request.register("Company",
	 *     new Argus.Server.SQV.Company.for_rpc(app));
	 * }}}
	 */
	public class Company : GLib.Object
	{
		private static SQ.Database db;

		/**
		 * Store the database {@link fill} reads.
		 *
		 * @param db Argus database
		 */
		public static void init_db(SQ.Database db)
		{
			Company.db = db;
		}

		/**
		 * Register {@link CompanyDetail} and the company reads.
		 */
		public static void rpc_register()
		{
			CompanyPlatform.rpc_register();
			CompanyDetail.rpc_register();
			OLLMrpc.Request.add_class(
				"Company", typeof(Company),
				"load", "",
				"assets", "",
				"updates", "",
				"issues", ""
			);
		}

		/**
		 * First fill of every dashboard slice for this company.
		 *
		 * Demo Mode and {@link load} call this.
		 *
		 * @return the joined slices
		 */
		public CompanyDetail fill()
		{
			var detail = this.fill_assets();
			detail.updates = this.fill_updates();
			var issues = this.fill_issues();
			detail.critical_count = issues.critical_count;
			detail.warning_count = issues.warning_count;
			detail.critical = issues.critical;
			detail.warnings = issues.warnings;
			var pending = new Gee.ArrayList<Argus.Shared.AgentPending>();
			Argus.Shared.AgentPending.query(Company.db).select("", pending);
			detail.waiting = pending.size;
			return detail;
		}

		/**
		 * Asset count and platform rows for this company.
		 *
		 * {@link CompanyPlatform.name} is the OS.
		 * {@link CompanyPlatform.count} is how many machines use it.
		 *
		 * Demo Mode and {@link assets} call this after the first fill.
		 *
		 * @return assets and platforms
		 */
		public CompanyDetail fill_assets()
		{
			var detail = new CompanyDetail();
			var agents = new Gee.ArrayList<Argus.Shared.Agent>();
			Argus.Shared.Agent.query(Company.db).select(
				"WHERE id IN (SELECT id FROM agent)", agents);
			foreach (var row in agents) {
				if (row.status != 1 || row.is_controller) {
					continue;
				}
				detail.assets++;
			}
			var systems = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
			var query = Argus.Shared.OSQuery.SystemInfo.query(Company.db);
			var columns = string.joinv(", ", query.getColsExcept(null, "system_info."));
			query.selectQuery(@"
				SELECT
					$(columns),
					os_version.platform as platform
				FROM
					system_info
				LEFT JOIN
					os_version
				ON
					os_version.agent_id = system_info.agent_id
					AND os_version.deleted_dt = 0
					AND os_version.agent_id IN (SELECT id FROM agent)
				WHERE
					system_info.agent_id IN (SELECT id FROM agent)
				", systems);
			var names = new Gee.ArrayList<string>();
			var counts = new Gee.HashMap<string, int>();
			foreach (var row in systems) {
				if (row.platform == "") {
					continue;
				}
				var shown = row.platform.substring(0, 1).up() + row.platform.substring(1);
				if (!counts.has_key(shown)) {
					names.add(shown);
					counts.set(shown, 0);
				}
				counts.set(shown, counts.get(shown) + 1);
			}
			foreach (var shown in names) {
				detail.platforms.add(new CompanyPlatform() {
					name = shown,
					count = counts.get(shown)
				});
			}
			return detail;
		}

		/**
		 * How many machines have updates waiting.
		 *
		 * Demo Mode and {@link updates} call this after the first fill.
		 *
		 * @return the updates count
		 */
		public int fill_updates()
		{
			var count = 0;
			var systems = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
			var query = Argus.Shared.OSQuery.SystemInfo.query(Company.db);
			var columns = string.joinv(", ", query.getColsExcept(null, "system_info."));
			query.selectQuery(@"
				SELECT
					$(columns),
					CASE
						WHEN os_version.id IS NULL OR os_version.pkgs_updated = 0 THEN -1
						WHEN EXISTS (
							SELECT 1
							FROM package_updates
							WHERE package_updates.agent_id = system_info.agent_id
						) THEN 0
						ELSE 1
					END as pkgs_status
				FROM
					system_info
				LEFT JOIN
					os_version
				ON
					os_version.agent_id = system_info.agent_id
					AND os_version.deleted_dt = 0
					AND os_version.agent_id IN (SELECT id FROM agent)
				WHERE
					system_info.agent_id IN (SELECT id FROM agent)
				", systems);
			foreach (var row in systems) {
				if (row.pkgs_status != 0) {
					continue;
				}
				count++;
			}
			return count;
		}

		/**
		 * Critical and warning rows for this company.
		 *
		 * Demo Mode and {@link issues} call this after the first fill.
		 *
		 * @return issue counts and nested rows
		 */
		public CompanyDetail fill_issues()
		{
			var detail = new CompanyDetail();
			var states = (1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN);
			var state_where = @"monitor_state.current_state >= $((int) Argus.Shared.Monitoring.CheckStatus.OK) AND
				($(states) = 0 OR
					($(states) & (1 << monitor_state.current_state)) != 0)";
			var issues = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			Argus.Shared.SQT.MonitorState.query(Company.db).selectQuery(@"
				SELECT
					monitor_state.id,
					monitor_state.agent_id,
					monitor_state.service_id,
					monitor_check.id AS check_id,
					COALESCE(NULLIF(agent.hostname, ''), NULLIF(agent.requester, ''),
						CAST(agent.id AS TEXT)) AS view_machine,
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
					monitor_service.check_name AS view_check_name,
					monitor_service.service_description AS view_service_description,
					COALESCE(monitor_service.check_interval_sec, 300) AS view_interval,
					COALESCE(monitor_service.timeout_sec, 10) AS view_timeout,
					COALESCE(monitor_service.retry_interval_sec, 60) AS view_retry,
					COALESCE(monitor_service.max_check_attempts, 3) AS view_attempts,
					CASE
						WHEN monitor_service.enabled = 1 THEN 1
						ELSE 0
					END AS view_global_enabled,
					CASE
						WHEN override.id IS NOT NULL AND override.enabled = -1 THEN 1
						ELSE 0
					END AS view_forced_off,
					CASE
						WHEN monitor_service.enabled = 1 AND
							(override.id IS NULL OR override.enabled != -1) THEN 1
						ELSE 0
					END AS view_enabled,
					CASE
						WHEN override.id IS NULL THEN 0
						WHEN override.service_description = '' AND
							override.check_interval_sec = 300 AND
							override.timeout_sec = 10 AND
							override.retry_interval_sec = 60 AND
							override.max_check_attempts = 3 THEN 0
						ELSE 1
					END AS view_overriding,
					COALESCE(override.service_description, '') AS view_override_description,
					COALESCE(override.check_interval_sec, 0) AS view_override_interval,
					COALESCE(override.timeout_sec, 0) AS view_override_timeout,
					COALESCE(override.retry_interval_sec, 0) AS view_override_retry,
					COALESCE(override.max_check_attempts, 0) AS view_override_attempts,
					monitor_state.current_state,
					monitor_state.hard_state,
					monitor_state.issue_since_ts,
					monitor_state.last_state_change_ts,
					monitor_state.last_hard_change_ts,
					monitor_state.received_ts,
					monitor_state.plugin_output,
					COALESCE(monitor_state.task_id, 0) AS task_id,
					CASE
						WHEN task_target.started > 0 THEN task_target.started
						ELSE COALESCE(task.scheduled, 0)
					END AS view_resolution_runtime,
					CASE
						WHEN monitor_state.current_state = 0 AND
							COALESCE(monitor_state.task_id, 0) > 0 THEN 1
						ELSE 0
					END AS view_clean_last_check
				FROM
					monitor_state
				JOIN
					agent ON agent.id = monitor_state.agent_id
				LEFT JOIN
					system_info ON system_info.agent_id = agent.id AND
						system_info.deleted_dt = 0
				LEFT JOIN
					agent AS parent_agent ON parent_agent.id = agent.parent_id
				LEFT JOIN
					system_info AS parent_system_info ON
						parent_system_info.agent_id = parent_agent.id AND
						parent_system_info.deleted_dt = 0
				JOIN
					monitor_service ON monitor_service.id = monitor_state.service_id
				JOIN
					monitor_check ON monitor_check.agent_id = monitor_state.agent_id AND
						monitor_check.check_name = monitor_service.check_name
				LEFT JOIN
					monitor_service AS override ON override.check_id = monitor_check.id AND
						override.deleted_dt = 0
				LEFT JOIN
					task ON task.id = monitor_state.task_id
				LEFT JOIN
					task_target ON task_target.task_id = task.id AND
						task_target.agent_id = monitor_state.agent_id
				WHERE
					$(state_where) AND
					monitor_state.deleted_dt = 0 AND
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
					view_hostname COLLATE NOCASE,
					view_computer_name COLLATE NOCASE,
					monitor_service.check_name
				", issues);
			var heard = new OLLMrpc.Daemon() {
				version = Argus.VERSION
			};
			foreach (var row in issues) {
				row.peer = heard;
				if (row.current_state == (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) {
					detail.critical.add(row);
					continue;
				}
				if (row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.WARNING &&
					row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN) {
					continue;
				}
				detail.warnings.add(row);
			}
			detail.critical_count = detail.critical.size;
			detail.warning_count = detail.warnings.size;
			return detail;
		}

		/**
		 * Company dashboard slices.
		 *
		 * A controller calls this. A caller that is not a
		 * controller is refused.
		 *
		 * @param request inbound RPC from a controller
		 */
		public virtual void load(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.fill();
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}

		/**
		 * Asset count and platform rows.
		 *
		 * A controller calls this. A caller that is not a
		 * controller is refused.
		 *
		 * @param request inbound RPC from a controller
		 */
		public virtual void assets(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.fill_assets();
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}

		/**
		 * Updates-waiting count.
		 *
		 * A controller calls this. A caller that is not a
		 * controller is refused.
		 *
		 * @param request inbound RPC from a controller
		 */
		public virtual void updates(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("i", this.fill_updates())
			});
		}

		/**
		 * Critical and warning rows.
		 *
		 * A controller calls this. A caller that is not a
		 * controller is refused.
		 *
		 * @param request inbound RPC from a controller
		 */
		public virtual void issues(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.fill_issues();
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
	}
}
