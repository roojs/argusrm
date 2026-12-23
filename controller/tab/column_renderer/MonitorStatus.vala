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
	 * Monitoring check status: dot, spinner while checking, tooltip from row.
	 */
	public class MonitorStatus : ColumnRenderer
	{
		public static void register()
		{
			ColumnRenderer.types.set("monitor-status", typeof(MonitorStatus));
		}

		protected override void on_setup(Gtk.ListItem item)
		{
			var monitor_dot = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				css_classes = { "status-dot" },
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				hexpand = true,
				visible = false
			};
			var monitor_cell = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true,
				vexpand = true
			};
			monitor_cell.append(monitor_dot);
			monitor_cell.append(new Adw.Spinner() {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				hexpand = true,
				visible = false
			});
			item.child = monitor_cell;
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
			var value_prop = row.get_class().find_property(name);
			if (value_prop == null) {
				return;
			}
			var prior = item.child.get_data<GLib.Binding>("argus-column-binding");
			if (prior != null) {
				prior.unbind();
			}
			item.child.set_data<GLib.Binding>("argus-column-binding", null);
			var cell = (Gtk.Box) item.child;
			var dot = (Gtk.Box) cell.get_first_child();
			var tooltip = "tooltip-" + name;
			cell.set_data("argus-column-binding", ((GLib.Object) row).bind_property(
				value_prop.name, cell.get_last_child(), "visible", GLib.BindingFlags.SYNC_CREATE,
				(link, from_value, ref to_value) => {
					var flag = (Argus.Shared.Monitoring.CheckStatus) from_value.get_enum();
					var css_class = flag.css_class();
					dot.visible = css_class != "";
					if (row is Argus.Shared.SQV.MonitorAsset) {
						css_class = flag.asset_class();
						dot.visible = true;
					}
					dot.css_classes = dot.visible ?
						new string[] { "status-dot", css_class } : new string[] { "status-dot" };
					var checking = flag == Argus.Shared.Monitoring.CheckStatus.CHECKING;
					to_value.set_boolean(checking);
					cell.tooltip_text = null;
					if (checking) {
						cell.tooltip_text = flag.label();
						return true;
					}
					var prop = row.get_class().find_property(tooltip);
					if (prop == null || prop.value_type != GLib.Type.STRING) {
						return true;
					}
					var tip = GLib.Value(GLib.Type.STRING);
					((GLib.Object) row).get_property(prop.name, ref tip);
					var text = tip.get_string();
					if (text == null || text == "") {
						return true;
					}
					cell.tooltip_text = text;
					return true;
				}));
		}
	}
}