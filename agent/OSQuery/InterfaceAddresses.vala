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

namespace Argus.Agent.OSQuery
{
	/**
	 * Agent ''interface_addresses'' row.
	 *
	 * Extends {@link Argus.Shared.OSQuery.InterfaceAddresses}.
	 * A server hello of 0.1.152 or newer receives ''mac'', the Ethernet default-gateway ARP MAC, and ''lxc''.
	 * An older hello, or an empty hello, posts ''SELECT *''.
	 */
	public class InterfaceAddresses : Argus.Shared.OSQuery.InterfaceAddresses
	{
		/**
		 * Query this table and post the snapshot.
		 *
		 * @param application agent whose server connection is open
		 * @return zero, or an {@link OLLMrpc.RpcErrorCode} value
		 */
		public int send(Application application)
		{
			Execute.init();
			if (Execute.osqueryi == "") {
				return 0;
			}
			var server = new OLLMrpc.Daemon() {
				version = application.server.server_version
			};
			var columns = new OLLMrpc.Daemon() {
				version = "0.1.152"
			};
			if (server.version == "" || columns.compare(server.version, 3) > 0) {
				return application.osquery.sync_table(this.table_name(), this.rpc_name());
			}
			var lxc_guest = 0;
			try {
				GLib.File.new_for_path("/dev/.lxc-boot-id").query_info(
					GLib.FileAttribute.STANDARD_TYPE, GLib.FileQueryInfoFlags.NONE);
				lxc_guest = 1;
			} catch (GLib.Error e) {
				lxc_guest = 0;
			}
			var gateway_sql = "''";
			if (lxc_guest == 1) {
				gateway_sql = """(
					SELECT
						arp_cache.mac
					FROM
						arp_cache
					JOIN
						routes
					ON
						routes.gateway = arp_cache.address
					AND
						routes.interface = arp_cache.interface
					JOIN
						interface_details
					ON
						interface_details.interface = arp_cache.interface
					WHERE
						arp_cache.interface = interface_addresses.interface
					AND
						routes.destination = '0.0.0.0'
					AND
						interface_details.type = 1
					LIMIT 1
				)""";
			}
			var statement = @"
				SELECT
					interface_addresses.interface,
					interface_addresses.address,
					interface_addresses.mask,
					interface_addresses.broadcast,
					interface_addresses.point_to_point,
					interface_addresses.type,
					interface_details.mac AS mac,
					$(gateway_sql) AS gateway_mac,
					$(lxc_guest) AS lxc
				FROM
					interface_addresses
				LEFT JOIN
					interface_details
				ON
					interface_details.interface = interface_addresses.interface
				";
			var rows = new Gee.ArrayList<Argus.Shared.OSQuery.AgentInfo>();
			var row_type = OLLMrpc.Bin.alias_to_gtype.get(this.rpc_name());
			application.osquery.select(row_type, statement, rows);
			GLib.debug("%s %d rows", this.table_name(), rows.size);
			var connection = application.connection;
			if (connection == null) {
				GLib.warning("server connection is not open");
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			OLLMrpc.Response response;
			try {
				response = connection.call(new OLLMrpc.Request() {
					method = "OSQuery.sync",
					args = OLLMrpc.args("so", this.rpc_name(), rows)
				});
			} catch (GLib.Error e) {
				Application.connection_down = true;
				GLib.warning("%s", e.message);
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			if (response.error != null) {
				GLib.debug("%s send failed %s", this.table_name(), response.error.message);
				return response.error.code;
			}
			GLib.debug("%s sent", this.table_name());
			return 0;
		}
	}
}
