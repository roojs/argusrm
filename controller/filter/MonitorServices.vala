/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Filters
{
	/**
	 * Local filter for the Monitors grid.
	 *
	 * Search matches the check name and the saved global description.
	 * Status filters by whether any machine has the check enabled.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var filter = new Argus.Controller.Filters.MonitorServices();
	 * var rows = new Gtk.FilterListModel(store, filter);
	 * }}}
	 */
	public class MonitorServices : Gtk.Filter
	{
		/**
		 * Text in the search entry.
		 */
		public string search { get; set; default = ""; }

		/**
		 * Show all checks, enabled checks, or disabled checks.
		 */
		public string status { get; set; default = "all"; }

		/**
		 * Refilter when the search text or status changes.
		 */
		construct
		{
			this.notify.connect((pspec) => {
				this.changed(Gtk.FilterChange.DIFFERENT);
			});
		}

		/**
		 * Whether this check stays on the grid.
		 *
		 * @param item a monitor summary row
		 * @return true when the row matches both status and search
		 */
		public override bool match(GLib.Object? item)
		{
			var row = (Argus.Shared.SQV.MonitorSummary) item;
			switch (this.status) {
				case "enabled":
					if (row.enabled_count == 0) {
						return false;
					}
					break;

				case "disabled":
					if (row.enabled_count > 0) {
						return false;
					}
					break;
			}
			var needle = this.search.strip().down();
			if (needle == "") {
				return true;
			}
			if (row.check_name.down().contains(needle)) {
				return true;
			}
			return row.service_description.down().contains(needle);
		}
	}
}
