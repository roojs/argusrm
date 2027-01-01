# Android search toggle focuses entry but IME keyboard never opens

**Status:** ✅

### User decisions required

None.

### Current conclusions

- Pixie GTK **4.25.2-20270101-pixie** shows the keyboard after a tap on a focused text entry.
- The same GTK leaves the keyboard down after `grab_focus()`. That is true for Argus search, Argus Enter IP address, and the reference IME focus app.
- Knowles Pixie GTK **4.25.1-20261121** showed the keyboard on that `grab_focus()` path. That package still shows the IME in `focus_in`.
- GNOME `origin/main` and the RIME `android-ime` branch both leave the keyboard down after `grab_focus()`. `gtk_text_grab_focus` and `gtk_im_context_android_focus_in` match on those two trees.
- GNOME main shows the keyboard from `activate_osk`. A tap calls that. `Gtk.SearchBar` calls that. `grab_focus()` does not.
- The RIME branch did not change that `grab_focus()` keyboard path. It changed touch handling. That broke tap, and the tap path is fixed.
- Argus search rows now use `Gtk.SearchBar`. The toggle sets `search_mode_enabled`.

### User reported

- 🔷 Serious usability bug on Android: on pretty much every location, when you tap the button to show search, focus goes to the search bar but you never get a keyboard.
- 🔷 This is not Google settings. The same behaviour is on the phone and on the emulator.
- 🔷 Enter IP address is broken now as well, so this may be a change in our code rather than search-only UI.
- 🔷 The IME branch check showed this is not a library problem. Argus code that we modified is what now keeps the keyboard from appearing.
- 🔷 A 29 December note that the keyboard was open is not the working record. The report about the keyboard showing and then shifting the screen is the indicator of when it did work.
- 🔷 Reports are frequently based on the version installed on the phone, which may lag behind the version being discussed.
- 🔷 Reuse the GitHub release APKs for the version tests.
- 🔷 The sign-up flow on the standardized emulator does not need Tesseract.
- 🔷 Older versions had bugs with the sidebar pulling out, so the script may not work perfectly on those versions. The older APK that was just installed showed the keyboard.
- 🔷 Diff the last working release against the first failing release, and summarise the changes, including whether they use different GTK libraries.
- 🔷 Switch the Pixie GTK package on HEAD between **4.25.1** and **4.25.2** and see whether the keyboard result changes.
- 🔷 Pull in the latest Pixie packages, including the RPC libraries rebuilt yesterday.
- 🔷 RPC and SQLite bumps have nothing to do with the UI. Narrow Dashboard layout and registration browse changes are unlikely causes. Focus on a likely keyboard cause.
- 🔷 Update the conclusions.
- 🔷 The GTK swap is only the older GTK library. It is unconnected with any other dependencies.
- 🔷 Make a simple GTK application that shows the keyboard behaviour, so the same reference code can be taken to GTK.
- 🔷 Check whether the unpatched Pixie GTK package has the same keyboard problem.
- 🔷 The keyboard now comes up when a search bar is selected.
- 🔷 Most search actions expand out, show a search bar, and show the focus. The keyboard does not come up on that. It waits until the search bar is touched.
- 🔷 The Argus helper that walks IM controllers after `grab_focus()` is a ridiculous suggestion.
- 🔷 What does the default main branch do?
- 🔷 Is this something the RIME branch changed?
- 🔷 Standard GTK does not show the keyboard when it shows the focus. Put that in plain text.
- 🔷 When this application shows the search bar, it should fire the on-screen keyboard so the keyboard appears. That is the preference for this application.

### Success scenario

- On Android (`is_narrow`), tapping the search icon on any list page reveals the search row, focuses `Gtk.SearchEntry`, and the soft keyboard opens so the operator can type immediately.
- Dismissing search or pressing Back hides the search row and closes the keyboard without leaving a focused but idle entry.

### Current behavior

- What you said
  - The keyboard now comes up when a search bar is selected.
  - Most search actions expand out, show a search bar, and show the focus.
  - The keyboard does not come up on that. It waits until the search bar is touched.
  - The Argus IM-controller helper is a ridiculous suggestion.
  - What does the default main branch do?
  - Is this something the RIME branch changed?
  - Standard GTK does not show the keyboard when it shows the focus.
  - When this application shows the search bar, it should fire the on-screen keyboard.
