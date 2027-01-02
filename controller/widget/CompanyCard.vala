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

using Argus.Shared.Monitoring;

namespace Argus.Controller.Widget
{
	/**
	 * One company on the companies overview.
	 *
	 * Bound to one {@link Argus.Controller.SQT.Server} on
	 * {@link Argus.Controller.Store.Server}. The last fill stays
	 * on that store. The name opens that company's dashboard.
	 * The card draws the first five critical rows and the first
	 * five warning rows.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var card = new Argus.Controller.Widget.CompanyCard(window, store);
	 * }}}
	 */
	public class CompanyCard : Gtk.Box
	{
		/**
		 * Controller window this card belongs to.
		 */
		public Argus.Controller.Window window;
		/**
		 * Company list this card binds against.
		 */
		public Argus.Controller.Store.Server store;
		/**
		 * Saved company this card is bound to.
		 */
		public Argus.Controller.SQT.Server server {
			get; set; default = new Argus.Controller.SQT.Server();
		}
		/**
		 * Platform rows for this company.
		 */
		public Argus.Controller.Store.CompanyPlatform platforms {
			get; set; default = new Argus.Controller.Store.CompanyPlatform();
		}
		public Gtk.Button name_button;
		public Gtk.Label assets_summary;
		public Gtk.Button critical_pill;
		public Gtk.Button warnings_pill;
		public Gtk.Label critical_count;
		public Gtk.Label warnings_count;
		public Gtk.Button bulk_row;
		public Gtk.Label bulk_label;
		public Gtk.Button expand;
		public Argus.Controller.Store.MonitorState critical_store {
			get; set; default = new Argus.Controller.Store.MonitorState();
		}
		public Argus.Controller.Store.MonitorState warning_store {
			get; set; default = new Argus.Controller.Store.MonitorState();
		}
		public Gtk.Button critical;
		public Gtk.Button warnings;
		public Gtk.Box issues;
		public Gtk.Box pills;
		private bool collapsed = false;

