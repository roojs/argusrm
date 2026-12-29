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

namespace Argus.Controller.Tab.Asset.Machine
{
	/**
	 * Tabbed detail pane shown under the Machines grid.
	 *
	 * Displays per-machine {@link Users}, the relevant package
	 * tab ({@link DebPackages}, {@link RpmPackages}, or
	 * {@link Programs}) for the selected machine's
	 * {@link Argus.Shared.OSQuery.SystemInfo.package_manager},
	 * {@link InterfaceAddresses}, {@link Storage}, and {@link Monitors}.
	 * Tabs lazy-load
	 * when visible for the current machine.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var detail = new Argus.Controller.Tab.Asset.Machine.Detail(window);
	 * detail.show_machine(machine);
	 * }}}
	 */
	public class Detail : Gtk.Box
	{
		/**
		 * Detail tab names. A marker reads and restores ''active-name''.
		 */
		public Adw.ToggleGroup group;
		private Adw.ViewStack stack;
		private Gtk.Box bar;
		private Adw.Toggle general_toggle;
		private Adw.Toggle users_toggle;
		private Adw.Toggle debian_toggle;
		private Adw.Toggle rpm_toggle;
		private Adw.Toggle windows_toggle;
		private Adw.Toggle interfaces_toggle;
		private Adw.Toggle storage_toggle;
		private General general;
		private Users users;
		private DebPackages debian;
		private RpmPackages rpm;
		private Programs windows;
		private InterfaceAddresses interfaces;
		private Storage storage;
		private int current_agent_id = 0;
		private Argus.Shared.OSQuery.PackageManager current_pm = Argus.Shared.OSQuery.PackageManager.UNKNOWN;
		private bool has_pm = false;
		/**
		 * True while {@link show_machine} rebuilds the package toggle.
		 *
		 * Intermediate ''active-name'' changes must not load tabs.
		 */
		private bool arranging = false;
		private Adw.Toggle monitors_toggle;
		private Monitors monitors;
		/**
		 * Stack child name to detail page.
		 */
		private Gee.HashMap<string, Argus.Controller.Tab.Base> pages;

