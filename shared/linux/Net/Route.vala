/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Shared.Net
{
	/**
	 * Kernel route lookups (Linux netlink).
	 */
	public class Route : GLib.Object
	{
		/**
		 * @param host destination hostname or IP
		 * @return false when there is no routable path
		 */
		public static bool can_route_to(string host)
		{
			if (host == "") {
				return false;
			}
			GLib.InetAddress? address = new GLib.InetAddress.from_string(host);
			if (address == null) {
				try {
					var resolved = GLib.Resolver.get_default().lookup_by_name(host);
					if (resolved.length() == 0) {
						return false;
					}
					address = resolved.nth_data(0);
				} catch (GLib.Error e) {
					return false;
				}
			}
			return Route.preferred_source(address) != null;
		}

		/**
		 * Preferred source the kernel would use toward ''destination''.
		 *
		 * Same netlink lookup as {@link Argus.Server.Net.Interfaces.route}; no
		 * check that the source is a local {@link Argus.Server.Net.Address}.
		 *
		 * @return the source, or null when there is no route
		 */
		public static GLib.InetAddress? preferred_source(GLib.InetAddress destination)
		{
			if (destination == null) {
				return null;
			}
			var sock = new Nl.Socket();
			if (sock.connect(Nl.NETLINK_ROUTE) != 0) {
				return null;
			}
			var key = destination.to_string();
			if (destination.get_family() != GLib.SocketFamily.IPV4 &&
				destination.get_family() != GLib.SocketFamily.IPV6) {
				return null;
			}
			var af = destination.get_family() == GLib.SocketFamily.IPV6 ?
				Posix.AF_INET6 : Posix.AF_INET;
			var length = af == Posix.AF_INET6 ? 16 : 4;
			var raw = new uint8[length];
			uint8* packed = raw;
			if (Posix.inet_pton(af, key, packed) != 1) {
				return null;
			}
			var dest = new Nl.Address(af, raw);
			unowned Nl.Route? found = null;
			if (Nl.Route.lookup(sock, dest, out found) != 0 || found == null) {
				return null;
			}
			unowned Nl.Address? src = found.get_pref_src();
			if (src == null ||
				(src.get_family() != Posix.AF_INET &&
				src.get_family() != Posix.AF_INET6) ||
				(src.get_len() != 4 && src.get_len() != 16)) {
				found.unref();
				return null;
			}
			var family = src.get_family() == Posix.AF_INET6 ?
				GLib.SocketFamily.IPV6 : GLib.SocketFamily.IPV4;
			var copy = new uint8[(int) src.get_len()];
			GLib.Memory.copy((void*) copy, src.binary(), src.get_len());
			found.unref();
			return new GLib.InetAddress.from_bytes(copy, family);
		}

		/**
		 * Default IPv4 gateway from the kernel route table.
		 *
		 * @return dotted quad, or "" when there is none
		 */
		public string gateway()
		{
			var nl = new Nl.Socket();
			if (nl.connect(Nl.NETLINK_ROUTE) != 0) {
				return "";
			}
			/* 0.0.0.0 is ''local'' on Linux (see ''ip route get 0.0.0.0'').
			 * Ask which gateway would carry traffic off-LAN instead. */
			var raw = new uint8[4] { 8, 8, 8, 8 };
			var dest = new Nl.Address(Posix.AF_INET, raw);
			unowned Nl.Route? found = null;
			if (Nl.Route.lookup(nl, dest, out found) != 0 || found == null) {
				return "";
			}
			unowned Nl.Nexthop? hop = found.nexthop(0);
			if (hop == null) {
				found.unref();
				return "";
			}
			unowned Nl.Address? via = hop.get_gateway();
			if (via == null ||
				via.get_family() != Posix.AF_INET ||
				via.get_len() != 4) {
				found.unref();
				return "";
			}
			var copy = new uint8[4];
			GLib.Memory.copy((void*) copy, via.binary(), 4);
			found.unref();
			var o0 = (int) copy[0];
			var o1 = (int) copy[1];
			var o2 = (int) copy[2];
			var o3 = (int) copy[3];
			return @"$(o0).$(o1).$(o2).$(o3)";
		}

		/**
		 * DNS lookup of ''name'' on the default gateway.
		 *
		 * Asks that gateway, through ldns, for an A record.
		 * True when one answer is ''address''. The caller
		 * passes both strings.
		 *
		 * @param name DNS name to ask the gateway for
		 * @param address IPv4 that record must be
		 * @return true when one answer equals ''address''
		 */
		public virtual bool dns_lookup(string name, string address)
		{
			if (name == "" || address == "") {
				return false;
			}
			var gateway = this.gateway();
			if (gateway == "") {
				GLib.warning("no default gateway");
				return false;
			}
			var res = new Ldns.Resolver() {
				retrans = 2,
				retry = 1
			};
			var ns = Ldns.Rdf.from_str(Ldns.RDF_TYPE_A, gateway);
			if (ns == null) {
				return false;
			}
			if (res.push_nameserver(ns) != Ldns.STATUS_OK) {
				return false;
			}
			var qname = Ldns.Rdf.from_str(Ldns.RDF_TYPE_DNAME, name);
			if (qname == null) {
				return false;
			}
			var pkt = res.query(
				qname,
				Ldns.RR_TYPE_A,
				Ldns.RR_CLASS_IN,
				Ldns.RD);
			if (pkt == null) {
				return false;
			}
			var answers = pkt.by_type(Ldns.RR_TYPE_A, Ldns.SECTION_ANSWER);
			if (answers == null) {
				return false;
			}
			var want = Ldns.Rdf.from_str(Ldns.RDF_TYPE_A, address);
			if (want == null) {
				return false;
			}
			size_t i = 0;
			while (i < answers.count()) {
				unowned Ldns.Rdf? got = answers.rr(i).a_address();
				if (got != null && Ldns.Rdf.compare(got, want) == 0) {
					return true;
				}
				i++;
			}
			return false;
		}
	}
}