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
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA
 * 02110-1301  USA
 */

namespace Argus.Controller.Demo
{
	/**
	 * Sample-company call handlers.
	 *
	 * Shared list methods stay unchanged.
	 * These methods read the demo database and return the reply.
	 */
	public class Rows : GLib.Object
	{
		/**
		 * Demo database opened by {@link Setup.prepare}.
		 */
		public SQ.Database database { get; private set; }

		/**
		 * Checks a recheck just accepted. The session reports them.
		 */
		public Gee.ArrayList<Argus.Shared.SQT.MonitorState> rechecked {
			get; private set;
		}

		/**
		 * @param database the demo database
		 */
		public Rows(SQ.Database database)
		{
			this.database = database;
			this.rechecked = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
		}

		/**
		 * Reply with rows when the list is not empty.
		 *
		 * @param count number of rows
		 * @param rows the list object
		 * @return an ok reply, with retval only when count is above zero
		 */
		private OLLMrpc.Response ok(int count, GLib.Object rows)
		{
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (count > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			return response;
		}

		/**
		 * First argument as an int array.
		 *
		 * @param request the demo call
		 * @param index argument index
		 * @return the ints
		 */
		private int[] int_list(OLLMrpc.Request request, int index)
		{
			var packed = request.args.get(index).get_variant();
			var ids = new int[packed.n_children()];
			for (var i = 0; i < ids.length; i++) {
				ids[i] = packed.get_child_value(i).get_int32();
			}
			return ids;
		}

		/**
		 * String-array argument.
		 *
		 * @param request the demo call
		 * @param index argument index
		 * @return the strings
		 */
		private string[] string_list(OLLMrpc.Request request, int index)
		{
			var packed = request.args.get(index).get_variant();
			var values = new string[packed.n_children()];
			for (var i = 0; i < values.length; i++) {
				values[i] = packed.get_child_value(i).get_string();
			}
			return values;
		}

		/**
		 * Escape one value for a SQL string literal.
		 *
		 * @param value text from the call
		 * @return the value with quotes doubled
		 */
		private string quote(string value)
		{
			return value.replace("'", "''");
		}

		/**
		 * @return the current unix time
		 */
		private int now()
		{
			return (int) new GLib.DateTime.now_utc().to_unix();
		}

		/**
		 * @param message the reply error
		 * @return an invalid-request reply
		 */
		private OLLMrpc.Response fail(string message)
		{
			return new OLLMrpc.Response() {
				error = new OLLMrpc.Error.INVALID_REQUEST(message)
			};
		}

		/**
		 * @param row one object
		 * @return an ok reply carrying that object
		 */
		private OLLMrpc.Response one(GLib.Object row)
		{
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", row)
			};
		}

		/**
		 * @return ''program_class'' ratings keyed by source, newline, and name
		 */
		private Gee.HashMap<string, int> ratings()
		{
			var map = new Gee.HashMap<string, int>();
			Sqlite.Statement stmt;
			var sql = "SELECT ref, rating FROM program_class";
			if (this.database.db.prepare_v2(sql, -1, out stmt) != Sqlite.OK) {
				return map;
			}
			while (stmt.step() == Sqlite.ROW) {
				var key = stmt.column_text(0);
				if (key != null) {
					map.set(key, stmt.column_int(1));
				}
			}
			return map;
		}

