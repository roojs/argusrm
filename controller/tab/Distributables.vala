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
	 * Distributables page.
	 *
	 * A {@link Gtk.ColumnView} over {@link Argus.Controller.Store.Distributable}.
	 * Search filters name, platform, and version. Archive holds to set
	 * ''deleted_dt''. Upload sends the file in chunks. The install
	 * button on each row opens {@link Argus.Controller.Dialog.Distribute}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Distributables(window);
	 * stack.add_named(page, "distributables");
	 * }}}
	 */
	public class Distributables : Argus.Controller.Tab.Base
	{
		public Argus.Controller.Window window;
		private Argus.Controller.Store.Distributable store;
		private Argus.Controller.Filters.Distributables filter;
		private Gtk.Stack body;
		private Gtk.Button upload_button;
		private Argus.Controller.Dialog.Upload uploader;
		private Argus.Controller.Dialog.Distribute distribute;
		private Gtk.SingleSelection selection;
		private DistributableDetail detail;
		private Gtk.Separator sep;
		private Gtk.Widget split;
		private Gtk.DropDown platform_drop;
		private bool filling = false;

		/**
		 * Build the search bar, the grid, and the empty page.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Distributables(Argus.Controller.Window window)
		{
			base("distributables", "name");
			this.window = window;
			if (window.is_narrow) {
				this.core_columns = { "name", "version" };
			}
			this.store = new Argus.Controller.Store.Distributable(window.app);
			this.filter = new Argus.Controller.Filters.Distributables();
			var rows = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.uploader = new Argus.Controller.Dialog.Upload(this.store);
			this.distribute = new Argus.Controller.Dialog.Distribute(window.app, this.store);
			this.column_grid(rows, false);
			this.selection = (Gtk.SingleSelection) this.grid.model;
			this.selection.autoselect = false;
			this.selection.can_unselect = true;

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search name, platform, or version",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			var platform_names = new Gtk.StringList(null);
			platform_names.append("Any");
			this.platform_drop = new Gtk.DropDown(
				platform_names,
				new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string"));
			if (window.is_narrow) {
				this.platform_drop.hexpand = true;
			}
			this.platform_drop.notify["selected"].connect(() => {
				if (this.filling) {
					return;
				}
				var selected = this.platform_drop.selected;
				var model = (Gtk.StringList) this.platform_drop.model;
				var label = "";
				if (selected > 0) {
					label = model.get_string(selected);
				}
				this.filter.platform = label;
			});
			this.store.items_changed.connect(() => {
				this.on_items_changed();
			});
			var bar_spinner = new Adw.Spinner() {
				visible = false
			};
			this.upload_button = new Gtk.Button.with_label("Upload") {
				css_classes = { "suggested-action" },
				tooltip_text = "Upload an installer",
				halign = Gtk.Align.END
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
			toolbar.append(this.platform_drop);
			toolbar.append(bar_spinner);
			toolbar.append(this.upload_button);

			var empty = new Adw.StatusPage() {
				title = "No distributables",
				description = "Upload an installer to keep it here.",
				icon_name = "package-x-generic-symbolic",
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
			this.detail = new DistributableDetail(this.toasts) {
				visible = false
			};
			this.detail.install.connect(() => {
				var item = this.selection.selected_item as Argus.Shared.SQT.Distributable;
				if (item == null || this.store.busy || this.store.uploading) {
					return;
				}
				this.distribute.open(this.window, item);
			});
			this.detail.archive.connect(() => {
				var item = this.selection.selected_item as Argus.Shared.SQT.Distributable;
				if (item == null || this.store.busy || this.store.uploading) {
					return;
				}
				this.store.archive((int) item.id);
			});
			this.sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			this.split = this.body;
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
				this.detail.install_button.sensitive = false;
				this.detail.store.clear();
				this.detail.visible = false;
				this.sep.visible = false;
				this.body.vexpand = true;
				this.body.height_request = -1;
			});
			this.store.notify["busy"].connect(() => {
				this.upload_button.sensitive = !this.store.busy && !this.store.uploading;
			});
			this.store.notify["uploading"].connect(() => {
				this.upload_button.sensitive = !this.store.busy && !this.store.uploading;
			});
			this.action_confirmed.connect((row) => {
				var item = row as Argus.Shared.SQT.Distributable;
				if (item == null || this.store.busy || this.store.uploading) {
					return;
				}
				this.distribute.open(this.window, item);
			});
			this.remove_confirmed.connect((row) => {
				var item = row as Argus.Shared.SQT.Distributable;
				if (item == null || this.store.busy || this.store.uploading) {
					return;
				}
				this.store.archive((int) item.id);
			});
			this.upload_button.clicked.connect(() => {
				this.uploader.open(this.window);
			});
			this.store.failed.connect((heading, message) => {
				if (this.distribute.showing) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.store.archived.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Archived"));
			});
			this.store.uploaded.connect((row) => {
				this.toasts.add_toast(new Adw.Toast(row.name + " " + row.version));
			});
			this.store.upload_cancelled.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Upload cancelled"));
			});
			this.store.load();
		}

		/**
		 * Refill {@link platform_drop} from the loaded distributables.
		 */
		private void on_items_changed()
		{
			this.filling = true;
			var next = new Gtk.StringList(null);
			next.append("Any");
			var seen = new Gee.ArrayList<string>();
			var keep = next.get_n_items() - 1;
			foreach (var row in this.store.items) {
				var name = row.platform.strip();
				if (name == "" || seen.contains(name)) {
					continue;
				}
				seen.add(name);
				next.append(name);
				if (name == this.filter.platform) {
					keep = next.get_n_items() - 1;
				}
			}
			this.platform_drop.model = next;
			this.platform_drop.selected = keep;
			if (keep == 0) {
				this.filter.platform = "";
			}
			this.filling = false;
		}

		/**
		 * Update the narrow 60/40 detail pane for the selected distributable.
		 */
		private void on_selection_changed()
		{
			if (!this.window.is_narrow) {
				return;
			}
			var row = this.selection.selected_item as Argus.Shared.SQT.Distributable;
			if (row == null) {
				this.detail.install_button.sensitive = false;
				this.detail.store.clear();
				this.detail.visible = false;
				this.sep.visible = false;
				this.body.vexpand = true;
				this.body.height_request = -1;
				return;
			}
			this.detail.install_button.sensitive = row.version_id > 0 && row.filename != "";
			this.detail.store.load_object(row);
			this.sep.visible = true;
			this.detail.visible = true;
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
