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
	 * Local filter for the package management grid.
	 *
	 * {@link kind}, {@link search}, and {@link show_all} are filter
	 * properties on one list. The Debian and RPM buttons write
	 * {@link kind}. Search matches the machine name or a logged-in
	 * user. The list starts with machines that have a software
	 * update waiting. Show all keeps every machine of this kind.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var filter = new Argus.Controller.Filters.Upgrade();
	 * var rows = new Gtk.FilterListModel(store, filter);
	 * }}}
	 */
	public class Upgrade : Gtk.Filter
	{
		/**
		 * Text in the search entry.
		 */
		public string search { get; set; default = ""; }
		/**
		 * Package kind to keep. ''deb'' or ''rpm''.
		 */
		public string kind { get; set; default = "deb"; }
		/**
		 * True when every machine of this kind stays on the list.
		 *
		 * False keeps only machines with ''pkgs_status'' ''0''.
		 */
		public bool show_all { get; set; default = false; }

		/**
		 * Refilter when the search text, the kind, or Show all changes.
		 */
		construct
		{
			this.notify.connect((pspec) => {
				this.changed(Gtk.FilterChange.DIFFERENT);
			});
		}

		/**
		 * Whether this machine stays on the filtered list.
		 *
		 * @param item an {@link Argus.Shared.OSQuery.SystemInfo}
		 * @return true when the kind matches, the row is upgradable
		 * or {@link show_all} is set, and search is empty or matches
		 * the machine name or a logged-in user
		 */
		public override bool match(GLib.Object? item)
		{
			var row = (Argus.Shared.OSQuery.SystemInfo) item;
			switch (row.package_manager()) {
				case Argus.Shared.OSQuery.PackageManager.APT:
					if (this.kind != "deb") {
						return false;
					}
					break;

				case Argus.Shared.OSQuery.PackageManager.DNF:
					if (this.kind != "rpm") {
						return false;
					}
					break;

				default:
					return false;
			}
			if (!this.show_all && row.pkgs_status != 0) {
				return false;
			}
			var needle = this.search.strip().down();
			if (needle == "") {
				return true;
			}
			return row.view_computer_name.down().contains(needle) ||
				row.logged_in_users.down().contains(needle);
		}
	}
}