		/**
		 * Build one company card.
		 *
		 * @param window the controller window this card belongs to
		 * @param store company list this card binds against
		 */
		public CompanyCard(Argus.Controller.Window window, Argus.Controller.Store.Server store)
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0,
				hexpand: true
			);
			this.window = window;
			this.store = store;
			this.add_css_class("companies-card");
			var pointer = new Gdk.Cursor.from_name("pointer", null);
			this.name_button = new Gtk.Button.with_label(this.server.title) {
				halign = Gtk.Align.START,
				hexpand = true,
				css_classes = { "flat", "companies-name" },
				cursor = pointer
			};
			this.assets_summary = new Gtk.Label("") {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "company-dashboard-meta" },
				visible = false
			};
			this.critical_count = new Gtk.Label("0 Critical") {
				halign = Gtk.Align.CENTER
			};
			this.warnings_count = new Gtk.Label("0 Warning") {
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
				cursor = pointer,
				visible = false
			};
			var warnings_pill_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
			warnings_pill_box.append(new Gtk.Label("●") {
				css_classes = { "company-dashboard-dot" }
			});
			warnings_pill_box.append(this.warnings_count);
			this.warnings_pill = new Gtk.Button() {
				child = warnings_pill_box,
				css_classes = { "company-dashboard-pill", "pill-zero" },
				cursor = pointer,
				visible = false
			};
			this.pills = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8);
			this.pills.append(this.critical_pill);
			this.pills.append(this.warnings_pill);
			this.bulk_label = new Gtk.Label("Bulk registration active") {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true
			};
			this.bulk_row = new Gtk.Button() {
				child = this.bulk_label,
				visible = false,
				css_classes = { "companies-bulk" },
				cursor = pointer
			};
			this.expand = new Gtk.Button.from_icon_name("pan-up-symbolic") {
				visible = false,
				css_classes = { "flat" },
				cursor = pointer,
				tooltip_text = "Collapse"
			};
			var header = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				hexpand = true,
				margin_top = 10,
				margin_start = 12,
				margin_end = 8
			};
			header.append(this.name_button);
			if (!this.window.is_narrow) {
				header.append(this.pills);
			}
			header.append(this.bulk_row);
			header.append(this.expand);
			this.append(header);
			this.assets_summary.margin_start = 12;
			this.assets_summary.margin_end = 12;
			this.append(this.assets_summary);
			if (this.window.is_narrow) {
				this.pills.margin_top = 8;
				this.pills.margin_start = 12;
				this.pills.margin_end = 12;
				this.append(this.pills);
			}
			var pointer_issue = new Gdk.Cursor.from_name("pointer", null);
			var critical_factory = new Gtk.SignalListItemFactory();
			critical_factory.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var line = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
					hexpand = true
				};
				line.append(new Gtk.Label("●") {
					css_classes = { "company-dashboard-dot" },
					valign = Gtk.Align.CENTER
				});
				line.append(new Gtk.Label("") {
					halign = Gtk.Align.START,
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END,
					css_classes = { "company-dashboard-issue-line" }
				});
				item.child = line;
			});
			critical_factory.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var issue = (Argus.Shared.SQT.MonitorState) item.item;
				var line = (Gtk.Box) item.child;
				((Gtk.Label) line.get_last_child()).label = issue.view_issue_line;
			});
			this.critical = new Gtk.Button() {
				child = new Gtk.ListView(
					new Gtk.NoSelection(new Gtk.SliceListModel(this.critical_store, 0, 5)),
					critical_factory) {
					can_target = false,
					hexpand = true
				},
				hexpand = true,
				css_classes = { "company-dashboard-issue", "company-dashboard-critical" },
				cursor = pointer_issue,
				visible = false
			};
			this.critical_store.items_changed.connect(() => {
				this.critical.visible = this.critical_store.get_n_items() > 0;
			});
			var warning_factory = new Gtk.SignalListItemFactory();
			warning_factory.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var line = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
					hexpand = true
				};
				line.append(new Gtk.Label("●") {
					css_classes = { "company-dashboard-dot" },
					valign = Gtk.Align.CENTER
				});
				line.append(new Gtk.Label("") {
					halign = Gtk.Align.START,
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END,
					css_classes = { "company-dashboard-issue-line" }
				});
				item.child = line;
			});
			warning_factory.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var issue = (Argus.Shared.SQT.MonitorState) item.item;
				var line = (Gtk.Box) item.child;
				((Gtk.Label) line.get_last_child()).label = issue.view_issue_line;
			});
			this.warnings = new Gtk.Button() {
				child = new Gtk.ListView(
					new Gtk.NoSelection(new Gtk.SliceListModel(this.warning_store, 0, 5)),
					warning_factory) {
					can_target = false,
					hexpand = true
				},
				hexpand = true,
				css_classes = { "company-dashboard-issue", "company-dashboard-warning" },
				cursor = pointer_issue,
				visible = false
			};
			this.warning_store.items_changed.connect(() => {
				this.warnings.visible = this.warning_store.get_n_items() > 0;
			});
			this.issues = new Gtk.Box(
				this.window.is_narrow ? Gtk.Orientation.VERTICAL : Gtk.Orientation.HORIZONTAL,
				8) {
				margin_top = 10,
				margin_bottom = 10,
				margin_start = 12,
				margin_end = 12,
				hexpand = true,
				visible = false
			};
			this.issues.append(this.critical);
			this.issues.append(this.warnings);
			this.append(this.issues);
			this.name_button.clicked.connect(() => {
				this.on_click("company-dashboard", CheckStatus.CRITICAL);
			});
			this.critical_pill.clicked.connect(() => {
				this.on_click("monitoring", CheckStatus.CRITICAL);
			});
			this.warnings_pill.clicked.connect(() => {
				this.on_click("monitoring", CheckStatus.WARNING);
			});
			this.critical.clicked.connect(() => {
				this.on_click("monitoring", CheckStatus.CRITICAL);
			});
			this.warnings.clicked.connect(() => {
				this.on_click("monitoring", CheckStatus.WARNING);
			});
			this.bulk_row.clicked.connect(() => {
				this.on_click("registration", CheckStatus.CRITICAL);
			});
			this.expand.clicked.connect(() => {
				this.collapsed = !this.collapsed;
				this.issues.visible = !this.collapsed &&
					(this.store.detail(this.server.name).critical_count > 0 ||
					this.store.detail(this.server.name).warning_count > 0);
				this.expand.icon_name = "pan-up-symbolic";
				this.expand.tooltip_text = "Collapse";
				if (this.collapsed) {
					this.expand.icon_name = "pan-down-symbolic";
					this.expand.tooltip_text = "Expand";
				}
			});
			this.notify.connect(this.on_notify);
			this.platforms.items_changed.connect(() => {
				this.notify_property("server");
			});
			this.notify_property("server");
		}

		/**
		 * Open this company on the named place.
		 *
		 * The open company switches the current window.
		 * Another company sets ''open_after'', then opens that company.
		 *
		 * @param key place to open, such as ''company-dashboard''
		 * @param status Monitoring filter when ''key'' is ''monitoring''
		 */
		private void on_click(string key, CheckStatus status)
		{
			if (this.server.name == this.window.server.name) {
				this.window.tabs.select_key(key);
				if (key == "monitoring") {
					this.window.monitoring_page.show_issues(status);
				}
				if (key == "registration") {
					this.window.register_page.focus_pending();
				}
				return;
			}
			if (this.server.id < 0) {
				this.window.app.setup.open_after = key;
				this.window.app.setup.status = status;
				this.window.app.setup.open_demo();
				return;
			}
			var open = new Argus.Controller.Dialog.Bootstrap(
				this.window.app, this.server.name, this.window);
			open.open_after = key;
			open.status = status;
		}

		/**
		 * Paint this card from the bound company.
		 *
		 * @param pspec changed property
		 */
		private void on_notify(GLib.ParamSpec pspec)
		{
			this.name_button.label = this.server.title;
			this.assets_summary.visible = this.store.filled(this.server.name);
			this.critical_pill.visible = this.store.filled(this.server.name);
			this.warnings_pill.visible = this.store.filled(this.server.name);
			if (!this.store.filled(this.server.name)) {
				this.issues.visible = false;
				this.expand.visible = false;
				this.bulk_row.visible = false;
				this.remove_css_class("companies-card-hot");
				return;
			}
			this.assets_summary.label = this.platforms.summary();
			this.critical_count.label =
				this.store.detail(this.server.name).critical_count.to_string() + " Critical";
			this.warnings_count.label =
				this.store.detail(this.server.name).warning_count.to_string() + " Warning";
			this.critical_pill.css_classes = { "company-dashboard-pill", "pill-zero" };
			if (this.store.detail(this.server.name).critical_count > 0) {
				this.critical_pill.css_classes = { "company-dashboard-pill", "pill-hot" };
			}
			this.warnings_pill.css_classes = { "company-dashboard-pill", "pill-zero" };
			if (this.store.detail(this.server.name).warning_count > 0) {
				this.warnings_pill.css_classes = { "company-dashboard-pill", "pill-warm" };
			}
			this.bulk_row.visible = this.store.detail(this.server.name).bulk_on;
			this.bulk_label.label = "Bulk registration open (auto accept on)";
			if (!this.store.detail(this.server.name).auto_accept) {
				this.bulk_label.label = "Bulk registration active";
			}
			var has_issues = this.store.detail(this.server.name).critical_count > 0 ||
				this.store.detail(this.server.name).warning_count > 0;
			this.expand.visible = has_issues;
			this.issues.visible = has_issues && !this.collapsed;
			this.remove_css_class("companies-card-hot");
			if (has_issues) {
				this.add_css_class("companies-card-hot");
			}
		}
	}
}
