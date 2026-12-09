# Windows software categories need a selection footer

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 The Assets Software tab needs a bug report.
- 🔷 Selecting software items uses a right-click pull-down. That is a bad UI.
- 🔷 A footer should appear when one item is selected, or many are.
- 🔷 The footer has the categories. One toggle button for each. Apply sits on the right.
- 🔷 If the selection has no category, none of the buttons are selected.
- 🔷 Selecting one item that already has a category selects that button. Apply stays gray, because applying it would change nothing.
- 🔷 Selecting many items that are all the same category highlights that button. Apply stays gray until a category is chosen.
- 🔷 If the selected items are not all the same category, nothing is selected. Apply stays gray until a category is chosen.
- 🔷 The Windows programs on an individual machine use the same flow.
- 🔷 Do not add helper methods all over the place.
- 🔷 A category bar class is fine. Both Windows lists use it.
- 🔷 The strings for a category belong on the rating enum.
- 🔷 Do not use a refresh delegate. Inline that walk.
- 🔷 The apply save is a `category_apply` method on the category bar.
- 🔷 One selected row does not need Apply. Clicking a category stores it.
- 🔷 The category bar is not the dark filter bar. The toggles are the normal lighter grey. Apply uses the accent color.

### Success scenario

- Assets, Software, Windows shows no category footer while no row is selected.
- Selecting one row, or many, shows a footer under that grid.
- The footer is on the page, under the grid.
- The footer has four toggles, in this order: System, Keep, Unknown, Bad.
- Each toggle uses the icon and the phrase the Categorize menu uses today.
- The footer background is the window background, with a top border.
- The toggles are the normal lighter grey. The checked toggle is a slightly stronger grey.
- Apply is the right-hand control when more than one row is selected. Its label is Apply. It uses the accent color.
- One selected row hides Apply.
- A row with no category leaves every toggle off.
- One row whose category is Keep turns Keep on.
- Clicking a different category on that one row stores it. Apply is not required.
- Many rows that are all Bad turn Bad on. Apply stays gray.
- Many rows that are not all the same category leave every toggle off. Apply stays gray.
- On several rows, choosing a toggle that is not the shared category enables Apply.
- Choosing the toggle that is already the shared category leaves Apply gray.
- Apply stores that category for every selected row.
- The flag on those rows updates when the save returns. The list stays open.
- After a successful save, the chosen toggle stays on. Apply is gray when it is shown.
- Changing which rows are selected, before Apply, shows that new selection's category. The unapplied toggle is discarded.
- Marking rows System while Hide system is selected drops those rows, as it does today.
- A right-click on the Windows software list does not open Categorize.
- Opening one Windows machine, on its Windows programs list, uses this same footer and these same rules.
- That machine list selects nothing until a row is selected. The footer stays hidden until then.
- That machine list can select many rows.
- The category mark is the Flag column on that machine list.
- A category saved on the machine list is the same category the Software Windows list shows for that source and name, after that list loads again.
- Debian packages and RPM packages have no category footer.

### Current behavior

- What you said
  - The Software tab categorizes from a right-click menu.
  - The replacement is a footer of category toggles and Apply.
  - Apply stays gray until the chosen category would change the selection.
  - One Windows machine's programs should work the same way.
- Observable outcome
  - On Software, Windows, a right-click opens Categorize and the choice is saved immediately.
  - There is no category footer.
  - A Windows machine's program list has no category control.

### Codebase observed behavior

- [`controller/tab/Asset/Software.vala`](../../controller/tab/Asset/Software.vala) mounts the fleet Windows grid as [`controller/tab/Asset/Programs.vala`](../../controller/tab/Asset/Programs.vala).
- That grid is multi-select. `column_grid(rows, true)` builds a `Gtk.MultiSelection`.
- A secondary click on a row opens a nested popover. The submenu is Categorize. The items are System, Keep, Bad, and Unknown. Activating one calls `ProgramClass.classify` immediately.

```vala
rate_model.append_submenu("Categorize", categorize);
```

