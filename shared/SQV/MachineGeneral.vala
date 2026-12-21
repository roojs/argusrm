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
	 * Slices for the per-machine General tab in one reply.
	 *
	 * {@link cpus} holds every ''cpu_info'' row for the host,
	 * ordered by ''device_id''. The other fields match one call
	 * each to the separate list methods.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.MachineGeneralDetail.rpc_register();
	 * }}}
	 */
	public class MachineGeneralDetail : GLib.Object, OLLMrpc.Bin.Serializable
	{
		public Argus.Shared.OSQuery.SystemInfo system_info {
			get; set; default = new Argus.Shared.OSQuery.SystemInfo();
		}
		public Argus.Shared.Agent agent {
			get; set; default = new Argus.Shared.Agent();
		}
		public Argus.Shared.OSQuery.OsVersion os_version {
			get; set; default = new Argus.Shared.OSQuery.OsVersion();
		}
		public Argus.Shared.OsReleases os_releases {
			get; set; default = new Argus.Shared.OsReleases();
		}
		public Argus.Shared.OSQuery.Uptime uptime {
			get; set; default = new Argus.Shared.OSQuery.Uptime();
		}
		public Gee.ArrayList<Argus.Shared.OSQuery.CpuInfo> cpus {
			get; set; default = new Gee.ArrayList<Argus.Shared.OSQuery.CpuInfo>();
		}

		/**
		 * Register the wire name ''Argus.MachineGeneralDetail''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register(
				"Argus.MachineGeneralDetail", typeof(MachineGeneralDetail));
		}
	}

	/**
	 * One {@link MachineGeneral.detail} read for the General tab.
	 *
	 * Not a table. {@link load} runs the same queries as the six
	 * separate list calls. The server handler sets
	 * {@link Argus.Shared.Agent.connected} on {@link MachineGeneralDetail.agent}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.MachineGeneral.rpc_register();
	 * Argus.Shared.SQV.MachineGeneral.init_db(db);
	 * OLLMrpc.Request.register("MachineGeneral",
	 *     new Argus.Server.SQV.MachineGeneral.for_rpc(app));
	 * }}}
	 */
	public class MachineGeneral : GLib.Object
	{
		private static SQ.Database db;

		/**
		 * Store the database {@link load} reads.
		 *
		 * @param db Argus database
		 */
		public static void init_db(SQ.Database db)
		{
			MachineGeneral.db = db;
		}

		/**
		 * Register {@link MachineGeneralDetail} and ''MachineGeneral.detail''.
		 */
		public static void rpc_register()
		{
			MachineGeneralDetail.rpc_register();
			OLLMrpc.Request.add_class(
				"MachineGeneral", typeof(MachineGeneral),
				"detail", "i"
			);
		}

		/**
		 * Stored slices for one machine.
		 *
		 * An ''agent_id'' less than one leaves every field at its
		 * default. {@link Argus.Shared.Agent.connected} stays false.
		 *
		 * @param agent_id selected machine agent id
		 * @return the joined slices
		 */
		public MachineGeneralDetail load(int agent_id)
		{
			var detail = new MachineGeneralDetail();
			if (agent_id < 1) {
				return detail;
			}
			var info_rows = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
			Argus.Shared.OSQuery.SystemInfo.query(MachineGeneral.db).select(
				"WHERE agent_id = " + agent_id.to_string() +
				" AND agent_id IN (SELECT id FROM agent)",
				info_rows);
			if (info_rows.size > 0) {
				detail.system_info = info_rows.get(0);
			}
			var agent_rows = new Gee.ArrayList<Argus.Shared.Agent>();
			var int_binds = new Gee.HashMap<string, int>();
			var text_binds = new Gee.HashMap<string, string>();
			int_binds.set("id", agent_id);
			Argus.Shared.Agent.query(MachineGeneral.db).selectWhere(
				"WHERE id = $id", int_binds, text_binds, agent_rows);
			if (agent_rows.size > 0) {
				detail.agent = agent_rows.get(0);
			}
			var version_rows = new Gee.ArrayList<Argus.Shared.OSQuery.OsVersion>();
			var version_query = new SQ.Query<Argus.Shared.OSQuery.OsVersion>(
				MachineGeneral.db, "os_version");
			var version_columns = string.joinv(", ",
				version_query.getColsExcept({ "pkgs-status" }, "os_version."));
			version_query.selectQuery(@"
				SELECT
					$(version_columns),
					CASE
						WHEN os_version.pkgs_updated = 0 THEN -1
						ELSE os_version.pkgs_status
					END as pkgs_status,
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
					), '') as os_latest
				FROM
					os_version
				LEFT JOIN
					os_releases
				ON
					os_releases.platform = os_version.platform
					AND os_releases.major = os_version.major
					AND os_releases.minor = os_version.minor
				WHERE
					os_version.agent_id = $(agent_id)
				AND
					os_version.deleted_dt = 0
				", version_rows);
			if (version_rows.size > 0) {
				detail.os_version = version_rows.get(0);
			}
			var release_rows = new Gee.ArrayList<Argus.Shared.OsReleases>();
			var release_query = Argus.Shared.OsReleases.query(MachineGeneral.db);
			var release_columns = string.joinv(", ",
				release_query.getColsExcept(null, "os_releases."));
			release_query.selectQuery(@"
				SELECT
					$(release_columns)
				FROM
					os_releases
				JOIN
					os_version
				ON
					os_version.platform = os_releases.platform
					AND os_version.major = os_releases.major
					AND os_version.minor = os_releases.minor
				WHERE
					os_version.agent_id = $(agent_id)
					AND os_version.deleted_dt = 0
				LIMIT 1
				", release_rows);
			if (release_rows.size > 0) {
				detail.os_releases = release_rows.get(0);
			}
			var uptime_rows = new Gee.ArrayList<Argus.Shared.OSQuery.Uptime>();
			var uptime_query = new SQ.Query<Argus.Shared.OSQuery.Uptime>(
				MachineGeneral.db, "uptime");
			uptime_query.select("""
				WHERE
					agent_id = %d
				AND
					deleted_dt = 0
				AND
					agent_id IN (SELECT id FROM agent)
				""".printf(agent_id), uptime_rows);
			if (uptime_rows.size > 0) {
				detail.uptime = uptime_rows.get(0);
			}
			var cpu_query = new SQ.Query<Argus.Shared.OSQuery.CpuInfo>(
				MachineGeneral.db, "cpu_info");
			cpu_query.select("""
				WHERE
					agent_id = %d
				AND
					deleted_dt = 0
				AND
					agent_id IN (SELECT id FROM agent)
				ORDER BY
					device_id
				""".printf(agent_id), detail.cpus);
			return detail;
		}

		/**
		 * General tab slices for one machine.
		 *
		 * A controller calls this. {@link Argus.Shared.Agent.connected}
		 * stays false. The server overrides this and sets it from the
		 * open app sockets. A caller that is not a controller is refused.
		 *
		 * @param request inbound RPC from a controller
		 * @param agent_id selected machine agent id
		 */
		public virtual void detail(OLLMrpc.Request request, int agent_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.load(agent_id);
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
	}
}