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
	 * One installed Windows package on one machine.
	 *
	 * Not a table. ''ProgramMatrix.matrix'' fills the machine
	 * name, the logged-in users, the operating system, and the
	 * package version. A Windows machine with no package row is
	 * still returned, with an empty {@link source} and {@link name}.
	 * The wire alias is ''Argus.ProgramMatrix''.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.ProgramMatrix.rpc_register();
	 * var row = new Argus.Shared.SQV.ProgramMatrix() {
	 *     machine = "office",
	 *     logged_in_users = "ada",
	 *     operating_system = "Windows 11 Pro",
	 *     source = "programs",
	 *     name = "Editor",
	 *     version = "1.2.3"
	 * };
	 * }}}
	 */
	public class ProgramMatrix : GLib.Object, OLLMrpc.Bin.Serializable
	{
		private static SQ.Database db;

		/**
		 * Store the database ''matrix'' reads.
		 *
		 * There is no table. The server calls this with its open
		 * database before it registers the handler.
		 *
		 * @param db Argus database
		 */
		public static void init_db(SQ.Database db)
		{
			ProgramMatrix.db = db;
		}

		/**
		 * ''agent.id'' of this machine.
		 */
		public int64 agent_id { get; set; default = 0; }
		/**
		 * Name shown above the version column.
		 *
		 * ''system_info.computer_name'', or the agent hostname,
		 * requester, or id.
		 */
		public string machine { get; set; default = ""; }
		/**
		 * Distinct logged-in users, comma separated, or empty.
		 *
		 * The same join the Machines list uses. It is not a column
		 * of ''system_info''.
		 */
		public string logged_in_users { get; set; default = ""; }
		/**
		 * Operating system name and version, or empty.
		 *
		 * Joined from ''os_version''. Not a column of ''programs''.
		 */
		public string operating_system { get; set; default = ""; }
		/**
		 * Osquery origin: ''programs'', ''appx'', ''chocolatey'',
		 * or ''service''. Empty on a machine that has no package row.
		 */
		public string source { get; set; default = ""; }
		/**
		 * Package name. Empty on a machine that has no package row.
		 *
		 * A service keeps the display name stored for that row.
		 * The spreadsheet joins rows that share a service key
		 * and shows one label.
		 */
		public string name { get; set; default = ""; }
		/**
		 * Service key from the service control manager.
		 *
		 * Empty for a program. The spreadsheet uses it to put
		 * one row per service. A per-user key ends with an
		 * underscore and a hex id.
		 */
		public string identifying_number { get; set; default = ""; }
		/**
		 * Highest version of this package on this machine.
		 */
		public string version { get; set; default = ""; }
		/**
		 * Publisher, for the Software page search.
		 */
		public string publisher { get; set; default = ""; }
		/**
		 * Software-tab category. A {@link Argus.Shared.OSQuery.ProgramClass.Rating}
		 * number. Zero when the row has not been categorized.
		 */
		public int rating { get; set; default = 0; }

		/**
		 * Register the wire name ''Argus.ProgramMatrix'' and {@link matrix}.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.ProgramMatrix", typeof(ProgramMatrix));
			OLLMrpc.Request.add_class(
				"ProgramMatrix", typeof(ProgramMatrix),
				"matrix", ""
			);
		}

		/**
		 * One row per package per machine, plus each Windows machine.
		 *
		 * A controller calls this for the version spreadsheet.
		 * The version is the highest on that machine. The machine
		 * name is ''system_info.computer_name'', or the agent
		 * hostname, requester, or id. Logged-in users and the
		 * operating system use the same joins as the Machines list.
		 * The rows ''Programs.list'' leaves out stay out. A service
		 * on a machine that also has a ''programs'' row of the same
		 * name stays out. {@link identifying_number} is the service
		 * key. The spreadsheet joins those rows and chooses the
		 * label. A Windows machine with no remaining package is one
		 * row with an empty source and name. A caller that is not a
		 * controller is refused.
		 *
		 * @param request inbound RPC from a controller
		 */
		public void matrix(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = new Gee.ArrayList<ProgramMatrix>();
			var query = new SQ.Query<ProgramMatrix>(ProgramMatrix.db, "programs");
			query.selectQuery("""
				SELECT
					programs.agent_id AS agent_id,
					MAX(CASE
						WHEN system_info.computer_name != '' THEN system_info.computer_name
						WHEN agent.hostname != '' THEN agent.hostname
						WHEN agent.requester != '' THEN agent.requester
						ELSE CAST(programs.agent_id AS TEXT)
					END) AS machine,
					MAX(COALESCE((
						SELECT
							GROUP_CONCAT(DISTINCT logged_in_users.user)
						FROM
							logged_in_users
						WHERE
							logged_in_users.agent_id = programs.agent_id
						AND
							logged_in_users.user != ''
						AND
							LOWER(logged_in_users.user) NOT IN ('login', 'reboot', 'runlevel')
						AND
							logged_in_users.deleted_dt = 0
					), '')) AS logged_in_users,
					MAX(trim(
						COALESCE(os_version.name, '') || ' ' ||
						COALESCE(os_version.version, '')
					)) AS operating_system,
					programs.source AS source,
					programs.name AS name,
					MAX(programs.identifying_number) AS identifying_number,
					MAX(programs.version) AS version,
					MAX(programs.publisher) AS publisher,
					NULLIF(MAX(program_class.rating), 0) AS rating
				FROM
					programs
				JOIN
					agent
				ON
					agent.id = programs.agent_id
				LEFT JOIN
					system_info
				ON
					system_info.agent_id = programs.agent_id
				AND
					system_info.id = (
						SELECT
							MAX(id)
						FROM
							system_info
						WHERE
							agent_id = programs.agent_id
					)
				LEFT JOIN
					os_version
				ON
					os_version.agent_id = programs.agent_id
				AND
					os_version.deleted_dt = 0
				LEFT JOIN
					program_class
				ON
					program_class.ref = programs.source || char(10) || programs.name
				WHERE
					programs.deleted_dt = 0
				AND
					programs.system_component != '1'
				AND
					programs.source != 'startup'
				AND NOT (
					programs.source = 'service'
					AND programs.signing_result = 'Valid'
					AND lower(programs.signer_cert_sha256) IN (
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
					programs.signing_result = 'Valid'
					AND lower(programs.signer_cert_sha256) IN (
						'1308aad34660d785a76b7360c31308d8835cf5721c364a6f5aedcba85eb5b3de',
						'aec8b67481dfcd2b03398cf9c9439e80ef3e75d407fb0753f9e6c548bc3b5eff',
						'2724aeb0c497bf5fd732958120d1ae3341cfd252ab1680de03d10503abc666c1',
						'2900fdf0659d3418d6f6f486bb85aebb18b7b65d900ebab1a6845944b50766f8',
						'c30b441672c82883d92eddac6d24cb57e9960bda4486c7fb5865e74157f35850',
						'd33927e4dda9b91def9f8ed282549a49217ed8cacf54577a690963cbc5eff3ed'
					)
				)
				AND NOT (
					programs.source = 'appx'
					AND programs.signing_result = 'NoExecutable'
				)
				AND NOT (
					programs.source = 'service'
					AND (programs.agent_id, lower(programs.name)) IN (
						SELECT
							agent_id,
							lower(name)
						FROM
							programs
						WHERE
							deleted_dt = 0
						AND
							system_component != '1'
						AND
							source = 'programs'
					)
				)
				GROUP BY
					programs.agent_id,
					programs.source,
					programs.name
				ORDER BY
					programs.source,
					programs.name,
					programs.agent_id
				""", rows);
			var seen = new Gee.HashSet<string>();
			foreach (var row in rows) {
				seen.add(row.agent_id.to_string());
			}
			var windows = new Gee.ArrayList<ProgramMatrix>();
			var machines = new SQ.Query<ProgramMatrix>(ProgramMatrix.db, "agent");
			machines.selectQuery("""
				SELECT
					agent.id AS agent_id,
					MAX(CASE
						WHEN system_info.computer_name != '' THEN system_info.computer_name
						WHEN agent.hostname != '' THEN agent.hostname
						WHEN agent.requester != '' THEN agent.requester
						ELSE CAST(agent.id AS TEXT)
					END) AS machine,
					MAX(COALESCE((
						SELECT
							GROUP_CONCAT(DISTINCT logged_in_users.user)
						FROM
							logged_in_users
						WHERE
							logged_in_users.agent_id = agent.id
						AND
							logged_in_users.user != ''
						AND
							LOWER(logged_in_users.user) NOT IN ('login', 'reboot', 'runlevel')
						AND
							logged_in_users.deleted_dt = 0
					), '')) AS logged_in_users,
					MAX(trim(
						COALESCE(os_version.name, '') || ' ' ||
						COALESCE(os_version.version, '')
					)) AS operating_system,
					'' AS source,
					'' AS name,
					'' AS version,
					'' AS publisher,
					0 AS rating
				FROM
					agent
				LEFT JOIN
					system_info
				ON
					system_info.agent_id = agent.id
				AND
					system_info.id = (
						SELECT
							MAX(id)
						FROM
							system_info
						WHERE
							agent_id = agent.id
					)
				LEFT JOIN
					os_version
				ON
					os_version.agent_id = agent.id
				AND
					os_version.deleted_dt = 0
				WHERE
					os_version.platform = 'windows'
				OR
					os_version.platform_like = 'windows'
				GROUP BY
					agent.id
				""", windows);
			foreach (var row in windows) {
				if (seen.contains(row.agent_id.to_string())) {
					continue;
				}
				rows.add(row);
			}
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}
	}
}
