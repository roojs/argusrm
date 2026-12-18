# Assets Software — Windows categories and installation status

**Status:** ✅ Applied in tree; `ninja -C build` passed 2026-12-18.

Spun out of easy-wins Phase 10 (`2026-12-16-ISSUE-android-review-easy-wins.md`). **One bug** for all Assets → Software work below (category footer, Versions differ on narrow, pending System hide, Status dialog, fleet columns). Implementation is in parts 1–5 under Debugging.

Layout branches use **`window.is_narrow`** (under 600 application pixels), not `#if ANDROID`.

### User decisions required

None.

### User reported

**Windows categories**

- 🔷 On Windows software, the selected bottom category button is white text on white.
- 🔷 The selected button should use the category colour: System orange, Keep green, Bad red, Unknown dark grey, white label.
- 🔷 Versions differ is no use on a narrow Windows software layout (`is_narrow`). The narrow column file hides versions and the bar has no room for the checkbox.
- 🔷 Marking a row System while Hide system is on makes it vanish immediately. It should stay visible as System (orange) for about fifty seconds, then drop off.

**Installation status**

- 🔷 On a wide window, fleet Windows software **Installed** count should open installation status. Hover that number shows a pencil cursor.
- 🔷 Fleet software lists should drop the rubbish-bin column. Use an edit icon that opens the same installation-status dialog as long-press.
- 🔷 When `is_narrow`, installation status should use the bottom sheet, not the floating dialog. Scrolling the machine list must not drag the sheet.
- 🔷 Per-machine Debian software has no long-press for installation status. Fleet and per-machine behaviour should match.
- 🔷 Dialog title should be short: **Status**, then the package name.
- 🔷 A second row has **Upgrade all** when any machine needs an upgrade, and **Remove all** as a long-press confirm, on narrow and wide layouts.
- 🔷 The dialog opens with search hidden until the search icon is pressed, same as the fleet software bar.

### Success scenario

- Selected Windows **category footer** toggles use fixed colours and white text, not `@theme_selected_bg_color`.
- **`is_narrow`**: fleet Windows bar has no **Versions differ**; wide keeps it. Debian/RPM fleet bars unchanged.
- **Hide system** + newly marked **System**: row stays ~50s with orange flag, then filters out.
- Fleet **edit** (or wide **Installed** click) opens **Status** dialog; no fleet hold-to-uninstall bin.
- **`is_narrow`**: bottom sheet, search behind toggle, **Upgrade all** / **Remove all** on second row when applicable.
- **`!is_narrow`**: **Installed** hover pencil, click opens dialog; inline search in dialog.
- Per-machine Debian: double-click and long-press match fleet.

### Current behavior

