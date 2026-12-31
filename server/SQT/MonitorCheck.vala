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

		private Gee.HashMap<int, OLLMrpc.Transport.Connection> pending {
			get; set; default = new Gee.HashMap<int, OLLMrpc.Transport.Connection>();
		}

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
				"issues", "i",
				"check", "ai",
				"list", "i",
				"enable", "aii"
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
					if (machine.deleted_dt == 0 && (
						machine.service_description != "" ||
						machine.check_interval_sec != 300 ||
						machine.timeout_sec != 10 ||
						machine.retry_interval_sec != 60 ||
						machine.max_check_attempts != 3)) {
						row.service_description = machine.service_description;
						row.check_interval_sec = machine.check_interval_sec;
						row.timeout_sec = machine.timeout_sec;
						row.retry_interval_sec = machine.retry_interval_sec;
						row.max_check_attempts = machine.max_check_attempts;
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
			var ok = (int) Argus.Shared.Monitoring.CheckStatus.OK;
			var unchecked = (int) Argus.Shared.Monitoring.CheckStatus.UNCHECKED;
			var unknown = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN;
			if (report == null || report.current_state < ok || report.current_state > unknown ||
				report.hard_state < unchecked || report.hard_state > unknown || report.last_report_seq < 1) {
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
			if (this.pending.has_key((int) report.check_id)) {
				row.check_id = report.check_id;
				row.view_machine = agent.hostname != "" ? agent.hostname : agent.requester;
				if (row.view_machine == "") {
					row.view_machine = agent.id.to_string();
				}
				var facts = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
				Argus.Shared.SQT.MonitorState.query(this.app.db).selectQuery(@"
					SELECT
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
						agent.requester AS view_requester
					FROM
						agent
					LEFT JOIN
						system_info ON system_info.agent_id = agent.id AND
							system_info.deleted_dt = 0
					LEFT JOIN
						agent AS parent_agent ON parent_agent.id = agent.parent_id
					LEFT JOIN
						system_info AS parent_system_info ON
							parent_system_info.agent_id = parent_agent.id AND
							parent_system_info.deleted_dt = 0
					WHERE
						agent.id = $(agent.id)
					", facts);
				if (facts.size > 0) {
					var src = facts.get(0);
					row.view_computer_name = src.view_computer_name;
					row.view_parent_id = src.view_parent_id;
					row.view_host = src.view_host;
					row.view_hostname = src.view_hostname;
					row.view_requester = src.view_requester;
				}
				row.view_check_name = checks.get(0).check_name;
				row.view_service_description = services.get(0).service_description;
			}
			if (row.last_report_seq == report.last_report_seq) {
				request.reply(reply);
			} else {
				if (report.current_state == ok) {
					row.issue_since_ts = 0;
				}
				if (report.current_state > ok && row.issue_since_ts == 0) {
					row.issue_since_ts = row.current_state > ok && row.view_issue_since_ts > 0 ?
						row.view_issue_since_ts : report.observed_ts;
				}
				if (row.current_state != report.current_state) {
					row.last_state_change_ts = report.observed_ts;
				}
				if (report.hard_state >= ok && row.hard_state != report.hard_state) {
					row.hard_state = report.hard_state;
					row.last_hard_change_ts = report.observed_ts;
				}
				row.copy_from(report, {
					"id", "check-id", "agent-id", "service-id", "received-ts", "last-state-change-ts",
					"hard-state", "last-hard-change-ts", "issue-since-ts", "task-id",
					"added-dt", "updated-dt", "deleted-dt",
					"view-machine", "view-check-name", "view-service-description", "display-status",
					"peer"
				});
				row.received_ts = now;
				this.start_resolution(row, report.check_id, checks.get(0).check_name, agent.id);
				if (row.id != 0) {
					row.updated_dt = (int) now;
					query.updateById(row);
				} else {
					query.insert(row);
				}
				request.reply(reply);
			}
			OLLMrpc.Transport.Connection controller;
			if (this.pending.unset((int) row.check_id, out controller) && controller.running) {
				var heard = new OLLMrpc.Daemon() {
					version = controller.cert_fingerprint == "" ? Argus.VERSION : ""
				};
				if (heard.version == "") {
					var caller = controller.get_data<Argus.Shared.Agent>("argus-user");
					if (caller != null) {
						heard.version = caller.version;
					}
				}
				row.peer = heard;
				controller.write(new OLLMrpc.Notification() {
					method = "controller.monitor_checked",
					args = OLLMrpc.args("o", row)
				});
			}
		}

		/**
		 * Start one automatic resolution when a problem begins.
		 *
		 * Machine rows replace the global set. ''is_automatic'' 0
		 * does not fall through to the global script. No machine
		 * rows use the global automatic script. A stored task
		 * whose run time is at least ''issue_since_ts'' already
		 * covers this problem. OK keeps ''task_id''.
		 *
		 * @param row state row being saved
		 * @param check_id this machine's ''monitor_check.id''
		 * @param check_name global check name
		 * @param agent_id agent that reported
		 */
		private void start_resolution(
			Argus.Shared.SQT.MonitorState row,
			int64 check_id,
			string check_name,
			int64 agent_id
		) {
			if (row.current_state <= (int) Argus.Shared.Monitoring.CheckStatus.OK) {
				return;
			}
			if (row.task_id > 0) {
				var tasks = new Gee.ArrayList<Argus.Shared.SQT.Task>();
				var task_binds = new Gee.HashMap<string, int>();
				task_binds.set("id", (int) row.task_id);
				Argus.Shared.SQT.Task.query(this.app.db).selectWhere(
					"WHERE id = $id", task_binds, null, tasks);
				if (tasks.size > 0) {
					var targets = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
					var target_binds = new Gee.HashMap<string, int>();
					target_binds.set("task_id", (int) row.task_id);
					target_binds.set("agent_id", (int) agent_id);
					Argus.Shared.SQT.TaskTarget.query(this.app.db).selectWhere(
						"WHERE task_id = $task_id AND agent_id = $agent_id",
						target_binds, null, targets);
					var runtime = tasks.get(0).scheduled;
					if (targets.size > 0 && targets.get(0).started > 0) {
						runtime = targets.get(0).started;
					}
					if (runtime >= row.issue_since_ts) {
						return;
					}
				}
			}
			var machine_rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
			Argus.Shared.SQT.MonitorResolution.query(this.app.db).select(@"
				WHERE
					deleted_dt = 0 AND
					check_id = $(check_id) AND
					check_name = ''
				", machine_rows);
			var script_id = (int64) 0;
			if (machine_rows.size > 0) {
				foreach (var resolution in machine_rows) {
					if (!resolution.is_automatic) {
						continue;
					}
					script_id = resolution.script_id;
					break;
				}
			}
			if (machine_rows.size == 0) {
				var names = new Gee.HashMap<string, string>();
				names.set("name", check_name);
				var global_rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
				Argus.Shared.SQT.MonitorResolution.query(this.app.db).selectWhere("""
					WHERE
						deleted_dt = 0 AND
						check_id = 0 AND
						check_name = $name AND
						is_automatic = 1
					""", new Gee.HashMap<string, int>(), names, global_rows);
				if (global_rows.size > 0) {
					script_id = global_rows.get(0).script_id;
				}
			}
			if (script_id < 1) {
				return;
			}
			var started = new Argus.Server.SQT.Script.for_rpc(this.app).run(
				script_id, agent_id, check_name);
			if (started > 0) {
				row.task_id = started;
			}
		}

		/**
		 * List current results for checks that are still enabled.
		 *
		 * @param request inbound RPC from a controller
		 * @param states bits of ''1 << current_state''. ''0'' returns every current state
		 */
		public void issues(OLLMrpc.Request request, int states)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var state_where = @"monitor_state.current_state >= $((int) Argus.Shared.Monitoring.CheckStatus.OK) AND
				($(states) = 0 OR
					($(states) & (1 << monitor_state.current_state)) != 0)";
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			Argus.Shared.SQT.MonitorState.query(this.app.db).selectQuery(@"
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
				", rows);
			var heard = new OLLMrpc.Daemon() {
				version = request.connection.cert_fingerprint == "" ?
					Argus.VERSION : Argus.Shared.Agent.user(request).version
			};
			foreach (var row in rows) {
				row.peer = heard;
			}
			var response = new OLLMrpc.Response() { msg = "ok" };
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}

		/**
		 * Ask connected agents to run the selected checks.
		 *
		 * @param request inbound RPC from a controller
		 * @param ids check IDs from the Active Issues selection
		 */
		public void check(OLLMrpc.Request request, int[] ids)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var reply = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (ids.length == 0) {
				request.reply(reply);
				return;
			}

			var parts = new string[ids.length];
			for (var i = 0; i < ids.length; i++) {
				parts[i] = ids[i].to_string();
			}
			var found = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.app.db).select(@"
				WHERE
					id IN ($(string.joinv(",", parts))) AND deleted_dt = 0
				", found);

			var accepted = new Gee.ArrayList<int>();
			foreach (var check in found) {
				var id = (int) check.id;
				var target = this.app.ssl_listen.by_id.get((int) check.agent_id);
				if (target == null || !target.running) {
					continue;
				}
				target.write(new OLLMrpc.Notification() {
					method = "agent.monitor_check",
					args = OLLMrpc.args("i", id)
				});
				if (!target.running) {
					continue;
				}
				this.pending.set(id, request.connection);
				accepted.add(id);
			}
			if (accepted.size != 0) {
				reply.retval = OLLMrpc.val("ai", accepted.to_array(), accepted.size);
			}
			request.reply(reply);
		}

		/**
		 * List every current check on one agent, with its latest result.
		 *
		 * Includes OK, unchecked, and disabled checks. A missing result
		 * leaves the status unchecked.
		 *
		 * @param request inbound RPC from a controller
		 * @param agent_id agent whose checks are listed
		 */
		public void list(OLLMrpc.Request request, int agent_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (agent_id < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("agent id is required")
				});
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			Argus.Shared.SQT.MonitorState.query(this.app.db).selectQuery(@"
				SELECT
					COALESCE(monitor_state.id, 0) AS id,
					monitor_check.id AS check_id,
					monitor_check.agent_id AS agent_id,
					COALESCE(monitor_state.service_id, 0) AS service_id,
					COALESCE(monitor_state.current_state, -1) AS current_state,
					COALESCE(monitor_state.issue_since_ts, 0) AS issue_since_ts,
					COALESCE(monitor_state.last_state_change_ts, 0) AS last_state_change_ts,
					COALESCE(monitor_state.last_hard_change_ts, 0) AS last_hard_change_ts,
					COALESCE(monitor_state.received_ts, 0) AS received_ts,
					COALESCE(monitor_state.plugin_output, '') AS plugin_output,
					monitor_check.check_name AS view_check_name,
					COALESCE(NULLIF(agent.hostname, ''), NULLIF(agent.requester, ''),
						CAST(monitor_check.agent_id AS TEXT)) AS view_machine,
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
					COALESCE(global_service.service_description, '') AS view_service_description,
					COALESCE(global_service.check_interval_sec, 300) AS view_interval,
					COALESCE(global_service.timeout_sec, 10) AS view_timeout,
					COALESCE(global_service.retry_interval_sec, 60) AS view_retry,
					COALESCE(global_service.max_check_attempts, 3) AS view_attempts,
					CASE
						WHEN global_service.id IS NOT NULL AND global_service.enabled = 1 THEN 1
						ELSE 0
					END AS view_global_enabled,
					CASE
						WHEN override.id IS NOT NULL AND override.enabled = -1 THEN 1
						ELSE 0
					END AS view_forced_off,
					CASE
						WHEN global_service.id IS NOT NULL AND global_service.enabled = 1 AND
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
					COALESCE(monitor_state.task_id, 0) AS task_id,
					CASE
						WHEN task_target.started > 0 THEN task_target.started
						ELSE COALESCE(task.scheduled, 0)
					END AS view_resolution_runtime,
					CASE
						WHEN COALESCE(monitor_state.current_state, -1) = 0 AND
							COALESCE(monitor_state.task_id, 0) > 0 THEN 1
						ELSE 0
					END AS view_clean_last_check
				FROM
					monitor_check
				LEFT JOIN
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
					monitor_service AS global_service ON global_service.check_id = 0 AND
						global_service.agent_group_id = 0 AND
						global_service.check_name = monitor_check.check_name AND
						global_service.deleted_dt = 0
				LEFT JOIN
					monitor_service AS override ON override.check_id = monitor_check.id AND
						override.deleted_dt = 0
				LEFT JOIN
					monitor_state ON monitor_state.agent_id = monitor_check.agent_id AND
						monitor_state.service_id = global_service.id AND
						monitor_state.deleted_dt = 0
				LEFT JOIN
					task ON task.id = monitor_state.task_id
				LEFT JOIN
					task_target ON task_target.task_id = task.id AND
						task_target.agent_id = monitor_state.agent_id
				WHERE
					monitor_check.agent_id = $(agent_id) AND monitor_check.deleted_dt = 0
				ORDER BY
					monitor_check.check_name COLLATE NOCASE
				", rows);
			var heard = new OLLMrpc.Daemon() {
				version = request.connection.cert_fingerprint == "" ?
					Argus.VERSION : Argus.Shared.Agent.user(request).version
			};
			foreach (var row in rows) {
				row.peer = heard;
			}
			var response = new OLLMrpc.Response() { msg = "ok" };
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}

		/**
		 * Save the same enablement for each listed check.
		 *
		 * Zero deletes that agent's disable. Minus one stores a disable.
		 * Global defaults are left as they are. A stale id writes nothing.
		 * Override rows are loaded once and hashed by check id.
		 *
		 * @param request inbound RPC from a controller
		 * @param ids monitor_check ids
		 * @param enabled 0 to follow the global setting, or -1 to disable
		 */
		public void enable(OLLMrpc.Request request, int[] ids, int enabled)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (enabled != 0 && enabled != -1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Invalid monitor enabled settings.")
				});
				return;
			}
			var reply = new OLLMrpc.Response() { msg = "ok" };
			if (ids.length == 0) {
				request.reply(reply);
				return;
			}
			var parts = new string[ids.length];
			for (var i = 0; i < ids.length; i++) {
				parts[i] = ids[i].to_string();
			}
			var id_list = string.joinv(",", parts);
			var found = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.app.db).select(@"
				WHERE
					id IN ($(id_list)) AND deleted_dt = 0
				", found);
			if (found.size != ids.length) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("The agent check list has changed or contains invalid choices.")
				});
				return;
			}
			var services = Argus.Shared.SQT.MonitorService.query(this.app.db);
			var saved = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			services.select(@"
				WHERE
					check_id IN ($(id_list))
				", saved);
			var overrides = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
			foreach (var row in saved) {
				overrides.set(row.check_id.to_string(), row);
			}
			var now = (int) new GLib.DateTime.now_utc().to_unix();
			var checks = Argus.Shared.SQT.MonitorCheck.query(this.app.db);
			var changed_agents = new Gee.HashSet<int>();
			foreach (var check in found) {
				var key = check.id.to_string();
				if (enabled == 0) {
					if (!overrides.has_key(key)) {
						continue;
					}
					services.deleteId(overrides.get(key).id);
					check.updated_dt = now;
					checks.updateById(check);
					changed_agents.add((int) check.agent_id);
					continue;
				}
				if (!overrides.has_key(key)) {
					services.insert(new Argus.Shared.SQT.MonitorService() {
						check_id = check.id,
						enabled = -1,
						added_dt = now
					});
					check.updated_dt = now;
					checks.updateById(check);
					changed_agents.add((int) check.agent_id);
					continue;
				}
				var row = overrides.get(key);
				if (row.enabled == -1 && row.deleted_dt == 0) {
					continue;
				}
				row.enabled = -1;
				row.deleted_dt = 0;
				row.updated_dt = now;
				services.updateById(row);
				check.updated_dt = now;
				checks.updateById(check);
				changed_agents.add((int) check.agent_id);
			}
			if (changed_agents.size == 0) {
				request.reply(reply);
				return;
			}
			this.app.db.backupDB();
			request.reply(reply);
			foreach (var connection in this.app.ssl_listen.by_id.values.to_array()) {
				if (connection.user.is_controller ||
						!changed_agents.contains((int) connection.user.id)) {
					continue;
				}
				connection.write(new OLLMrpc.Notification() {
					method = "agent.monitor_refresh"
				});
			}
		}
	}
}
