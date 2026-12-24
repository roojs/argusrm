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
	 * Machine name cell for a monitoring list.
	 *
	 * A narrow window shows {@link Argus.Shared.SQT.MonitorState.view_machine}.
	 * A wide window shows an LXC guest as parent, jigsaw, then container.
	 *
	 * == Example ==
	 *
	 * {{{
	 * ColumnRenderer.types.set("machine-name", typeof(MachineName));
	 * }}}
	 */
	public class MachineName : ColumnRenderer
	{
		public static void register()
		{
			ColumnRenderer.types.set("machine-name", typeof(MachineName));
		}

		protected override void on_setup(Gtk.ListItem item)
		{
			var box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
			box.append(new Gtk.Label("") {
				xalign = 0
			});
			box.append(new Gtk.Image() {
				pixel_size = 16,
				visible = false
			});
			box.append(new Gtk.Label("") {
				xalign = 0,
				hexpand = true,
				ellipsize = Pango.EllipsizeMode.END
			});
			item.child = box;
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
			var box = (Gtk.Box) item.child;
			var host_label = (Gtk.Label) box.get_first_child();
			var kind_icon = (Gtk.Image) host_label.get_next_sibling();
			var name_label = (Gtk.Label) kind_icon.get_next_sibling();
			host_label.label = "";
			host_label.visible = false;
			kind_icon.icon_name = null;
			kind_icon.visible = false;
			var machine_text = "";
			int64 parent_id = 0;
			var host = "";
			var shown = "";
			if (row is Argus.Shared.SQT.MonitorState) {
				var state = (Argus.Shared.SQT.MonitorState) row;
				machine_text = state.view_machine;
				parent_id = state.view_parent_id;
				host = state.view_host;
				shown = state.view_name;
			} else {
				var asset = (Argus.Shared.SQV.MonitorAsset) row;
				machine_text = asset.view_machine;
				parent_id = asset.view_parent_id;
				host = asset.view_host;
				shown = asset.view_name;
			}
			name_label.label = machine_text;
			name_label.tooltip_text = machine_text != "" ? machine_text : null;
			if (this.page.window.is_narrow) {
				return;
			}
			if (parent_id == 0) {
				return;
			}
			host_label.label = host;
			host_label.visible = host != "";
#if ANDROID
			kind_icon.icon_name = "application-x-addon-symbolic";
#else
			kind_icon.icon_name = "application-x-addon";
#endif
			kind_icon.visible = true;
			name_label.label = shown;
			name_label.tooltip_text = machine_text != "" ? machine_text : shown;
		}
	}
}
