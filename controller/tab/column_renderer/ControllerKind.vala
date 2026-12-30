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
	 * Agent / Controller registration kind column.
	 *
	 * A narrow screen shows A or C. The tooltip is the full word.
	 * This window's row uses ''argus-this-controller'': a pill with the
	 * full kind on a wide window, or ''argus-this-controller-letter''
	 * for a fixed circle on a narrow window.
	 * Other rows on a narrow window use a circle as well: dark grey
	 * while the machine is offline, blue while it is online.
	 */
	public class ControllerKind : ColumnRenderer
	{
		public static void register()
		{
			ColumnRenderer.types.set("controller-kind", typeof(ControllerKind));
		}

		protected override void on_setup(Gtk.ListItem item)
		{
			var attrs = new Pango.AttrList();
			attrs.insert(Pango.attr_weight_new(Pango.Weight.SEMIBOLD));
			item.child = new Gtk.Label("") {
				xalign = 0,
				hexpand = true,
				ellipsize = Pango.EllipsizeMode.END,
				attributes = this.header_column ? attrs : null
			};
		}

		protected override void on_bind(Gtk.ListItem item)
		{
			var row = (GLib.Object) item.item;
			var kind_label = item.child as Gtk.Label;
			if (row == null || kind_label == null) {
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
			if (prop == null) {
				return;
			}
			var value = GLib.Value(prop.value_type);
			((GLib.Object) row).get_property(this.column.name, ref value);
			var shown = "";
			if (prop.value_type.is_enum()) {
				shown = value.get_enum().to_string();
			} else {
				shown = value.get_string();
			}
			if (shown == null) {
				shown = "";
			}
			var window = this.page.get_root() as Argus.Controller.Window;
			kind_label.remove_css_class("argus-this-controller");
			kind_label.remove_css_class("argus-this-controller-letter");
			kind_label.remove_css_class("argus-kind-letter");
			kind_label.remove_css_class("argus-kind-offline");
			kind_label.remove_css_class("argus-kind-online");
			kind_label.tooltip_text = shown != "" ? shown : null;
			var letter = "";
			if (shown == "Controller") {
				letter = "C";
			} else if (shown == "Agent") {
				letter = "A";
			} else if (shown.length > 0) {
				letter = shown.substring(0, 1);
			}
			var mine = this.page.grid.get_data<string>(
				"argus-controller-fingerprint");
			var fp_val = GLib.Value(GLib.Type.STRING);
			row.get_property("fingerprint", ref fp_val);
			var is_mine = mine != null && mine != ""
				&& fp_val.get_string() == mine;
			if (is_mine) {
				var narrow = window != null && window.is_narrow;
				kind_label.hexpand = false;
				kind_label.vexpand = false;
				kind_label.valign = Gtk.Align.CENTER;
				kind_label.xalign = (float) 0.5;
				kind_label.yalign = (float) 0.5;
				kind_label.add_css_class("argus-this-controller");
				kind_label.label = narrow ? letter : shown;
				kind_label.halign = narrow ? Gtk.Align.CENTER : Gtk.Align.START;
				kind_label.width_request = narrow ? 24 : -1;
				kind_label.height_request = narrow ? 24 : -1;
				if (narrow) {
					kind_label.add_css_class("argus-this-controller-letter");
				}
				return;
			}
			kind_label.width_request = -1;
			kind_label.height_request = -1;
			kind_label.hexpand = true;
			kind_label.vexpand = false;
			if (window == null || !window.is_narrow) {
				kind_label.label = shown;
				kind_label.xalign = 0;
				kind_label.halign = Gtk.Align.START;
				kind_label.valign = Gtk.Align.CENTER;
				return;
			}
			var online = false;
			var status_prop = row.get_class().find_property("connection-status");
			if (status_prop != null) {
				var status_val = GLib.Value(status_prop.value_type);
				row.get_property("connection-status", ref status_val);
				online = ((Argus.Shared.ConnectionStatus) status_val.get_enum()).is_connected();
			}
			kind_label.label = letter;
			kind_label.hexpand = false;
			kind_label.xalign = (float) 0.5;
			kind_label.yalign = (float) 0.5;
			kind_label.halign = Gtk.Align.CENTER;
			kind_label.valign = Gtk.Align.CENTER;
			kind_label.width_request = 24;
			kind_label.height_request = 24;
			kind_label.add_css_class("argus-kind-letter");
			kind_label.add_css_class(online ? "argus-kind-online" : "argus-kind-offline");
		}
	}
}
