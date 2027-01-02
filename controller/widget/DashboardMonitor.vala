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
	 * First issue rows for one company dashboard list.
	 *
	 * This widget owns the {@link Argus.Controller.Store.MonitorState}
	 * rows and shows the first five.
	 *
	 * The box hides while that list is empty.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var box = new Argus.Controller.Widget.DashboardMonitor(
	 *     "company-dashboard-critical");
	 * box.store.apply(detail.critical);
	 * }}}
	 */
	public class DashboardMonitor : Gtk.Button
	{
		/**
		 * Issue rows this box shows.
		 *
		 * {@link Argus.Controller.Store.MonitorState.apply} adds,
		 * removes, and replaces rows. The box hides while the list
		 * is empty.
		 */
		public Argus.Controller.Store.MonitorState store {
			get; private set; default = new Argus.Controller.Store.MonitorState();
		}

		/**
		 * Build the issue box.
		 *
		 * @param css_class critical or warning chrome
		 */
		public DashboardMonitor(string css_class)
		{
			var pointer = new Gdk.Cursor.from_name("pointer", null);
			var factory = new Gtk.SignalListItemFactory();
			factory.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var line = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
					hexpand = true,
					margin_top = 0,
					margin_bottom = 0
				};
				line.append(new Gtk.Label("●") {
					css_classes = { "company-dashboard-dot" },
					valign = Gtk.Align.CENTER
				});
				line.append(new Gtk.Label("") {
					halign = Gtk.Align.START,
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END,
					css_classes = { "company-dashboard-issue-line" }
				});
				item.child = line;
			});
			factory.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQT.MonitorState) item.item;
				var line = (Gtk.Box) item.child;
				((Gtk.Label) line.get_last_child()).label = row.view_issue_line;
			});
			this.child = new Gtk.ListView(
				new Gtk.NoSelection(new Gtk.SliceListModel(this.store, 0, 5)),
				factory) {
				can_target = false,
				hexpand = true
			};
			this.visible = this.store.get_n_items() > 0;
			this.hexpand = true;
			this.css_classes = { "company-dashboard-issue", css_class };
			this.cursor = pointer;
			this.store.items_changed.connect(() => {
				this.visible = this.store.get_n_items() > 0;
			});
		}
	}
}
