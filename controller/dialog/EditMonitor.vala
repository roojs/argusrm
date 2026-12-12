/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Dialog
{
	/**
	 * Editor for the global settings and machine choices of one check.
	 *
	 * Below 600sp the left column is a menu button and one square
	 * icon for Settings and for Assets. The button opens those
	 * names over the page, as the main window opens its places.
	 * The page title is ''Edit Monitor - Settings'' or
	 * ''Edit Monitor - Assets''. A wider dialog shows those same
	 * icons beside the names in the sidebar.
	 *
	 * == Example ==
	 *
	 * {{{
	 * new Argus.Controller.Dialog.EditMonitor(app, row).present(window);
	 * }}}
	 */
	public class EditMonitor : Adw.Dialog
	{
		private Application app;
		private Argus.Shared.SQV.MonitorSummary row;
		private Adw.EntryRow description;
		private Gtk.CheckButton enabled;
		private Adw.EntryRow interval;
		private Gtk.DropDown interval_unit;
		private int[] interval_units = { 1, 60, 3600, 86400 };
		private Adw.EntryRow timeout;
		private Adw.EntryRow retry;
		private Adw.EntryRow attempts;
		private Argus.Controller.Tab.Monitoring.EditAssets assets;
		private Gtk.Label error;
		private Gtk.Button cancel;
		private Argus.Controller.Widget.HoldButton hold;
		private Adw.ToastOverlay toasts;
		private bool narrow = false;

		/**
		 * The server saved the settings.
		 */
		public signal void saved();

		/**
		 * Show the check name and edit a copy of its settings.
		 *
		 * @param app controller process with an open server connection
		 * @param row selected check and its current defaults
		 */
		public EditMonitor(Application app, Argus.Shared.SQV.MonitorSummary row)
		{
			Object(
				title: "Edit Monitor",
				content_width: 720,
				content_height: 520,
				width_request: 360,
				height_request: 480
			);
			this.app = app;
			this.row = row;
			var body = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				margin_top = 18,
				margin_bottom = 18,
				margin_start = 18,
				margin_end = 18
			};
			var settings = new Gtk.Box(Gtk.Orientation.VERTICAL, 12);

			this.description = new Adw.EntryRow() {
				title = "Description",
				text = row.settings.service_description
			};
			this.enabled = new Gtk.CheckButton.with_label("Enabled") {
				active = row.settings.enabled == 1
			};
			var details = new Adw.PreferencesGroup();
			details.add(this.description);
			settings.append(details);
			settings.append(this.enabled);

			var timing = new Adw.PreferencesGroup();
			// Use the largest unit that preserves the saved interval exactly.
			var unit = this.interval_units.length - 1;
			while (row.settings.check_interval_sec % this.interval_units[unit] != 0) {
				unit--;
			}
			this.interval = new Adw.EntryRow() {
				title = "Check every",
				text = (row.settings.check_interval_sec / this.interval_units[unit]).to_string(),
				input_purpose = Gtk.InputPurpose.DIGITS
			};
			this.interval_unit = new Gtk.DropDown.from_strings({ "Seconds", "Minutes", "Hours", "Days" }) {
				selected = (uint) unit,
				valign = Gtk.Align.CENTER
			};
			this.interval_unit.update_property(Gtk.AccessibleProperty.LABEL, "Check interval unit", -1);
			this.interval.add_suffix(this.interval_unit);
			this.interval.get_delegate().insert_text.connect((input, text, length, ref position) => {
				if (!GLib.Regex.match_simple("\\A[0-9]+\\z", text)) {
					GLib.Signal.stop_emission_by_name(input, "insert-text");
				}
			});
			timing.add(this.interval);

			this.timeout = new Adw.EntryRow() {
				title = "Timeout (seconds)",
				text = row.settings.timeout_sec.to_string(),
				input_purpose = Gtk.InputPurpose.DIGITS
			};
			this.timeout.get_delegate().insert_text.connect((input, text, length, ref position) => {
				if (!GLib.Regex.match_simple("\\A[0-9]+\\z", text)) {
					GLib.Signal.stop_emission_by_name(input, "insert-text");
				}
			});
			timing.add(this.timeout);

			this.retry = new Adw.EntryRow() {
				title = "Retry after (seconds)",
				text = row.settings.retry_interval_sec.to_string(),
				input_purpose = Gtk.InputPurpose.DIGITS
			};
			this.retry.get_delegate().insert_text.connect((input, text, length, ref position) => {
				if (!GLib.Regex.match_simple("\\A[0-9]+\\z", text)) {
					GLib.Signal.stop_emission_by_name(input, "insert-text");
				}
			});
			timing.add(this.retry);

			this.attempts = new Adw.EntryRow() {
				title = "Max attempts",
				text = row.settings.max_check_attempts.to_string(),
				input_purpose = Gtk.InputPurpose.DIGITS
			};
			this.attempts.get_delegate().insert_text.connect((input, text, length, ref position) => {
				if (!GLib.Regex.match_simple("\\A[0-9]+\\z", text)) {
					GLib.Signal.stop_emission_by_name(input, "insert-text");
				}
			});
			timing.add(this.attempts);

			this.enabled.bind_property("active", timing, "visible", GLib.BindingFlags.SYNC_CREATE);
			settings.append(timing);

			this.assets = new Argus.Controller.Tab.Monitoring.EditAssets(app, row.check_name);
			this.enabled.bind_property("active", this.assets.store, "global-enabled", GLib.BindingFlags.SYNC_CREATE);
			var pages = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.CROSSFADE
			};
			pages.add_titled(new Gtk.ScrolledWindow() {
				child = settings
			}, "settings", "Settings");
			pages.add_titled(this.assets, "assets", "Assets");
			body.append(pages);

			var content_title = new Adw.WindowTitle("Settings", row.check_name);
			var content_bar = new Adw.ToolbarView() {
				vexpand = true,
				hexpand = true
			};
			content_bar.add_top_bar(new Adw.HeaderBar() {
				title_widget = content_title,
				show_start_title_buttons = false,
				show_end_title_buttons = false
			});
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
			var stack_pages = pages.get_pages();
			for (var i = 0u; i < stack_pages.get_n_items(); i++) {
				var page = (Gtk.StackPage) stack_pages.get_item(i);
				var icon_name = "preferences-system-symbolic";
				if (page.name == "assets") {
					icon_name = "computer-symbolic";
				}
				icon_list.append(new Gtk.ListBoxRow() {
					name = page.name,
					child = new Gtk.Image.from_icon_name(icon_name) {
						pixel_size = 16,
						halign = Gtk.Align.CENTER,
						valign = Gtk.Align.CENTER
					}
				});
				var row_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
					margin_top = 6,
					margin_bottom = 6,
					margin_start = 12,
					margin_end = 12
				};
				row_box.append(new Gtk.Image.from_icon_name(icon_name) {
					pixel_size = 16,
					valign = Gtk.Align.CENTER
				});
				row_box.append(new Gtk.Label(page.title) {
					xalign = 0,
					hexpand = true
				});
				list.append(new Gtk.ListBoxRow() {
					name = page.name,
					child = row_box
				});
			}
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
				var icon_row = icon_list.get_row_at_index(page_row.get_index());
				if (icon_list.get_selected_row() != icon_row) {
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
				var text_row = list.get_row_at_index(page_row.get_index());
				if (list.get_selected_row() != text_row) {
					list.select_row(text_row);
				}
			});
			list.select_row(list.get_row_at_index(0));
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
			this.cancel = new Gtk.Button.with_label("Cancel");
			this.hold = new Argus.Controller.Widget.HoldButton() {
				label = "Cancel",
				icon_name = "process-stop-symbolic",
				visible = false
			};
			var save = new Gtk.Button.with_label("Save") { css_classes = { "suggested-action" } };
			var buttons = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				halign = Gtk.Align.END,
				vexpand = false
			};
			buttons.append(this.cancel);
			buttons.append(this.hold);
			buttons.append(save);
			body.append(buttons);
			this.toasts = new Adw.ToastOverlay() {
				child = split
			};
			this.child = this.toasts;

			this.cancel.clicked.connect(() => { this.close(); });
			this.hold.short_click.connect(this.warn_discard);
			this.hold.confirmed.connect(() => { this.force_close(); });
			this.close_attempt.connect(this.warn_discard);
			this.description.changed.connect(this.update_dirty);
			this.enabled.toggled.connect(this.update_dirty);
			this.interval.changed.connect(this.update_dirty);
			this.interval_unit.notify["selected"].connect(() => { this.update_dirty(); });
			this.timeout.changed.connect(this.update_dirty);
			this.retry.changed.connect(this.update_dirty);
			this.attempts.changed.connect(this.update_dirty);
			this.assets.store.notify["dirty"].connect(() => { this.update_dirty(); });
			save.clicked.connect(this.save);
		}

		/**
		 * Show hold-to-cancel only while either page has unsaved edits.
		 */
		private void update_dirty()
		{
			var seconds_per_unit = this.interval_units[this.interval_unit.selected];
			var dirty = this.assets.store.dirty ||
				this.description.text != this.row.settings.service_description ||
				this.enabled.active != (this.row.settings.enabled == 1) ||
				this.row.settings.check_interval_sec % seconds_per_unit != 0 ||
				this.interval.text != (this.row.settings.check_interval_sec / seconds_per_unit).to_string() ||
				this.timeout.text != this.row.settings.timeout_sec.to_string() ||
				this.retry.text != this.row.settings.retry_interval_sec.to_string() ||
				this.attempts.text != this.row.settings.max_check_attempts.to_string();
			this.cancel.visible = !dirty;
			this.hold.visible = dirty;
			this.can_close = !dirty;
		}

		/**
		 * Explain how to discard changes when the dialog is editable.
		 */
		private void warn_discard()
		{
			if (this.toasts.sensitive) {
				this.toasts.add_toast(new Adw.Toast("All changes will be lost. Press and hold to cancel."));
			}
		}

		/**
		 * Apply the global defaults and any changed machine choices.
		 */
		private void save()
		{
			var seconds_per_unit = this.interval_units[this.interval_unit.selected];
			int64 interval_count;
			try {
				int64.from_string(this.interval.text, out interval_count, 10, 1, int64.MAX / seconds_per_unit);
			} catch (GLib.NumberParserError e) {
				this.error.label = "Check interval must be a whole number from 1 to " +
					(int64.MAX / seconds_per_unit).to_string() + " in the selected unit.";
				this.error.visible = true;
				return;
			}
			var timeout_sec = (int64) 0;
			var retry_sec = (int64) 0;
			var max_attempts = (int64) 0;
			try {
				int64.from_string(this.timeout.text, out timeout_sec);
				int64.from_string(this.retry.text, out retry_sec);
				int64.from_string(this.attempts.text, out max_attempts);
			} catch (GLib.NumberParserError e) {
				this.error.label = "Enter whole numbers for timing and attempts.";
				this.error.visible = true;
				return;
			}
			var edited = new Argus.Shared.SQT.MonitorService() {
				check_name = this.row.check_name,
				service_description = this.description.text,
				enabled = this.enabled.active ? 1 : 0,
				check_interval_sec = interval_count * seconds_per_unit,
				timeout_sec = timeout_sec,
				retry_interval_sec = retry_sec,
				max_check_attempts = max_attempts
			};
			this.error.visible = false;
			this.toasts.sensitive = false;
			this.can_close = false;
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "MonitorService.save",
				args = OLLMrpc.args("oo", edited, this.assets.store.changes())
			}, (obj, result) => {
				try {
					this.app.rpc.call.end(result);
				} catch (GLib.Error e) {
					this.toasts.sensitive = true;
					this.update_dirty();
					this.error.label = e.message;
					this.error.visible = true;
					return;
				}
				this.saved();
				this.force_close();
			});
		}
	}
}
