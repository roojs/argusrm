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
	 * The list refreshes while this page is visible. The lower pages
	 * reserve space for output and history without loading either.
	 */
	public class Issues : Argus.Controller.Tab.Base
	{
		private Argus.Controller.Store.Monitoring.Issues store;
		private Argus.Controller.Filters.MonitorIssues filter;
		private uint refresh_id = 0;

		/**
		 * Build the Active Issues grid and its placeholder tabs.
		 *
		 * @param window desktop controller window
		 */
		public Issues(Argus.Controller.Window window)
		{
			base("monitor_issues", "view-status-output");
			this.add_css_class("monitor-issues");
			this.store = new Argus.Controller.Store.Monitoring.Issues(window.app);
			this.filter = new Argus.Controller.Filters.MonitorIssues();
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
			pages.add_titled(new Gtk.Box(Gtk.Orientation.VERTICAL, 0), "output", "Output");
			pages.add_titled(new Gtk.Box(Gtk.Orientation.VERTICAL, 0), "history", "History");
			var details = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) { height_request = 96 };
			details.append(new Adw.ViewSwitcher() {
				stack = pages,
				policy = Adw.ViewSwitcherPolicy.WIDE,
				margin_top = 6,
				margin_bottom = 4
			});
			details.append(pages);
			this.content.append(new Gtk.Paned(Gtk.Orientation.VERTICAL) {
				start_child = this.overlay,
				end_child = details,
				resize_start_child = true,
				resize_end_child = false,
				shrink_end_child = false,
				vexpand = true
			});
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
