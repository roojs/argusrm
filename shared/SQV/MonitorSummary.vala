/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Shared.SQV
{
	/**
	 * One available check name and its global settings, if saved.
	 *
	 * The server counts the machines that offer the check. The
	 * {@link SQT.MonitorService} has ID zero before settings are saved.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var row = new Argus.Shared.SQV.MonitorSummary();
	 * row.check_name = "check_disk";
	 * row.machine_count = 2;
	 * }}}
	 */
	public class MonitorSummary : GLib.Object, OLLMrpc.Bin.Serializable
	{
		public string check_name { get; set; default = ""; }
		public int machine_count { get; set; default = 0; }
		public int enabled_count { get; set; default = 0; }

		/**
		 * Saved global description, or empty before defaults are saved.
		 */
		public string service_description { get; set; default = ""; }

		public Argus.Shared.SQT.MonitorService settings { get; set; default = new Argus.Shared.SQT.MonitorService(); }

		/**
		 * Register the wire name ''Argus.MonitorSummary''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.MonitorSummary", typeof(MonitorSummary));
		}
	}
}
