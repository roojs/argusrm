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
	 * One machine's settings page inside the Edit Monitor dialog.
	 *
	 * The fields are the same as {@link EditSettings}. They show the
	 * global values and stay read only until Override global settings
	 * is ticked. Clearing that tick puts the global values back.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var machine = new EditMachine();
	 * machine.fill(row.settings);
	 * }}}
	 */
	public class EditMachine : Gtk.Box
	{
		private Argus.Shared.SQT.MonitorService saved {
			get; set; default = new Argus.Shared.SQT.MonitorService();
		}

		/**
		 * The description, enabled tick, and timing.
		 */
		public EditSettings fields { get; private set; }

		/**
		 * Tick that lets this machine replace the global values.
		 */
		public Gtk.CheckButton override_settings { get; private set; }

		/**
		 * True when this machine currently runs the check.
		 */
		public bool machine_on { get; set; default = true; }

		/**
		 * Show global values, read only, until a check is loaded.
		 */
		public EditMachine()
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 12
			);
			this.fields = new EditSettings(this.saved) {
				sensitive = false
			};
			this.override_settings = new Gtk.CheckButton.with_label("Override global settings");
			this.append(this.override_settings);
			this.append(this.fields);
			this.override_settings.toggled.connect(() => {
				this.fields.sensitive = this.override_settings.active;
				if (!this.override_settings.active) {
					this.fields.fill(this.saved);
					return;
				}
				if (this.machine_on) {
					return;
				}
				this.fields.fill(new Argus.Shared.SQT.MonitorService() {
					service_description = this.saved.service_description,
					enabled = 0,
					check_interval_sec = this.saved.check_interval_sec,
					timeout_sec = this.saved.timeout_sec,
					retry_interval_sec = this.saved.retry_interval_sec,
					max_check_attempts = this.saved.max_check_attempts
				});
			});
		}

		/**
		 * Show one check's global values and clear the override tick.
		 *
		 * @param settings the global row for this check
		 */
		public void fill(Argus.Shared.SQT.MonitorService settings)
		{
			this.saved = settings;
			this.machine_on = true;
			this.fields.fill(settings);
			this.fields.sensitive = false;
			this.override_settings.active = false;
		}

		/**
		 * Show a saved machine override and keep the global values for a clear.
		 *
		 * @param global values restored when the tick is cleared
		 * @param machine the stored override
		 */
		public void show_override(
			Argus.Shared.SQT.MonitorService global,
			Argus.Shared.SQT.MonitorService machine
		) {
			this.saved = global;
			this.machine_on = machine.enabled == 1;
			this.fields.fill(machine);
			this.override_settings.active = true;
			this.fields.sensitive = true;
		}
	}
}
