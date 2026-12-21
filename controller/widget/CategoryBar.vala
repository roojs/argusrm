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

namespace Argus.Controller.Widget
{
	/**
	 * Category footer for a Windows program list.
	 *
	 * Hidden until one or more rows are selected.
	 * System, Keep, Unknown, and Bad are exclusive toggles.
	 * One selected row stores the category when that toggle is
	 * clicked. Apply is hidden. Several rows show Apply on the
	 * right. It stays gray unless the active toggle differs from
	 * the category shared by every selected row.
	 * {@link category_apply} stores that choice.
	 * {@link show_selection} runs again when the selection
	 * changes, which discards an unapplied choice.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var bar = new Argus.Controller.Widget.CategoryBar(
	 *     window, selection, filter, store, toasts);
	 * }}}
	 */
	public class CategoryBar : Gtk.Box
	{
		private Argus.Controller.Window window;
		private Gtk.MultiSelection selection;
		private Argus.Controller.Filters.Programs filter;
		private Argus.Controller.Store.Programs store;
		private Adw.ToastOverlay toasts;
		private Adw.ToggleGroup categories;
		private Gtk.Button apply_button;
		private int shared = 0;
		private bool painting = false;

		/**
		 * Build the hidden footer.
		 *
		 * Each toggle's label, sentence, and icon come from
		 * {@link Argus.Shared.OSQuery.ProgramClass.Rating}.
		 * The toggle name is that rating's number. One selected
		 * row calls {@link category_apply} from the toggle.
		 * Several rows call it from Apply. Selection changes
		 * call {@link show_selection}.
		 *
		 * @param window controller window, for the save call
		 * @param selection rows the footer categorizes
		 * @param filter Hide system drops a system mark
		 * @param store list that drops those rows
		 * @param toasts where Saving and errors appear
		 */
		public CategoryBar(
			Argus.Controller.Window window,
			Gtk.MultiSelection selection,
			Argus.Controller.Filters.Programs filter,
			Argus.Controller.Store.Programs store,
			Adw.ToastOverlay toasts)
		{
			Object(
				orientation: Gtk.Orientation.HORIZONTAL,
				spacing: 12,
				hexpand: true,
				visible: false
			);
			this.add_css_class("category-bar");
			this.window = window;
			this.selection = selection;
			this.filter = filter;
			this.store = store;
			this.toasts = toasts;
			this.categories = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL
			};
			var system = Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM;
			this.categories.add(new Adw.Toggle() {
				name = ((int) system).to_string(),
				label = system.label(),
				tooltip = system.to_string(),
				icon_name = system.icon()
			});
			var keep = Argus.Shared.OSQuery.ProgramClass.Rating.INSTALLED;
			this.categories.add(new Adw.Toggle() {
				name = ((int) keep).to_string(),
				label = keep.label(),
				tooltip = keep.to_string(),
				icon_name = keep.icon()
			});
			var unknown = Argus.Shared.OSQuery.ProgramClass.Rating.UNKNOWN;
			this.categories.add(new Adw.Toggle() {
				name = ((int) unknown).to_string(),
				label = unknown.label(),
				tooltip = unknown.to_string(),
				icon_name = unknown.icon()
			});
			var bad = Argus.Shared.OSQuery.ProgramClass.Rating.BAD;
			this.categories.add(new Adw.Toggle() {
				name = ((int) bad).to_string(),
				label = bad.label(),
				tooltip = bad.to_string(),
				icon_name = bad.icon()
			});
			this.categories.map.connect(() => {
				string[] paint = {
					"category-system", "category-keep", "category-unknown", "category-bad"
				};
				var n = 0;
				var child = this.categories.get_first_child();
				while (child != null && n < paint.length) {
					if (child.get_css_name() == "toggle") {
						child.add_css_class(paint[n]);
						n++;
					}
					child = child.get_next_sibling();
				}
			});
			this.apply_button = new Gtk.Button.with_label("Apply") {
				sensitive = false,
				visible = false
			};
			this.apply_button.add_css_class("suggested-action");
			this.categories.notify["active-name"].connect(() => {
				if (this.painting) {
					return;
				}
				var name = this.categories.active_name;
				var rating = 0;
				if (name != null && name != "") {
					rating = int.parse(name);
				}
				var one = this.selection.get_selection().get_size() == 1;
				this.apply_button.sensitive = !one && rating != 0 && rating != this.shared;
				if (!one || rating == 0 || rating == this.shared) {
					return;
				}
				this.category_apply();
			});
			this.apply_button.clicked.connect(this.category_apply);
			this.selection.selection_changed.connect((position, n_items) => {
				var chosen = this.selection.get_selection();
				int[] ratings = {};
				uint index = 0;
				while (index < chosen.get_size()) {
					var at = chosen.get_nth(index);
					var row = (Argus.Shared.OSQuery.Programs) this.selection.get_item(at);
					ratings += row.rating;
					index++;
				}
				this.show_selection(ratings);
			});
			this.selection.items_changed.connect((position, removed, added) => {
				var chosen = this.selection.get_selection();
				int[] ratings = {};
				uint index = 0;
				while (index < chosen.get_size()) {
					var at = chosen.get_nth(index);
					var row = (Argus.Shared.OSQuery.Programs) this.selection.get_item(at);
					ratings += row.rating;
					index++;
				}
				this.show_selection(ratings);
			});
			this.append(this.categories);
			this.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			this.append(this.apply_button);
		}

