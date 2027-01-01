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

namespace Argus.Controller.Dialog
{
	/**
	 * Update or upgrade Debian and RPM machines.
	 *
	 * Update on the Machines filter bar opens this. The title
	 * is Package management. The body is
	 * {@link Argus.Controller.Tab.UpgradeMachines}. The header
	 * shows Update selected and Upgrade selected on the left, and
	 * the standard close on the right. After either queues a task,
	 * the dialog closes and Tasks opens.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var dialog = new Argus.Controller.Dialog.Upgrade(app);
	 * dialog.open(window, machines);
	 * }}}
	 */
	public class Upgrade : Adw.Dialog
	{
		public Argus.Controller.Application app;
		private Argus.Controller.Tab.UpgradeMachines page;
		private Argus.Controller.Store.TaskTarget tasks;
		private Gtk.Button update;
		private Gtk.Button upgrade;
		private Adw.ToastOverlay toasts;
		private Argus.Controller.Window host;
		/**
		 * True while this dialog is on screen.
		 */
		public bool showing { get; private set; default = false; }

		/**
		 * @param app the controller process
		 */
		public Upgrade(Argus.Controller.Application app)
		{
			Object(
				title: "Package management",
				content_width: 880,
				content_height: 520,
				can_close: true
			);
			this.app = app;
			this.page = new Argus.Controller.Tab.UpgradeMachines(this.app.window);
			this.tasks = new Argus.Controller.Store.TaskTarget(app);
			this.update = new Gtk.Button.with_label("Update selected") {
				sensitive = false
			};
			this.upgrade = new Gtk.Button.with_label("Upgrade selected") {
				sensitive = false,
				visible = false
			};
			var header = new Adw.HeaderBar() {
				show_start_title_buttons = false,
				show_end_title_buttons = true,
				title_widget = new Adw.WindowTitle("Package management", "")
			};
			header.pack_start(this.update);
			header.pack_start(this.upgrade);
			var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0);
			box.append(header);
			box.append(this.page);
			this.toasts = new Adw.ToastOverlay() {
				child = box
			};
			this.child = this.toasts;
			this.page.store.notify["picked"].connect(() => {
				var picked_any = false;
				var upgrade_picked = false;
				foreach (var row in this.page.store.picked.values) {
					if (!this.page.filter.match(row)) {
						continue;
					}
					picked_any = true;
					if (row.pkgs_status == 0) {
						upgrade_picked = true;
					}
				}
				this.update.sensitive = picked_any;
				this.upgrade.sensitive = upgrade_picked;
			});
			this.page.listed.items_changed.connect((position, removed, added) => {
				var upgrade_any = false;
				foreach (var row in this.page.store.items) {
					if (!this.page.filter.match(row)) {
						continue;
					}
					if (row.pkgs_status != 0) {
						continue;
					}
					upgrade_any = true;
					break;
				}
				this.upgrade.visible = upgrade_any;
				this.update.add_css_class("suggested-action");
				this.upgrade.remove_css_class("suggested-action");
				if (upgrade_any) {
					this.update.remove_css_class("suggested-action");
					this.upgrade.add_css_class("suggested-action");
				}
				var picked_any = false;
				var upgrade_picked = false;
				foreach (var row in this.page.store.picked.values) {
					if (!this.page.filter.match(row)) {
						continue;
					}
					picked_any = true;
					if (row.pkgs_status == 0) {
						upgrade_picked = true;
					}
				}
				this.update.sensitive = picked_any;
				this.upgrade.sensitive = upgrade_picked;
			});
			this.update.clicked.connect(() => {
				var ids = new Gee.ArrayList<int>();
				foreach (var row in this.page.store.picked.values) {
					if (!this.page.filter.match(row)) {
						continue;
					}
					ids.add((int) row.agent_id);
					row.picked = false;
				}
				foreach (var id in ids) {
					this.page.store.picked.unset(id);
				}
				this.page.store.notify_property("picked");
				switch (this.page.filter.kind) {
					case "deb":
						this.tasks.run_script("linux", "apt", "update", ids);
						break;

					case "rpm":
						this.tasks.run_script("linux", "dnf", "update", ids);
						break;
				}
			});
			this.upgrade.clicked.connect(() => {
				var ids = new Gee.ArrayList<int>();
				foreach (var row in this.page.store.picked.values) {
					if (!this.page.filter.match(row) || row.pkgs_status != 0) {
						continue;
					}
					ids.add((int) row.agent_id);
					row.picked = false;
				}
				foreach (var id in ids) {
					this.page.store.picked.unset(id);
				}
				this.page.store.notify_property("picked");
				switch (this.page.filter.kind) {
					case "deb":
						this.tasks.run_script("linux", "apt", "upgrade", ids);
						break;

					case "rpm":
						this.tasks.run_script("linux", "dnf", "upgrade", ids);
						break;
				}
			});
			this.tasks.failed.connect((heading, message) => {
				if (!this.showing) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.tasks.submitted.connect((count, target_id) => {
				if (!this.showing) {
					return;
				}
				this.close();
				var index = 0;
				var place = this.host.tabs.places.get_row_at_index(index);
				while (place != null) {
					if (place.name == "tasks") {
						this.host.tabs.places.select_row(place);
						break;
					}
					index++;
					place = this.host.tabs.places.get_row_at_index(index);
				}
				if (count != 1 || target_id < 1) {
					return;
				}
				this.host.tasks_page.focus_id = target_id;
			});
			this.closed.connect(() => {
				this.showing = false;
			});
		}

		/**
		 * Show Debian and RPM machines from ''machines'' that have a
		 * software update waiting. Show all on the page keeps every
		 * machine of the chosen kind.
		 *
		 * @param parent controller window the dialog is attached to
		 * @param machines rows already loaded on the Machines list
		 */
		public void open(
			Argus.Controller.Window parent,
			Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo> machines
		) {
			if (this.showing) {
				return;
			}
			this.host = parent;
			this.page.store.fill(machines);
			var first = "deb";
			var deb_count = 0;
			var rpm_count = 0;
			var total = this.page.store.get_n_items();
			for (var i = (uint) 0; i < total; i++) {
				var row = (Argus.Shared.OSQuery.SystemInfo) this.page.store.get_item(i);
				switch (row.package_manager()) {
					case Argus.Shared.OSQuery.PackageManager.APT:
						deb_count++;
						break;

					case Argus.Shared.OSQuery.PackageManager.DNF:
						rpm_count++;
						break;
				}
			}
			if (deb_count < 1 && rpm_count > 0) {
				first = "rpm";
			}
			this.page.kinds.visible = deb_count > 0 && rpm_count > 0;
			this.page.bar.margin_top = 12;
			if (this.page.kinds.visible) {
				this.page.bar.margin_top = 0;
			}
			this.page.search.text = "";
			this.page.search_toggle.active = false;
			this.page.search_bar.search_mode_enabled = false;
			this.page.show_all.active = false;
			this.page.select_all.label = "Select all";
			this.page.filling = true;
			this.page.platforms.active_name = first;
			this.page.filling = false;
			this.page.filter.search = "";
			this.page.filter.kind = first;
			this.page.filter.show_all = false;
			this.showing = true;
			this.present(parent);
		}
	}
}