- The saved number is `ProgramClass.Rating`: 1 system, 2 installed (Keep), 3 unknown, 4 bad. The key is the source, a newline, and the name. [`shared/OSQuery/ProgramClass.vala`](../../shared/OSQuery/ProgramClass.vala) `classify` writes `program_class`.
- `Rating.show` writes the icon name, the tooltip sentence, and the `program-` class from a switch in that method. The Categorize menu repeats those same sentences and icon names.
- [`controller/resources/columns/programs.csv`](../../controller/resources/columns/programs.csv) has a Flag column with format `rating`. [`controller/tab/Base.vala`](../../controller/tab/Base.vala) paints it with `Rating.show`.
- [`controller/tab/Asset/Machine/Detail.vala`](../../controller/tab/Asset/Machine/Detail.vala) shows [`controller/tab/Asset/Machine/Programs.vala`](../../controller/tab/Asset/Machine/Programs.vala) for a Windows machine.
- That grid calls `column_grid(rows)` with the default single selection. `Gtk.SingleSelection` selects the first row itself.
- [`controller/resources/columns/programs_machine.csv`](../../controller/resources/columns/programs_machine.csv) has no Flag column. The row object still has `rating`. Both `Programs.list` queries fill it from `program_class`.
- The machine page has search, Filters, and a save icon. It has no categorize menu and no category footer.
- [`controller/tab/Asset/Software.vala`](../../controller/tab/Asset/Software.vala) already uses `Adw.ToggleGroup` for the Debian, RPM, and Windows switcher. `Adw.ToggleGroup.active` can be `Gtk.INVALID_LIST_POSITION`, which leaves every toggle off.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✔️ Phase 1 — `Rating` owns its strings, then `CategoryBar`

- `Rating` owns the button label, the sentence, the icon name, and the style class.
- `show` reads those. The footer reads those. The strings live in one place.
- `CategoryBar` is the footer both Windows lists use.
- That class has a constructor and `show_selection`. It has no private methods.
- No rows hides the footer.
- One shared category selects that toggle and leaves Apply gray.
- Any other selection leaves every toggle off and leaves Apply gray.
- A toggle that differs from the shared category enables Apply.
- `category_apply` on the bar is the save. The lists do not connect a signal and do not grow a method for it.
- The bar watches the selection. Each handler writes the walk out. There is no refresh delegate.

#### Add

On `Rating` in `shared/OSQuery/ProgramClass.vala`, after `BAD = 4;` and before `show`. The label, the sentence, the icon, and the style class.

```vala
			/**
			 * Short name on a category button.
			 *
			 * System, Keep, Unknown, or Bad. No category is an
			 * empty string.
			 *
			 * @return the button label
			 */
			public unowned string label()
			{
				switch (this) {
					case SYSTEM:
						return "System";
					case INSTALLED:
						return "Keep";
					case UNKNOWN:
						return "Unknown";
					case BAD:
						return "Bad";
					default:
						return "";
				}
			}

			/**
			 * Sentence for this category.
			 *
			 * The flag tooltip and the footer tooltip use this.
			 * No category is an empty string.
			 *
			 * @return the text the person sees
			 */
			public unowned string to_string()
			{
				switch (this) {
					case SYSTEM:
						return "System - included with Windows";
					case INSTALLED:
						return "Keep - regular application";
					case UNKNOWN:
						return "Unknown - need to check";
					case BAD:
						return "Bad - this should probably be removed";
					default:
						return "";
				}
			}

			/**
			 * Symbolic icon for this category.
			 *
			 * No category is an empty string, which clears the flag.
			 *
			 * @return an icon name, or an empty string
			 */
			public unowned string icon()
			{
				switch (this) {
					case SYSTEM:
						return "applications-system-symbolic";
					case INSTALLED:
						return "object-select-symbolic";
					case UNKNOWN:
						return "weather-clear-symbolic";
					case BAD:
						return "face-devilish-symbolic";
					default:
						return "";
				}
			}

			/**
			 * Style class for this category's flag.
			 *
			 * No category is an empty string.
			 *
			 * @return a program- class name, or an empty string
			 */
			public unowned string css_class()
			{
				switch (this) {
					case SYSTEM:
						return "program-system";
					case INSTALLED:
						return "program-installed";
					case UNKNOWN:
						return "program-unknown";
					case BAD:
						return "program-bad";
					default:
						return "";
				}
			}
```

#### Remove

The switch in `Rating.show` that writes the icon, the sentence, and the style class.

