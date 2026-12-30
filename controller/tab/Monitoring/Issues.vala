/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Tab.Monitoring
{
	/**
	 * Current monitoring issues and the lower detail tabs.
	 *
	 * The list refreshes while this page is visible. The lower
	 * tabs stay hidden until one issue is selected. Output lists
	 * that issue. History stays empty. Edit opens that machine's
	 * check in Edit Monitor.
	 */
	public class Issues : Argus.Controller.Tab.Base
	{
		private Argus.Controller.Store.Monitoring.Issues store;
		private Argus.Controller.Filters.MonitorIssues filter;
		private Argus.Controller.Dialog.EditMonitor dialog;
		private Argus.Controller.Window window;
		private Argus.Controller.Store.TaskTarget tasks;
		private Gtk.MenuButton resolve;
		private uint resolve_epoch = 0;
		private uint refresh_id = 0;
		/**
		 * Split between the issue list and the detail pane.
		 *
		 * A {@link Gtk.Box} on Android, with a separator
		 * between the list and the details. A {@link Gtk.Paned}
		 * on the desktop.
		 */
		private Gtk.Widget split;
		private Gtk.ToggleButton ok_dot;
		private Gtk.ToggleButton untested_dot;
		private Gtk.ToggleButton warning_dot;
		private Gtk.ToggleButton critical_dot;
		private Argus.Controller.Widget.MachineDrop machine_drop;
		/**
		 * Output and History pages.
		 */
		public Adw.ViewStack pages;
		/**
		 * Switcher for {@link pages}.
		 */
		public Adw.ToggleGroup tabs;

		/**
		 * Build the Active Issues grid, the Output page, and History.
		 *
		 * @param window desktop controller window
		 */
		public Issues(Argus.Controller.Window window)
		{
			base("monitor_issues", "view-status-output");
			this.core_columns = { "display-status", "view-machine", "view-status-output" };
			this.add_css_class("monitor-issues");
			this.store = new Argus.Controller.Store.Monitoring.Issues(window.app);
			this.window = window;
			this.tasks = new Argus.Controller.Store.TaskTarget(window.app);
			this.filter = new Argus.Controller.Filters.MonitorIssues();
			this.dialog = new Argus.Controller.Dialog.EditMonitor(window.app);
			this.dialog.saved.connect(() => {
				this.store.load.begin();
			});
			this.column_grid(new Gtk.FilterListModel(this.store, this.filter), true);
			var selection = (Gtk.MultiSelection) this.grid.model;

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search issues…",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			var status = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
			this.ok_dot = new Gtk.ToggleButton() {
				tooltip_text = "OK",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-ok" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			this.untested_dot = new Gtk.ToggleButton() {
				tooltip_text = "Untested",
				active = true,
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-all" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			this.warning_dot = new Gtk.ToggleButton() {
				tooltip_text = "Warning",
				active = true,
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-warn" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			this.critical_dot = new Gtk.ToggleButton() {
				tooltip_text = "Critical",
				active = true,
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-bad" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			status.append(this.ok_dot);
			status.append(this.untested_dot);
			status.append(this.warning_dot);
			status.append(this.critical_dot);
			Gtk.ToggleButton[] dots = {
				this.ok_dot, this.untested_dot, this.warning_dot, this.critical_dot
			};
			foreach (var dot in dots) {
				dot.notify["active"].connect(() => {
					this.filter.states = 0;
					if (this.ok_dot.active) {
						this.filter.states |= 1 << (int) Argus.Shared.Monitoring.CheckStatus.OK;
					}
					if (this.untested_dot.active) {
						this.filter.states |= 1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN;
					}
					if (this.warning_dot.active) {
						this.filter.states |= 1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING;
					}
					if (this.critical_dot.active) {
						this.filter.states |= 1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL;
					}
				});
			}
			this.machine_drop = new Argus.Controller.Widget.MachineDrop(this.window.app, this.toasts);
			this.machine_drop.notify["agent-id"].connect(() => {
				this.filter.agent_id = this.machine_drop.agent_id;
			});

			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 8,
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12
			};
			Gtk.Box search_bar = null;
			if (this.window.is_narrow) {
				toolbar.spacing = 6;
				search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					margin_bottom = 4,
					margin_start = 12,
					margin_end = 12,
					hexpand = true,
					visible = false
				};
				var search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search"
				};
				search_bar.append(search);
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
				toolbar.append(search_toggle);
				this.machine_drop.hexpand = true;
			}
			if (!this.window.is_narrow) {
				toolbar.append(search);
			}
			toolbar.append(this.machine_drop);
			toolbar.append(status);
			var update = new Gtk.Button() {
				visible = false
			};
			if (this.window.is_narrow) {
				update.icon_name = "view-refresh-symbolic";
				update.tooltip_text = "Refresh";
			} else {
				update.label = "Refresh";
				update.icon_name = "view-refresh-symbolic";
			}
			if (!this.window.is_narrow) {
				toolbar.append(update);
			}
			this.store.bind_property("checking", update, "sensitive",
				GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
			selection.selection_changed.connect((position, count) => {
				update.visible = !selection.get_selection().is_empty();
			});
			selection.items_changed.connect((position, removed, added) => {
				update.visible = !selection.get_selection().is_empty();
			});
			update.clicked.connect(() => {
				var positions = selection.get_selection();
				if (positions.is_empty()) {
					return;
				}
				var ids = new int[(int) positions.get_size()];
				for (var i = 0; i < ids.length; i++) {
					var row = (Argus.Shared.SQT.MonitorState) selection.get_item(positions.get_nth((uint) i));
					ids[i] = (int) row.check_id;
				}
				this.store.check.begin(ids);
			});
			this.content.append(toolbar);
			if (search_bar != null) {
				this.content.append(search_bar);
			}

			this.pages = new Adw.ViewStack() { vexpand = true };
			var output = new Output();
			this.pages.add_titled(output, "output", "Output");
			this.pages.add_titled(new Gtk.Box(Gtk.Orientation.VERTICAL, 0), "history", "History");
			this.tabs = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				valign = Gtk.Align.CENTER
			};
			this.tabs.add(new Adw.Toggle() {
				name = "output",
				label = "Output"
			});
			this.tabs.add(new Adw.Toggle() {
				name = "history",
				label = "History"
			});
			this.tabs.active_name = "output";
			this.tabs.notify["active-name"].connect(() => {
				var name = this.tabs.active_name;
				if (name == null || name == "") {
					return;
				}
				this.pages.visible_child_name = name;
			});
			var tab_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 6,
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12
			};
			tab_row.append(this.tabs);
			tab_row.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			var edit = new Gtk.Button.from_icon_name("document-edit-symbolic") {
				tooltip_text = "Edit",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			edit.clicked.connect(() => {
				var picked = selection.get_selection();
				if (picked.get_size() != 1) {
					return;
				}
				var check = (Argus.Shared.SQT.MonitorState) selection.get_item(picked.get_nth(0));
				var summary = new Argus.Shared.SQV.MonitorSummary() {
					check_name = check.view_check_name,
					service_description = check.view_service_description
				};
				summary.settings = new Argus.Shared.SQT.MonitorService() {
					check_name = check.view_check_name,
					service_description = check.view_service_description,
					enabled = check.view_global_enabled ? 1 : 0,
					check_interval_sec = check.view_interval,
					timeout_sec = check.view_timeout,
					retry_interval_sec = check.view_retry,
					max_check_attempts = check.view_attempts
				};
				if (!check.view_overriding) {
					this.dialog.open(this, summary, check.view_machine, check.check_id);
					return;
				}
				this.dialog.open(this, summary, check.view_machine, check.check_id,
					new Argus.Shared.SQT.MonitorService() {
						check_id = check.check_id,
						service_description = check.view_override_description,
						check_interval_sec = check.view_override_interval,
						timeout_sec = check.view_override_timeout,
						retry_interval_sec = check.view_override_retry,
						max_check_attempts = check.view_override_attempts
					});
			});
			tab_row.append(edit);
			if (this.window.is_narrow) {
				tab_row.append(update);
			}
			this.resolve = new Gtk.MenuButton() {
				label = "Resolve",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER,
				visible = false
			};
			// Action target: menu epoch, script ID, agent ID, check, title.
			var run = new GLib.SimpleAction("run", new GLib.VariantType("(uxiss)"));
			run.activate.connect((target) => {
				this.run_resolution.begin(target);
			});
			var actions = new GLib.SimpleActionGroup();
			actions.add_action(run);
			this.resolve.insert_action_group("resolve", actions);
			tab_row.append(this.resolve);
			var details = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				visible = false,
				hexpand = true,
				vexpand = true
			};
			details.append(tab_row);
			details.append(this.pages);
