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

namespace Argus.Controller.Widget
{
	/**
	 * Place link on the company dashboard.
	 *
	 * The title is the place name.
	 *
	 * The subtitle is the current sentence under that name.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var button = new Argus.Controller.Widget.DashboardButton(
	 *     "Distributables",
	 *     "Applications that can be installed or upgraded");
	 * }}}
	 */
	public class DashboardButton : Gtk.Button
	{
		/**
		 * Build the place link.
		 *
		 * @param title place name
		 * @param subtitle sentence under the name
		 */
		public DashboardButton(string title, string subtitle)
		{
			var pointer = new Gdk.Cursor.from_name("pointer", null);
			var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				hexpand = true
			};
			box.append(new Gtk.Label(title) {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "company-dashboard-place" },
				cursor = pointer
			});
			box.append(new Gtk.Label(subtitle) {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			this.child = box;
			this.hexpand = true;
			this.css_classes = { "company-dashboard-text" };
			this.cursor = pointer;
		}
	}
}