- [`CategoryBar`](../../controller/widget/CategoryBar.vala) toggles lose to global `toggle-group > toggle:checked` theme colours in [`style.css`](../../controller/resources/style.css).
- [`Programs.vala`](../../controller/tab/Asset/Programs.vala) always appends **Versions differ** in narrow and wide bar branches.
- Classify to **System** with Hide system triggers immediate filter hide via `items_changed` in [`CategoryBar.category_apply`](../../controller/widget/CategoryBar.vala).
- [`PackageMachines`](../../controller/dialog/PackageMachines.vala): title `Installation status -`; narrow uses `FLOATING`; **Upgrade all** only on wide; fleet grids still use **bin**/**remove**; per-machine Debian has no dialog gestures.

### Codebase observed behavior

- [`controller/widget/CategoryBar.vala`](../../controller/widget/CategoryBar.vala), [`controller/filter/Programs.vala`](../../controller/filter/Programs.vala), [`controller/resources/columns/programs.narrow.csv`](../../controller/resources/columns/programs.narrow.csv)
- [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala), [`controller/tab/Asset/Programs.vala`](../../controller/tab/Asset/Programs.vala), [`controller/tab/Asset/DebPackages.vala`](../../controller/tab/Asset/DebPackages.vala), [`controller/tab/Asset/Machine/DebPackages.vala`](../../controller/tab/Asset/Machine/DebPackages.vala)

### Debugging

#### Part 1 — Category footer colours

##### `controller/widget/CategoryBar.vala`

#### Replace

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
```

#### With

```vala
			var system = Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM;
			var system_toggle = new Adw.Toggle() {
				name = ((int) system).to_string(),
				label = system.label(),
				tooltip = system.to_string(),
				icon_name = system.icon()
			};
			system_toggle.add_css_class("category-system");
			this.categories.add(system_toggle);
			var keep = Argus.Shared.OSQuery.ProgramClass.Rating.INSTALLED;
			var keep_toggle = new Adw.Toggle() {
				name = ((int) keep).to_string(),
				label = keep.label(),
				tooltip = keep.to_string(),
				icon_name = keep.icon()
			};
			keep_toggle.add_css_class("category-keep");
			this.categories.add(keep_toggle);
			var unknown = Argus.Shared.OSQuery.ProgramClass.Rating.UNKNOWN;
			var unknown_toggle = new Adw.Toggle() {
				name = ((int) unknown).to_string(),
				label = unknown.label(),
				tooltip = unknown.to_string(),
				icon_name = unknown.icon()
			};
			unknown_toggle.add_css_class("category-unknown");
			this.categories.add(unknown_toggle);
			var bad = Argus.Shared.OSQuery.ProgramClass.Rating.BAD;
			var bad_toggle = new Adw.Toggle() {
				name = ((int) bad).to_string(),
				label = bad.label(),
				tooltip = bad.to_string(),
				icon_name = bad.icon()
			};
			bad_toggle.add_css_class("category-bad");
			this.categories.add(bad_toggle);
```

##### `controller/resources/style.css`

After the global `toggle-group > toggle:checked` block (around line 360), **add**:

```css
.category-bar toggle-group > toggle.category-system:checked,
.category-bar toggle-group > toggle.category-system:checked:hover,
.category-bar toggle-group > toggle.category-system:checked:active,
.category-bar toggle-group > toggle.category-system:checked.keyboard-activating {
	background-color: #e66100;
	background-image: none;
	color: #ffffff;
}

.category-bar toggle-group > toggle.category-keep:checked,
.category-bar toggle-group > toggle.category-keep:checked:hover,
.category-bar toggle-group > toggle.category-keep:checked:active,
.category-bar toggle-group > toggle.category-keep:checked.keyboard-activating {
	background-color: #2ec27e;
	background-image: none;
	color: #ffffff;
}

.category-bar toggle-group > toggle.category-unknown:checked,
.category-bar toggle-group > toggle.category-unknown:checked:hover,
.category-bar toggle-group > toggle.category-unknown:checked:active,
.category-bar toggle-group > toggle.category-unknown:checked.keyboard-activating {
	background-color: #5e5c64;
	background-image: none;
	color: #ffffff;
}

.category-bar toggle-group > toggle.category-bad:checked,
.category-bar toggle-group > toggle.category-bad:checked:hover,
.category-bar toggle-group > toggle.category-bad:checked:active,
.category-bar toggle-group > toggle.category-bad:checked.keyboard-activating {
	background-color: #c01c28;
	background-image: none;
	color: #ffffff;
}
```

#### Part 2 — Narrow bar without Versions differ

##### `controller/tab/Asset/Programs.vala`

#### Replace

```vala
			var spread = new Gtk.CheckButton.with_label("Versions differ");
			spread.toggled.connect(() => {
				this.filter.spread = spread.active;
			});
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			if (window.is_narrow) {
				bar.spacing = 6;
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
				bar.append(search_toggle);
				bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					hexpand = true
				});
				bar.append(filters);
				bar.append(spread);
				this.content.append(bar);
				this.content.append(search_bar);
			} else {
				bar.append(search);
				bar.append(filters);
				bar.append(spread);
```

#### With

```vala
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			if (window.is_narrow) {
				bar.spacing = 6;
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
				bar.append(search_toggle);
				bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					hexpand = true
				});
				bar.append(filters);
				this.content.append(bar);
				this.content.append(search_bar);
			} else {
				var spread = new Gtk.CheckButton.with_label("Versions differ");
				spread.toggled.connect(() => {
					this.filter.spread = spread.active;
				});
				bar.append(search);
				bar.append(filters);
				bar.append(spread);
```

#### Part 3 — Pending System (~50s)

Controller-only `PENDING_SYSTEM` rating: looks like System, not hidden by Hide system until flipped to `SYSTEM` after one timeout.

##### `shared/OSQuery/ProgramClass.vala`

In `enum Rating`, **add** after `BAD = 4`:

```vala
			/**
			 * Controller-only after classify System while Hide system
			 * is on. Not sent to ''ProgramClass.classify'' or the DB.
			 */
			PENDING_SYSTEM = 5;
```

In `label()`, **add** before `default`:

```vala
					case PENDING_SYSTEM:
						return "System";
```

In `to_string()`, **add** before `default`:

```vala
					case PENDING_SYSTEM:
						return "System - included with Windows";
```

In `icon()`, **add** before `default`:

```vala
					case PENDING_SYSTEM:
						return "argus-program-system-symbolic";
```

In `css_class()`, **add** before `default`:

```vala
					case PENDING_SYSTEM:
						return "program-system";
