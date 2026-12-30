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
	 * Scripts page.
	 *
	 * A {@link Gtk.ColumnView} over {@link Argus.Controller.Store.Script}.
	 * The bar is the search entry. Search matches the repository,
	 * the application, the file name, and the description. Play does
	 * not start a task. Clone, pull, and remove reload this list.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Scripts(window);
	 * stack.add_named(page, "scripts");
	 * }}}
	 */
	public class Scripts : Argus.Controller.Tab.Base
	{
		public Argus.Controller.Window window;
		private Argus.Controller.Store.Script store;
		private Argus.Controller.Filters.Scripts filter;
		private Gtk.Stack body;
		private Gtk.SingleSelection selection;
		private ScriptDetail detail;
		private Gtk.Separator sep;
		private Gtk.Widget split;

		/**
		 * Build the search entry, the application pull-down, and the grid.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Scripts(Argus.Controller.Window window)
		{
			base("scripts", "description");
			this.window = window;
			if (window.is_narrow) {
				this.core_columns = { "view-app-file", "description" };
			}
			this.store = new Argus.Controller.Store.Script(window.app);
			this.filter = new Argus.Controller.Filters.Scripts();
			var rows = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.column_grid(rows, false);
			this.selection = (Gtk.SingleSelection) this.grid.model;
			this.selection.autoselect = false;
			this.selection.can_unselect = true;

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search repository, application, script, or description",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			var app_names = new Gtk.StringList(null);
			app_names.append("Any");
			var app_drop = new Gtk.DropDown(
				app_names,
				new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string"));
			if (window.is_narrow) {
				app_drop.hexpand = true;
			}
			var filling = false;
			app_drop.notify["selected"].connect(() => {
				if (filling) {
					return;
				}
				var selected = app_drop.selected;
				var model = (Gtk.StringList) app_drop.model;
				var label = "";
				if (selected > 0) {
					label = model.get_string(selected);
				}
				this.filter.app = label;
			});
			this.store.items_changed.connect((position, removed, added) => {
				filling = true;
				var next = new Gtk.StringList(null);
				next.append("Any");
				var seen = new Gee.ArrayList<string>();
				var keep = next.get_n_items() - 1;
				foreach (var row in this.store.items) {
					var name = row.app.strip();
					if (name == "" || seen.contains(name)) {
						continue;
					}
					seen.add(name);
					next.append(name);
					if (name == this.filter.app) {
						keep = next.get_n_items() - 1;
					}
				}
				app_drop.model = next;
				app_drop.selected = keep;
				if (keep == 0) {
					this.filter.app = "";
				}
				filling = false;
			});
			var bar_spinner = new Adw.Spinner() {
				visible = false
			};
			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 12,
				margin_bottom = 12,
				margin_start = 12,
				margin_end = 12
			};
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12,
				hexpand = true,
				visible = false
			};
			if (window.is_narrow) {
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
			}
			if (!window.is_narrow) {
				toolbar.append(search);
			}
			toolbar.append(app_drop);
			toolbar.append(bar_spinner);

			var empty = new Adw.StatusPage() {
				title = "No scripts",
				description = "This library has no files under bin/.",
				icon_name = "text-x-generic-symbolic",
				vexpand = true
			};
			this.body = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.NONE
			};
			this.body.add_named(this.overlay, "list");
			this.body.add_named(empty, "empty");
			this.body.visible_child_name = "list";
			this.detail = new ScriptDetail(window, this.store, this.toasts) {
				visible = false
			};
			this.detail.play.connect(() => {
				if (this.selection.selected_item != null) {
					this.action_confirmed((GLib.Object) this.selection.selected_item);
				}
			});
			this.sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			if (window.is_narrow) {
				var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
					hexpand = true,
					vexpand = true
				};
				box.append(this.body);
				box.append(this.sep);
				box.append(this.detail);
				this.split = box;
			}
			if (!window.is_narrow) {
				var paned = new Gtk.Paned(Gtk.Orientation.VERTICAL) {
					start_child = this.body,
					end_child = this.detail,
					resize_start_child = true,
					resize_end_child = true,
					shrink_end_child = true,
					hexpand = true,
					vexpand = true
				};
				this.split = paned;
			}
			this.selection.selection_changed.connect(() => {
				this.on_selection_changed();
			});
			this.content.append(toolbar);
			if (window.is_narrow) {
				this.content.append(search_bar);
			}
			this.content.append(this.split);
			this.store.bind_property("busy", bar_spinner, "visible",
				GLib.BindingFlags.SYNC_CREATE);
			this.store.notify["empty"].connect(() => {
				if (!this.store.empty) {
					this.body.visible_child_name = "list";
					return;
				}
				this.body.visible_child_name = "empty";
				this.detail.show_script(null);
				this.detail.visible = false;
				if (this.window.is_narrow) {
					this.sep.visible = false;
					this.body.vexpand = true;
					this.body.height_request = -1;
				}
			});
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.window.app.scripts_changed.connect(() => {
				this.store.load();
			});
			this.store.load();
		}

		/**
		 * Update the 60/40 lower pane for the selected script.
		 */
		private void on_selection_changed()
		{
			var row = this.selection.selected_item as Argus.Shared.SQT.Script;
			if (row == null) {
				this.detail.show_script(null);
				this.detail.visible = false;
				if (this.window.is_narrow) {
					this.sep.visible = false;
					this.body.vexpand = true;
					this.body.height_request = -1;
				}
				return;
			}
			var was_visible = this.detail.visible;
			this.detail.show_script(row);
			this.detail.visible = true;
			if (was_visible) {
				return;
			}
			if (!this.window.is_narrow) {
				var paned = (Gtk.Paned) this.split;
				paned.position = paned.get_height() * 6 / 10;
				return;
			}
			this.sep.visible = true;
			this.body.vexpand = false;
			this.body.height_request = this.split.get_height() * 6 / 10;
			if (this.body.height_request >= 1) {
				return;
			}
			this.add_tick_callback(() => {
				if (this.split.get_height() < 1) {
					return true;
				}
				this.body.height_request = this.split.get_height() * 6 / 10;
				return false;
			});
		}
	}
}
