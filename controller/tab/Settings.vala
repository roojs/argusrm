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
	 * The Companies group lists each saved company, then
	 * Demo Mode. The row
	 * title is that server's host name. The subtitle is its
	 * IP addresses, cut off with an ellipsis, and a hover
	 * shows the full list. The company
	 * this window has open shows a green circle. Expanding
	 * that row offers deregister and disconnect via
	 * {@link Argus.Controller.Widget.HoldButton}. Holding for two
	 * seconds removes that saved company, closes this window,
	 * and walks the remaining companies.
	 * Expanding another row offers connect. Add a connection is
	 * the last row in that group. Connect and add open
	 * {@link Dialog.Bootstrap}. Below that, ''Connected company''
	 * names the open connection. The field defaults to its
	 * address; **Save** writes {@link Argus.Shared.SQT.Server.hostname}
	 * on the window {@link Argus.Controller.Window.server} row.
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
			var servers = new Adw.PreferencesGroup() {
				title = "Companies"
			};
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
			Argus.Controller.SQT.Server? open_row = null;
			Adw.ExpanderRow? open_expander = null;
			for (var i = 0; i < saved.size; i++) {
				var row = saved.get(i);
				if (row.name == "") {
					continue;
				}
				var server_name = row.name;
				var open = server_name != "" && server_name == live_name;
				var server = new Adw.ExpanderRow() {
					title = row.title,
					subtitle_lines = 1
				};
				if (row.addresses_subtitle != "") {
					server.subtitle = row.addresses_subtitle;
					server.tooltip_text = row.addresses_subtitle;
				}
				if (open) {
					open_row = row;
					open_expander = server;
					server.add_prefix(new Gtk.Label("●") {
						valign = Gtk.Align.CENTER,
						css_classes = { "server-current" }
					});
					var disconnect = new Argus.Controller.Widget.HoldButton() {
						icon_name = "system-log-out-symbolic",
						label = "Deregister and disconnect",
						hexpand = true
					};
					disconnect.tooltip_text = "Press and hold to disconnect";
					disconnect.confirmed.connect(() => {
						this.window.app.running_window = false;
						var old = this.window.app.rpc as Argus.Controller.Session;
						if (old != null) {
							old.watching = false;
						}
						this.window.app.rpc.disconnect();
						try {
							open_row.remove(this.window.app.client_db);
						} catch (GLib.Error e) {
							GLib.warning("%s", e.message);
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
					server.add_row(disconnect);
					servers.add(server);
					continue;
				}
				var connect = new Adw.ActionRow() {
					title = "Connect",
					activatable = true
				};
				connect.add_prefix(
					new Gtk.Image.from_icon_name("network-transmit-symbolic"));
				connect.activated.connect(() => {
					new Dialog.Bootstrap(this.window.app, server_name, this.window);
				});
				server.add_row(connect);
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
			if (open_row != null) {
				var naming = new Adw.PreferencesGroup() {
					title = "Connected company",
					description =
						"Name for the company you have open. " +
						"The list above shows addresses until you save a name here."
				};
				var default_name = open_row.default_display_name(this.window.host);
				var name_entry = new Adw.EntryRow() {
					title = "Company name"
				};
				name_entry.text = default_name;
				var save_row = new Adw.ActionRow() {
					title = "Save name",
					activatable = true
				};
				save_row.add_prefix(
					new Gtk.Image.from_icon_name("document-save-symbolic"));
				var saved_row = open_row;
				var list_row = open_expander;
				save_row.activated.connect(() => {
					var text = name_entry.text.strip();
					if (text == "") {
						return;
					}
					saved_row.hostname = text;
					this.window.server.hostname = text;
					try {
						saved_row.save(this.window.app.client_db);
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
						return;
					}
					if (list_row != null) {
						list_row.title = text;
					}
				});
				naming.add(name_entry);
				naming.add(save_row);
				this.add(naming);
			}
		}
	}
}