```

##### `controller/filter/Programs.vala`

No change to `match`. Hide system still drops only `rating == SYSTEM`.

##### `controller/tab/Asset/Programs.vala`

After `this.filter = new Argus.Controller.Filters.Programs();`, **add**:

```vala
			this.filter.notify["show-system"].connect(() => {
				if (!this.filter.show_system) {
					return;
				}
				foreach (var row in this.store.items) {
					if (row.rating ==
							Argus.Shared.OSQuery.ProgramClass.Rating.PENDING_SYSTEM) {
						row.rating = Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM;
					}
				}
			});
```

##### `controller/widget/CategoryBar.vala`

In `category_apply` RPC success handler, **replace**:

```vala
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
```

**With**:

```vala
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
```

#### Part 4 — Status dialog (`PackageMachines.vala`)

##### Fields (add with other private fields)

```vala
		private Argus.Controller.Window parent_window;
		private Argus.Controller.Widget.HoldButton remove_all_button;
		private Gtk.Box actions_row;
		private Gtk.ToggleButton? search_toggle;
		private Gtk.Box? narrow_search_bar;
```

Start of constructor, after `this.kind = kind;`:

```vala
			this.parent_window = window;
```

##### Page chrome

#### Replace

```vala
			if (window.is_narrow) {
				this.presentation_mode = Adw.DialogPresentationMode.FLOATING;
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					hexpand = true,
					visible = false,
					margin_start = 16,
					margin_end = 16,
					margin_top = 8,
					margin_bottom = 8
				};
				search_bar.append(this.search);
				var search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search"
				};
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						this.search.grab_focus();
					}
				});
				header.pack_start(search_toggle);
				page.append(search_bar);
			}
			if (!window.is_narrow) {
				var tools = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
					margin_start = 16,
					margin_end = 16,
					margin_top = 8,
					margin_bottom = 8
				};
				tools.append(this.search);
				tools.append(this.upgrade_button);
				page.append(tools);
			}
			page.append(this.body);
```

#### With

```vala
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
```

##### `store.notify["busy"]` handler

#### Replace

```vala
				if (!window.is_narrow) {
					this.upgrade_button.visible = waiting;
				}
```

#### With

```vala
				this.upgrade_button.visible = waiting &&
					(this.kind == "deb" || this.kind == "rpm");
				this.remove_all_button.visible =
					this.kind == "deb" || this.kind == "programs";
```

##### `open`

#### Replace

```vala
			this.title = "Installation status - " + name;
```

#### With

```vala
			this.title = "Status - " + name;
			if (this.search_toggle != null) {
				this.search_toggle.active = false;
			}
			if (this.narrow_search_bar != null) {
				this.narrow_search_bar.visible = false;
			}
```

##### `remove_all()` (new private method, before `open` or after constructor)

```vala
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
```

#### Part 5 — Fleet grids

##### `controller/resources/columns/programs.csv`

#### Replace last two lines

```text
Installed,installed,ON,80,number,ON
Uninstall,uninstall-count,ON,80,bin,ON
```

#### With

```text
Installed,installed,ON,80,installed-status,ON
Status,view-name,ON,48,edit,off
```

##### `controller/resources/columns/programs.narrow.csv`

**Add** after **Installed** line:

```text
Status,view-name,ON,48,edit,off
```

##### `controller/resources/columns/deb_packages.csv`

#### Replace

```text
Installed,installed,ON,80,number,ON
Remove,remove,ON,48,remove,ON
```

#### With

```text
Installed,installed,ON,80,installed-status,ON
Status,view-name,ON,48,edit,off
```

##### `controller/resources/columns/rpm_packages.csv`

#### Replace

```text
Installed,installed,ON,80,number,ON
```

#### With

```text
Installed,installed,ON,80,installed-status,ON
Status,view-name,ON,48,edit,off
```

##### `controller/tab/column_renderer/InstalledStatus.vala` (new file)

```vala
namespace Argus.Controller.Tab.ColumnRenderer
{
	public class InstalledStatus : ColumnRenderer
	{
		public static void register()
		{
			ColumnRenderer.types.set("installed-status", typeof(InstalledStatus));
		}

		protected override void setup_cell(Gtk.ListItem item)
		{
			var button = new Gtk.Button() {
				halign = Gtk.Align.END,
				hexpand = true,
				css_classes = { "flat" },
				tooltip_text = "Installation status"
			};
			var motion = new Gtk.EventControllerMotion();
			motion.enter.connect(() => {
				if (this.page.window.is_narrow) {
					return;
				}
				button.set_cursor(Gdk.Cursor.new_from_name("text-x-generic", null));
			});
			motion.leave.connect(() => {
				button.set_cursor(null);
			});
			button.add_controller(motion);
			button.clicked.connect(() => {
				if (item.item != null) {
					this.page.action_confirmed((GLib.Object) item.item);
				}
			});
			item.child = button;
		}

