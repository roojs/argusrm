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
	 * Company dashboard page.
	 *
	 * Shows the company, the counts, the first issues, and links
	 * to the other places. While bulk registration is open, a
	 * row sits above the issue boxes. A short window scrolls
	 * this page. The header stays put. After give-up,
	 * {@link reconnect} is the way back on.
	 * {@link Argus.Controller.Window} switches the right-hand
	 * page here for that.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.CompanyDashboard(window);
	 * stack.add_named(page, "company-dashboard");
	 * }}}
	 */
	public class CompanyDashboard : Gtk.Box
	{
		/**
		 * Controller window this page belongs to.
		 */
		public Argus.Controller.Window window;
		public Argus.Shared.SQV.CompanyDetail company_detail {
			get; private set; default = new Argus.Shared.SQV.CompanyDetail();
		}
		public Argus.Controller.Store.CompanyPlatform platforms {
			get; private set; default = new Argus.Controller.Store.CompanyPlatform();
		}
		public Argus.Controller.Widget.DashboardMonitor critical;
		public Argus.Controller.Widget.DashboardMonitor warnings;
		public bool filled { get; private set; default = false; }
		public bool dirty_assets { get; set; default = true; }
		public bool dirty_updates { get; set; default = true; }
		public bool dirty_issues { get; set; default = true; }
		public bool busy { get; private set; default = false; }

		/**
		 * A company call failed.
		 *
		 * @param message server or transport message
		 */
		public signal void failed(string message);

		/**
		 * Opens the server connection again.
		 *
		 * Collapsed while the connection is up. Expanded at the
		 * top of this page after give-up. Click starts the retry.
		 */
		public Gtk.Button reconnect;
		/**
		 * Company name shown on the company row.
		 * {@link fill} sets the text.
		 *
		 * Gtk.Widget already owns the name field,
		 * so this label is company_name.
		 */
		public Gtk.Label company_name;
		public Gtk.Button edit_company;
		public Gtk.Label version_label;
		public Gtk.Label assets_summary;
		public Gtk.Button bulk_row;
		/**
		 * Machines waiting to be approved.
		 *
		 * {@link fill} copies {@link Argus.Shared.SQV.CompanyDetail.waiting} here.
		 */
		public Gtk.Label bulk_count;
		/**
		 * Caption on the bulk registration row.
		 */
		public Gtk.Label bulk_label;
		public Gtk.Label updates_count;
		public Gtk.Label critical_count;
		public Gtk.Label warnings_count;
		public Gtk.Button updates_pill;
		public Gtk.Button critical_pill;
		public Gtk.Button warnings_pill;
		public Adw.ToastOverlay toasts;
		/**
		 * Links below the issue boxes to the other places.
		 */
		public Gtk.FlowBox places;
		/**
		 * Issue boxes and place links under the company heading.
		 */
		public Gtk.Box body;
		public Gtk.Box footer;
		public Gtk.Label addresses_heading;
		public Gtk.Label addresses_label;
		public Argus.Controller.Widget.HoldButton remove_hold;

		/**
		 * Build the company dashboard.
		 *
		 * @param window the controller window this page belongs to
		 */
		public CompanyDashboard(Argus.Controller.Window window)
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
			this.reconnect = new Gtk.Button.with_label("Reconnect") {
				halign = Gtk.Align.CENTER,
				margin_top = 24,
				margin_bottom = 12,
				visible = false,
				css_classes = { "suggested-action" }
			};
			page.append(this.reconnect);
			var pointer = new Gdk.Cursor.from_name("pointer", null);
			this.company_name = new Gtk.Label("") {
				halign = Gtk.Align.START,
				hexpand = true,
				xalign = 0,
				wrap = true,
				css_classes = { "title-1" }
			};
			this.edit_company = new Gtk.Button.from_icon_name("document-edit-symbolic") {
				valign = Gtk.Align.CENTER,
				css_classes = { "flat" },
				cursor = pointer,
				tooltip_text = "Edit company name"
			};
			var bird = new Gtk.Image.from_icon_name("org.roojs.ArgusController") {
				pixel_size = 48,
				valign = Gtk.Align.CENTER
			};
			var company_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 18,
				margin_start = 18,
				margin_end = 18,
				hexpand = true
			};
			company_row.append(this.company_name);
			company_row.append(this.edit_company);
			company_row.append(bird);
			page.append(company_row);
			this.version_label = new Gtk.Label("") {
				halign = Gtk.Align.START,
				margin_top = 4,
				margin_start = 18,
				margin_end = 18,
				css_classes = { "dim-label" }
			};
			page.append(this.version_label);
			this.assets_summary = new Gtk.Label("") {
				halign = Gtk.Align.START,
				margin_top = 4,
				margin_start = 18,
				margin_end = 18,
				wrap = true,
				css_classes = { "dim-label" }
			};
			page.append(this.assets_summary);
			this.bulk_label = new Gtk.Label("Bulk registration active") {
				halign = Gtk.Align.START,
				hexpand = true,
				xalign = 0,
				wrap = true
			};
			this.bulk_count = new Gtk.Label("0") {
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var bulk_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				hexpand = true
			};
			bulk_box.append(this.bulk_label);
			bulk_box.append(this.bulk_count);
			this.bulk_row = new Gtk.Button() {
				child = bulk_box,
				visible = false,
				margin_top = 12,
				margin_start = 18,
				margin_end = 18,
				css_classes = { "company-dashboard-issue", "company-dashboard-bulk" },
				cursor = pointer
			};
			this.bulk_row.clicked.connect(() => {
				this.window.tabs.select_key("registration");
				this.window.register_page.focus_pending();
			});
			page.append(this.bulk_row);
			this.critical_count = new Gtk.Label("0 Critical") {
				halign = Gtk.Align.CENTER
			};
			this.warnings_count = new Gtk.Label("0 Warning") {
				halign = Gtk.Align.CENTER
			};
			this.updates_count = new Gtk.Label("0 Updates") {
				halign = Gtk.Align.CENTER
			};
			this.critical_pill = new Gtk.Button() {
				child = this.critical_count,
				css_classes = { "company-dashboard-pill", "pill-zero" },
				cursor = pointer
			};
			this.critical_pill.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.CRITICAL);
			});
			this.warnings_pill = new Gtk.Button() {
				child = this.warnings_count,
				css_classes = { "company-dashboard-pill", "pill-zero" },
				cursor = pointer
			};
			this.warnings_pill.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.WARNING);
			});
			this.updates_pill = new Gtk.Button() {
				child = this.updates_count,
				css_classes = { "company-dashboard-pill", "pill-zero" },
				cursor = pointer
			};
			this.updates_pill.clicked.connect(() => {
				this.window.tabs.select_key("assets");
				this.window.assets_page.pages.visible_child_name = "software";
			});
			var pills = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 12,
				margin_start = 18,
				margin_end = 18
			};
			pills.append(this.critical_pill);
			pills.append(this.warnings_pill);
			pills.append(this.updates_pill);
			page.append(pills);
			this.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast("Could not load the company dashboard: " + message));
			});
			this.critical = new Argus.Controller.Widget.DashboardMonitor(
				"company-dashboard-critical");
			this.critical.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.CRITICAL);
			});
			this.warnings = new Argus.Controller.Widget.DashboardMonitor(
				"company-dashboard-warning");
			this.warnings.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.WARNING);
			});
			var issues = new Gtk.Box(
				window.is_narrow ? Gtk.Orientation.VERTICAL : Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 12,
				margin_start = 18,
				margin_end = 18,
				hexpand = true
			};
			issues.append(this.critical);
			issues.append(this.warnings);
			page.append(issues);
			this.places = new Gtk.FlowBox() {
				homogeneous = true,
				selection_mode = Gtk.SelectionMode.NONE,
				min_children_per_line = window.is_narrow ? 1 : 2,
				max_children_per_line = window.is_narrow ? 1 : 2,
				column_spacing = 12,
				row_spacing = 12,
				margin_top = 18,
				margin_start = 18,
				margin_end = 18,
				css_classes = { "company-dashboard-places" }
			};
			var distributables = new Argus.Controller.Widget.DashboardButton(
				"Distributables",
				"Applications that can be installed or upgraded");
			distributables.clicked.connect(() => {
				this.window.tabs.select_key("distributables");
			});
			this.places.append(distributables);
			var tasks = new Argus.Controller.Widget.DashboardButton(
				"Tasks",
				"Tasks that can be run on the computers");
			tasks.clicked.connect(() => {
				this.window.tabs.select_key("tasks");
			});
			this.places.append(tasks);
			var repositories = new Argus.Controller.Widget.DashboardButton(
				"Repositories",
				"Repositories of scripts and configuration data checked out from Git");
			repositories.clicked.connect(() => {
				this.window.tabs.select_key("repositories");
			});
			this.places.append(repositories);
			var scripts = new Argus.Controller.Widget.DashboardButton(
				"Scripts",
				"Scripts that can be run on the assets");
			scripts.clicked.connect(() => {
				this.window.tabs.select_key("scripts");
			});
			this.places.append(scripts);
			var registration = new Argus.Controller.Widget.DashboardButton(
				"Agents / Controllers",
				"Add or remove agents or controllers");
			registration.clicked.connect(() => {
				this.window.tabs.select_key("registration");
			});
			this.places.append(registration);
			this.addresses_heading = new Gtk.Label("Server IP addresses") {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "dim-label" }
			};
			this.addresses_label = new Gtk.Label("") {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				wrap_mode = Pango.WrapMode.WORD_CHAR,
				css_classes = { "dim-label" }
			};
			this.remove_hold = new Argus.Controller.Widget.HoldButton() {
				icon_name = "user-trash-symbolic",
				label = "Deregister and Disconnect company",
				hexpand = true,
				css_classes = { "company-dashboard-remove" }
			};
			this.remove_hold.short_click.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Press and hold to deregister"));
			});
			this.remove_hold.confirmed.connect(() => {
				this.window.activate_action("win.deregister", null);
			});
			this.footer = new Gtk.Box(Gtk.Orientation.VERTICAL, 8) {
				margin_top = 24,
				margin_bottom = 18,
				margin_start = 18,
				margin_end = 18,
				hexpand = true
			};
			this.footer.append(this.addresses_heading);
			this.footer.append(this.addresses_label);
			this.footer.append(this.remove_hold);
			this.body = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true
			};
			this.body.append(this.places);
			this.body.append(this.footer);
			page.append(this.body);
			this.fill();
			this.map.connect(() => {
				this.fill();
			});
		}

		/**
		 * Mark the matching slice dirty after an agent or check change.
		 *
		 * @param notification server notification
		 */
		private void on_notification(OLLMrpc.Notification notification)
		{
			if (notification.method == "controller.monitor_checked") {
				this.dirty_issues = true;
				this.load.begin();
				return;
			}
			if (notification.method == "event.pair") {
				if (notification.action == "open") {
					this.company_detail.bulk_on = true;
					this.company_detail.auto_accept = false;
					this.fill();
					return;
				}
				if (notification.action == "closed") {
					this.company_detail.bulk_on = false;
					this.company_detail.auto_accept = false;
					this.company_detail.waiting = 0;
					this.fill();
					return;
				}
				if (notification.action == "auto") {
					if (notification.args.size < 1) {
						return;
					}
					this.company_detail.auto_accept = notification.args.get(0).get_boolean();
					this.fill();
					return;
				}
				if (notification.action == "pending" ||
					notification.action == "completing") {
					this.company_detail.waiting++;
					this.fill();
					return;
				}
				if (notification.action != "rejected") {
					return;
				}
				if (this.company_detail.waiting > 0) {
					this.company_detail.waiting--;
				}
				this.fill();
				return;
			}
			if (notification.method == "event.agent" &&
				notification.action == "connected") {
				if (this.company_detail.waiting > 0) {
					this.company_detail.waiting--;
				}
				this.fill();
				return;
			}
			if (notification.method != "event.agent") {
				return;
			}
			if (notification.action == "accepted") {
				this.dirty_assets = true;
				this.load.begin();
				return;
			}
			if (notification.action != "removed") {
				return;
			}
			this.dirty_assets = true;
			this.dirty_issues = true;
			this.load.begin();
		}

		/**
		 * Fetch the first fill, or only the dirty parts.
		 *
		 * A load already in flight leaves the dirty flags set and
		 * runs again after that reply. A failed call leaves the
		 * slices already stored.
		 */
		public async void load()
		{
			if (this.busy) {
				return;
			}
			if (this.filled && !this.dirty_assets && !this.dirty_updates && !this.dirty_issues) {
				return;
			}
			this.busy = true;
			if (!this.filled) {
				this.dirty_assets = false;
				this.dirty_updates = false;
				this.dirty_issues = false;
				OLLMrpc.Response response;
				try {
					response = yield this.window.app.rpc.call(new OLLMrpc.Request() {
						method = "Company.load"
					});
				} catch (GLib.Error e) {
					this.busy = false;
					this.dirty_assets = true;
					this.dirty_updates = true;
					this.dirty_issues = true;
					if (this.window.app.rpc.connected) {
						this.failed(e.message);
					}
					return;
				}
				if (response.error != null) {
					this.busy = false;
					this.dirty_assets = true;
					this.dirty_updates = true;
					this.dirty_issues = true;
					this.failed(response.error.message);
					return;
				}
				this.company_detail = (Argus.Shared.SQV.CompanyDetail) response.retval.get_object();
				this.platforms.apply(this.company_detail.platforms);
				this.critical.store.apply(this.company_detail.critical);
				this.warnings.store.apply(this.company_detail.warnings);
				this.filled = true;
				this.fill();
				this.busy = false;
				if (this.dirty_assets || this.dirty_updates || this.dirty_issues) {
					yield this.load();
				}
				return;
			}
			if (this.dirty_assets) {
				this.dirty_assets = false;
				OLLMrpc.Response response;
				try {
					response = yield this.window.app.rpc.call(new OLLMrpc.Request() {
						method = "Company.assets"
					});
				} catch (GLib.Error e) {
					this.busy = false;
					this.dirty_assets = true;
					if (this.window.app.rpc.connected) {
						this.failed(e.message);
					}
					return;
				}
				if (response.error != null) {
					this.busy = false;
					this.dirty_assets = true;
					this.failed(response.error.message);
					return;
				}
				var detail = (Argus.Shared.SQV.CompanyDetail) response.retval.get_object();
				this.company_detail.assets = detail.assets;
				this.platforms.apply(detail.platforms);
			}
			if (this.dirty_updates) {
				this.dirty_updates = false;
				OLLMrpc.Response response;
				try {
					response = yield this.window.app.rpc.call(new OLLMrpc.Request() {
						method = "Company.updates"
					});
				} catch (GLib.Error e) {
					this.busy = false;
					this.dirty_updates = true;
					if (this.window.app.rpc.connected) {
						this.failed(e.message);
					}
					return;
				}
				if (response.error != null) {
					this.busy = false;
					this.dirty_updates = true;
					this.failed(response.error.message);
					return;
				}
				this.company_detail.updates = response.retval.get_int();
			}
			if (this.dirty_issues) {
				this.dirty_issues = false;
				OLLMrpc.Response response;
				try {
					response = yield this.window.app.rpc.call(new OLLMrpc.Request() {
						method = "Company.issues"
					});
				} catch (GLib.Error e) {
					this.busy = false;
					this.dirty_issues = true;
					if (this.window.app.rpc.connected) {
						this.failed(e.message);
					}
					return;
				}
				if (response.error != null) {
					this.busy = false;
					this.dirty_issues = true;
					this.failed(response.error.message);
					return;
				}
				var detail = (Argus.Shared.SQV.CompanyDetail) response.retval.get_object();
				this.company_detail.critical_count = detail.critical_count;
				this.company_detail.warning_count = detail.warning_count;
				this.critical.store.apply(detail.critical);
				this.warnings.store.apply(detail.warnings);
			}
			this.fill();
			this.busy = false;
			if (this.dirty_assets || this.dirty_updates || this.dirty_issues) {
				yield this.load();
			}
		}

		/**
		 * Attach this page to the company session.
		 *
		 * Reads {@link Application.rpc}. {@link load} fills
		 * {@link company_detail}, including bulk status.
		 * A live {@link Session} paints {@link reconnect}
		 * from {@link Session.link}. ''DOWN'' expands
		 * {@link reconnect} at the top. Any other link
		 * collapses it. After the watch is attached,
		 * {@link GLib.Object.notify_property} fires the
		 * current link once.
		 */
		public void connect()
		{
			this.window.app.rpc.notification.connect((notification) => {
				var live = this.window.app.rpc as Argus.Controller.Session;
				if (live != null && !GLib.MainContext.default().is_owner()) {
					var hop = new GLib.IdleSource();
					hop.set_callback(() => {
						this.on_notification(notification);
						return false;
					});
					hop.attach(GLib.MainContext.default());
					return;
				}
				this.on_notification(notification);
			});
			this.window.app.db_changed.connect((table, agent_id) => {
				if (agent_id < 1) {
					return;
				}
				switch (table) {
					case "SystemInfo":
						this.dirty_assets = true;
						this.load.begin();
						break;

					case "OsVersion":
						this.dirty_assets = true;
						this.dirty_updates = true;
						this.load.begin();
						break;

					case "PackageUpdates":
						this.dirty_updates = true;
						this.load.begin();
						break;

					default:
						break;
				}
			});
			var session = this.window.app.rpc as Argus.Controller.Session;
			if (session == null) {
				return;
			}
			session.notify["link"].connect(() => {
				if (session.link == Argus.Controller.Session.Link.DOWN) {
					this.reconnect.visible = true;
					this.reconnect.sensitive = true;
					this.reconnect.label = "Reconnect";
					return;
				}
				this.reconnect.visible = false;
				if (session.link != Argus.Controller.Session.Link.UP) {
					return;
				}
				this.filled = false;
				this.load.begin();
			});
			session.notify_property("link");
		}

		/**
		 * Show this company from {@link company_detail}.
		 *
		 * The company comes from the window. The version comes
		 * from the server hello. Counts come from
		 * {@link company_detail}. Platform rows come from
		 * {@link platforms}. Issue boxes hide from their own
		 * list length. Bulk visibility follows {@link Argus.Shared.SQV.CompanyDetail.bulk_on}.
		 * This paint does not fetch.
		 */
		private void fill()
		{
			this.company_name.label = this.window.server.title;
			this.company_name.visible = this.window.server.title != "";
			var live = this.window.app.rpc as Argus.Controller.Session;
			this.version_label.label = "";
			this.version_label.visible = false;
			if (live != null && live.hello != null &&
				live.hello.version != null && live.hello.version != "") {
				this.version_label.label = live.hello.version;
				this.version_label.visible = true;
			}
			var demo = this.window.server.name == Argus.Controller.Demo.COMPANY;
			this.edit_company.visible = !demo;
			this.footer.visible = !demo;
			this.addresses_label.label = this.window.server.addresses_subtitle;
			this.addresses_label.visible = this.window.server.addresses_subtitle != "";
			this.addresses_heading.visible = this.window.server.addresses_subtitle != "";
			this.bulk_row.visible = this.company_detail.bulk_on;
			this.bulk_count.label = this.company_detail.waiting.to_string();
			this.bulk_label.label = "Bulk registration open (auto accept on)";
			if (!this.company_detail.auto_accept) {
				this.bulk_label.label = "Bulk registration active";
			}
			this.bulk_row.css_classes = { "company-dashboard-issue", "company-dashboard-critical" };
			if (this.company_detail.waiting < 1) {
				this.bulk_row.css_classes = { "company-dashboard-issue", "company-dashboard-bulk" };
			}
			this.updates_count.label = this.company_detail.updates.to_string() + " Updates";
			this.updates_pill.css_classes = { "company-dashboard-pill", "pill-zero" };
			if (this.company_detail.updates > 0) {
				this.updates_pill.css_classes = { "company-dashboard-pill", "pill-hot" };
			}
			var critical = this.company_detail.critical_count;
			var warnings = this.company_detail.warning_count;
			this.critical_count.label = critical.to_string() + " Critical";
			this.warnings_count.label = warnings.to_string() + " Warning";
			this.critical_pill.css_classes = { "company-dashboard-pill", "pill-zero" };
			if (critical > 0) {
				this.critical_pill.css_classes = { "company-dashboard-pill", "pill-hot" };
			}
			this.warnings_pill.css_classes = { "company-dashboard-pill", "pill-zero" };
			if (warnings > 0) {
				this.warnings_pill.css_classes = { "company-dashboard-pill", "pill-warm" };
			}
			this.assets_summary.label = this.company_detail.assets.to_string() + " Assets";
			if (this.platforms.get_n_items() < 1) {
				return;
			}
			string[] parts = {};
			for (var i = 0; i < this.platforms.get_n_items(); i++) {
				var platform = (Argus.Shared.SQV.CompanyPlatform)
					this.platforms.get_item(i);
				parts += platform.count.to_string() + " " + platform.name;
			}
			this.assets_summary.label = this.assets_summary.label +
				" (" + string.joinv(", ", parts) + ")";
		}
	}
}