		/**
		 * Build the per-machine tab switcher and stacked detail pages.
		 *
		 * @param window the controller window this detail pane belongs to
		 */
		public Detail(Argus.Controller.Window window)
		{
			Object(orientation: Gtk.Orientation.VERTICAL, spacing: 0);
			this.hexpand = true;
			this.vexpand = true;
			this.stack = new Adw.ViewStack() {
				hexpand = true,
				vexpand = true
			};
			this.group = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				homogeneous = true,
				hexpand = true
			};
			this.group.add_css_class("both");
			this.general = new General(window);
			this.stack.add_titled_with_icon(
				this.general, "general", "General", "dialog-information-symbolic");
			var general_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var general_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			general_row.append(new Gtk.Image.from_icon_name("dialog-information-symbolic"));
#if !ANDROID
			general_row.append(new Gtk.Label("General"));
#endif
			this.general_toggle = new Adw.Toggle() {
				name = "general",
				tooltip = "General",
				child = new Gtk.CenterBox() {
					center_widget = general_row,
					end_widget = general_spin,
					hexpand = true
				}
			};
			this.general.bind_property("refreshing", general_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.users = new Users(window);
			this.stack.add_titled_with_icon(
				this.users, "users", "Users", "system-users-symbolic");
			var users_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var users_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			users_row.append(new Gtk.Image.from_icon_name("system-users-symbolic"));
#if !ANDROID
			users_row.append(new Gtk.Label("Users"));
#endif
			this.users_toggle = new Adw.Toggle() {
				name = "users",
				tooltip = "Users",
				child = new Gtk.CenterBox() {
					center_widget = users_row,
					end_widget = users_spin,
					hexpand = true
				}
			};
			this.users.bind_property("refreshing", users_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.debian = new DebPackages(window);
			this.stack.add_titled_with_icon(
				this.debian, "debian", "Debian packages", "emblem-debian-symbolic");
			var debian_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var debian_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			debian_row.append(new Gtk.Image.from_icon_name("emblem-debian-symbolic"));
#if !ANDROID
			debian_row.append(new Gtk.Label("Debian packages"));
#endif
			this.debian_toggle = new Adw.Toggle() {
				name = "debian",
				tooltip = "Debian packages",
				child = new Gtk.CenterBox() {
					center_widget = debian_row,
					end_widget = debian_spin,
					hexpand = true
				}
			};
			this.debian.bind_property("refreshing", debian_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.rpm = new RpmPackages(window);
			this.stack.add_titled_with_icon(
				this.rpm, "rpm", "RPM packages", "application-x-rpm-symbolic");
			var rpm_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var rpm_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			rpm_row.append(new Gtk.Image.from_icon_name("application-x-rpm-symbolic"));
#if !ANDROID
			rpm_row.append(new Gtk.Label("RPM packages"));
#endif
			this.rpm_toggle = new Adw.Toggle() {
				name = "rpm",
				tooltip = "RPM packages",
				child = new Gtk.CenterBox() {
					center_widget = rpm_row,
					end_widget = rpm_spin,
					hexpand = true
				}
			};
			this.rpm.bind_property("refreshing", rpm_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.windows = new Programs(window);
			this.stack.add_titled_with_icon(
				this.windows, "windows", "Windows programs", "windows-symbolic");
			var windows_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var windows_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			windows_row.append(new Gtk.Image.from_icon_name("windows-symbolic"));
#if !ANDROID
			windows_row.append(new Gtk.Label("Windows programs"));
#endif
			this.windows_toggle = new Adw.Toggle() {
				name = "windows",
				tooltip = "Windows programs",
				child = new Gtk.CenterBox() {
					center_widget = windows_row,
					end_widget = windows_spin,
					hexpand = true
				}
			};
			this.windows.bind_property("refreshing", windows_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.interfaces = new InterfaceAddresses(window);
			this.stack.add_titled_with_icon(
				this.interfaces, "interfaces", "Interfaces", "network-wired-symbolic");
			var interfaces_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var interfaces_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			interfaces_row.append(new Gtk.Image.from_icon_name("network-wired-symbolic"));
#if !ANDROID
			interfaces_row.append(new Gtk.Label("Interfaces"));
#endif
			this.interfaces_toggle = new Adw.Toggle() {
				name = "interfaces",
				tooltip = "Interfaces",
				child = new Gtk.CenterBox() {
					center_widget = interfaces_row,
					end_widget = interfaces_spin,
					hexpand = true
				}
			};
			this.interfaces.bind_property("refreshing", interfaces_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.storage = new Storage(window);
			this.stack.add_titled_with_icon(
				this.storage, "storage", "Storage", "drive-harddisk-symbolic");
			var storage_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var storage_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			storage_row.append(new Gtk.Image.from_icon_name("drive-harddisk-symbolic"));
#if !ANDROID
			storage_row.append(new Gtk.Label("Storage"));
#endif
			this.storage_toggle = new Adw.Toggle() {
				name = "storage",
				tooltip = "Storage",
				child = new Gtk.CenterBox() {
					center_widget = storage_row,
					end_widget = storage_spin,
					hexpand = true
				}
			};
			this.storage.bind_property("refreshing", storage_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.monitors = new Monitors(window);
			this.stack.add_titled_with_icon(
				this.monitors, "monitors", "Monitors", "argus-monitors-symbolic");
			var monitors_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var monitors_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			monitors_row.append(new Gtk.Image.from_icon_name("argus-monitors-symbolic"));
#if !ANDROID
			monitors_row.append(new Gtk.Label("Monitors"));
#endif
			this.monitors_toggle = new Adw.Toggle() {
				name = "monitors",
				tooltip = "Monitors",
				child = new Gtk.CenterBox() {
					center_widget = monitors_row,
					end_widget = monitors_spin,
					hexpand = true
				}
			};
			this.monitors.bind_property("refreshing", monitors_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.pages = new Gee.HashMap<string, Argus.Controller.Tab.Base>();
			this.pages.set("general", this.general);
			this.pages.set("users", this.users);
			this.pages.set("debian", this.debian);
			this.pages.set("rpm", this.rpm);
			this.pages.set("windows", this.windows);
			this.pages.set("interfaces", this.interfaces);
			this.pages.set("storage", this.storage);
			this.pages.set("monitors", this.monitors);
			this.group.notify["active-name"].connect(() => {
				var name = this.group.active_name;
				if (name == null || name == "") {
					return;
				}
				this.stack.visible_child_name = name;
				if (this.arranging || this.current_agent_id < 1) {
					return;
				}
				if (this.pages.has_key(name)) {
					this.pages.get(name).load(this.current_agent_id);
				}
			});
			this.bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				margin_start = 12,
				margin_end = 12,
				margin_top = 4,
				margin_bottom = 4
			};
			this.bar.append(this.group);
			this.append(this.bar);
			this.append(this.stack);
		}

		/**
		 * Update visible detail tabs and load the active tab for
		 * ''machine''.
		 *
		 * @param machine selected row from the Machines grid
		 */
		public void show_machine(Argus.Shared.OSQuery.SystemInfo machine)
		{
			var agent_id = (int) machine.agent_id;
			if (agent_id < 1) {
				this.current_agent_id = 0;
				foreach (var page in this.pages.values) {
					page.dirty = true;
				}
				return;
			}
			this.current_agent_id = 0;
			foreach (var page in this.pages.values) {
				page.dirty = true;
			}
			this.arranging = true;
			var pm = machine.package_manager();
			if (this.has_pm && pm == this.current_pm) {
				this.arranging = false;
				this.current_agent_id = agent_id;
				var active = "general";
				if (this.group.active_name != null) {
					active = this.group.active_name;
				}
				this.stack.visible_child_name = active;
				if (this.pages.has_key(active)) {
					this.pages.get(active).load(this.current_agent_id);
				}
				return;
			}
			this.has_pm = true;
			this.current_pm = pm;
			var previous = "";
			if (this.group.active_name != null) {
				previous = this.group.active_name;
			}
			var pkg_tab = "";
			while (this.group.n_toggles > 0) {
				var toggle = this.group.get_toggle(0);
				if (toggle == null) {
					break;
				}
				this.group.remove(toggle);
			}
			this.group.add(this.general_toggle);
			this.group.add(this.users_toggle);
			switch (pm) {
				case Argus.Shared.OSQuery.PackageManager.APT:
					this.group.add(this.debian_toggle);
					pkg_tab = "debian";
					break;

				case Argus.Shared.OSQuery.PackageManager.DNF:
					this.group.add(this.rpm_toggle);
					pkg_tab = "rpm";
					break;

				case Argus.Shared.OSQuery.PackageManager.WIN:
					this.group.add(this.windows_toggle);
					pkg_tab = "windows";
					break;

				default:
					break;
			}
			this.group.add(this.interfaces_toggle);
			this.group.add(this.storage_toggle);
			this.group.add(this.monitors_toggle);
			var target = "general";
			switch (previous) {
				case "general":
				case "users":
				case "interfaces":
				case "storage":
				case "monitors":
					target = previous;
					break;

				case "debian":
				case "rpm":
				case "windows":
					if (pkg_tab != "") {
						target = pkg_tab;
					}
					break;

				default:
					break;
			}
			this.group.active_name = target;
			this.arranging = false;
			this.current_agent_id = agent_id;
			var shown = "general";
			if (this.group.active_name != null) {
				shown = this.group.active_name;
			}
			this.stack.visible_child_name = shown;
			if (this.pages.has_key(shown)) {
				this.pages.get(shown).load(this.current_agent_id);
			}
		}
	}
}
