/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Shared.Net {
	/**
	 * Route lookups on Windows.
	 */
	public class Route : Object {
		/**
		 * @param host destination hostname or IP
		 * @return true
		 */
		public static bool can_route_to(string host)
		{
			return true;
		}

		/**
		 * @param destination address to reach
		 * @return null
		 */
		public static GLib.InetAddress? preferred_source(GLib.InetAddress destination)
		{
			return null;
		}

		/**
		 * Default IPv4 gateway from the route table.
		 *
		 * @return dotted quad, or "" when there is none
		 */
		public string gateway()
		{
			Win32.IpForwardRow row = {};
			if (Win32.get_best_route(0, 0, out row) != 0) {
				return "";
			}
			var hop = row.next_hop;
			var o0 = (int) (hop & 0xff);
			var o1 = (int) ((hop >> 8) & 0xff);
			var o2 = (int) ((hop >> 16) & 0xff);
			var o3 = (int) ((hop >> 24) & 0xff);
			if (o0 == 0 && o1 == 0 && o2 == 0 && o3 == 0) {
				return "";
			}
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

		/**
		 * Whether an IPv4 is available on a local interface.
		 *
		 * Scans every adapter from ''GetAdaptersAddresses'': IPv4
		 * unicast only (anycast and multicast skipped). True when
		 * ''address'' matches one of those assignments. Office
		 * rebroadcast must not mDNS-advertise an address the
		 * controller already has locally.
		 *
		 * @param address IPv4 in dotted decimal (open-reply publish address)
		 * @return true when ''address'' is on a local interface here
		 */
		public static bool is_ipv4_available(string address)
		{
			if (address == "") {
				return false;
			}
			var inet = new GLib.InetAddress.from_string(address);
			if (inet == null || inet.get_family() != GLib.SocketFamily.IPV4) {
				return false;
			}
			unowned uint8[] packed = inet.to_bytes();
			uint32 want = 0;
			GLib.Memory.copy(&want, packed, 4);
			uint32 buflen = 15000;
			uint8[] buffer = new uint8[buflen];
			var flags = Win32.GAA_FLAG_SKIP_ANYCAST | Win32.GAA_FLAG_SKIP_MULTICAST;
			var status = Win32.get_adapters_addresses(Win32.AF_INET, flags, null,
				(Win32.IpAdapterAddresses*) buffer, &buflen);
			if (status == Win32.ERROR_BUFFER_OVERFLOW) {
				buffer = new uint8[buflen];
				status = Win32.get_adapters_addresses(Win32.AF_INET, flags, null,
					(Win32.IpAdapterAddresses*) buffer, &buflen);
			}
			if (status != Win32.ERROR_SUCCESS) {
				GLib.warning("get adapters addresses failed: %u", status);
				return false;
			}
			unowned Win32.IpAdapterAddresses* adapter =
				(Win32.IpAdapterAddresses*) buffer;
			while (adapter != null) {
				unowned Win32.IpAdapterUnicastAddress* uni =
					adapter.FirstUnicastAddress;
				while (uni != null) {
					if (uni.Address.lpSockaddr != null &&
							uni.Address.iSockaddrLength >=
							(int) sizeof(Win32.SockaddrIn)) {
						unowned Win32.SockaddrIn* sa =
							(Win32.SockaddrIn*) uni.Address.lpSockaddr;
						if (sa.sin_family == Win32.AF_INET &&
								sa.sin_addr.S_addr == want) {
							return true;
						}
					}
					uni = uni.Next;
				}
				adapter = adapter.Next;
			}
			return false;
		}
	}
}