- Tool calls
  - `git` diff and `git show` of `/home/alan/git/gtk-Knowles` `origin/main`, `android-ime`, tag `4.25.1`, and Knowles `4.25.1-20261121-pixie`
  - `adb -s emulator-5554 shell am start -n org.gtk.imefocus/org.gtk.android.ToplevelActivity`
  - Tap **Focus entry**, then tap the focused entry, with `screencap` and `dumpsys input_method`
- Observable outcome
  - `origin/main` `gtk_text_grab_focus` focuses the text and does not call `activate_osk`.
  - `android-ime` `gtk_text_grab_focus` is the same function.
  - `origin/main` and `android-ime` `focus_in` both attach the input connection and do not show the keyboard.
  - Knowles `4.25.1-20261121-pixie` `focus_in` still calls `update_ime_keyboard`, which shows the keyboard when the context is focused.
  - `org.gtk.imefocus` **Focus entry** focuses the `GtkEntry` and leaves the keyboard down. `mInputShown=false`.
  - A later tap on that focused entry shows the keyboard. `mInputShown=true`.
  - Argus search toggle uses that same `grab_focus()` path.

### Codebase observed behavior

- Narrow search uses `Gtk.SearchBar`. The toggle sets `search_mode_enabled`.
- Example — [`controller/tab/Monitoring/Issues.vala`](../../../controller/tab/Monitoring/Issues.vala):

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

- [`tests/ime-focus/main.c`](../../../tests/ime-focus/main.c) **Focus entry** calls `gtk_widget_grab_focus` on the `GtkEntry`.

```c
static void
on_focus_clicked (GtkButton *button, gpointer data)
{
	gtk_widget_grab_focus (GTK_WIDGET (data));
}
```

- [`gtk/gtksearchentry.c`](../../../../../git/gtk-Knowles/gtk/gtksearchentry.c) `grab_focus` calls `gtk_text_grab_focus_without_selecting`.
- [`gtk/gtktext.c`](../../../../../git/gtk-Knowles/gtk/gtktext.c) `gtk_text_grab_focus` focuses the text. It does not call `gtk_text_activate_osk`. `origin/main` has the same function.
- [`gtk/gtktext.c`](../../../../../git/gtk-Knowles/gtk/gtktext.c) calls `gtk_im_context_activate_osk` on a single tap. `origin/main` does the same.
- [`gtk/gtkimcontextandroid.c`](../../../../../git/gtk-Knowles/gtk/gtkimcontextandroid.c) `focus_in` attaches the input connection. The keyboard is shown from `activate_osk`. `origin/main` has the same `focus_in`.
- GNOME commit `e61e52ad2d` `ime/android: Don't show IME in on_focus` is on `origin/main` and tag `4.25.1`. It is not in Knowles `4.25.1-20261121-pixie`.
- Knowles `4.25.1-20261121-pixie` `focus_in` calls `gtk_im_context_android_update_ime_keyboard`, which sets IME visibility from `self->focused`.
- [`gtk/gtksearchbar.c`](../../../../../git/gtk-Knowles/gtk/gtksearchbar.c) `gtk_search_bar_set_search_mode` calls `gtk_text_activate_osk` after search opens. `origin/main` has that call. Argus search rows now use `Gtk.SearchBar`.

### Debugging

#### Current debug output

- `emulator-5554` `org.gtk.imefocus` after launch, 2027-01-01 16:28
  ```
      mInputShown=false
  ```
  - Screenshot `/tmp/argus-search-keyboard/ime-focus-grab/ready.png` shows **Focus entry** and the unfocused `text` entry. The keyboard is down.
- `emulator-5554` `org.gtk.imefocus` tap **Focus entry** at `(540,185)`
  ```
      mInputShown=false
  ```
  - Screenshot `/tmp/argus-search-keyboard/ime-focus-grab/after-focus.png` shows the focused entry, selected `text`, and no keyboard.
- `emulator-5554` `org.gtk.imefocus` tap the focused entry at `(540,250)`
  ```
      mInputShown=true
  ```
  - Screenshot `/tmp/argus-search-keyboard/ime-focus-grab/after-tap.png` shows the keyboard.
