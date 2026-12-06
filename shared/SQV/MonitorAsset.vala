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
	 * One machine offering the check selected in Edit Monitor.
	 *
	 * A row links to its {@link SQT.MonitorCheck} and shows whether it
	 * follows the global setting or is explicitly disabled.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var row = new MonitorAsset() { check_id = 1, machine = "office" };
	 * row.enabled = -1;
	 * }}}
	 */
	public class MonitorAsset : GLib.Object, OLLMrpc.Bin.Serializable
	{
		public int64 check_id { get; set; default = 0; }
		public string machine { get; set; default = ""; }

		/**
		 * Zero follows the global setting. Minus one disables the check.
		 */
		public int enabled { get; set; default = 0; }

		/**
		 * The dialog's draft choice. ''enabled'' holds the saved choice.
		 */
		public bool use_default { get; set; default = true; }

		/**
		 * Show the edit icon when the draft enables this check.
		 */
		public bool edit_visible { get; set; default = false; }

		/**
		 * Serialize the asset without its dialog state.
		 *
		 * @param ctx active binary RPC stream
		 * @param prop property to serialize
		 * @throws GLib.Error if writing the property fails
		 */
		public override void bin_write_prop(OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			if (prop.name == "use-default" || prop.name == "edit-visible") {
				return;
			}
			this.bin_default_write_prop(ctx, prop);
		}

		/**
		 * Register the wire name ''Argus.MonitorAsset''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.MonitorAsset", typeof(MonitorAsset));
		}
	}
}
