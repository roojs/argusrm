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

#if ANDROID
[CCode (cheader_filename = "gtk/gtk.h")]
extern void gtk_text_activate_osk(Gtk.Text self, Gdk.Event? event);
#endif

namespace Argus.Controller.Tab
{
	/**
	 * Company dashboard page.
	 *
	 * Shows the company, the counts, the first issues, and links
	 * to the other places. While bulk registration is open, a
	 * row sits above the issue boxes. A short window scrolls
	 * this page. The header stays put. After give-up,
	 * {@link reconnect} sits under the version line.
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
		public Argus.Controller.Widget.DashboardIssue critical;
		public Argus.Controller.Widget.DashboardIssue warnings;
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
		 * Collapsed while the connection is up. Expanded under
		 * the version line after give-up. Click starts the retry.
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
		/**
		 * Pencil to the right of {@link company_name}.
		 *
		 * A tap toasts that a hold is required. A one-second hold
		 * on the name or this button opens {@link company_entry}.
		 */
		public Gtk.Button edit_company;
		/**
		 * Company name while it is being edited.
		 *
		 * Hidden until a one-second hold on the name or the pencil.
		 * Unfocus restores {@link company_name} and {@link edit_company}.
		 */
		public Gtk.Entry company_entry;
		private bool editing = false;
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
		/**
		 * Hold row that deregisters this company.
		 *
		 * Demo Mode shows the row. A completed hold there does nothing.
		 */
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
			this.add_css_class("company-dashboard");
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
			this.focusable = true;
			this.append(this.toasts);
			this.reconnect = new Gtk.Button.with_label("Server disconnected. Reconnect") {
				hexpand = true,
				margin_top = 12,
				margin_start = 16,
				margin_end = 16,
				visible = false,
				css_classes = { "company-dashboard-reconnect" }
			};
			var pointer = new Gdk.Cursor.from_name("pointer", null);
			this.company_name = new Gtk.Label("") {
				halign = Gtk.Align.START,
				xalign = 0,
				can_target = true,
				focusable = true,
				css_classes = { "company-dashboard-name" }
			};
			this.edit_company = new Gtk.Button.from_icon_name("document-edit-symbolic") {
				valign = Gtk.Align.CENTER,
				css_classes = { "flat" },
				cursor = pointer,
				tooltip_text = "Edit company name"
			};
			this.company_entry = new Gtk.Entry() {
				hexpand = true,
				visible = false,
				css_classes = { "company-dashboard-name" }
			};
			var bird = new Gtk.Image.from_icon_name("org.roojs.ArgusController") {
				pixel_size = 52,
				valign = Gtk.Align.CENTER
			};
			var name_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				hexpand = true
			};
			name_row.append(this.company_name);
			name_row.append(this.edit_company);
			name_row.append(this.company_entry);
			var name_held = false;
			var name_click = new Gtk.GestureClick();
			name_click.released.connect(() => {
				if (name_held || this.editing) {
					name_held = false;
					return;
				}
				this.toasts.add_toast(new Adw.Toast("Long hold to edit"));
			});
			this.company_name.add_controller(name_click);
			this.edit_company.clicked.connect(() => {
				if (name_held || this.editing) {
					name_held = false;
					return;
				}
				this.toasts.add_toast(new Adw.Toast("Long hold to edit"));
			});
			var name_hold = new Gtk.GestureLongPress() {
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			name_hold.set_delay_factor(2.0);
			name_hold.pressed.connect(() => {
				name_held = true;
				this.editing = true;
				this.company_entry.text = this.company_name.label;
				this.company_name.visible = false;
				this.edit_company.visible = false;
				this.company_entry.visible = true;
				this.company_entry.grab_focus();
#if ANDROID
				var name_text = (Gtk.Text) this.company_entry.get_delegate();
				gtk_text_activate_osk(name_text, null);
#endif
			});
			name_row.add_controller(name_hold);
			var name_focus = new Gtk.EventControllerFocus();
			name_focus.leave.connect(() => {
				if (!this.editing) {
					return;
				}
				var text = this.company_entry.text.strip();
				if (text != "") {
					this.window.server.hostname = text;
					this.company_name.label = text;
				}
				if (text != "" && this.window.server.id >= 0) {
					try {
						this.window.server.save(this.window.app.client_db);
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
				}
				if (text == "") {
					this.company_name.label = this.window.server.title;
				}
				this.company_entry.visible = false;
				this.company_name.visible = this.company_name.label != "";
				this.edit_company.visible = true;
				this.editing = false;
			});
			this.company_entry.add_controller(name_focus);
			this.company_entry.activate.connect(() => {
				this.grab_focus();
			});
			var page_click = new Gtk.GestureClick() {
				exclusive = false
			};
			page_click.released.connect((n, x, y) => {
				if (!this.editing) {
					return;
				}
				if (name_held) {
					name_held = false;
					return;
				}
				var picked = this.pick(x, y, Gtk.PickFlags.DEFAULT);
				if (picked == this.company_entry) {
					return;
				}
				if (picked != null && picked.get_ancestor(typeof(Gtk.Entry)) == this.company_entry) {
					return;
				}
				this.grab_focus();
			});
			this.add_controller(page_click);
			this.version_label = new Gtk.Label("") {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "company-dashboard-meta" }
			};
			var company_text = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				hexpand = true,
				valign = Gtk.Align.CENTER
			};
			company_text.append(name_row);
			company_text.append(this.version_label);
			var company_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 16,
				margin_start = 16,
				margin_end = 14,
				hexpand = true
			};
			company_row.append(company_text);
			company_row.append(bird);
			page.append(company_row);
			page.append(this.reconnect);
			this.assets_summary = new Gtk.Label("") {
				visible = false
			};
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
				margin_top = 10,
				margin_start = 16,
				margin_end = 16,
				css_classes = { "company-dashboard-issue", "company-dashboard-bulk" },
				cursor = pointer
			};
			this.bulk_row.clicked.connect(() => {
				this.window.tabs.select_key("registration");
				this.window.register_page.focus_pending();
			});
			this.critical_count = new Gtk.Label("0 Critical") {
				halign = Gtk.Align.CENTER
			};
			this.warnings_count = new Gtk.Label("0 Warning") {
				halign = Gtk.Align.CENTER
			};
			this.updates_count = new Gtk.Label("0 Updates") {
				halign = Gtk.Align.CENTER
			};
			var critical_pill_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
			critical_pill_box.append(new Gtk.Label("●") {
				css_classes = { "company-dashboard-dot" }
			});
			critical_pill_box.append(this.critical_count);
			this.critical_pill = new Gtk.Button() {
				child = critical_pill_box,
				css_classes = { "company-dashboard-pill", "pill-zero" },
				cursor = pointer
			};
			this.critical_pill.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.CRITICAL);
			});
			var warnings_pill_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
			warnings_pill_box.append(new Gtk.Label("●") {
				css_classes = { "company-dashboard-dot" }
			});
			warnings_pill_box.append(this.warnings_count);
			this.warnings_pill = new Gtk.Button() {
				child = warnings_pill_box,
				css_classes = { "company-dashboard-pill", "pill-zero" },
				cursor = pointer
			};
			this.warnings_pill.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.WARNING);
			});
			var updates_pill_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
			updates_pill_box.append(new Gtk.Label("●") {
				css_classes = { "company-dashboard-dot" }
			});
			updates_pill_box.append(this.updates_count);
			this.updates_pill = new Gtk.Button() {
				child = updates_pill_box,
				css_classes = { "company-dashboard-pill", "pill-zero" },
				cursor = pointer
			};
			this.updates_pill.clicked.connect(() => {
				this.window.tabs.select_key("assets");
				this.window.assets_page.pages.visible_child_name = "software";
			});
			var pills = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 10,
				margin_start = 16,
				margin_end = 16
			};
			pills.append(this.critical_pill);
			pills.append(this.warnings_pill);
			pills.append(this.updates_pill);
			page.append(pills);
			this.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast("Could not load the company dashboard: " + message));
			});
			this.critical = new Argus.Controller.Widget.DashboardIssue(
				"company-dashboard-critical");
			this.critical.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.CRITICAL);
			});
			this.warnings = new Argus.Controller.Widget.DashboardIssue(
				"company-dashboard-warning");
			this.warnings.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.WARNING);
			});
			var issues = new Gtk.Box(
				window.is_narrow ? Gtk.Orientation.VERTICAL : Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 12,
				margin_start = 14,
				margin_end = 14,
				hexpand = true
			};
			issues.append(this.critical);
			issues.append(this.warnings);
			var lead = new Gtk.FlowBox() {
				homogeneous = true,
				selection_mode = Gtk.SelectionMode.NONE,
				min_children_per_line = window.is_narrow ? 1 : 2,
				max_children_per_line = window.is_narrow ? 1 : 2,
				column_spacing = window.is_narrow ? 0 : 8,
				row_spacing = window.is_narrow ? 0 : 6,
				margin_top = 12,
				margin_start = window.is_narrow ? 0 : 16,
				margin_end = window.is_narrow ? 0 : 16,
				css_classes = { "company-dashboard-places" }
			};
			var assets = new Argus.Controller.Widget.DashboardButton(
				"Assets",
				"Managed machines, software audits and upgrades");
			assets.clicked.connect(() => {
				this.window.tabs.select_key("assets");
			});
			lead.append(assets);
			var monitoring = new Argus.Controller.Widget.DashboardButton(
				"Monitoring",
				"Process and application issue status");
			monitoring.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
			});
			lead.append(monitoring);
			this.places = new Gtk.FlowBox() {
				homogeneous = true,
				selection_mode = Gtk.SelectionMode.NONE,
				min_children_per_line = window.is_narrow ? 1 : 2,
				max_children_per_line = window.is_narrow ? 1 : 2,
				column_spacing = window.is_narrow ? 0 : 8,
				row_spacing = window.is_narrow ? 0 : 6,
				margin_top = 12,
				margin_start = window.is_narrow ? 0 : 16,
				margin_end = window.is_narrow ? 0 : 16,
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
				"Scripts and configuration data checked out from Git");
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
				icon_name = "",
				label = "Deregister and disconnect",
				subtitle = "hold down to disconnect from the server and deregister",
				hexpand = true,
				margin_top = 0,
				margin_bottom = 18,
				margin_start = window.is_narrow ? 0 : 16,
				margin_end = window.is_narrow ? 0 : 16
			};
			this.remove_hold.add_css_class("company-dashboard-remove");
			this.remove_hold.short_click.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Hold down to disconnect from the server and deregister"));
			});
			this.remove_hold.confirmed.connect(() => {
				if (this.window.server.id < 0) {
					return;
				}
				this.window.activate_action("win.deregister", null);
			});
			this.footer = new Gtk.Box(Gtk.Orientation.VERTICAL, 8) {
				margin_top = 24,
				margin_bottom = 8,
				margin_start = 18,
				margin_end = 18,
				hexpand = true
			};
			this.footer.append(this.addresses_heading);
			this.footer.append(this.addresses_label);
			this.body = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true
			};
			this.body.append(lead);
			this.body.append(issues);
			this.body.append(this.places);
			this.body.append(this.bulk_row);
			this.body.append(this.remove_hold);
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
						if (e.code == (int) OLLMrpc.RpcErrorCode.METHOD_NOT_FOUND) {
							this.failed("This server does not have the company dashboard");
							return;
						}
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
		 * {@link reconnect} under the version line. Any other link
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
					this.reconnect.label = "Server disconnected - Reconnect";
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
			if (!this.editing) {
				this.company_name.label = this.window.server.title;
				this.company_name.visible = this.window.server.title != "";
				this.edit_company.visible = true;
			}
			this.version_label.label = "";
			this.version_label.visible = false;
			if (this.window.app.rpc.hello.version != "") {
				this.version_label.label = this.window.app.rpc.hello.version;
				this.version_label.visible = true;
			}
			this.footer.visible = this.window.server.addresses_subtitle != "";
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
			var summary = this.platforms.summary();
			if (this.version_label.label != "") {
				summary = this.version_label.label + " · " + summary;
			}
			this.version_label.label = summary;
			this.version_label.visible = true;
		}
	}
}
