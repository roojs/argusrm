# The package machines dialog has no close button

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Phase 9 is the narrow package-machines dialog. The desktop stays as it is.
- 🔷 The logged-in users column does not go away. On the narrow list it was never there.
- 🔷 That is the narrow window, not Android.
- 🔷 That dialog is missing an X to close it.
- 🔷 The top bar is a search button on the left, the package name, and the X on the right.
- 🔷 The search button exposes the search bar.
- 🔷 A swipe scrolls the list. It does not move the dialog up and down.
- 🔷 The wide dialog, on the desktop, needs that close button too.
- 🔷 There is no other way to close it. Without the X the dialog is a dead end.
- 🔷 A long press on a Debian package shows the name and "Search machines or users".
- 🔷 That window needs the status circle.
- 🔷 A package that has not been updated needs an Upgrade button on that window.
- 🔷 A swipe on the text moves the dialog instead of scrolling the list.
- 🔷 That list's columns are machine, an up arrow for upgrade, version, then remove.
- 🔷 The upgrade arrow sits to the left of the version.
- 🔷 The circular grey cross is the standard close icon, and that is the icon to manipulate.

### Success scenario

- A wide package-machines dialog keeps the search entry and the logged-in users column.
- Its header has the close X.
- A narrow package-machines dialog keeps logged-in users hidden. That column was already hidden.
- Its top bar is a search button, the package name with the status circle, and the close X.
- The search button shows the search bar and focuses it.
- Opening the dialog does not focus the search.
- A narrow list's columns are machine, upgrade arrow, version, and remove.
- The arrow and an Upgrade button appear when an update is waiting.
- The button sits under the top bar.
- A swipe on that list scrolls the list.
- The dialog stays where it is.

### Current behavior

- What you said
  - The narrow dialog is not the desktop, and it is the narrow window, not Android.
  - The logged-in users column was never on that narrow list.
  - The dialog is missing an X.
  - The top bar is a search button, the package name, and the X.
  - The search button exposes the search bar.
  - A swipe scrolls the list and does not move the dialog.
  - The wide dialog on the desktop needs the close button too.
  - There is no other way to close it, so without the X the dialog is a dead end.
  - A Debian package's machine list needs a status circle, an Upgrade button, an up-arrow column before version, and the columns machine, upgrade, version, remove.
  - Swiping that text moves the dialog instead of scrolling.
- Observable outcome
  - The dialog stays open. Nothing in the window dismisses it.

### Codebase observed behavior

- [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) is an `Adw.Dialog`.
  - The title property is Installation status.
  - The child is a toast overlay.
  - There is no `Adw.HeaderBar`, so the dialog has no close button.
  - The class comment says the close button is the header.
  - Presentation mode stays the default.
  - On a small window that default is a bottom sheet, and a bottom sheet moves when it is dragged.
  - The package name is a `title-2` label in the content.
  - When `is_narrow`, the search toggle sits under that label.
  - The entry stays hidden until the toggle is on.
  - A wide window keeps the entry in the content.
  - Columns are the machine, logged-in users, version, then remove.
  - Logged-in users is already hidden when the window is narrow.
  - The desktop window is never narrow.
  - A waiting update paints the version with `version-spread`.
  - The list sits in a `Gtk.ScrolledWindow`.

```147:149:controller/dialog/PackageMachines.vala
			if (window.is_narrow) {
				users_column.visible = false;
			}
```

- [`controller/Window.vala`](../../controller/Window.vala) `is_narrow` is always false.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) `is_narrow` is under 600 application pixels.
  - A phone is narrow.
  - A tablet stays wide.
- [`controller/dialog/Upgrade.vala`](../../controller/dialog/Upgrade.vala) `open` takes a list of `SystemInfo` rows.
- [`controller/resources/style.css`](../../controller/resources/style.css) `.status-dot.status-ok` is `#2ec27e`.
  - `.status-dot.status-bad` is `#c01c28`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- The test for the search button, the status circle, the up arrow, and the Upgrade button is `window.is_narrow`.
