# Android demo answers sample calls on the local database
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Close the offline-demo ticket. The boot path is done.
- 🔷 Open a new ticket for the dummy RPC that serves the dummy data.
- 🔷 Put the proposed code for that RPC in the new ticket.
- 🔷 Demo methods go in a demo class. Do not add methods to the shared classes for the demo.
- 🔷 The demo does not edit existing code.

### Success scenario

- Machines lists the three North Pier Books rows. Ids 1 and 2 are connected. Id 3 is not.
- The machines grid, opened with the join flag, shows each host's operating system, package status, and logged-in user from the seed.
- Debian packages for the office and the stock machine are the seeded rows. The stock nginx and openssl rows carry the package-update time. With no apt catalog, each package is a leaf.
- Windows programs on the till are North Pier Till, LibreOffice, and Microsoft Edge.
- Active Issues lists the stock disk critical row and the stock load warning. Swap on the office machine is absent because the seed forces it off.
- The office machine's check list includes swap, forced off.
- Turning that swap check on deletes the `enabled` -1 override and leaves the global swap row. The page shows swap on. No `agent.monitor_refresh` is sent.
- The tasks page lists the three seeded targets. The office and till targets are connected. The stock target is not.
- `Task.list` returns the three tasks.
- `Offering.*`, `Relay.*`, `Command.*`, `ScriptRepository.clone`, `ScriptRepository.pull`, `Agent.remove`, and `MonitorCheck.check` come back unavailable. No new RPC name is added.
- A live company still uses `TlsSession`. The demo session never calls `Request.dispatch`.

### Current behavior

- What you said
  - The boot ticket should be closed, and the dummy RPC should be a new ticket with the code to implement it.
- Outcome
  - An unconfigured Android start opens Demo company.
  - `Demo.Session.call` throws `METHOD_NOT_FOUND` for every method, including `Agent.list`.
  - Pages that load on open fail with `No demo handler for` plus the method name.

### Codebase observed behavior

- [`controller/android/Demo/Session.vala`](../../controller/android/Demo/Session.vala) connects locally and then rejects every call.

```vala
			throw new OLLMrpc.RpcErrorCode.METHOD_NOT_FOUND(
				"No demo handler for " + request.method);
```

