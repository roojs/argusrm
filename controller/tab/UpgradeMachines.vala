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

namespace Argus.Controller.Tab
{
	/**
	 * Filtered machine list for package management.
	 *
	 * {@link Argus.Controller.Store.UpgradeMachines} is the list.
	 * {@link Argus.Controller.Filters.Upgrade} keeps one kind and the
	 * search text. A tick writes
	 * {@link Argus.Shared.OSQuery.SystemInfo.picked} and
	 * {@link Argus.Controller.Store.UpgradeMachines.picked}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.UpgradeMachines();
	 * page.store.fill(machines);
	 * }}}
	 */
	public class UpgradeMachines : Argus.Controller.Tab.Base
	{
		public Argus.Controller.Store.UpgradeMachines store { get; private set; }
		public Argus.Controller.Filters.Upgrade filter { get; private set; }
		public Gtk.FilterListModel listed { get; private set; }
		public Gtk.SearchEntry search;
		public Gtk.Button select_all;
		public Adw.ToggleGroup platforms;
		/**
		 * Debian and RPM buttons. Hidden when the list has only one kind.
		 */
		public Gtk.Box kinds;
		/**
		 * Search and Select all.
		 */
		public Gtk.Box bar;
		public bool filling = false;
		private Gtk.Label empty_label;
		private Gtk.Stack body;

		/**
		 * Build the kind buttons, search, and the machine grid.
		 */
		public UpgradeMachines()
		{
			base("upgrade_machine", "view-computer-name");
			this.store = new Argus.Controller.Store.UpgradeMachines();
			this.filter = new Argus.Controller.Filters.Upgrade();
			this.listed = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.column_grid(this.listed);
			this.platforms = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				homogeneous = true,
				hexpand = true
			};
			this.platforms.add_css_class("both");
			var debian_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			debian_row.append(new Gtk.Image.from_icon_name("emblem-debian-symbolic"));
			debian_row.append(new Gtk.Label("Debian packages"));
			this.platforms.add(new Adw.Toggle() {
				name = "deb",
				child = new Gtk.CenterBox() {
					center_widget = debian_row,
					hexpand = true
				}
			});
			var rpm_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			rpm_row.append(new Gtk.Image.from_icon_name("application-x-rpm-symbolic"));
			rpm_row.append(new Gtk.Label("RPM packages"));
			this.platforms.add(new Adw.Toggle() {
				name = "rpm",
				child = new Gtk.CenterBox() {
					center_widget = rpm_row,
					hexpand = true
				}
			});
			this.kinds = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				margin_start = 12,
				margin_end = 12,
				margin_top = 12,
				margin_bottom = 4
			};
			this.kinds.append(this.platforms);
			this.search = new Gtk.SearchEntry() {
				placeholder_text = "Search machines or users",
				hexpand = true
			};
			this.select_all = new Gtk.Button.with_label("Select all") {
				halign = Gtk.Align.END
			};
			this.empty_label = new Gtk.Label("No Debian machines") {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				wrap = true
			};
			this.body = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.NONE,
				margin_start = 16,
				margin_end = 16
			};
			this.body.add_named(this.overlay, "list");
			this.body.add_named(this.empty_label, "empty");
			this.body.visible_child_name = "empty";
			this.bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_start = 16,
				margin_end = 16
			};
			this.bar.append(this.search);
			this.bar.append(this.select_all);
			this.content.append(this.kinds);
			this.content.append(this.bar);
			this.content.append(this.body);
			this.toggle_changed.connect((row, column, active) => {
				if (column != "picked") {
					return;
				}
				var machine = (Argus.Shared.OSQuery.SystemInfo) row;
				machine.picked = active;
				var agent_id = (int) machine.agent_id;
				if (active) {
					this.store.picked.set(agent_id, machine);
				}
				if (!active) {
					this.store.picked.unset(agent_id);
				}
				this.store.notify_property("picked");
			});
			this.search.search_changed.connect(() => {
				this.filter.search = this.search.text;
			});
			this.platforms.notify["active-name"].connect(() => {
				if (this.filling) {
					return;
				}
				if (this.platforms.active_name == null || this.platforms.active_name == "") {
					return;
				}
				this.filter.kind = this.platforms.active_name;
			});
			this.select_all.clicked.connect(() => {
				var picked_listed = 0;
				foreach (var row in this.store.picked.values) {
					if (!this.filter.match(row)) {
						continue;
					}
					picked_listed++;
				}
				var all = this.listed.get_n_items() > 0 &&
					picked_listed == (int) this.listed.get_n_items();
				for (var i = (uint) 0; i < this.listed.get_n_items(); i++) {
					var row = (Argus.Shared.OSQuery.SystemInfo) this.listed.get_item(i);
					row.picked = !all;
					if (!all) {
						this.store.picked.set((int) row.agent_id, row);
						continue;
					}
					this.store.picked.unset((int) row.agent_id);
				}
				this.store.notify_property("picked");
			});
			this.listed.items_changed.connect((position, removed, added) => {
				this.empty_label.label = "No Debian machines";
				if (this.filter.kind == "rpm") {
					this.empty_label.label = "No RPM machines";
				}
				if (this.filter.search.strip() != "") {
					this.empty_label.label = "No machines";
				}
				var picked_listed = 0;
				foreach (var row in this.store.picked.values) {
					if (!this.filter.match(row)) {
						continue;
					}
					picked_listed++;
				}
				this.select_all.label = "Select all";
				if (this.listed.get_n_items() > 0 &&
					picked_listed == (int) this.listed.get_n_items()) {
					this.select_all.label = "Select none";
				}
				if (this.listed.get_n_items() < 1) {
					this.body.visible_child_name = "empty";
					return;
				}
				this.body.visible_child_name = "list";
			});
			this.store.notify["picked"].connect(() => {
				var picked_listed = 0;
				foreach (var row in this.store.picked.values) {
					if (!this.filter.match(row)) {
						continue;
					}
					picked_listed++;
				}
				this.select_all.label = "Select all";
				if (this.listed.get_n_items() > 0 &&
					picked_listed == (int) this.listed.get_n_items()) {
					this.select_all.label = "Select none";
				}
			});
		}
	}
}
