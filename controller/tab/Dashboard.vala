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
	 * Dashboard page.
	 *
	 * Shows the logo, the company, the counts, and links to the
	 * other places. While bulk registration is open, a square
	 * sits first and names how many machines are waiting
	 * to be approved. A narrow window wraps that extra square
	 * onto a third row. A short window scrolls this page. The
	 * header stays put. While the server connection is down,
	 * {@link reconnect} sits at the bottom.
	 * {@link Argus.Controller.Window} switches the right-hand page
	 * here so that button is the way back on.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Dashboard(window);
	 * stack.add_named(page, "dashboard");
	 * }}}
	 */
	public class Dashboard : Gtk.Box
	{
		/**
		 * Controller window this page belongs to.
		 */
		public Argus.Controller.Window window;
		/**
		 * Opens the server connection again.
		 *
		 * Hidden while the connection is up. The window shows it
		 * when the connection drops and starts the retry on click.
		 */
		public Gtk.Button reconnect;
		/**
		 * Company name shown under the logo.
		 * {@link fill} sets the text.
		 *
		 * Gtk.Widget already owns the name field,
		 * so this label is company_name.
		 */
		public Gtk.Label company_name;
		/**
		 * Sample-company line.
		 * {@link fill} copies {@link SQT.Server.hint}.
		 */
		public Gtk.Label hint;
		/**
		 * First square while bulk registration is open.
		 *
		 * Hidden while that registration is stopped, so the
		 * other squares stay on two rows on a narrow window.
		 */
		public Gtk.FlowBoxChild bulk_child;
		public Gtk.Button bulk_tile;
		/**
		 * Machines waiting to be approved.
		 *
		 * This page copies the pending queue size here when
		 * that queue changes and when bulk registration opens.
		 */
		public Gtk.Label bulk_count;
		/**
		 * Caption on the bulk registration square.
		 *
		 * ''Bulk registration active'' while the desk is open and auto accept is off.
		 * ''Bulk registration open (auto accept on)'' while the flag is on.
		 */
		public Gtk.Label bulk_label;
		public Gtk.Label assets_count;
		public Gtk.Label updates_count;
		public Gtk.Label critical_count;
		public Gtk.Label warnings_count;
		public Gtk.Box systems;
		public Gtk.Box updates_box;
		public Gtk.Button updates_tile;
		public Gtk.Button critical_tile;
		public Gtk.Button warnings_tile;
		public Gtk.Expander hint_row;
		public Adw.ToastOverlay toasts;
		/**
		 * Tile grid; hidden while offline on a narrow layout.
		 */
		public Gtk.FlowBox flow;
		/**
		 * Links below the tiles; hidden while offline on a narrow layout.
		 */
		public Gtk.Box places;
		/**
		 * Tiles and place links.
		 *
		 * Opacity 0 while the link is down on this page after
		 * reconnect has given up.
		 */
		public Gtk.Box body;

		/**
		 * Build the centred dashboard.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Dashboard(Argus.Controller.Window window)
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0,
				hexpand: true,
				vexpand: true
			);
			this.window = window;
			if (window.is_narrow) {
				this.add_css_class("is-narrow");
			}
			var page = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				valign = Gtk.Align.START
			};
			var scroll = new Gtk.ScrolledWindow() {
				child = page,
				hexpand = true,
				vexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			};
			this.toasts = new Adw.ToastOverlay() {
				child = scroll,
				hexpand = true,
				vexpand = true
			};
			this.append(this.toasts);
			var logo = new Gtk.Image.from_icon_name("org.roojs.ArgusController") {
				pixel_size = 96,
				halign = Gtk.Align.CENTER,
				margin_top = 24
			};
			page.append(logo);
			this.company_name = new Gtk.Label("") {
				halign = Gtk.Align.CENTER,
				margin_top = 12,
				wrap = true,
				visible = false,
				css_classes = { "title-1" }
			};
			page.append(this.company_name);
			this.hint = new Gtk.Label("") {
				halign = Gtk.Align.CENTER,
				wrap = true,
				margin_start = 24,
				margin_end = 24
			};
			this.hint_row = new Gtk.Expander("") {
				halign = Gtk.Align.CENTER,
				margin_top = 6,
				expanded = true,
				visible = false,
				child = this.hint
			};
			page.append(this.hint_row);
			var pointer = new Gdk.Cursor.from_name("pointer", null);
			var switch_company = new Gtk.Button() {
				child = new Gtk.Label("Switch company") {
					halign = Gtk.Align.CENTER,
					css_classes = { "dashboard-place" },
					cursor = pointer
				},
				halign = Gtk.Align.CENTER,
				margin_top = 6,
				css_classes = { "dashboard-link" },
				cursor = pointer
			};
			switch_company.clicked.connect(() => {
				this.window.tabs.select_key("settings");
			});
			page.append(switch_company);
			this.assets_count = new Gtk.Label("0") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-count" }
			};
			this.updates_count = new Gtk.Label("0") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-count" }
			};
			this.critical_count = new Gtk.Label("0") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-count" }
			};
			this.warnings_count = new Gtk.Label("0") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-count" }
			};
			this.systems = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				halign = Gtk.Align.CENTER
			};
			this.flow = new Gtk.FlowBox() {
				homogeneous = true,
				selection_mode = Gtk.SelectionMode.NONE,
				min_children_per_line = 2,
				max_children_per_line = 4,
				column_spacing = 12,
				row_spacing = 12,
				halign = Gtk.Align.CENTER,
				margin_top = 18,
				margin_start = 12,
				margin_end = 12,
				css_classes = { "dashboard-tiles" }
			};
			var bulk_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			this.bulk_label = new Gtk.Label("Bulk registration active") {
				halign = Gtk.Align.CENTER,
				justify = Gtk.Justification.CENTER,
				wrap = true,
				max_width_chars = 14,
				cursor = pointer
			};
			bulk_box.append(this.bulk_label);
			this.bulk_count = new Gtk.Label("0") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-count" }
			};
			this.bulk_count.cursor = pointer;
			bulk_box.append(this.bulk_count);
			bulk_box.cursor = pointer;
			this.bulk_tile = new Gtk.Button() {
				child = bulk_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-warm" },
				cursor = pointer
			};
			this.bulk_tile.clicked.connect(() => {
				this.window.tabs.select_key("registration");
				this.window.register_page.focus_pending();
			});
			this.flow.append(this.bulk_tile);
			this.bulk_child = (!) this.flow.get_child_at_index(0);
			this.bulk_child.visible = false;
			var assets_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			assets_box.append(new Gtk.Label("Assets") {
				halign = Gtk.Align.CENTER,
				cursor = pointer
			});
			this.assets_count.cursor = pointer;
			assets_box.append(this.assets_count);
			this.systems.cursor = pointer;
			assets_box.append(this.systems);
			assets_box.cursor = pointer;
			var assets = new Gtk.Button() {
				child = assets_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-assets" },
				cursor = pointer
			};
			assets.clicked.connect(() => {
				this.window.tabs.select_key("assets");
			});
			this.flow.append(assets);
			this.updates_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			this.updates_box.append(new Gtk.Label("Updates") {
				halign = Gtk.Align.CENTER,
				cursor = pointer
			});
			this.updates_count.cursor = pointer;
			this.updates_box.append(this.updates_count);
			this.updates_box.cursor = pointer;
			this.updates_tile = new Gtk.Button() {
				child = this.updates_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-zero" },
				cursor = pointer
			};
			this.updates_tile.clicked.connect(() => {
				this.window.tabs.select_key("assets");
				this.window.assets_page.pages.visible_child_name = "software";
			});
			this.flow.append(this.updates_tile);
			var critical_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			critical_box.append(new Gtk.Label("Critical issues") {
				halign = Gtk.Align.CENTER,
				cursor = pointer
			});
			this.critical_count.cursor = pointer;
			critical_box.append(this.critical_count);
			critical_box.cursor = pointer;
			this.critical_tile = new Gtk.Button() {
				child = critical_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-zero" },
				cursor = pointer
			};
			this.critical_tile.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.CRITICAL);
			});
			var warnings_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			warnings_box.append(new Gtk.Label("Warnings") {
				halign = Gtk.Align.CENTER,
				cursor = pointer
			});
			this.warnings_count.cursor = pointer;
			warnings_box.append(this.warnings_count);
			warnings_box.cursor = pointer;
			this.warnings_tile = new Gtk.Button() {
				child = warnings_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-zero" },
				cursor = pointer
			};
			this.warnings_tile.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.WARNING);
			});
			if (window.is_narrow) {
				this.critical_tile.height_request = 72;
				this.warnings_tile.height_request = 72;
				var issues_pair = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
					width_request = 148,
					height_request = 148,
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER,
					css_classes = { "dashboard-issues-pair" }
				};
				issues_pair.append(this.critical_tile);
				issues_pair.append(this.warnings_tile);
				this.flow.append(issues_pair);
			} else {
				this.flow.append(this.critical_tile);
				this.flow.append(this.warnings_tile);
			}
			this.places = new Gtk.Box(Gtk.Orientation.VERTICAL, 18) {
				halign = Gtk.Align.CENTER,
				margin_top = 18,
				margin_start = 24,
				margin_end = 24,
				css_classes = { "dashboard-places" }
			};
			var distributables_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			distributables_box.append(new Gtk.Label("Distributables") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-place" },
				cursor = pointer
			});
			distributables_box.append(new Gtk.Label(
				"Applications that can be installed or upgraded") {
				halign = Gtk.Align.CENTER,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			distributables_box.cursor = pointer;
			var distributables = new Gtk.Button() {
				child = distributables_box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" },
				cursor = pointer
			};
			distributables.clicked.connect(() => {
				this.window.tabs.select_key("distributables");
			});
			this.places.append(distributables);
			var tasks_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			tasks_box.append(new Gtk.Label("Tasks") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-place" },
				cursor = pointer
			});
			tasks_box.append(new Gtk.Label(
				"Tasks that can be run on the computers") {
				halign = Gtk.Align.CENTER,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			tasks_box.cursor = pointer;
			var tasks = new Gtk.Button() {
				child = tasks_box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" },
				cursor = pointer
			};
			tasks.clicked.connect(() => {
				this.window.tabs.select_key("tasks");
			});
			this.places.append(tasks);
			var repositories_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			repositories_box.append(new Gtk.Label("Repositories") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-place" },
				cursor = pointer
			});
			repositories_box.append(new Gtk.Label(
				"Repositories of scripts and configuration data checked out from Git") {
				halign = Gtk.Align.CENTER,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			repositories_box.cursor = pointer;
			var repositories = new Gtk.Button() {
				child = repositories_box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" },
				cursor = pointer
			};
			repositories.clicked.connect(() => {
				this.window.tabs.select_key("repositories");
			});
			this.places.append(repositories);
			var scripts_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			scripts_box.append(new Gtk.Label("Scripts") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-place" },
				cursor = pointer
			});
			scripts_box.append(new Gtk.Label(
				"Scripts that can be run on the assets") {
				halign = Gtk.Align.CENTER,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			scripts_box.cursor = pointer;
			var scripts = new Gtk.Button() {
				child = scripts_box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" },
				cursor = pointer
			};
			scripts.clicked.connect(() => {
				this.window.tabs.select_key("scripts");
			});
			this.places.append(scripts);
			var registration_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			registration_box.append(new Gtk.Label(
				"Add or remove agents or controllers") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-place" },
				cursor = pointer
			});
			registration_box.cursor = pointer;
			var registration = new Gtk.Button() {
				child = registration_box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" },
				cursor = pointer
			};
			registration.clicked.connect(() => {
				this.window.tabs.select_key("registration");
			});
			this.places.append(registration);
			this.body = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true
			};
			this.body.append(this.flow);
			this.body.append(this.places);
			page.append(this.body);
			this.reconnect = new Gtk.Button.with_label("Reconnect") {
				halign = Gtk.Align.CENTER,
				margin_top = 24,
				margin_bottom = 48,
				visible = false,
				css_classes = { "suggested-action" }
			};
			page.append(this.reconnect);
			this.map.connect(() => {
				this.fill.begin();
			});
			this.window.app.rpc.notification.connect(this.on_agent_notification);
			this.window.app.db_changed.connect((table, agent_id) => {
				if (agent_id < 1 || !this.get_mapped()) {
					return;
				}
				switch (table) {
					case "SystemInfo":
					case "OsVersion":
					case "PackageUpdates":
						this.fill.begin();
						break;

					default:
						break;
				}
			});
		}

		/**
		 * Refill the dashboard after an agent is accepted or removed.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_agent_notification(OLLMrpc.Notification notification)
		{
			var live = this.window.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_agent_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (!this.get_mapped()) {
				return;
			}
			if (notification.method != "event.agent") {
				return;
			}
			if (notification.action != "accepted" &&
				notification.action != "removed") {
				return;
			}
			this.fill.begin();
		}

		/**
		 * Connect the bulk square to the registration page.
		 *
		 * @param page agent / controller registration page on this window
		 */
		public void watch_bulk(Argus.Controller.Tab.Register.Agent page)
		{
			page.notify["bulk-on"].connect(() => {
				this.bulk_child.visible = page.bulk_on;
				var waiting = page.pending.queue.store.get_n_items();
				this.bulk_count.label = waiting.to_string();
				this.bulk_label.label = "Bulk registration active";
				this.bulk_tile.css_classes = { "dashboard-tile", "tile-warm" };
				if (waiting > 0) {
					this.bulk_tile.css_classes = { "dashboard-tile", "tile-hot" };
				}
			});
			page.pending.queue.store.items_changed.connect(() => {
				var waiting = page.pending.queue.store.get_n_items();
				this.bulk_count.label = waiting.to_string();
				this.bulk_tile.css_classes = { "dashboard-tile", "tile-warm" };
				if (waiting > 0) {
					this.bulk_tile.css_classes = { "dashboard-tile", "tile-hot" };
				}
			});
		}

		/**
		 * Attach this page to the controller session.
		 *
		 * The window calls this when it attaches the session.
		 * The first watch paints reconnect and the tile block
		 * from {@link Session.link}. ''DOWN'' shows
		 * {@link reconnect} and sets {@link body} opacity 0.
		 * Any other link restores opacity 1 and hides
		 * {@link reconnect}. After the watch is attached,
		 * {@link GLib.Object.notify_property} fires the current
		 * link once. Later watches can sit here too.
		 *
		 * @param session the controller session for this window
		 */
		public void connect(Argus.Controller.Session session)
		{
			session.notify["link"].connect(() => {
				switch (session.link) {
					case Argus.Controller.Session.Link.UP:
						this.remove_css_class("dashboard-offline");
						this.body.opacity = 1;
						this.reconnect.visible = false;
						break;

					case Argus.Controller.Session.Link.DIALING:
					case Argus.Controller.Session.Link.WAITING:
						this.add_css_class("dashboard-offline");
						this.body.opacity = 1;
						this.reconnect.visible = false;
						break;

					case Argus.Controller.Session.Link.DOWN:
						this.add_css_class("dashboard-offline");
						this.body.opacity = 0;
						this.reconnect.visible = true;
						this.reconnect.sensitive = true;
						this.reconnect.label = "Reconnect";
						break;
				}
			});
			session.notify_property("link");
		}

		/**
		 * Show the open company and load the four counts.
		 *
		 * The company comes from the window, then the server
		 * hello version. A hint that was
		 * hidden opens. Collapsing it stays collapsed until
		 * the hint goes away and comes back. Each call follows
		 * {@link Store.Monitoring.Issues.load}. A transport
		 * error or a reply error toasts, leaves the numbers
		 * already shown, and stops. An empty system info
		 * list does the same and does not ask for issues.
		 * The asset count is registered agents. A controller
		 * row is not an asset.
		 */
		private async void fill()
		{
			var company = this.window.server.title;
			var live = this.window.app.rpc as Argus.Controller.Session;
			if (company != "" && live != null && live.hello != null &&
				live.hello.version != null && live.hello.version != "") {
				company = company + " - " + live.hello.version;
			}
			this.company_name.label = company;
			this.company_name.visible = this.window.server.title != "";
			var show = this.window.server.hint != "";
			if (show && !this.hint_row.visible) {
				this.hint_row.expanded = true;
			}
			this.hint.label = this.window.server.hint;
			this.hint_row.visible = show;
			OLLMrpc.Response response;
			try {
				var request = new OLLMrpc.Request() {
					method = "Agent.list"
				};
				request.args = OLLMrpc.args("i", 0);
				response = yield this.window.app.rpc.call(request);
			} catch (GLib.Error e) {
				if (this.window.app.rpc.connected) {
					this.toasts.add_toast(new Adw.Toast("Could not load assets: " + e.message));
				}
				return;
			}
			if (response.error != null) {
				this.toasts.add_toast(new Adw.Toast("Could not load assets: " + response.error.message));
				return;
			}
			if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
				var rows = (Gee.ArrayList<Argus.Shared.Agent>) response.retval.get_object();
				var machines = 0;
				foreach (var row in rows) {
					if (row.status != 1 || row.is_controller) {
						continue;
					}
					machines++;
				}
				this.assets_count.label = machines.to_string();
			}
			try {
				var request = new OLLMrpc.Request() {
					method = "SystemInfo.list"
				};
				request.args = OLLMrpc.args("ib", 0, true);
				response = yield this.window.app.rpc.call(request);
			} catch (GLib.Error e) {
				if (this.window.app.rpc.connected) {
					this.toasts.add_toast(new Adw.Toast("Could not list machines: " + e.message));
				}
				return;
			}
			if (response.error != null) {
				this.toasts.add_toast(new Adw.Toast("Could not list machines: " + response.error.message));
				return;
			}
			if (!response.retval.type().is_a(typeof(Gee.ArrayList))) {
				this.toasts.add_toast(new Adw.Toast("Could not list machines"));
				return;
			}
			var rows = (Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>) response.retval.get_object();
			if (rows.size < 1) {
				this.toasts.add_toast(new Adw.Toast("Could not list machines"));
				return;
			}
			var child = this.systems.get_first_child();
			while (child != null) {
				var next = child.get_next_sibling();
				this.systems.remove(child);
				child = next;
			}
			var pad = this.updates_count.get_next_sibling();
			while (pad != null) {
				var next_pad = pad.get_next_sibling();
				this.updates_box.remove(pad);
				pad = next_pad;
			}
			var names = new Gee.ArrayList<string>();
			var counts = new Gee.HashMap<string, int>();
			var updates = 0;
			foreach (var row in rows) {
				if (row.pkgs_status == 2) {
					updates++;
				}
				if (row.platform == "") {
					continue;
				}
				var shown = row.platform.substring(0, 1).up() + row.platform.substring(1);
				if (!counts.has_key(shown)) {
					names.add(shown);
					counts.set(shown, 0);
				}
				counts.set(shown, counts.get(shown) + 1);
			}
			foreach (var shown in names) {
				// avoid async vala ctor bug
				var line = new Gtk.Label(@"$(counts.get(shown)) $(shown)");
				line.halign = Gtk.Align.CENTER;
				line.cursor = this.systems.cursor;
				this.systems.append(line);
				var fake = new Gtk.Label(@"$(counts.get(shown)) $(shown)");
				fake.halign = Gtk.Align.CENTER;
				fake.opacity = 0;
				fake.cursor = this.updates_count.cursor;
				this.updates_box.append(fake);
			}
			this.updates_count.label = updates.to_string();
			this.updates_tile.css_classes = { "dashboard-tile", "tile-zero" };
			if (updates > 0) {
				this.updates_tile.css_classes = { "dashboard-tile", "tile-hot" };
			}
			try {
				var request = new OLLMrpc.Request() {
					method = "MonitorCheck.issues",
					args = OLLMrpc.args("i",
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN))
				};
				response = yield this.window.app.rpc.call(request);
			} catch (GLib.Error e) {
				if (this.window.app.rpc.connected) {
					this.toasts.add_toast(new Adw.Toast("Could not load active issues: " + e.message));
				}
				return;
			}
			if (response.error != null) {
				this.toasts.add_toast(new Adw.Toast("Could not load active issues: " + response.error.message));
				return;
			}
			var issue_rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			if (response.retval.type() != GLib.Type.INVALID) {
				issue_rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
			}
			var critical = 0;
			var warnings = 0;
			foreach (var row in issue_rows) {
				if (row.current_state == (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) {
					critical++;
					continue;
				}
				if (row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.WARNING &&
					row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN) {
					continue;
				}
				warnings++;
			}
			this.critical_count.label = critical.to_string();
			this.warnings_count.label = warnings.to_string();
			this.critical_tile.css_classes = { "dashboard-tile", "tile-zero" };
			if (critical > 0) {
				this.critical_tile.css_classes = { "dashboard-tile", "tile-hot" };
			}
			this.warnings_tile.css_classes = { "dashboard-tile", "tile-zero" };
			if (warnings > 0) {
				this.warnings_tile.css_classes = { "dashboard-tile", "tile-warm" };
			}
		}
	}
}
