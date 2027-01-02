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

namespace Argus.Controller
{
	/**
	 * Sidebar places for {@link Window}.
	 *
	 * The scrolling rows are the places. Agent / Controller
	 * registration and Settings are separate rows pinned to the
	 * bottom, drawn over
	 * the list, so a long list slides underneath them. A bottom
	 * margin on the list keeps the last place from staying hidden
	 * under those rows. {@link chosen} is the place to show on the
	 * right. The first place is selected when the list is shown,
	 * including when that page is empty.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var tabs = new Argus.Controller.TabList();
	 * tabs.chosen.connect((key, title) => {
	 *     pages.visible_child_name = key;
	 * });
	 * }}}
	 */
	public class TabList : Gtk.Box
	{
		/**
		 * Page names, in sidebar order. Agent / Controller
		 * registration and Settings are pinned under these.
		 */
		public string[] keys = {
			"companies",
			"company-dashboard",
			"assets",
			"monitoring",
			"tasks",
			"distributables",
			"repositories",
			"scripts"
		};
		/**
		 * Place rows. The first row is Companies overview.
		 */
		internal Gtk.ListBox places;
		internal Gtk.ListBoxRow tasks_row { get; private set; }
		private Gtk.ListBox? settings_list;
		private Gtk.ListBoxRow? registration_row;
		private Gtk.ListBoxRow? rdp_row;
		/**
		 * Header text for {@link keys}, in the same order.
		 */
		public string[] titles = {
			"Companies overview",
			"Company Dashboard",
			"Assets",
			"Monitoring",
			"Tasks",
			"Distributables",
			"Repositories",
			"Scripts"
		};
		/**
		 * The place the user picked.
		 *
		 * @param key page name, ''agents'' or ''settings'' for a
		 * bottom row
		 * @param title header text
		 */
		public signal void chosen(string key, string title);

