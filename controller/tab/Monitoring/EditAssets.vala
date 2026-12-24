/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Tab.Monitoring
{
	/**
	 * Assets page inside the Edit Monitor dialog.
	 *
	 * Uses {@link Store.Monitoring.EditAssets} to stage changes to
	 * each machine's enabled choice. On a narrow screen, search is
	 * a button. The entry stays hidden until that button is on,
	 * and focus happens then.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var assets = new EditAssets(app);
	 * pages.add_titled(assets, "assets", "Assets");
	 * }}}
	 */
	public class EditAssets : Argus.Controller.Tab.Base
	{
		public Argus.Controller.Store.Monitoring.EditAssets store { get; private set; }
		private Argus.Controller.Filters.EditAssets filter;

		/**
		 * Show the machine list. The check is chosen by each load.
		 *
		 * @param app controller process with an open server connection
		 */
		public EditAssets(Application app)
		{
			base("monitor_edit_assets", "view-machine");
			this.window = app.window;
			this.store = new Argus.Controller.Store.Monitoring.EditAssets(app);
			this.filter = new Argus.Controller.Filters.EditAssets();
			this.column_grid(new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			});
			this.toggle_changed.connect((row, column, active) => {
				((Argus.Shared.SQV.MonitorAsset) row).use_default = active;
			});

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search machines",
				hexpand = true
			};
			search.search_changed.connect((entry) => {
				this.filter.search = entry.text;
			});
			this.store.notify["busy"].connect(() => {
				if (this.store.busy) {
					search.text = "";
				}
			});

			var enable_all = new Gtk.Button.with_label("Enable All") {
				tooltip_text = "Use the global setting on all machines"
			};
			enable_all.clicked.connect(() => {
				this.store.set_all(true);
			});
			this.store.bind_property("loaded", enable_all, "sensitive", GLib.BindingFlags.SYNC_CREATE);

			var disable_all = new Gtk.Button.with_label("Disable All");
			disable_all.clicked.connect(() => {
				this.store.set_all(false);
			});
			this.store.bind_property("loaded", disable_all, "sensitive", GLib.BindingFlags.SYNC_CREATE);

			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_bottom = 8
			};
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				margin_bottom = 8,
				hexpand = true,
				visible = false
			};
			if (app.window.is_narrow) {
				toolbar.spacing = 6;
				var search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search"
				};
				search_bar.append(search);
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
				toolbar.append(search_toggle);
				toolbar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					hexpand = true
				});
			}
			if (!app.window.is_narrow) {
				toolbar.append(search);
			}
			toolbar.append(enable_all);
			toolbar.append(disable_all);
			this.content.append(toolbar);
			if (app.window.is_narrow) {
				this.content.append(search_bar);
			}
			this.content.append(this.overlay);

			this.store.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast("Could not load machines: " + message));
			});
			this.map.connect(() => {
				this.store.load.begin();
			});
		}
	}
}
