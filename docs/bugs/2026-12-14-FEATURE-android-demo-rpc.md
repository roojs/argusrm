# Android demo answers sample calls on the local database
**Status:** ⏳

### User decisions required

- 💩 Approve **Proposed fix** before the demo call handlers are written.

### User reported

- 🔷 Close the offline-demo ticket. The boot path is done.
- 🔷 Open a new ticket for the dummy RPC that serves the dummy data.
- 🔷 Put the proposed code for that RPC in the new ticket.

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

#### Phase 1 — Answer the sample calls from the demo database

- Do not link `server/`. Do not register or unregister handlers. Do not call `Request.dispatch`, `Agent.user`, or `request.reply`.
- Shared list queries move into a `listed` method that takes the database. The live `list` method keeps the controller check and the reply, and calls `listed` on its own database. The demo calls `listed` on `Setup.database`.
- Agent, monitor, and task queries are copied into `controller/android/Demo/Rows.vala` because those classes are not in the Android build. `connected` is true for ids 1 and 2.
- `MonitorCheck.enable` deletes or writes the override and does not send `agent.monitor_refresh`. The check page already updates its row from the reply.
- Any other method throws the existing unavailable error.

##### `shared/OSQuery/SystemInfo.vala`

#### Replace with — list uses listed

Replace `list` so the query lives in `listed`.

```vala
		public void list(OLLMrpc.Request request, int agent_id, bool join)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = SystemInfo.listed(SystemInfo.db, agent_id, join);
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}
```

#### Add — listed runs the current query on the given database

New method directly above `list`. The body is the current query, with `db` instead of `SystemInfo.db`.

```vala
		/**
		 * Joined or plain system rows.
		 *
		 * @param db database to read
		 * @param agent_id one agent, or below 1 for every agent
		 * @param join true to add the operating-system columns
		 * @return the rows, empty when none match
		 */
		public static Gee.ArrayList<SystemInfo> listed(
			SQ.Database db,
			int agent_id,
			bool join
		) {
			var rows = new Gee.ArrayList<SystemInfo>();
			var query = SystemInfo.query(db);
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
							COALESCE(os_version.version, '')) as operating_system,
						CAST(os_version.major AS TEXT) as major,
						CAST(os_version.minor AS TEXT) as minor,
						CAST(os_version.patch AS TEXT) as patch,
						os_version.build as build,
						os_version.platform as platform,
						os_version.platform_like as platform_like,
						os_version.codename as codename,
						os_version.arch as arch,
						COALESCE(os_version.reboot_required, 0) as reboot_required,
						COALESCE((
							SELECT MAX(updated)
							FROM os_releases
							WHERE platform = os_version.platform
						), 0) as os_updated,
						CASE
							WHEN os_releases.id IS NULL THEN -1
							WHEN os_releases.eol != '' AND os_releases.eol < date('now') THEN 0
							WHEN (
								SELECT MAX(released)
								FROM os_releases
								WHERE platform = os_version.platform
								AND released <= date('now')
							) > os_releases.released THEN 2
							ELSE 1
						END as os_status,
						COALESCE(os_releases.eol, '') as os_eol,
						COALESCE((
							SELECT version
							FROM os_releases
							WHERE platform = os_version.platform
							AND released <= date('now')
							ORDER BY released DESC
							LIMIT 1
						), '') as os_latest,
						COALESCE(os_version.pkgs_updated, 0) as pkgs_updated,
						(
							SELECT COUNT(*)
							FROM package_updates
							WHERE package_updates.agent_id = system_info.agent_id
						) as pkgs_updates,
						CASE
							WHEN os_version.id IS NULL OR os_version.pkgs_updated = 0 THEN -1
							WHEN EXISTS (
								SELECT 1
								FROM package_updates
								WHERE package_updates.agent_id = system_info.agent_id
							) THEN 0
							ELSE 1
						END as pkgs_status,
						COALESCE((
							SELECT GROUP_CONCAT(DISTINCT logged_in_users.user)
							FROM logged_in_users
							WHERE logged_in_users.agent_id = system_info.agent_id
							AND logged_in_users.agent_id IN (SELECT id FROM agent)
							AND logged_in_users.user != ''
							AND LOWER(logged_in_users.user) NOT IN ('login', 'reboot', 'runlevel')
							AND logged_in_users.deleted_dt = 0
						), '') as logged_in_users
					FROM 
						system_info
					LEFT JOIN 
						os_version
					ON 
						os_version.agent_id = system_info.agent_id
						AND os_version.deleted_dt = 0
						AND os_version.agent_id IN (SELECT id FROM agent)
					LEFT JOIN
						os_releases
					ON
						os_releases.platform = os_version.platform
						AND os_releases.major = os_version.major
						AND os_releases.minor = os_version.minor
					WHERE
						$(where)
					", rows);
			}
			return rows;
		}
```

