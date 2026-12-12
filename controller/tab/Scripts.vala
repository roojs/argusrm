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

		/**
		 * Build the search entry and the grid.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Scripts(Argus.Controller.Window window)
		{
			base("scripts", "description");
			this.window = window;
			this.store = new Argus.Controller.Store.Script(window.app);
			this.filter = new Argus.Controller.Filters.Scripts();
			var rows = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.column_grid(rows, false);

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search repository, application, script, or description",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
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
			toolbar.append(search);
			toolbar.append(bar_spinner);

			var empty = new Adw.StatusPage() {
				title = "No scripts",
				description = "This library has no files under bin/.",
				icon_name = "text-x-script-symbolic",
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
			this.content.append(toolbar);
			this.content.append(this.body);
			this.store.bind_property("busy", bar_spinner, "visible",
				GLib.BindingFlags.SYNC_CREATE);
			this.store.notify["empty"].connect(() => {
				if (this.store.empty) {
					this.body.visible_child_name = "empty";
					return;
				}
				this.body.visible_child_name = "list";
			});
			this.store.failed.connect((heading, message) => {
				var notice = new Argus.Shared.Notice(heading, message);
				notice.add_response("ok", "OK");
				notice.present(this);
			});
			this.window.app.scripts_changed.connect(() => {
				this.store.load();
			});
			this.store.load();
		}
	}
}
