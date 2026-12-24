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
	 * Machines that have one package name.
	 *
	 * A double-click or a long press on a Software grid opens this.
	 * The grid is {@link Argus.Controller.Store.PackageMachines}.
	 *
	 * The header closes the dialog.
	 *
	 * The title is Installation status, then the package name.
	 *
	 * A narrow window shortens the columns. Its header has the search button.
	 * Open shows Details, then Machines, at every width.
	 *
	 * Search and bulk actions sit on one page bar. A narrow window
	 * uses a search toggle that opens the search row below it.
	 *
	 * Holding Remove on Debian queues ''apt'' ''remove'' for this package name.
	 *
	 * Windows queues the uninstall command.
	 *
	 * It queues an upgrade of this package name.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var dialog = new Argus.Controller.Dialog.PackageMachines(window, "deb");
	 * dialog.open(window, row);
	 * }}}
	 */
	public class PackageMachines : Adw.Dialog
	{
		public Argus.Controller.Application app;
		private Argus.Controller.Store.PackageMachines store;
		private Argus.Controller.Store.TaskTarget tasks;
		private Argus.Controller.Filters.PackageMachines filter;
		private Adw.ToastOverlay toasts;
		private string kind = "";
		private string package_name = "";
		private string package_source = "";
		private Gtk.Box details_list;
		private Gtk.Box machines_page;
		private Adw.ViewStack pages;
		private Adw.ToggleGroup detail_tabs;
		private Gtk.ColumnViewColumn machines_column;
		private Gtk.SearchEntry search;
		/**
		 * Upgrade button, shown when a row has an update waiting.
		 */
		private Gtk.Button upgrade_button;
		private Argus.Controller.Window parent_window;
		private Argus.Controller.Widget.HoldButton remove_all_button;
		private Gtk.Box machines_filter_bar;
		private Gtk.Box? machines_search_row;
		private Gtk.ToggleButton? search_toggle;
		private Gtk.Label empty_label;
		private Gtk.Stack body;
		/**
		 * True while this dialog is on screen.
		 */
		public bool showing { get; private set; default = false; }

		/**
		 * @param window the controller window this dialog belongs to
		 * @param kind ''deb'', ''rpm'', or ''programs''
		 */
		public PackageMachines(Argus.Controller.Window window, string kind)
		{
			Object(
				title: "Installation status",
				content_width: 880,
				content_height: 520,
				can_close: true
			);
			this.app = window.app;
			this.kind = kind;
			this.parent_window = window;
			this.store = new Argus.Controller.Store.PackageMachines(window.app);
			this.tasks = new Argus.Controller.Store.TaskTarget(window.app);
			this.filter = new Argus.Controller.Filters.PackageMachines();
			var listed = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			var sorted = new Gtk.SortListModel(listed, null) {
				incremental = false
			};
			var grid = new Gtk.ColumnView(new Gtk.SingleSelection(sorted)) {
				hexpand = true,
				vexpand = true,
				show_row_separators = true
			};
			sorted.sorter = grid.sorter;
			var machines = new Gtk.SignalListItemFactory();
			machines.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				item.child = new Gtk.Label("") {
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END
				};
			});
			machines.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQV.PackageMachine) item.item;
				var label = (Gtk.Label) item.child;
				label.label = row.machine;
				label.tooltip_text = row.machine;
			});
			var machine_expr = new Gtk.PropertyExpression(
				typeof(Argus.Shared.SQV.PackageMachine), null, "machine");
			this.machines_column = new Gtk.ColumnViewColumn("Installed on these machines", machines) {
				expand = true,
				resizable = true,
				sorter = new Gtk.StringSorter(machine_expr) {
					ignore_case = true
				}
			};
			grid.append_column(this.machines_column);
			var users = new Gtk.SignalListItemFactory();
			users.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				item.child = new Gtk.Label("") {
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END
				};
			});
			users.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQV.PackageMachine) item.item;
				var label = (Gtk.Label) item.child;
				label.label = row.logged_in_users;
				label.tooltip_text = row.logged_in_users;
			});
			var users_expr = new Gtk.PropertyExpression(
				typeof(Argus.Shared.SQV.PackageMachine), null, "logged-in-users");
			var users_column = new Gtk.ColumnViewColumn("Logged in users", users) {
				fixed_width = 160,
				resizable = true,
				sorter = new Gtk.StringSorter(users_expr) {
					ignore_case = true
				}
			};
			if (window.is_narrow) {
				users_column.visible = false;
			}
			grid.append_column(users_column);
			var upgrades = new Gtk.SignalListItemFactory();
			upgrades.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var button = new Gtk.Button.from_icon_name("go-up-symbolic") {
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER,
					visible = false,
					tooltip_text = "Upgrade"
				};
				button.clicked.connect(() => {
					if (item.item == null) {
						return;
					}
					if (this.kind != "deb" && this.kind != "rpm") {
						return;
					}
					var row = (Argus.Shared.SQV.PackageMachine) item.item;
					if (row.update_since < 1) {
						return;
					}
					var ids = new Gee.ArrayList<int>();
					ids.add((int) row.agent_id);
					var daemon = this.app.rpc.hello;
					if (daemon.compare("0.1.154", 3) < 0) {
						this.toasts.add_toast(new Adw.Toast(
							"The server is not new enough to upgrade one package"));
						return;
					}
					var app = "apt";
					if (this.kind == "rpm") {
						app = "dnf";
					}
					this.tasks.run_script(
						"linux", app, "upgrade", ids, { this.package_name });
				});
				item.child = button;
			});
			upgrades.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQV.PackageMachine) item.item;
				var button = (Gtk.Button) item.child;
				button.visible = row.update_since > 0;
			});
			grid.append_column(new Gtk.ColumnViewColumn("", upgrades) {
				fixed_width = 48,
				resizable = false
			});
			var versions = new Gtk.SignalListItemFactory();
			versions.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				item.child = new Gtk.Label("") {
					xalign = 1,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END
				};
			});
			versions.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQV.PackageMachine) item.item;
				var label = (Gtk.Label) item.child;
				label.label = row.version;
				label.remove_css_class("version-spread");
				label.remove_css_class("version-current");
				if (row.update_since > 0) {
					label.add_css_class("version-spread");
					label.tooltip_text = "Update available";
					return;
				}
				label.add_css_class("version-current");
				label.tooltip_text = "Up to date";
			});
			var version_expr = new Gtk.PropertyExpression(
				typeof(Argus.Shared.SQV.PackageMachine), null, "version");
			var version_width = 180;
			if (window.is_narrow) {
				version_width = 90;
			}
			grid.append_column(new Gtk.ColumnViewColumn("Version", versions) {
				fixed_width = version_width,
				resizable = true,
				sorter = new Gtk.StringSorter(version_expr) {
					ignore_case = true
				}
			});
			if (this.kind == "deb" || this.kind == "programs") {
				var removes = new Gtk.SignalListItemFactory();
				removes.setup.connect((obj) => {
					var item = (Gtk.ListItem) obj;
					var hold = new Argus.Controller.Widget.HoldButton() {
						halign = Gtk.Align.CENTER,
						valign = Gtk.Align.CENTER,
						visible = false
					};
					hold.short_click.connect(() => {
						this.toasts.add_toast(new Adw.Toast("Click and hold to remove"));
					});
					hold.confirmed.connect(() => {
						if (item.item == null) {
							return;
						}
						var row = (Argus.Shared.SQV.PackageMachine) item.item;
						if (this.kind == "deb") {
							var ids = new Gee.ArrayList<int>();
							ids.add((int) row.agent_id);
							var daemon = this.app.rpc.hello;
							if (daemon.compare("0.1.154", 3) < 0) {
								this.toasts.add_toast(new Adw.Toast(
									"The server is not new enough to remove one package"));
								return;
							}
							this.tasks.run_script(
								"linux", "apt", "remove", ids, { this.package_name });
							return;
						}
						if (this.kind != "programs") {
							return;
						}
						var program = new Argus.Shared.OSQuery.Programs();
						program.name = this.package_name;
						program.uninstall_string = row.uninstall_string;
						if (program.silent_command() == "") {
							this.toasts.add_toast(new Adw.Toast(
								"No uninstall command found for " + this.package_name));
							return;
						}
						var ids = new Gee.ArrayList<int>();
						ids.add((int) row.agent_id);
						this.tasks.run_command(
							"Uninstall " + this.package_name, program.silent_command(), ids);
					});
					item.child = hold;
				});
				removes.bind.connect((obj) => {
					var item = (Gtk.ListItem) obj;
					var row = (Argus.Shared.SQV.PackageMachine) item.item;
					var hold = (Argus.Controller.Widget.HoldButton) item.child;
					hold.visible = this.kind == "deb" || row.uninstall_string.strip() != "";
					hold.tooltip_text = "Click and hold to remove";
				});
				grid.append_column(new Gtk.ColumnViewColumn("", removes) {
					fixed_width = 48,
					resizable = false
				});
			}
			this.search = new Gtk.SearchEntry() {
				placeholder_text = "Search machines or users",
				hexpand = true
			};
			this.empty_label = new Gtk.Label("No machines") {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				wrap = true
			};
			var wait = new Adw.Spinner() {
				width_request = 48,
				height_request = 48,
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			this.body = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.NONE
			};
			this.body.add_named(wait, "wait");
			var scroll = new Gtk.ScrolledWindow() {
				child = grid,
				hexpand = true,
				vexpand = true,
				min_content_height = 240,
				propagate_natural_width = false
			};
			if (window.is_narrow) {
				scroll.hscrollbar_policy = Gtk.PolicyType.NEVER;
			}
			this.body.add_named(scroll, "list");
			this.body.add_named(this.empty_label, "empty");
			this.upgrade_button = new Gtk.Button.with_label("Upgrade all") {
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER,
				visible = false
			};
			this.upgrade_button.clicked.connect(() => {
				if (this.kind != "deb" && this.kind != "rpm") {
					return;
				}
				var ids = new Gee.ArrayList<int>();
				for (uint i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.PackageMachine) this.store.get_item(i);
					if (row.update_since > 0) {
						ids.add((int) row.agent_id);
					}
				}
				if (ids.size < 1) {
					return;
				}
				var daemon = this.app.rpc.hello;
				if (daemon.compare("0.1.154", 3) < 0) {
					this.toasts.add_toast(new Adw.Toast(
						"The server is not new enough to upgrade one package"));
					return;
				}
				var app = "apt";
				if (this.kind == "rpm") {
					app = "dnf";
				}
				this.tasks.run_script("linux", app, "upgrade", ids, { this.package_name });
			});
			var header = new Adw.HeaderBar() {
				show_start_title_buttons = false,
				show_end_title_buttons = true
			};
			var page = new Gtk.Box(Gtk.Orientation.VERTICAL, 0);
			page.append(header);
			this.machines_page = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true
			};
			this.details_list = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				css_classes = { "vertical-list" },
				hexpand = true,
				valign = Gtk.Align.START
			};
			this.remove_all_button = new Argus.Controller.Widget.HoldButton() {
				label = "Remove all",
				halign = Gtk.Align.END,
				visible = false
			};
			this.remove_all_button.short_click.connect(() => {
				this.toasts.add_toast(new Adw.Toast(
					"Click and hold to remove from all machines"));
			});
			this.remove_all_button.confirmed.connect(() => {
				this.remove_all();
			});
			this.machines_filter_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			if (window.is_narrow) {
				this.search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search"
				};
				this.machines_search_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
				this.machines_search_row.append(this.search);
				this.search_toggle.toggled.connect(() => {
					this.machines_search_row.visible = this.search_toggle.active;
					if (this.search_toggle.active) {
						this.search.grab_focus();
					}
				});
				this.machines_filter_bar.append(this.search_toggle);
			}
			if (!window.is_narrow) {
				this.machines_filter_bar.append(this.search);
			}
			this.machines_filter_bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			this.machines_filter_bar.append(this.upgrade_button);
			this.machines_filter_bar.append(this.remove_all_button);
			this.machines_page.append(this.machines_filter_bar);
			if (this.machines_search_row != null) {
				this.machines_page.append(this.machines_search_row);
			}
			this.machines_page.append(this.body);
			this.detail_tabs = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				homogeneous = true,
				hexpand = true
			};
			this.detail_tabs.add(new Adw.Toggle() {
				name = "details",
				label = "Details"
			});
			this.detail_tabs.add(new Adw.Toggle() {
				name = "machines",
				label = "Machines"
			});
			this.pages = new Adw.ViewStack() {
				hexpand = true,
				vexpand = true
			};
			var details_scroll = new Gtk.ScrolledWindow() {
				child = this.details_list,
				hexpand = true,
				vexpand = true
			};
			this.pages.add_titled(details_scroll, "details", "Details");
			this.pages.add_titled(this.machines_page, "machines", "Machines");
			this.detail_tabs.notify["active-name"].connect(() => {
				this.pages.visible_child_name = this.detail_tabs.active_name;
			});
			var tab_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				margin_start = 12,
				margin_end = 12,
				margin_top = 4,
				margin_bottom = 4
			};
			tab_bar.append(this.detail_tabs);
			page.append(tab_bar);
			page.append(this.pages);
			this.toasts = new Adw.ToastOverlay() {
				child = page
			};
			this.child = this.toasts;
			this.search.search_changed.connect(() => {
				this.filter.search = this.search.text;
			});
			this.store.notify["busy"].connect(() => {
				if (this.store.busy) {
					this.body.visible_child_name = "wait";
					return;
				}
				var waiting = false;
				for (uint i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.PackageMachine) this.store.get_item(i);
					if (row.update_since > 0) {
						waiting = true;
						break;
					}
				}
				this.upgrade_button.visible = waiting &&
					(this.kind == "deb" || this.kind == "rpm");
				this.remove_all_button.visible =
					this.kind == "deb" || this.kind == "programs";
				if (window.is_narrow) {
					this.machines_column.title = "Machine";
				}
				if (!window.is_narrow) {
					this.machines_column.title = "Installed on these machines";
					if (this.store.get_n_items() == 1) {
						this.machines_column.title = "Installed on this machine";
					}
				}
				if (this.store.empty) {
					this.body.visible_child_name = "empty";
					return;
				}
				this.body.visible_child_name = "list";
			});
			this.store.failed.connect((heading, message) => {
				if (!this.showing) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.tasks.failed.connect((heading, message) => {
				if (!this.showing) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.tasks.submitted.connect((count) => {
				if (!this.showing) {
					return;
				}
				var label = count == 1 ?
					"Task created and running — view it in the Tasks tab" :
					count.to_string() + " tasks created and running — view them in the Tasks tab";
				this.toasts.add_toast(new Adw.Toast(label));
			});
			this.closed.connect(() => {
				this.showing = false;
			});
		}

		/**
		 * Read the wide ''/argusrm/columns/<table>.csv'' for the Details tab.
		 *
		 * The dialog fields follow the full CSV even when the window is narrow.
		 *
		 * @param table file name under columns without ''.csv''
		 * @return ordered {@link Argus.Controller.Store.ColumnSchema} rows
		 */
		private Gee.ArrayList<Argus.Controller.Store.ColumnSchema> read_detail_columns(string table)
		{
			var rows = new Gee.ArrayList<Argus.Controller.Store.ColumnSchema>();
			var text = (string) GLib.resources_lookup_data(
				"/argusrm/columns/" + table + ".csv",
				GLib.ResourceLookupFlags.NONE).get_data();
			var headings = true;
			foreach (var line in text.split("\n")) {
				if (line.strip() == "") {
					continue;
				}
				if (headings) {
					headings = false;
					continue;
				}
				var parts = line.strip().split(",");
				if (parts.length < 4) {
					continue;
				}
				if (parts[0].strip() == "" || parts[1].strip() == "") {
					continue;
				}
				var width = -1;
				if (!int.try_parse(parts[3].strip(), out width) || width < 1) {
					width = -1;
				}
				var format = "text";
				if (parts.length > 4 && parts[4].strip() != "") {
					format = parts[4].strip();
				}
				rows.add(new Argus.Controller.Store.ColumnSchema() {
					title = parts[0].strip(),
					name = parts[1].strip(),
					visible = parts[2].strip() == "ON",
					width = width,
					format = format,
					sort = parts.length > 5 && parts[5].strip() == "ON"
				});
			}
			return rows;
		}

		/**
		 * Column CSV name for the Details tab for this dialog kind.
		 */
		private string detail_table()
		{
			if (this.kind == "programs") {
				return "programs";
			}
			if (this.kind == "rpm") {
				return "rpm_packages";
			}
			return "deb_packages";
		}

		/**
		 * Fill {@link details_list} from the package column CSV and row.
		 */
		private void show_package_details(GLib.Object row)
		{
			var child = this.details_list.get_first_child();
			while (child != null) {
				var next = child.get_next_sibling();
				this.details_list.remove(child);
				child = next;
			}
			var columns = this.read_detail_columns(this.detail_table());
			var key_group = new Gtk.SizeGroup(Gtk.SizeGroupMode.HORIZONTAL);
			var section = new Gtk.ListBox() {
				selection_mode = Gtk.SelectionMode.NONE,
				show_separators = true,
				css_classes = { "vertical-list-rows" },
				hexpand = true
			};
			foreach (var col in columns) {
				if (col.format == "edit") {
					continue;
				}
				if (row.get_class().find_property(col.name) == null &&
						col.format != "kind") {
					continue;
				}
				var entry = col.display_value(row);
				if (entry.val.strip() == "") {
					continue;
				}
				var line = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
					css_classes = { "vertical-list-row" },
					hexpand = true
				};
				var key_label = new Gtk.Label(entry.key) {
					xalign = 0,
					yalign = 0,
					css_classes = { "dim-label", "vertical-list-key" }
				};
				key_group.add_widget(key_label);
				line.append(key_label);
				if (entry.css_class.has_prefix("status-")) {
					var status_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
						hexpand = true
					};
					status_box.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
						css_classes = { "status-dot", entry.css_class },
						halign = Gtk.Align.START,
						valign = Gtk.Align.CENTER
					});
					status_box.append(new Gtk.Label(entry.val) {
						xalign = 0,
						yalign = 0,
						hexpand = true,
						wrap = true,
						wrap_mode = Pango.WrapMode.WORD_CHAR,
						selectable = true,
						css_classes = { "vertical-list-value" }
					});
					if (entry.tooltip != "") {
						status_box.tooltip_text = entry.tooltip;
					}
					line.append(status_box);
				}
				if (!entry.css_class.has_prefix("status-")) {
					var val_label = new Gtk.Label(entry.val) {
						xalign = 0,
						yalign = 0,
						hexpand = true,
						wrap = true,
						wrap_mode = Pango.WrapMode.WORD_CHAR,
						selectable = true,
						valign = Gtk.Align.START,
						css_classes = { "vertical-list-value" }
					};
					if (entry.css_class != "") {
						val_label.add_css_class(entry.css_class);
					}
					if (entry.tooltip != "") {
						val_label.tooltip_text = entry.tooltip;
					}
					line.append(val_label);
				}
				section.append(line);
			}
			this.details_list.append(section);
		}

		private void remove_all()
		{
			if (this.kind == "deb") {
				var ids = new Gee.ArrayList<int>();
				for (uint i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.PackageMachine) this.store.get_item(i);
					if (row.agent_id < 1) {
						continue;
					}
					ids.add((int) row.agent_id);
				}
				if (ids.size < 1) {
					return;
				}
				var daemon = this.app.rpc.hello;
				if (daemon.compare("0.1.154", 3) < 0) {
					this.toasts.add_toast(new Adw.Toast(
						"The server is not new enough to remove one package"));
					return;
				}
				this.tasks.run_script("linux", "apt", "remove", ids, { this.package_name });
				return;
			}
			if (this.kind != "programs") {
				return;
			}
			var grouped = new Gee.HashMap<string, Gee.ArrayList<int>>();
			var total = 0;
			for (uint i = 0; i < this.store.get_n_items(); i++) {
				var row = (Argus.Shared.SQV.PackageMachine) this.store.get_item(i);
				if (row.agent_id < 1) {
					continue;
				}
				var program = new Argus.Shared.OSQuery.Programs();
				program.name = this.package_name;
				program.uninstall_string = row.uninstall_string;
				var cmd = program.silent_command();
				if (cmd == "") {
					continue;
				}
				if (!grouped.has_key(cmd)) {
					grouped.set(cmd, new Gee.ArrayList<int>());
				}
				var ids = grouped.get(cmd);
				if (!ids.contains((int) row.agent_id)) {
					ids.add((int) row.agent_id);
					total++;
				}
			}
			if (total < 1) {
				this.toasts.add_toast(new Adw.Toast(
					"No uninstall command found for " + this.package_name));
				return;
			}
			foreach (var entry in grouped.entries) {
				this.tasks.run_command(
					"Uninstall " + this.package_name, entry.key, entry.value);
			}
		}

		/**
		 * Show the dialog and load machines for this row.
		 *
		 * @param parent window the dialog is attached to
		 * @param row fleet or machine package row
		 */
		public void open(Gtk.Widget parent, GLib.Object row)
		{
			if (this.showing) {
				return;
			}
			var name_val = GLib.Value(GLib.Type.STRING);
			row.get_property("name", ref name_val);
			this.package_name = name_val.get_string();
			this.package_source = "";
			if (this.kind == "programs") {
				var source_val = GLib.Value(GLib.Type.STRING);
				row.get_property("source", ref source_val);
				this.package_source = source_val.get_string();
			}
			var title_name = this.package_name;
			if (row.get_class().find_property("view-name") != null) {
				var view_val = GLib.Value(GLib.Type.STRING);
				row.get_property("view-name", ref view_val);
				title_name = view_val.get_string();
			}
			this.title = "Status - " + title_name;
			if (this.parent_window.is_narrow) {
				this.title = title_name;
			}
			if (this.search_toggle != null) {
				this.search_toggle.active = false;
			}
			if (this.machines_search_row != null) {
				this.machines_search_row.visible = false;
			}
			this.search.text = "";
			this.filter.search = "";
			this.show_package_details(row);
			this.detail_tabs.active_name = "details";
			this.showing = true;
			this.present(parent);
			this.store.load(this.package_name, this.kind, this.package_source);
		}
	}
}
