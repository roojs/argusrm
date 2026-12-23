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
		 * Daemon of the peer that will read this object.
		 *
		 * Set from the controller hello version before the assets
		 * reply. Not stored, and omitted on the wire.
		 */
		public OLLMrpc.Daemon peer { get; set; default = new OLLMrpc.Daemon(); }
		public int64 agent_id { get; set; default = 0; }
		// Machine facts for Edit Monitor → Assets (controllers 0.1.158+). See bin_write_prop.
		public string view_computer_name { get; set; default = ""; }
		public int64 view_parent_id { get; set; default = 0; }
		public string view_host { get; set; default = ""; }
		public string view_hostname { get; set; default = ""; }
		public string view_requester { get; set; default = ""; }

		/** Display name only; not serialized. */
		public string view_name {
			owned get {
				var name = this.view_computer_name;
				if (name == "") {
					name = this.view_hostname;
				}
				if (name == "") {
					name = this.view_requester;
				}
				if (name == "") {
					name = this.agent_id.to_string();
				}
				return name;
			}
		}

		/**
		 * Assets grid label. **0.1.158+** uses facts; **before 0.1.158** uses
		 * legacy {@link machine} from SQL.
		 */
		public string view_machine {
			owned get {
				if (this.view_computer_name != "" || this.view_parent_id != 0 ||
					this.view_hostname != "" || this.view_requester != "") {
					if (this.view_parent_id != 0 && this.view_host != "") {
						return this.view_host + " · " + this.view_name;
					}
					return this.view_name;
				}
				return this.machine;
			}
		}

		/**
		 * Zero follows the global setting. Minus one disables the check.
		 */
		public int enabled { get; set; default = 0; }

		/**
		 * The dialog's draft choice. ''enabled'' holds the saved choice.
		 */
		public bool use_default { get; set; default = true; }

		/**
		 * Show the edit icon when the draft enables this check
		 * and this machine is not the one already open.
		 */
		public bool edit_visible { get; set; default = false; }

		/**
		 * True when this machine stores a description or timing
		 * that is not a plain disable.
		 */
		public bool overriding { get; set; default = false; }

		/**
		 * Stored description, or empty when {@link overriding} is false.
		 */
		public string override_description { get; set; default = ""; }

		/**
		 * Stored check interval in seconds, or zero when there is none.
		 */
		public int64 override_interval { get; set; default = 0; }

		/**
		 * Stored timeout in seconds, or zero when there is none.
		 */
		public int64 override_timeout { get; set; default = 0; }

		/**
		 * Stored retry in seconds, or zero when there is none.
		 */
		public int64 override_retry { get; set; default = 0; }

		/**
		 * Stored attempt count, or zero when there is none.
		 */
		public int64 override_attempts { get; set; default = 0; }

		/**
		 * Latest {@link Monitoring.CheckStatus} as an integer.
		 * Minus one when this machine has no result yet.
		 */
		public int current_state { get; set; default = -1; }

		/**
		 * Controller-only severity for the Status column.
		 */
		public Monitoring.CheckStatus display_status {
			get; set; default = Monitoring.CheckStatus.UNCHECKED;
		}

		/**
		 * Tooltip for the value shown by the Status renderer.
		 */
		public string tooltip_display_status {
			get { return this.display_status.label(); }
		}

		/**
		 * Serialize the asset without its dialog state.
		 *
		 * @param ctx active binary RPC stream
		 * @param prop property to serialize
		 * @throws GLib.Error if writing the property fails
		 */
		public override void bin_write_prop(OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			switch (prop.name) {
				case "use-default":
				case "edit-visible":
				case "view-name":
				case "view-machine":
				case "peer":
				case "display-status":
				case "tooltip-display-status":
					return;

				case "current-state":
					if (this.peer.compare("0.1.158", 3) < 0) {
						return;
					}
					break;

				case "machine":
					if (this.peer.compare("0.1.158", 3) >= 0) {
						return;
					}
					break;

				case "agent-id":
				case "view-computer-name":
				case "view-parent-id":
				case "view-host":
				case "view-hostname":
				case "view-requester":
					if (this.peer.compare("0.1.158", 3) < 0) {
						return;
					}
					break;

				default:
					break;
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
