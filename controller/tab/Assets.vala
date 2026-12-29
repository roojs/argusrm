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

namespace Argus.Controller.Tab
{
	/**
	 * Assets page.
	 *
	 * {@link Asset.SystemInfo} and {@link Asset.Software} are the
	 * two halves. The switcher is an {@link Adw.ViewSwitcher}
	 * on this page. It spans the window, and the two tabs are
	 * the same width. The window header is the server and this
	 * place.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Assets(window);
	 * stack.add_named(page, "assets");
	 * }}}
	 */
	public class Assets : Gtk.Box
	{
		/**
		 * Controller window this page belongs to.
		 */
		public Argus.Controller.Window window;

		/**
		 * Machines and Software pages.
		 *
		 * The visible child is ''system-info'' or ''software''.
		 */
		public Adw.ViewStack pages;
		/**
		 * Machines half of this page.
		 */
		public Asset.SystemInfo machines;
		/**
		 * Software half of this page.
		 */
		public Asset.Software software;

		/**
		 * Build the switcher for {@link Asset.SystemInfo} and
		 * {@link Asset.Software}.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Assets(Argus.Controller.Window window)
		{
			Object(orientation: Gtk.Orientation.VERTICAL, spacing: 0);
			this.window = window;
			this.hexpand = true;
			this.vexpand = true;
			this.pages = new Adw.ViewStack() {
				hexpand = true,
				vexpand = true
			};
			this.machines = new Asset.SystemInfo(window);
			this.software = new Asset.Software(window);
			this.pages.add_titled_with_icon(
				this.machines,
				"system-info",
				"Machines",
				"computer-symbolic"
			);
			this.pages.add_titled_with_icon(
				this.software,
				"software",
				"Software",
				"package-x-generic-symbolic"
			);
			this.append(new Adw.ViewSwitcher() {
				stack = this.pages,
				policy = Adw.ViewSwitcherPolicy.WIDE,
				hexpand = true,
				margin_start = 12,
				margin_end = 12,
				margin_top = 6,
				margin_bottom = 4
			});
			this.append(this.pages);
		}
	}
}
