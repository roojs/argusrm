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
	 * List model of current issues returned by the server.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var issues = new Issues(app);
	 * issues.load.begin();
	 * }}}
	 */
	public class Issues : GLib.Object, GLib.ListModel
	{
		private Application app;
		private Gee.ArrayList<Argus.Shared.SQT.MonitorState> rows {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
		}
		private Gee.HashSet<int> pending {
			get; set; default = new Gee.HashSet<int>();
		}
		private Gee.HashSet<int> arrived {
			get; set; default = new Gee.HashSet<int>();
		}
		private int64 spin_from = 0;
		private uint deadline_id = 0;
		private uint check_revision = 0;

		public bool busy { get; private set; default = false; }

		/**
		 * True while selected rows still show the status spinner.
		 */
		public bool checking { get; private set; default = false; }

		/**
		 * The list call failed.
		 *
		 * @param message server or transport message
		 */
		public signal void failed(string message);

		/**
		 * Emitted when a requested check cannot finish in the grid.
		 *
		 * @param message details for the controller toast
		 */
		public signal void check_failed(string message);

		/**
		 * Create the model for the controller's server connection.
		 *
		 * @param app controller process
		 */
		public Issues(Application app)
		{
			this.app = app;
			this.app.rpc.notification.connect((notification) => {
				if (notification.method != "controller.monitor_checked") {
					return;
				}
				var result = (Argus.Shared.SQT.MonitorState) notification.args.get(0).get_object();
				int id = (int) result.check_id;
				if (!this.pending.contains(id) || this.arrived.contains(id)) {
					return;
				}
				this.arrived.add(id);
				this.check_revision++;
				int64 left = 2 * GLib.TimeSpan.SECOND -
					(GLib.get_monotonic_time() - this.spin_from);
				// Keep the status spinner up for at least two seconds.
				if (left >= 1000) {
					GLib.Timeout.add((uint) (left / 1000), () => {
						this.apply(result);
						return GLib.Source.REMOVE;
					});
					return;
				}
				this.apply(result);
			});
		}

		/**
		 * Show one finished check in the grid.
		 *
		 * An OK result leaves the list. Any other result updates that row.
		 * The status spinner stays until this runs.
		 *
		 * @param result check reported by the server
		 */
		private void apply(Argus.Shared.SQT.MonitorState result)
		{
			int id = (int) result.check_id;
			if (!this.pending.remove(id)) {
				return;
			}
			this.arrived.remove(id);
			var index = 0;
			while (index < this.rows.size && this.rows.get(index).check_id != result.check_id) {
				index++;
			}
			var status = (Argus.Shared.Monitoring.CheckStatus) result.current_state;
			if (status == Argus.Shared.Monitoring.CheckStatus.OK) {
				if (index < this.rows.size) {
					this.rows.remove_at(index);
					this.items_changed((uint) index, 1, 0);
				}
			}
			if (status != Argus.Shared.Monitoring.CheckStatus.OK && index == this.rows.size) {
				result.display_status = status;
				this.rows.add(result);
				this.items_changed((uint) index, 0, 1);
			}
			if (status != Argus.Shared.Monitoring.CheckStatus.OK && index != this.rows.size) {
				var row = this.rows.get(index);
				row.copy_from(result, { "display-status" });
				row.display_status = status;
				this.items_changed((uint) index, 1, 1);
			}
			if (this.pending.size == 0 && this.checking) {
				if (this.deadline_id != 0) {
					GLib.Source.remove(this.deadline_id);
					this.deadline_id = 0;
				}
				this.checking = false;
			}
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
		 * Replace the issue list after a successful refresh.
		 *
		 * @param quiet suppress a toast for a background refresh
		 */
		public async void load(bool quiet = false)
		{
			if (this.busy) {
				return;
			}
			this.busy = true;
			// Avoid object initializers in async Vala methods.
			var request = new OLLMrpc.Request();
			request.method = "MonitorCheck.issues";
			var revision = this.check_revision;
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(request);
			} catch (GLib.Error e) {
				this.busy = false;
				if (!quiet) {
					this.failed(e.message);
				}
				return;
			}
			if (revision != this.check_revision) {
				this.busy = false;
				return;
			}
			var snapshot = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			if (response.retval.type() != GLib.Type.INVALID) {
				snapshot = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
			}
			var previous = new Gee.HashMap<int, Argus.Shared.SQT.MonitorState>();
			foreach (var row in this.rows) {
				previous.set((int) row.check_id, row);
			}
			for (var i = 0; i < snapshot.size; i++) {
				var incoming = snapshot.get(i);
				var row = previous.get((int) incoming.check_id);
				if (row == null) {
					continue;
				}
				row.copy_from(incoming, { "display-status" });
				snapshot.set(i, row);
			}
			// An OK result leaves the server list at once. Keep that row
			// until the status spinner has been up for two seconds.
			var listed = new Gee.HashSet<int>();
			foreach (var incoming in snapshot) {
				listed.add((int) incoming.check_id);
			}
			foreach (var row in previous.values) {
				if (!this.pending.contains((int) row.check_id)) {
					continue;
				}
				if (listed.contains((int) row.check_id)) {
					continue;
				}
				snapshot.add(row);
			}
			var removed = this.get_n_items();
			this.rows = snapshot;
			foreach (var row in this.rows) {
				var status = (Argus.Shared.Monitoring.CheckStatus) row.current_state;
				if (this.pending.contains((int) row.check_id)) {
					status = Argus.Shared.Monitoring.CheckStatus.CHECKING;
				}
				if (row.display_status != status) {
					row.display_status = status;
				}
			}
			if (this.pending.size == 0 && this.checking) {
				if (this.deadline_id != 0) {
					GLib.Source.remove(this.deadline_id);
					this.deadline_id = 0;
				}
				this.checking = false;
			}
			this.items_changed(0, removed, this.get_n_items());
			this.busy = false;
		}

		/**
		 * Ask the server to run the selected checks on their agents.
		 *
		 * The status spinner stays up for at least two seconds, then the
		 * row shows the returned result.
		 *
		 * @param ids check IDs captured from the grid selection
		 */
		public async void check(int[] ids)
		{
			// Update frees `ids` when the click handler returns, at this yield.
			var selected = ids[0:ids.length];
			this.checking = true;
			this.spin_from = GLib.get_monotonic_time();
			foreach (var id in selected) {
				this.pending.add(id);
				this.arrived.remove(id);
			}
			foreach (var row in this.rows) {
				var status = (Argus.Shared.Monitoring.CheckStatus) row.current_state;
				if (this.pending.contains((int) row.check_id)) {
					status = Argus.Shared.Monitoring.CheckStatus.CHECKING;
				}
				if (row.display_status != status) {
					row.display_status = status;
				}
			}
			if (this.deadline_id != 0) {
				GLib.Source.remove(this.deadline_id);
			}
			this.deadline_id = GLib.Timeout.add_seconds(120, () => {
				this.deadline_id = 0;
				this.check_failed("No result for %d checks".printf(this.pending.size));
				this.pending.clear();
				this.arrived.clear();
				foreach (var row in this.rows) {
					var status = (Argus.Shared.Monitoring.CheckStatus) row.current_state;
					if (row.display_status != status) {
						row.display_status = status;
					}
				}
				this.checking = false;
				return GLib.Source.REMOVE;
			});

			var request = new OLLMrpc.Request() {
				method = "MonitorCheck.check"
			};
			request.args = OLLMrpc.args("ai", selected, selected.length);
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(request);
			} catch (GLib.Error e) {
				this.pending.clear();
				this.arrived.clear();
				foreach (var row in this.rows) {
					var status = (Argus.Shared.Monitoring.CheckStatus) row.current_state;
					if (row.display_status != status) {
						row.display_status = status;
					}
				}
				this.checking = false;
				if (this.deadline_id != 0) {
					GLib.Source.remove(this.deadline_id);
					this.deadline_id = 0;
				}
				this.check_failed("Could not request checks: " + e.message);
				return;
			}
			var accepted = new Gee.HashSet<int>();
			if (response.retval.type() != GLib.Type.INVALID) {
				var returned = response.retval.dup_variant();
				for (var i = 0; i < returned.n_children(); i++) {
					accepted.add(returned.get_child_value(i).get_int32());
				}
			}
			var rejected = 0;
			foreach (var id in selected) {
				if (!accepted.contains(id)) {
					rejected++;
					this.pending.remove(id);
					this.arrived.remove(id);
				}
			}
			foreach (var row in this.rows) {
				var status = (Argus.Shared.Monitoring.CheckStatus) row.current_state;
				if (this.pending.contains((int) row.check_id)) {
					status = Argus.Shared.Monitoring.CheckStatus.CHECKING;
				}
				if (row.display_status != status) {
					row.display_status = status;
				}
			}
			if (this.pending.size == 0 && this.checking) {
				if (this.deadline_id != 0) {
					GLib.Source.remove(this.deadline_id);
					this.deadline_id = 0;
				}
				this.checking = false;
			}
			if (rejected != 0) {
				this.check_failed("Could not send %d selected checks".printf(rejected));
			}
		}
	}
}
