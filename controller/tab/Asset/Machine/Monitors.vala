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

namespace Argus.Controller.Tab.Asset.Machine
{
	/**
	 * Per-agent monitor results in {@link Detail}.
	 *
	 * The grid follows Active Issues, without the machine column.
	 * Status is the first column. Edit opens the shared Edit
	 * Monitor dialog on this machine. Enabled turns that check
	 * on or off for this agent.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var tab = new Argus.Controller.Tab.Asset.Machine.Monitors(window);
	 * tab.load(1);
	 * }}}
	 */
	public class Monitors : Argus.Controller.Tab.Base
	{
		private Argus.Controller.Store.Monitoring.AgentChecks store;
		private Argus.Controller.Filters.AgentChecks filter;
		private Argus.Controller.Dialog.EditMonitor dialog;

		/**
		 * Build the results grid and the enable bar.
		 *
		 * @param window the window this page belongs to
		 */
		public Monitors(Argus.Controller.Window window)
		{
			base("monitor_machine", "view-status-output");
			this.window = window;
			this.core_columns = {
				"display-status",
				"view-check-label",
				"edit",
				"view-enabled"
			};
			this.store = new Argus.Controller.Store.Monitoring.AgentChecks(window.app);
			this.filter = new Argus.Controller.Filters.AgentChecks();
			this.dialog = new Argus.Controller.Dialog.EditMonitor(window.app);
			this.dialog.saved.connect(() => {
				if (this.agent_id > 0) {
					this.store.load(this.agent_id);
				}
			});
			this.column_grid(new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			});
			this.toggle_changed.connect((row, column, active) => {
				var check = (Argus.Shared.SQT.MonitorState) row;
				if (active && !check.view_global_enabled) {
					check.notify_property("view-enabled");
					this.toasts.add_toast(new Adw.Toast(
						"Enable this check in Monitors first."));
					return;
				}
				this.store.save_one(check, active);
			});
			this.store.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast(message));
			});
			var search = new Gtk.SearchEntry() {
				hexpand = true,
				placeholder_text = "Search checks"
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			Gtk.Widget enable_all;
			Gtk.Widget disable_all;
			if (window.is_narrow) {
				var enable_hold = new Argus.Controller.Widget.HoldButton() {
					label = "Enable All",
					icon_name = "object-select-symbolic",
					tooltip_text = "Follow the Monitors setting for every check on this agent",
					visible = false
				};
				enable_hold.short_click.connect(() => {
					this.toasts.add_toast(new Adw.Toast("Click and hold to enable all"));
				});
				var disable_hold = new Argus.Controller.Widget.HoldButton() {
					label = "Disable All",
					icon_name = "action-unavailable-symbolic",
					tooltip_text = "Turn off every check on this agent",
					visible = false
				};
				disable_hold.short_click.connect(() => {
					this.toasts.add_toast(new Adw.Toast("Click and hold to disable all"));
				});
				enable_all = enable_hold;
				disable_all = disable_hold;
				enable_hold.confirmed.connect(() => {
					this.store.save_all(true);
					var show_enable = false;
					var show_disable = false;
					for (var i = 0; i < this.store.get_n_items(); i++) {
						var row = (Argus.Shared.SQT.MonitorState) this.store.get_item(i);
						if (!this.filter.match(row)) {
							continue;
						}
						if (row.view_enabled) {
							show_disable = true;
							continue;
						}
						show_enable = true;
					}
					enable_all.visible = show_enable;
					disable_all.visible = show_disable;
				});
				disable_hold.confirmed.connect(() => {
					this.store.save_all(false);
					var show_enable = false;
					var show_disable = false;
					for (var i = 0; i < this.store.get_n_items(); i++) {
						var row = (Argus.Shared.SQT.MonitorState) this.store.get_item(i);
						if (!this.filter.match(row)) {
							continue;
						}
						if (row.view_enabled) {
							show_disable = true;
							continue;
						}
						show_enable = true;
					}
					enable_all.visible = show_enable;
					disable_all.visible = show_disable;
				});
			} else {
				var enable_button = new Gtk.Button.with_label("Enable All") {
					tooltip_text = "Follow the Monitors setting for every check on this agent",
					visible = false
				};
				var disable_button = new Gtk.Button.with_label("Disable All") {
					tooltip_text = "Turn off every check on this agent",
					visible = false
				};
				enable_all = enable_button;
				disable_all = disable_button;
				enable_button.clicked.connect(() => {
					this.store.save_all(true);
					var show_enable = false;
					var show_disable = false;
					for (var i = 0; i < this.store.get_n_items(); i++) {
						var row = (Argus.Shared.SQT.MonitorState) this.store.get_item(i);
						if (!this.filter.match(row)) {
							continue;
						}
						if (row.view_enabled) {
							show_disable = true;
							continue;
						}
						show_enable = true;
					}
					enable_all.visible = show_enable;
					disable_all.visible = show_disable;
				});
				disable_button.clicked.connect(() => {
					this.store.save_all(false);
					var show_enable = false;
					var show_disable = false;
					for (var i = 0; i < this.store.get_n_items(); i++) {
						var row = (Argus.Shared.SQT.MonitorState) this.store.get_item(i);
						if (!this.filter.match(row)) {
							continue;
						}
						if (row.view_enabled) {
							show_disable = true;
							continue;
						}
						show_enable = true;
					}
					enable_all.visible = show_enable;
					disable_all.visible = show_disable;
				});
			}
			this.store.bind_property("busy", enable_all, "sensitive",
				GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
			this.store.bind_property("busy", disable_all, "sensitive",
				GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
			this.store.items_changed.connect(() => {
				var show_enable = false;
				var show_disable = false;
				for (var i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQT.MonitorState) this.store.get_item(i);
					if (!this.filter.match(row)) {
						continue;
					}
					if (row.view_enabled) {
						show_disable = true;
						continue;
					}
					show_enable = true;
				}
				enable_all.visible = show_enable;
				disable_all.visible = show_disable;
			});
			this.store.notify["busy"].connect(() => {
				if (this.store.busy) {
					return;
				}
				var show_enable = false;
				var show_disable = false;
				for (var i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQT.MonitorState) this.store.get_item(i);
					if (!this.filter.match(row)) {
						continue;
					}
					if (row.view_enabled) {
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
					var row = (Argus.Shared.SQT.MonitorState) this.store.get_item(i);
					if (!this.filter.match(row)) {
						continue;
					}
					if (row.view_enabled) {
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
					var listed = (Argus.Shared.SQT.MonitorState) this.store.get_item(i);
					if (!this.filter.match(listed)) {
						continue;
					}
					if (listed.view_enabled) {
						show_disable = true;
						continue;
					}
					show_enable = true;
				}
				enable_all.visible = show_enable;
				disable_all.visible = show_disable;
			});
			var filter_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				margin_start = 12,
				margin_end = 12,
				margin_top = 8,
				margin_bottom = 4
			};
			if (window.is_narrow) {
				filter_bar.spacing = 6;
				filter_bar.margin_start = 0;
				filter_bar.margin_end = 0;
				filter_bar.margin_top = 0;
				filter_bar.margin_bottom = 0;
				var search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search"
				};
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
				search_bar.append(search);
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
				filter_bar.append(search_toggle);
				filter_bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					hexpand = true
				});
				filter_bar.append(enable_all);
				filter_bar.append(disable_all);
				this.content.append(filter_bar);
				this.content.append(search_bar);
			} else {
				filter_bar.append(search);
				filter_bar.append(enable_all);
				filter_bar.append(disable_all);
				this.content.append(filter_bar);
			}
			this.content.append(this.overlay);
			this.action_confirmed.connect((row) => {
				var check = (Argus.Shared.SQT.MonitorState) row;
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
				Argus.Shared.SQT.MonitorService? machine_settings = null;
				if (check.view_overriding) {
					machine_settings = new Argus.Shared.SQT.MonitorService() {
						check_id = check.check_id,
						service_description = check.view_override_description,
						check_interval_sec = check.view_override_interval,
						timeout_sec = check.view_override_timeout,
						retry_interval_sec = check.view_override_retry,
						max_check_attempts = check.view_override_attempts
					};
				}
				this.dialog.open(this, summary, check.view_machine, check.check_id, machine_settings);
			});
		}

		public override void load(int agent_id, bool force = false)
		{
			if (!force && !this.dirty) {
				return;
			}
			this.dirty = false;
			this.agent_id = agent_id;
			this.store.load(agent_id);
		}
	}
}
