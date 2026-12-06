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
	 * Editable machine list for one check in Edit Monitor.
	 *
	 * Loads the saved choices and stages edits until the dialog saves.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new EditAssets(app, "check_disk");
	 * store.load.begin();
	 * }}}
	 */
	public class EditAssets : GLib.Object, GLib.ListModel
	{
		private Application app;
		private string check_name;
		private Gee.ArrayList<Argus.Shared.SQV.MonitorAsset> rows {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();
		}
		private Gee.HashSet<Argus.Shared.SQV.MonitorAsset> edited {
			get; set; default = new Gee.HashSet<Argus.Shared.SQV.MonitorAsset>();
		}

		public bool busy { get; private set; default = false; }
		public bool loaded { get; private set; default = false; }
		public bool dirty { get; private set; default = false; }
		public bool global_enabled { get; set; default = false; }
		public signal void failed(string message);

		/**
		 * Create the store for the check being edited.
		 *
		 * @param app controller process with an open server connection
		 * @param check_name exact check name
		 */
		public EditAssets(Application app, string check_name)
		{
			this.app = app;
			this.check_name = check_name;
			this.notify["global-enabled"].connect(() => {
				foreach (var row in this.rows) {
					row.edit_visible = this.global_enabled && row.use_default;
				}
			});
		}

		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.SQV.MonitorAsset);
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
		 * Load the saved machine choices once per dialog.
		 */
		public async void load()
		{
			if (this.busy || this.loaded) {
				return;
			}
			var request = new OLLMrpc.Request() {
				method = "MonitorSummary.assets",
				args = OLLMrpc.args("s", this.check_name)
			};
			this.busy = true;
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(request);
			} catch (GLib.Error e) {
				this.busy = false;
				this.failed(e.message);
				return;
			}
			this.rows = (Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>) response.retval.get_object();
			foreach (var row in this.rows) {
				row.use_default = row.enabled == 0;
				row.edit_visible = this.global_enabled && row.use_default;
				row.notify["use-default"].connect((obj, spec) => {
					var asset = (Argus.Shared.SQV.MonitorAsset) obj;
					asset.edit_visible = this.global_enabled && asset.use_default;
					if (asset.use_default == (asset.enabled == 0)) {
						this.edited.remove(asset);
					} else {
						this.edited.add(asset);
					}
					this.dirty = this.edited.size > 0;
				});
			}
			this.items_changed(0, 0, this.get_n_items());
			this.loaded = true;
			this.busy = false;
		}

		/**
		 * Stage the same choice for every machine, independent of search.
		 *
		 * @param use_default true to inherit, false to disable
		 */
		public void set_all(bool use_default)
		{
			foreach (var row in this.rows) {
				row.use_default = use_default;
			}
		}

		/**
		 * @return the machine choices that differ from the saved list
		 */
		public Gee.ArrayList<Argus.Shared.SQV.MonitorAsset> changes()
		{
			var changes = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();
			foreach (var row in this.edited) {
				changes.add(new Argus.Shared.SQV.MonitorAsset() {
					check_id = row.check_id,
					enabled = row.use_default ? 0 : -1
				});
			}
			return changes;
		}
	}
}