- [`controller/android/Demo/Setup.vala`](../../controller/android/Demo/Setup.vala) constructs that session with no database argument. The sample database is `Setup.database`.
- [`shared/Agent.vala`](../../shared/Agent.vala) `user` reads `request.connection.cert_fingerprint` before any query. `Request.reply` writes through `request.connection`. A demo request has no connection, so the live list methods cannot be called.
- [`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala), [`shared/OSQuery/DebPackages.vala`](../../shared/OSQuery/DebPackages.vala), and [`shared/OSQuery/Programs.vala`](../../shared/OSQuery/Programs.vala) hold the list queries and are already in the Android controller. Each one checks `Agent.is_a_controller` and replies through the connection.
- [`server/SQT/Agent.vala`](../../server/SQT/Agent.vala), [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala), and [`server/SQT/Task.vala`](../../server/SQT/Task.vala) hold the other queries. [`meson.build`](../../meson.build) does not build `server/` for Android.
- [`controller/store/Agent.vala`](../../controller/store/Agent.vala) calls `Agent.list` with argument `i` `0`.
- [`controller/store/SystemInfo.vala`](../../controller/store/SystemInfo.vala) calls `SystemInfo.list` with `ib` agent `0` and join `true`.
- [`controller/store/DebPackages.vala`](../../controller/store/DebPackages.vala) and [`controller/store/Programs.vala`](../../controller/store/Programs.vala) call `list` with `ii` agent id and since.
- [`controller/store/Monitoring/Issues.vala`](../../controller/store/Monitoring/Issues.vala) calls `MonitorCheck.issues` with no arguments.
- [`controller/store/Monitoring/AgentChecks.vala`](../../controller/store/Monitoring/AgentChecks.vala) calls `MonitorCheck.list` with `i` and `MonitorCheck.enable` with `aii`.
- [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala) calls `Task.all_targets` with no arguments.
- `connected` is not a column. The live agent and task handlers set it from open sockets.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ Phase 1 — Answer the sample calls from the demo database

- Do not link `server/`. Do not register or unregister handlers. Do not call `Request.dispatch`, `Agent.user`, or `request.reply`.
- Do not edit `shared/` or `server/`. `SystemInfo`, `DebPackages`, `Programs`, and the server classes stay as they are.
- New handlers are methods on the new file `controller/android/Demo/Rows.vala`. That file reads `Setup.database` and returns the reply. `connected` is true for ids 1 and 2.
- Every query is written for the seed. None of them is a copy of a live list.
- `MonitorCheck.enable` deletes or writes the override and does not send `agent.monitor_refresh`. The check page already updates its row from the reply.
- Any other method throws the existing unavailable error.


##### `controller/android/Demo/Rows.vala`

#### Add — demo call handlers

New file. Nothing to remove. Compiled only on Android, same copyright header as `controller/android/Demo/Session.vala`. It reads `Setup.database`. It does not reply on a connection. Each query selects the seed columns the page shows.

```vala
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
		 * @param database the demo database
		 */
		public Rows(SQ.Database database)
		{
			this.database = database;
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
			var where = "deb_packages.agent_id IN (SELECT id FROM agent)";
			if (agent_id > 0) {
				where = "deb_packages.agent_id = " + agent_id.to_string();
			}
			var columns = string.joinv(", ", query.getColsExcept(null, "deb_packages."));
			query.selectQuery(@"

SELECT
	$(columns),
	COALESCE(package_updates.since, 0) AS update_since,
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
			return this.ok(rows.size, rows);
		}

		/**
		 * ''MonitorCheck.issues''.
		 *
		 * @return the non-OK enabled checks
		 */
		public OLLMrpc.Response issues()
		{
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			Argus.Shared.SQT.MonitorState.query(this.database).selectQuery(@"

SELECT
	monitor_state.id,
	monitor_state.agent_id,
	monitor_state.service_id,
	monitor_check.id AS check_id,
	agent.hostname AS view_machine,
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
	monitor_state.current_state > $((int) Argus.Shared.Monitoring.CheckStatus.OK)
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
	agent.hostname AS view_machine,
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
	}
}
```

##### `controller/android/Demo/Session.vala`

`connect` and `disconnect` stay.

#### Remove

```vala
		/**
		 * Disconnected until {@link connect}.
		 */
		public Session()
		{
			base("", "", "");
		}
```

#### Replace with — store the demo database

```vala
		/**
		 * Demo database. Set by {@link Setup}.
		 */
		public SQ.Database database { get; private set; }

		/**
		 * @param database the demo database
		 */
		public Session(SQ.Database database)
		{
			base("", "", "");
			this.database = database;
		}
```

#### Remove

```vala
		/**
		 * No sample call is implemented yet.
		 *
		 * @param request the controller call
		 * @return nothing; unavailable methods throw
		 */
		public override async OLLMrpc.Response call(
			OLLMrpc.Request request
		) throws GLib.Error {
			GLib.Idle.add(() => {
				this.call.callback();
				return GLib.Source.REMOVE;
			});
			yield;
			if (!this.connected) {
				throw new OLLMrpc.RpcErrorCode.NOT_CONNECTED(
					"The demo is disconnected.");
			}
			throw new OLLMrpc.RpcErrorCode.METHOD_NOT_FOUND(
				"No demo handler for " + request.method);
		}
```

#### Replace with — answer the sample calls

```vala
		/**
		 * Answer a sample call, or throw when the method is not served.
		 *
		 * @param request the controller call
		 * @return the local reply
		 */
		public override async OLLMrpc.Response call(
			OLLMrpc.Request request
		) throws GLib.Error {
			GLib.Idle.add(() => {
				this.call.callback();
				return GLib.Source.REMOVE;
			});
			yield;
			if (!this.connected) {
				throw new OLLMrpc.RpcErrorCode.NOT_CONNECTED(
					"The demo is disconnected.");
			}
			var rows = new Rows(this.database);
			switch (request.method) {
				case "Agent.list":
					return rows.agents(request);

				case "SystemInfo.list":
					return rows.system_info(request);

				case "DebPackages.list":
					return rows.deb_packages(request);

				case "Programs.list":
					return rows.programs(request);

				case "MonitorCheck.issues":
					return rows.issues();

				case "MonitorCheck.list":
					return rows.checks(request);

				case "MonitorCheck.enable":
					return rows.enable(request);

				case "Task.list":
					return rows.tasks();

				case "Task.all_targets":
					return rows.targets();

				default:
					throw new OLLMrpc.RpcErrorCode.METHOD_NOT_FOUND(
						"No demo handler for " + request.method);
			}
		}
```

##### `controller/android/Demo/Setup.vala`

Inside `open_unconfigured`.

#### Remove

```vala
			var session = new Session();
```

#### Replace with — pass the demo database into the session

```vala
			var session = new Session(this.database);
```

##### `controller/meson.build`

#### Add — compile Rows on Android

Inside the Android `sources += files(` list, after `android/Demo/Session.vala`.

```vala
		'android/Demo/Rows.vala',
```

#### ✔️ Phase 2 — Demo Mode on Linux and Windows

- The Companies list includes **Demo Mode** on Linux, Windows, and Android. Connect opens the sample company on the local session. It is not a saved server and it is not probed.
- With no saved company, Linux and Windows show Demo Mode beside Add a connection. Android still opens the sample company immediately.
- `Demo/Session.vala` and `Demo/Rows.vala` are compiled on every controller. Android keeps its own `Setup`.

### LLM

- ✅ 2026-12-15: User confirmed closed.
- ℹ️ 2026-12-14: Split from 2026-12-13-CLOSED-android-offline-demo.md. That report is the boot path. This report is the calls.
- ✔️ 2026-12-14: Phase 1 applied. `controller/Demo/Rows.vala` answers the sample calls. `Session` stores the demo database and switches on the method. `Setup` passes `this.database`.
- ✔️ 2026-12-14: Phase 2 applied. Demo Mode is a Companies row and a startup choice on Linux and Windows. Session and Rows are shared. Android Setup still opens that company when nothing is saved.
- 🚫 Do not add `listed`, or any other demo method, on `SystemInfo`, `DebPackages`, or `Programs`.
- 🚫 Do not edit `shared/` or `server/` for the demo.
- ℹ️ Every query in `Rows` is written for the seed. None of them is a copy of a live list, and the program query has no certificate blacklist. The handlers live in `Rows` because `server/` is not in the Android build and `list` replies on a connection the demo does not have.
- ℹ️ Ids 1 and 2 connected is the sample rule from the seed. It is not read from a socket.
- ℹ️ `MonitorCheck.enable` does not emit `event.osquery`. The check page writes the tick from the reply before the call returns.
- ℹ️ The seed fills users, groups, scripts, repositories, resolutions, distributables, apt package names, and program categories. `Rows` answers the controller lists and the button calls that read or change that database: catalogs, machines, depends, the program matrix, classify, monitor save, recheck, tasks, and logs.
- ℹ️ `OsVersion.list` and `OsReleases.list` return the seed rows. Package updated, added, updated, released, end of life, and the release updated time are filled. `Uptime.list` and `CpuInfo.list` return the seed so the machine page can finish.
- ℹ️ Take control replies with the machine-down state. Registration replies that the registration socket did not bind. Those two need a live server. `Agent.remove` leaves the three sample machines in place.
- ℹ️ The existing Android Pixie build still stops in `Bootstrap.vala` on `allow_resume` and `allow_reconnect`. That is outside this report.
- 🚫 Do not register these methods on `Request`, and do not point the demo session at `Request.dispatch`.