##### `shared/OSQuery/DebPackages.vala`

#### Replace with — list uses listed

Replace `list` so the query lives in `listed`.

```vala
		public void list(OLLMrpc.Request request, int agent_id, int since)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = DebPackages.listed(DebPackages.db, agent_id, since);
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}
```

#### Add — listed runs the current query on the given database

New method directly above `list`. The body is the current query, with `db` instead of `DebPackages.db`.

```vala
		/**
		 * Debian package rows for one agent or the fleet.
		 *
		 * @param db database to read
		 * @param agent_id one agent, or below 1 for every agent
		 * @param since only rows touched after this unix time, or 0 for all
		 * @return the rows, empty when none match
		 */
		public static Gee.ArrayList<DebPackages> listed(
			SQ.Database db,
			int agent_id,
			int since
		) {
			var rows = new Gee.ArrayList<DebPackages>();
			var query = new SQ.Query<DebPackages>(db, "deb_packages");
			if (since > 0 && agent_id > 0) {
				query.select("""
					WHERE
						agent_id = %d
					AND
						agent_id IN (SELECT id FROM agent)
					AND
						(
							added_dt > %d
						OR
							updated_dt > %d
						OR
							deleted_dt > %d
						)
					""".printf(agent_id, since, since, since), rows);
			}
			if (since > 0 && agent_id <= 0) {
				query.select("""
					WHERE
						agent_id IN (SELECT id FROM agent)
					AND
						(
							added_dt > %d
						OR
							updated_dt > %d
						OR
							deleted_dt > %d
						)
					""".printf(since, since, since), rows);
			}
			if (since <= 0 && agent_id > 0) {
				query.selectQuery("""
					SELECT
						%s,
						COALESCE(package_updates.since, 0) AS update_since,
						COALESCE(apt_explicit_install.installed_dt, 0) AS installed_dt,
						CASE
							WHEN apt_explicit_install.name IS NULL THEN 0
							ELSE 1
						END AS explicit,
						CASE
							WHEN depended.name IS NULL THEN 1
							ELSE 0
						END AS leaf
					FROM
						deb_packages
					LEFT JOIN
						package_updates
					ON
						package_updates.agent_id = deb_packages.agent_id
					AND
						package_updates.name = deb_packages.name
					LEFT JOIN
						apt_explicit_install
					ON
						apt_explicit_install.agent_id = deb_packages.agent_id
					AND
						apt_explicit_install.name = deb_packages.name
					LEFT JOIN (
						SELECT DISTINCT
							child.name AS name
						FROM (
							SELECT
								apt_url.id AS apt_url_id
							FROM
								apt_sources_catalog
							JOIN
								apt_url
							ON
								apt_url.url_key = apt_sources_catalog.url_key
							WHERE
								apt_sources_catalog.agent_id = %d
						) AS source
						JOIN
							apt_pkg_depends
						ON
							apt_pkg_depends.apt_url_id = source.apt_url_id
						JOIN
							apt_pkg AS parent
						ON
							parent.id = apt_pkg_depends.pkg_id
						JOIN
							deb_packages AS needed
						ON
							needed.agent_id = %d
						AND
							needed.name = parent.name
						AND
							needed.deleted_dt = 0
						JOIN
							apt_pkg AS child
						ON
							child.id = apt_pkg_depends.depends_pkg_id
					) AS depended
					ON
						depended.name = deb_packages.name
					WHERE
						deb_packages.agent_id = %d
					AND
						deb_packages.deleted_dt = 0
					""".printf(
						string.joinv(", ", query.getColsExcept(null, "deb_packages.")),
						agent_id,
						agent_id,
						agent_id), rows);
			}
			if (since <= 0 && agent_id <= 0) {
				query.selectQuery("""
					SELECT
						deb_packages.name AS name,
						GROUP_CONCAT(DISTINCT NULLIF(deb_packages.arch, '')) AS arch,
						GROUP_CONCAT(DISTINCT NULLIF(deb_packages.section, '')) AS section,
						GROUP_CONCAT(DISTINCT NULLIF(deb_packages.priority, '')) AS priority,
						GROUP_CONCAT(DISTINCT NULLIF(deb_packages.source, '')) AS source,
						GROUP_CONCAT(DISTINCT NULLIF(deb_packages.maintainer, '')) AS maintainer,
						MIN(deb_packages.version || '-' || deb_packages.revision) AS min_version,
						MAX(deb_packages.version || '-' || deb_packages.revision) AS max_version,
						MAX(deb_packages.size) AS max_size,
						COUNT(DISTINCT deb_packages.agent_id) AS installed,
						COALESCE(pkg_updates.update_since, 0) AS update_since,
						MAX(
							CASE
								WHEN explicit_names.name IS NULL THEN 0
								ELSE 1
							END
						) AS explicit,
						MAX(
							CASE
								WHEN leaf_names.name IS NULL THEN 0
								ELSE 1
							END
						) AS leaf
					FROM
						deb_packages
					LEFT JOIN (
						SELECT
							name,
							MIN(since) AS update_since
						FROM
							package_updates
						WHERE
							agent_id IN (SELECT id FROM agent)
						GROUP BY
							name
					) AS pkg_updates
					ON
						pkg_updates.name = deb_packages.name
					LEFT JOIN (
						SELECT DISTINCT
							deb_packages.name AS name
						FROM
							apt_explicit_install
						JOIN
							deb_packages
						ON
							deb_packages.agent_id = apt_explicit_install.agent_id
						AND
							deb_packages.name = apt_explicit_install.name
						AND
							deb_packages.deleted_dt = 0
						WHERE
							deb_packages.agent_id IN (SELECT id FROM agent)
					) AS explicit_names
					ON
						explicit_names.name = deb_packages.name
					LEFT JOIN (
						SELECT DISTINCT
							installed.name AS name
						FROM
							deb_packages AS installed
						LEFT JOIN (
							SELECT DISTINCT
								source.agent_id AS agent_id,
								child.name AS name
							FROM (
								SELECT
									apt_sources_catalog.agent_id AS agent_id,
									apt_url.id AS apt_url_id
								FROM
									apt_sources_catalog
								JOIN
									apt_url
								ON
									apt_url.url_key = apt_sources_catalog.url_key
								WHERE
									apt_sources_catalog.agent_id IN (
										SELECT
											id
										FROM
											agent
									)
							) AS source
							JOIN
								apt_pkg_depends
							ON
								apt_pkg_depends.apt_url_id = source.apt_url_id
							JOIN
								apt_pkg AS parent
							ON
								parent.id = apt_pkg_depends.pkg_id
							JOIN
								deb_packages AS needed
							ON
								needed.agent_id = source.agent_id
							AND
								needed.name = parent.name
							AND
								needed.deleted_dt = 0
							JOIN
								apt_pkg AS child
							ON
								child.id = apt_pkg_depends.depends_pkg_id
						) AS depended
						ON
							depended.agent_id = installed.agent_id
						AND
							depended.name = installed.name
						WHERE
							installed.deleted_dt = 0
						AND
							installed.agent_id IN (SELECT id FROM agent)
						AND
							depended.name IS NULL
					) AS leaf_names
					ON
						leaf_names.name = deb_packages.name
					WHERE
						deb_packages.deleted_dt = 0
					AND
						deb_packages.agent_id IN (SELECT id FROM agent)
					GROUP BY
						deb_packages.name
					ORDER BY
						deb_packages.name
					""", rows);
			}
			return rows;
		}
```