		/**
		 * ''Agent.list''. Ids 1 and 2 are connected.
		 *
		 * @param request argument ''i'' is the agent id, or 0 for every row
		 * @return the agent rows
		 */
		public OLLMrpc.Response agents(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.Agent>();
			if (agent_id > 0) {
				var int_binds = new Gee.HashMap<string, int>();
				var text_binds = new Gee.HashMap<string, string>();
				int_binds.set("id", agent_id);
				Argus.Shared.Agent.query(this.database).selectWhere(
					"WHERE id = $id", int_binds, text_binds, rows);
			}
			if (agent_id <= 0) {
				Argus.Shared.Agent.query(this.database).select("", rows);
			}
			foreach (var row in rows) {
				row.connected = row.id == 1 || row.id == 2;
				row.connection_status = Argus.Shared.ConnectionStatus.from_bool(
					row.connected, false);
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''SystemInfo.list''.
		 *
		 * @param request arguments ''ib'' are agent id and the join flag
		 * @return the system rows
		 */
		public OLLMrpc.Response system_info(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var join = request.args.get(1).get_boolean();
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
			var query = Argus.Shared.OSQuery.SystemInfo.query(this.database);
			if (!join) {
				var where = "WHERE agent_id = " + agent_id.to_string();
				if (agent_id < 1) {
					where = "WHERE agent_id IN (SELECT id FROM agent)";
				}
				query.select(where, rows);
			}
			if (join) {
				var where = "system_info.agent_id = " + agent_id.to_string();
				if (agent_id < 1) {
					where = "system_info.agent_id IN (SELECT id FROM agent)";
				}
				var columns = string.joinv(", ", query.getColsExcept(null, "system_info."));
				query.selectQuery(@"

SELECT
	$(columns),
	trim(COALESCE(os_version.name, '') || ' ' ||
		COALESCE(os_version.version, '')) AS operating_system,
	COALESCE(os_version.platform, '') AS platform,
	COALESCE(os_version.pkgs_status, -1) AS pkgs_status,
	COALESCE((
		SELECT
			GROUP_CONCAT(DISTINCT logged_in_users.user)
		FROM
			logged_in_users
		WHERE
			logged_in_users.agent_id = system_info.agent_id
		AND
			logged_in_users.user != ''
	), '') AS logged_in_users

FROM
	system_info

LEFT JOIN
	os_version
ON
	os_version.agent_id = system_info.agent_id
AND
	os_version.deleted_dt = 0

WHERE
	$(where)

", rows);
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''DebPackages.list''.
		 *
		 * @param request arguments ''ii'' are agent id and since
		 * @return the package rows
		 */
		public OLLMrpc.Response deb_packages(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.DebPackages>();
			var query = new SQ.Query<Argus.Shared.OSQuery.DebPackages>(
				this.database,
				"deb_packages");
			if (agent_id < 1) {
				query.selectQuery(@"

SELECT
	deb_packages.name AS name,
	1 AS leaf,
	deb_packages.arch AS arch,
	deb_packages.section AS section,
	deb_packages.priority AS priority,
	MIN(deb_packages.version) AS min_version,
	MAX(deb_packages.version) AS max_version,
	MAX(deb_packages.size) AS max_size,
	COUNT(deb_packages.id) AS installed,
	MIN(COALESCE(package_updates.since, 0)) AS update_since,
	CASE
		WHEN MAX(COALESCE(package_updates.since, 0)) > 0 THEN 1
		ELSE 0
	END AS update_status

FROM
	deb_packages

LEFT JOIN
	package_updates
ON
	package_updates.agent_id = deb_packages.agent_id
AND
	package_updates.name = deb_packages.name

WHERE
	deb_packages.agent_id IN (SELECT id FROM agent)
AND
	deb_packages.deleted_dt = 0

GROUP BY
	deb_packages.name

ORDER BY
	deb_packages.name

", rows);
				return this.ok(rows.size, rows);
			}
			var where = "deb_packages.agent_id IN (SELECT id FROM agent)";
			if (agent_id > 0) {
				where = "deb_packages.agent_id = " + agent_id.to_string();
			}
			var columns = string.joinv(", ", query.getColsExcept(null, "deb_packages."));
			query.selectQuery(@"

SELECT
	$(columns),
	COALESCE(package_updates.since, 0) AS update_since,
	CASE
		WHEN COALESCE(package_updates.since, 0) > 0 THEN 1
		ELSE 0
	END AS update_status,
	1 AS leaf

FROM
	deb_packages

LEFT JOIN
	package_updates
ON
	package_updates.agent_id = deb_packages.agent_id
AND
	package_updates.name = deb_packages.name

WHERE
	$(where)
AND
	deb_packages.deleted_dt = 0

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''Programs.list''.
		 *
		 * @param request arguments ''ii'' are agent id and since
		 * @return the program rows
		 */
		public OLLMrpc.Response programs(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
			var query = new SQ.Query<Argus.Shared.OSQuery.Programs>(
				this.database,
				"programs");
			var where = "agent_id IN (SELECT id FROM agent)";
			if (agent_id > 0) {
				where = "agent_id = " + agent_id.to_string();
			}
			query.select(@"

WHERE
	$(where)
AND
	deleted_dt = 0

", rows);
			var stored = this.ratings();
			foreach (var row in rows) {
				var key = row.source + "\n" + row.name;
				if (stored.has_key(key)) {
					row.rating = stored.get(key);
				}
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''MonitorCheck.issues''.
		 *
		 * @param request argument ''i'' is the bitwise ''states'' mask
		 * @return enabled checks matching ''states''
		 */
		public OLLMrpc.Response issues(OLLMrpc.Request request)
		{
			var states = request.args.get(0).get_int();
			var state_where = @"monitor_state.current_state >= $((int) Argus.Shared.Monitoring.CheckStatus.OK) AND
				($(states) = 0 OR
					($(states) & (1 << monitor_state.current_state)) != 0)";
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			Argus.Shared.SQT.MonitorState.query(this.database).selectQuery(@"

SELECT
	monitor_state.id,
	monitor_state.agent_id,
	monitor_state.service_id,
	monitor_check.id AS check_id,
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
	monitor_state.current_state,
	monitor_state.hard_state,
	monitor_state.plugin_output

FROM
	monitor_state

JOIN
	agent
ON
	agent.id = monitor_state.agent_id

LEFT JOIN
	system_info
ON
	system_info.agent_id = agent.id
AND
	system_info.deleted_dt = 0

LEFT JOIN
	agent AS parent_agent
ON
	parent_agent.id = agent.parent_id

LEFT JOIN
	system_info AS parent_system_info
ON
	parent_system_info.agent_id = parent_agent.id
AND
	parent_system_info.deleted_dt = 0

JOIN
	monitor_service
ON
	monitor_service.id = monitor_state.service_id

JOIN
	monitor_check
ON
	monitor_check.agent_id = monitor_state.agent_id
AND
	monitor_check.check_name = monitor_service.check_name

WHERE
	$(state_where)
AND
	monitor_check.id NOT IN (
		SELECT
			check_id
		FROM
			monitor_service
		WHERE
			enabled = -1
		AND
			deleted_dt = 0
	)

ORDER BY
	agent.hostname,
	system_info.computer_name,
	monitor_service.check_name

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''MonitorCheck.list''.
		 *
		 * @param request argument ''i'' is the agent id
		 * @return that agent's checks, or an error when the id is below 1
		 */
		public OLLMrpc.Response checks(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			if (agent_id < 1) {
				return new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS(
						"agent id is required")
				};
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			Argus.Shared.SQT.MonitorState.query(this.database).selectQuery(@"

SELECT
	COALESCE(monitor_state.id, 0) AS id,
	monitor_check.id AS check_id,
	monitor_check.agent_id AS agent_id,
	COALESCE(monitor_state.current_state, -1) AS current_state,
	COALESCE(monitor_state.plugin_output, '') AS plugin_output,
	monitor_check.check_name AS view_check_name,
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
	COALESCE(monitor_service.service_description, '') AS view_service_description,
	CASE
		WHEN monitor_service.enabled = 1 THEN 1
		ELSE 0
	END AS view_global_enabled,
	CASE
		WHEN (
			SELECT
				monitor_service.enabled
			FROM
				monitor_service
			WHERE
				monitor_service.check_id = monitor_check.id
			AND
				monitor_service.deleted_dt = 0
		) = -1 THEN 1
		ELSE 0
	END AS view_forced_off

FROM
	monitor_check

JOIN
	agent
ON
	agent.id = monitor_check.agent_id

LEFT JOIN
	system_info
ON
	system_info.agent_id = agent.id
AND
	system_info.deleted_dt = 0

LEFT JOIN
	agent AS parent_agent
ON
	parent_agent.id = agent.parent_id

LEFT JOIN
	system_info AS parent_system_info
ON
	parent_system_info.agent_id = parent_agent.id
AND
	parent_system_info.deleted_dt = 0

LEFT JOIN
	monitor_service
ON
	monitor_service.check_id = 0
AND
	monitor_service.check_name = monitor_check.check_name
AND
	monitor_service.deleted_dt = 0

LEFT JOIN
	monitor_state
ON
	monitor_state.agent_id = monitor_check.agent_id
AND
	monitor_state.service_id = monitor_service.id

WHERE
	monitor_check.agent_id = $(agent_id)
AND
	monitor_check.deleted_dt = 0

ORDER BY
	monitor_check.check_name

", rows);
			foreach (var row in rows) {
				row.view_enabled = row.view_global_enabled && !row.view_forced_off;
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''MonitorCheck.enable''.
		 *
		 * Zero deletes the disable. Minus one stores one.
		 * Nothing is written to an agent.
		 *
		 * @param request arguments ''aii'' are check ids and enabled
		 * @return ok, or the same error text as the live handler
		 */
		public OLLMrpc.Response enable(OLLMrpc.Request request)
		{
			var ids = this.int_list(request, 0);
			var enabled = request.args.get(1).get_int();
			if (enabled != 0 && enabled != -1) {
				return new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS(
						"Invalid monitor enabled settings.")
				};
			}
			var reply = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (ids.length == 0) {
				return reply;
			}
			var parts = new string[ids.length];
			for (var i = 0; i < ids.length; i++) {
				parts[i] = ids[i].to_string();
			}
			var id_list = string.joinv(",", parts);
			var found = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.database).select(@"
				WHERE
					id IN ($(id_list)) AND deleted_dt = 0
				", found);
			if (found.size != ids.length) {
				return new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS(
						"The agent check list has changed or contains invalid choices.")
				};
			}
			var services = Argus.Shared.SQT.MonitorService.query(this.database);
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
			var check_query = Argus.Shared.SQT.MonitorCheck.query(this.database);
			foreach (var check in found) {
				var key = check.id.to_string();
				if (enabled == 0) {
					if (!overrides.has_key(key)) {
						continue;
					}
					services.deleteId(overrides.get(key).id);
					check.updated_dt = now;
					check_query.updateById(check);
					continue;
				}
				if (!overrides.has_key(key)) {
					services.insert(new Argus.Shared.SQT.MonitorService() {
						check_id = check.id,
						enabled = -1,
						added_dt = now
					});
					check.updated_dt = now;
					check_query.updateById(check);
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
				check_query.updateById(check);
			}
			this.database.backupDB();
			return reply;
		}

		/**
		 * ''Task.list''.
		 *
		 * @return every task row
		 */
		public OLLMrpc.Response tasks()
		{
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Task>();
			Argus.Shared.SQT.Task.query(this.database).select("", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''Task.all_targets''. Ids 1 and 2 are connected.
		 *
		 * @return the targets with the task and host columns
		 */
		public OLLMrpc.Response targets()
		{
			var rows = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			var query = Argus.Shared.SQT.TaskTarget.query(this.database);
			var columns = string.joinv(", ", query.getColsExcept(null, "task_target."));
			query.selectQuery(@"

SELECT
	$(columns),
	task.name AS task_id_name,
	task.command AS task_id_command,
	task.is_draft AS task_id_is_draft,
	task.scheduled AS task_id_scheduled,
	agent.hostname AS agent_id_hostname

FROM
	task_target

JOIN
	task
ON
	task.id = task_target.task_id

JOIN
	agent
ON
	agent.id = task_target.agent_id

ORDER BY
	task_target.id DESC

", rows);
			foreach (var row in rows) {
				row.agent_id_connected = row.agent_id == 1 || row.agent_id == 2;
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * A call this demo does not store. The reply is ok and empty.
		 *
		 * @return ok, with no retval
		 */
		public OLLMrpc.Response none()
		{
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''OsVersion.list''.
		 *
		 * @param request argument ''i'' is the agent id
		 * @return that host's operating-system row, including its dates
		 */
		public OLLMrpc.Response os_version(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.OsVersion>();
			if (agent_id > 0) {
				var query = new SQ.Query<Argus.Shared.OSQuery.OsVersion>(
					this.database, "os_version");
				query.select(@"

WHERE
	agent_id = $(agent_id)
AND
	deleted_dt = 0

", rows);
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''OsReleases.list''.
		 *
		 * @param request argument ''i'' is the agent id
		 * @return the release row for that host, including released and end of life
		 */
		public OLLMrpc.Response os_releases(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.OsReleases>();
			if (agent_id < 1) {
				return this.ok(0, rows);
			}
			var query = Argus.Shared.OsReleases.query(this.database);
			var columns = string.joinv(", ", query.getColsExcept(null, "os_releases."));
			query.selectQuery(@"

SELECT
	$(columns)

FROM
	os_releases

JOIN
	os_version
ON
	os_version.platform = os_releases.platform
AND
	os_version.major = os_releases.major
AND
	os_version.minor = os_releases.minor

WHERE
	os_version.agent_id = $(agent_id)
AND
	os_version.deleted_dt = 0

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''Uptime.list''.
		 *
		 * @param request argument ''i'' is the agent id
		 * @return that host's uptime row
		 */
		public OLLMrpc.Response uptime(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.Uptime>();
			if (agent_id > 0) {
				var query = new SQ.Query<Argus.Shared.OSQuery.Uptime>(
					this.database, "uptime");
				query.select(@"

WHERE
	agent_id = $(agent_id)
AND
	deleted_dt = 0

", rows);
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''CpuInfo.list''.
		 *
		 * @param request argument ''i'' is the agent id
		 * @return that host's processor rows
		 */
		public OLLMrpc.Response cpu_info(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.CpuInfo>();
			if (agent_id > 0) {
				var query = new SQ.Query<Argus.Shared.OSQuery.CpuInfo>(
					this.database, "cpu_info");
				query.select(@"

WHERE
	agent_id = $(agent_id)
AND
	deleted_dt = 0

ORDER BY
	device_id

", rows);
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''Distributable.list''.
		 *
		 * @return each product with its one version
		 */
		public OLLMrpc.Response distributables()
		{
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Distributable>();
			var query = new SQ.Query<Argus.Shared.SQT.Distributable>(
				this.database, "distributable");
			query.selectQuery(@"

SELECT
	distributable.id,
	distributable.name,
	distributable.platform,
	distributable.added_dt,
	distributable.updated_dt,
	distributable_version.version AS version,
	distributable_version.size AS size,
	distributable_version.id AS version_id,
	distributable_version.filename AS filename

FROM
	distributable

JOIN
	distributable_version
ON
	distributable_version.distributable_id = distributable.id
AND
	distributable_version.deleted_dt = 0

WHERE
	distributable.deleted_dt = 0

ORDER BY
	distributable.name

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''Distributable.archive''.
		 *
		 * @param request argument ''i'' is the distributable id
		 * @return ok after the product is hidden
		 */
		public OLLMrpc.Response archive_distributable(OLLMrpc.Request request)
		{
			var id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Distributable>();
			var query = Argus.Shared.SQT.Distributable.query(this.database);
			query.select(@"

WHERE
	id = $(id)
AND
	deleted_dt = 0

", rows);
			if (rows.size == 0) {
				return this.fail("unknown distributable");
			}
			var now = this.now();
			var row = rows.get(0);
			row.deleted_dt = now;
			row.updated_dt = now;
			query.updateById(row);
			var versions = new Gee.ArrayList<Argus.Shared.SQT.DistributableVersion>();
			var version_query = Argus.Shared.SQT.DistributableVersion.query(this.database);
			version_query.select(@"

WHERE
	distributable_id = $(id)
AND
	deleted_dt = 0

", versions);
			foreach (var version in versions) {
				version.deleted_dt = now;
				version.updated_dt = now;
				version_query.updateById(version);
			}
			this.database.backupDB();
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''Distributable.begin''.
		 *
		 * The bytes stay on the controller. This stores a hidden product
		 * until {@link complete_distributable} publishes it.
		 *
		 * @param request arguments ''sx'' are the file name and size
		 * @return the upload id
		 */
		public OLLMrpc.Response begin_distributable(OLLMrpc.Request request)
		{
			var filename = request.args.get(0).get_string();
			var size_value = request.args.get(1);
			int64 size = size_value.holds(typeof(int64)) ?
				size_value.get_int64() : size_value.get_int();
			if (filename == "" || size < 1) {
				return this.fail("Choose a file that is not empty");
			}
			var platform = "windows";
			if (filename.has_suffix(".deb")) {
				platform = "debian";
			}
			var name = filename;
			var dot = name.last_index_of(".");
			if (dot > 0) {
				name = name.substring(0, dot);
			}
			var now = this.now();
			var product = new Argus.Shared.SQT.Distributable() {
				name = name,
				platform = platform,
				added_dt = now,
				updated_dt = now,
				deleted_dt = now
			};
			Argus.Shared.SQT.Distributable.query(this.database).insert(product);
			var version = new Argus.Shared.SQT.DistributableVersion() {
				distributable_id = product.id,
				version = "1.0.0",
				filename = filename,
				size = size,
				added_dt = now,
				updated_dt = now,
				deleted_dt = now
			};
			Argus.Shared.SQT.DistributableVersion.query(this.database).insert(version);
			this.database.backupDB();
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("i", (int) product.id)
			};
		}

		/**
		 * ''Distributable.chunk''. The demo does not keep the bytes.
		 *
		 * @param request ignored
		 * @return ok
		 */
		public OLLMrpc.Response chunk_distributable(OLLMrpc.Request request)
		{
			if (request.args.get(0).get_int() < 1) {
				return this.fail("upload id is required");
			}
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''Distributable.complete''.
		 *
		 * @param request argument ''i'' is the upload id
		 * @return the published product
		 */
		public OLLMrpc.Response complete_distributable(OLLMrpc.Request request)
		{
			var id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Distributable>();
			var query = Argus.Shared.SQT.Distributable.query(this.database);
			query.select(@"

WHERE
	id = $(id)

", rows);
			if (rows.size == 0) {
				return this.fail("The server did not return the installer");
			}
			var now = this.now();
			var product = rows.get(0);
			product.deleted_dt = 0;
			product.updated_dt = now;
			query.updateById(product);
			var versions = new Gee.ArrayList<Argus.Shared.SQT.DistributableVersion>();
			var version_query = Argus.Shared.SQT.DistributableVersion.query(this.database);
			version_query.select(@"

WHERE
	distributable_id = $(id)

", versions);
			if (versions.size == 0) {
				return this.fail("The server did not return the installer");
			}
			var version = versions.get(0);
			version.deleted_dt = 0;
			version.updated_dt = now;
			version_query.updateById(version);
			product.version = version.version;
			product.size = version.size;
			product.version_id = version.id;
			product.filename = version.filename;
			this.database.backupDB();
			return this.one(product);
		}

		/**
		 * ''Distributable.cancel''.
		 *
		 * @param request argument ''i'' is the upload id
		 * @return ok
		 */
		public OLLMrpc.Response cancel_distributable(OLLMrpc.Request request)
		{
			if (request.args.get(0).get_int() < 1) {
				return this.fail("upload id is required");
			}
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''ScriptRepository.list''.
		 *
		 * @return the sample repositories
		 */
		public OLLMrpc.Response repositories()
		{
			var rows = new Gee.ArrayList<Argus.Shared.SQT.ScriptRepository>();
			Argus.Shared.SQT.ScriptRepository.query(this.database).select(@"

WHERE
	deleted_dt = 0

ORDER BY
	name

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''ScriptRepository.clone''.
		 *
		 * @param request argument ''o'' is the repository
		 * @return ok after the row is stored
		 */
		public OLLMrpc.Response clone_repository(OLLMrpc.Request request)
		{
			var row = request.args.get(0).get_object()
				as Argus.Shared.SQT.ScriptRepository;
			if (row == null || row.url == "") {
				return this.fail("A repository needs a url");
			}
			row.id = 0;
			Argus.Shared.SQT.ScriptRepository.query(this.database).insert(row);
			this.database.backupDB();
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''ScriptRepository.pull''.
		 *
		 * @param request argument ''i'' is the repository id
		 * @return the scripts already stored for it
		 */
		public OLLMrpc.Response pull_repository(OLLMrpc.Request request)
		{
			var id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			Argus.Shared.SQT.Script.query(this.database).select(@"

WHERE
	script_repository_id = $(id)
AND
	deleted_dt = 0

ORDER BY
	path

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''ScriptRepository.remove''.
		 *
		 * @param request argument ''i'' is the repository id
		 * @return ok after the repository and its scripts are hidden
		 */
		public OLLMrpc.Response remove_repository(OLLMrpc.Request request)
		{
			var id = request.args.get(0).get_int();
			var now = this.now();
			var repos = new Gee.ArrayList<Argus.Shared.SQT.ScriptRepository>();
			Argus.Shared.SQT.ScriptRepository.query(this.database).select(@"

WHERE
	id = $(id)
AND
	deleted_dt = 0

", repos);
			if (repos.size == 0) {
				return this.fail("unknown repository");
			}
			string errmsg;
			var sql = @"

UPDATE
	script_repository
SET
	deleted_dt = $(now),
	updated_dt = $(now)
WHERE
	id = $(id)

";
			if (Sqlite.OK != this.database.db.exec(sql, null, out errmsg)) {
				return this.fail(this.database.db.errmsg());
			}
			var scripts = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var script_query = Argus.Shared.SQT.Script.query(this.database);
			script_query.select(@"

WHERE
	script_repository_id = $(id)
AND
	deleted_dt = 0

", scripts);
			foreach (var script in scripts) {
				script.deleted_dt = now;
				script.updated_dt = now;
				script_query.updateById(script);
			}
			this.database.backupDB();
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''Script.search''.
		 *
		 * @param request arguments ''sss'' are platform, app, and action
		 * @return scripts matching the filled filters
		 */
		public OLLMrpc.Response scripts(OLLMrpc.Request request)
		{
			var platform = request.args.get(0).get_string();
			var app = request.args.get(1).get_string();
			var action = request.args.get(2).get_string();
			var where = "deleted_dt = 0";
			if (platform != "") {
				where += " AND platform = '" + this.quote(platform) + "'";
			}
			if (app != "") {
				where += " AND app = '" + this.quote(app) + "'";
			}
			if (action != "") {
				where += " AND action = '" + this.quote(action) + "'";
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			Argus.Shared.SQT.Script.query(this.database).select(@"

WHERE
	$(where)

ORDER BY
	path

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''Script.resolutions''.
		 *
		 * @param request arguments ''si'' are the check name and check id
		 * @return every script, with the offered ones ticked
		 */
		public OLLMrpc.Response resolutions(OLLMrpc.Request request)
		{
			var name = request.args.get(0).get_string();
			var check_id = request.args.get(1).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			Argus.Shared.SQT.Script.query(this.database).select(@"

WHERE
	deleted_dt = 0

ORDER BY
	path

", rows);
			var offered = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
			var where = "check_name = '" + this.quote(name) + "' AND check_id = 0";
			if (check_id > 0) {
				where = "check_id = " + check_id.to_string();
			}
			Argus.Shared.SQT.MonitorResolution.query(this.database).select(@"

WHERE
	$(where)
AND
	deleted_dt = 0

", offered);
			foreach (var script in rows) {
				foreach (var offer in offered) {
					if (offer.script_id != script.id) {
						continue;
					}
					script.resolution_is_selected = true;
					script.resolution_is_automatic = offer.is_automatic;
				}
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''Script.read''.
		 *
		 * @param request argument ''i'' is ''script.id''
		 * @return the demo script body
		 */
		public OLLMrpc.Response script_read(OLLMrpc.Request request)
		{
			var id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			Argus.Shared.SQT.Script.query(this.database).select(@"

WHERE
	id = $(id)
	AND deleted_dt = 0

LIMIT 1

", rows);
			if (rows.size == 0) {
				return new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("unknown script")
				};
			}
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("s", rows.get(0).body)
			};
		}

		/**
		 * ''Users.list''.
		 *
		 * @param request argument ''i'' is the agent id
		 * @return that host's accounts
		 */
		public OLLMrpc.Response users(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.Users>();
			if (agent_id < 1) {
				return this.ok(0, rows);
			}
			var query = new SQ.Query<Argus.Shared.OSQuery.Users>(this.database, "users");
			var columns = string.joinv(", ", query.getColsExcept(null, "users."));
			query.selectQuery(@"

SELECT
	$(columns),
	COALESCE((
		SELECT
			groups.groupname
		FROM
			groups
		WHERE
			groups.agent_id = users.agent_id
		AND
			groups.gid = users.gid
		AND
			groups.deleted_dt = 0
	), '') AS gid_groupname,
	COALESCE((
		SELECT
			MAX(logged_in_users.time)
		FROM
			logged_in_users
		WHERE
			logged_in_users.agent_id = users.agent_id
		AND
			logged_in_users.user = users.username
		AND
			logged_in_users.deleted_dt = 0
	), 0) AS logged_in_users_time,
	COALESCE((
		SELECT
			GROUP_CONCAT(groups.groupname, ', ')
		FROM
			user_groups
		JOIN
			groups
		ON
			groups.agent_id = user_groups.agent_id
		AND
			groups.gid = user_groups.gid
		AND
			groups.deleted_dt = 0
		WHERE
			user_groups.agent_id = users.agent_id
		AND
			user_groups.uid = users.uid
		AND
			user_groups.deleted_dt = 0
	), '') AS groups_groupnames

FROM
	users

WHERE
	users.agent_id = $(agent_id)
AND
	users.deleted_dt = 0

ORDER BY
	users.uid,
	users.username

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''Groups.list''.
		 *
		 * @param request argument ''i'' is the agent id
		 * @return that host's groups
		 */
		public OLLMrpc.Response groups(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.Groups>();
			if (agent_id < 1) {
				return this.ok(0, rows);
			}
			var query = new SQ.Query<Argus.Shared.OSQuery.Groups>(this.database, "groups");
			var columns = string.joinv(", ", query.getColsExcept(null, "groups."));
			query.selectQuery(@"

SELECT
	$(columns),
	COALESCE((
		SELECT
			COUNT(DISTINCT user_groups.uid)
		FROM
			user_groups
		WHERE
			user_groups.agent_id = groups.agent_id
		AND
			user_groups.gid = groups.gid
		AND
			user_groups.deleted_dt = 0
	), 0) AS member_count,
	COALESCE((
		SELECT
			COUNT(DISTINCT user_groups.uid)
		FROM
			user_groups
		JOIN
			users
		ON
			users.agent_id = user_groups.agent_id
		AND
			users.uid = user_groups.uid
		AND
			users.uid >= 1000
		AND
			users.uid != 65534
		AND
			users.deleted_dt = 0
		WHERE
			user_groups.agent_id = groups.agent_id
		AND
			user_groups.gid = groups.gid
		AND
			user_groups.deleted_dt = 0
	), 0) AS users_uid_ge_1000_member_count

FROM
	groups

WHERE
	groups.agent_id = $(agent_id)
AND
	groups.deleted_dt = 0

ORDER BY
	groups.gid,
	groups.groupname

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''Mounts.list''.
		 *
		 * @param request argument ''i'' is the agent id
		 * @return that host's mounts
		 */
		public OLLMrpc.Response mounts(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.Mounts>();
			if (agent_id < 1) {
				return this.ok(0, rows);
			}
			var query = new SQ.Query<Argus.Shared.OSQuery.Mounts>(this.database, "mounts");
			query.select(@"

WHERE
	agent_id = $(agent_id)
AND
	deleted_dt = 0

ORDER BY
	path

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''InterfaceAddresses.list''.
		 *
		 * @param request argument ''i'' is the agent id
		 * @return that host's addresses
		 */
		public OLLMrpc.Response addresses(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.InterfaceAddresses>();
			if (agent_id < 1) {
				return this.ok(0, rows);
			}
			var query = new SQ.Query<Argus.Shared.OSQuery.InterfaceAddresses>(
				this.database, "interface_addresses");
			query.select(@"

WHERE
	agent_id = $(agent_id)
AND
	deleted_dt = 0

ORDER BY
	interface,
	address

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''RpmPackages.list''. The sample shop has no RPM hosts.
		 *
		 * @param request arguments ''ii'' are agent id and since
		 * @return an empty list
		 */
		public OLLMrpc.Response rpm_packages(OLLMrpc.Request request)
		{
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.RpmPackages>();
			if (request.args.size < 1) {
				return this.ok(0, rows);
			}
			return this.ok(0, rows);
		}

		/**
		 * ''Programs.machines''.
		 *
		 * @param request arguments ''ss'' are the program name and source
		 * @return machines that have that program
		 */
		public OLLMrpc.Response program_machines(OLLMrpc.Request request)
		{
			var name = this.quote(request.args.get(0).get_string());
			var source = request.args.get(1).get_string();
			var source_sql = "";
			if (source != "") {
				source_sql = "AND source = '" + this.quote(source) + "'";
			}
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
			var query = new SQ.Query<Argus.Shared.OSQuery.Programs>(
				this.database, "programs");
			query.select(@"

WHERE
	name = '$(name)'
$(source_sql)
AND
	deleted_dt = 0

ORDER BY
	agent_id

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''PackageMachine.machines''.
		 *
		 * @param request arguments ''sss'' are the package name, kind, and source
		 * @return one row per machine that has the package
		 */
		public OLLMrpc.Response package_machines(OLLMrpc.Request request)
		{
			var name = this.quote(request.args.get(0).get_string());
			var kind = request.args.get(1).get_string();
			var source = this.quote(request.args.get(2).get_string());
			var table = "deb_packages";
			var version = "deb_packages.version";
			if (kind == "programs") {
				table = "programs";
				version = "programs.version";
			}
			if (kind == "rpm") {
				table = "rpm_packages";
				version = "rpm_packages.version";
			}
			if (kind != "deb" && kind != "rpm" && kind != "programs") {
				return this.fail("unknown package list");
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQV.PackageMachine>();
			var query = new SQ.Query<Argus.Shared.SQV.PackageMachine>(
				this.database, table);
			query.selectQuery(@"

SELECT
	agent.id AS agent_id,
	system_info.computer_name AS machine,
	$(version) AS version,
	COALESCE((
		SELECT
			GROUP_CONCAT(logged_in_users.user, ', ')
		FROM
			logged_in_users
		WHERE
			logged_in_users.agent_id = agent.id
		AND
			logged_in_users.type = 'user'
		AND
			logged_in_users.deleted_dt = 0
	), '') AS logged_in_users,
	COALESCE((
		SELECT
			MIN(package_updates.since)
		FROM
			package_updates
		WHERE
			package_updates.agent_id = agent.id
		AND
			package_updates.name = '$(name)'
	), 0) AS update_since

FROM
	agent

JOIN
	system_info
ON
	system_info.agent_id = agent.id

JOIN
	$(table)
ON
	$(table).agent_id = agent.id
AND
	$(table).name = '$(name)'
AND
	$(table).deleted_dt = 0
" + (kind == "programs" && source != "" ? @"AND\n\t$(table).source = '$(source)'\n" : "") + @"

ORDER BY
	system_info.computer_name

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''DistributeMachine.machines''.
		 *
		 * @param request arguments ''ss'' are the product name and platform
		 * @return machines on that platform
		 */
		public OLLMrpc.Response distribute_machines(OLLMrpc.Request request)
		{
			var name = this.quote(request.args.get(0).get_string());
			var platform = this.quote(request.args.get(1).get_string());
			var rows = new Gee.ArrayList<Argus.Shared.SQV.DistributeMachine>();
			var query = new SQ.Query<Argus.Shared.SQV.DistributeMachine>(
				this.database, "agent");
			query.selectQuery(@"

SELECT
	agent.id AS agent_id,
	system_info.computer_name AS machine,
	COALESCE((
		SELECT
			programs.version
		FROM
			programs
		WHERE
			programs.agent_id = agent.id
		AND
			programs.name = '$(name)'
		AND
			programs.deleted_dt = 0
	), '') AS existing,
	COALESCE((
		SELECT
			GROUP_CONCAT(logged_in_users.user, ', ')
		FROM
			logged_in_users
		WHERE
			logged_in_users.agent_id = agent.id
		AND
			logged_in_users.type = 'user'
		AND
			logged_in_users.deleted_dt = 0
	), '') AS logged_in_users

FROM
	agent

JOIN
	system_info
ON
	system_info.agent_id = agent.id

JOIN
	os_version
ON
	os_version.agent_id = agent.id
AND
	os_version.platform = '$(platform)'
AND
	os_version.deleted_dt = 0

WHERE
	agent.status = 1

ORDER BY
	system_info.computer_name

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''AptDepends.removed''.
		 *
		 * @param request argument ''s'' is the package name
		 * @return packages that depend on that name
		 */
		public OLLMrpc.Response apt_depends(OLLMrpc.Request request)
		{
			var name = this.quote(request.args.get(0).get_string());
			var rows = new Gee.ArrayList<Argus.Shared.SQV.AptDepends>();
			var query = new SQ.Query<Argus.Shared.SQV.AptDepends>(
				this.database, "apt_pkg");
			query.selectQuery(@"

SELECT
	apt_pkg.name AS name

FROM
	apt_pkg

WHERE
	apt_pkg.id IN (
		SELECT
			apt_pkg_depends.pkg_id
		FROM
			apt_pkg_depends
		WHERE
			apt_pkg_depends.depends_pkg_id IN (
				SELECT
					apt_pkg.id
				FROM
					apt_pkg
				WHERE
					apt_pkg.name = '$(name)'
			)
	)

ORDER BY
	apt_pkg.name

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''MachineSheet.sheet''.
		 *
		 * Ids 1 and 2 are connected, the same as ''Agent.list''.
		 *
		 * @return one wide row per sample machine
		 */
		public OLLMrpc.Response machine_sheet()
		{
			Argus.Shared.SQV.MachineSheet.init_db(this.database);
			var rows = new Argus.Shared.SQV.MachineSheet().load();
			foreach (var row in rows) {
				row.connected = row.agent_id == 1 || row.agent_id == 2;
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''MachineGeneral.detail''.
		 *
		 * Ids 1 and 2 are connected, the same as ''Agent.list''.
		 *
		 * @param request argument ''i'' is the agent id
		 * @return General tab slices for that machine
		 */
		public OLLMrpc.Response machine_general_detail(OLLMrpc.Request request)
		{
			var agent_id = request.args.get(0).get_int();
			Argus.Shared.SQV.MachineGeneral.init_db(this.database);
			var detail = new Argus.Shared.SQV.MachineGeneral().load(agent_id);
			if (detail.agent.id == 1 || detail.agent.id == 2) {
				detail.agent.connected = true;
			}
			detail.agent.connection_status = Argus.Shared.ConnectionStatus.from_bool(
				detail.agent.connected, false);
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			};
		}

		/**
		 * ''Company.load''.
		 *
		 * @return company dashboard slices for the sample company
		 */
		public OLLMrpc.Response company()
		{
			Argus.Shared.SQV.Company.init_db(this.database);
			var detail = new Argus.Shared.SQV.Company().fill();
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			};
		}

		/**
		 * ''Company.assets''.
		 *
		 * @return asset count and platform rows for the sample company
		 */
		public OLLMrpc.Response company_assets()
		{
			Argus.Shared.SQV.Company.init_db(this.database);
			var detail = new Argus.Shared.SQV.Company().fill_assets();
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			};
		}

		/**
		 * ''Company.updates''.
		 *
		 * @return updates-waiting count for the sample company
		 */
		public OLLMrpc.Response company_updates()
		{
			Argus.Shared.SQV.Company.init_db(this.database);
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("i", new Argus.Shared.SQV.Company().fill_updates())
			};
		}

		/**
		 * ''Company.issues''.
		 *
		 * @return critical and warning rows for the sample company
		 */
		public OLLMrpc.Response company_issues()
		{
			Argus.Shared.SQV.Company.init_db(this.database);
			var detail = new Argus.Shared.SQV.Company().fill_issues();
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			};
		}

		/**
		 * ''ProgramMatrix.matrix''.
		 *
		 * @return one row per Windows program on each Windows machine
		 */
		public OLLMrpc.Response program_matrix()
		{
			var rows = new Gee.ArrayList<Argus.Shared.SQV.ProgramMatrix>();
			var query = new SQ.Query<Argus.Shared.SQV.ProgramMatrix>(
				this.database, "programs");
			query.selectQuery(@"

SELECT
	agent.id AS agent_id,
	system_info.computer_name AS machine,
	COALESCE((
		SELECT
			GROUP_CONCAT(logged_in_users.user, ', ')
		FROM
			logged_in_users
		WHERE
			logged_in_users.agent_id = agent.id
		AND
			logged_in_users.type = 'user'
		AND
			logged_in_users.deleted_dt = 0
	), '') AS logged_in_users,
	os_version.name || ' ' || os_version.version AS operating_system,
	programs.source AS source,
	programs.name AS name,
	programs.version AS version,
	programs.publisher AS publisher

FROM
	programs

JOIN
	agent
ON
	agent.id = programs.agent_id

JOIN
	system_info
ON
	system_info.agent_id = agent.id

JOIN
	os_version
ON
	os_version.agent_id = agent.id
AND
	os_version.platform = 'windows'
AND
	os_version.deleted_dt = 0

WHERE
	programs.deleted_dt = 0

ORDER BY
	programs.source,
	programs.name,
	agent.id

", rows);
			var stored = this.ratings();
			foreach (var row in rows) {
				var key = row.source + "\n" + row.name;
				if (stored.has_key(key)) {
					row.rating = stored.get(key);
				}
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''ProgramClass.classify''.
		 *
		 * @param request arguments ''iS'' are the rating and the row keys
		 * @return ok after ''program_class'' is updated
		 */
		public OLLMrpc.Response classify(OLLMrpc.Request request)
		{
			var rating = request.args.get(0).get_int();
			if (rating < 0 || rating > 4) {
				return this.fail("Unknown category");
			}
			var refs = this.string_list(request, 1);
			foreach (var key in refs) {
				if (key == "" || !key.contains("\n")) {
					return this.fail("The row has no source and name");
				}
				var safe = this.quote(key);
				string sql;
				if (rating < 1) {
					sql = @"DELETE FROM program_class WHERE ref = '$(safe)'";
				} else {
					sql = @"
INSERT INTO program_class (
	ref, rating
) VALUES (
	'$(safe)', $(rating)
)
ON CONFLICT(ref) DO UPDATE SET
	rating = $(rating)
";
				}
				string errmsg;
				if (Sqlite.OK != this.database.db.exec(sql, null, out errmsg)) {
					return this.fail(this.database.db.errmsg());
				}
			}
			this.database.backupDB();
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''MonitorSummary.list''.
		 *
		 * @return one row per check name
		 */
		public OLLMrpc.Response monitor_summary()
		{
			var rows = new Gee.ArrayList<Argus.Shared.SQV.MonitorSummary>();
			var query = new SQ.Query<Argus.Shared.SQV.MonitorSummary>(
				this.database, "monitor_check");
			query.selectQuery(@"

SELECT
	monitor_check.check_name AS check_name,
	COUNT(monitor_check.id) AS machine_count,
	SUM(
		CASE
			WHEN monitor_check.id IN (
				SELECT
					monitor_service.check_id
				FROM
					monitor_service
				WHERE
					monitor_service.enabled = -1
				AND
					monitor_service.deleted_dt = 0
			) THEN 0
			ELSE 1
		END
	) AS enabled_count

FROM
	monitor_check

WHERE
	monitor_check.deleted_dt = 0

GROUP BY
	monitor_check.check_name

ORDER BY
	monitor_check.check_name

", rows);
			var services = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			Argus.Shared.SQT.MonitorService.query(this.database).select(@"

WHERE
	check_id = 0
AND
	deleted_dt = 0

", services);
			foreach (var row in rows) {
				row.settings = new Argus.Shared.SQT.MonitorService();
				foreach (var service in services) {
					if (service.check_name != row.check_name) {
						continue;
					}
					row.settings = service;
					row.service_description = service.service_description;
				}
			}
			return this.ok(rows.size, rows);
		}

		/**
		 * ''MonitorSummary.assets''.
		 *
		 * @param request argument ''s'' is the check name
		 * @return the machines that offer that check
		 */
		public OLLMrpc.Response monitor_assets(OLLMrpc.Request request)
		{
			var name = this.quote(request.args.get(0).get_string());
			var rows = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();
			var query = new SQ.Query<Argus.Shared.SQV.MonitorAsset>(
				this.database, "monitor_check");
			query.selectQuery(@"

SELECT
	monitor_check.id AS check_id,
	monitor_check.agent_id AS agent_id,
	COALESCE(system_info.computer_name, '') AS view_computer_name,
	agent.parent_id AS view_parent_id,
	CASE
		WHEN agent.parent_id < 1 THEN ''
		WHEN (
			SELECT
				agent.id
			FROM
				agent
			WHERE
				agent.id = (
					SELECT
						agent.parent_id
					FROM
						agent
					WHERE
						agent.id = monitor_check.agent_id
				)
		) IS NULL THEN ''
		WHEN COALESCE((
			SELECT
				system_info.computer_name
			FROM
				system_info
			WHERE
				system_info.agent_id = agent.parent_id
			AND
				system_info.deleted_dt = 0
		), '') != '' THEN (
			SELECT
				system_info.computer_name
			FROM
				system_info
			WHERE
				system_info.agent_id = agent.parent_id
			AND
				system_info.deleted_dt = 0
		)
		WHEN COALESCE((
			SELECT
				agent.hostname
			FROM
				agent
			WHERE
				agent.id = (
					SELECT
						agent.parent_id
					FROM
						agent
					WHERE
						agent.id = monitor_check.agent_id
				)
		), '') != '' THEN (
			SELECT
				agent.hostname
			FROM
				agent
			WHERE
				agent.id = (
					SELECT
						agent.parent_id
					FROM
						agent
					WHERE
						agent.id = monitor_check.agent_id
				)
		)
		WHEN COALESCE((
			SELECT
				agent.requester
			FROM
				agent
			WHERE
				agent.id = (
					SELECT
						agent.parent_id
					FROM
						agent
					WHERE
						agent.id = monitor_check.agent_id
				)
		), '') != '' THEN (
			SELECT
				agent.requester
			FROM
				agent
			WHERE
				agent.id = (
					SELECT
						agent.parent_id
					FROM
						agent
					WHERE
						agent.id = monitor_check.agent_id
				)
		)
		ELSE CAST(agent.parent_id AS TEXT)
	END AS view_host,
	agent.hostname AS view_hostname,
	agent.requester AS view_requester,
	CASE
		WHEN monitor_check.id IN (
			SELECT
				monitor_service.check_id
			FROM
				monitor_service
			WHERE
				monitor_service.enabled = -1
			AND
				monitor_service.deleted_dt = 0
		) THEN -1
		ELSE 0
	END AS enabled,
	COALESCE(monitor_state.current_state, -1) AS current_state

FROM
	monitor_check

JOIN
	agent
ON
	agent.id = monitor_check.agent_id

LEFT JOIN
	system_info
ON
	system_info.agent_id = agent.id
AND
	system_info.deleted_dt = 0

LEFT JOIN
	monitor_state
ON
	monitor_state.agent_id = monitor_check.agent_id
AND
	monitor_state.service_id = (
		SELECT
			monitor_service.id
		FROM
			monitor_service
		WHERE
			monitor_service.check_id = 0
		AND
			monitor_service.agent_group_id = 0
		AND
			monitor_service.check_name = monitor_check.check_name
		AND
			monitor_service.deleted_dt = 0
	)
AND
	monitor_state.deleted_dt = 0

WHERE
	monitor_check.check_name = '$(name)'
AND
	monitor_check.deleted_dt = 0

ORDER BY
	view_hostname COLLATE NOCASE,
	view_computer_name COLLATE NOCASE,
	check_id

", rows);
			return this.ok(rows.size, rows);
		}

		/**
		 * ''MonitorService.save''.
		 *
		 * @param request arguments ''oo'' are the global settings and asset rows
		 * @return ok after the rows are stored
		 */
		public OLLMrpc.Response save_service(OLLMrpc.Request request)
		{
			var settings = request.args.get(0).get_object()
				as Argus.Shared.SQT.MonitorService;
			if (settings != null && settings.check_name != "") {
				var found = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
				var query = Argus.Shared.SQT.MonitorService.query(this.database);
				var name = this.quote(settings.check_name);
				query.select(@"

WHERE
	check_id = 0
AND
	check_name = '$(name)'
AND
	deleted_dt = 0

", found);
				var now = this.now();
				Argus.Shared.SQT.MonitorService row;
				if (found.size == 0) {
					row = new Argus.Shared.SQT.MonitorService() {
						check_id = 0,
						check_name = settings.check_name,
						added_dt = now
					};
				} else {
					row = found.get(0);
				}
				row.service_description = settings.service_description;
				row.check_interval_sec = settings.check_interval_sec;
				row.timeout_sec = settings.timeout_sec;
				row.retry_interval_sec = settings.retry_interval_sec;
				row.max_check_attempts = settings.max_check_attempts;
				row.anchor_dow = settings.anchor_dow;
				row.anchor_min = settings.anchor_min;
				row.enabled = settings.enabled < 1 ? 0 : 1;
				row.updated_dt = now;
				row.deleted_dt = 0;
				if (row.id < 1) {
					query.insert(row);
				} else {
					query.updateById(row);
				}
			}
			var assets = request.args.get(1).get_object()
				as Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>;
			if (assets != null) {
				var services = Argus.Shared.SQT.MonitorService.query(this.database);
				var now = this.now();
				foreach (var asset in assets) {
					var saved = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
					services.select(@"

WHERE
	check_id = $(asset.check_id)
AND
	deleted_dt = 0

", saved);
					if (asset.enabled == 0) {
						foreach (var row in saved) {
							row.deleted_dt = now;
							row.updated_dt = now;
							services.updateById(row);
						}
						continue;
					}
					if (saved.size == 0) {
						services.insert(new Argus.Shared.SQT.MonitorService() {
							check_id = asset.check_id,
							enabled = -1,
							added_dt = now
						});
						continue;
					}
					var row = saved.get(0);
					row.enabled = -1;
					row.updated_dt = now;
					services.updateById(row);
				}
			}
			this.database.backupDB();
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''MonitorService.machine''.
		 *
		 * @param request argument ''o'' is the machine override
		 * @return ok after the override is stored
		 */
		public OLLMrpc.Response save_machine_service(OLLMrpc.Request request)
		{
			var settings = request.args.get(0).get_object()
				as Argus.Shared.SQT.MonitorService;
			if (settings == null || settings.check_id < 1) {
				return new OLLMrpc.Response() {
					msg = "ok"
				};
			}
			var checks = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.database).select(@"

WHERE
	id = $(settings.check_id)
AND
	deleted_dt = 0

", checks);
			if (checks.size == 0) {
				return this.fail(
					"The machine check list has changed or contains invalid choices.");
			}
			var services = Argus.Shared.SQT.MonitorService.query(this.database);
			var saved = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			services.select(@"

WHERE
	check_id = $(settings.check_id)
AND
	deleted_dt = 0

", saved);
			var now = this.now();
			var row = saved.size == 0 ?
				new Argus.Shared.SQT.MonitorService() {
					check_id = settings.check_id,
					added_dt = now,
					enabled = 0
				} :
				saved.get(0);
			if (settings.check_interval_sec < 1) {
				row.service_description = "";
				row.check_interval_sec = 300;
				row.timeout_sec = 10;
				row.retry_interval_sec = 60;
				row.max_check_attempts = 3;
			} else {
				row.service_description = settings.service_description;
				row.check_interval_sec = settings.check_interval_sec;
				row.timeout_sec = settings.timeout_sec;
				row.retry_interval_sec = settings.retry_interval_sec;
				row.max_check_attempts = settings.max_check_attempts;
				row.anchor_dow = settings.anchor_dow;
				row.anchor_min = settings.anchor_min;
				row.enabled = settings.enabled == -1 ? -1 : 0;
			}
			row.check_name = "";
			row.updated_dt = now;
			row.deleted_dt = 0;
			if (row.id < 1) {
				services.insert(row);
			} else {
				services.updateById(row);
			}
			this.database.backupDB();
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''MonitorResolution.save''.
		 *
		 * @param request arguments ''sio'' are the check name, check id, and offers
		 * @return ok after those offers replace the previous ones
		 */
		public OLLMrpc.Response save_resolutions(OLLMrpc.Request request)
		{
			var name = request.args.get(0).get_string();
			var check_id = request.args.get(1).get_int();
			if (check_id < 1 && name == "") {
				return this.fail("check name is required");
			}
			var posted = request.args.get(2).get_object()
				as Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>;
			if (posted == null) {
				return new OLLMrpc.Response() {
					msg = "ok"
				};
			}
			var automatic = 0;
			foreach (var row in posted) {
				if (row.is_automatic) {
					automatic++;
				}
			}
			if (automatic > 1) {
				return this.fail("Only one resolution can run automatically.");
			}
			var query = Argus.Shared.SQT.MonitorResolution.query(this.database);
			var where = "check_name = '" + this.quote(name) + "' AND check_id = 0";
			if (check_id > 0) {
				where = "check_id = " + check_id.to_string();
			}
			var existing = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
			query.select(@"

WHERE
	$(where)
AND
	deleted_dt = 0

", existing);
			var now = this.now();
			foreach (var row in existing) {
				row.deleted_dt = now;
				row.updated_dt = now;
				query.updateById(row);
			}
			foreach (var row in posted) {
				row.id = 0;
				row.check_id = check_id;
				row.check_name = check_id > 0 ? "" : name;
				row.added_dt = now;
				row.updated_dt = now;
				row.deleted_dt = 0;
				query.insert(row);
			}
			this.database.backupDB();
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''MonitorCheck.check''.
		 *
		 * Accepted ids are returned. {@link rechecked} holds the current
		 * result for each, so the session can finish the spinner.
		 *
		 * @param request argument ''ai'' is the check ids
		 * @return the accepted ids
		 */
		public OLLMrpc.Response recheck(OLLMrpc.Request request)
		{
			this.rechecked = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			var ids = this.int_list(request, 0);
			if (ids.length == 0) {
				return new OLLMrpc.Response() {
					msg = "ok"
				};
			}
			var parts = new string[ids.length];
			for (var i = 0; i < ids.length; i++) {
				parts[i] = ids[i].to_string();
			}
			var id_list = string.joinv(", ", parts);
			var found = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.database).select(@"

WHERE
	id IN ($(id_list))
AND
	deleted_dt = 0

", found);
			if (found.size == 0) {
				return new OLLMrpc.Response() {
					msg = "ok"
				};
			}
			var states = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			Argus.Shared.SQT.MonitorState.query(this.database).selectQuery(@"

SELECT
	monitor_state.id,
	monitor_state.agent_id,
	monitor_state.service_id,
	monitor_check.id AS check_id,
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
	monitor_state.current_state,
	monitor_state.hard_state,
	monitor_state.plugin_output

FROM
	monitor_state

JOIN
	agent
ON
	agent.id = monitor_state.agent_id

LEFT JOIN
	system_info
ON
	system_info.agent_id = agent.id
AND
	system_info.deleted_dt = 0

LEFT JOIN
	agent AS parent_agent
ON
	parent_agent.id = agent.parent_id

LEFT JOIN
	system_info AS parent_system_info
ON
	parent_system_info.agent_id = parent_agent.id
AND
	parent_system_info.deleted_dt = 0

JOIN
	monitor_service
ON
	monitor_service.id = monitor_state.service_id

JOIN
	monitor_check
ON
	monitor_check.agent_id = monitor_state.agent_id
AND
	monitor_check.check_name = monitor_service.check_name

WHERE
	monitor_check.id IN ($(id_list))

", states);
			var accepted = new int[found.size];
			var n = 0;
			foreach (var check in found) {
				accepted[n] = (int) check.id;
				n++;
				Argus.Shared.SQT.MonitorState? match = null;
				foreach (var state in states) {
					if (state.check_id == check.id) {
						match = state;
						break;
					}
				}
				if (match == null) {
					match = new Argus.Shared.SQT.MonitorState() {
						check_id = check.id,
						agent_id = check.agent_id,
						current_state = (int) Argus.Shared.Monitoring.CheckStatus.OK
					};
				}
				this.rechecked.add(match);
			}
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("ai", accepted, n)
			};
		}

		/**
		 * Store a task and one target per agent.
		 *
		 * @param task the task to insert
		 * @param ids agent ids
		 * @param draft true keeps the task unapproved
		 * @return the new targets
		 */
		private OLLMrpc.Response store_task(
			Argus.Shared.SQT.Task? task,
			int[] ids,
			bool draft
		) {
			if (task == null) {
				return this.fail("invalid task");
			}
			if (task.command == "" && task.script_id < 1 && task.dist_version_id < 1) {
				return this.fail("invalid task");
			}
			var now = this.now();
			task.id = 0;
			task.is_draft = draft;
			task.completed = 0;
			if (task.scheduled == 0) {
				task.scheduled = now;
			}
			Argus.Shared.SQT.Task.query(this.database).insert(task);
			var created = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			var targets = Argus.Shared.SQT.TaskTarget.query(this.database);
			foreach (var agent_id in ids) {
				if (agent_id < 1) {
					continue;
				}
				var target = new Argus.Shared.SQT.TaskTarget() {
					task_id = task.id,
					agent_id = agent_id,
					scheduled = task.scheduled
				};
				targets.insert(target);
				created.add(target);
			}
			this.database.backupDB();
			return this.ok(created.size, created);
		}

		/**
		 * ''Task.create''.
		 *
		 * @param request argument ''o'' is the draft task
		 * @return the stored task
		 */
		public OLLMrpc.Response create_task(OLLMrpc.Request request)
		{
			var task = request.args.get(0).get_object() as Argus.Shared.SQT.Task;
			var reply = this.store_task(task, new int[0], true);
			if (reply.error != null || task == null) {
				return reply;
			}
			return this.one(task);
		}

		/**
		 * ''Task.target''.
		 *
		 * @param request arguments ''iai'' are the task id and agent ids
		 * @return the targets added to that task
		 */
		public OLLMrpc.Response target_task(OLLMrpc.Request request)
		{
			var task_id = request.args.get(0).get_int();
			var tasks = new Gee.ArrayList<Argus.Shared.SQT.Task>();
			Argus.Shared.SQT.Task.query(this.database).select(@"

WHERE
	id = $(task_id)

", tasks);
			if (tasks.size == 0) {
				return this.fail("unknown task");
			}
			var ids = this.int_list(request, 1);
			var created = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			var targets = Argus.Shared.SQT.TaskTarget.query(this.database);
			var scheduled = tasks.get(0).scheduled;
			foreach (var agent_id in ids) {
				if (agent_id < 1) {
					continue;
				}
				var target = new Argus.Shared.SQT.TaskTarget() {
					task_id = task_id,
					agent_id = agent_id,
					scheduled = scheduled
				};
				targets.insert(target);
				created.add(target);
			}
			this.database.backupDB();
			return this.ok(created.size, created);
		}

		/**
		 * ''Task.submit''.
		 *
		 * @param request arguments ''oaib'' are the task, agent ids, and a watch flag
		 * @return the created targets
		 */
		public OLLMrpc.Response submit_task(OLLMrpc.Request request)
		{
			var task = request.args.get(0).get_object() as Argus.Shared.SQT.Task;
			var ids = this.int_list(request, 1);
			return this.store_task(task, ids, false);
		}

		/**
		 * ''Task.approve''.
		 *
		 * @param request arguments ''ib'' are the task id and the approve flag
		 * @return ok
		 */
		public OLLMrpc.Response approve_task(OLLMrpc.Request request)
		{
			var task_id = request.args.get(0).get_int();
			var flag = request.args.get(1);
			var approve = flag.holds(typeof(bool)) ?
				flag.get_boolean() : flag.get_int() != 0;
			var tasks = new Gee.ArrayList<Argus.Shared.SQT.Task>();
			var query = Argus.Shared.SQT.Task.query(this.database);
			query.select(@"

WHERE
	id = $(task_id)

", tasks);
			if (tasks.size == 0) {
				return this.fail("unknown task");
			}
			var task = tasks.get(0);
			task.is_draft = !approve;
			if (approve) {
				task.approved_by = 1;
			}
			task.completed = 0;
			query.updateById(task);
			this.database.backupDB();
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''Task.logs''.
		 *
		 * @param request argument ''i'' is the target id
		 * @return stdout, stderr, and stdin text
		 */
		public OLLMrpc.Response task_logs(OLLMrpc.Request request)
		{
			var target_id = request.args.get(0).get_int();
			var targets = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			Argus.Shared.SQT.TaskTarget.query(this.database).select(@"

WHERE
	id = $(target_id)

", targets);
			if (targets.size == 0) {
				return this.fail("unknown target");
			}
			var tasks = new Gee.ArrayList<Argus.Shared.SQT.Task>();
			var task_id = targets.get(0).task_id;
			Argus.Shared.SQT.Task.query(this.database).select(@"

WHERE
	id = $(task_id)

", tasks);
			var command = tasks.size == 0 ? "" : tasks.get(0).command;
			var name = tasks.size == 0 ? "task" : tasks.get(0).name;
			string[] parts = {
				name + "\n" + command + "\nfinished\n",
				"",
				command + "\n"
			};
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("as", parts)
			};
		}

		/**
		 * ''Task.watch''.
		 *
		 * @param request argument ''i'' is the target id
		 * @return that target
		 */
		public OLLMrpc.Response watch_task(OLLMrpc.Request request)
		{
			var target_id = request.args.get(0).get_int();
			var targets = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			Argus.Shared.SQT.TaskTarget.query(this.database).select(@"

WHERE
	id = $(target_id)

", targets);
			if (targets.size == 0) {
				return this.fail("unknown target");
			}
			return this.one(targets.get(0));
		}

		/**
		 * ''Agent.remove''. The sample machines stay in the company.
		 *
		 * @param request ignored
		 * @return ok
		 */
		public OLLMrpc.Response remove_agent(OLLMrpc.Request request)
		{
			if (request.args.get(0).get_int() < 1) {
				return this.fail("agent id is required");
			}
			return new OLLMrpc.Response() {
				msg = "ok"
			};
		}

		/**
		 * ''Offering.has_argusrm_dns''.
		 *
		 * @return true. The sample company pretends the name is set
		 * so bulk registration can open
		 */
		public OLLMrpc.Response offering_dns()
		{
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("b", true)
			};
		}

		/**
		 * ''Offering.open'' for the six-digit window.
		 *
		 * Bulk registration is answered on the session.
		 * This is the bind failure the PIN window already shows.
		 *
		 * @return that failure
		 */
		public OLLMrpc.Response offering_open()
		{
			return this.fail("registration socket did not bind");
		}

		/**
		 * Take control. There is no desktop stream in the sample company.
		 *
		 * @return the machine-down state the desktop button already shows
		 */
		public OLLMrpc.Response relay()
		{
			return this.fail(Argus.Rdp.State.RETRY_MACHINE_DOWN.to_string());
		}
	}
}
