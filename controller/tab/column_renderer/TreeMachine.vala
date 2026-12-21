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
	 * Machines computer name: expander and jigsaw when kind is LXC or virtual machine.
	 */
	public class TreeMachine : ColumnRenderer
	{
		public static void register()
		{
			ColumnRenderer.types.set("tree-machine", typeof(TreeMachine));
		}

		protected override void on_setup(Gtk.ListItem item)
		{
			var attrs = new Pango.AttrList();
			attrs.insert(Pango.attr_weight_new(Pango.Weight.SEMIBOLD));
			var kind_icon = new Gtk.Image() {
				valign = Gtk.Align.CENTER,
				pixel_size = 16,
				visible = false
			};
			var name_label = new Gtk.Label("") {
				xalign = 0,
				hexpand = true,
				ellipsize = Pango.EllipsizeMode.END,
				attributes = this.header_column ? attrs : null
			};
			var row_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
			row_box.append(kind_icon);
			row_box.append(name_label);
			item.child = new Gtk.TreeExpander() {
				indent_for_depth = true,
				indent_for_icon = false,
				child = row_box
			};
			item.child.set_data("argus-grid-row", item);
		}

		protected override void on_bind(Gtk.ListItem item)
		{
			var row = (GLib.Object) item.item;
			if (item.child == null || row == null) {
				return;
			}
			var expander = (Gtk.TreeExpander) item.child;
			var row_box = (Gtk.Box) expander.child;
			var kind_icon = (Gtk.Image) row_box.get_first_child();
			var name_label = (Gtk.Label) kind_icon.get_next_sibling();
			if (row is Gtk.TreeListRow) {
				var list_row = (Gtk.TreeListRow) row;
				expander.list_row = list_row;
				expander.hide_expander = !list_row.expandable;
				if (list_row.item == null) {
					return;
				}
				row = list_row.item;
			} else {
				expander.hide_expander = true;
			}
			if (!(row is Argus.Shared.OSQuery.SystemInfo)) {
				return;
			}
			var machine = (Argus.Shared.OSQuery.SystemInfo) row;
			var shown_name = machine.view_computer_name;
			var kind_text = machine.kind;
			this.delete_me_when_no_server_older_than_0_1_152(ref kind_text, machine);
			var guest_kind = kind_text == "LXC" || kind_text == "virtual machine";
			if (guest_kind) {
#if ANDROID
				kind_icon.icon_name = "application-x-addon-symbolic";
#else
				kind_icon.icon_name = "application-x-addon";
#endif
				kind_icon.tooltip_text = kind_text;
				kind_icon.visible = true;
			} else {
				kind_icon.icon_name = null;
				kind_icon.tooltip_text = null;
				kind_icon.visible = false;
			}
			name_label.label = shown_name;
			name_label.tooltip_text = shown_name != "" ? shown_name : null;
		}

		/*
		 * DELETE ME when no deployed server is older than 0.1.152.
		 *
		 * Old ''SystemInfo.list'' omits ''kind'' on the wire. The store
		 * patches from ''Agent.list''. Infer LXC for display when kind
		 * is still empty after that patch.
		 */
		private void delete_me_when_no_server_older_than_0_1_152(
			ref string kind_text,
			Argus.Shared.OSQuery.SystemInfo machine
		) {
			var app = GLib.Application.get_default() as Argus.Controller.Application;
			if (app == null) {
				return;
			}
			var live = app.rpc as Argus.Controller.Session;
			if (live == null || live.greeted.compare("0.1.152", 3) >= 0) {
				return;
			}
			if (kind_text == "" && machine.parent_id != 0) {
				kind_text = "LXC";
			}
		}
	}
}