##### `shared/OSQuery/Programs.vala`

#### Replace with — list uses listed

Replace `list` so the query lives in `listed`.

```vala
		public void list(OLLMrpc.Request request, int agent_id, int since)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = Programs.listed(Programs.db, agent_id, since);
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}
```

#### Add — listed runs the current query on the given database

New method directly above `list`. The body is the current query, with `db` instead of `Programs.db`.

```vala
		/**
		 * Windows program rows for one agent or the fleet.
		 *
		 * @param db database to read
		 * @param agent_id one agent, or below 1 for every agent
		 * @param since only rows touched after this unix time, or 0 for all
		 * @return the rows, empty when none match
		 */
		public static Gee.ArrayList<Programs> listed(
			SQ.Database db,
			int agent_id,
			int since
		) {
			var rows = new Gee.ArrayList<Programs>();
			var query = new SQ.Query<Programs>(db, "programs");
			var id_text = agent_id.to_string();
			var since_text = since.to_string();
			// The check is the signing certificate hash. The two parents are
			// recorded by that hash. Both chain to Microsoft Root
			// Certificate Authority 2010. That root is not the check.
			// VirtualBox reaches it through Third Party Component CA 2014,
			// and Edge through Microsoft Code Signing PCA 2024.
			// Microsoft Windows Production PCA 2011
			// e8e95f0733a55e8bad7be0a1413ee23c51fcea64b3c8fa6a786935fddcc71961
			// Windows Production PCA 2023
			// 4f771e28419476af6791f116f65e963812ee85f841a8184e85f592ba3d51a4bf
			// Microsoft Windows, Production PCA 2011. Every source.
			// https://www.joesandbox.com/analysis/1772502/1/html
			// 1308aad34660d785a76b7360c31308d8835cf5721c364a6f5aedcba85eb5b3de
			// Microsoft Windows Publisher, same issuer
			// 12ff747d652cc79a2079377aa26a15c2e22951cc2108a9e9074e971ec5d2ad50
			// Defender early-launch driver
			// 836c0b480b54147739746cf07a5ec97aa98644e5883e8c1c71ee463d369361f1
			// Microsoft Windows, Production PCA 2011.
			// https://www.virustotal.com/gui/file/8aff1d47aa7c26ebaea9ad9df102c090fe99c9847a8c832ca95e05e5feb1793f
			// e866d202865ed3d83c35dff4cde3a2d0fc1d2b17c084e8b26dd0ca28a8c75cfb
			// Microsoft Windows, Production PCA 2011. Every source.
			// https://www.virustotal.com/gui/file/BDB69D9590F69A4883D62153CCA935D4A02CE435CAD31CFE45C9D1B7A119DA3D
			// aec8b67481dfcd2b03398cf9c9439e80ef3e75d407fb0753f9e6c548bc3b5eff
			// Microsoft Windows, Production PCA 2011. Every source.
			// https://www.virustotal.com/gui/file/8efadea41916b544e3d93362c28437ab21aae978f1a3f5fa019ff4601f8a1af7
			// 2724aeb0c497bf5fd732958120d1ae3341cfd252ab1680de03d10503abc666c1
			// Microsoft Windows, Production PCA 2011. ntoskrnl.exe.
			// https://www.joesandbox.com/analysis/1325053/0/html
			// 1721693d3e23c7abf800ae7b86654ed86dceab48c530a57c00d24ef23ff7407e
			// Microsoft Windows, Production PCA 2011.
			// https://fixdlls.com/microsoft-windows-sac-events.dll
			// 2d7ffce2c256016291b67285456aa8da779d711bbf8e6b85c212a157ddfbe77e
			// Microsoft Windows, Production PCA 2011. Service.
			// https://www.virustotal.com/gui/file/1b2e87173c58fe610388ec8e3f8332f7c3be91bef9174c3b0cf48ae10ab446d3
			// bb91b9f1a11556a6556a804d0b5c984c3d1281a04dc918ab7b0a90d8b0747fde
			// Microsoft Windows, Production PCA 2011. Every source.
			// https://www.virustotal.com/gui/file/6ebddb32ac973437f46fcf27a6df143f313e2c03d402b84ad4716e88586e45c0
			// 2900fdf0659d3418d6f6f486bb85aebb18b7b65d900ebab1a6845944b50766f8
			// Microsoft Corporation, Code Signing PCA 2024. Every source.
			// https://www.virustotal.com/gui/file/828c33586d7308ccfeee4e03ed121ae11514bd5caa73831125995e2f26372954
			// c30b441672c82883d92eddac6d24cb57e9960bda4486c7fb5865e74157f35850
			// Microsoft Corporation, Code Signing PCA 2024. Every source.
			// https://www.virustotal.com/gui/file/a02e26c3dd19122759058b0dce218d56fd457b032a5f71b4a848de50e4bca4c5
			// d33927e4dda9b91def9f8ed282549a49217ed8cacf54577a690963cbc5eff3ed
			if (since > 0 && agent_id > 0) {
				query.select(@"
					WHERE
						agent_id = $(id_text)
					AND
						system_component != '1'
					AND
						source != 'startup'
					AND NOT (
						source = 'service'
						AND signing_result = 'Valid'
						AND lower(signer_cert_sha256) IN (
							'1308aad34660d785a76b7360c31308d8835cf5721c364a6f5aedcba85eb5b3de',
							'12ff747d652cc79a2079377aa26a15c2e22951cc2108a9e9074e971ec5d2ad50',
							'836c0b480b54147739746cf07a5ec97aa98644e5883e8c1c71ee463d369361f1',
							'e866d202865ed3d83c35dff4cde3a2d0fc1d2b17c084e8b26dd0ca28a8c75cfb',
							'aec8b67481dfcd2b03398cf9c9439e80ef3e75d407fb0753f9e6c548bc3b5eff',
							'2724aeb0c497bf5fd732958120d1ae3341cfd252ab1680de03d10503abc666c1',
							'1721693d3e23c7abf800ae7b86654ed86dceab48c530a57c00d24ef23ff7407e',
							'2d7ffce2c256016291b67285456aa8da779d711bbf8e6b85c212a157ddfbe77e',
							'2900fdf0659d3418d6f6f486bb85aebb18b7b65d900ebab1a6845944b50766f8',
							'bb91b9f1a11556a6556a804d0b5c984c3d1281a04dc918ab7b0a90d8b0747fde'
						)
					)
					AND NOT (
						signing_result = 'Valid'
						AND lower(signer_cert_sha256) IN (
							'1308aad34660d785a76b7360c31308d8835cf5721c364a6f5aedcba85eb5b3de',
							'aec8b67481dfcd2b03398cf9c9439e80ef3e75d407fb0753f9e6c548bc3b5eff',
							'2724aeb0c497bf5fd732958120d1ae3341cfd252ab1680de03d10503abc666c1',
							'2900fdf0659d3418d6f6f486bb85aebb18b7b65d900ebab1a6845944b50766f8',
							'c30b441672c82883d92eddac6d24cb57e9960bda4486c7fb5865e74157f35850',
							'd33927e4dda9b91def9f8ed282549a49217ed8cacf54577a690963cbc5eff3ed'
						)
					)
					AND NOT (
						source = 'appx'
						AND signing_result = 'NoExecutable'
					)
					AND
						(
							added_dt > $(since_text)
						OR
							updated_dt > $(since_text)
						OR
							deleted_dt > $(since_text)
						)
					", rows);
			}
			if (since > 0 && agent_id <= 0) {
				query.select(@"
					WHERE
						agent_id IN (SELECT id FROM agent)
					AND
						system_component != '1'
					AND
						source != 'startup'
					AND NOT (
						source = 'service'
						AND signing_result = 'Valid'
						AND lower(signer_cert_sha256) IN (
							'1308aad34660d785a76b7360c31308d8835cf5721c364a6f5aedcba85eb5b3de',
							'12ff747d652cc79a2079377aa26a15c2e22951cc2108a9e9074e971ec5d2ad50',
							'836c0b480b54147739746cf07a5ec97aa98644e5883e8c1c71ee463d369361f1',
							'e866d202865ed3d83c35dff4cde3a2d0fc1d2b17c084e8b26dd0ca28a8c75cfb',
							'aec8b67481dfcd2b03398cf9c9439e80ef3e75d407fb0753f9e6c548bc3b5eff',
							'2724aeb0c497bf5fd732958120d1ae3341cfd252ab1680de03d10503abc666c1',
							'1721693d3e23c7abf800ae7b86654ed86dceab48c530a57c00d24ef23ff7407e',
							'2d7ffce2c256016291b67285456aa8da779d711bbf8e6b85c212a157ddfbe77e',
							'2900fdf0659d3418d6f6f486bb85aebb18b7b65d900ebab1a6845944b50766f8',
							'bb91b9f1a11556a6556a804d0b5c984c3d1281a04dc918ab7b0a90d8b0747fde'
						)
					)
					AND NOT (
						signing_result = 'Valid'
						AND lower(signer_cert_sha256) IN (
							'1308aad34660d785a76b7360c31308d8835cf5721c364a6f5aedcba85eb5b3de',
							'aec8b67481dfcd2b03398cf9c9439e80ef3e75d407fb0753f9e6c548bc3b5eff',
							'2724aeb0c497bf5fd732958120d1ae3341cfd252ab1680de03d10503abc666c1',
							'2900fdf0659d3418d6f6f486bb85aebb18b7b65d900ebab1a6845944b50766f8',
							'c30b441672c82883d92eddac6d24cb57e9960bda4486c7fb5865e74157f35850',
							'd33927e4dda9b91def9f8ed282549a49217ed8cacf54577a690963cbc5eff3ed'
						)
					)
					AND NOT (
						source = 'appx'
						AND signing_result = 'NoExecutable'
					)
					AND
						(
							added_dt > $(since_text)
						OR
							updated_dt > $(since_text)
						OR
							deleted_dt > $(since_text)
						)
					", rows);
			}
			if (since <= 0 && agent_id > 0) {
				query.selectQuery(@"
					SELECT
						$(id_text) AS agent_id,
						group_concat(DISTINCT source) AS source,
						CASE
							WHEN count(DISTINCT name) > 1
							THEN replace(group_concat(DISTINCT name ORDER BY name), ',', ', ')
							ELSE max(name)
						END AS name,
						MAX(version) AS version,
						GROUP_CONCAT(DISTINCT NULLIF(publisher, '')) AS publisher,
						GROUP_CONCAT(DISTINCT NULLIF(language, '')) AS language,
						GROUP_CONCAT(DISTINCT NULLIF(identifying_number, '')) AS identifying_number,
						GROUP_CONCAT(DISTINCT NULLIF(install_date, '')) AS install_date,
						GROUP_CONCAT(DISTINCT NULLIF(install_location, '')) AS install_location,
						GROUP_CONCAT(DISTINCT NULLIF(install_source, '')) AS install_source,
						GROUP_CONCAT(DISTINCT NULLIF(uninstall_string, '')) AS uninstall_string,
						GROUP_CONCAT(DISTINCT NULLIF(architecture, '')) AS architecture,
						GROUP_CONCAT(DISTINCT NULLIF(scope, '')) AS scope,
						GROUP_CONCAT(DISTINCT NULLIF(user_account, '')) AS user_account,
						GROUP_CONCAT(DISTINCT NULLIF(extra, '')) AS extra,
						GROUP_CONCAT(DISTINCT NULLIF(file_sha256, '')) AS file_sha256,
						GROUP_CONCAT(DISTINCT NULLIF(signing_result, '')) AS signing_result,
						GROUP_CONCAT(DISTINCT NULLIF(signer_cert_sha256, '')) AS signer_cert_sha256,
						GROUP_CONCAT(DISTINCT NULLIF(signer_subject_key_id, '')) AS signer_subject_key_id,
						GROUP_CONCAT(DISTINCT NULLIF(signer_publisher, '')) AS signer_publisher,
						GROUP_CONCAT(DISTINCT NULLIF(signer_issuer, '')) AS signer_issuer,
						GROUP_CONCAT(DISTINCT NULLIF(signer_serial, '')) AS signer_serial,
						MIN(version) AS min_version,
						MAX(version) AS max_version,
						COUNT(DISTINCT agent_id) AS installed,
						COUNT(DISTINCT CASE
							WHEN uninstall_string != ''
								OR (
									source = 'appx'
									AND install_location != ''
								)
							THEN agent_id
						END) AS uninstall_count,
						NULLIF(MAX(program_class.rating), 0) AS rating
					FROM
						programs
					LEFT JOIN
						program_class
					ON
						program_class.ref = programs.source || char(10) || programs.name
					WHERE
						agent_id = $(id_text)
					AND
						deleted_dt = 0
					AND
						system_component != '1'
					AND
						source != 'startup'
					AND NOT (
						source = 'service'
						AND signing_result = 'Valid'
						AND lower(signer_cert_sha256) IN (
							'1308aad34660d785a76b7360c31308d8835cf5721c364a6f5aedcba85eb5b3de',
							'12ff747d652cc79a2079377aa26a15c2e22951cc2108a9e9074e971ec5d2ad50',
							'836c0b480b54147739746cf07a5ec97aa98644e5883e8c1c71ee463d369361f1',
							'e866d202865ed3d83c35dff4cde3a2d0fc1d2b17c084e8b26dd0ca28a8c75cfb',
							'aec8b67481dfcd2b03398cf9c9439e80ef3e75d407fb0753f9e6c548bc3b5eff',
							'2724aeb0c497bf5fd732958120d1ae3341cfd252ab1680de03d10503abc666c1',
							'1721693d3e23c7abf800ae7b86654ed86dceab48c530a57c00d24ef23ff7407e',
							'2d7ffce2c256016291b67285456aa8da779d711bbf8e6b85c212a157ddfbe77e',
							'2900fdf0659d3418d6f6f486bb85aebb18b7b65d900ebab1a6845944b50766f8',
							'bb91b9f1a11556a6556a804d0b5c984c3d1281a04dc918ab7b0a90d8b0747fde'
						)
					)
					AND NOT (
						signing_result = 'Valid'
						AND lower(signer_cert_sha256) IN (
							'1308aad34660d785a76b7360c31308d8835cf5721c364a6f5aedcba85eb5b3de',
							'aec8b67481dfcd2b03398cf9c9439e80ef3e75d407fb0753f9e6c548bc3b5eff',
							'2724aeb0c497bf5fd732958120d1ae3341cfd252ab1680de03d10503abc666c1',
							'2900fdf0659d3418d6f6f486bb85aebb18b7b65d900ebab1a6845944b50766f8',
							'c30b441672c82883d92eddac6d24cb57e9960bda4486c7fb5865e74157f35850',
							'd33927e4dda9b91def9f8ed282549a49217ed8cacf54577a690963cbc5eff3ed'
						)
					)
					AND NOT (
						source = 'appx'
						AND signing_result = 'NoExecutable'
					)
					AND NOT (
						source = 'service'
						AND lower(name) IN (
							SELECT
								lower(name)
							FROM
								programs
							WHERE
								deleted_dt = 0
							AND
								system_component != '1'
							AND
								source = 'programs'
							AND
								agent_id = $(id_text)
						)
					)
					GROUP BY
						CASE
							WHEN source = 'programs'
								AND signer_cert_sha256 != ''
								AND version != ''
								AND file_sha256 != ''
							THEN lower(signer_cert_sha256) || char(1) || version || char(1) || lower(file_sha256)
							WHEN source = 'service'
								AND file_sha256 != ''
							THEN source || char(1) || lower(file_sha256)
							ELSE source || char(1) || name
						END
					ORDER BY
						source,
						name
					", rows);
			}
			if (since <= 0 && agent_id <= 0) {
				query.selectQuery(@"
					SELECT
						source,
						name,
						GROUP_CONCAT(DISTINCT NULLIF(publisher, '')) AS publisher,
						GROUP_CONCAT(DISTINCT NULLIF(language, '')) AS language,
						GROUP_CONCAT(DISTINCT NULLIF(identifying_number, '')) AS identifying_number,
						GROUP_CONCAT(DISTINCT NULLIF(install_date, '')) AS install_date,
						GROUP_CONCAT(DISTINCT NULLIF(install_location, '')) AS install_location,
						GROUP_CONCAT(DISTINCT NULLIF(install_source, '')) AS install_source,
						GROUP_CONCAT(DISTINCT NULLIF(uninstall_string, '')) AS uninstall_string,
						GROUP_CONCAT(DISTINCT NULLIF(architecture, '')) AS architecture,
						GROUP_CONCAT(DISTINCT NULLIF(scope, '')) AS scope,
						GROUP_CONCAT(DISTINCT NULLIF(user_account, '')) AS user_account,
						GROUP_CONCAT(DISTINCT NULLIF(extra, '')) AS extra,
						MIN(version) AS min_version,
						MAX(version) AS max_version,
						COUNT(DISTINCT agent_id) AS installed,
						COUNT(DISTINCT CASE
							WHEN uninstall_string != ''
								OR (
									source = 'appx'
									AND install_location != ''
								)
							THEN agent_id
						END) AS uninstall_count,
						NULLIF(MAX(program_class.rating), 0) AS rating
					FROM
						programs
					LEFT JOIN
						program_class
					ON
						program_class.ref = programs.source || char(10) || programs.name
					WHERE
						agent_id IN (SELECT id FROM agent)
					AND
						deleted_dt = 0
					AND
						system_component != '1'
					AND
						source != 'startup'
					AND NOT (
						source = 'service'
						AND signing_result = 'Valid'
						AND lower(signer_cert_sha256) IN (
							'1308aad34660d785a76b7360c31308d8835cf5721c364a6f5aedcba85eb5b3de',
							'12ff747d652cc79a2079377aa26a15c2e22951cc2108a9e9074e971ec5d2ad50',
							'836c0b480b54147739746cf07a5ec97aa98644e5883e8c1c71ee463d369361f1',
							'e866d202865ed3d83c35dff4cde3a2d0fc1d2b17c084e8b26dd0ca28a8c75cfb',
							'aec8b67481dfcd2b03398cf9c9439e80ef3e75d407fb0753f9e6c548bc3b5eff',
							'2724aeb0c497bf5fd732958120d1ae3341cfd252ab1680de03d10503abc666c1',
							'1721693d3e23c7abf800ae7b86654ed86dceab48c530a57c00d24ef23ff7407e',
							'2d7ffce2c256016291b67285456aa8da779d711bbf8e6b85c212a157ddfbe77e',
							'2900fdf0659d3418d6f6f486bb85aebb18b7b65d900ebab1a6845944b50766f8',
							'bb91b9f1a11556a6556a804d0b5c984c3d1281a04dc918ab7b0a90d8b0747fde'
						)
					)
					AND NOT (
						signing_result = 'Valid'
						AND lower(signer_cert_sha256) IN (
							'1308aad34660d785a76b7360c31308d8835cf5721c364a6f5aedcba85eb5b3de',
							'aec8b67481dfcd2b03398cf9c9439e80ef3e75d407fb0753f9e6c548bc3b5eff',
							'2724aeb0c497bf5fd732958120d1ae3341cfd252ab1680de03d10503abc666c1',
							'2900fdf0659d3418d6f6f486bb85aebb18b7b65d900ebab1a6845944b50766f8',
							'c30b441672c82883d92eddac6d24cb57e9960bda4486c7fb5865e74157f35850',
							'd33927e4dda9b91def9f8ed282549a49217ed8cacf54577a690963cbc5eff3ed'
						)
					)
					AND NOT (
						source = 'appx'
						AND signing_result = 'NoExecutable'
					)
					AND NOT (
						source = 'service'
						AND lower(name) IN (
							SELECT
								lower(name)
							FROM
								programs
							WHERE
								deleted_dt = 0
							AND
								system_component != '1'
							AND
								source = 'programs'
							AND
								agent_id IN (SELECT id FROM agent)
						)
					)
					GROUP BY
						source,
						name
					ORDER BY
						source,
						name
					", rows);
			}
			return rows;
		}
```

