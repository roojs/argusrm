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
	 * Script search for the shared resolutions grid.
	 *
	 * Selected, an application, or both limits the rows. Search
	 * then matches the file name, the action, and the description.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var filter = new EditResolutions() { selected_only = true };
	 * var rows = new Gtk.FilterListModel(store, filter);
	 * }}}
	 */
	public class EditResolutions : Gtk.Filter
	{
		/**
		 * Text in the search entry.
		 */
		public string search { get; set; default = ""; }

		/**
		 * True to keep only scripts whose Offer tick is on.
		 */
		public bool selected_only { get; set; default = false; }

		/**
		 * Script application, or empty for every application.
		 */
		public string app { get; set; default = ""; }

		/**
		 * Refilter when the search or the application changes.
		 */
		construct
		{
			this.notify.connect((pspec) => {
				this.changed(Gtk.FilterChange.DIFFERENT);
			});
		}

		/**
		 * Whether this script stays on the grid.
		 *
		 * @param item a ''script'' row from ''Script.resolutions''
		 * @return true when the filter matches and search is empty or matches
		 */
		public override bool match(GLib.Object? item)
		{
			var row = (Argus.Shared.SQT.Script) item;
			if (this.selected_only && !row.resolution_is_selected) {
				return false;
			}
			if (this.app != "" && row.app != this.app) {
				return false;
			}
			var needle = this.search.strip().down();
			if (needle == "") {
				return true;
			}
			if (row.view_file.down().contains(needle)) {
				return true;
			}
			if (row.action.down().contains(needle)) {
				return true;
			}
			return row.description.down().contains(needle);
		}
	}
}
