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
		 * Pressed severity bits. ''1 << current_state''. Zero keeps every loaded state.
		 */
		public int states { get; set; default =
			(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
			(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
			(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN); }

		/**
		 * Machine to keep. Zero keeps every machine.
		 */
		public int agent_id { get; set; default = 0; }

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
			if (this.agent_id > 0 && row.agent_id != this.agent_id) {
				return false;
			}
			if (this.states != 0 && (row.current_state < 0 ||
				(this.states & (1 << row.current_state)) == 0)) {
				return false;
			}
			var needle = this.search.strip().casefold();
			return needle == "" || row.view_machine.casefold().contains(needle) ||
				row.view_check_name.casefold().contains(needle) ||
				row.view_service_description.casefold().contains(needle) ||
				row.plugin_output.casefold().contains(needle);
		}
	}
}
