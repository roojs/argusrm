/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

using Argus.Controller;

namespace Argus.Controller.Dialog
{
	/**
	 * Editor for the global settings and machine choices of one check.
	 *
	 * Below 600sp the left column is a menu button and one square
	 * icon for each page. The button opens those names over the page.
	 * A wider dialog shows the same icons beside the names. The dialog
	 * is built once. Each open loads a check and shows the machine
	 * page when that open has a machine name. A global open keeps
	 * the Assets edit icons. One of those opens that machine in
	 * this dialog. Close there returns to Assets. The header
	 * close cancels the dialog. A long press discards unsaved
	 * edits. Resolutions is the shared script list, and a
	 * machine open adds that machine's own list under its
	 * name. One script can be automatic.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var dialog = new Argus.Controller.Dialog.EditMonitor(app);
	 * dialog.open(window, row);
	 * dialog.open(window, check);
	 * }}}
	 */
	public class EditMonitor : Adw.Dialog
	{
		private Application app;
		private Argus.Shared.SQV.MonitorSummary row;
		private Tab.Monitoring.EditSettings settings;
		private Tab.Monitoring.EditAssets assets;
		private Tab.Monitoring.EditResolutions resolutions;
		private Tab.Monitoring.EditResolutions machine_resolutions;
		private Tab.Monitoring.EditMachine machine;
		private Gtk.Stack pages;
		private Gtk.ListBox list;
		private Gee.HashMap<string, Gtk.ListBoxRow> page_rows;
		private Gtk.Label settings_label;
		private Gtk.StackPage settings_stack;
		private Gtk.Label machine_label;
		private Gtk.StackPage machine_stack;
		private Gtk.Box machine_head;
		private Gtk.Button machine_back;
		private Argus.Controller.Widget.HoldButton machine_back_hold;
		private Gtk.Button bottom_back;
		private Argus.Controller.Widget.HoldButton bottom_back_hold;
		private Gtk.Button save_button;
		private Gtk.Button save_close;
		private Gtk.ListBoxRow machine_icon;
		private Gtk.ListBoxRow machine_row;
		private Adw.WindowTitle content_title;
		private Gtk.Label error;
		private Adw.ToastOverlay toasts;
		private Argus.Controller.Widget.HeaderBar content_header;
		internal bool narrow { get; set; default = false; }
		private bool showing = false;
		private bool loading = false;
		private bool from_global = false;

		/**
		 * Assets Machine column for the open machine, or empty
		 * when the dialog is showing the global pages.
		 */
		internal string machine_name { get; set; default = ""; }

		/**
		 * A machine was opened from the global Assets list.
		 */
		private bool machine_picked { get; set; default = false; }

		/**
		 * The open machine's override differs from the loaded values.
		 */
		private bool machine_form_dirty { get; set; default = false; }

		/**
		 * Settings, assets, resolutions, or the machine form still need a save.
		 */
		private bool form_dirty { get; set; default = false; }

		/**
		 * Close that returns to Assets, shown when that form is clean.
		 */
		internal bool show_machine_close { get; set; default = false; }

		/**
		 * Hold Close for a dirty machine form.
		 */
		internal bool show_machine_hold { get; set; default = false; }

		/**
		 * Save and Close, shown for a machine picked from Assets.
		 */
		internal bool show_save_close { get; set; default = false; }
		private bool close_after_save = true;
		private bool assets_after_save = false;
		private int64 check_id = 0;
		private bool machine_overridden = false;
		private Argus.Shared.SQT.MonitorService machine_saved {
			get; set; default = new Argus.Shared.SQT.MonitorService();
		}
		private Argus.Shared.SQT.MonitorService pending_machine {
			get; set; default = new Argus.Shared.SQT.MonitorService();
		}

		/**
		 * The server saved the settings.
		 */
		public signal void saved();