```vala
				switch (this) {
					case SYSTEM:
						icon_value.set_string("applications-system-symbolic");
						tip_value.set_string("System - included with Windows");
						shown.set_boolean(true);
						next += "program-system";
						break;

					case INSTALLED:
						icon_value.set_string("object-select-symbolic");
						tip_value.set_string("Keep - regular application");
						shown.set_boolean(true);
						next += "program-installed";
						break;

					case UNKNOWN:
						icon_value.set_string("weather-clear-symbolic");
						tip_value.set_string("Unknown - need to check");
						shown.set_boolean(true);
						next += "program-unknown";
						break;

					case BAD:
						icon_value.set_string("face-devilish-symbolic");
						tip_value.set_string("Bad - this should probably be removed");
						shown.set_boolean(true);
						next += "program-bad";
						break;

					default:
						break;
				}
```

#### Replace with

The same place in `Rating.show`. The icon, the sentence, and the style class come from this value.

```vala
				var icon_name = this.icon();
				icon_value.set_string(icon_name);
				tip_value.set_string(this.to_string());
				shown.set_boolean(icon_name != "");
				var css_name = this.css_class();
				if (css_name != "") {
					next += css_name;
				}
```

#### Add

New file `controller/widget/CategoryBar.vala`. The footer widget.

```vala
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
	 * Apply sits on the right. It stays gray unless the active
	 * toggle differs from the category shared by every selected
	 * row. {@link category_apply} stores that choice.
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

		/**
		 * Build the hidden footer.
		 *
		 * Each toggle's label, sentence, and icon come from
		 * {@link Argus.Shared.OSQuery.ProgramClass.Rating}.
		 * The toggle name is that rating's number. Apply calls
		 * {@link category_apply}. Selection changes call
		 * {@link show_selection}.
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
			this.add_css_class("machines-filter");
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
			this.apply_button = new Gtk.Button.with_label("Apply") {
				sensitive = false
			};
			this.categories.notify["active-name"].connect(() => {
				var name = this.categories.active_name;
				var rating = 0;
				if (name != null && name != "") {
					rating = int.parse(name);
				}
				this.apply_button.sensitive = rating != 0 && rating != this.shared;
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
		 * Apply is gray after this call.
		 *
		 * @param ratings one ''programs.rating'' per selected row
		 */
		public void show_selection(int[] ratings)
		{
			if (ratings.length == 0) {
				this.shared = 0;
				this.visible = false;
				this.categories.active = Gtk.INVALID_LIST_POSITION;
				this.apply_button.sensitive = false;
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
			this.apply_button.sensitive = rating != 0 && rating != this.shared;
		}

		/**
		 * Store the category chosen on the footer.
		 *
		 * Apply calls this. A Saving toast shows, then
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
				foreach (var row in picked) {
					row.rating = rating;
					if (!hide) {
						continue;
					}
					var at = this.store.items.index_of(row);
					if (at < 0) {
						continue;
					}
					this.store.items_changed((uint) at, 1, 1);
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
```

#### Add

In `controller/meson.build`, after the `widget/HoldButton.vala` source line. Compiles the footer.

```meson
	'widget/CategoryBar.vala',
```

#### Add

In `docs/meson.build`, after the `../controller/widget/HoldButton.vala` valadoc line. Documents the footer.

```meson
  '../controller/widget/CategoryBar.vala',
```

### ✔️ Phase 2 — `controller/tab/Asset/Programs.vala` — fleet Windows list

- Delete the right-click Categorize menu.
- This class gains no methods.
- The footer is constructed with this window, the grid selection, the filter, the store, and the toasts, then appended under the grid.

#### Remove

In the class doc, the right-click sentences.

```vala
	 * Several rows can be selected. A right-click on a row opens
	 * Categorize. The menu closes, a Saving toast shows, and
	 * ''ProgramClass.classify'' stores the choice. The flag updates
	 * when that call returns. The list stays. A system mark
	 * drops that row when Hide system is selected. The grid
```

#### Replace with

The same class-doc sentences. The footer is the control.

```vala
	 * Several rows can be selected. The category footer appears
	 * under the grid. System, Keep, Unknown, and Bad are toggles.
	 * Apply is on the right. Apply calls
	 * ''ProgramClass.classify''. The flag updates when that call
	 * returns. The list stays. A system mark drops that row when
	 * Hide system is selected. The grid
```

#### Remove

The Categorize popover, from `Gtk.PopoverMenu rate_menu = null;` through `this.grid.add_controller(menu_click);`, including both lines. Right-click no longer categorizes.

