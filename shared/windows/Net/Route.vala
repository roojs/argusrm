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
	}
}
