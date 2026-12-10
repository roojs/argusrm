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
	 * Route lookups on Android.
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
		 * @return ""
		 */
		public string gateway()
		{
			return "";
		}

		/**
		 * @param name DNS name
		 * @param address IPv4 to match
		 * @return false
		 */
		public virtual bool dns_lookup(string name, string address)
		{
			return false;
		}
	}
}
