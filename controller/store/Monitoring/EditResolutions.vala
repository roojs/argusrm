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
	 * Script list for the shared resolutions page.
	 *
	 * Loads the ticks for one check and stages Offer and Auto
	 * until the dialog saves. A machine list can follow the
	 * global rows instead. Only one script stays automatic.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new EditResolutions(app);
	 * store.load.begin("check_apt");
	 * }}}
	 */
	public class EditResolutions : GLib.Object, GLib.ListModel
	{
		private Application app;
		private string check_name = "";
		private int64 check_id = 0;
		private string saved_auto = "";
		private bool saved_use_global = true;
		private Gee.ArrayList<Argus.Shared.SQT.Script> rows {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.Script>();
		}
		private Gee.HashSet<string> saved_offer {
			get; set; default = new Gee.HashSet<string>();
		}

		public bool busy { get; private set; default = false; }
		public bool loaded { get; private set; default = false; }
		public bool dirty { get; private set; default = false; }

		/**
		 * True when the loaded check already offers a script.
		 */
		public bool any_selected { get; private set; default = false; }

		/**
		 * True when this list is one machine's rows.
		 *
		 * Use global then clears those rows on save.
		 */
		public bool for_machine { get; set; default = false; }

		private bool use_global_flag = true;

		/**
		 * True when a machine list is following the global rows.
		 *
		 * On a machine list, changing it recomputes dirty.
		 */
		public bool use_global {
			get { return this.use_global_flag; }
			set {
				this.use_global_flag = value;
				if (this.for_machine) {
					this.refresh_dirty();
				}
			}
		}
		public Gee.ArrayList<string> apps {
			get; private set; default = new Gee.ArrayList<string>();
		}
		public signal void failed(string message);

		/**
		 * Create the store. The check name arrives with each load.
		 *
		 * @param app controller process with an open server connection
		 */
		public EditResolutions(Application app)
		{
			this.app = app;
		}

		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.SQT.Script);
		}

		public uint get_n_items()
		{
			return (uint) this.rows.size;
		}

		public GLib.Object? get_item(uint position)
		{
			if (position >= this.get_n_items()) {
				return null;
			}
			return this.rows.get((int) position);
		}

		/**
		 * Load the global resolutions for one check.
		 *
		 * A name always reloads that check. An empty name loads the
		 * check already set, and does nothing when that list is loaded.
		 * A check id below zero keeps the id already set.
		 *
		 * @param check_name exact check name, or empty to repeat the last load
		 * @param check_id ''monitor_check.id'', zero for the global rows, or below zero to keep the current id
		 */
		public async void load(string check_name = "", int64 check_id = -1)
		{
			if (this.busy) {
				return;
			}
			if (check_name != "") {
				this.check_name = check_name;
			}
			if (check_id >= 0) {
				this.check_id = check_id;
			}
			if (check_name == "" && (this.loaded || this.check_name == "")) {
				return;
			}
			this.busy = true;
			var removed = this.get_n_items();
			this.rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			this.saved_offer.clear();
			this.saved_auto = "";
			this.apps = new Gee.ArrayList<string>();
			this.any_selected = false;
			this.dirty = false;
			this.loaded = false;
			if (removed > 0) {
				this.items_changed(0, removed, 0);
			}
			var request = new OLLMrpc.Request() {
				method = "Script.resolutions",
				args = OLLMrpc.args("si", this.check_name, this.check_id)
			};
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(request);
			} catch (GLib.Error e) {
				this.busy = false;
				if (this.app.rpc.connected) {
					this.failed(e.message);
				}
				return;
			}
			if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
				var got = (Gee.ArrayList<Argus.Shared.SQT.Script>) response.retval.get_object();
				if (got != null) {
					this.rows = got;
				}
			}
			var seen = new Gee.HashSet<string>();
			foreach (var row in this.rows) {
				var key = row.id.to_string();
				if (row.resolution_is_selected) {
					this.saved_offer.add(key);
					this.any_selected = true;
				}
				if (row.resolution_is_automatic) {
					this.saved_auto = key;
				}
				if (row.app != "" && !seen.contains(row.app)) {
					seen.add(row.app);
					this.apps.add(row.app);
				}
			}
			this.apps.sort((a, b) => {
				return a.ascii_casecmp(b);
			});
			this.saved_use_global = true;
			if (this.for_machine && this.any_selected) {
				this.saved_use_global = false;
			}
			this.use_global = this.saved_use_global;
			this.dirty = false;
			this.items_changed(0, 0, this.get_n_items());
			this.loaded = true;
			this.busy = false;
		}

		/**
		 * Stage one Offer or Auto tick.
		 *
		 * Auto offers that script and clears Auto on the others.
		 * Clearing Offer clears Auto.
		 *
		 * @param script the row that was ticked
		 * @param column ''resolution-is-selected'' or ''resolution-is-automatic''
		 * @param active the tick's new value
		 */
		public void tick(Argus.Shared.SQT.Script script, string column, bool active)
		{
			if (column == "resolution-is-automatic") {
				script.resolution_is_automatic = active;
				if (active) {
					script.resolution_is_selected = true;
					foreach (var other in this.rows) {
						if (other == script || !other.resolution_is_automatic) {
							continue;
						}
						other.resolution_is_automatic = false;
					}
				}
			}
			if (column == "resolution-is-selected") {
				script.resolution_is_selected = active;
				if (!active) {
					script.resolution_is_automatic = false;
				}
			}
			this.refresh_dirty();
		}

		/**
		 * Write the offered scripts when the ticks have changed.
		 *
		 * A clean list does not call the server.
		 *
		 * @throws GLib.Error when the server rejects the rows
		 */
		public async void save() throws GLib.Error
		{
			if (!this.dirty) {
				return;
			}
			var rows = this.offered();
			if (this.for_machine && this.use_global) {
				rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
			}
			yield this.app.rpc.call(new OLLMrpc.Request() {
				method = "MonitorResolution.save",
				args = OLLMrpc.args("sio", this.check_name, this.check_id, rows)
			});
			this.accept();
		}

		/**
		 * Remember the staged ticks as the saved ones.
		 */
		public void accept()
		{
			if (this.for_machine && this.use_global) {
				foreach (var row in this.rows) {
					row.resolution_is_selected = false;
					row.resolution_is_automatic = false;
				}
			}
			this.saved_offer.clear();
			this.saved_auto = "";
			foreach (var row in this.rows) {
				if (row.resolution_is_selected) {
					this.saved_offer.add(row.id.to_string());
				}
				if (row.resolution_is_automatic) {
					this.saved_auto = row.id.to_string();
				}
			}
			this.any_selected = this.saved_offer.size > 0;
			this.saved_use_global = true;
			if (this.for_machine && this.any_selected) {
				this.saved_use_global = false;
			}
			this.use_global = this.saved_use_global;
			this.dirty = false;
		}

		/**
		 * Compare the staged ticks with the last load or save.
		 *
		 * Use global is dirty only when this machine already has rows.
		 */
		private void refresh_dirty()
		{
			if (this.for_machine && this.use_global) {
				this.dirty = this.saved_offer.size > 0 || this.saved_auto != "";
				return;
			}
			var dirty = false;
			var auto = "";
			foreach (var item in this.rows) {
				var item_key = item.id.to_string();
				if (item.resolution_is_selected != this.saved_offer.contains(item_key)) {
					dirty = true;
				}
				if (item.resolution_is_automatic) {
					auto = item_key;
				}
			}
			if (auto != this.saved_auto) {
				dirty = true;
			}
			this.dirty = dirty;
		}

		/**
		 * @return one row for each script whose Offer tick is on
		 */
		public Gee.ArrayList<Argus.Shared.SQT.MonitorResolution> offered()
		{
			var list = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
			foreach (var row in this.rows) {
				if (!row.resolution_is_selected) {
					continue;
				}
				list.add(new Argus.Shared.SQT.MonitorResolution() {
					script_id = row.id,
					is_automatic = row.resolution_is_automatic
				});
			}
			return list;
		}
	}
}