##### `controller/android/Demo/Rows.vala`

#### Add — sample queries for the methods that live in server/

New file, compiled only on Android, same copyright header as `controller/android/Demo/Session.vala`. It reads `Setup.database`. It does not reply on a connection.

```vala
namespace Argus.Controller.Demo
{
	/**
	 * Sample-company queries.
	 *
	 * The shared list methods stay on the live session.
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
			var rows = Argus.Shared.OSQuery.SystemInfo.listed(
				this.database, agent_id, join);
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
			var since = request.args.get(1).get_int();
			var rows = Argus.Shared.OSQuery.DebPackages.listed(
				this.database, agent_id, since);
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
			var since = request.args.get(1).get_int();
			var rows = Argus.Shared.OSQuery.Programs.listed(
				this.database, agent_id, since);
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
					COALESCE(NULLIF(agent.hostname, ''), NULLIF(agent.requester, ''),
						CAST(agent.id AS TEXT)) AS view_machine,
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
					monitor_state.current_state > $((int) Argus.Shared.Monitoring.CheckStatus.OK) AND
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
					view_machine COLLATE NOCASE, monitor_service.check_name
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
					COALESCE(task.name, '') as task_id_name,
					COALESCE(task.command, '') as task_id_command,
					COALESCE(task.is_draft, 0) as task_id_is_draft,
					COALESCE(task.scheduled, 0) as task_id_scheduled,
					COALESCE(NULLIF(agent.hostname, ''),
						COALESCE(agent.requester, '')) as agent_id_hostname
				FROM
					task_target
				INNER JOIN
					task
				ON
					task.id = task_target.task_id
				INNER JOIN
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

#### Replace with — call the sample rows

Replace the constructor and `call`. `connect` and `disconnect` stay.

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

#### Replace with — pass the demo database into the session

Replace the session construction inside `open_unconfigured`.

```vala
			var session = new Session(this.database);
```

##### `controller/meson.build`

#### Add — compile Rows on Android

Inside the Android `sources += files(` list, after `android/Demo/Session.vala`.

```vala
		'android/Demo/Rows.vala',
```

### LLM

- ℹ️ 2026-12-14: Split from [`2026-12-13-CLOSED-android-offline-demo.md`](done/2026-12-13-CLOSED-android-offline-demo.md). That report is the boot path. This report is the calls.
- ℹ️ `listed` keeps one copy of the package, program, and system-info SQL. The Android controller already compiles those files. Agent, monitor, and task SQL is copied because `server/` is not in the Android build.
- ℹ️ Ids 1 and 2 connected is the sample rule from the seed. It is not read from a socket.
- ℹ️ `MonitorCheck.enable` does not emit `event.osquery`. The check page writes the tick from the reply before the call returns.
- ℹ️ Pages outside this set still get `No demo handler for` plus the method. That includes users, mounts, relay, offerings, scripts, and distributables.
- ℹ️ The existing Android Pixie build still stops in `Bootstrap.vala` on `allow_resume` and `allow_reconnect`. That is outside this report.
- 🚫 Do not register these methods on `Request`, and do not point the demo session at `Request.dispatch`.
