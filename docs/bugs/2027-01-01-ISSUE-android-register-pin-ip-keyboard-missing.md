# Android registration PIN and IP entry focus without opening the keyboard

**Status:** ✔️

### User decisions required

None.

### Current conclusions

- Pixie GTK **4.25.2-20270101-pixie** shows the keyboard after a tap on a focused text entry.
- The same GTK leaves the keyboard down after `grab_focus()`.
- GNOME main shows the keyboard from `activate_osk`. A tap calls that. `grab_focus()` does not.
- [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) shows the IP entry and the PIN entry with `grab_focus()` only.
- `Gtk.SearchBar` calls `gtk_text_activate_osk` only when the connected child is `Gtk.Text` or `Gtk.SearchEntry`. A `Gtk.Entry` child is focused and does not get that OSK call.
- Knowles `android-ime` commit `19bc828f1f` puts `gtk_text_activate_osk` in public `gtk/gtktext.h`.
- A `Gtk.Entry` reaches that text widget with `get_delegate()`.
- Desktop GTK here is **4.18.5**. That library does not export `gtk_text_activate_osk`.
- The installed Pixie sysroot is still **4.25.2** and does not yet declare or export `gtk_text_activate_osk`.

### User reported

- 🔷 Enter IP address is broken now as well, so this may be a change in our code rather than search-only UI.
- 🔷 The same keyboard behaviour applies to PIN registration and the IP entry for the management servers.
- 🔷 When this application shows those fields, it should fire the on-screen keyboard so the keyboard appears.
- 🔷 Controller hunting is the wrong way. Use a C extern to the built-in GTK methods.
- 🔷 The IME branch now makes `gtk_text_activate_osk` public, so Argus can extern that against the latest Pixie package.
- 🔷 That call has to be `#if ANDROID`.

### Success scenario

- Enter IP/domain on the management-server connect window focuses the address entry and opens the soft keyboard.
- When registration asks for the PIN, the PIN entry is focused and the soft keyboard opens.
- After a registration error that returns to the PIN entry, the PIN entry is focused and the soft keyboard opens.

### Current behavior

- What you said
  - Enter IP address is broken now as well.
  - The same keyboard behaviour applies to PIN registration and the IP entry for the management servers.
- Tool calls
  - Read [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) IP and PIN `grab_focus()` sites.
  - Read [`gtk/gtksearchbar.c`](../../../../git/gtk-Knowles/gtk/gtksearchbar.c) `gtk_search_bar_set_search_mode`.
- Observable outcome
  - Enter IP/domain reveals `address_entry` and calls `grab_focus()`.
  - `Register.Phase.AWAITING_PIN` shows `pin_box` and calls `pin_entry.grab_focus()`.
  - A registration error also calls `pin_entry.grab_focus()`.
  - `grab_focus()` does not call `activate_osk`.
  - A later tap on the focused entry shows the keyboard.

### Codebase observed behavior

- [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) builds `address_entry` and `pin_entry` as `Gtk.Entry`.

```vala
			this.pin_entry = new Gtk.Entry() {
				placeholder_text = "000000",
				max_length = 6,
				input_purpose = Gtk.InputPurpose.DIGITS,
				xalign = 0.5f,
				hexpand = true,
				height_request = 64,
				css_classes = {"title-1"}
			};
```

```vala
			this.address_entry = new Gtk.Entry() {
				xalign = 0.5f,
				hexpand = true,
				height_request = 64,
				css_classes = {"title-1"}
			};
```

- Enter IP/domain hides the address button, shows `address_box`, and focuses the entry.

```vala
			this.address_button.clicked.connect(() => {
				this.address_button.visible = false;
				this.address_box.visible = true;
				this.address_entry.grab_focus();
			});
```

- Waiting for the PIN shows `pin_box` and focuses `pin_entry`.

```vala
					this.pin_box.visible = true;
					this.pin_entry.grab_focus();
```

- A registration error focuses `pin_entry` again.

```vala
				this.pin_entry.grab_focus();
```

- [`gtk/gtktext.c`](../../../../git/gtk-Knowles/gtk/gtktext.c) `gtk_text_grab_focus` focuses the text. It does not call `gtk_text_activate_osk`.
- [`gtk/gtksearchbar.c`](../../../../git/gtk-Knowles/gtk/gtksearchbar.c) `gtk_search_bar_set_search_mode` takes the text widget from `Gtk.SearchEntry` or `Gtk.Text`, then calls `gtk_text_activate_osk`. A `Gtk.Entry` child is not one of those.
- [`gtk/gtktext.h`](../../../../git/gtk-Knowles/gtk/gtktext.h) now declares `gtk_text_activate_osk`.
- [`gtk/gtkentry.c`](../../../../git/gtk-Knowles/gtk/gtkentry.c) `gtk_entry_get_delegate` returns the inner `Gtk.Text`.
- [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) already uses `#if ANDROID` for Android-only paths.
- [`shared/meson.build`](../../shared/meson.build) defines `ANDROID` only for the Android host.
- `Gtk.SearchBar` reveal focuses a `Gtk.Entry` child. Focus alone does not show the Android keyboard.
- `Gtk.SearchEntry` has no `max_length`. The PIN entry currently sets `max_length = 6`.

### Debugging

#### Current debug output

- HEAD **0.1.166** with GTK **4.25.2-20270101-pixie**, `./scripts/android/test-search-keyboard.sh`, 2027-01-01 12:33
  ```
  keyboard shown after IP entry tap versionName=0.1.166
  ```
  - Screenshot `/tmp/argus-search-keyboard/gtk-20270101/ip-focus.png` shows the focused IP entry and no keyboard.
  - Screenshot `/tmp/argus-search-keyboard/gtk-20270101/ip-tap.png` shows the keyboard after the tap.

