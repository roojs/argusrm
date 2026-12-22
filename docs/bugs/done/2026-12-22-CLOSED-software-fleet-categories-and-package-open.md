# Software fleet categories and package open still miss the review layout

**Status:** ✅

### User decisions required

None. Confirm Phases 1–2 on device when convenient.

### User reported

- 🔷 Selected software category buttons are white text on white (e.g. WeChat → Bad).
- 🔷 Windows fleet software on narrow layout: flag and application name only, like Machines; no row edit icon.
- 🔷 Double-click or long-press opens a software row.
- 🔷 That open shows **Details** (full fields, like machine detail) then **Machines** (where installed).
- 🔷 Microsoft + Status on software shows no machines when you expect installs listed.

### Success scenario

- When `is_narrow`, a selected category toggle uses the category colour and white text.
- When `is_narrow`, the Windows fleet list is flag and name only, with no row edit icon.
- A double-click or a long press opens a software row, at every width.
- That open shows **Details** then **Machines**, at every width.
- Microsoft + Status lists machines that have that package installed.

### Current behavior

- Observable product outcome
  - Phases 1 and 2 are in the working tree. Device verify pending.
  - Narrow fleet columns, row open, and `PackageMachine.machines` `sss` were already on **HEAD**.

### Codebase observed behavior

- [`controller/widget/CategoryBar.vala`](../../controller/widget/CategoryBar.vala) on `HEAD` adds label-and-icon toggles, then on `map` walks children and paints `category-system`, `category-keep`, `category-unknown`, and `category-bad` on widgets whose CSS name is `toggle`.
- [`controller/resources/style.css`](../../controller/resources/style.css) already colours `.category-bar toggle-group > toggle.category-*:checked`.
- [`controller/resources/columns/programs.narrow.csv`](../../controller/resources/columns/programs.narrow.csv) is Flag and Name.
- [`controller/resources/columns/deb_packages.narrow.csv`](../../controller/resources/columns/deb_packages.narrow.csv) and [`controller/resources/columns/rpm_packages.narrow.csv`](../../controller/resources/columns/rpm_packages.narrow.csv) are Name.
- [`controller/tab/Asset/Programs.vala`](../../controller/tab/Asset/Programs.vala), [`controller/tab/Asset/DebPackages.vala`](../../controller/tab/Asset/DebPackages.vala), and [`controller/tab/Asset/RpmPackages.vala`](../../controller/tab/Asset/RpmPackages.vala) open [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) on a double-click and on a long press.
- [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) on **HEAD** before Phase 2 built **Details** then **Machines** only when `window.is_narrow`.
- [`server/SQV/PackageMachine.vala`](../../server/SQV/PackageMachine.vala) `machines` takes `sss`. A Windows call with a non-empty `source` keeps that `programs.source`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Edits are **Remove** / **Replace with** / **Add** from `HEAD`. The working tree already has a CategoryBar draft. Apply from `HEAD`, or replace that draft with the same fences.

#### ✔️ Narrow columns, row open, and Microsoft Status

- Narrow Windows fleet CSV is Flag and Name. Narrow Debian and RPM CSVs are Name.
- Fleet grids open the package dialog on a double-click or a long press, at every width.
- `PackageMachine.machines` takes `name`, `kind`, and `source`. [`docs/rpc-commands.md`](../rpc-commands.md) and [`docs/rpc-upgrades.md`](../rpc-upgrades.md) already record `sss`.

#### ✔️ Phase 1 — Category footer paint and async save

- Why: the selected toggle still depends on a `map` child walk. `Adw.Toggle` is not a widget, and a default toggle child is null, so the button is the parent of a face the bar owns.
- Where: [`controller/widget/CategoryBar.vala`](../../controller/widget/CategoryBar.vala) constructor toggle setup, notify handler, Apply click, and `fill`.
- Depends on: none.
- `fill` fills `refs` and `picked` from the current selection, yields `ProgramClass.classify`, then updates each picked row and calls `show_selection`.

##### `controller/widget/CategoryBar.vala` — constructor toggles and handlers

#### Remove

```vala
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
```

#### Replace with

Each toggle is a local with a face. After `add`, that face’s parent is the toggle button, and that button gets its class.

```vala
			var system = Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM;
			var system_face = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER
			};
			system_face.append(new Gtk.Image.from_icon_name(system.icon()));
			system_face.append(new Gtk.Label(system.label()));
			var system_toggle = new Adw.Toggle() {
				name = ((int) system).to_string(),
				tooltip = system.to_string(),
				child = system_face
			};
			this.categories.add(system_toggle);
			system_face.get_parent().add_css_class("category-system");
			var keep = Argus.Shared.OSQuery.ProgramClass.Rating.INSTALLED;
			var keep_face = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER
			};
			keep_face.append(new Gtk.Image.from_icon_name(keep.icon()));
			keep_face.append(new Gtk.Label(keep.label()));
			var keep_toggle = new Adw.Toggle() {
				name = ((int) keep).to_string(),
				tooltip = keep.to_string(),
				child = keep_face
			};
			this.categories.add(keep_toggle);
			keep_face.get_parent().add_css_class("category-keep");
			var unknown = Argus.Shared.OSQuery.ProgramClass.Rating.UNKNOWN;
			var unknown_face = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER
			};
			unknown_face.append(new Gtk.Image.from_icon_name(unknown.icon()));
			unknown_face.append(new Gtk.Label(unknown.label()));
			var unknown_toggle = new Adw.Toggle() {
				name = ((int) unknown).to_string(),
				tooltip = unknown.to_string(),
				child = unknown_face
			};
			this.categories.add(unknown_toggle);
			unknown_face.get_parent().add_css_class("category-unknown");
			var bad = Argus.Shared.OSQuery.ProgramClass.Rating.BAD;
			var bad_face = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER
			};
			bad_face.append(new Gtk.Image.from_icon_name(bad.icon()));
			bad_face.append(new Gtk.Label(bad.label()));
			var bad_toggle = new Adw.Toggle() {
				name = ((int) bad).to_string(),
				tooltip = bad.to_string(),
				child = bad_face
			};
			this.categories.add(bad_toggle);
			bad_face.get_parent().add_css_class("category-bad");
```

