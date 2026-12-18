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
	 *
	 * The desktop search sits beside Upgrade all.
	 *
	 * Uninstall opens {@link AptDepends} on Debian and queues a command on Windows.
	 *
	 * It queues an upgrade of this package name.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var dialog = new Argus.Controller.Dialog.PackageMachines(window, "deb");
	 * dialog.open(window, "bash");
	 * }}}
	 */
	public class PackageMachines : Adw.Dialog
	{
		public Argus.Controller.Application app;
		private Argus.Controller.Store.PackageMachines store;
		private Argus.Controller.Store.TaskTarget tasks;
		private Argus.Controller.Filters.PackageMachines filter;
		private Argus.Controller.Dialog.AptDepends depends;
		private Adw.ToastOverlay toasts;
		private string kind = "";
		private string package_name = "";
		private Gtk.ColumnViewColumn machines_column;
		private Gtk.SearchEntry search;
		/**
		 * Upgrade button, shown when a row has an update waiting.
		 */
		private Gtk.Button upgrade_button;
		private Argus.Controller.Window parent_window;
		private Argus.Controller.Widget.HoldButton remove_all_button;
		private Gtk.Box actions_row;
		private Gtk.ToggleButton? search_toggle;
		private Gtk.Box? narrow_search_bar;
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
			this.depends = new Argus.Controller.Dialog.AptDepends(window.app);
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
					var daemon = new OLLMrpc.Daemon();
					var live = this.app.rpc as Argus.Controller.Session;
					if (live != null) {
						daemon = live.greeted;
					}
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
							this.depends.open(this, this.package_name);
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
				var daemon = new OLLMrpc.Daemon();
				var live = this.app.rpc as Argus.Controller.Session;
				if (live != null) {
					daemon = live.greeted;
				}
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
			this.actions_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_start = 16,
				margin_end = 16,
				margin_top = 8,
				margin_bottom = 8,
				spacing = 12
			};
			this.actions_row.append(this.upgrade_button);
			this.actions_row.append(this.remove_all_button);
			if (window.is_narrow) {
				this.narrow_search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					hexpand = true,
					visible = false,
					margin_start = 16,
					margin_end = 16,
					margin_top = 8,
					margin_bottom = 8
				};
				this.narrow_search_bar.append(this.search);
				this.search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search"
				};
				this.search_toggle.toggled.connect(() => {
					this.narrow_search_bar.visible = this.search_toggle.active;
					if (this.search_toggle.active) {
						this.search.grab_focus();
					}
				});
				header.pack_start(this.search_toggle);
				page.append(this.narrow_search_bar);
			}
			if (!window.is_narrow) {
				var tools = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
					margin_start = 16,
					margin_end = 16,
					margin_top = 8,
					margin_bottom = 8
				};
				tools.append(this.search);
				page.append(tools);
			}
			page.append(this.actions_row);
			page.append(this.body);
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
				var notice = new Argus.Shared.Notice(heading, message);
				notice.add_response("ok", "OK");
				notice.present(this);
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

		private void remove_all()
		{
			if (this.kind == "deb") {
				this.depends.open(this.parent_window, this.package_name);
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
		 * Show the dialog and load machines for ''name''.
		 *
		 * @param parent window the dialog is attached to
		 * @param name package or program name
		 */
		public void open(Gtk.Widget parent, string name)
		{
			if (this.showing) {
				return;
			}
			this.package_name = name;
			this.title = "Status - " + name;
			if (this.search_toggle != null) {
				this.search_toggle.active = false;
			}
			if (this.narrow_search_bar != null) {
				this.narrow_search_bar.visible = false;
			}
			this.search.text = "";
			this.filter.search = "";
			this.showing = true;
			this.present(parent);
			this.store.load(name, this.kind);
		}
	}
}
