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
	 * Shared resolutions page inside the Edit Monitor dialog.
	 *
	 * The bar is search and a filter. The filter is Selected, All,
	 * or one application. A check that already offers scripts
	 * opens on Selected. The grid is Offer and Auto. A machine
	 * page adds Use global on the right of that bar.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var resolutions = new EditResolutions(app);
	 * pages.add_titled(resolutions, "resolutions", "Resolutions");
	 * }}}
	 */
	public class EditResolutions : Argus.Controller.Tab.Base
	{
		public Argus.Controller.Store.Monitoring.EditResolutions store { get; private set; }

		/**
		 * True when the dialog is wide enough for the application column.
		 */
		public bool wide { get; set; default = true; }

		/**
		 * True when a machine page is showing the global placeholder.
		 */
		public bool use_global { get; set; default = true; }
		private Argus.Controller.Filters.EditResolutions filter;
		private Gtk.DropDown app_menu;

		/**
		 * Show the script list. The check is chosen by each load.
		 *
		 * @param app controller process with an open server connection
		 * @param machine true for one machine's resolutions
		 */
		public EditResolutions(Application app, bool machine = false)
		{
			base("monitor_resolutions", "view-file");
			this.store = new Argus.Controller.Store.Monitoring.EditResolutions(app);
			this.store.for_machine = machine;
			this.filter = new Argus.Controller.Filters.EditResolutions();
			this.column_grid(new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			});
			var selected = (Gtk.SingleSelection) this.grid.model;
			this.grid.model = new Gtk.NoSelection(selected.model);
			this.toggle_changed.connect((row, column, active) => {
				this.store.tick((Argus.Shared.SQT.Script) row, column, active);
				this.filter.changed(Gtk.FilterChange.DIFFERENT);
			});

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search scripts",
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

			var names = new Gtk.StringList(null);
			names.append("All");
			this.app_menu = new Gtk.DropDown(
				names, new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string")) {
				tooltip_text = "Filter"
			};
			this.app_menu.selected = 0;
			this.app_menu.notify["selected"].connect(() => {
				var model = (Gtk.StringList) this.app_menu.model;
				var label = model.get_string(this.app_menu.selected);
				if (label == null || label == "All") {
					this.filter.selected_only = false;
					this.filter.app = "";
					return;
				}
				if (label == "Selected") {
					this.filter.selected_only = true;
					this.filter.app = "";
					return;
				}
				this.filter.selected_only = false;
				this.filter.app = label;
			});
			var app_column = (Gtk.ColumnViewColumn) this.grid.get_columns().get_item(1);
			this.bind_property("wide", app_column, "visible", GLib.BindingFlags.SYNC_CREATE);
			var global_tick = new Gtk.CheckButton.with_label("Use global") {
				halign = Gtk.Align.END,
				active = true
			};
			global_tick.toggled.connect(() => {
				if (!machine) {
					return;
				}
				this.use_global = global_tick.active;
				this.store.use_global = global_tick.active;
				if (global_tick.active || this.store.any_selected) {
					return;
				}
				var menu = (Gtk.StringList) this.app_menu.model;
				if (menu.get_n_items() < 2) {
					this.filter.selected_only = false;
					this.filter.app = "";
					return;
				}
				this.app_menu.selected = 1;
			});
			this.store.notify["loaded"].connect(() => {
				if (!this.store.loaded) {
					return;
				}
				var next = new Gtk.StringList(null);
				next.append("Selected");
				next.append("All");
				foreach (var app_name in this.store.apps) {
					next.append(app_name);
				}
				this.app_menu.model = next;
				var pick = 1;
				if (this.store.any_selected) {
					pick = 0;
				}
				this.app_menu.selected = pick;
				this.filter.selected_only = pick == 0;
				this.filter.app = "";
				if (!machine) {
					return;
				}
				global_tick.active = !this.store.any_selected;
			});

			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_bottom = 8
			};
			toolbar.append(search);
			toolbar.append(this.app_menu);
			if (machine) {
				toolbar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					hexpand = true
				});
				toolbar.append(global_tick);
				this.use_global = true;
				this.bind_property("use-global", search, "visible",
					GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
				this.bind_property("use-global", this.app_menu, "visible",
					GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
				this.bind_property("use-global", this.overlay, "visible",
					GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
				var placeholder = new Gtk.Label("Uses global settings") {
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER,
					vexpand = true,
					css_classes = { "dim-label" }
				};
				this.bind_property("use-global", placeholder, "visible",
					GLib.BindingFlags.SYNC_CREATE);
				this.content.append(toolbar);
				this.content.append(placeholder);
				this.content.append(this.overlay);
			}
			if (!machine) {
				this.content.append(toolbar);
				this.content.append(this.overlay);
			}

			this.store.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast("Could not load scripts: " + message));
			});
			this.map.connect(() => {
				this.store.load.begin();
			});
		}
	}
}