- HEAD **0.1.166** with GTK **4.25.2-20270101-pixie**, `./scripts/android/test-search-keyboard.sh`, 2027-01-01 12:33
  ```
  keyboard shown after IP entry tap versionName=0.1.166
  ```
  - Screenshot `/tmp/argus-search-keyboard/gtk-20270101/ip-focus.png` shows the focused IP entry and no keyboard.
  - Screenshot `/tmp/argus-search-keyboard/gtk-20270101/ip-tap.png` shows the keyboard after the tap.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Why
  - This application shows the keyboard when it shows the search bar.
  - `Gtk.SearchBar.set_search_mode` reveals the child, focuses `Gtk.SearchEntry`, and calls `gtk_text_activate_osk`.
  - The existing search toggle stays. `Gtk.SearchBar` close button stays hidden.
  - On a wide window, `search` stays on the toolbar. `child = search` runs only where the tree currently calls `search_bar.append(search)`.
  - Enter IP address is unchanged in this phase.
- Edits are **Remove** / **Replace with** / **Add** from the tree. Verify surrounding context before applying.

### ✔️ 1. [`controller/tab/Monitoring/Issues.vala`](../../../controller/tab/Monitoring/Issues.vala) — `construct`: narrow search row

**Why:** Opening search has to use `Gtk.SearchBar` so the keyboard comes up with the row.

**Where:** `construct`, local `search_bar` and the narrow toggle handler.

**Depends on:** none.

#### Remove

```vala
			Gtk.Box search_bar = null;
```

#### Replace with

```vala
			Gtk.SearchBar search_bar = null;
```

#### Remove

```vala
				search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					margin_bottom = 4,
					margin_start = 12,
					margin_end = 12,
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				search_bar = new Gtk.SearchBar() {
					margin_bottom = 4,
					margin_start = 12,
					margin_end = 12,
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 2. [`controller/tab/Monitoring/Services.vala`](../../../controller/tab/Monitoring/Services.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path as Issues.

**Where:** `construct`, local `search_bar` and the narrow toggle handler.

**Depends on:** none.

#### Remove

```vala
			Gtk.Box search_bar = null;
```

#### Replace with

```vala
			Gtk.SearchBar search_bar = null;
