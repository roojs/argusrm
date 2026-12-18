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
	 * Fleet software Installed count; wide window opens Status dialog.
	 */
	public class InstalledStatus : ColumnRenderer
	{
		public static void register()
		{
			ColumnRenderer.types.set("installed-status", typeof(InstalledStatus));
		}

		protected override void setup_cell(Gtk.ListItem item)
		{
			var button = new Gtk.Button() {
				halign = Gtk.Align.END,
				hexpand = true,
				css_classes = { "flat" },
				tooltip_text = "Installation status"
			};
			var motion = new Gtk.EventControllerMotion();
			motion.enter.connect(() => {
				var window = this.page.get_root() as Argus.Controller.Window;
				if (window == null || window.is_narrow) {
					return;
				}
				button.set_cursor(new Gdk.Cursor.from_name(
					"text-x-generic", null));
			});
			motion.leave.connect(() => {
				button.set_cursor(null);
			});
			button.add_controller(motion);
			button.clicked.connect(() => {
				if (item.item != null) {
					this.page.action_confirmed((GLib.Object) item.item);
				}
			});
			item.child = button;
		}

		protected override void bind_cell(Gtk.ListItem item)
		{
			var row = item.item as GLib.Object;
			var button = item.child as Gtk.Button;
			if (row == null || button == null) {
				return;
			}
			var window = this.page.get_root() as Argus.Controller.Window;
			if (window != null && window.is_narrow) {
				button.visible = false;
				return;
			}
			button.visible = true;
			var val = GLib.Value(GLib.Type.INT);
			row.get_property("installed", ref val);
			button.label = val.get_int().to_string();
		}
	}
}