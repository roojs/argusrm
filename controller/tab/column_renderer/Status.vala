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
			var name = this.column.name;
			var prop = row.get_class().find_property(name);
			if (prop == null || prop.value_type != GLib.Type.INT) {
				return;
			}
			var value = GLib.Value(GLib.Type.INT);
			((GLib.Object) row).get_property(prop.name, ref value);
			var flag = value.get_int();
			var cell = (Gtk.Box) item.child;
			var dot = (Gtk.Box) cell.get_first_child();
			dot.remove_css_class("status-ok");
			dot.remove_css_class("status-warn");
			dot.remove_css_class("status-bad");
			if (this.column.format == "update-status") {
				dot.visible = flag > 0;
				if (flag > 0) {
					dot.add_css_class("status-bad");
				}
				cell.tooltip_text = null;
				return;
			}
			dot.visible = flag == 0 || flag == 1 || flag == 2;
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
			var tip_prop = row.get_class().find_property("tooltip-" + name);
			if (tip_prop == null || tip_prop.value_type != GLib.Type.STRING) {
				return;
			}
			var tip_val = GLib.Value(GLib.Type.STRING);
			((GLib.Object) row).get_property(tip_prop.name, ref tip_val);
			var tip = tip_val.get_string();
			if (tip != null && tip != "") {
				cell.tooltip_text = tip;
			}
		}
	}
}