		/**
		 * Build the place list and the pinned bottom rows.
		 */
		public TabList()
		{
			Object(orientation: Gtk.Orientation.VERTICAL, spacing: 0);
			this.hexpand = true;
			this.vexpand = true;
			this.places = new Gtk.ListBox() {
				selection_mode = Gtk.SelectionMode.SINGLE,
				activate_on_single_click = true,
				css_classes = { "navigation-sidebar" },
				vexpand = true,
				hexpand = true
			};
			var list = this.places;
			for (var i = 0; i < this.keys.length; i++) {
				var row = new Gtk.ListBoxRow();
				row.child = new Gtk.Label(this.titles[i]) {
					xalign = 0,
					margin_top = 6,
					margin_bottom = 6,
					margin_start = 12,
					margin_end = 12
				};
				row.name = this.keys[i];
				list.append(row);
				if (row.name == "tasks") {
					this.tasks_row = row;
				}
			}
			var scroll = new Gtk.ScrolledWindow() {
				child = list,
				vexpand = true,
				hexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			};
			var overlay = new Gtk.Overlay() {
				hexpand = true,
				vexpand = true
			};
			overlay.child = scroll;
			this.settings_list = new Gtk.ListBox() {
				selection_mode = Gtk.SelectionMode.SINGLE,
				activate_on_single_click = true,
				css_classes = { "navigation-sidebar" },
				hexpand = true
			};
			this.registration_row = new Gtk.ListBoxRow();
			var registration_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 6,
				margin_bottom = 6,
				margin_start = 12,
				margin_end = 12
			};
			registration_box.append(new Gtk.Image.from_icon_name(
				"system-users-symbolic"));
			registration_box.append(new Gtk.Label(
				"Agent / Controller registration") {
				xalign = 0,
				hexpand = true,
				ellipsize = Pango.EllipsizeMode.END
			});
			this.registration_row.child = registration_box;
			this.registration_row.name = "registration";
			this.settings_list.append(this.registration_row);
			var settings_row = new Gtk.ListBoxRow();
			var settings_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 6,
				margin_bottom = 6,
				margin_start = 12,
				margin_end = 12
			};
			settings_box.append(new Gtk.Image.from_icon_name("preferences-system-symbolic"));
			settings_box.append(new Gtk.Label("Switch company") {
				xalign = 0,
				hexpand = true
			});
			settings_row.child = settings_box;
			settings_row.name = "settings";
			this.settings_list.append(settings_row);
			var settings_bar = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				valign = Gtk.Align.END,
				hexpand = true,
				css_classes = { "tab-list-settings" }
			};
			settings_bar.append(this.settings_list);
			overlay.add_overlay(settings_bar);
			this.append(overlay);
			list.row_selected.connect((row) => {
				if (row == null) {
					return;
				}
				this.settings_list.unselect_all();
				this.chosen(row.name, ((Gtk.Label) row.child).label);
			});
			this.settings_list.row_selected.connect((row) => {
				if (row == null) {
					return;
				}
				list.unselect_all();
				switch (row.name) {
					case "registration":
						this.chosen("registration",
							"Agent / Controller registration");
						break;

					default:
						this.chosen("settings", "Switch company");
						break;
				}
			});
			list.row_activated.connect((row) => {
				if (row == list.get_selected_row()) {
					this.chosen(row.name, ((Gtk.Label) row.child).label);
				}
			});
			this.settings_list.row_activated.connect((row) => {
				if (row != this.settings_list.get_selected_row()) {
					return;
				}
				switch (row.name) {
					case "registration":
						this.chosen("registration",
							"Agent / Controller registration");
						break;

					default:
						this.chosen("settings", "Switch company");
						break;
				}
			});
			settings_bar.map.connect(() => {
				GLib.Idle.add(() => {
					var height = settings_bar.get_height();
					if (height > 0) {
						list.margin_bottom = height;
					}
					return false;
				});
			});
			var opened = false;
			list.map.connect(() => {
				if (opened) {
					return;
				}
				opened = true;
				GLib.Idle.add(() => {
					var opener = list.get_row_at_index(0);
					if (opener == null) {
						return false;
					}
					list.select_row(opener);
					return false;
				});
			});
		}

		/**
		 * Show RDP under Assets and select it.
		 *
		 * A row that is already there is only selected.
		 */
		public void show_rdp()
		{
			if (this.rdp_row != null) {
				this.places.select_row(this.rdp_row);
				return;
			}
			var row = new Gtk.ListBoxRow();
			row.child = new Gtk.Label("RDP") {
				xalign = 0,
				margin_top = 6,
				margin_bottom = 6,
				margin_start = 12,
				margin_end = 12
			};
			row.name = "rdp";
			this.places.insert(row, 3);
			this.rdp_row = row;
			this.places.select_row(row);
		}

		/**
		 * Remove the RDP row.
		 *
		 * When that row was selected, Assets is selected.
		 */
		public void hide_rdp()
		{
			if (this.rdp_row == null) {
				return;
			}
			var selected = this.places.get_selected_row() == this.rdp_row;
			var row = this.rdp_row;
			this.rdp_row = null;
			this.places.remove(row);
			if (!selected) {
				return;
			}
			this.places.select_row(this.places.get_row_at_index(2));
		}

		/**
		 * Select Agent / Controller registration in the sidebar.
		 */
		public void select_registration()
		{
			if (this.settings_list == null || this.registration_row == null) {
				return;
			}
			this.places.unselect_all();
			this.settings_list.select_row(this.registration_row);
			this.chosen("registration",
				"Agent / Controller registration");
		}

		/**
		 * Select a sidebar place by its page name.
		 *
		 * Registration and Switch company live on the pinned
		 * list. Every other name is a scrolling place.
		 *
		 * @param key page name, such as ''assets'' or ''settings''
		 */
		public void select_key(string key)
		{
			if (this.settings_list != null) {
				for (var i = 0; ; i++) {
					var row = this.settings_list.get_row_at_index(i);
					if (row == null) {
						break;
					}
					if (row.name != key) {
						continue;
					}
					this.places.unselect_all();
					this.settings_list.select_row(row);
					return;
				}
			}
			for (var i = 0; ; i++) {
				var row = this.places.get_row_at_index(i);
				if (row == null) {
					return;
				}
				if (row.name != key) {
					continue;
				}
				if (this.settings_list != null) {
					this.settings_list.unselect_all();
				}
				this.places.select_row(row);
				return;
			}
		}
	}
}
