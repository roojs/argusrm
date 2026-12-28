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
	 * Assets page inside the Edit Monitor dialog.
	 *
	 * Uses {@link Store.Monitoring.EditAssets} to stage changes to
	 * each machine's enabled choice. On a narrow screen, search is
	 * a button. The entry stays hidden until that button is on,
	 * and focus happens then.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var assets = new EditAssets(app);
	 * pages.add_titled(assets, "assets", "Assets");
	 * }}}
	 */
	public class EditAssets : Argus.Controller.Tab.Base
	{
		public Argus.Controller.Store.Monitoring.EditAssets store { get; private set; }
		private Argus.Controller.Filters.EditAssets filter;
		private Gtk.MenuButton resolve;
		private uint resolve_epoch = 0;
		private Argus.Controller.Store.TaskTarget tasks;

		/**
		 * Show the machine list. The check is chosen by each load.
		 *
		 * @param app controller process with an open server connection
		 */
		public EditAssets(Application app)
		{
			base("monitor_edit_assets", "view-machine");
			this.core_columns = { "display-status", "view-machine", "use-default" };
			this.window = app.window;
			this.store = new Argus.Controller.Store.Monitoring.EditAssets(app);
			this.tasks = new Argus.Controller.Store.TaskTarget(app);
			this.filter = new Argus.Controller.Filters.EditAssets();
			this.column_grid(new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			});
			this.toggle_changed.connect((row, column, active) => {
				((Argus.Shared.SQV.MonitorAsset) row).use_default = active;
			});

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search machines",
				hexpand = true
			};
			search.search_changed.connect((entry) => {
				this.filter.search = entry.text;
			});
			this.store.notify["busy"].connect(() => {
				if (this.store.busy) {
					search.text = "";
				}
			});

			var enable_all = new Argus.Controller.Widget.HoldButton() {
				label = "Enable All",
				icon_name = "object-select-symbolic",
				tooltip_text = "Use the global setting on all machines",
				visible = false
			};
			enable_all.short_click.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Click and hold to enable all"));
			});
			var disable_all = new Argus.Controller.Widget.HoldButton() {
				label = "Disable All",
				icon_name = "action-unavailable-symbolic",
				visible = false
			};
			disable_all.short_click.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Click and hold to disable all"));
			});
			enable_all.confirmed.connect(() => {
				this.store.set_all(true);
				var show_enable = false;
				var show_disable = false;
				for (var i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.MonitorAsset) this.store.get_item(i);
					if (!this.filter.match(row)) {
						continue;
					}
					if (row.use_default) {
						show_disable = true;
						continue;
					}
					show_enable = true;
				}
				enable_all.visible = show_enable;
				disable_all.visible = show_disable;
			});
			disable_all.confirmed.connect(() => {
				this.store.set_all(false);
				var show_enable = false;
				var show_disable = false;
				for (var i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.MonitorAsset) this.store.get_item(i);
					if (!this.filter.match(row)) {
						continue;
					}
					if (row.use_default) {
						show_disable = true;
						continue;
					}
					show_enable = true;
				}
				enable_all.visible = show_enable;
				disable_all.visible = show_disable;
			});
			this.store.bind_property("loaded", enable_all, "sensitive", GLib.BindingFlags.SYNC_CREATE);
			this.store.bind_property("loaded", disable_all, "sensitive", GLib.BindingFlags.SYNC_CREATE);
			this.store.notify["loaded"].connect(() => {
				var show_enable = false;
				var show_disable = false;
				for (var i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.MonitorAsset) this.store.get_item(i);
					if (!this.filter.match(row)) {
						continue;
					}
					if (row.use_default) {
						show_disable = true;
						continue;
					}
					show_enable = true;
				}
				enable_all.visible = show_enable;
				disable_all.visible = show_disable;
			});
			this.store.items_changed.connect(() => {
				var show_enable = false;
				var show_disable = false;
				for (var i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.MonitorAsset) this.store.get_item(i);
					if (!this.filter.match(row)) {
						continue;
					}
					if (row.use_default) {
						show_disable = true;
						continue;
					}
					show_enable = true;
				}
				enable_all.visible = show_enable;
				disable_all.visible = show_disable;
			});
			this.filter.notify["search"].connect(() => {
				var show_enable = false;
				var show_disable = false;
				for (var i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.MonitorAsset) this.store.get_item(i);
					if (!this.filter.match(row)) {
						continue;
					}
					if (row.use_default) {
						show_disable = true;
						continue;
					}
					show_enable = true;
				}
				enable_all.visible = show_enable;
				disable_all.visible = show_disable;
			});
			this.toggle_changed.connect((row, column, active) => {
				var show_enable = false;
				var show_disable = false;
				for (var i = 0; i < this.store.get_n_items(); i++) {
					var listed = (Argus.Shared.SQV.MonitorAsset) this.store.get_item(i);
					if (!this.filter.match(listed)) {
						continue;
					}
					if (listed.use_default) {
						show_disable = true;
						continue;
					}
					show_enable = true;
				}
				enable_all.visible = show_enable;
				disable_all.visible = show_disable;
			});

			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_bottom = 8
			};
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				margin_bottom = 8,
				hexpand = true,
				visible = false
			};
			if (app.window.is_narrow) {
				toolbar.spacing = 6;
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
				toolbar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					hexpand = true
				});
			}
			if (!app.window.is_narrow) {
				toolbar.append(search);
			}
			toolbar.append(enable_all);
			toolbar.append(disable_all);
			this.resolve = new Gtk.MenuButton() {
				label = "Resolve",
				visible = false
			};
			var run = new GLib.SimpleAction("run", new GLib.VariantType("(uxiss)"));
			run.activate.connect((target) => {
				this.on_run.begin(target);
			});
			var actions = new GLib.SimpleActionGroup();
			actions.add_action(run);
			this.resolve.insert_action_group("resolve", actions);
			toolbar.append(this.resolve);
			var selection = (Gtk.SingleSelection) this.grid.model;
			selection.selection_changed.connect(() => {
				this.on_selection_changed.begin(selection);
			});
			this.content.append(toolbar);
			if (app.window.is_narrow) {
				this.content.append(search_bar);
			}
			this.content.append(this.overlay);

			this.store.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast("Could not load machines: " + message));
			});
			this.map.connect(() => {
				this.store.load.begin();
			});
		}

		/**
		 * Fill Resolve for the selected machine.
		 *
		 * The server returns the offers for that machine. A newer
		 * selection invalidates this lookup.
		 *
		 * @param selection Assets grid selection
		 */
		private async void on_selection_changed(Gtk.SingleSelection selection)
		{
			var epoch = ++this.resolve_epoch;
			this.resolve.visible = false;
			this.resolve.set_menu_model(null);
			if (selection.selected == Gtk.INVALID_LIST_POSITION) {
				return;
			}
			var row = (Argus.Shared.SQV.MonitorAsset) selection.selected_item;
			var offered = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var request = new OLLMrpc.Request() {
				method = "Script.offered"
			};
			request.args = OLLMrpc.args("si", this.store.check_name, (int) row.check_id);
			OLLMrpc.Response response;
			try {
				response = yield this.window.app.rpc.call(request);
			} catch (GLib.Error e) {
				if (epoch != this.resolve_epoch) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("Could not load resolutions: " + e.message));
				return;
			}
			if (response.error != null) {
				if (epoch != this.resolve_epoch) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("Could not load resolutions: " + response.error.message));
				return;
			}
			if (response.retval.type() != GLib.Type.INVALID) {
				offered = (Gee.ArrayList<Argus.Shared.SQT.Script>) response.retval.get_object();
			}
			if (epoch != this.resolve_epoch || offered.size == 0) {
				return;
			}
			var menu = new GLib.Menu();
			foreach (var script in offered) {
				var item = new GLib.MenuItem(script.view_file, null);
				item.set_action_and_target_value("resolve.run",
					new GLib.Variant("(uxiss)", epoch, script.id, (int) row.agent_id,
						this.store.check_name, script.view_file));
				menu.append_item(item);
			}
			this.resolve.menu_model = menu;
			this.resolve.visible = true;
		}

		/**
		 * Queue the chosen resolution and open its run in Tasks.
		 *
		 * @param target the ''resolve.run'' action target tuple
		 */
		private async void on_run(GLib.Variant target)
		{
			uint epoch;
			int64 script_id;
			int agent_id;
			string check_name, title;
			target.get("(uxiss)", out epoch, out script_id, out agent_id, out check_name, out title);
			if (epoch != this.resolve_epoch || !this.resolve.sensitive) {
				return;
			}
			var task = new Argus.Shared.SQT.Task() {
				name = title,
				is_script = true,
				script_id = script_id,
				post_exec_check = check_name
			};
			this.resolve.sensitive = false;
			var targets = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			try {
				targets = yield this.tasks.submit(task, { agent_id });
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast("Could not queue resolution: " + e.message));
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
	}
}
