/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.Filters
{
	/**
	 * Local filter for the Windows program grid.
	 *
	 * Search, version spread, and show system are properties here.
	 * Show system starts off, so a row marked system stays off
	 * the list. A change to one of them refilters the grid.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var filter = new Argus.Controller.Filters.Programs();
	 * var rows = new Gtk.FilterListModel(store, filter);
	 * }}}
	 */
	public class Programs : Gtk.Filter
	{
		/**
		 * Text in the search entry. Matched against the program
		 * name and the publisher.
		 */
		public string search { get; set; default = ""; }
		/**
		 * True keeps rows whose min version and max version differ.
		 */
		public bool spread { get; set; default = false; }
		/**
		 * True keeps a row marked system. Starts off.
		 */
		public bool show_system { get; set; default = false; }

		/**
		 * Refilter when a setting changes.
		 */
		construct
		{
			this.notify.connect((pspec) => {
				this.changed(Gtk.FilterChange.DIFFERENT);
			});
		}

		/**
		 * The pull-down for this grid.
		 *
		 * The same {@link Gtk.DropDown} as the other lists. Hide
		 * system is selected. Show system keeps those rows.
		 *
		 * @return the pull-down
		 */
		public Gtk.DropDown menu()
		{
			var names = new Gtk.StringList(null);
			names.append("Hide system");
			names.append("Show system");
			var drop = new Gtk.DropDown(
				names,
				new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string"));
			drop.selected = 0;
			drop.notify["selected"].connect(() => {
				this.show_system = drop.selected == 1;
			});
			return drop;
		}

		/**
		 * Whether this row stays on the grid.
		 *
		 *  * Spread keeps a row whose two version cells differ.
		 *  * Show system off drops a row marked system.
		 *  * Search looks at the program name and the publisher.
		 *
		 * @param item a ''programs'' row
		 * @return true when the row passes these settings
		 */
		public override bool match(GLib.Object? item)
		{
			var row = (Argus.Shared.OSQuery.Programs) item;
			if (this.spread && row.min_version == row.max_version) {
				return false;
			}
			if (!this.show_system &&
				row.rating == Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM) {
				return false;
			}
			var query = this.search.strip().down();
			if (query == "") {
				return true;
			}
			if (row.view_name.down().contains(query)) {
				return true;
			}
			if (row.name.down().contains(query)) {
				return true;
			}
			return row.publisher.down().contains(query);
		}

		/**
		 * Skip matching when nothing is filtering.
		 */
		public override Gtk.FilterMatch get_strictness()
		{
			if (this.search.strip() == "" && !this.spread && this.show_system) {
				return Gtk.FilterMatch.ALL;
			}
			return Gtk.FilterMatch.SOME;
		}
	}
}
