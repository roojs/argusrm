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

[CCode (cheader_filename = "orientation.h")]
private extern bool argus_android_portrait ();

[CCode (cheader_filename = "back.h", has_target = true)]
private extern void argus_android_back_bind (ArgusAndroidBack handler);

[CCode (has_target = true)]
private delegate void ArgusAndroidBack ();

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
	 * screen. A drop locks the current page and shows a
	 * reconnect overlay. After three failed dials the
	 * Dashboard offers {@link Tab.CompanyDashboard.reconnect} or
	 * Switch company. A successful reconnect restores the
	 * held place.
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
		 * -1 has not been tested. 0 is landscape.
		 * 1 is portrait.
		 */
		private int cached_is_narrow { get; set; default = -1; }
		/**
		 * True when this window's screen is narrow.
		 *
		 * Portrait on Android uses the narrow layout.
		 * Landscape uses the wide layout. Each read asks
		 * {@link argus_android_portrait}, which uses
		 * {@code Configuration.ORIENTATION_PORTRAIT}.
		 * The answer is stored in {@link cached_is_narrow}.
		 */
		public bool is_narrow {
			get {
				if (argus_android_portrait()) {
					this.cached_is_narrow = 1;
					return true;
				}
				this.cached_is_narrow = 0;
				return false;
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
		public Tab.CompanyDashboard company_dashboard;
		/**
		 * Companies overview page.
		 */
		public Tab.Companies companies;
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
		public Tab.Settings settings_page;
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
		private Argus.Controller.Session session;
		private bool was_connected = true;
		/**
		 * Drops a late ''Offering.is_bulk_open'' reply.
		 *
		 * Opening or stopping bulk registration increments
		 * this. A reply from an older ask is ignored.
		 */
		public int bulk_stamp { get; set; default = 0; }
		private bool closed = false;
		private string held_place = "";
		private Gtk.Overlay hold;
		private Gtk.Box wait;
		private Gtk.Label wait_label;
		private Adw.Spinner wait_spin;
		private Gtk.ToggleButton menu_button;
		private Gee.ArrayList<string> marks {
			get; set; default = new Gee.ArrayList<string>();
		}
		private bool restoring = false;
		private Adw.OverlaySplitView split {
			get; set; default = new Adw.OverlaySplitView();
		}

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
				if (this.session != null) {
					this.session.watching = false;
				}
				if (this.leaving) {
					return false;
				}
				this.app.quit();
				return false;
			});
			argus_android_back_bind(() => {
				var dialog = this.get_visible_dialog();
				if (dialog != null) {
					dialog.close();
					return;
				}
				if (this.split.show_sidebar) {
					this.split.show_sidebar = false;
					return;
				}
				if (this.pages == null) {
					return;
				}
				if (this.marks.size < 1) {
					return;
				}
				if (this.marks.size < 2) {
					if (this.pages.visible_child_name == "companies") {
						return;
					}
					this.tabs.select_key("companies");
					return;
				}
				this.marks.remove_at(this.marks.size - 1);
				var parts = this.marks.get(this.marks.size - 1).split("|");
				this.restoring = true;
				this.tabs.select_key(parts[0]);
				this.assets_page.pages.visible_child_name = parts[1];
				this.assets_page.software.group.active_name = parts[2];
				if (parts[3] == "") {
					this.assets_page.machines.detail.visible = false;
				}
				if (parts[3] != "") {
					this.assets_page.machines.detail.visible = true;
					this.assets_page.machines.detail.group.active_name = parts[3];
				}
				this.monitoring_page.stack.visible_child_name = parts[4];
				this.monitoring_page.issues.tabs.active_name = parts[5];
				this.register_page.pages.visible_child_name = parts[6];
				this.restoring = false;
			});
		}

		/**
		 * Reload open pages from one ''event.osquery'' notification.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_osquery_notification(OLLMrpc.Notification notification)
		{
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_osquery_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notification.method != "event.osquery") {
				return;
			}
			if (notification.args.size < 1 || notification.action == "") {
				return;
			}
			this.app.db_changed(
				notification.action,
				notification.args.get(0).get_int());
		}

		/**
		 * Show the startup backdrop and stop any active server polling.
		 */
		public void unload()
		{
			if (this.session != null) {
				this.session.watching = false;
				this.session = null;
			}
			this.was_connected = true;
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
				if (this.session == null) {
					return;
				}
				this.session.attempt.begin();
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
				this.app.running_window = false;
				var dropped = this.app.rpc as Argus.Controller.Session;
				if (dropped != null) {
					dropped.watching = false;
				}
				this.unload();
				new Dialog.Bootstrap(this.app);
			});
			this.deregister_action.activate.connect(() => {
				this.deregister_action.set_enabled(false);
				var old = this.app.rpc as Argus.Controller.Session;
				if (old != null) {
					old.watching = false;
				}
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
			this.menu_button = new Gtk.ToggleButton() {
				icon_name = "open-menu-symbolic",
				tooltip_text = "Menu"
			};
			this.content_header.pack_start(this.menu_button);
			this.place_title = tabs.titles[0];
			this.content_title_label = new Gtk.Label(
				"Argus RM Controller - Companies") {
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
			this.hold = new Gtk.Overlay() {
				hexpand = true,
				vexpand = true,
				child = pages
			};
			this.wait_spin = new Adw.Spinner() {
				width_request = 48,
				height_request = 48,
				halign = Gtk.Align.CENTER
			};
			this.wait_label = new Gtk.Label("") {
				halign = Gtk.Align.CENTER
			};
			var wait_body = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				hexpand = true,
				vexpand = true
			};
			wait_body.append(this.wait_spin);
			wait_body.append(this.wait_label);
			this.wait = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true,
				visible = false,
				css_classes = { "reconnect-wait" }
			};
			this.wait.append(wait_body);
			this.hold.add_overlay(this.wait);
			this.content_bar.content = this.hold;
			var repository = new Tab.Repository(this);
			this.company_dashboard = new Tab.CompanyDashboard(this);
			this.companies = new Tab.Companies(this);
			this.company_dashboard.reconnect.clicked.connect(() => {
				if (this.session == null) {
					return;
				}
				this.session.attempt.begin();
			});
			for (var i = 0; i < tabs.keys.length; i++) {
				var key = tabs.keys[i];
				if (key == "companies") {
					pages.add_named(this.companies, key);
					continue;
				}
				if (key == "company-dashboard") {
					pages.add_named(this.company_dashboard, key);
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
			this.settings_page = new Tab.Settings(this);
			pages.add_named(this.settings_page, "settings");
			this.register_page.pending_opened.connect(() => {
				this.tabs.select_registration();
				this.register_page.focus_pending();
			});
			this.rdp = new Tab.Rdp(this);
			pages.add_named(this.rdp, "rdp");
			pages.visible_child_name = tabs.keys[0];
			this.split = new Adw.OverlaySplitView() {
				sidebar = sidebar_bar,
				content = this.content_bar,
				collapsed = true,
				show_sidebar = false,
				min_sidebar_width = 240,
				max_sidebar_width = 300,
				hexpand = true,
				vexpand = true
			};
			this.split.bind_property("show-sidebar", this.menu_button, "active",
				GLib.BindingFlags.BIDIRECTIONAL | GLib.BindingFlags.SYNC_CREATE);
			var ready = false;
			tabs.chosen.connect((key, title) => {
				pages.visible_child_name = key;
				this.place_title = title;
				this.content_title_label.label = "Argus RM Controller - " + title;
				if (key == "companies") {
					this.content_title_label.label = "Argus RM Controller - Companies";
				}
				if (key == "registration") {
					this.register_page.focus_current();
					this.check_bulk_open.begin();
				}
				this.add_mark();
				if (!ready) {
					ready = true;
					return;
				}
				this.split.show_sidebar = false;
			});
			this.content = this.split;
			if (this.session != null) {
				this.session.watching = false;
				this.session = null;
			}
			var session = this.app.rpc as Argus.Controller.Session;
			if (session != null) {
				this.session = session;
				session.notify["link"].connect(() => {
					this.show_link();
				});
				session.pause = 5;
				session.watching = true;
				this.show_link();
			}
			this.company_dashboard.connect();
			this.company_dashboard.load.begin();
			this.app.rpc.notification.connect(this.on_osquery_notification);
			this.check_bulk_open.begin();
			this.assets_page.pages.notify["visible-child-name"].connect(() => {
				this.add_mark();
			});
			this.assets_page.software.pages.notify["visible-child-name"].connect(() => {
				this.add_mark();
			});
			this.assets_page.machines.detail.notify["visible"].connect(() => {
				this.add_mark();
			});
			this.assets_page.machines.detail.group.notify["active-name"].connect(() => {
				this.add_mark();
			});
			this.monitoring_page.stack.notify["visible-child-name"].connect(() => {
				this.add_mark();
			});
			this.monitoring_page.issues.pages.notify["visible-child-name"].connect(() => {
				this.add_mark();
			});
			this.register_page.pages.notify["visible-child-name"].connect(() => {
				this.add_mark();
			});
			this.add_mark();
		}

		/**
		 * Push the current place and inner tabs onto {@link marks}.
		 *
		 * {@link tabs.chosen} and the inner-tab notifies call this.
		 * A restore skips the write. The same marker is not stored
		 * twice in a row.
		 */
		private void add_mark()
		{
			if (this.restoring) {
				return;
			}
			var detail_tab = "";
			if (this.assets_page.machines.detail.visible) {
				detail_tab = this.assets_page.machines.detail.group.active_name != null ?
					this.assets_page.machines.detail.group.active_name : "";
			}
			var mark = this.pages.visible_child_name + "|" +
				this.assets_page.pages.visible_child_name + "|" +
				this.assets_page.software.pages.visible_child_name + "|" +
				detail_tab + "|" +
				this.monitoring_page.stack.visible_child_name + "|" +
				this.monitoring_page.issues.pages.visible_child_name + "|" +
				this.register_page.pages.visible_child_name;
			if (this.marks.size > 0 &&
				this.marks.get(this.marks.size - 1) == mark) {
				return;
			}
			this.marks.add(mark);
		}

		/**
		 * Ask ''Offering.is_bulk_open'' and store the answer here.
		 *
		 * Yields that call. {@link Tab.Register.Agent.bulk_on} follows
		 * the reply. A failed call leaves the flag unchanged. A newer
		 * ask, or a local open or stop, drops a late reply.
		 */
		private async void check_bulk_open()
		{
			if (this.closed || !this.app.rpc.connected) {
				return;
			}
			this.bulk_stamp++;
			var asked = this.bulk_stamp;
			var open_ask = new OLLMrpc.Request();
			open_ask.method = "Offering.is_bulk_open";
			OLLMrpc.Response opened;
			try {
				opened = yield this.app.rpc.call(open_ask);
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
		}

		/**
		 * Lock the current page while the link retries.
		 *
		 * {@link Session.link} notify calls this. A retry keeps
		 * the current place and shows the overlay. Give-up
		 * selects the dashboard. Success restores the held place.
		 */
		private void show_link()
		{
			if (this.session == null) {
				return;
			}
			switch (this.session.link) {
				case Argus.Controller.Session.Link.UP:
					this.wait.visible = false;
					this.tabs.sensitive = true;
					this.menu_button.sensitive = true;
					if (!this.was_connected) {
						this.check_bulk_open.begin();
					}
					if (this.held_place != "") {
						this.tabs.select_key(this.held_place);
						this.held_place = "";
					}
					this.was_connected = true;
					break;

				case Argus.Controller.Session.Link.DIALING:
				case Argus.Controller.Session.Link.WAITING:
					if (this.was_connected && this.held_place == "") {
						this.held_place = this.pages.visible_child_name;
					}
					this.tabs.sensitive = false;
					this.menu_button.sensitive = false;
					this.wait.visible = true;
					this.wait_label.label = "The server went away. Trying to connect";
					if (this.was_connected) {
						this.was_connected = false;
					}
					break;

				case Argus.Controller.Session.Link.DOWN:
					this.wait.visible = false;
					this.tabs.sensitive = false;
					this.menu_button.sensitive = false;
					this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
					break;
			}
		}

	}
}
