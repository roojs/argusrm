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
	 * One machine, wide enough for the General page.
	 *
	 * Not a table. ''MachineSheet.sheet'' joins the fields the
	 * per-machine General tab shows, one row per host. A second
	 * processor stays out of the row. {@link cpu_count} is how
	 * many ''cpu_info'' rows that host has. The first row, by
	 * ''device_id'', fills the CPU columns. The wire alias is
	 * ''Argus.MachineSheet''.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.MachineSheet.rpc_register();
	 * Argus.Shared.SQV.MachineSheet.init_db(db);
	 * var rows = new Argus.Shared.SQV.MachineSheet().load();
	 * }}}
	 */
	public class MachineSheet : GLib.Object, OLLMrpc.Bin.Serializable
	{
		private static SQ.Database db;

		/**
		 * Store the database {@link load} reads.
		 *
		 * There is no table. The server calls this with its open
		 * database before it registers the handler.
		 *
		 * @param db Argus database
		 */
		public static void init_db(SQ.Database db)
		{
			MachineSheet.db = db;
		}

		/**
		 * ''agent.id'' of this machine.
		 */
		public int64 agent_id { get; set; default = 0; }
		/**
		 * Network hostname, including the domain.
		 */
		public string hostname { get; set; default = ""; }
		/**
		 * Local hostname.
		 */
		public string local_hostname { get; set; default = ""; }
		/**
		 * Friendly computer name.
		 */
		public string computer_name { get; set; default = ""; }
		/**
		 * Unique id provided by the system.
		 */
		public string uuid { get; set; default = ""; }
		/**
		 * Machine vendor.
		 */
		public string hardware_vendor { get; set; default = ""; }
		/**
		 * Machine model.
		 */
		public string hardware_model { get; set; default = ""; }
		/**
		 * Machine version.
		 */
		public string hardware_version { get; set; default = ""; }
		/**
		 * Device serial number.
		 */
		public string hardware_serial { get; set; default = ""; }
		/**
		 * Motherboard vendor.
		 */
		public string board_vendor { get; set; default = ""; }
		/**
		 * Motherboard model.
		 */
		public string board_model { get; set; default = ""; }
		/**
		 * Motherboard version.
		 */
		public string board_version { get; set; default = ""; }
		/**
		 * Motherboard serial number.
		 */
		public string board_serial { get; set; default = ""; }
		/**
		 * Total physical memory, in bytes.
		 */
		public int64 physical_memory { get; set; default = 0; }
		/**
		 * Human readable CPU name from ''system_info''.
		 */
		public string cpu_brand { get; set; default = ""; }
		/**
		 * CPU type from ''system_info''.
		 */
		public string cpu_type { get; set; default = ""; }
		/**
		 * CPU subtype from ''system_info''.
		 */
		public string cpu_subtype { get; set; default = ""; }
		/**
		 * Physical CPU cores from ''system_info''.
		 */
		public int cpu_physical_cores { get; set; default = 0; }
		/**
		 * Logical CPU cores from ''system_info''.
		 */
		public int cpu_logical_cores { get; set; default = 0; }
		/**
		 * CPU microcode version.
		 */
		public string cpu_microcode { get; set; default = ""; }
		/**
		 * Unix time ''system_info'' was inserted. ''0'' when unset.
		 */
		public int system_added { get; set; default = 0; }
		/**
		 * Unix time ''system_info'' last changed. ''0'' when unset.
		 */
		public int system_updated { get; set; default = 0; }
		/**
		 * True while this machine's app socket is open.
		 *
		 * Not a column. The server handler sets it from the live
		 * connections. {@link load} leaves it false.
		 */
		public bool connected { get; set; default = false; }
		/**
		 * Unix time of the latest app-socket session. ''0'' when
		 * this machine has never connected.
		 */
		public int64 last_connected { get; set; default = 0; }
		/**
		 * Distinct logged-in users, comma separated, or empty.
		 */
		public string logged_in_users { get; set; default = ""; }
		/**
		 * Operating system name from ''os_version''.
		 */
		public string os_name { get; set; default = ""; }
		/**
		 * Operating system version string from ''os_version''.
		 */
		public string os_version_string { get; set; default = ""; }
		/**
		 * ''os_version.major'' as text. Empty when that row is missing.
		 */
		public string os_major { get; set; default = ""; }
		/**
		 * ''os_version.minor'' as text. Empty when that row is missing.
		 */
		public string os_minor { get; set; default = ""; }
		/**
		 * ''os_version.patch'' as text. Empty when that row is missing.
		 */
		public string os_patch { get; set; default = ""; }
		/**
		 * Operating system build.
		 */
		public string os_build { get; set; default = ""; }
		/**
		 * Normalized platform, such as ''debian'' or ''windows''.
		 */
		public string os_platform { get; set; default = ""; }
		/**
		 * Platform family used to pick the package command.
		 */
		public string os_platform_like { get; set; default = ""; }
		/**
		 * Operating system codename.
		 */
		public string os_codename { get; set; default = ""; }
		/**
		 * CPU architecture.
		 */
		public string os_arch { get; set; default = ""; }
		/**
		 * Unix time this host last checked installed packages.
		 * ''0'' means that check has not happened.
		 */
		public int pkgs_updated { get; set; default = 0; }
		/**
		 * Installed-package status from ''os_version''.
		 *
		 * ''1'' up to date, ''0'' updates waiting, ''-1'' when
		 * unchecked. The same codes the General tab shows.
		 */
		public int pkgs_status { get; set; default = -1; }
		/**
		 * Pending package updates stored for this host.
		 */
		public int pkgs_updates { get; set; default = 0; }
		/**
		 * ''1'' when a restart is waiting. ''0'' otherwise.
		 */
		public int reboot_required { get; set; default = 0; }
		/**
		 * Unix time ''os_version'' was inserted. ''0'' when unset.
		 */
		public int version_added { get; set; default = 0; }
		/**
		 * Unix time ''os_version'' last changed. ''0'' when unset.
		 */
		public int version_updated { get; set; default = 0; }
		/**
		 * Joined OS release status.
		 *
		 * ''1'' up to date, ''2'' update available, ''0'' end of
		 * life, ''-1'' when unchecked or unmatched. The same codes
		 * the Machines list uses.
		 */
		public int os_status { get; set; default = -1; }
		/**
		 * Latest released version for this host's platform.
		 * Empty when unmatched.
		 */
		public string os_latest { get; set; default = ""; }
		/**
		 * Matched ''os_releases'' name.
		 */
		public string release_name { get; set; default = ""; }
		/**
		 * ''osinfo-query'' short identifier.
		 */
		public string release_short_id { get; set; default = ""; }
		/**
		 * ''osinfo-query'' distribution key.
		 */
		public string release_distro { get; set; default = ""; }
		/**
		 * Platform stored on the matched release.
		 */
		public string release_platform { get; set; default = ""; }
		/**
		 * Kernel or OS family from ''osinfo-query''.
		 */
		public string release_family { get; set; default = ""; }
		/**
		 * Matched release version string.
		 */
		public string release_version { get; set; default = ""; }
		/**
		 * Matched release major, as text. Empty when unmatched.
		 */
		public string release_major { get; set; default = ""; }
		/**
		 * Matched release minor, as text. Empty when unmatched.
		 */
		public string release_minor { get; set; default = ""; }
		/**
		 * Matched release codename.
		 */
		public string release_codename { get; set; default = ""; }
		/**
		 * Release date in ''YYYY-MM-DD'' format, or empty.
		 */
		public string release_released { get; set; default = ""; }
		/**
		 * End-of-life date in ''YYYY-MM-DD'' format, or empty.
		 */
		public string release_eol { get; set; default = ""; }
		/**
		 * ''1'' when the matched release name is marked LTS.
		 */
		public int release_lts { get; set; default = 0; }
		/**
		 * Unix time this distribution's release rows were last
		 * synced. ''0'' when unset.
		 */
		public int release_updated { get; set; default = 0; }
		/**
		 * Uptime in seconds. ''0'' when that host has no row.
		 */
		public int64 uptime_total { get; set; default = 0; }
		/**
		 * Whole days from ''uptime''.
		 */
		public int uptime_days { get; set; default = 0; }
		/**
		 * Hours component from ''uptime''.
		 */
		public int uptime_hours { get; set; default = 0; }
		/**
		 * Minutes component from ''uptime''.
		 */
		public int uptime_minutes { get; set; default = 0; }
		/**
		 * Seconds component from ''uptime''.
		 */
		public int uptime_seconds { get; set; default = 0; }
		/**
		 * ''cpu_info'' rows for this host.
		 */
		public int cpu_count { get; set; default = 0; }
		/**
		 * Model of the first processor, ordered by ''device_id''.
		 */
		public string cpu_model { get; set; default = ""; }
		/**
		 * Cores on that first processor.
		 */
		public int cpu_cores { get; set; default = 0; }
		/**
		 * Logical processors on that first processor.
		 */
		public int cpu_logical { get; set; default = 0; }
		/**
		 * Current clock of that first processor, in MHz.
		 */
		public int cpu_mhz { get; set; default = 0; }
		/**
		 * Maximum clock of that first processor, in MHz.
		 */
		public int cpu_max_mhz { get; set; default = 0; }
		/**
		 * Manufacturer of that first processor.
		 */
		public string cpu_manufacturer { get; set; default = ""; }
		/**
		 * Socket of that first processor.
		 */
		public string cpu_socket { get; set; default = ""; }

		/**
		 * Register the wire name ''Argus.MachineSheet'' and {@link sheet}.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.MachineSheet", typeof(MachineSheet));
			OLLMrpc.Request.add_class(
				"MachineSheet", typeof(MachineSheet),
				"sheet", ""
			);
		}

		/**
		 * One row per host that has sent ''system_info''.
		 *
		 * A host whose ''agent_id'' is not in ''agent'' is absent.
		 * Joins follow the General tab: ''os_version'', the matching
		 * ''os_releases'' row, ''uptime'', and the first ''cpu_info''
		 * row. {@link connected} stays false. The server handler
		 * sets it after this returns.
		 *
		 * @return the rows, empty when none are stored
		 */
		public Gee.ArrayList<MachineSheet> load()
		{
			var rows = new Gee.ArrayList<MachineSheet>();
			var query = new SQ.Query<MachineSheet>(MachineSheet.db, "system_info");
			query.selectQuery("""
				SELECT
					system_info.agent_id AS agent_id,
					system_info.hostname AS hostname,
					system_info.local_hostname AS local_hostname,
					system_info.computer_name AS computer_name,
					system_info.uuid AS uuid,
					system_info.hardware_vendor AS hardware_vendor,
					system_info.hardware_model AS hardware_model,
					system_info.hardware_version AS hardware_version,
					system_info.hardware_serial AS hardware_serial,
					system_info.board_vendor AS board_vendor,
					system_info.board_model AS board_model,
					system_info.board_version AS board_version,
					system_info.board_serial AS board_serial,
					system_info.physical_memory AS physical_memory,
					system_info.cpu_brand AS cpu_brand,
					system_info.cpu_type AS cpu_type,
					system_info.cpu_subtype AS cpu_subtype,
					system_info.cpu_physical_cores AS cpu_physical_cores,
					system_info.cpu_logical_cores AS cpu_logical_cores,
					system_info.cpu_microcode AS cpu_microcode,
					system_info.added_dt AS system_added,
					system_info.updated_dt AS system_updated,
					COALESCE(agent.last_connected, 0) AS last_connected,
					COALESCE((
						SELECT
							GROUP_CONCAT(DISTINCT logged_in_users.user)
						FROM
							logged_in_users
						WHERE
							logged_in_users.agent_id = system_info.agent_id
						AND
							logged_in_users.agent_id IN (SELECT id FROM agent)
						AND
							logged_in_users.user != ''
						AND
							LOWER(logged_in_users.user) NOT IN ('login', 'reboot', 'runlevel')
						AND
							logged_in_users.deleted_dt = 0
					), '') AS logged_in_users,
					COALESCE(os_version.name, '') AS os_name,
					COALESCE(os_version.version, '') AS os_version_string,
					CASE
						WHEN os_version.id IS NULL THEN ''
						ELSE CAST(os_version.major AS TEXT)
					END AS os_major,
					CASE
						WHEN os_version.id IS NULL THEN ''
						ELSE CAST(os_version.minor AS TEXT)
					END AS os_minor,
					CASE
						WHEN os_version.id IS NULL THEN ''
						ELSE CAST(os_version.patch AS TEXT)
					END AS os_patch,
					COALESCE(os_version.build, '') AS os_build,
					COALESCE(os_version.platform, '') AS os_platform,
					COALESCE(os_version.platform_like, '') AS os_platform_like,
					COALESCE(os_version.codename, '') AS os_codename,
					COALESCE(os_version.arch, '') AS os_arch,
					COALESCE(os_version.pkgs_updated, 0) AS pkgs_updated,
					CASE
						WHEN os_version.id IS NULL OR os_version.pkgs_updated = 0 THEN -1
						ELSE os_version.pkgs_status
					END AS pkgs_status,
					(
						SELECT
							COUNT(*)
						FROM
							package_updates
						WHERE
							package_updates.agent_id = system_info.agent_id
					) AS pkgs_updates,
					COALESCE(os_version.reboot_required, 0) AS reboot_required,
					COALESCE(os_version.added_dt, 0) AS version_added,
					COALESCE(os_version.updated_dt, 0) AS version_updated,
					CASE
						WHEN os_releases.id IS NULL THEN -1
						WHEN os_releases.eol != '' AND os_releases.eol < date('now') THEN 0
						WHEN (
							SELECT
								MAX(released)
							FROM
								os_releases
							WHERE
								platform = os_version.platform
							AND
								released <= date('now')
						) > os_releases.released THEN 2
						ELSE 1
					END AS os_status,
					COALESCE((
						SELECT
							version
						FROM
							os_releases
						WHERE
							platform = os_version.platform
						AND
							released <= date('now')
						ORDER BY
							released DESC
						LIMIT 1
					), '') AS os_latest,
					COALESCE(os_releases.name, '') AS release_name,
					COALESCE(os_releases.short_id, '') AS release_short_id,
					COALESCE(os_releases.distro, '') AS release_distro,
					COALESCE(os_releases.platform, '') AS release_platform,
					COALESCE(os_releases.family, '') AS release_family,
					COALESCE(os_releases.version, '') AS release_version,
					CASE
						WHEN os_releases.id IS NULL THEN ''
						ELSE CAST(os_releases.major AS TEXT)
					END AS release_major,
					CASE
						WHEN os_releases.id IS NULL THEN ''
						ELSE CAST(os_releases.minor AS TEXT)
					END AS release_minor,
					COALESCE(os_releases.codename, '') AS release_codename,
					COALESCE(os_releases.released, '') AS release_released,
					COALESCE(os_releases.eol, '') AS release_eol,
					COALESCE(os_releases.is_lts, 0) AS release_lts,
					COALESCE(os_releases.updated, 0) AS release_updated,
					COALESCE(uptime.total_seconds, 0) AS uptime_total,
					COALESCE(uptime.days, 0) AS uptime_days,
					COALESCE(uptime.hours, 0) AS uptime_hours,
					COALESCE(uptime.minutes, 0) AS uptime_minutes,
					COALESCE(uptime.seconds, 0) AS uptime_seconds,
					COALESCE((
						SELECT
							COUNT(*)
						FROM
							cpu_info
						WHERE
							cpu_info.agent_id = system_info.agent_id
						AND
							cpu_info.deleted_dt = 0
					), 0) AS cpu_count,
					COALESCE((
						SELECT
							cpu_info.model
						FROM
							cpu_info
						WHERE
							cpu_info.agent_id = system_info.agent_id
						AND
							cpu_info.deleted_dt = 0
						ORDER BY
							cpu_info.device_id
						LIMIT 1
					), '') AS cpu_model,
					COALESCE((
						SELECT
							cpu_info.number_of_cores
						FROM
							cpu_info
						WHERE
							cpu_info.agent_id = system_info.agent_id
						AND
							cpu_info.deleted_dt = 0
						ORDER BY
							cpu_info.device_id
						LIMIT 1
					), 0) AS cpu_cores,
					COALESCE((
						SELECT
							cpu_info.logical_processors
						FROM
							cpu_info
						WHERE
							cpu_info.agent_id = system_info.agent_id
						AND
							cpu_info.deleted_dt = 0
						ORDER BY
							cpu_info.device_id
						LIMIT 1
					), 0) AS cpu_logical,
					COALESCE((
						SELECT
							cpu_info.current_clock_speed
						FROM
							cpu_info
						WHERE
							cpu_info.agent_id = system_info.agent_id
						AND
							cpu_info.deleted_dt = 0
						ORDER BY
							cpu_info.device_id
						LIMIT 1
					), 0) AS cpu_mhz,
					COALESCE((
						SELECT
							cpu_info.max_clock_speed
						FROM
							cpu_info
						WHERE
							cpu_info.agent_id = system_info.agent_id
						AND
							cpu_info.deleted_dt = 0
						ORDER BY
							cpu_info.device_id
						LIMIT 1
					), 0) AS cpu_max_mhz,
					COALESCE((
						SELECT
							cpu_info.manufacturer
						FROM
							cpu_info
						WHERE
							cpu_info.agent_id = system_info.agent_id
						AND
							cpu_info.deleted_dt = 0
						ORDER BY
							cpu_info.device_id
						LIMIT 1
					), '') AS cpu_manufacturer,
					COALESCE((
						SELECT
							cpu_info.socket_designation
						FROM
							cpu_info
						WHERE
							cpu_info.agent_id = system_info.agent_id
						AND
							cpu_info.deleted_dt = 0
						ORDER BY
							cpu_info.device_id
						LIMIT 1
					), '') AS cpu_socket
				FROM
					system_info
				LEFT JOIN
					agent
				ON
					agent.id = system_info.agent_id
				LEFT JOIN
					os_version
				ON
					os_version.agent_id = system_info.agent_id
				AND
					os_version.deleted_dt = 0
				AND
					os_version.agent_id IN (SELECT id FROM agent)
				LEFT JOIN
					os_releases
				ON
					os_releases.platform = os_version.platform
				AND
					os_releases.major = os_version.major
				AND
					os_releases.minor = os_version.minor
				LEFT JOIN
					uptime
				ON
					uptime.agent_id = system_info.agent_id
				AND
					uptime.deleted_dt = 0
				WHERE
					system_info.agent_id IN (SELECT id FROM agent)
				""", rows);
			return rows;
		}

		/**
		 * Every stored machine, for the Machines spreadsheet.
		 *
		 * A controller calls this. {@link connected} stays false.
		 * The server overrides this and sets it from the open app
		 * sockets. A caller that is not a controller is refused.
		 *
		 * @param request inbound RPC from a controller
		 */
		public virtual void sheet(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = this.load();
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