- A phone is narrow.
- The desktop window is never narrow.
- A wide Android tablet is not narrow.
- It keeps the wide columns and the search entry.
- Logged-in users stays.
- On a narrow window that column is already hidden.
- This change does not remove it.
- Both widths get an `Adw.HeaderBar`.
- The close X is on the right.
- That is the only dismiss control.
- On a wide window the header title is Installation status.
- The package name and the search entry stay in the content.
- A narrow window puts the search button on the left of that bar.
- The package name is the title, with the status circle beside it.
- The X is the dialog close on an `Adw.HeaderBar`.
- That is the circular grey cross.
- The search button shows the entry on the next row and focuses it.
- Opening the dialog does not focus it.
- The circle is red when any row has `update_since` set, and green otherwise.
- A narrow list's columns are machine, an up arrow, version, and remove.
- The arrow shows only on a row that has an update waiting.
- The Upgrade button sits under the top bar, and only when some row is waiting.
- A narrow window uses a floating dialog.
- A bottom sheet is what moves up and down when the list is dragged.
- A floating dialog stays put, and the scrolled list scrolls.
- The up arrow and the Upgrade button are the same action.
- That click waits on 2026-12-16-ISSUE-script-package-name.md.
- It passes this package name to the script.

##### `controller/dialog/PackageMachines.vala`

The class comment. The close is the header on both widths. The narrow header title is the package name.

#### Remove

```vala
	 * The title is Installation status. The package name sits
	 * under that title. Search filters by machine name or
	 * logged-in user. On a narrow screen that entry stays hidden
	 * until the search button is on, and focus happens then.
	 * A green version is up to date. A red
	 * version has an update waiting. Hold the trash icon to
	 * uninstall that machine: Debian opens {@link AptDepends},
	 * and Windows queues the uninstall command. The close button
	 * is the header. A narrow screen hides the logged-in users
	 * column and halves the version column, so the list stays
	 * inside the screen. A script cannot take the package
	 * name, so this dialog does not queue an update or an upgrade.
```

#### Replace with

```vala
	 * The header closes the dialog.
	 *
	 * A wide header says Installation status, and the package name sits under it.
	 *
	 * A narrow header says the package name.
	 *
	 * Uninstall opens {@link AptDepends} on Debian and queues a command on Windows.
	 *
	 * It queues an upgrade of this package name.
```

The circle and the Upgrade button.

#### Add

```vala
		/**
		 * Narrow status circle. Green when current, red when an update is waiting.
		 */
		private Gtk.Widget status_dot;
		/**
		 * Narrow Upgrade button, shown when a row has an update waiting.
		 */
		private Gtk.Button upgrade_button;
```

After `package_label`.

Both widths get the header close. Narrow adds the search button and uses the package name as the title. Wide keeps Installation status as the header title.

#### Remove

```vala
			this.package_label = new Gtk.Label("") {
				xalign = 0,
				ellipsize = Pango.EllipsizeMode.END,
				css_classes = { "title-2" }
			};
			var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				margin_top = 16,
				margin_bottom = 16,
				margin_start = 16,
				margin_end = 16
			};
			box.append(this.package_label);
			if (window.is_narrow) {
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					hexpand = true,
					visible = false
				};
				search_bar.append(this.search);
				var search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search",
					halign = Gtk.Align.START
				};
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						this.search.grab_focus();
					}
				});
				box.append(search_toggle);
				box.append(search_bar);
			}
			if (!window.is_narrow) {
				box.append(this.search);
			}
			box.append(this.body);
			this.toasts = new Adw.ToastOverlay() {
				child = box
			};
			this.child = this.toasts;
```

#### Replace with

```vala
			this.package_label = new Gtk.Label("") {
				xalign = 0,
				ellipsize = Pango.EllipsizeMode.END,
				hexpand = true
			};
			this.status_dot = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				css_classes = { "status-dot", "status-ok" },
				valign = Gtk.Align.CENTER
			};
			this.upgrade_button = new Gtk.Button.with_label("Upgrade") {
				halign = Gtk.Align.END,
				visible = false,
				margin_end = 16,
				margin_bottom = 8
			};
			this.upgrade_button.clicked.connect(() => {
				if (this.kind != "deb" && this.kind != "rpm") {
					return;
				}
				var ids = new Gee.ArrayList<int32>();
				for (uint i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.PackageMachine) this.store.get_item(i);
					if (row.update_since > 0) {
						ids.add((int32) row.agent_id);
					}
				}
				if (ids.size < 1) {
					return;
				}
				if (this.app.server_response.compare("0.1.154", 3) < 0) {
					this.toasts.add_toast(new Adw.Toast(
						"The server is not new enough to upgrade one package"));
					return;
				}
				var app = "apt";
				if (this.kind == "rpm") {
					app = "dnf";
				}
				this.tasks.run_script("linux", app, "upgrade", ids, { this.package_name });
			});
			var header = new Adw.HeaderBar() {
				show_start_title_buttons = false,
				show_end_title_buttons = true
			};
			var page = new Gtk.Box(Gtk.Orientation.VERTICAL, 0);
			page.append(header);
			if (window.is_narrow) {
				this.presentation_mode = Adw.DialogPresentationMode.FLOATING;
				this.package_label.css_classes = { "title" };
				var title_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
					hexpand = true
				};
				title_box.append(this.status_dot);
				title_box.append(this.package_label);
				header.title_widget = title_box;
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
				page.append(this.upgrade_button);
				page.append(this.body);
			}
			if (!window.is_narrow) {
				this.package_label.css_classes = { "title-2" };
				var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
					margin_top = 16,
					margin_bottom = 16,
					margin_start = 16,
					margin_end = 16
				};
				box.append(this.package_label);
				box.append(this.search);
				box.append(this.body);
				page.append(box);
			}
			this.toasts = new Adw.ToastOverlay() {
				child = page
			};
			this.child = this.toasts;
```

