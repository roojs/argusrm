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
	 * Assets status dot (ok / warn / bad) with optional tooltip property.
	 *
	 * Format ''update-status'' draws a red circle when the package
	 * has an update waiting, and leaves the cell blank otherwise.
	 */
	public class Status : ColumnRenderer
	{
		public static void register()
		{
			ColumnRenderer.types.set("status", typeof(Status));
			ColumnRenderer.types.set("update-status", typeof(Status));
		}

		/**
		 * Live status binding for each recycled cell widget.
		 *
		 * The key is ''item.child''. ''on_bind'' stores the binding.
		 * ''on_unbind'' drops it.
		 */
		private Gee.HashMap<Gtk.Widget, GLib.Binding> bindings {
			get; set; default = new Gee.HashMap<Gtk.Widget, GLib.Binding>();
		}

		protected override void on_setup(Gtk.ListItem item)
		{
			var dot = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				css_classes = { "status-dot" },
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				hexpand = true,
				visible = false
			};
			var cell = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true,
				vexpand = true
			};
			cell.append(dot);
			item.child = cell;
			item.child.set_data("argus-grid-row", item);
		}

		/**
		 * Bind this status cell to the row property.
		 *
		 * A later change of that int repaints the circle.
		 * Any binding already held for this cell is dropped first.
		 *
		 * @param item the list item being bound
		 */
		protected override void on_bind(Gtk.ListItem item)
		{
			var row = (GLib.Object) item.item;
			if (item.child == null || row == null) {
				return;
			}
			if (row is Gtk.TreeListRow) {
				var listed = ((Gtk.TreeListRow) row).item;
				if (listed == null) {
					return;
				}
				row = listed;
			}
			var prop = row.get_class().find_property(this.column.name);
			if (prop == null || prop.value_type != GLib.Type.INT) {
				return;
			}
			if (this.bindings.has_key(item.child)) {
				this.bindings.get(item.child).unbind();
				this.bindings.unset(item.child);
			}
			var cell = (Gtk.Box) item.child;
			this.bindings.set(item.child, ((GLib.Object) row).bind_property(
				prop.name, cell.get_first_child(), "visible", GLib.BindingFlags.SYNC_CREATE,
				(link, from_value, ref to_value) => {
					to_value.set_boolean(this.sync_value(row, cell, from_value.get_int()));
					return true;
				}));
		}

		/**
		 * Drop the binding held for this recycled cell.
		 *
		 * @param item the list item being unbound
		 */
		protected override void on_unbind(Gtk.ListItem item)
		{
			if (item.child != null && this.bindings.has_key(item.child)) {
				this.bindings.get(item.child).unbind();
				this.bindings.unset(item.child);
			}
			base.on_unbind(item);
		}

		/**
		 * Paint the status circle from the bound int.
		 *
		 * Format ''update-status'' shows the circle when ''flag'' is
		 * greater than zero. Other formats use the ok, warn, and bad flags.
		 *
		 * @param row the bound row
		 * @param cell the status cell
		 * @param flag the current status int
		 * @return true when the circle is shown
		 */
		private bool sync_value(GLib.Object row, Gtk.Box cell, int flag)
		{
			var dot = (Gtk.Box) cell.get_first_child();
			dot.remove_css_class("status-ok");
			dot.remove_css_class("status-warn");
			dot.remove_css_class("status-bad");
			if (this.column.format == "update-status") {
				if (flag > 0) {
					dot.add_css_class("status-bad");
				}
				cell.tooltip_text = null;
				return flag > 0;
			}
			switch (flag) {
				case 1:
					dot.add_css_class("status-ok");
					break;

				case 2:
					dot.add_css_class("status-warn");
					break;

				case 0:
					dot.add_css_class("status-bad");
					break;

				default:
					break;
			}
			cell.tooltip_text = null;
			var tip_prop = row.get_class().find_property("tooltip-" + this.column.name);
			if (tip_prop == null || tip_prop.value_type != GLib.Type.STRING) {
				return flag == 0 || flag == 1 || flag == 2;
			}
			var tip_val = GLib.Value(GLib.Type.STRING);
			((GLib.Object) row).get_property(tip_prop.name, ref tip_val);
			var tip = tip_val.get_string();
			if (tip != null && tip != "") {
				cell.tooltip_text = tip;
			}
			return flag == 0 || flag == 1 || flag == 2;
		}
	}
}