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
	 * var store = new EditAssets(app);
	 * store.load.begin("check_disk");
	 * }}}
	 */
	public class EditAssets : GLib.Object, GLib.ListModel
	{
		private Application app;
		/**
		 * Check loaded into this list. Empty until the first named load.
		 */
		public string check_name { get; private set; default = ""; }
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

		/**
		 * The open machine's check, or 0 when none is open.
		 * That row hides its edit icon.
		 */
		public int64 editing_check_id { get; set; default = 0; }
		public signal void failed(string message);

		/**
		 * Create the store. The check name arrives with each load.
		 *
		 * @param app controller process with an open server connection
		 */
		public EditAssets(Application app)
		{
			this.app = app;
			this.notify["global-enabled"].connect(() => {
				foreach (var row in this.rows) {
					row.edit_visible = this.global_enabled && row.use_default &&
						row.check_id != this.editing_check_id;
				}
			});
			this.notify["editing-check-id"].connect(() => {
				foreach (var row in this.rows) {
					row.edit_visible = this.global_enabled && row.use_default &&
						row.check_id != this.editing_check_id;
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
		 * Load the machines for one check.
		 *
		 * A name always reloads that check. An empty name loads the
		 * check already set, and does nothing when that list is loaded.
		 *
		 * @param check_name exact check name, or empty to repeat the last load
		 */
		public async void load(string check_name = "")
		{
			if (this.busy) {
				return;
			}
			if (check_name == "") {
				if (this.loaded || this.check_name == "") {
					return;
				}
			} else {
				this.check_name = check_name;
			}
			this.busy = true;
			var removed = this.get_n_items();
			this.rows = new Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>();
			this.edited.clear();
			this.dirty = false;
			this.loaded = false;
			if (removed > 0) {
				this.items_changed(0, removed, 0);
			}
			var request = new OLLMrpc.Request() {
				method = "MonitorSummary.assets",
				args = OLLMrpc.args("s", this.check_name)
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
			this.rows = (Gee.ArrayList<Argus.Shared.SQV.MonitorAsset>) response.retval.get_object();
			foreach (var row in this.rows) {
				row.display_status = (Argus.Shared.Monitoring.CheckStatus) row.current_state;
				row.use_default = row.enabled == 0;
				row.edit_visible = this.global_enabled && row.use_default &&
					row.check_id != this.editing_check_id;
				row.notify["use-default"].connect((obj, spec) => {
					var asset = (Argus.Shared.SQV.MonitorAsset) obj;
					asset.edit_visible = this.global_enabled && asset.use_default &&
						asset.check_id != this.editing_check_id;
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
		 * Remember the staged choices as the saved ones.
		 */
		public void accept()
		{
			foreach (var row in this.edited) {
				row.enabled = row.use_default ? 0 : -1;
			}
			this.edited.clear();
			this.dirty = false;
		}

		/**
		 * Remember one machine's saved override after a write.
		 *
		 * @param check_id the machine check that was written
		 * @param overriding true when a description or timing was stored
		 * @param saved the values that were stored
		 */
		public void note_override(
			int64 check_id,
			bool overriding,
			Argus.Shared.SQT.MonitorService saved
		) {
			foreach (var row in this.rows) {
				if (row.check_id != check_id) {
					continue;
				}
				row.overriding = overriding;
				row.override_description = "";
				row.override_interval = 0;
				row.override_timeout = 0;
				row.override_retry = 0;
				row.override_attempts = 0;
				if (!overriding) {
					return;
				}
				row.override_description = saved.service_description;
				row.override_interval = saved.check_interval_sec;
				row.override_timeout = saved.timeout_sec;
				row.override_retry = saved.retry_interval_sec;
				row.override_attempts = saved.max_check_attempts;
				return;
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
