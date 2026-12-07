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
				content_height: 520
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
				list.append(new Gtk.ListBoxRow() {
					name = page.name,
					child = new Gtk.Label(page.title) {
						xalign = 0,
						margin_top = 6,
						margin_bottom = 6,
						margin_start = 12,
						margin_end = 12
					}
				});
			}
			var sidebar_bar = new Adw.ToolbarView();
			sidebar_bar.add_top_bar(new Adw.HeaderBar() {
				show_start_title_buttons = false,
				show_end_title_buttons = false
			});
			sidebar_bar.content = new Gtk.ScrolledWindow() {
				child = list,
				vexpand = true,
				hexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			};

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
			var content_page = new Adw.NavigationPage(content_bar, content_title.title);
			list.row_selected.connect((page_row) => {
				if (page_row == null) {
					return;
				}
				pages.visible_child_name = page_row.name;
				content_title.title = ((Gtk.Label) page_row.child).label;
				content_page.title = content_title.title;
			});
			list.select_row(list.get_row_at_index(0));
			var split = new Adw.NavigationSplitView() {
				sidebar = new Adw.NavigationPage(sidebar_bar, "Edit Monitor"),
				content = content_page,
				min_sidebar_width = 200,
				max_sidebar_width = 280,
				hexpand = true,
				vexpand = true
			};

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
