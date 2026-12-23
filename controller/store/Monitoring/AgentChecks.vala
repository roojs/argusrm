/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Store.Monitoring
{
	/**
	 * Checks and latest results for one agent.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var checks = new AgentChecks(app);
	 * checks.load(1);
	 * }}}
	 */
	public class AgentChecks : GLib.Object, GLib.ListModel
	{
		private Application app;
		private Gee.ArrayList<Argus.Shared.SQT.MonitorState> rows {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
		}
		private int epoch = 0;
		private int agent_id = 0;

		public bool busy { get; private set; default = false; }
		public signal void failed(string message);

		/**
		 * Create the model for the controller's server connection.
		 *
		 * @param app controller process
		 */
		public AgentChecks(Application app)
		{
			this.app = app;
		}

		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.SQT.MonitorState);
		}

		public uint get_n_items()
		{
			return (uint) this.rows.size;
		}

		public GLib.Object? get_item(uint position)
		{
			if (position >= (uint) this.rows.size) {
				return null;
			}
			return this.rows.get((int) position);
		}

		/**
		 * Load the checks for ''agent_id''.
		 *
		 * A repeat for the agent already loading is ignored.
		 * Switching agent drops the rows now showing. The same
		 * agent keeps each check that is still listed and updates
		 * that row in place.
		 *
		 * @param agent_id selected agent
		 */
		public void load(int agent_id)
		{
			if (this.busy && agent_id == this.agent_id) {
				return;
			}
			this.busy = true;
			if (agent_id != this.agent_id && this.rows.size > 0) {
				var removed = this.get_n_items();
				this.rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
				this.items_changed(0, removed, 0);
			}
			this.agent_id = agent_id;
			this.epoch++;
			var epoch = this.epoch;
			var request = new OLLMrpc.Request() {
				method = "MonitorCheck.list",
				args = OLLMrpc.args("i", agent_id)
			};
			this.app.rpc.call.begin(request, (obj, res) => {
				if (epoch != this.epoch) {
					return;
				}
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not load monitors: " + e.message);
					}
					return;
				}
				if (response.error != null) {
					this.busy = false;
					this.failed("Could not load monitors: " + response.error.message);
					return;
				}
				var snapshot = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
				if (response.retval.type() != GLib.Type.INVALID) {
					snapshot = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
				}
				foreach (var incoming in snapshot) {
					incoming.display_status = (Argus.Shared.Monitoring.CheckStatus) incoming.current_state;
				}
				if (this.rows.size == 0) {
					this.rows = snapshot;
					this.items_changed(0, 0, this.get_n_items());
					this.busy = false;
					return;
				}
				var by_id = new Gee.HashMap<int, Argus.Shared.SQT.MonitorState>();
				foreach (var row in this.rows) {
					by_id.set((int) row.check_id, row);
				}
				var seen = new Gee.HashSet<int>();
				foreach (var incoming in snapshot) {
					var id = (int) incoming.check_id;
					if (!by_id.has_key(id)) {
						continue;
					}
					seen.add(id);
					var row = by_id.get(id);
					var text_changed = row.view_check_name != incoming.view_check_name ||
						row.view_service_description != incoming.view_service_description ||
						row.plugin_output != incoming.plugin_output ||
						row.issue_since_ts != incoming.issue_since_ts ||
						row.last_state_change_ts != incoming.last_state_change_ts ||
						row.last_hard_change_ts != incoming.last_hard_change_ts ||
						row.received_ts != incoming.received_ts;
					if (!text_changed) {
						row.copy_from(incoming, new string[0]);
						continue;
					}
					var index = this.rows.index_of(row);
					this.rows.set(index, incoming);
					this.items_changed((uint) index, 1, 1);
				}
				for (var i = this.rows.size - 1; i >= 0; i--) {
					if (seen.contains((int) this.rows.get(i).check_id)) {
						continue;
					}
					this.rows.remove_at(i);
					this.items_changed((uint) i, 1, 0);
				}
				foreach (var incoming in snapshot) {
					if (seen.contains((int) incoming.check_id)) {
						continue;
					}
					var place = 0;
					while (place < this.rows.size &&
						this.rows.get(place).view_check_name.ascii_casecmp(incoming.view_check_name) < 0) {
						place++;
					}
					this.rows.insert(place, incoming);
					this.items_changed((uint) place, 0, 1);
				}
				this.busy = false;
			});
		}

		/**
		 * Save one tick.
		 *
		 * True removes a disable. False stores one. The caller has
		 * already rejected a tick when the global default is off.
		 * The tick column is bound to ''view_enabled'', so setting
		 * that property moves the box.
		 *
		 * @param row check that was ticked
		 * @param active true when the box is now ticked
		 */
		public void save_one(Argus.Shared.SQT.MonitorState row, bool active)
		{
			if (this.busy || this.agent_id < 1 || row.check_id < 1) {
				return;
			}
			row.view_forced_off = !active;
			row.view_enabled = active && row.view_global_enabled;
			var changed = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			changed.add(row);
			this.send(changed, active ? 0 : -1);
		}

		/**
		 * Save every check on the loaded agent.
		 *
		 * True clears saved disables, including rows hidden by search.
		 * False writes a disable on each check that does not have one.
		 * A check whose global default is off stays unticked after a clear.
		 *
		 * @param enabled true to follow the global setting
		 */
		public void save_all(bool enabled)
		{
			if (this.busy || this.agent_id < 1) {
				return;
			}
			var changed = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			foreach (var row in this.rows) {
				if (row.view_forced_off != enabled) {
					continue;
				}
				row.view_forced_off = !enabled;
				row.view_enabled = enabled && row.view_global_enabled;
				changed.add(row);
			}
			if (changed.size == 0) {
				return;
			}
			this.send(changed, enabled ? 0 : -1);
		}

		/**
		 * Send one enablement for the rows already updated on screen.
		 *
		 * A failure writes the previous flags back onto those same rows.
		 * The tick column follows ''view_enabled''.
		 *
		 * @param changed rows whose flags were just set
		 * @param enabled 0 to follow the global setting, or -1 to disable
		 */
		private void send(Gee.ArrayList<Argus.Shared.SQT.MonitorState> changed, int enabled)
		{
			this.busy = true;
			var epoch = this.epoch;
			var agent_id = this.agent_id;
			var ids = new int[changed.size];
			for (var i = 0; i < changed.size; i++) {
				ids[i] = (int) changed.get(i).check_id;
			}
			var request = new OLLMrpc.Request() {
				method = "MonitorCheck.enable",
				args = OLLMrpc.args("aii", ids, ids.length, enabled)
			};
			this.app.rpc.call.begin(request, (obj, res) => {
				if (epoch != this.epoch || agent_id != this.agent_id) {
					return;
				}
				var failed = "";
				try {
					var response = this.app.rpc.call.end(res);
					if (response.error != null) {
						failed = response.error.message;
					}
				} catch (GLib.Error e) {
					failed = e.message;
				}
				if (failed != "") {
					var forced = enabled == 0;
					foreach (var row in changed) {
						row.view_forced_off = forced;
						row.view_enabled = !forced && row.view_global_enabled;
					}
					this.busy = false;
					this.failed("Could not update monitors: " + failed);
					return;
				}
				this.busy = false;
			});
		}
	}
}
