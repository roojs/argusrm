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
	 * Settings page.
	 *
	 * Lists each saved company, then Demo Mode.
	 *
	 * Connect and Add a connection open {@link Dialog.Bootstrap}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Settings(window);
	 * stack.add_named(page, "settings");
	 * }}}
	 */
	public class Settings : Adw.PreferencesPage
	{
		/**
		 * Controller window this page belongs to.
		 */
		public Argus.Controller.Window window;
		private Adw.PreferencesGroup companies;

		/**
		 * Build the Companies group for one open window.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Settings(Argus.Controller.Window window)
		{
			this.window = window;
			this.hexpand = true;
			this.vexpand = true;
			this.companies = new Adw.PreferencesGroup() {
				title = "Companies"
			};
			var servers = this.companies;
			var saved = new Gee.ArrayList<Argus.Controller.SQT.Server>();
			var broken = false;
			try {
				var store = new Argus.Controller.Store.Server(this.window.app);
				saved = store.list();
			} catch (GLib.Error e) {
				broken = true;
			}
			if (broken) {
				servers.description = "The saved connections could not be read.";
			}
			var live_name = this.window.server.name;
			for (var i = 0; i < saved.size; i++) {
				var row = saved.get(i);
				if (row.name == "") {
					continue;
				}
				var server_name = row.name;
				var open = server_name != "" && server_name == live_name;
				var server = new Adw.ExpanderRow() {
					title = row.title,
					subtitle_lines = 1,
					name = server_name
				};
				if (row.addresses_subtitle != "") {
					server.subtitle = row.addresses_subtitle;
					server.tooltip_text = row.addresses_subtitle;
				}
				var name_entry = new Adw.EntryRow() {
					title = "Company name"
				};
				name_entry.text = row.default_display_name();
				if (open) {
					name_entry.text = row.default_display_name(this.window.host);
				}
				var saved_row = row;
				var list_row = server;
				var row_open = open;
				name_entry.changed.connect(() => {
					var text = name_entry.text.strip();
					if (text == "") {
						return;
					}
					saved_row.hostname = text;
					if (row_open) {
						this.window.server.hostname = text;
					}
					try {
						saved_row.save(this.window.app.client_db);
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
						return;
					}
					list_row.title = text;
				});
				server.add_row(name_entry);
				if (open) {
					server.expanded = true;
					server.add_prefix(new Gtk.Label("●") {
						valign = Gtk.Align.CENTER,
						css_classes = { "server-current" }
					});
					var open_actions = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
						margin_top = 6,
						margin_bottom = 6,
						margin_start = 12,
						margin_end = 12,
						hexpand = true
					};
					var disconnect = new Argus.Controller.Widget.HoldButton() {
						icon_name = "system-log-out-symbolic",
						label = "Deregister and disconnect",
						hexpand = true
					};
					disconnect.tooltip_text = "Press and hold to deregister";
					disconnect.confirmed.connect(() => {
						this.window.activate_action("win.deregister", null);
					});
					open_actions.append(disconnect);
					server.add_row(open_actions);
					servers.add(server);
					continue;
				}
				var actions = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					margin_top = 6,
					margin_bottom = 6,
					margin_start = 12,
					margin_end = 12,
					hexpand = true
				};
				var remove = new Argus.Controller.Widget.HoldButton() {
					icon_name = "user-trash-symbolic",
					label = "Remove",
					hexpand = true
				};
				remove.tooltip_text = "Press and hold to remove";
				remove.confirmed.connect(() => {
					try {
						saved_row.remove(this.window.app.client_db);
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
						return;
					}
					this.window.app.client_db.backup_real();
					var parent = server.parent as Adw.PreferencesGroup;
					if (parent == null) {
						return;
					}
					parent.remove(server);
				});
				var connect = new Gtk.Button() {
					label = "Connect",
					hexpand = true,
					css_classes = { "suggested-action" }
				};
				connect.clicked.connect(() => {
					new Dialog.Bootstrap(
						this.window.app, server_name, this.window);
				});
				actions.append(remove);
				actions.append(connect);
				server.add_row(actions);
				servers.add(server);
			}
			var demo_open = live_name == Argus.Controller.Demo.COMPANY;
			var demo = new Adw.ExpanderRow() {
				title = "Demo Mode",
				subtitle = "Sample company on this computer"
			};
			if (demo_open) {
				demo.add_prefix(new Gtk.Label("●") {
					valign = Gtk.Align.CENTER,
					css_classes = { "server-current" }
				});
				var leave = new Argus.Controller.Widget.HoldButton() {
					icon_name = "system-log-out-symbolic",
					label = "Disconnect",
					hexpand = true
				};
				leave.tooltip_text = "Press and hold to disconnect";
				leave.confirmed.connect(() => {
					this.window.app.running_window = false;
					if (this.window.app.rpc != null) {
						var old = this.window.app.rpc as Argus.Controller.Session;
						if (old != null) {
							old.watching = false;
						}
						this.window.app.rpc.disconnect();
					}
#if ANDROID
					this.window.unload();
					new Dialog.Bootstrap(this.window.app, "", this.window);
#else
					this.window.leaving = true;
					this.window.close();
					new Dialog.Bootstrap(this.window.app);
#endif
				});
				demo.add_row(leave);
			}
			if (!demo_open) {
				var open_demo = new Adw.ActionRow() {
					title = "Connect",
					activatable = true
				};
				open_demo.add_prefix(
					new Gtk.Image.from_icon_name("network-transmit-symbolic"));
				open_demo.activated.connect(() => {
					this.window.app.setup.open_demo();
				});
				demo.add_row(open_demo);
			}
			servers.add(demo);
			var add = new Adw.ActionRow() {
				title = "Add a connection",
				activatable = true
			};
			add.add_prefix(new Gtk.Image.from_icon_name("list-add-symbolic"));
			add.activated.connect(() => {
				new Dialog.Bootstrap(this.window.app, "add", this.window);
			});
			servers.add(add);
			this.add(servers);
		}

		/**
		 * Drop one saved company row after SQLite and libsecret removal.
		 *
		 * @param server_name {@link Argus.Shared.SQT.Server.name} for the row
		 */
		public void drop_company(string server_name)
		{
			if (server_name == "" || this.companies == null) {
				return;
			}
			var child = this.companies.get_first_child();
			while (child != null) {
				var next = child.get_next_sibling();
				if (child.name == server_name) {
					this.companies.remove(child);
					return;
				}
				child = next;
			}
		}
	}
}
