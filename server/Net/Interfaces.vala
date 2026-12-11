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

namespace Argus.Server.Net
{
	/**
	 * Local addresses for this server.
	 *
	 * {@link Application} holds the one instance.
	 *
	 * Construction reads the addresses on this machine and marks each
	 * one public or internal. {@link route} uses {@link Argus.Shared.Net.Route}
	 * for the kernel preferred source, then maps it to one of {@link addresses}.
	 * {@link public_ip} connects to {{{https://ifconfig.me}}} over IPv4.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var source = app.interfaces.route(address);
	 * }}}
	 */
	public class Interfaces : GLib.Object
	{
		/**
		 * Addresses on this machine.
		 */
		public Gee.ArrayList<Address> addresses {
			get; set; default = new Gee.ArrayList<Address>((a, b) => {
				return a.address.equal(b.address);
			});
		}

		private Nl.Socket sock;
		private bool ready = false;
		private Gee.HashMap<string, Address> routes {
			get; set; default = new Gee.HashMap<string, Address>();
		}
		private Gee.HashSet<string> unrouted {
			get; set; default = new Gee.HashSet<string>();
		}

		/**
		 * Read this machine's addresses.
		 */
		public Interfaces()
		{
			GLib.Object();
			this.sock = new Nl.Socket();
			var connected = this.sock.connect(Nl.NETLINK_ROUTE);
			if (connected != 0) {
				GLib.warning("could not open netlink: %s", Nl.strerror(connected));
				return;
			}
			this.ready = true;
			Nl.Cache? found = null;
			if (Nl.Addr.read(this.sock, out found) != 0 || found == null) {
				GLib.warning("could not read interface addresses");
				return;
			}
			unowned Nl.Addr? addr = Nl.Addr.first(found);
			while (addr != null) {
				unowned Nl.Address? local = addr.get_local();
				var prefix_len = addr.get_prefixlen();
				addr = addr.next();
				if (local == null) {
					continue;
				}
				if (local.get_family() != Posix.AF_INET && local.get_family() != Posix.AF_INET6) {
					continue;
				}
				if (local.get_len() != 4 && local.get_len() != 16) {
					continue;
				}
				var family = GLib.SocketFamily.IPV4;
				if (local.get_family() == Posix.AF_INET6) {
					family = GLib.SocketFamily.IPV6;
				}
				var copy = new uint8[(int) local.get_len()];
				GLib.Memory.copy((void*) copy, local.binary(), local.get_len());
				var item = new Address();
				item.address = new GLib.InetAddress.from_bytes(copy, family);
				if (family == GLib.SocketFamily.IPV4 && prefix_len > 0 &&
					prefix_len <= 32) {
					item.ipv4_prefix = (uint8) prefix_len;
				}
				if (this.addresses.contains(item)) {
					continue;
				}
				this.addresses.add(item);
			}
			foreach (var item in this.addresses) {
				var inet = item.address;
				if (inet.is_loopback || inet.is_link_local || inet.is_any || inet.is_multicast) {
					continue;
				}
				unowned uint8[] bytes = inet.to_bytes();
				if (inet.get_family() == GLib.SocketFamily.IPV4 &&
					(bytes[0] == 10 ||
					(bytes[0] == 172 && bytes[1] >= 16 && bytes[1] <= 31) ||
					(bytes[0] == 192 && bytes[1] == 168))) {
					continue;
				}
				if (inet.get_family() == GLib.SocketFamily.IPV6 &&
					(bytes[0] == 0xfc || bytes[0] == 0xfd)) {
					continue;
				}
				item.is_internal = false;
			}
		}

		/**
		 * Local address the kernel would use as the source.
		 *
		 * The choice is remembered. A missing route, or a source that is
		 * not one of {@link addresses}, returns null.
		 *
		 * @param address destination
		 * @return the preferred source, or null when no route exists
		 */
		public Address? route(GLib.InetAddress address)
		{
			var key = address.to_string();
			if (this.routes.has_key(key)) {
				return this.routes.get(key);
			}
			if (this.unrouted.contains(key) || !this.ready) {
				return null;
			}
			var inet = Argus.Shared.Net.Route.preferred_source(address);
			if (inet == null) {
				this.unrouted.add(key);
				return null;
			}
			foreach (var item in this.addresses) {
				if (!item.address.equal(inet)) {
					continue;
				}
				this.routes.set(key, item);
				return item;
			}
			this.unrouted.add(key);
			return null;
		}

		/**
		 * Public IPv4 address seen for this machine.
		 *
		 * Resolves ifconfig.me as IPv4 and connects there with
		 * libsoup. The reply body is the address. Local
		 * interfaces are not consulted.
		 *
		 * @return that address
		 * @throws GLib.Error when the lookup or the request fails,
		 *   or the body is not an IPv4 address
		 */
		public string public_ip() throws GLib.Error
		{
			var found = GLib.Resolver.get_default().lookup_by_name_with_flags(
				"ifconfig.me", GLib.ResolverNameLookupFlags.IPV4_ONLY, null);
			if (found.length() == 0) {
				throw new GLib.ResolverError.NOT_FOUND("ifconfig.me");
			}
			var session = new Soup.Session.with_options(
				"remote-connectable", new GLib.InetSocketAddress(found.nth_data(0), 443),
				null);
			var message = new Soup.Message("GET", "https://ifconfig.me");
			message.request_headers.append("User-Agent", "argusrm");
			message.request_headers.append("Accept", "text/plain");
			var body = session.send_and_read(message, null);
			if (message.status_code != 200) {
				throw new GLib.IOError.FAILED("ifconfig.me returned %u".printf(message.status_code));
			}
			var text = ((string) body.get_data()).strip();
			var inet = new GLib.InetAddress.from_string(text);
			if (inet == null || inet.get_family() != GLib.SocketFamily.IPV4) {
				throw new GLib.IOError.FAILED("ifconfig.me returned %s".printf(text));
			}
			return inet.to_string();
		}
	}
}