		/**
		 * Build the pages. A check is loaded by {@link open}.
		 *
		 * @param app controller process with an open server connection
		 */
		public EditMonitor(Application app) {
			Object(
				title: "Edit Monitor",
				content_width: 864,
				content_height: 520,
				width_request: 360,
				height_request: 480,
				can_close: false
			);
			this.app = app;
			this.row = new Argus.Shared.SQV.MonitorSummary();
			var body = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				margin_top = 18,
				margin_bottom = 18,
				margin_start = 18,
				margin_end = 18
			};
			this.settings = new Tab.Monitoring.EditSettings(
				new Argus.Shared.SQT.MonitorService());
			this.assets = new Tab.Monitoring.EditAssets(app);
			this.resolutions = new Tab.Monitoring.EditResolutions(app);
			this.machine_resolutions = new Tab.Monitoring.EditResolutions(app, true);
			this.machine = new Tab.Monitoring.EditMachine();
			this.settings.bind_property("service-enabled", this.assets.store, "global-enabled",
				GLib.BindingFlags.SYNC_CREATE);
			var pages = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.CROSSFADE
			};
			var icons = new Gee.HashMap<string, Gtk.ListBoxRow>();
			var page_rows = new Gee.HashMap<string, Gtk.ListBoxRow>();
			var icon_list = new Gtk.ListBox() {
				selection_mode = Gtk.SelectionMode.SINGLE,
				activate_on_single_click = true,
				css_classes = { "navigation-sidebar" },
				vexpand = true,
				hexpand = false
			};
			var list = new Gtk.ListBox() {
				selection_mode = Gtk.SelectionMode.SINGLE,
				activate_on_single_click = true,
				css_classes = { "navigation-sidebar" },
				vexpand = true,
				hexpand = true
			};
			var settings_page = new Gtk.ScrolledWindow() {
				child = this.settings
			};
			pages.add_titled(settings_page, "settings", "Settings");
			this.settings_stack = pages.get_page(settings_page);
			var settings_icon = new Gtk.ListBoxRow() {
				name = "settings",
				child = new Gtk.Image.from_icon_name("preferences-system-symbolic") {
					pixel_size = 16,
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			icon_list.append(settings_icon);
			icons.set("settings", settings_icon);
			var settings_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 6,
				margin_bottom = 6,
				margin_start = 12,
				margin_end = 12
			};
			settings_box.append(new Gtk.Image.from_icon_name("preferences-system-symbolic") {
				pixel_size = 16,
				valign = Gtk.Align.CENTER
			});
			var settings_label = new Gtk.Label("Settings") {
				xalign = 0,
				hexpand = true
			};
			settings_box.append(settings_label);
			var settings_row = new Gtk.ListBoxRow() {
				name = "settings",
				child = settings_box
			};
			list.append(settings_row);
			page_rows.set("settings", settings_row);
			pages.add_titled(this.assets, "assets", "Assets");
			var assets_icon = new Gtk.ListBoxRow() {
				name = "assets",
				child = new Gtk.Image.from_icon_name("computer-symbolic") {
					pixel_size = 16,
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			icon_list.append(assets_icon);
			icons.set("assets", assets_icon);
			var assets_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 6,
				margin_bottom = 6,
				margin_start = 12,
				margin_end = 12
			};
			assets_box.append(new Gtk.Image.from_icon_name("computer-symbolic") {
				pixel_size = 16,
				valign = Gtk.Align.CENTER
			});
			assets_box.append(new Gtk.Label("Assets") {
				xalign = 0,
				hexpand = true
			});
			var assets_row = new Gtk.ListBoxRow() {
				name = "assets",
				child = assets_box
			};
			list.append(assets_row);
			page_rows.set("assets", assets_row);
			pages.add_titled(this.resolutions, "resolutions", "Resolutions");
			var resolutions_icon = new Gtk.ListBoxRow() {
				name = "resolutions",
				child = new Gtk.Image.from_icon_name("system-run-symbolic") {
					pixel_size = 16,
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			icon_list.append(resolutions_icon);
			icons.set("resolutions", resolutions_icon);
			var resolutions_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 6,
				margin_bottom = 6,
				margin_start = 12,
				margin_end = 12
			};
			resolutions_box.append(new Gtk.Image.from_icon_name("system-run-symbolic") {
				pixel_size = 16,
				valign = Gtk.Align.CENTER
			});
			resolutions_box.append(new Gtk.Label("Resolutions") {
				xalign = 0,
				hexpand = true
			});
			var resolutions_row = new Gtk.ListBoxRow() {
				name = "resolutions",
				child = resolutions_box
			};
			list.append(resolutions_row);
			page_rows.set("resolutions", resolutions_row);
			var machine_page = new Gtk.ScrolledWindow() {
				child = this.machine
			};
			pages.add_titled(machine_page, "machine", "");
			var machine_stack = pages.get_page(machine_page);
			machine_stack.visible = false;
			var machine_icon = new Gtk.ListBoxRow() {
				name = "machine",
				visible = false,
				child = new Gtk.Image.from_icon_name("preferences-system-symbolic") {
					pixel_size = 16,
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			icon_list.append(machine_icon);
			icons.set("machine", machine_icon);
			var machine_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 6,
				margin_bottom = 6,
				margin_start = 12,
				margin_end = 12
			};
			machine_box.append(new Gtk.Image.from_icon_name("preferences-system-symbolic") {
				pixel_size = 16,
				valign = Gtk.Align.CENTER
			});
			var machine_label = new Gtk.Label("") {
				xalign = 0,
				hexpand = true
			};
			machine_box.append(machine_label);
			var machine_row = new Gtk.ListBoxRow() {
				name = "machine",
				visible = false,
				child = machine_box
			};
			list.append(machine_row);
			var machine_head = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				visible = false,
				css_classes = { "edit-monitor-machine-head" }
			};
			machine_head.append(new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				hexpand = true
			});
			var machine_back = new Gtk.Button.with_label("Close") {
				halign = Gtk.Align.START,
				margin_top = 6,
				margin_bottom = 6,
				margin_start = 12,
				margin_end = 12,
				visible = false,
				css_classes = { "flat" }
			};
			var machine_back_hold = new Argus.Controller.Widget.HoldButton() {
				label = "Close",
				icon_name = "window-close-symbolic",
				halign = Gtk.Align.START,
				margin_start = 12,
				margin_end = 12,
				margin_bottom = 6,
				visible = false
			};
			machine_head.append(machine_back);
			machine_head.append(machine_back_hold);
			machine_row.set_header(machine_head);
			page_rows.set("machine", machine_row);
			pages.add_titled(this.machine_resolutions, "machine-resolutions", "Resolutions");
			var machine_resolutions_icon = new Gtk.ListBoxRow() {
				name = "machine-resolutions",
				visible = false,
				child = new Gtk.Image.from_icon_name("system-run-symbolic") {
					pixel_size = 16,
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			icon_list.append(machine_resolutions_icon);
			icons.set("machine-resolutions", machine_resolutions_icon);
			var machine_resolutions_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 6,
				margin_bottom = 6,
				margin_start = 12,
				margin_end = 12
			};
			machine_resolutions_box.append(new Gtk.Image.from_icon_name("system-run-symbolic") {
				pixel_size = 16,
				valign = Gtk.Align.CENTER
			});
			machine_resolutions_box.append(new Gtk.Label("Resolutions") {
				xalign = 0,
				hexpand = true
			});
			var machine_resolutions_row = new Gtk.ListBoxRow() {
				name = "machine-resolutions",
				visible = false,
				child = machine_resolutions_box
			};
			list.append(machine_resolutions_row);
			page_rows.set("machine-resolutions", machine_resolutions_row);
			body.append(pages);

			var content_title = new Adw.WindowTitle("Settings", "");
			var content_bar = new Adw.ToolbarView() {
				vexpand = true,
				hexpand = true
			};
			this.content_header = new Argus.Controller.Widget.HeaderBar();
			this.content_header.title_widget = content_title;
			this.content_header.tip = "Cancel";
			content_bar.add_top_bar(this.content_header);
			content_bar.content = body;
			var menu_button = new Gtk.ToggleButton() {
				icon_name = "open-menu-symbolic",
				tooltip_text = "Menu",
				width_request = 48,
				height_request = 48,
				has_frame = false,
				css_classes = { "flat" }
			};
			var sidebar_menu = new Gtk.ToggleButton() {
				icon_name = "open-menu-symbolic",
				tooltip_text = "Menu",
				width_request = 48,
				height_request = 48,
				has_frame = false,
				halign = Gtk.Align.START,
				visible = false,
				css_classes = { "flat" }
			};
			var rail = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				width_request = 48,
				vexpand = true,
				hexpand = false,
				visible = false,
				css_classes = { "edit-monitor-rail" }
			};
			rail.append(menu_button);
			rail.append(icon_list);
			var page_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true,
				vexpand = true
			};
			page_box.append(rail);
			page_box.append(content_bar);
			var sidebar_header = new Adw.HeaderBar() {
				title_widget = new Adw.WindowTitle("Edit Monitor", ""),
				show_start_title_buttons = false,
				show_end_title_buttons = false
			};
			var sidebar_bar = new Adw.ToolbarView() {
				vexpand = true,
				hexpand = true
			};
			sidebar_bar.add_top_bar(sidebar_header);
			sidebar_bar.content = new Gtk.ScrolledWindow() {
				child = list,
				vexpand = true,
				hexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			};
			var sidebar_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				vexpand = true,
				hexpand = true,
				css_classes = { "edit-monitor-menu" }
			};
			sidebar_box.append(sidebar_menu);
			sidebar_box.append(sidebar_bar);
			var split = new Adw.OverlaySplitView() {
				sidebar = sidebar_box,
				content = page_box,
				collapsed = false,
				show_sidebar = true,
				min_sidebar_width = 200,
				max_sidebar_width = 280,
				hexpand = true,
				vexpand = true
			};
			split.bind_property("show-sidebar", menu_button, "active",
				GLib.BindingFlags.BIDIRECTIONAL | GLib.BindingFlags.SYNC_CREATE);
			split.bind_property("show-sidebar", sidebar_menu, "active",
				GLib.BindingFlags.SYNC_CREATE);
			sidebar_menu.clicked.connect(() => {
				split.show_sidebar = sidebar_menu.active;
			});
			list.row_selected.connect((page_row) => {
				if (page_row == null) {
					return;
				}
				pages.visible_child_name = page_row.name;
				var page_title = pages.get_page(pages.get_child_by_name(page_row.name)).title;
				if (this.narrow) {
					page_title = "Edit Monitor - " + page_title;
					split.show_sidebar = false;
				}
				content_title.title = page_title;
				var icon_row = icons.get(page_row.name);
				if (icon_row != null && icon_list.get_selected_row() != icon_row) {
					icon_list.select_row(icon_row);
				}
			});
			list.row_activated.connect((page_row) => {
				if (!this.narrow) {
					return;
				}
				content_title.title = "Edit Monitor - " +
					pages.get_page(pages.get_child_by_name(page_row.name)).title;
				split.show_sidebar = false;
			});
			icon_list.row_selected.connect((page_row) => {
				if (page_row == null) {
					return;
				}
				var text_row = page_rows.get(page_row.name);
				if (text_row != null && list.get_selected_row() != text_row) {
					list.select_row(text_row);
				}
			});
			this.pages = pages;
			this.list = list;
			this.page_rows = page_rows;
			this.settings_label = settings_label;
			this.machine_label = machine_label;
			this.machine_stack = machine_stack;
			this.machine_head = machine_head;
			this.machine_back = machine_back;
			this.machine_back_hold = machine_back_hold;
			this.machine_icon = machine_icon;
			this.machine_row = machine_row;
			this.content_title = content_title;
			this.bind_property("machine-name", this.machine_label, "label",
				GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("machine-name", this.machine_stack, "title",
				GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("machine-name", this.machine_stack, "visible",
				GLib.BindingFlags.SYNC_CREATE,
				(binding, from, ref to) => {
					to.set_boolean(from.get_string() != "");
					return true;
				});
			this.machine_stack.bind_property("visible", this.machine_head, "visible",
				GLib.BindingFlags.SYNC_CREATE);
			this.machine_stack.bind_property("visible", this.machine_icon, "visible",
				GLib.BindingFlags.SYNC_CREATE);
			this.machine_stack.bind_property("visible", this.machine_row, "visible",
				GLib.BindingFlags.SYNC_CREATE);
			this.machine_stack.bind_property("visible", machine_resolutions_row, "visible",
				GLib.BindingFlags.SYNC_CREATE);
			this.machine_stack.bind_property("visible", machine_resolutions_icon, "visible",
				GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("machine-name", this.settings_label, "label",
				GLib.BindingFlags.SYNC_CREATE,
				(binding, from, ref to) => {
					var title = "Global settings";
					if (from.get_string() == "") {
						title = "Settings";
					}
					to.set_string(title);
					return true;
				});
			this.settings_label.bind_property("label", this.settings_stack, "title",
				GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("narrow", this.resolutions, "wide",
				GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
			this.bind_property("narrow", this.machine_resolutions, "wide",
				GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
			list.select_row(page_rows.get("settings"));
			var flag = GLib.Value(GLib.Type.BOOLEAN);
			flag.set_boolean(true);
			var breakpoint = new Adw.Breakpoint(new Adw.BreakpointCondition.length(
				Adw.BreakpointConditionLengthType.MAX_WIDTH, 600, Adw.LengthUnit.SP));
			breakpoint.add_setter(split, "collapsed", flag);
			breakpoint.add_setter(rail, "visible", flag);
			breakpoint.add_setter(sidebar_menu, "visible", flag);
			flag.set_boolean(false);
			breakpoint.add_setter(sidebar_header, "visible", flag);
			breakpoint.apply.connect(() => {
				this.narrow = true;
				split.show_sidebar = false;
				var selected = list.get_selected_row();
				if (selected == null) {
					return;
				}
				content_title.title = "Edit Monitor - " +
					pages.get_page(pages.get_child_by_name(selected.name)).title;
			});
			breakpoint.unapply.connect(() => {
				this.narrow = false;
				split.show_sidebar = true;
				var selected = list.get_selected_row();
				if (selected == null) {
					return;
				}
				content_title.title = pages.get_page(pages.get_child_by_name(selected.name)).title;
			});
			this.add_breakpoint(breakpoint);

			this.error = new Gtk.Label("") { xalign = 0, visible = false, wrap = true };
			this.error.add_css_class("error");
			body.append(this.error);
			this.bottom_back = new Gtk.Button.with_label("Close") {
				visible = false
			};
			this.bottom_back_hold = new Argus.Controller.Widget.HoldButton() {
				label = "Close",
				icon_name = "window-close-symbolic",
				visible = false
			};
			this.save_button = new Gtk.Button.with_label("Save") {
				css_classes = { "suggested-action" }
			};
			this.save_close = new Gtk.Button.with_label("Save and Close") {
				visible = false,
				css_classes = { "suggested-action" }
			};
			var buttons = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				hexpand = true
			};
			buttons.append(this.bottom_back);
			buttons.append(this.bottom_back_hold);
			buttons.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			buttons.append(this.save_button);
			buttons.append(this.save_close);
			body.append(buttons);
			this.bind_property("show-machine-close", this.machine_back, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("show-machine-close", this.bottom_back, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("show-machine-hold", this.machine_back_hold, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("show-machine-hold", this.bottom_back_hold, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("show-save-close", this.save_close, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.notify["show-save-close"].connect(() => {
				if (this.show_save_close) {
					this.save_button.remove_css_class("suggested-action");
					return;
				}
				this.save_button.add_css_class("suggested-action");
			});
			this.toasts = new Adw.ToastOverlay() {
				child = split
			};
			this.child = this.toasts;

			this.closed.connect(() => {
				this.showing = false;
			});
			this.content_header.short_click.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("All changes will be lost. Press and hold to cancel."));
			});
			this.content_header.confirmed.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				this.force_close();
			});
			this.close_attempt.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				if (!this.form_dirty) {
					this.force_close();
					return;
				}
				this.toasts.add_toast(new Adw.Toast("All changes will be lost. Press and hold to cancel."));
			});
			this.settings.changed.connect(() => {
				this.update_dirty();
			});
			this.machine.fields.changed.connect(() => {
				this.update_dirty();
			});
			this.machine.override_settings.toggled.connect(() => {
				this.update_dirty();
			});
			this.assets.store.notify["dirty"].connect(() => {
				this.update_dirty();
			});
			this.resolutions.store.notify["dirty"].connect(() => {
				this.update_dirty();
			});
			this.machine_resolutions.store.notify["dirty"].connect(() => {
				this.update_dirty();
			});
			this.assets.action_confirmed.connect((asset_row) => {
				this.pick_machine((Argus.Shared.SQV.MonitorAsset) asset_row);
			});
			this.machine_back.clicked.connect(() => {
				this.loading = true;
				this.check_id = 0;
				this.assets.store.editing_check_id = 0;
				this.machine_overridden = false;
				this.machine_saved = new Argus.Shared.SQT.MonitorService();
				this.machine.fill(this.row.settings);
				this.machine_name = "";
				this.list.select_row(this.page_rows.get("assets"));
				this.loading = false;
				this.update_dirty();
			});
			this.bottom_back.clicked.connect(() => {
				this.loading = true;
				this.check_id = 0;
				this.assets.store.editing_check_id = 0;
				this.machine_overridden = false;
				this.machine_saved = new Argus.Shared.SQT.MonitorService();
				this.machine.fill(this.row.settings);
				this.machine_name = "";
				this.list.select_row(this.page_rows.get("assets"));
				this.loading = false;
				this.update_dirty();
			});
			this.machine_back_hold.short_click.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("Save first. Press and hold to close."));
			});
			this.bottom_back_hold.short_click.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("Save first. Press and hold to close."));
			});
			this.machine_back_hold.confirmed.connect(() => {
				this.loading = true;
				this.check_id = 0;
				this.assets.store.editing_check_id = 0;
				this.machine_overridden = false;
				this.machine_saved = new Argus.Shared.SQT.MonitorService();
				this.machine.fill(this.row.settings);
				this.machine_name = "";
				this.list.select_row(this.page_rows.get("assets"));
				this.loading = false;
				this.update_dirty();
			});
			this.bottom_back_hold.confirmed.connect(() => {
				this.loading = true;
				this.check_id = 0;
				this.assets.store.editing_check_id = 0;
				this.machine_overridden = false;
				this.machine_saved = new Argus.Shared.SQT.MonitorService();
				this.machine.fill(this.row.settings);
				this.machine_name = "";
				this.list.select_row(this.page_rows.get("assets"));
				this.loading = false;
				this.update_dirty();
			});
			this.save_button.clicked.connect(() => {
				this.close_after_save = this.check_id < 1 || !this.from_global;
				this.assets_after_save = false;
				this.save.begin();
			});
			this.save_close.clicked.connect(() => {
				this.close_after_save = false;
				this.assets_after_save = true;
				this.save.begin();
			});
		}

		/**
		 * Load one check and show the dialog.
		 *
		 * A {@link Argus.Shared.SQV.MonitorSummary} opens the global
		 * pages. A {@link Argus.Shared.SQT.MonitorState} opens that
		 * machine, selects the machine page, and renames Settings to
		 * Global settings. Save then writes that machine's row.
		 *
		 * @param parent the page the dialog is shown over
		 * @param item global summary, or one machine's check
		 */
		public void open(Gtk.Widget parent, GLib.Object item) {
			if (this.showing) {
				return;
			}
			this.loading = true;
			this.check_id = 0;
			this.machine_saved = new Argus.Shared.SQT.MonitorService();
			this.machine_overridden = false;
			var machine_name = "";
			if (item is Argus.Shared.SQT.MonitorState) {
				var check = (Argus.Shared.SQT.MonitorState) item;
				this.row = new Argus.Shared.SQV.MonitorSummary() {
					check_name = check.view_check_name,
					service_description = check.view_service_description
				};
				this.row.settings = new Argus.Shared.SQT.MonitorService() {
					check_name = check.view_check_name,
					service_description = check.view_service_description,
					enabled = check.view_global_enabled ? 1 : 0,
					check_interval_sec = check.view_interval,
					timeout_sec = check.view_timeout,
					retry_interval_sec = check.view_retry,
					max_check_attempts = check.view_attempts
				};
				machine_name = check.view_machine;
				this.check_id = check.check_id;
				this.settings.fill(this.row.settings);
				this.machine.fill(this.row.settings);
				this.machine.machine_on = check.view_enabled;
				GLib.debug("check_id=%s view_enabled=%d view_override_interval=%s",
					check.check_id.to_string(), check.view_enabled ? 1 : 0,
					check.view_override_interval.to_string());
				if (check.view_override_interval > 0) {
					this.machine_saved = new Argus.Shared.SQT.MonitorService() {
						check_id = check.check_id,
						service_description = check.view_override_description,
						enabled = check.view_enabled ? 1 : 0,
						check_interval_sec = check.view_override_interval,
						timeout_sec = check.view_override_timeout,
						retry_interval_sec = check.view_override_retry,
						max_check_attempts = check.view_override_attempts
					};
					this.machine_overridden = true;
					this.machine.show_override(this.row.settings, this.machine_saved);
				}
			}
			if (item is Argus.Shared.SQV.MonitorSummary) {
				this.row = (Argus.Shared.SQV.MonitorSummary) item;
				this.settings.fill(this.row.settings);
				this.machine.fill(this.row.settings);
			}
			this.from_global = machine_name == "";
			this.assets.store.editing_check_id = this.check_id;
			this.error.visible = false;
			this.toasts.sensitive = true;
			this.content_title.subtitle = this.row.check_name;
			this.list.unselect_all();
			var opening_name = this.from_global ? "settings" : "machine";
			this.machine_name = machine_name;
			this.loading = false;
			this.list.select_row(this.page_rows.get(opening_name));
			if (this.check_id > 0) {
				this.machine_resolutions.store.load.begin(this.row.check_name, this.check_id);
			}
			this.update_dirty();
			this.assets.store.load.begin(this.row.check_name);
			this.resolutions.store.load.begin(this.row.check_name);
			this.showing = true;
			this.present(parent);
		}

		/**
		 * Recompute the action flags. The buttons follow those
		 * properties.
		 */
		private void update_dirty()
		{
			if (this.loading) {
				return;
			}
			this.machine_picked = this.from_global && this.check_id > 0;
			this.machine_form_dirty = false;
			if (this.check_id > 0 &&
				this.machine.override_settings.active != this.machine_overridden) {
				this.machine_form_dirty = true;
			}
			if (this.check_id > 0 && this.machine.override_settings.active &&
				!this.machine.fields.matches(this.machine_saved)) {
				this.machine_form_dirty = true;
			}
			var machine_rows_dirty = false;
			if (this.check_id > 0) {
				machine_rows_dirty = this.machine_resolutions.store.dirty;
			}
			this.form_dirty = this.assets.store.dirty ||
				this.resolutions.store.dirty ||
				machine_rows_dirty ||
				!this.settings.matches(this.row.settings) ||
				this.machine_form_dirty;
			var machine_pending = this.machine_form_dirty || machine_rows_dirty;
			this.show_machine_close = this.machine_picked && !machine_pending;
			this.show_machine_hold = this.machine_picked && machine_pending;
			this.show_save_close = this.machine_picked;
			this.content_header.hold = this.form_dirty;
		}

		/**
		 * Open one machine from the Assets edit icon.
		 *
		 * A dirty machine stays put until it is saved or the hold
		 * completes. That row's edit icon hides while it is open.
		 *
		 * @param asset the machine row that was clicked
		 */
		private void pick_machine(Argus.Shared.SQV.MonitorAsset asset)
		{
			if (!this.from_global) {
				return;
			}
			if (this.check_id > 0 &&
				(this.machine_form_dirty || this.machine_resolutions.store.dirty)) {
				if (this.toasts.sensitive) {
					this.toasts.add_toast(new Adw.Toast("Save first. Press and hold to close."));
				}
				return;
			}
			this.loading = true;
			this.check_id = 0;
			this.machine_saved = new Argus.Shared.SQT.MonitorService();
			this.machine_overridden = false;
			this.machine_name = asset.view_machine;
			this.machine.fill(this.row.settings);
			this.machine.machine_on = asset.enabled != -1;
			if (asset.override_interval > 0) {
				var saved = new Argus.Shared.SQT.MonitorService() {
					check_id = asset.check_id,
					service_description = asset.override_description,
					enabled = asset.enabled == -1 ? 0 : 1,
					check_interval_sec = asset.override_interval,
					timeout_sec = asset.override_timeout,
					retry_interval_sec = asset.override_retry,
					max_check_attempts = asset.override_attempts
				};
				this.machine_saved = saved;
				this.machine_overridden = true;
				this.machine.show_override(this.row.settings, saved);
			}
			this.check_id = asset.check_id;
			this.assets.store.editing_check_id = asset.check_id;
			this.machine_resolutions.store.load.begin(this.row.check_name, asset.check_id);
			this.loading = false;
			this.list.select_row(this.machine_row);
			this.update_dirty();
		}

		/**
		 * Apply the global defaults, a machine override, and the resolutions.
		 */
		private async void save()
		{
			var edited = new Argus.Shared.SQT.MonitorService() {
				check_name = this.row.check_name
			};
			string message;
			if (!this.settings.collect(edited, out message)) {
				this.error.label = message;
				this.error.visible = true;
				return;
			}
			this.pending_machine = new Argus.Shared.SQT.MonitorService() {
				check_id = this.check_id
			};
			if (this.check_id > 0 && !this.machine.override_settings.active) {
				this.pending_machine.check_interval_sec = 0;
			}
			if (this.check_id > 0 && this.machine.override_settings.active &&
				!this.machine.fields.collect(this.pending_machine, out message)) {
				this.error.label = message;
				this.error.visible = true;
				return;
			}
			var wrote_machine = this.pending_machine.check_id > 0;
			var machine_written = this.pending_machine;
			var machine_rpc = new Argus.Shared.SQT.MonitorService() {
				check_id = machine_written.check_id,
				service_description = machine_written.service_description,
				enabled = 0,
				check_interval_sec = machine_written.check_interval_sec,
				timeout_sec = machine_written.timeout_sec,
				retry_interval_sec = machine_written.retry_interval_sec,
				max_check_attempts = machine_written.max_check_attempts
			};
			if (this.check_id > 0 && this.machine.override_settings.active &&
				machine_written.enabled != 1) {
				machine_rpc.enabled = -1;
			}
			GLib.debug("check_id=%s override=%d collected=%d rpc=%d",
				this.check_id.to_string(),
				this.machine.override_settings.active ? 1 : 0,
				machine_written.enabled, machine_rpc.enabled);
			this.error.visible = false;
			this.toasts.sensitive = false;
			this.can_close = false;
			try {
				yield this.app.rpc.call(new OLLMrpc.Request() {
					method = "MonitorService.save",
					args = OLLMrpc.args("oo", edited, this.assets.store.changes())
				});
			} catch (GLib.Error e) {
				this.toasts.sensitive = true;
				this.update_dirty();
				this.error.label = e.message;
				this.error.visible = true;
				return;
			}
			try {
				yield this.resolutions.store.save();
			} catch (GLib.Error e) {
				this.toasts.sensitive = true;
				this.update_dirty();
				this.error.label = e.message;
				this.error.visible = true;
				return;
			}
			if (!wrote_machine) {
				this.finish_save(edited, false, machine_written);
				return;
			}
			this.pending_machine = new Argus.Shared.SQT.MonitorService();
			try {
				yield this.app.rpc.call(new OLLMrpc.Request() {
					method = "MonitorService.machine",
					args = OLLMrpc.args("o", machine_rpc)
				});
			} catch (GLib.Error e) {
				this.toasts.sensitive = true;
				this.update_dirty();
				this.error.label = e.message;
				this.error.visible = true;
				return;
			}
			try {
				yield this.machine_resolutions.store.save();
			} catch (GLib.Error e) {
				this.toasts.sensitive = true;
				this.update_dirty();
				this.error.label = e.message;
				this.error.visible = true;
				return;
			}
			this.finish_save(edited, true, machine_written);
		}

		/**
		 * Apply a successful save to the open dialog.
		 *
		 * Save and Close returns to Assets. Save on a machine picked
		 * from Assets stays on that machine. Any other save closes
		 * the dialog.
		 *
		 * @param edited the global row that was written
		 * @param wrote_machine true when a machine row was written
		 * @param machine_written that machine row, ignored otherwise
		 */
		private void finish_save(
			Argus.Shared.SQT.MonitorService edited,
			bool wrote_machine,
			Argus.Shared.SQT.MonitorService machine_written
		) {
			this.row.settings.service_description = edited.service_description;
			this.row.settings.enabled = edited.enabled;
			this.row.settings.check_interval_sec = edited.check_interval_sec;
			this.row.settings.timeout_sec = edited.timeout_sec;
			this.row.settings.retry_interval_sec = edited.retry_interval_sec;
			this.row.settings.max_check_attempts = edited.max_check_attempts;
			this.assets.store.accept();
			if (wrote_machine) {
				var overriding = machine_written.check_interval_sec > 0;
				this.machine_overridden = overriding;
				this.machine_saved = new Argus.Shared.SQT.MonitorService();
				if (overriding) {
					this.machine_saved = machine_written;
				}
				this.assets.store.note_override(machine_written.check_id, overriding, machine_written);
			}
			this.saved();
			this.toasts.sensitive = true;
			if (this.assets_after_save) {
				this.loading = true;
				this.check_id = 0;
				this.assets.store.editing_check_id = 0;
				this.machine_overridden = false;
				this.machine_saved = new Argus.Shared.SQT.MonitorService();
				this.machine.fill(this.row.settings);
				this.machine_name = "";
				this.list.select_row(this.page_rows.get("assets"));
				this.loading = false;
				this.update_dirty();
				return;
			}
			if (this.close_after_save) {
				this.force_close();
				return;
			}
			this.update_dirty();
		}
	}
}