		protected override void bind_cell(Gtk.ListItem item)
		{
			var row = item.item as GLib.Object;
			var button = item.child as Gtk.Button;
			if (row == null || button == null) {
				return;
			}
			if (this.page.window.is_narrow) {
				button.visible = false;
				return;
			}
			button.visible = true;
			var val = GLib.Value(GLib.Type.INT);
			row.get_property("installed", ref val);
			button.label = val.get_int().to_string();
		}
	}
}
```

##### `controller/tab/column_renderer/ColumnRenderer.vala` — inside `register()`

```vala
			InstalledStatus.register();
```

##### `controller/meson.build` — after `Status.vala`

```text
	'tab/column_renderer/InstalledStatus.vala',
```

##### `controller/tab/Asset/Programs.vala`

#### Replace

```vala
			this.core_columns = { "view-name", "publisher", "uninstall-count" };
```

#### With

```vala
			this.core_columns = { "view-name", "publisher", "installed" };
```

#### Remove

```vala
			this.remove_confirmed.connect((obj) => {
				var row = obj as Argus.Shared.OSQuery.Programs;
				if (row == null) {
					return;
				}
				this.store.load_machines(row.name, row.source);
			});
			this.store.machines_loaded.connect((name, rows) => {
				var grouped = new Gee.HashMap<string, Gee.ArrayList<int>>();
				var total = 0;
				foreach (var row in rows) {
					if (row.agent_id < 1) {
						continue;
					}
					var cmd = row.silent_command();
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
						"No uninstall command found for " + name));
					return;
				}
				var count_label = total == 1 ? "1 machine" : total.to_string() + " machines";
				this.on_delete_all("Uninstall " + name,
						"This removes " + name + " from " + count_label + ".\nType \"delete all\" to confirm.",
						grouped, name);
			});
			this.delete_all.connect((commands, software) => {
				foreach (var entry_cmd in commands.entries) {
					task_store.run_command(
						"Uninstall " + software, entry_cmd.key, entry_cmd.value);
				}
			});
```

#### Add (after `task_store.submitted.connect`, before building the filter bar)

```vala
			this.action_confirmed.connect((obj) => {
				var row = obj as Argus.Shared.OSQuery.Programs;
				if (row == null) {
					return;
				}
				this.machines.open(this.window, row.name);
			});
```

##### `controller/tab/Asset/DebPackages.vala`

#### Replace

```vala
			this.core_columns = { "name", "max-version", "remove" };
```

#### With

```vala
			this.core_columns = { "name", "max-version" };
```

#### Replace

```vala
			this.remove_confirmed.connect((obj) => {
				var row = (Argus.Shared.OSQuery.DebPackages) obj;
				this.depends.open(this.window, row.name);
			});
```

#### With

```vala
			this.action_confirmed.connect((obj) => {
				var row = (Argus.Shared.OSQuery.DebPackages) obj;
				this.machines.open(this.window, row.name);
			});
```

##### `controller/tab/Asset/RpmPackages.vala`

After `this.machines = new ...`, **add**:

```vala
			this.action_confirmed.connect((obj) => {
				var row = (Argus.Shared.OSQuery.RpmPackages) obj;
				this.machines.open(this.window, row.name);
			});
```

##### `controller/tab/Asset/Machine/DebPackages.vala`

Before `this.content.append(this.overlay);`, **add**:

```vala
			var machines = new Argus.Controller.Dialog.PackageMachines(window, "deb");
			var click = new Gtk.GestureClick() {
				button = Gdk.BUTTON_PRIMARY
			};
			click.pressed.connect((n_press, x, y) => {
				if (n_press < 2) {
					return;
				}
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					return;
				}
				machines.open(window,
					((Argus.Shared.OSQuery.DebPackages) row_item.item).name);
			});
			var hold = new Gtk.GestureLongPress() {
				touch_only = true
			};
			hold.pressed.connect((x, y) => {
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					return;
				}
				machines.open(window,
					((Argus.Shared.OSQuery.DebPackages) row_item.item).name);
			});
			this.grid.add_controller(click);
			this.grid.add_controller(hold);
```

#### Verify

- Category footer readable on narrow; Versions differ only when wide; System pending hide; dialog + fleet columns as success scenario.

### LLM

- ℹ️ Overlaps done work in `2026-12-16-CLOSED-package-machines-dialog.md` (close button, narrow columns). This is the follow-on UX pass.
- ℹ️ `2026-12-18-ISSUE-installation-status-dialog.md` was created briefly during drafting then removed; use this file only.
- ℹ️ `InstalledStatus` uses `page.get_root()` as `Argus.Controller.Window` for `is_narrow` (`Tab.Base` has no `window` field). Category toggle classes use `((Gtk.Widget) toggle).add_css_class(...)`.