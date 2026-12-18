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

namespace Argus.Controller.Tab.ColumnRenderer
{
	/**
	 * Abstract base for one CSV ''format'' string. Each format is a subclass.
	 */
	public abstract class ColumnRenderer : GLib.Object
	{
		public static Gee.HashMap<string, GLib.Type> types;

		/**
		 * Allocate {@link types} and register every column renderer format.
		 */
		public static void register()
		{
			types = new Gee.HashMap<string, GLib.Type>();
			TreeMachine.register();
			Status.register();
			InstalledStatus.register();
			MonitorStatus.register();
		}

		public Gtk.SignalListItemFactory factory { get; private set; }

		public Tab.Base page { get; construct; }
		public Store.ColumnSchema column { get; construct; }
		public bool header_column { get; construct; }

		construct {
			this.factory = new Gtk.SignalListItemFactory();
			this.factory.setup.connect((obj) => {
				this.setup_cell((Gtk.ListItem) obj);
			});
			this.factory.bind.connect((obj) => {
				this.bind_cell((Gtk.ListItem) obj);
			});
			this.factory.unbind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				if (item.child == null) {
					return;
				}
				var binding = item.child.get_data<GLib.Binding>("argus-column-binding");
				if (binding != null) {
					binding.unbind();
				}
				item.child.set_data<GLib.Binding>("argus-column-binding", null);
				if (item.child is Gtk.Label) {
					((Gtk.Label) item.child).remove_css_class("argus-this-controller");
				}
				if (item.child is Argus.Controller.Widget.HoldButton) {
					((Argus.Controller.Widget.HoldButton) item.child).reset();
				}
			});
		}

		protected abstract void setup_cell(Gtk.ListItem item);
		protected abstract void bind_cell(Gtk.ListItem item);

		/**
		 * Unwrap {@link Gtk.TreeListRow} for tree columns.
		 *
		 * @return false when bind should stop early
		 */
		protected bool attach_expander(ref GLib.Object row, Gtk.TreeExpander expander)
		{
			if (!(row is Gtk.TreeListRow)) {
				expander.hide_expander = true;
				return true;
			}
			var list_row = (Gtk.TreeListRow) row;
			expander.list_row = list_row;
			expander.hide_expander = !list_row.expandable;
			if (list_row.item == null) {
				return false;
			}
			row = list_row.item;
			return true;
		}
	}
}