#if ANDROID
			var sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true
			};
			box.append(this.overlay);
			box.append(sep);
			box.append(details);
			this.split = box;
#else
			var paned = new Gtk.Paned(Gtk.Orientation.VERTICAL) {
				start_child = this.overlay,
				end_child = details,
				resize_start_child = true,
				resize_end_child = true,
				shrink_end_child = true,
				vexpand = true
			};
			this.split = paned;
#endif
			selection.selection_changed.connect(() => {
				this.show_issue.begin(selection, output, details);
			});
			selection.items_changed.connect(() => {
				this.show_issue.begin(selection, output, details);
			});
			this.dialog.saved.connect(() => {
				this.show_issue.begin(selection, output, details);
			});
			this.content.append(this.split);
			this.store.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast("Could not load active issues: " + message));
			});
			this.store.check_failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast(message));
			});
			this.map.connect(() => {
				this.store.load.begin();
				this.machine_drop.fill.begin();
				this.refresh_id = GLib.Timeout.add_seconds(30, () => {
					this.store.load.begin(true);
					return GLib.Source.CONTINUE;
				});
			});
			this.unmap.connect(() => {
				GLib.Source.remove(this.refresh_id);
				this.refresh_id = 0;
			});
		}

		/**
		 * Show the issue details and populate its Resolve menu.
		 *
		 * Machine offers take precedence over global offers. A newer
		 * selection or edit invalidates this lookup and its actions.
		 *
		 * @param selection active issues selection
		 * @param output current check output page
		 * @param details lower details pane
		 */
		private async void show_issue(
			Gtk.MultiSelection selection,
			Output output,
			Gtk.Box details
		) {
			var epoch = ++this.resolve_epoch;
			this.resolve.visible = false;
			this.resolve.set_menu_model(null);
			var picked = selection.get_selection();
			if (picked.get_size() != 1) {
				output.store.clear();
				details.visible = false;
#if ANDROID
				var hidden = (Gtk.Separator) ((Gtk.Box) this.split).get_first_child().get_next_sibling();
				hidden.visible = false;
				this.overlay.height_request = -1;
				this.overlay.vexpand = true;
#endif
				return;
			}
			if (!details.visible) {
				details.visible = true;
#if ANDROID
				var shown = (Gtk.Separator) ((Gtk.Box) this.split).get_first_child().get_next_sibling();
				shown.visible = true;
				this.overlay.vexpand = false;
				this.overlay.height_request = this.split.get_height() * 6 / 10;
				if (this.overlay.height_request < 1) {
					this.add_tick_callback(() => {
						if (this.split.get_height() < 1) {
							return true;
						}
						this.overlay.height_request = this.split.get_height() * 6 / 10;
						return false;
					});
				}
#else
				var paned = (Gtk.Paned) this.split;
				paned.position = paned.get_height() / 2;
#endif
			}
			var issue = (Argus.Shared.SQT.MonitorState) selection.get_item(picked.get_nth(0));
			output.store.load_object(issue);

			// Snapshot values because refreshes can update the issue in place.
			var check_name = issue.view_check_name;
			var check_id = (int) issue.check_id;
			var agent_id = (int) issue.agent_id;
			Gee.ArrayList<Argus.Shared.SQT.Script> scripts;
			try {
				scripts = yield this.offers(check_name, check_id);
				if (epoch == this.resolve_epoch && scripts.size == 0 && check_id > 0) {
					scripts = yield this.offers(check_name, 0);
				}
			} catch (GLib.Error e) {
				if (epoch == this.resolve_epoch) {
					this.toasts.add_toast(new Adw.Toast(@"Could not load resolutions: $(e.message)"));
				}
				return;
			}
			if (epoch != this.resolve_epoch || scripts.size == 0) {
				return;
			}

			var menu = new GLib.Menu();
			foreach (var script in scripts) {
				var item = new GLib.MenuItem(script.view_file, null);
				item.set_action_and_target_value("resolve.run",
					new GLib.Variant("(uxiss)", epoch, script.id, agent_id, check_name, script.view_file));
				menu.append_item(item);
			}
			this.resolve.menu_model = menu;
			this.resolve.visible = true;
		}

		/**
		 * Load the offered scripts for one resolution scope.
		 *
		 * @param check_name check name used for the global scope
		 * @param check_id machine check ID, or zero for global offers
		 * @return scripts marked as offered in that scope
		 * @throws GLib.Error if the lookup fails
		 */
		private async Gee.ArrayList<Argus.Shared.SQT.Script> offers(string check_name, int check_id)
			throws GLib.Error
		{
			var request = new OLLMrpc.Request();
			request.method = "Script.resolutions";
			request.args = OLLMrpc.args("si", check_name, check_id);
			var response = yield this.window.app.rpc.call(request);
			if (response.error != null) {
				throw new GLib.IOError.FAILED(response.error.message);
			}
			var offered = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			if (response.retval.type() == GLib.Type.INVALID) {
				return offered;
			}
			var scripts = (Gee.ArrayList<Argus.Shared.SQT.Script>) response.retval.get_object();
			foreach (var script in scripts) {
				if (script.resolution_is_selected) {
					offered.add(script);
				}
			}
			return offered;
		}

		/**
		 * Queue the chosen resolution and open its run in Tasks.
		 *
		 * @param target the ''resolve.run'' action target tuple
		 */
		private async void run_resolution(GLib.Variant target)
		{
			uint epoch;
			int64 script_id;
			int agent_id;
			string check_name, title;
			target.get("(uxiss)", out epoch, out script_id, out agent_id, out check_name, out title);
			if (epoch != this.resolve_epoch || !this.resolve.sensitive) {
				return;
			}

			var task = new Argus.Shared.SQT.Task();
			task.name = title;
			task.is_script = true;
			task.script_id = script_id;
			task.post_exec_check = check_name;
			this.resolve.sensitive = false;
			var targets = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			try {
				targets = yield this.tasks.submit(task, { agent_id });
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast(@"Could not queue resolution: $(e.message)"));
				return;
			} finally {
				this.resolve.sensitive = true;
			}
			if (targets.size != 1 || targets.get(0).id < 1) {
				this.toasts.add_toast(new Adw.Toast("The server did not return a resolution target."));
				return;
			}
			this.window.tabs.places.select_row(this.window.tabs.tasks_row);
			this.window.tasks_page.focus_id = targets.get(0).id;
		}

		/**
		 * Set the Active Issues dots from the dashboard.
		 *
		 * @param status dashboard tile. ''WARNING'' also presses untested
		 */
		public void show_status(Argus.Shared.Monitoring.CheckStatus status)
		{
			this.ok_dot.active = false;
			this.untested_dot.active = false;
			this.warning_dot.active = false;
			this.critical_dot.active = false;
			switch (status) {
				case Argus.Shared.Monitoring.CheckStatus.WARNING:
					this.untested_dot.active = true;
					this.warning_dot.active = true;
					this.filter.states = (1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN);
					break;

				case Argus.Shared.Monitoring.CheckStatus.CRITICAL:
					this.critical_dot.active = true;
					this.filter.states = 1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL;
					break;
			}
			this.machine_drop.selected = 0;
			this.filter.agent_id = 0;
		}
	}
}
