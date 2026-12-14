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
	 * Dashboard page.
	 *
	 * Shows the application logo centred at half the pane width.
	 * While the server connection is down, {@link reconnect} sits
	 * under the logo. {@link Argus.Controller.Window} switches the
	 * right-hand page here so that button is the way back on.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Dashboard(window);
	 * stack.add_named(page, "dashboard");
	 * }}}
	 */
	public class Dashboard : Gtk.Box
	{
		/**
		 * Controller window this page belongs to.
		 */
		public Argus.Controller.Window window;
		/**
		 * Opens the server connection again.
		 *
		 * Hidden while the connection is up. The window shows it
		 * when the connection drops and starts the retry on click.
		 */
		public Gtk.Button reconnect;
		/**
		 * Company name shown above the icon.
		 * {@link fill} sets the text.
		 *
		 * Gtk.Widget already owns the name field,
		 * so this label is company_name.
		 */
		public Gtk.Label company_name;
		/**
		 * Sample-company line.
		 * {@link fill} copies {@link SQT.Server.hint}.
		 */
		public Gtk.Label hint;

		/**
		 * Build the dashboard with the centred logo.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Dashboard(Argus.Controller.Window window)
		{
			Object(orientation: Gtk.Orientation.VERTICAL, spacing: 0);
			this.window = window;
			this.hexpand = true;
			this.vexpand = true;
			var paintable = Gtk.IconTheme.get_for_display(
				Gdk.Display.get_default()).lookup_icon(
				"org.roojs.ArgusController", null, 512, 2,
				Gtk.TextDirection.NONE, Gtk.IconLookupFlags.FORCE_REGULAR);
			var picture = new Gtk.Picture.for_paintable(paintable) {
				can_shrink = true,
				content_fit = Gtk.ContentFit.CONTAIN,
				hexpand = true,
				vexpand = true,
				alternative_text = "Argus Remote Manager"
			};
			var centre = new Gtk.Overlay() {
				hexpand = true,
				vexpand = true
			};
			centre.child = picture;
			this.reconnect = new Gtk.Button.with_label("Reconnect") {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.END,
				margin_bottom = 48,
				visible = false,
				css_classes = { "suggested-action" }
			};
			centre.add_overlay(this.reconnect);
			var grid = new Gtk.Grid() {
				hexpand = true,
				vexpand = true,
				column_homogeneous = true
			};
			grid.attach(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			}, 0, 0, 1, 1);
			grid.attach(centre, 1, 0, 2, 1);
			grid.attach(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			}, 3, 0, 1, 1);
			this.company_name = new Gtk.Label("") {
				halign = Gtk.Align.CENTER,
				margin_top = 24,
				wrap = true,
				visible = false,
				css_classes = { "title-1" }
			};
			this.append(this.company_name);
			this.hint = new Gtk.Label("") {
				halign = Gtk.Align.CENTER,
				margin_top = 6,
				margin_start = 24,
				margin_end = 24,
				wrap = true,
				visible = false
			};
			this.append(this.hint);
			this.append(grid);
		}

		/**
		 * Show this company's name, and its hint
		 * when it has one.
		 *
		 * @param company the open company
		 */
		public void fill(SQT.Server company)
		{
			this.company_name.label = company.title;
			this.company_name.visible = company.title != "";
			this.hint.label = company.hint;
			this.hint.visible = company.hint != "";
		}
	}
}