```

#### Remove

```vala
				search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					margin_bottom = 4,
					margin_start = 12,
					margin_end = 12,
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				search_bar = new Gtk.SearchBar() {
					margin_bottom = 4,
					margin_start = 12,
					margin_end = 12,
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 3. [`controller/tab/Scripts.vala`](../../../controller/tab/Scripts.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path. Wide layout still puts `search` on the toolbar.

**Where:** `construct`, `search_bar` construction, then the `if (window.is_narrow)` append and toggle.

**Depends on:** none.

#### Remove

```vala
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12,
				hexpand = true,
				visible = false
			};
```

#### Replace with

Leave `search` off this constructor. Wide layout still appends `search` to the toolbar.

```vala
			var search_bar = new Gtk.SearchBar() {
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12,
				hexpand = true
			};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 4. [`controller/tab/Distributables.vala`](../../../controller/tab/Distributables.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path. Wide layout still puts `search` on the toolbar.

**Where:** `construct`, `search_bar` construction, then the `if (window.is_narrow)` append and toggle.

**Depends on:** none.

#### Remove

```vala
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12,
				hexpand = true,
				visible = false
			};
```

#### Replace with

Leave `search` off this constructor. Wide layout still appends `search` to the toolbar.

```vala
			var search_bar = new Gtk.SearchBar() {
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12,
				hexpand = true
			};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 5. [`controller/tab/Monitoring/EditAssets.vala`](../../../controller/tab/Monitoring/EditAssets.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path. Wide layout still puts `search` on the toolbar.

**Where:** `construct`, `search_bar` construction, then the `if (app.window.is_narrow)` append and toggle.

**Depends on:** none.

#### Remove

```vala
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				margin_bottom = 8,
				hexpand = true,
				visible = false
			};
```

#### Replace with

Leave `search` off this constructor. Wide layout still appends `search` to the toolbar.

```vala
			var search_bar = new Gtk.SearchBar() {
				margin_bottom = 8,
				hexpand = true
			};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 6. [`controller/tab/Register/Current.vala`](../../../controller/tab/Register/Current.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, inside `if (window.is_narrow)`, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					margin_start = 12,
					margin_end = 12,
					margin_bottom = 12,
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				var search_bar = new Gtk.SearchBar() {
					margin_start = 12,
					margin_end = 12,
					margin_bottom = 12,
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 7. [`controller/tab/Asset/SystemInfo.vala`](../../../controller/tab/Asset/SystemInfo.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path. Wide layout still puts `search` on the filter bar.

**Where:** `construct`, `search_bar` construction, then the `if (this.window.is_narrow)` append and toggle.

**Depends on:** none.

#### Remove

```vala
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				css_classes = { "machines-filter" },
				hexpand = true,
				visible = false
			};
```

#### Replace with

Leave `search` off this constructor. Wide layout still appends `search` to `bar`.

```vala
			var search_bar = new Gtk.SearchBar() {
				css_classes = { "machines-filter" },
				hexpand = true
			};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 8. [`controller/tab/Tasks.vala`](../../../controller/tab/Tasks.vala) — `construct`: Android search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, `#if ANDROID` `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				css_classes = { "machines-filter" },
				hexpand = true,
				visible = false
			};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
			var search_bar = new Gtk.SearchBar() {
				css_classes = { "machines-filter" },
				hexpand = true
			};
```

#### Remove

```vala
			search_bar.append(search);
```

#### Replace with

```vala
			search_bar.child = search;
```

#### Remove

```vala
			search_toggle.toggled.connect(() => {
				search_bar.visible = search_toggle.active;
				if (search_toggle.active) {
					search.grab_focus();
				}
			});
```

#### Replace with

```vala
			search_toggle.toggled.connect(() => {
				search_bar.search_mode_enabled = search_toggle.active;
			});
```

### ✔️ 9. [`controller/tab/UpgradeMachines.vala`](../../../controller/tab/UpgradeMachines.vala) — field and `construct`: narrow search row

**Why:** Same search-toggle keyboard path. Wide layout still puts `this.search` on `this.bar`. [`controller/dialog/Upgrade.vala`](../../../controller/dialog/Upgrade.vala) hides this row.

**Where:** class field `search_bar`, `construct` construction, narrow `append`, and `search_toggle.toggled`.

**Depends on:** none.

#### Remove

```vala
		public Gtk.Box search_bar;
```

#### Replace with

```vala
		public Gtk.SearchBar search_bar;
```

#### Remove

```vala
			this.search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				hexpand = true,
				visible = false,
				margin_start = 16,
				margin_end = 16
			};
```

#### Replace with

Leave `this.search` off this constructor. Wide layout still appends `this.search` to `this.bar`.

```vala
			this.search_bar = new Gtk.SearchBar() {
				hexpand = true,
				margin_start = 16,
				margin_end = 16
			};
```

#### Remove

```vala
				this.search_bar.append(this.search);
```

#### Replace with

```vala
				this.search_bar.child = this.search;
```

#### Remove

```vala
			this.search_toggle.toggled.connect(() => {
				this.search_bar.visible = this.search_toggle.active;
				if (this.search_toggle.active) {
					this.search.grab_focus();
				}
			});
```

#### Replace with

```vala
			this.search_toggle.toggled.connect(() => {
				this.search_bar.search_mode_enabled = this.search_toggle.active;
			});
```

### ✔️ 10. [`controller/dialog/Upgrade.vala`](../../../controller/dialog/Upgrade.vala) — `open`: hide search row

**Why:** After §9, `search_bar` is a `Gtk.SearchBar`. Hide it with search mode.

**Where:** `open`, the line that currently sets `this.page.search_bar.visible`.

**Depends on:** §9.

#### Remove

```vala
			this.page.search_bar.visible = false;
```

#### Replace with

```vala
			this.page.search_bar.search_mode_enabled = false;
```

### ✔️ 11. [`controller/dialog/PackageMachines.vala`](../../../controller/dialog/PackageMachines.vala) — field, `construct`, and hide path

**Why:** Same search-toggle keyboard path. Reopening the dialog hides the row.

**Where:** field `machines_search_row`, `construct` inside `if (window.is_narrow)`, and the hide block that currently sets `visible = false`.

**Depends on:** none.

#### Remove

```vala
		private Gtk.Box? machines_search_row;
```

#### Replace with

```vala
		private Gtk.SearchBar? machines_search_row;
```

#### Remove

```vala
				this.machines_search_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				this.machines_search_row = new Gtk.SearchBar() {
					css_classes = { "machines-filter" },
					hexpand = true
				};
```

#### Remove

```vala
				this.machines_search_row.append(this.search);
```

#### Replace with

```vala
				this.machines_search_row.child = this.search;
```

#### Remove

```vala
				this.search_toggle.toggled.connect(() => {
					this.machines_search_row.visible = this.search_toggle.active;
					if (this.search_toggle.active) {
						this.search.grab_focus();
					}
				});
```

#### Replace with

```vala
				this.search_toggle.toggled.connect(() => {
					this.machines_search_row.search_mode_enabled = this.search_toggle.active;
				});
```

#### Remove

```vala
				this.machines_search_row.visible = false;
```

#### Replace with

```vala
				this.machines_search_row.search_mode_enabled = false;
```

### ✔️ 12. [`controller/tab/Asset/Machine/Monitors.vala`](../../../controller/tab/Asset/Machine/Monitors.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, inside `if (window.is_narrow)`, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				var search_bar = new Gtk.SearchBar() {
					css_classes = { "machines-filter" },
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 13. [`controller/tab/Asset/Machine/DebPackages.vala`](../../../controller/tab/Asset/Machine/DebPackages.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, inside `if (window.is_narrow)`, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				var search_bar = new Gtk.SearchBar() {
					css_classes = { "machines-filter" },
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 14. [`controller/tab/Asset/RpmPackages.vala`](../../../controller/tab/Asset/RpmPackages.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, inside `if (window.is_narrow)`, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				var search_bar = new Gtk.SearchBar() {
					css_classes = { "machines-filter" },
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 15. [`controller/tab/Asset/DebPackages.vala`](../../../controller/tab/Asset/DebPackages.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, inside `if (window.is_narrow)`, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				var search_bar = new Gtk.SearchBar() {
					css_classes = { "machines-filter" },
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 16. [`controller/tab/Asset/Machine/Programs.vala`](../../../controller/tab/Asset/Machine/Programs.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, inside `if (window.is_narrow)`, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				var search_bar = new Gtk.SearchBar() {
					css_classes = { "machines-filter" },
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 17. [`controller/tab/Asset/Programs.vala`](../../../controller/tab/Asset/Programs.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, inside `if (window.is_narrow)`, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				var search_bar = new Gtk.SearchBar() {
					css_classes = { "machines-filter" },
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 18. [`controller/tab/Asset/Machine/Users.vala`](../../../controller/tab/Asset/Machine/Users.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, after the wide early return, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				css_classes = { "machines-filter" },
				hexpand = true,
				visible = false
			};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
			var search_bar = new Gtk.SearchBar() {
				css_classes = { "machines-filter" },
				hexpand = true
			};
```

#### Remove

```vala
			search_bar.append(search);
```

#### Replace with

```vala
			search_bar.child = search;
```

#### Remove

```vala
			search_toggle.toggled.connect(() => {
				search_bar.visible = search_toggle.active;
				if (search_toggle.active) {
					search.grab_focus();
				}
			});
```

#### Replace with

```vala
			search_toggle.toggled.connect(() => {
				search_bar.search_mode_enabled = search_toggle.active;
			});
```

### ✔️ 19. [`controller/tab/Asset/Machine/Storage.vala`](../../../controller/tab/Asset/Machine/Storage.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, inside `if (window.is_narrow)`, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				var search_bar = new Gtk.SearchBar() {
					css_classes = { "machines-filter" },
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 20. [`controller/tab/Asset/Machine/RpmPackages.vala`](../../../controller/tab/Asset/Machine/RpmPackages.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, inside `if (window.is_narrow)`, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				var search_bar = new Gtk.SearchBar() {
					css_classes = { "machines-filter" },
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 21. [`controller/tab/Asset/Machine/InterfaceAddresses.vala`](../../../controller/tab/Asset/Machine/InterfaceAddresses.vala) — `construct`: narrow search row

**Why:** Same search-toggle keyboard path.

**Where:** `construct`, inside `if (window.is_narrow)`, `search_bar` construction, append, and toggle.

**Depends on:** none.

#### Remove

```vala
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
```

#### Replace with

`Gtk.SearchBar` starts closed. Do not set `visible = false`.

```vala
				var search_bar = new Gtk.SearchBar() {
					css_classes = { "machines-filter" },
					hexpand = true
				};
```

#### Remove

```vala
				search_bar.append(search);
```

#### Replace with

```vala
				search_bar.child = search;
```

#### Remove

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

#### Replace with

```vala
				search_toggle.toggled.connect(() => {
					search_bar.search_mode_enabled = search_toggle.active;
				});
```

### ✔️ 22. [`CHANGELOG.md`](../../../CHANGELOG.md) — **0.1.168** **Fixed**

**Why:** Record the Android search-bar keyboard change.

**Where:** Under `## [0.1.168] - Unreleased` / `### Fixed`, immediately after the existing Android tap-keyboard line.

**Depends on:** §1–§21.

#### Add — after the existing Android tap-keyboard line, record that opening a search bar opens the keyboard

```markdown
- On Android, opening a search bar focuses the entry and opens the soft keyboard.
```

### LLM

- ℹ️ Opened 2026-12-30 from user report.
- ℹ️ Tree `meson.build` is **0.1.168**. Emulator Argus install is **0.1.166**.
- ℹ️ GTK IME branch tree: `/home/alan/git/gtk-Knowles`. Tap fix commit `66fe9fa757`.
- ℹ️ Reference app: [`tests/ime-focus/main.c`](../../../tests/ime-focus/main.c), package `org.gtk.imefocus`.
- ℹ️ GTK report for the tap path: `/home/alan/git/gtk-Knowles/docs/bugs/2027-01-01-ISSUE-android-entry-tap-keyboard-missing.md`.
- ✔️ Knowles Pixie **4.25.1-20261121** shows the IME in `focus_in`. GNOME **4.25.1** and current `origin/main` show the IME from `activate_osk`.
- ✔️ `origin/main` and `android-ime` share the same `grab_focus` and `focus_in` keyboard path. The RIME branch did not change that path.
- ℹ️ This turn compared source. It did not install a GNOME `origin/main` APK.
- ℹ️ Installed `org.gtk.imefocus` `libgtk-4.so` SHA-256 `02499413afd5acb7…` is a **4.25.2** IME-branch build. Argus is on `4.25.2-20270101-pixie` SHA-256 `105e11cd4ca5d45a…`.
- ✔️ GTK **4.25.2-20270101-pixie** shows the keyboard after a tap.
- ✔️ 2027-01-01 16:28 `org.gtk.imefocus` `grab_focus()` focuses the entry and leaves the keyboard down. A tap then shows it.
- 🚫 Do not add an Argus helper that walks `EventControllerKey` and calls `gtk_im_context_activate_osk`.
- 🚫 Do not treat the `grab_focus()` keyboard gap as a RIME-branch regression. `origin/main` has the same gap.
- 🚫 Do not revert `gtk_im_context_android_focus_in` to show the keyboard on every focus. Unpatched `origin/main` already attaches on focus and shows from `activate_osk`.
- 🚫 `libocrpc` / `libocsqlite` bumps are not the keyboard cause.
- ✔️ Application preference: showing the search bar fires the on-screen keyboard.
- 🚫 Do not walk `EventControllerKey` to find an IM context.
- 🚫 Do not put `child = search` on a `Gtk.SearchBar` that is constructed for both wide and narrow. Wide layout still appends `search` to the toolbar.
- ✔️ Proposed fix now uses verbatim **Remove** / **Replace with** / **Add** fences per file.
- ✔️ Search rows now use `Gtk.SearchBar`. The toggle sets `search_mode_enabled`.
- ✔️ `ninja -C build` linked `controller/argusrm-controller`.
- ✅ User closed this report. Search-bar keyboard work is applied.
- ℹ️ PIN registration and the management-server IP entry are a separate report.
- ℹ️ `docs/bug-fix-process.md`, `docs/guide-to-writing-bug-reports.md`, `docs/guide-to-writing-plans.md`, `controller/tab/Tasks.vala`, `tests/ime-focus/main.c`.
