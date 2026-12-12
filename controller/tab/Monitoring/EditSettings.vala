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
	 * Settings page inside the Edit Monitor dialog.
	 *
	 * Description, enabled, and the check timing. The dialog saves
	 * the result. A machine page uses the same fields through
	 * {@link EditMachine}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var settings = new EditSettings(row.settings);
	 * pages.add_titled(settings, "settings", "Settings");
	 * }}}
	 */
	public class EditSettings : Gtk.Box
	{
		private int[] interval_units = { 1, 60, 3600, 86400 };
		private Adw.EntryRow description;
		private Gtk.CheckButton enabled;
		private Adw.EntryRow interval;
		private Gtk.DropDown interval_unit;
		private Adw.EntryRow timeout;
		private Adw.EntryRow retry;
		private Adw.EntryRow attempts;

		/**
		 * True when the enabled tick is on.
		 */
		public bool service_enabled { get; private set; default = false; }

		/**
		 * A field on this page changed.
		 */
		public signal void changed();

		/**
		 * Show one check's saved defaults.
		 *
		 * @param settings the global row for this check
		 */
		public EditSettings(Argus.Shared.SQT.MonitorService settings)
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 12
			);
			this.description = new Adw.EntryRow() {
				title = "Description"
			};
			this.enabled = new Gtk.CheckButton.with_label("Enabled");
			var details = new Adw.PreferencesGroup();
			details.add(this.description);
			this.append(details);
			this.append(this.enabled);

			this.interval = new Adw.EntryRow() {
				title = "Check every",
				input_purpose = Gtk.InputPurpose.DIGITS
			};
			this.interval_unit = new Gtk.DropDown.from_strings({ "Seconds", "Minutes", "Hours", "Days" }) {
				valign = Gtk.Align.CENTER
			};
			this.interval_unit.update_property(Gtk.AccessibleProperty.LABEL, "Check interval unit", -1);
			this.interval.add_suffix(this.interval_unit);
			this.timeout = new Adw.EntryRow() {
				title = "Timeout (seconds)",
				input_purpose = Gtk.InputPurpose.DIGITS
			};
			this.retry = new Adw.EntryRow() {
				title = "Retry after (seconds)",
				input_purpose = Gtk.InputPurpose.DIGITS
			};
			this.attempts = new Adw.EntryRow() {
				title = "Max attempts",
				input_purpose = Gtk.InputPurpose.DIGITS
			};
			this.interval.get_delegate().insert_text.connect((input, text, length, ref position) => {
				if (!GLib.Regex.match_simple("\\A[0-9]+\\z", text)) {
					GLib.Signal.stop_emission_by_name(input, "insert-text");
				}
			});
			this.timeout.get_delegate().insert_text.connect((input, text, length, ref position) => {
				if (!GLib.Regex.match_simple("\\A[0-9]+\\z", text)) {
					GLib.Signal.stop_emission_by_name(input, "insert-text");
				}
			});
			this.retry.get_delegate().insert_text.connect((input, text, length, ref position) => {
				if (!GLib.Regex.match_simple("\\A[0-9]+\\z", text)) {
					GLib.Signal.stop_emission_by_name(input, "insert-text");
				}
			});
			this.attempts.get_delegate().insert_text.connect((input, text, length, ref position) => {
				if (!GLib.Regex.match_simple("\\A[0-9]+\\z", text)) {
					GLib.Signal.stop_emission_by_name(input, "insert-text");
				}
			});
			var timing = new Adw.PreferencesGroup();
			timing.add(this.interval);
			timing.add(this.timeout);
			timing.add(this.retry);
			timing.add(this.attempts);
			this.enabled.bind_property("active", timing, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.append(timing);
			this.fill(settings);

			this.description.changed.connect(() => { this.changed(); });
			this.enabled.toggled.connect(() => {
				this.service_enabled = this.enabled.active;
				this.changed();
			});
			this.interval.changed.connect(() => { this.changed(); });
			this.interval_unit.notify["selected"].connect(() => { this.changed(); });
			this.timeout.changed.connect(() => { this.changed(); });
			this.retry.changed.connect(() => { this.changed(); });
			this.attempts.changed.connect(() => { this.changed(); });
		}

		/**
		 * Replace the fields with one saved row.
		 *
		 * @param settings the values to show
		 */
		public void fill(Argus.Shared.SQT.MonitorService settings)
		{
			var unit = this.interval_units.length - 1;
			while (settings.check_interval_sec % this.interval_units[unit] != 0) {
				unit--;
			}
			this.description.text = settings.service_description;
			this.enabled.active = settings.enabled == 1;
			this.service_enabled = this.enabled.active;
			this.interval.text = (settings.check_interval_sec / this.interval_units[unit]).to_string();
			this.interval_unit.selected = (uint) unit;
			this.timeout.text = settings.timeout_sec.to_string();
			this.retry.text = settings.retry_interval_sec.to_string();
			this.attempts.text = settings.max_check_attempts.to_string();
		}

		/**
		 * True when the fields still match one saved row.
		 *
		 * @param settings the row these fields were filled from
		 * @return true when nothing on the page differs
		 */
		public bool matches(Argus.Shared.SQT.MonitorService settings)
		{
			var seconds_per_unit = this.interval_units[this.interval_unit.selected];
			if (this.description.text != settings.service_description) {
				return false;
			}
			if (this.enabled.active != (settings.enabled == 1)) {
				return false;
			}
			if (settings.check_interval_sec % seconds_per_unit != 0) {
				return false;
			}
			if (this.interval.text != (settings.check_interval_sec / seconds_per_unit).to_string()) {
				return false;
			}
			if (this.timeout.text != settings.timeout_sec.to_string()) {
				return false;
			}
			if (this.retry.text != settings.retry_interval_sec.to_string()) {
				return false;
			}
			return this.attempts.text == settings.max_check_attempts.to_string();
		}

		/**
		 * Copy the fields onto a service row.
		 *
		 * @param into the row that receives the fields
		 * @param message why the fields could not be read, or empty
		 * @return true when the numbers were read
		 */
		public bool collect(Argus.Shared.SQT.MonitorService into, out string message)
		{
			message = "";
			var seconds_per_unit = this.interval_units[this.interval_unit.selected];
			int64 interval_count;
			try {
				int64.from_string(this.interval.text, out interval_count, 10, 1, int64.MAX / seconds_per_unit);
			} catch (GLib.NumberParserError e) {
				message = "Check interval must be a whole number from 1 to " +
					(int64.MAX / seconds_per_unit).to_string() + " in the selected unit.";
				return false;
			}
			int64 timeout_sec;
			int64 retry_sec;
			int64 max_attempts;
			try {
				int64.from_string(this.timeout.text, out timeout_sec);
				int64.from_string(this.retry.text, out retry_sec);
				int64.from_string(this.attempts.text, out max_attempts);
			} catch (GLib.NumberParserError e) {
				message = "Enter whole numbers for timing and attempts.";
				return false;
			}
			into.service_description = this.description.text;
			into.enabled = this.enabled.active ? 1 : 0;
			into.check_interval_sec = interval_count * seconds_per_unit;
			into.timeout_sec = timeout_sec;
			into.retry_interval_sec = retry_sec;
			into.max_check_attempts = max_attempts;
			return true;
		}
	}
}