```vala
			Gtk.PopoverMenu rate_menu = null;
			var rate_group = new GLib.SimpleActionGroup();
			var rate = new GLib.SimpleAction("classify", GLib.VariantType.INT32);
			rate.activate.connect((parameter) => {
				if (parameter == null) {
					return;
				}
				var rating = parameter.get_int32();
				var selection = (Gtk.MultiSelection) this.grid.model;
				var chosen = selection.get_selection();
				string[] refs = {};
				var picked = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
				uint index = 0;
				while (index < chosen.get_size()) {
					var at = chosen.get_nth(index);
					var row = (Argus.Shared.OSQuery.Programs) selection.get_item(at);
					refs += row.source + "\n" + row.name;
					picked.add(row);
					index++;
				}
				if (refs.length == 0) {
					return;
				}
				rate_menu.popdown();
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
					foreach (var row in picked) {
						row.rating = rating;
						if (!hide) {
							continue;
						}
						var at = this.store.items.index_of(row);
						if (at < 0) {
							continue;
						}
						this.store.items_changed((uint) at, 1, 1);
					}
				});
			});
			rate_group.add_action(rate);
			this.insert_action_group("software", rate_group);
			var choices = new GLib.Menu();
			var later = new GLib.Menu();
			var categorize = new GLib.Menu();
			categorize.append_section(null, choices);
			categorize.append_section(null, later);
			var system = new GLib.MenuItem(
				"System - included with Windows",
				"software.classify(%d)".printf(
					Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM));
			system.set_icon(new ThemedIcon("applications-system-symbolic"));
			choices.append_item(system);
			var keep = new GLib.MenuItem(
				"Keep - regular application",
				"software.classify(%d)".printf(
					Argus.Shared.OSQuery.ProgramClass.Rating.INSTALLED));
			keep.set_icon(new ThemedIcon("object-select-symbolic"));
			choices.append_item(keep);
			var bad = new GLib.MenuItem(
				"Bad - this should probably be removed",
				"software.classify(%d)".printf(
					Argus.Shared.OSQuery.ProgramClass.Rating.BAD));
			bad.set_icon(new ThemedIcon("face-devilish-symbolic"));
			choices.append_item(bad);
			var unknown = new GLib.MenuItem(
				"Unknown - need to check",
				"software.classify(%d)".printf(
					Argus.Shared.OSQuery.ProgramClass.Rating.UNKNOWN));
			unknown.set_icon(new ThemedIcon("weather-clear-symbolic"));
			later.append_item(unknown);
			var rate_model = new GLib.Menu();
			rate_model.append_submenu("Categorize", categorize);
			rate_menu = new Gtk.PopoverMenu.from_model_full(
				rate_model, Gtk.PopoverMenuFlags.NESTED) {
				has_arrow = false,
				position = Gtk.PositionType.BOTTOM
			};
			rate_menu.insert_action_group("software", rate_group);
			rate_menu.set_parent(this.grid);
			var menu_click = new Gtk.GestureClick() {
				button = Gdk.BUTTON_SECONDARY,
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			var menu_press = false;
			menu_click.pressed.connect((n_press, x, y) => {
				menu_press = false;
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					menu_click.set_state(Gtk.EventSequenceState.DENIED);
					return;
				}
				menu_click.set_state(Gtk.EventSequenceState.CLAIMED);
				menu_press = true;
				var selection = (Gtk.MultiSelection) this.grid.model;
				if (!selection.is_selected(row_item.position)) {
					selection.select_item(row_item.position, true);
				}
			});
			menu_click.released.connect((n_press, x, y) => {
				if (!menu_press) {
					return;
				}
				menu_press = false;
				rate_menu.set_pointing_to(Gdk.Rectangle() {
					x = (int) x,
					y = (int) y,
					width = 1,
					height = 1
				});
				rate_menu.popup();
			});
			this.grid.add_controller(menu_click);
```

#### Add

After `private Argus.Controller.Dialog.PackageMachines machines;`. The page owns the footer.

```vala
		private Argus.Controller.Widget.CategoryBar categories;
```

#### Remove

The end of `Programs()`, where the grid is packed.

```vala
			this.grid.add_controller(click);
			this.grid.add_controller(hold);
			this.content.append(this.overlay);
		}
```

#### Replace with

The same end of `Programs()`. The footer follows the grid. The bar does the save.

```vala
			this.grid.add_controller(click);
			this.grid.add_controller(hold);
			this.content.append(this.overlay);
			this.categories = new Argus.Controller.Widget.CategoryBar(
				this.window,
				(Gtk.MultiSelection) this.grid.model,
				this.filter,
				this.store,
				this.toasts);
			this.content.append(this.categories);
		}
```

### ✔️ Phase 3 — machine Windows list — same footer

