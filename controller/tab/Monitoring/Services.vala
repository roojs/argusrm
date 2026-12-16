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
	 * Grid of checks, availability, and global defaults.
	 *
	 * The check cell shows the name and the description.
	 * Defaults show only the interval, as 5m, 1h, or 1D.
	 * The edit icon opens {@link Argus.Controller.Dialog.EditMonitor}.
	 * On a narrow screen, search is a button. The entry stays hidden
	 * until that button is on, and focus happens then.
	 */
	public class Services : Argus.Controller.Tab.Base
	{
		private Argus.Controller.Store.Monitoring.Services store;
		private Argus.Controller.Filters.MonitorServices filter;
		private Argus.Controller.Dialog.EditMonitor dialog;

		/**
		 * Build the Monitors grid over the summary store.
		 *
		 * @param window desktop controller window
		 */
		public Services(Argus.Controller.Window window)
		{
			base("monitor_services", "check-name");
			this.store = new Argus.Controller.Store.Monitoring.Services(window.app);
			this.filter = new Argus.Controller.Filters.MonitorServices();
			this.dialog = new Argus.Controller.Dialog.EditMonitor(window.app);
			this.dialog.saved.connect(() => {
				this.store.load.begin();
			});
			var rows = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.column_grid(rows);

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search check name or description",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});

			var status = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL
			};
			status.add(new Adw.Toggle() {
				name = "all",
				label = "All"
			});
			status.add(new Adw.Toggle() {
				name = "enabled",
				label = "Enabled"
			});
			status.add(new Adw.Toggle() {
				name = "disabled",
				label = "Disabled"
			});
			status.active_name = "all";
			status.bind_property("active-name", this.filter, "status", GLib.BindingFlags.SYNC_CREATE);

			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 8,
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12
			};
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12,
				hexpand = true,
				visible = false
			};
			if (window.is_narrow) {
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
			if (!window.is_narrow) {
				toolbar.append(search);
			}
			toolbar.append(status);
			this.content.append(toolbar);
			if (window.is_narrow) {
				this.content.append(search_bar);
			}

			var checks = new Gtk.SignalListItemFactory();
			checks.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var attrs = new Pango.AttrList();
				attrs.insert(Pango.attr_weight_new(Pango.Weight.SEMIBOLD));
				var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
					hexpand = true
				};
				box.append(new Gtk.Label("") {
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END,
					attributes = attrs
				});
				box.append(new Gtk.Label("") {
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END,
					css_classes = { "dim-label" },
					visible = false
				});
				item.child = box;
			});
			checks.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQV.MonitorSummary) item.item;
				var box = (Gtk.Box) item.child;
				var name = (Gtk.Label) box.get_first_child();
				var description = (Gtk.Label) name.get_next_sibling();
				name.label = row.check_name;
				name.tooltip_text = row.check_name != "" ? row.check_name : null;
				var text = row.service_description.strip();
				description.label = text;
				description.visible = text != "";
				description.tooltip_text = text != "" ? text : null;
			});
			this.columns_by_id.get("check-name").factory = checks;

			var settings = new Gtk.SignalListItemFactory();
			settings.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				item.child = new Gtk.Label("") {
					xalign = 0,
					ellipsize = Pango.EllipsizeMode.END
				};
				item.child.set_data("argus-grid-row", item);
			});
			settings.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQV.MonitorSummary) item.item;
				var label = (Gtk.Label) item.child;
				if (row.settings.id == 0) {
					label.label = "Not configured";
					label.tooltip_text = label.label;
					return;
				}
				label.label = "Disabled";
				if (row.settings.enabled == 1) {
					var seconds = row.settings.check_interval_sec;
					var frequency = seconds.to_string() + "s";
					if (seconds > 0 && seconds % 86400 == 0) {
						frequency = (seconds / 86400).to_string() + "D";
					}
					if (seconds > 0 && seconds % 86400 != 0 && seconds % 3600 == 0) {
						frequency = (seconds / 3600).to_string() + "h";
					}
					if (seconds > 0 && seconds % 3600 != 0 && seconds % 60 == 0) {
						frequency = (seconds / 60).to_string() + "m";
					}
					label.label = frequency;
				}
				label.tooltip_text = label.label;
			});
			// The resource places Edit last.
			this.grid.insert_column(this.grid.columns.get_n_items() - 1,
				new Gtk.ColumnViewColumn("Defaults", settings) {
					fixed_width = 48, resizable = true,
					sorter = new Gtk.NumericSorter(
						new Gtk.PropertyExpression(typeof(Argus.Shared.SQT.MonitorService),
							new Gtk.PropertyExpression(typeof(Argus.Shared.SQV.MonitorSummary), null, "settings"),
							"enabled"))
				});

			this.action_confirmed.connect((row) => {
				this.dialog.open(this, (Argus.Shared.SQV.MonitorSummary) row);
			});
			this.content.append(this.overlay);
			this.store.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast("Could not load monitors: " + message));
			});
			this.map.connect(() => {
				this.store.load.begin();
			});
		}
	}
}