		/**
		 * Show the footer for these category numbers.
		 *
		 * An empty array hides the footer. One repeated
		 * {@link Argus.Shared.OSQuery.ProgramClass.Rating} selects
		 * that toggle. Any mix, or no category, selects nothing.
		 * One row hides Apply. Several rows leave Apply gray.
		 *
		 * @param ratings one ''programs.rating'' per selected row
		 */
		public void show_selection(int[] ratings)
		{
			this.painting = true;
			if (ratings.length == 0) {
				this.shared = 0;
				this.visible = false;
				this.categories.active = Gtk.INVALID_LIST_POSITION;
				this.apply_button.visible = false;
				this.apply_button.sensitive = false;
				this.painting = false;
				return;
			}
			this.visible = true;
			var shared = ratings[0];
			if (((Argus.Shared.OSQuery.ProgramClass.Rating) shared).label() == "") {
				shared = 0;
			}
			for (var i = 1; i < ratings.length; i++) {
				if (ratings[i] == shared) {
					continue;
				}
				shared = 0;
				break;
			}
			this.shared = shared;
			this.apply_button.visible = ratings.length > 1;
			if (this.shared == 0) {
				this.categories.active = Gtk.INVALID_LIST_POSITION;
			}
			if (this.shared != 0) {
				this.categories.active_name = this.shared.to_string();
			}
			var name = this.categories.active_name;
			var rating = 0;
			if (name != null && name != "") {
				rating = int.parse(name);
			}
			this.apply_button.sensitive = ratings.length > 1 &&
				rating != 0 && rating != this.shared;
			this.painting = false;
		}

		/**
		 * Store the category chosen on the footer.
		 *
		 * One selected row calls this from the toggle. Several
		 * rows call it from Apply. A Saving toast shows, then
		 * ''ProgramClass.classify'' stores the number. Each
		 * selected flag updates when that returns. Hide system
		 * drops a row marked system. The footer then matches
		 * the rows still selected.
		 */
		private void category_apply()
		{
			var name = this.categories.active_name;
			if (name == null || name == "") {
				return;
			}
			var rating = int.parse(name);
			if (rating == 0 || rating == this.shared) {
				return;
			}
			var chosen = this.selection.get_selection();
			string[] refs = {};
			var picked = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
			uint index = 0;
			while (index < chosen.get_size()) {
				var at = chosen.get_nth(index);
				var row = (Argus.Shared.OSQuery.Programs) this.selection.get_item(at);
				refs += row.source + "\n" + row.name;
				picked.add(row);
				index++;
			}
			if (refs.length == 0) {
				return;
			}
			this.toasts.add_toast(new Adw.Toast("Saving"));
			this.window.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "ProgramClass.classify",
				args = OLLMrpc.args("iS", rating, refs, refs.length)
			}, (obj, res) => {
				OLLMrpc.Response response;
				try {
					response = this.window.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.toasts.add_toast(new Adw.Toast(e.message));
					return;
				}
				if (response.error != null) {
					this.toasts.add_toast(new Adw.Toast(response.error.message));
					return;
				}
				var hide = !this.filter.show_system &&
					rating == Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM;
				var pending = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
				foreach (var row in picked) {
					if (hide && rating == Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM) {
						row.rating = Argus.Shared.OSQuery.ProgramClass.Rating.PENDING_SYSTEM;
						pending.add(row);
					} else {
						row.rating = rating;
					}
				}
				if (pending.size > 0) {
					GLib.Timeout.add_seconds(50, () => {
						foreach (var row in pending) {
							if (row.rating !=
									Argus.Shared.OSQuery.ProgramClass.Rating.PENDING_SYSTEM) {
								continue;
							}
							row.rating = Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM;
						}
						this.filter.changed(Gtk.FilterChange.DIFFERENT);
						return false;
					});
				}
				var left = this.selection.get_selection();
				int[] ratings = {};
				uint cursor = 0;
				while (cursor < left.get_size()) {
					var at = left.get_nth(cursor);
					var row = (Argus.Shared.OSQuery.Programs) this.selection.get_item(at);
					ratings += row.rating;
					cursor++;
				}
				this.show_selection(ratings);
			});
		}
	}
}