#### Debug code added (remove when complete)

None.

### Proposed fix ✔️

- Why
  - Showing the management-server IP entry or the registration PIN should open the keyboard.
  - Keep the current `Gtk.Entry` fields.
  - After `grab_focus()`, call public `gtk_text_activate_osk` on the entry text widget.
  - Host Vala `gtk4.vapi` does not bind that C function, so bind it with `extern`.
  - Desktop and Windows builds use GTK without that symbol, so the extern and the three calls sit inside `#if ANDROID`.
  - No new method. The three show paths inline the same OSK call.
- Apply after the Pixie sysroot installs the GTK that declares `gtk_text_activate_osk`.
- Edits are **Remove** / **Replace with** / **Add** from the tree. Verify surrounding context before applying.

### 1. [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) — bind `gtk_text_activate_osk` ✔️

**Why:** Vala cannot call the new public C OSK function through the current GTK bindings.

**Where:** After the copyright block, immediately before `namespace Argus.Shared`.

**Depends on:** none.

#### Add — before `namespace Argus.Shared`, bind the public GTK text OSK call on Android

```vala
#if ANDROID
[CCode (cheader_filename = "gtk/gtk.h")]
extern void gtk_text_activate_osk(Gtk.Text self, Gdk.Event? event);
#endif

```

### 2. [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) — `RegisterWindow()`: IP entry show ✔️

**Why:** Enter IP/domain focuses the address entry and must also open the keyboard.

**Where:** `RegisterWindow()`, `address_button.clicked`, the line `this.address_entry.grab_focus()`.

**Depends on:** §1.

#### Remove

```vala
				this.address_entry.grab_focus();
```

#### Replace with

Focus first, then on Android request the OSK on the entry text widget.

```vala
				this.address_entry.grab_focus();
#if ANDROID
				var address_text = (Gtk.Text) this.address_entry.get_delegate();
				gtk_text_activate_osk(address_text, null);
#endif
```

### 3. [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) — `RegisterWindow()`: PIN error focus ✔️

**Why:** A registration error focuses the PIN entry and must also open the keyboard.

**Where:** `RegisterWindow()`, `error_occurred`, the line `this.pin_entry.grab_focus()`.

**Depends on:** §1.

#### Remove

```vala
				this.state.registering = false;
				this.pin_entry.grab_focus();
				GLib.warning("%s", error_message);
```

#### Replace with

Focus first, then on Android request the OSK on the PIN text widget.

```vala
				this.state.registering = false;
				this.pin_entry.grab_focus();
#if ANDROID
				var pin_text = (Gtk.Text) this.pin_entry.get_delegate();
				gtk_text_activate_osk(pin_text, null);
#endif
				GLib.warning("%s", error_message);
```

### 4. [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) — `wire_register_state()`: PIN wait focus ✔️

**Why:** Waiting for the PIN focuses the PIN entry and must also open the keyboard.

**Where:** `wire_register_state()`, `Register.Phase.AWAITING_PIN`, the line `this.pin_entry.grab_focus()`.

**Depends on:** §1.

#### Remove

```vala
					this.pin_box.visible = true;
					this.pin_entry.grab_focus();
```

#### Replace with

Focus first, then on Android request the OSK on the PIN text widget.

```vala
					this.pin_box.visible = true;
					this.pin_entry.grab_focus();
#if ANDROID
					var pin_text = (Gtk.Text) this.pin_entry.get_delegate();
					gtk_text_activate_osk(pin_text, null);
#endif
```

### 5. [`CHANGELOG.md`](../../CHANGELOG.md) — **0.1.168** **Fixed** ✔️

**Why:** Record the Android registration keyboard change.

**Where:** Under `## [0.1.168] - Unreleased` / `### Fixed`, immediately after the search-bar keyboard line.

**Depends on:** §1–§4.

#### Add — after the search-bar keyboard line, record that showing the IP or PIN entry opens the keyboard

```markdown
- On Android, showing the management-server IP entry or the registration PIN opens the soft keyboard.
```

### LLM

- ℹ️ Opened 2027-01-01 after the search-bar keyboard report was closed.
- ℹ️ Tree `meson.build` is **0.1.168**.
- ℹ️ GTK IME branch tree: `/home/alan/git/gtk-Knowles`.
- ✔️ GTK **4.25.2-20270101-pixie** shows the keyboard after a tap. `grab_focus()` leaves it down.
- ✔️ 2027-01-01 12:33 IP entry focus left the keyboard down. A tap then showed it.
- 🚫 Do not add a shared helper method for the OSK call.
- 🚫 Do not walk event controllers to reach the IM context.
- 🚫 Do not wrap the current `Gtk.Entry` IP or PIN field in `Gtk.SearchBar` and expect the keyboard.
- 🚫 Do not revert `gtk_im_context_android_focus_in` to show the keyboard on every focus.
- ✔️ Knowles `android-ime` `19bc828f1f` declares `gtk_text_activate_osk` in `gtk/gtktext.h`.
- ✔️ Proposed fix applied in `shared/RegisterWindow.vala` and `CHANGELOG.md`.
- ✔️ `ninja -C build` linked `controller/argusrm-controller`.
- ⏳ GitLab latest GTK Pixie is still `4.25.2-20270101-pixie`. Installed sysroot still lacks `gtk_text_activate_osk`.
- ⏳ Android compile and device keyboard check wait for the new Pixie package.
- ⏳ Do not start Argus UI from this session.
- ℹ️ `docs/bug-fix-process.md`, `docs/guide-to-writing-bug-reports.md`, `docs/guide-to-writing-plans.md`, `shared/RegisterWindow.vala`.
