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
	 * The check cell shows the name without a leading ''check_''.
	 * A narrow screen adds the description on a second line.
	 * Defaults show only the interval, as 5m, 1h, or 1D, right
	 * aligned. An unconfigured check shows a dash.
	 * Enabled is blank when the count is zero.
	 * The edit icon opens {@link Argus.Controller.Dialog.EditMonitor}.
	 * On a narrow screen, search is a button. The entry stays hidden
	 * until that button is on, and focus happens then.
	 */
	public class Services : Argus.Controller.Tab.Base
	{
		private Argus.Controller.Store.Monitoring.Services store;
		private Argus.Controller.Filters.MonitorServices filter;
		private Argus.Controller.Dialog.EditMonitor dialog;
		private Argus.Controller.Window window;
		private Argus.Controller.Widget.MachineDrop machine_drop;

		/**
		 * Build the Monitors grid over the summary store.
		 *
		 * @param window desktop controller window
		 */
		public Services(Argus.Controller.Window window)
		{
			base("monitor_services", "check-name");
			this.core_columns = { "check-name", "machine-count", "enabled-count", "edit" };
			this.store = new Argus.Controller.Store.Monitoring.Services(window.app);
			this.filter = new Argus.Controller.Filters.MonitorServices();
			this.dialog = new Argus.Controller.Dialog.EditMonitor(window.app);
			this.window = window;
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
			Gtk.Box search_bar = null;
			if (window.is_narrow) {
				toolbar.spacing = 6;
				search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					margin_bottom = 4,
					margin_start = 12,
					margin_end = 12,
					hexpand = true,
					visible = false
				};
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
			} else {
				toolbar.append(search);
			}
			this.machine_drop = new Argus.Controller.Widget.MachineDrop(this.window.app, this.toasts);
			if (window.is_narrow) {
				this.machine_drop.hexpand = true;
			}
			this.machine_drop.notify["agent-id"].connect(() => {
				this.filter.names.clear();
				if (this.machine_drop.agent_id < 1) {
					this.filter.agent_id = 0;
					return;
				}
				this.window.app.rpc.call.begin(new OLLMrpc.Request() {
					method = "MonitorCheck.list",
					args = OLLMrpc.args("i", this.machine_drop.agent_id)
				}, (obj, res) => {
					OLLMrpc.Response response;
					try {
						response = this.window.app.rpc.call.end(res);
					} catch (GLib.Error e) {
						if (this.window.app.rpc.connected) {
							this.toasts.add_toast(new Adw.Toast("Could not list monitors: " + e.message));
						}
						return;
					}
					if (response.error != null) {
						this.toasts.add_toast(new Adw.Toast("Could not list monitors: " + response.error.message));
						return;
					}
					if (response.retval.type() != GLib.Type.INVALID) {
						foreach (var row in (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object()) {
							this.filter.names.add(row.view_check_name);
						}
					}
					this.filter.agent_id = this.machine_drop.agent_id;
				});
			});
			toolbar.append(this.machine_drop);
			toolbar.append(status);
			this.content.append(toolbar);
			if (search_bar != null) {
				this.content.append(search_bar);
			}

			var checks = new Gtk.SignalListItemFactory();
			checks.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var attrs = new Pango.AttrList();
				attrs.insert(Pango.attr_weight_new(Pango.Weight.SEMIBOLD));
				var name = new Gtk.Label("") {
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END,
					attributes = attrs
				};
				if (!window.is_narrow) {
					item.child = name;
					item.child.set_data("argus-grid-row", item);
					return;
				}
				var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
					hexpand = true
				};
				box.append(name);
				box.append(new Gtk.Label("") {
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END,
					css_classes = { "dim-label" },
					visible = false
				});
				item.child = box;
				item.child.set_data("argus-grid-row", item);
			});
			checks.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQV.MonitorSummary) item.item;
				var text = row.service_description.strip();
				var shown = row.check_name;
				if (shown.has_prefix("check_")) {
					shown = shown.substring(6);
				}
				if (!window.is_narrow) {
					var wide = (Gtk.Label) item.child;
					wide.label = shown;
					wide.tooltip_text = text != "" ? text : null;
					if (text == "" && shown != "") {
						wide.tooltip_text = shown;
					}
					return;
				}
				var name = (Gtk.Label) ((Gtk.Box) item.child).get_first_child();
				var description = (Gtk.Label) name.get_next_sibling();
				name.label = shown;
				name.tooltip_text = shown != "" ? shown : null;
				description.label = text;
				description.visible = text != "";
				description.tooltip_text = text != "" ? text : null;
			});
			this.columns_by_id.get("check-name").factory = checks;

			var enabled = new Gtk.SignalListItemFactory();
			enabled.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				item.child = new Gtk.Label("") {
					xalign = 1,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END
				};
				item.child.set_data("argus-grid-row", item);
			});
			enabled.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQV.MonitorSummary) item.item;
				var label = (Gtk.Label) item.child;
				label.label = "";
				label.tooltip_text = null;
				if (row.enabled_count > 0) {
					label.label = row.enabled_count.to_string();
					label.tooltip_text = label.label;
				}
			});
			this.columns_by_id.get("enabled-count").factory = enabled;

			var settings = new Gtk.SignalListItemFactory();
			settings.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				item.child = new Gtk.Label("") {
					xalign = 1,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END
				};
				item.child.set_data("argus-grid-row", item);
			});
			settings.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQV.MonitorSummary) item.item;
				var label = (Gtk.Label) item.child;
				if (row.settings.id == 0) {
					label.label = "-";
					label.tooltip_text = "Not configured";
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
					fixed_width = 80, resizable = true,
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
				this.machine_drop.fill.begin();
			});
		}
	}
}
