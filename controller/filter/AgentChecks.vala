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
	 * Search for one agent's monitor grid.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var filter = new AgentChecks() { search = "disk" };
	 * var rows = new Gtk.FilterListModel(store, filter);
	 * }}}
	 */
	public class AgentChecks : Gtk.Filter
	{
		public string search { get; set; default = ""; }

		construct
		{
			this.notify["search"].connect(() => {
				this.changed(Gtk.FilterChange.DIFFERENT);
			});
		}

		/**
		 * Match the check name, description, or reported output.
		 *
		 * @param item a row from {@link Store.Monitoring.AgentChecks}
		 * @return true when the search is empty or one field contains it
		 */
		public override bool match(GLib.Object? item)
		{
			var row = (Argus.Shared.SQT.MonitorState) item;
			var needle = this.search.strip().casefold();
			return needle == "" || row.view_check_name.casefold().contains(needle) ||
				row.view_service_description.casefold().contains(needle) ||
				row.plugin_output.casefold().contains(needle);
		}
	}
}