#### Remove

```vala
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
```

#### Replace with

A user toggle always has a name. Programmatic unselect runs while `painting` is true. Apply and the toggle start the async save with `.begin()`.

```vala
			this.categories.notify["active-name"].connect(() => {
				if (this.painting) {
					return;
				}
				var rating = int.parse(this.categories.active_name);
				var one = this.selection.get_selection().get_size() == 1;
				this.apply_button.sensitive = !one && rating != 0 && rating != this.shared;
				if (!one || rating == 0 || rating == this.shared) {
					return;
				}
				this.fill.begin();
			});
			this.apply_button.clicked.connect(() => {
				this.fill.begin();
			});
```

##### `controller/widget/CategoryBar.vala` — rename `category_apply` to `fill`

#### Remove

```vala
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
```

#### Replace with

```vala
		/**
		 * Fill the selection with the category chosen on the footer.
		 *
		 * One selected row calls this from the toggle. Several
		 * rows call it from Apply. A Saving toast shows, then
		 * this yields ''ProgramClass.classify''. Each selected
		 * flag updates when that returns. Hide system drops a
		 * row marked system. The footer then matches the rows
		 * still selected.
		 */
		private async void fill()
		{
			var rating = int.parse(this.categories.active_name);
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
			var request = new OLLMrpc.Request();
			request.method = "ProgramClass.classify";
			request.args = OLLMrpc.args("iS", rating, refs, refs.length); // avoid async vala ctor bug
			OLLMrpc.Response response;
			try {
				response = yield this.window.app.rpc.call(request);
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
		}
```

#### ✔️ Phase 2 — Details then Machines at every width

- Why: a wide open still skips **Details**. The review wants that open at every width.
- Where: [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) fields, class docblock, constructor tab build, and `open`.
- Depends on: none.
- Keep `is_narrow` for the search button, shorter columns, and hidden Logged in users.
- Keep the existing dialog header search button on a narrow window. Do not add another header control.

##### `controller/dialog/PackageMachines.vala` — class docblock and tab fields

#### Remove

```vala
	 * A narrow window shortens the columns. Its header has the search button.
	 * That window opens on Details, then Machines.
```

#### Replace with

```vala
	 * A narrow window shortens the columns. Its header has the search button.
	 * Open shows Details, then Machines, at every width.
```

#### Remove

```vala
		private Adw.ViewStack? pages;
		private Adw.ToggleGroup? detail_tabs;
```

#### Replace with

```vala
		private Adw.ViewStack pages;
		private Adw.ToggleGroup detail_tabs;
```

##### `controller/dialog/PackageMachines.vala` — constructor Details and Machines

#### Remove

```vala
			if (window.is_narrow) {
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
					if (this.detail_tabs == null || this.pages == null || this.search_toggle == null) {
						return;
					}
					var name = this.detail_tabs.active_name;
					if (name == null || name == "") {
						return;
					}
					this.pages.visible_child_name = name;
					this.search_toggle.visible = name == "machines";
					if (name != "machines") {
						this.search_toggle.active = false;
					}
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
			}
			if (!window.is_narrow) {
				page.append(this.machines_page);
			}
```

#### Replace with

```vala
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
				if (!window.is_narrow) {
					return;
				}
				this.search_toggle.visible = this.pages.visible_child_name == "machines";
				if (this.pages.visible_child_name != "machines") {
					this.search_toggle.active = false;
				}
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
```

##### `controller/dialog/PackageMachines.vala` — `open` starts on Details

#### Remove

```vala
			if (this.detail_tabs != null) {
				this.detail_tabs.active_name = "details";
			}
```

#### Replace with

```vala
			this.detail_tabs.active_name = "details";
```

### Withdrawn — `Programs.list` server fold / freeze ISSUE

2026-12-22: Server fold track dropped. Open freeze work: [`../2026-12-22-ISSUE-windows-programs-grid-freeze.md`](../2026-12-22-ISSUE-windows-programs-grid-freeze.md).

### LLM

- ℹ️ Parent checklist: [`docs/bugs/2026-12-20-ISSUE-android-review-easy-wins.md`](2026-12-20-ISSUE-android-review-easy-wins.md) Phase **10.1** — layout scope **closed** here 2026-12-22.
- ℹ️ Windows colour intent: [`docs/bugs/2026-12-18-ISSUE-assets-software-windows-categories-and-status.md`](2026-12-18-ISSUE-assets-software-windows-categories-and-status.md).
- ✔️ Phase 1 (CategoryBar) and Phase 2 (PackageMachines Details/Machines at every width) in the working tree.
- ℹ️ 2026-12-22: CategoryBar face box is the toggle `child`; `category-*` on `face.get_parent()`. No `CenterBox`. PackageMachines **Machines** toolbar and **Details** vertical-list documented in tree.
- 🚫 Do not gate software-row open or **Details** / **Machines** on `is_narrow`.
- 🚫 Do not put HashMaps or a paint loop back on CategoryBar.

