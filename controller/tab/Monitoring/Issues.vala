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
	 * Current monitoring issues and the lower detail tabs.
	 *
	 * The list refreshes while this page is visible. The lower
	 * tabs stay hidden until one issue is selected. Output lists
	 * that issue. History stays empty. Edit opens that machine's
	 * check in Edit Monitor.
	 */
	public class Issues : Argus.Controller.Tab.Base
	{
		private Argus.Controller.Store.Monitoring.Issues store;
		private Argus.Controller.Filters.MonitorIssues filter;
		private Argus.Controller.Dialog.EditMonitor dialog;
		private uint refresh_id = 0;

		/**
		 * Build the Active Issues grid, the Output page, and History.
		 *
		 * @param window desktop controller window
		 */
		public Issues(Argus.Controller.Window window)
		{
			base("monitor_issues", "view-status-output");
			this.core_columns = { "display-status", "view-machine", "view-status-output" };
			this.add_css_class("monitor-issues");
			this.store = new Argus.Controller.Store.Monitoring.Issues(window.app);
			this.filter = new Argus.Controller.Filters.MonitorIssues();
			this.dialog = new Argus.Controller.Dialog.EditMonitor(window.app);
			this.dialog.saved.connect(() => {
				this.store.load.begin();
			});
			this.column_grid(new Gtk.FilterListModel(this.store, this.filter), true);
			var selection = (Gtk.MultiSelection) this.grid.model;

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search issues…",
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
				tooltip = "All",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-all" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			});
			status.add(new Adw.Toggle() {
				name = "warning",
				tooltip = "Warning",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-warn" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			});
			status.add(new Adw.Toggle() {
				name = "critical",
				tooltip = "Critical",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-bad" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			});
			status.active_name = "all";
			status.bind_property("active-name", this.filter, "status", GLib.BindingFlags.SYNC_CREATE);

			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 8,
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12
			};
			toolbar.append(search);
			toolbar.append(status);
			var update = new Gtk.Button.with_label("Update") { visible = false };
			toolbar.append(update);
			this.store.bind_property("checking", update, "sensitive",
				GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
			selection.selection_changed.connect((position, count) => {
				update.visible = !selection.get_selection().is_empty();
			});
			selection.items_changed.connect((position, removed, added) => {
				update.visible = !selection.get_selection().is_empty();
			});
			update.clicked.connect(() => {
				var positions = selection.get_selection();
				if (positions.is_empty()) {
					return;
				}
				var ids = new int[(int) positions.get_size()];
				for (var i = 0; i < ids.length; i++) {
					var row = (Argus.Shared.SQT.MonitorState) selection.get_item(positions.get_nth((uint) i));
					ids[i] = (int) row.check_id;
				}
				this.store.check.begin(ids);
			});
			this.content.append(toolbar);

			var pages = new Adw.ViewStack() { vexpand = true };
			var output = new Output();
			pages.add_titled(output, "output", "Output");
			pages.add_titled(new Gtk.Box(Gtk.Orientation.VERTICAL, 0), "history", "History");
			var tabs = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				valign = Gtk.Align.CENTER
			};
			tabs.add(new Adw.Toggle() {
				name = "output",
				label = "Output"
			});
			tabs.add(new Adw.Toggle() {
				name = "history",
				label = "History"
			});
			tabs.active_name = "output";
			tabs.notify["active-name"].connect(() => {
				var name = tabs.active_name;
				if (name == null || name == "") {
					return;
				}
				pages.visible_child_name = name;
			});
			var tab_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 6,
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12
			};
			tab_row.append(tabs);
			tab_row.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			var edit = new Gtk.Button.with_label("Edit") {
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			edit.clicked.connect(() => {
				var picked = selection.get_selection();
				if (picked.get_size() != 1) {
					return;
				}
				var check = (Argus.Shared.SQT.MonitorState) selection.get_item(picked.get_nth(0));
				var summary = new Argus.Shared.SQV.MonitorSummary() {
					check_name = check.view_check_name,
					service_description = check.view_service_description
				};
				summary.settings = new Argus.Shared.SQT.MonitorService() {
					check_name = check.view_check_name,
					service_description = check.view_service_description,
					enabled = check.view_global_enabled ? 1 : 0,
					check_interval_sec = check.view_interval,
					timeout_sec = check.view_timeout,
					retry_interval_sec = check.view_retry,
					max_check_attempts = check.view_attempts
				};
				if (!check.view_overriding) {
					this.dialog.open(this, summary, check.view_machine, check.check_id);
					return;
				}
				this.dialog.open(this, summary, check.view_machine, check.check_id,
					new Argus.Shared.SQT.MonitorService() {
						check_id = check.check_id,
						service_description = check.view_override_description,
						check_interval_sec = check.view_override_interval,
						timeout_sec = check.view_override_timeout,
						retry_interval_sec = check.view_override_retry,
						max_check_attempts = check.view_override_attempts
					});
			});
			tab_row.append(edit);
			// Placeholder. Resolve is not wired yet.
			tab_row.append(new Gtk.Button.with_label("Resolve") {
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			});
			var details = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				visible = false,
				hexpand = true,
				vexpand = true
			};
			details.append(tab_row);
			details.append(pages);
			var paned = new Gtk.Paned(Gtk.Orientation.VERTICAL) {
				start_child = this.overlay,
				end_child = details,
				resize_start_child = true,
				resize_end_child = true,
				shrink_end_child = true,
				vexpand = true
			};
			selection.selection_changed.connect((position, n_items) => {
				var picked = selection.get_selection();
				if (picked.get_size() != 1) {
					output.store.clear();
					details.visible = false;
					return;
				}
				if (!details.visible) {
					details.visible = true;
					paned.position = paned.get_height() / 2;
				}
				output.store.show((Argus.Shared.SQT.MonitorState) selection.get_item(picked.get_nth(0)));
			});
			selection.items_changed.connect((position, removed, added) => {
				var picked = selection.get_selection();
				if (picked.get_size() != 1) {
					output.store.clear();
					details.visible = false;
					return;
				}
				if (!details.visible) {
					details.visible = true;
					paned.position = paned.get_height() / 2;
				}
				output.store.show((Argus.Shared.SQT.MonitorState) selection.get_item(picked.get_nth(0)));
			});
			this.content.append(paned);
			this.store.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast("Could not load active issues: " + message));
			});
			this.store.check_failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast(message));
			});
			this.map.connect(() => {
				this.store.load.begin();
				this.refresh_id = GLib.Timeout.add_seconds(30, () => {
					this.store.load.begin(true);
					return GLib.Source.CONTINUE;
				});
			});
			this.unmap.connect(() => {
				GLib.Source.remove(this.refresh_id);
				this.refresh_id = 0;
			});
		}
	}
}