The up arrow sits in front of Version. Only a narrow window appends it. Logged-in users stays where it is.

#### Add

```vala
			if (window.is_narrow) {
				var upgrades = new Gtk.SignalListItemFactory();
				upgrades.setup.connect((obj) => {
					var item = (Gtk.ListItem) obj;
					var button = new Gtk.Button.from_icon_name("go-up-symbolic") {
						halign = Gtk.Align.CENTER,
						valign = Gtk.Align.CENTER,
						visible = false,
						tooltip_text = "Upgrade"
					};
					button.clicked.connect(() => {
						if (item.item == null) {
							return;
						}
						if (this.kind != "deb" && this.kind != "rpm") {
							return;
						}
						var row = (Argus.Shared.SQV.PackageMachine) item.item;
						if (row.update_since < 1) {
							return;
						}
						var ids = new Gee.ArrayList<int32>();
						ids.add((int32) row.agent_id);
						if (this.app.server_response.compare("0.1.154", 3) < 0) {
							this.toasts.add_toast(new Adw.Toast(
								"The server is not new enough to upgrade one package"));
							return;
						}
						var app = "apt";
						if (this.kind == "rpm") {
							app = "dnf";
						}
						this.tasks.run_script(
							"linux", app, "upgrade", ids, { this.package_name });
					});
					item.child = button;
				});
				upgrades.bind.connect((obj) => {
					var item = (Gtk.ListItem) obj;
					var row = (Argus.Shared.SQV.PackageMachine) item.item;
					var button = (Gtk.Button) item.child;
					button.visible = row.update_since > 0;
				});
				grid.append_column(new Gtk.ColumnViewColumn("", upgrades) {
					fixed_width = 48,
					resizable = false
				});
			}
```

Before `var versions`.

After a load, the circle and the Upgrade button follow the rows.

#### Remove

```vala
				if (window.is_narrow) {
					this.machines_column.title = "Machine";
				}
```

#### Replace with

```vala
				if (window.is_narrow) {
					this.machines_column.title = "Machine";
					var waiting = false;
					for (uint i = 0; i < this.store.get_n_items(); i++) {
						var row = (Argus.Shared.SQV.PackageMachine) this.store.get_item(i);
						if (row.update_since > 0) {
							waiting = true;
							break;
						}
					}
					this.status_dot.remove_css_class("status-ok");
					this.status_dot.remove_css_class("status-bad");
					if (waiting) {
						this.status_dot.add_css_class("status-bad");
					}
					if (!waiting) {
						this.status_dot.add_css_class("status-ok");
					}
					this.upgrade_button.visible = waiting;
				}
```

### LLM

- ℹ️ Split out of `docs/bugs/2026-12-16-ISSUE-android-review-easy-wins.md` phase 9.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala)
- ℹ️ [`controller/dialog/Upgrade.vala`](../../controller/dialog/Upgrade.vala)
- ℹ️ [`controller/Window.vala`](../../controller/Window.vala)
- ℹ️ [`controller/android/Window.vala`](../../controller/android/Window.vala)
- ✔️ 2026-12-16: Applied. The header close, the narrow layout, and the upgrade clicks are in `controller/dialog/PackageMachines.vala`.
- ✔️ 2026-12-16: A narrow window shortens the columns and puts search behind a header button. The desktop search stays visible, on the same line as Upgrade. The status circle is not in the title. Android does not show the Upgrade button.
- 🚫 Do not treat this as Android-only. The test is `window.is_narrow`. Column width is the narrow part.
- ✅ 2026-12-17: User confirmed done.
