/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or modify
 * it under the terms of the GNU Lesser General Public License as published
 * by the Free Software Foundation; either version 3 of the License, or
 * (at your option) any later version.
 */

namespace Argus.Controller.Filters
{
	/**
	 * Search and severity filter for {@link Tab.Monitoring.Issues}.
	 *
	 * The search includes the reported output, not only the first line
	 * shown by the grid.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var filter = new MonitorIssues() { search = "disk" };
	 * var rows = new Gtk.FilterListModel(store, filter);
	 * }}}
	 */
	public class MonitorIssues : Gtk.Filter
	{
		/**
		 * Text from the search entry.
		 */
		public string search { get; set; default = ""; }

		/**
		 * Name of the selected severity filter.
		 */
		public string status { get; set; default = "all"; }

		construct
		{
			this.notify.connect(() => {
				this.changed(Gtk.FilterChange.DIFFERENT);
			});
		}

		/**
		 * Test a row against the severity and search controls.
		 *
		 * @param item an issue row from the monitoring store
		 * @return true when the issue matches both controls
		 */
		public override bool match(GLib.Object? item)
		{
			var row = (Argus.Shared.SQT.MonitorState) item;
			switch (this.status) {
				case "warning":
					if (row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.WARNING) {
						return false;
					}
					break;

				case "critical":
					if (row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) {
						return false;
					}
					break;
			}
			var needle = this.search.strip().casefold();
			return needle == "" || row.view_machine.casefold().contains(needle) ||
				row.view_check_name.casefold().contains(needle) ||
				row.view_service_description.casefold().contains(needle) ||
				row.plugin_output.casefold().contains(needle);
		}
	}
}
