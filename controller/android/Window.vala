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
	 * Android main controller window for one server.
	 *
	 * Uses a collapsed {@link Adw.OverlaySplitView}. The left menu
	 * starts hidden, including after a company switch rebuilds
	 * this window. Selecting a place switches the content stack
	 * and hides the drawer. A top-left menu button in
	 * {@link content_header} opens the slide-out menu from any
	 * screen. While the server connection
	 * is down the content page is the Dashboard and
	 * {@link Tab.Dashboard.reconnect} retries immediately. The
	 * title is ''Offline'', or ''Reconnecting...'' during that try.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var window = new Argus.Controller.Window(app);
	 * window.open(connection, issued, host);
	 * window.present();
	 * }}}
	 */
	public class Window : Adw.ApplicationWindow
	{
		public Application app;
		public Argus.Controller.SQT.Server server {
			get; set; default = new Argus.Controller.SQT.Server();
		}
		private Argus.Shared.Register registration {
			get; set; default = new Argus.Shared.Register();
		}
		public string host { get; set; default = ""; }
		/**
		 * Screen measurement for {@link is_narrow}.
		 *
		 * -1 has not been tested. 0 is a wide screen.
		 * 1 is a narrow screen.
		 */
		private int cached_is_narrow { get; set; default = -1; }
		/**
		 * True when this window's screen is narrow.
		 *
		 * The first read measures the widest monitor.
		 * Under 600 application pixels is narrow, the
		 * same cut {@link Dialog.EditMonitor} uses.
		 * Later reads use {@link cached_is_narrow}.
		 * A phone is narrow. A tablet stays wide.
		 */
		public bool is_narrow {
			get {
				if (this.cached_is_narrow >= 0) {
					return this.cached_is_narrow == 1;
				}
				var display = Gdk.Display.get_default();
				if (display == null) {
					return false;
				}
				var monitors = display.get_monitors();
				var widest = 0;
				var count = monitors.get_n_items();
				for (var i = (uint) 0; i < count; i++) {
					var monitor = (Gdk.Monitor) monitors.get_item(i);
					var scale = monitor.scale;
					if (scale < 1) {
						scale = 1;
					}
					var logical = (int) (monitor.geometry.width / scale);
					if (logical > widest) {
						widest = logical;
					}
				}
				if (widest < 1) {
					return false;
				}
				this.cached_is_narrow = 0;
				if (widest < 600) {
					this.cached_is_narrow = 1;
				}
				return this.cached_is_narrow == 1;
			}
		}
		/**
		 * Sidebar places for this window.
		 */
		public TabList tabs;
		private Gtk.Stack pages;
		/**
		 * Dashboard page, including the reconnect button.
		 *
		 * Public so the Pending page can set the bulk
		 * registration caption.
		 */
		public Tab.Dashboard dashboard;
		/**
		 * Remote desktop page for this window.
		 */
		public Tab.Rdp rdp;
		/**
		 * Tasks page, so a queued install can select its run.
		 */
		public Tab.Tasks tasks_page;
		/**
		 * Monitoring page, so a dashboard square can open
		 * Active Issues on one status.
		 */
		public Tab.Monitoring.Page monitoring_page;
		/**
		 * Assets page, so the Updates tile can open Software.
		 */
		public Tab.Assets assets_page;
		public Tab.Register.Agent register_page;
		/**
		 * Office LAN mDNS relay when this controller opens registration.
		 */
		public Argus.Shared.RegistrationBroadcast registration_relay {
			get; private set; default = new Argus.Shared.RegistrationBroadcast();
		}
		/**
		 * Header of the active page.
		 */
		public Adw.HeaderBar content_header;
		/**
		 * Toolbar around the active page.
		 */
		public Adw.ToolbarView content_bar;
		private Gtk.Label content_title_label;
		private string place_title = "";
		/**
		 * True when this window is closing without quitting.
		 */
		public bool leaving = false;
		private GLib.SimpleAction deregister_action;
		private Dialog.Pairing pairing_dialog;
		private Gtk.Label title_label;
		private uint connection_check_id = 0;
		private bool reconnecting = false;
		private bool was_connected = true;
		/**
		 * Drops a late ''Offering.is_bulk_open'' reply.
		 *
		 * Opening or stopping bulk registration increments
		 * this. A reply from an older ask is ignored.
		 */
		public int bulk_stamp { get; set; default = 0; }
		private bool closed = false;
		private int64 next_reconnect = 0;

		/**
		 * Create the single Android controller window with its startup backdrop.
		 *
		 * @param app the controller process
		 */
		public Window(Application app)
		{
			Object(application: app);
			this.app = app;
			this.app.window = this;
			this.set_default_size(480, 720);
			this.unload();
			this.close_request.connect(() => {
				this.closed = true;
				if (this.connection_check_id != 0) {
					GLib.Source.remove(this.connection_check_id);
					this.connection_check_id = 0;
				}
				if (this.leaving) {
					return false;
				}
				this.app.quit();
				return false;
			});
		}

		/**
		 * Show the startup backdrop and stop any active server polling.
		 */
		public void unload()
		{
			if (this.connection_check_id != 0) {
				GLib.Source.remove(this.connection_check_id);
				this.connection_check_id = 0;
			}
			this.reconnecting = false;
			this.was_connected = true;
			this.next_reconnect = 0;
			this.server = new Argus.Controller.SQT.Server();
			this.title = "Argus RM Controller " + Argus.VERSION;
			var host_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 16) {
				margin_top = 48,
				margin_bottom = 48,
				margin_start = 24,
				margin_end = 24,
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.START
			};
			host_box.append(new Gtk.Image() {
				icon_name = "org.roojs.ArgusController",
				pixel_size = 160
			});
			host_box.append(new Gtk.Label(
				"Argus RM Controller " + Argus.VERSION) {
				css_classes = { "title-2" }
			});
			host_box.append(new Adw.Spinner() {
				width_request = 32,
				height_request = 32,
				halign = Gtk.Align.CENTER
			});
			this.content = host_box;
		}

		/**
		 * Load the Android controller drawer and tabs for one connected server.
		 *
		 * @param connection the server that answered
		 * @param issued certificate from this process, or empty
		 * @param host the server that answered
		 */
		public void open(
			Argus.Controller.SQT.Server server,
			string host
		) {
			if (this.connection_check_id != 0) {
				GLib.Source.remove(this.connection_check_id);
				this.connection_check_id = 0;
			}
			this.reconnecting = false;
			this.was_connected = true;
			this.next_reconnect = 0;
			this.server = server;
			this.host = host;
			this.title = "Argus RM Controller " + Argus.VERSION;
			var header = new Adw.HeaderBar();
			this.title_label = new Gtk.Label("Argus RM Controller " + Argus.VERSION) {
				css_classes = { "title" }
			};
			header.title_widget = this.title_label;
			var offline_retry = new Gtk.GestureClick();
			offline_retry.released.connect(() => {
				if (this.app.rpc == null || this.app.rpc.connected
					|| this.reconnecting) {
					return;
				}
				this.next_reconnect = 0;
				this.was_connected = true;
			});
			this.title_label.add_controller(offline_retry);
			var logo = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				width_request = 34,
				height_request = 34,
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			logo.append(new Gtk.Image() {
				icon_name = "org.roojs.ArgusController",
				pixel_size = 24,
				hexpand = true,
				vexpand = true,
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			});
			header.pack_start(logo);
			header.pack_end(new About());
			this.pairing_dialog = new Dialog.Pairing(this);
			var actions = new GLib.SimpleActionGroup();
			this.deregister_action = new GLib.SimpleAction("deregister", null);
			this.registration.remove_failed.connect((message) => {
				this.deregister_action.set_enabled(true);
				var failed = new Argus.Shared.Notice("Could not deregister", message);
				failed.add_response("ok", "OK");
				failed.present(this);
			});
			this.registration.remove_server_unreachable.connect((message) => {
				this.deregister_action.set_enabled(true);
				var down = new Argus.Shared.Notice("Could not deregister", message);
				down.add_response("cancel", "Cancel");
				down.add_response("local", "Deregister locally");
				down.responded.connect((response) => {
					if (response != "local") {
						return;
					}
					this.deregister_action.set_enabled(false);
					this.registration.client_db = this.app.client_db;
					this.registration.remove_local(this.server);
				});
				down.present(this);
			});
			this.registration.remove_row_deleted.connect(() => {
				var done = new Argus.Shared.Notice("Deleted okay", "");
				done.add_response("ok", "OK");
				done.closed.connect(() => {
					this.app.quit();
				});
				done.present(this);
			});
			this.deregister_action.activate.connect(() => {
				this.deregister_action.set_enabled(false);
				this.registration.client_db = this.app.client_db;
				this.registration.remove(this.server, this.app.rpc);
			});
			var register_action = new GLib.SimpleAction("register", null);
			register_action.activate.connect(() => {
				if (this.pairing_dialog.pairing) {
					return;
				}
				this.pairing_dialog.open();
			});
			actions.add_action(this.deregister_action);
			actions.add_action(register_action);
			this.insert_action_group("win", actions);
			var sidebar_bar = new Adw.ToolbarView();
			sidebar_bar.add_top_bar(header);
			this.tabs = new TabList();
			var tabs = this.tabs;
			sidebar_bar.content = tabs;
			this.content_header = new Adw.HeaderBar();
			var menu_button = new Gtk.ToggleButton() {
				icon_name = "open-menu-symbolic",
				tooltip_text = "Menu"
			};
			this.content_header.pack_start(menu_button);
			this.place_title = tabs.titles[0];
			this.content_title_label = new Gtk.Label(
				"Argus RM Controller - " + this.place_title) {
				css_classes = { "title" }
			};
			this.content_header.title_widget = this.content_title_label;
			this.content_bar = new Adw.ToolbarView() {
				vexpand = true,
				hexpand = true
			};
			this.content_bar.add_top_bar(this.content_header);
			this.pages = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.CROSSFADE
			};
			var pages = this.pages;
			this.content_bar.content = pages;
			var repository = new Tab.Repository(this);
			this.dashboard = new Tab.Dashboard(this);
			this.dashboard.reconnect.clicked.connect(() => {
				if (this.reconnecting || this.app.rpc == null
					|| this.app.rpc.connected) {
					return;
				}
				this.next_reconnect = 0;
				this.was_connected = true;
				this.dashboard.reconnect.sensitive = false;
				this.dashboard.reconnect.label = "Reconnecting...";
				this.title_label.label = "Reconnecting...";
			});
			for (var i = 0; i < tabs.keys.length; i++) {
				var key = tabs.keys[i];
				if (key == "dashboard") {
					pages.add_named(this.dashboard, key);
					continue;
				}
				if (key == "repositories") {
					pages.add_named(repository, key);
					continue;
				}
				if (key == "distributables") {
					pages.add_named(new Tab.Distributables(this), key);
					continue;
				}
				if (key == "scripts") {
					pages.add_named(new Tab.Scripts(this), key);
					continue;
				}
				if (key == "assets") {
					this.assets_page = new Tab.Assets(this);
					pages.add_named(this.assets_page, key);
					continue;
				}
				if (key == "tasks") {
					this.tasks_page = new Tab.Tasks(this);
					pages.add_named(this.tasks_page, key);
					continue;
				}
				if (key == "monitoring") {
					this.monitoring_page = new Tab.Monitoring.Page(this);
					pages.add_named(this.monitoring_page, key);
					continue;
				}
				pages.add_named(new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
					hexpand = true,
					vexpand = true
				}, key);
			}
			this.register_page = new Tab.Register.Agent(this);
			pages.add_named(this.register_page, "registration");
			pages.add_named(new Tab.Settings(this), "settings");
			this.register_page.pending_opened.connect(() => {
				this.tabs.select_registration();
				this.register_page.focus_pending();
			});
			this.rdp = new Tab.Rdp(this);
			pages.add_named(this.rdp, "rdp");
			pages.visible_child_name = tabs.keys[0];
			var split = new Adw.OverlaySplitView() {
				sidebar = sidebar_bar,
				content = this.content_bar,
				collapsed = true,
				show_sidebar = false,
				min_sidebar_width = 240,
				max_sidebar_width = 300,
				hexpand = true,
				vexpand = true
			};
			split.bind_property("show-sidebar", menu_button, "active",
				GLib.BindingFlags.BIDIRECTIONAL | GLib.BindingFlags.SYNC_CREATE);
			var ready = false;
			tabs.chosen.connect((key, title) => {
				pages.visible_child_name = key;
				this.place_title = title;
				this.content_title_label.label = "Argus RM Controller - " + title;
				if (key == "registration") {
					this.check_bulk_open();
				}
				if (!ready) {
					ready = true;
					return;
				}
				split.show_sidebar = false;
			});
			this.content = split;
			this.connection_check_id = GLib.Timeout.add_seconds(1, this.check_connection);
			this.app.rpc.notification.connect((notification) => {
				if (notification.method != "event.osquery") {
					return;
				}
				if (notification.args.size < 1 || notification.action == "") {
					return;
				}
				this.app.db_changed(
					notification.action,
					notification.args.get(0).get_int());
			});
			this.check_bulk_open();
		}

		/**
		 * Ask ''Offering.is_bulk_open'' and store the answer here.
		 *
		 * {@link Tab.Register.Agent.bulk_on} follows that reply. A failed
		 * call leaves the flag unchanged. A newer ask, or a local open or
		 * stop, drops a late reply.
		 */
		private void check_bulk_open()
		{
			if (this.closed || !this.app.rpc.connected) {
				return;
			}
			this.bulk_stamp++;
			var asked = this.bulk_stamp;
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Offering.is_bulk_open"
			}, (obj, res) => {
				if (this.closed || asked != this.bulk_stamp) {
					return;
				}
				OLLMrpc.Response opened;
				try {
					opened = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					return;
				}
				if (this.closed || asked != this.bulk_stamp) {
					return;
				}
				if (opened.error != null) {
					GLib.warning("%s", opened.error.message);
					return;
				}
				this.register_page.bulk_on = opened.retval.get_boolean();
			});
		}

		/**
		 * Show whether the server connection is open, and open it
		 * again after it drops.
		 *
		 * A dropped connection clears the content page back to the
		 * Dashboard and shows Reconnect. Reconnect skips the
		 * five-second pause.
		 *
		 * @return true while this window is open
		 */
		private bool check_connection()
		{
			if (this.closed) {
				this.connection_check_id = 0;
				return false;
			}
			var rpc = this.app.rpc;
			var connected = rpc != null && rpc.connected;
			this.dashboard.reconnect.visible = !connected;
			this.dashboard.reconnect.sensitive = !this.reconnecting;
			this.dashboard.reconnect.label = this.reconnecting
				? "Reconnecting..."
				: "Reconnect";
			if (!connected && this.was_connected
				&& this.pages.visible_child_name != "dashboard") {
				this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
			}
			if (connected) {
				this.title_label.label = "Argus RM Controller " + Argus.VERSION;
				this.title_label.css_classes = { "title" };
			}
			if (!connected) {
				this.title_label.label = this.reconnecting
					? "Reconnecting..."
					: "Offline";
				this.title_label.css_classes = { "title", "offline-title" };
			}
			if (connected || rpc == null || this.reconnecting) {
				if (connected && !this.was_connected) {
					this.check_bulk_open();
				}
				if (connected) {
					this.was_connected = true;
				}
				return true;
			}
			var now = GLib.get_monotonic_time();
			if (!this.was_connected && now < this.next_reconnect) {
				return true;
			}
			this.was_connected = false;
			/* Monotonic time is microseconds. Retry every 5 seconds on Android. */
			this.next_reconnect = now + (int64) 5 * 1000000;
			this.reconnecting = true;
			this.title_label.label = "Reconnecting...";
			this.dashboard.reconnect.sensitive = false;
			this.dashboard.reconnect.label = "Reconnecting...";
			rpc.disconnect();
			rpc.connect.begin(new OLLMrpc.Request() {
				method = "RPC-Daemon.hello",
				args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
			}, null, (obj, res) => {
				this.reconnecting = false;
				if (this.closed) {
					return;
				}
				var opened = false;
				try {
					opened = rpc.connect.end(res);
				} catch (GLib.Error e) {
					GLib.warning("management reconnect failed %s %s", rpc.socket_path,
						rpc.connect_error != "" ? rpc.connect_error : e.message);
				}
				if (!opened) {
					return;
				}
				/* connect() does not return the hello reply. */
				rpc.call.begin(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				}, (obj, res) => {
					try {
						var response = rpc.call.end(res);
						if (response.error != null) {
							return;
						}
						if (!response.retval.holds(typeof(OLLMrpc.Daemon))) {
							return;
						}
						this.app.server_response = (OLLMrpc.Daemon) response.retval.get_object();
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
				});
			});
			return true;
		}

	}
}