- The machine grid becomes multi-select, so nothing is selected until the user selects a row.
- The Flag column uses the same `rating` format as the fleet list.
- This class gains no methods.
- The footer is constructed with this window, the grid selection, the filter, the store, and the toasts, then appended under the grid.
- Uninstall on a row stays the hold button already on that row.

#### Remove

In the class doc of `controller/tab/Asset/Machine/Programs.vala`, the sentence after the save icon.

```vala
	 * icon out. The grid columns follow
	 * ''programs_machine.csv''. The spreadsheet adds the file
```

#### Replace with

The same class-doc sentences. This list grows the same footer.

```vala
	 * icon out. Several rows can be selected. The category
	 * footer under the grid matches the Software page Windows
	 * list. The grid columns follow
	 * ''programs_machine.csv''. The spreadsheet adds the file
```

#### Add

After `private Argus.Controller.Filters.Programs filter;`. The page needs the window for the save call, and the footer.

```vala
		private Argus.Controller.Window window;
		private Argus.Controller.Widget.CategoryBar categories;
```

#### Add

At the start of `Programs()`, immediately after `base("programs_machine", "name");`. Keeps the window for `ProgramClass.classify`.

```vala
			this.window = window;
```

#### Remove

`column_grid` in `Programs()`.

```vala
			this.column_grid(rows);
```

#### Replace with

The same `column_grid` call. Many rows can be selected, and none are selected on open.

```vala
			this.column_grid(rows, true);
```

#### Remove

The end of `Programs()`, where the filter bar and grid are packed.

```vala
			this.content.append(bar);
			this.content.append(this.overlay);
		}
```

#### Replace with

The same end of `Programs()`. The footer follows the grid. The bar does the save.

```vala
			this.content.append(bar);
			this.content.append(this.overlay);
			this.categories = new Argus.Controller.Widget.CategoryBar(
				this.window,
				(Gtk.MultiSelection) this.grid.model,
				this.filter,
				this.store,
				this.toasts);
			this.content.append(this.categories);
		}
```

#### Add

In `controller/resources/columns/programs_machine.csv`, as the first column row, directly under the header. The machine list shows the same category mark.

```text
Flag,rating,ON,48,rating,ON
```

### ✔️ Phase 4 — `docs/rpc-commands.md` — call site

- `ProgramClass.classify` is unchanged.
- The note that names the Categorize menu would be wrong after Phase 2.

#### Remove

The last bullet of `ProgramClass.classify`.

```markdown
- ℹ️ The method is `shared/OSQuery/ProgramClass.vala`. The Software page calls it from the Categorize menu.
```

#### Replace with

The same bullet. Both Windows lists call it from the footer.

```markdown
- ℹ️ The method is `shared/OSQuery/ProgramClass.vala`. The Windows lists call it from the category footer.
```

### LLM

- ℹ️ The aims file is `docs/plans/1.0-aims.md`. This report is the category control on Assets Software, and on a Windows machine's programs.
- ℹ️ `ProgramClass.classify` stays `iS`. The arguments are unchanged, so `docs/rpc-commands.md` only changes the call-site sentence.
- ℹ️ A category is still one `program_class` row for a source and a name. Saving it on a machine list changes the fleet row with that same key. The other list shows the new flag the next time it loads.
- ℹ️ Debian and RPM are not in this report.
- ℹ️ The machine grid's single selection currently selects the first row on open. Multi-select is what keeps the footer hidden until the user selects.
- ℹ️ No controller was run for this report.
- ℹ️ CategoryBar stays. Both Windows lists construct it and append it. `category_apply` on that class is the save.
- ℹ️ `Rating.label`, `to_string`, `icon`, and `css_class` own the strings. `show` and the footer read them.
- ℹ️ The selection walk is written out in each handler on the bar. There is no refresh delegate. The list classes gain no methods.
- ✔️ Applied. `Object()` rejected `css_classes: { "machines-filter" }` (`initializer list used for unknown type`). The bar calls `add_css_class("machines-filter")` instead.
- ✔️ `meson compile -C build` succeeded. The controller was not opened, so the footer has not been clicked through.
- ✔️ Follow-up. One selected row calls `category_apply` from the toggle. `painting` ignores the toggle change `show_selection` makes. Apply is hidden for one row and uses `suggested-action` for several. The bar class is `category-bar`, not `machines-filter`.
- ✔️ `meson compile -C build` succeeded again after that follow-up. The footer still has not been clicked through.
