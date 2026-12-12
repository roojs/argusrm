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

namespace Argus.Shared
{
	/**
	 * Windows mDNS publish for office registration rebroadcast.
	 *
	 * The initiating controller advertises ''_rpc._tcp'' with the
	 * pairing UUID and listen port the server returned from
	 * ''Offering.open''. {@link stop} withdraws the registration.
	 * Linux publish stays on the server Avahi desk.
	 */
	public class RegistrationBroadcast : GLib.Object
	{
		private WinDns.DNS_SERVICE_REGISTER_REQUEST register_request;
		private WinDns.DNS_SERVICE_CANCEL register_cancel;
		private WinDns.DNS_SERVICE_INSTANCE* service_instance;
		private bool register_up = false;
		private bool register_ok = false;

		private static WinDns.DNS_SERVICE_REGISTER_COMPLETE register_proc =
			(status, context, instance) => {
				((RegistrationBroadcast) context).register_done(status);
			};

		private void register_done(uint32 status)
		{
			if (status == WinDns.ERROR_CANCELLED) {
				return;
			}
			if (status != WinDns.ERROR_SUCCESS) {
				GLib.warning("office registration publish failed: %u", status);
				this.register_ok = false;
				return;
			}
			this.register_ok = true;
			GLib.debug("office registration publish active");
		}

		/**
		 * Withdraw any office ''_rpc._tcp'' advertisement.
		 */
		public void stop()
		{
			this.register_ok = false;
			if (!this.register_up && this.service_instance == null) {
				return;
			}
			if (this.register_up) {
				this.register_up = false;
				var status = WinDns.DnsServiceDeRegister(
					ref this.register_request,
					ref this.register_cancel);
				if (status != WinDns.ERROR_SUCCESS &&
						status != WinDns.DNS_REQUEST_PENDING) {
					GLib.warning("office registration deregister failed: %d",
						status);
				}
			}
			if (this.service_instance == null) {
				return;
			}
			WinDns.DnsServiceFreeInstance(this.service_instance);
			this.service_instance = null;
		}

		/**
		 * Apply the trailing four ''Offering.open'' strings.
		 *
		 * Stops any prior publish. Starts office mDNS when the last
		 * string is ''1'', the UUID and publish address are valid,
		 * and ''argusrm-server.lan'' on the gateway resolves to that
		 * address. No-op when rebroadcast is not requested.
		 *
		 * @param lines full open ''retval'' (bulk or PIN)
		 * @param bulk TXT ''is-bulk'' when publish starts
		 */
		public void start_relay(string[] lines, bool bulk)
		{
			this.stop();
			if (lines.length < 4 || lines[lines.length - 1] != "1") {
				return;
			}
			var uuid = lines[lines.length - 4];
			var port_text = lines[lines.length - 3];
			var publish = lines[lines.length - 2];
			if (!GLib.Uuid.string_is_valid(uuid) || publish == "") {
				return;
			}
			if (!new Argus.Shared.Net.Route().dns_lookup(
					"argusrm-server.lan", publish)) {
				return;
			}
			int64 port_val;
			if (!int64.try_parse(port_text, out port_val) || port_val < 1 ||
					port_val > 65535) {
				return;
			}
			this.start(uuid, bulk, publish, (uint16) port_val);
		}

		/**
		 * Advertise registration on the office LAN.
		 *
		 * @param pairing_uuid TXT ''id'' from the open reply
		 * @param bulk TXT ''is-bulk'' ''1'' for bulk, ''0'' for PIN
		 * @param ipv4 A record address (gateway-trusted server reachability)
		 * @param port ''_rpc._tcp'' port from the open reply
		 * @return false when {@link Argus.Shared.Net.Route.is_ipv4_available}
		 *     is true for the publish address,
		 *     Win32 rejects the record, or the IPv4 string does not parse
		 */
		public bool start(string pairing_uuid, bool bulk, string ipv4,
				uint16 port)
		{
			this.stop();
			if (!GLib.Uuid.string_is_valid(pairing_uuid) || ipv4 == "" ||
					port < 1024) {
				return false;
			}
			if (Argus.Shared.Net.Route.is_ipv4_available(ipv4)) {
				return false;
			}
			var inet = new GLib.InetAddress.from_string(ipv4);
			if (inet == null || inet.get_family() != GLib.SocketFamily.IPV4) {
				return false;
			}
			unowned uint8[] packed = inet.to_bytes();
			uint32 raw = 0;
			GLib.Memory.copy(&raw, packed, 4);
			uint32[] ip4 = { raw, 0 };
			var label = GLib.Environment.get_host_name();
			var dot = label.index_of(".");
			if (dot > 0) {
				label = label.substring(0, dot);
			}
			var bulk_text = bulk ? "1" : "0";
			var instance_name = (label + "._rpc._tcp.local").to_utf16();
			var host_name = (label + "-rpc.local").to_utf16();
			var keys = new string16[] {
				"id".to_utf16(),
				"is-bulk".to_utf16()
			};
			var values = new string16[] {
				pairing_uuid.to_utf16(),
				bulk_text.to_utf16()
			};
			this.service_instance =
				WinDns.DnsServiceConstructInstance(instance_name, host_name,
					ip4, null, port, 0, 0, 2, keys, values);
			if (this.service_instance == null) {
				GLib.warning("office registration construct failed");
				return false;
			}
			this.register_request = WinDns.DNS_SERVICE_REGISTER_REQUEST() {
				Version = WinDns.DNS_QUERY_REQUEST_VERSION1,
				InterfaceIndex = 0,
				pServiceInstance = this.service_instance,
				pRegisterCompletionCallback = RegistrationBroadcast.register_proc,
				pQueryContext = this,
				unicastEnabled = false
			};
			this.register_cancel = WinDns.DNS_SERVICE_CANCEL();
			var status = WinDns.DnsServiceRegister(
				ref this.register_request,
				ref this.register_cancel);
			if (status != WinDns.DNS_REQUEST_PENDING &&
					status != WinDns.ERROR_SUCCESS) {
				GLib.warning("office registration register failed: %d", status);
				this.stop();
				return false;
			}
			this.register_up = true;
			return true;
		}
	}
}