# The phone back key leaves the app instead of going back

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 Can we create a bug report about the back key on the phone?
- 🔷 There are two behaviours that are desired.
- 🔷 One is to go back to the previous tab.
- 🔷 The other one is when a dialogue is shown, it should attempt to close it.
- 🔷 However, if it's not allowed to, it should toast.
- 🔷 Back should never leave the app. Always just go to Dashboard if no history is left.
- 🔷 Previous tab should include inner tabs, so we need markers to those.
- 🔷 If the side menu is open, Back should just close it and do no other action.
- 🔷 The toast should be similar to click.
- 🔷 Long hold close then some message about losing changes.
- 🔷 Overriding close request seems odd. Should we not pick this up at the Android layer?
- 🔷 Yes. Do not use close request.
- 🔷 Can we return early on the onCreate?
- 🔷 In the Asset Software, it looks like there are narrow ifdefs which are currently Android. Can we fix that as well?
- 🔷 Helper method on tabs chosen to do mark add is missing.
- 🔷 Return early on Back bind.
- 🔷 Selection changed needs to reorder so that the nested part is the tail, not the middle.
- 🔷 The two `is_narrow` label ifs are unnecessary. A ternary can do this.
- 🔷 `if (this.overlay.height_request < 1)` should return early.
- 🔷 Bind Back is still not returning early if size is less than 1.

### Success scenario

- On the phone, Back never leaves the controller.
- If a dialog is on screen, Back attempts to close it.
- If that close is a short click that already toasts, Back shows that same toast and leaves the dialog open.
- If that close needs a long hold, Back toasts that changes will be lost and that a hold is required.
- If the side menu is open, Back closes the menu and does nothing else.
- If no dialog is open and the menu is closed, Back restores the previous marker, including inner tabs.
- If no history is left, Back goes to Dashboard.
- A further Back on Dashboard with no history stays on Dashboard.
- On Assets → Software, the Debian and RPM tab labels follow `is_narrow`. A narrow window shows Debian and RPM. A wide window shows Debian packages and RPM packages.

### Current behavior

- What you said
  - The phone back key needs a bug report.
  - Back should go to the previous tab.
  - When a dialog is shown, Back should attempt to close it.
  - If the dialog is not allowed to close, Back should toast.
  - Back should never leave the app. With no history left, go to Dashboard.
  - Previous tab includes inner tabs, so those need markers.
  - An open side menu takes Back and only closes.
  - The toast should match a short click. A hold close should say that changes will be lost.
  - Overriding close request seems odd. Pick Back up at the Android layer.
  - Yes. Do not use close request.
  - Can we return early on the onCreate?
  - In the Asset Software, the narrow ifdefs are currently Android. Fix that as well.
  - Helper method on tabs chosen to do mark add is missing.
  - Return early on Back bind.
  - Selection changed needs to reorder so that the nested part is the tail, not the middle.
  - The two is_narrow label ifs are unnecessary. A ternary can do this.
  - if (this.overlay.height_request < 1) should return early.
  - Bind Back is still not returning early if size is less than 1.
- Tool calls
  - Read of the Android window, tab list, inner tab stacks, and dialog close paths.
  - Screenshot of the already-running emulator controller. The app was not started for this report.
- Observable outcome
  - The emulator controller was already on Monitoring → Monitors, with search focused and the keyboard open.
  - Back was not pressed in this session, so a live Back result is still missing.
  - An earlier emulator Back with a dialog on screen left Monitoring on screen.
  - An earlier emulator Back with no dialog on screen left the Android home screen.

### Codebase observed behavior

- [`.pixiewood/android/app/src/main/java/org/gtk/android/ToplevelActivity.java`](../../.pixiewood/android/app/src/main/java/org/gtk/android/ToplevelActivity.java) sends the system Back press to GTK. `KEYCODE_BACK` is not delivered as a normal key.

```482:488:.pixiewood/android/app/src/main/java/org/gtk/android/ToplevelActivity.java
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
			this.defaultBack = new OnBackInvokedCallback() {
				@Override
				public void onBackInvoked() {
					GlibContext.runOnMain(ToplevelActivity.this::notifyOnBackPress);
				}
			};
```

- GTK `_gdk_android_toplevel_on_back_press` turns that press into `GDK_DELETE` on the toplevel. GTK then emits `close-request` on the window.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) treats `close-request` as quit. It does not keep a previous place or inner tab.

```165:175:controller/android/Window.vala
			this.close_request.connect(() => {
				this.closed = true;
				if (this.session != null) {
					this.session.watching = false;
				}
				if (this.leaving) {
					return false;
				}
				this.app.quit();
				return false;
			});
```

- [`controller/TabList.vala`](../../controller/TabList.vala) selects a place and emits `chosen`. It keeps no history of earlier places.

```175:181:controller/TabList.vala
			list.row_selected.connect((row) => {
				if (row == null) {
					return;
				}
				this.settings_list.unselect_all();
				this.chosen(row.name, ((Gtk.Label) row.child).label);
			});
```

- [`controller/android/Window.vala`](../../controller/android/Window.vala) `tabs.chosen` only switches `pages.visible_child_name` and the header title. The overlay split is a local in `open`.
- Inner tabs today:
  - [`controller/tab/Assets.vala`](../../controller/tab/Assets.vala) `pages`: `system-info`, `software`
  - [`controller/tab/Asset/Software.vala`](../../controller/tab/Asset/Software.vala) local stack: `debian`, `rpm`, `windows`
  - [`controller/tab/Asset/Software.vala`](../../controller/tab/Asset/Software.vala) shortens the Debian and RPM tab labels with `#if ANDROID`. Other pages use `window.is_narrow` for that kind of layout.
  - [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) local `detail` with General, Users, package, Interfaces, Storage, Monitors
  - [`controller/tab/Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala) private stack: `issues`, `services`
  - [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) local stack: `output`, `history`
  - [`controller/tab/Register/Agent.vala`](../../controller/tab/Register/Agent.vala) private stack: `current`, `pending`
- Libadwaita `AdwDialogHost` also listens to window `close-request`. If a dialog is visible, it calls `adw_dialog_close` and stops the close.
- `adw_dialog_close` closes when `can-close` is true. When `can-close` is false, it emits `close-attempt` and leaves the dialog open.
- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) keeps `can-close` false. A short click on the header close toasts. A dirty `close-attempt` uses that same toast.

```617:638:controller/dialog/EditMonitor.vala
			this.content_header.short_click.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("All changes will be lost. Press and hold to cancel."));
			});
			this.content_header.confirmed.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				this.force_close();
			});
			this.close_attempt.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				if (!this.form_dirty) {
					this.force_close();
					return;
				}
				this.toasts.add_toast(new Adw.Toast("All changes will be lost. Press and hold to cancel."));
			});
```

- [`controller/dialog/Upload.vala`](../../controller/dialog/Upload.vala) keeps `can-close` false. `close-attempt` cancels the upload.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) sets `can-close` false on Android. The header Close calls `request_close`. There is no `close-attempt` toast.
- [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) sets `can-close` false. The header Close calls `request_close`. There is no `close-attempt` toast.
- The Android window `close-request` handler is connected in the constructor, before a dialog host is rooted. That handler currently sets `closed` and quits even when a dialog may still be on screen.
- [`shared/android/ArgusApplication.java`](../../shared/android/ArgusApplication.java) is already the Android application class. [`packaging/android/build-apk.sh`](../../packaging/android/build-apk.sh) copies Argus Java into the Pixiewood tree and points the manifest at that class.
- The launcher activity is still `org.gtk.android.ToplevelActivity`. Argus does not subclass that activity today.
- `ToplevelActivity` registers its own Back callback and always calls `notifyOnBackPress`. That is the path that becomes `GDK_DELETE`.
- [`controller/android/Application.vala`](../../controller/android/Application.vala) presents `Window` and then `Dialog.Bootstrap` before `Window.open`. Back during Bootstrap still has to reach that window.

### Debugging

#### Current debug output

- `/tmp/argus-review/emu-back-report-now.png`, 2026-12-29, emulator already running, controller pid 12590
  - Monitoring → Monitors is on screen. Search contains `diskxyz`. The keyboard is open. The header is off the top.
- `/tmp/argus-review/emu-31-back.png`, earlier emulator session, after `KEYCODE_BACK` while a dialog was the intended target
  - Monitoring → Monitors is on screen. No dialog is visible.
- `/tmp/argus-review/emu-101-v3-dash2.png`, earlier emulator session, after `KEYCODE_BACK`
  - The Android home screen is on screen. The controller is not.
- `/tmp/argus-review/emu-15-after-ime-back.png`, earlier emulator session, after Back with the keyboard open
  - The Monitoring header is on screen again. That Back dismissed the keyboard.
- `emulator-5554` `cache/argusrm/controller.log`, pulled 2026-12-29, app already running
  ```
  07:40:24.890965: G_LOG_LEVEL_MESSAGE : Application.vala:144: controller starting
  07:40:27.543758: G_LOG_LEVEL_DEBUG : Application.vala:173: controller activate config_dir=/data/user/0/org.roojs.argusrm_controller/no_backup/argusrm
  07:40:30.682260: G_LOG_LEVEL_CRITICAL : gtk_box_append: assertion 'gtk_widget_get_parent (child) == NULL' failed
  07:40:50.047212: G_LOG_LEVEL_CRITICAL : argus_shared_os_query_agent_info_get_agent_id: assertion 'self != NULL' failed
  ```
  - This log has no Back or `close-request` lines.

#### Debug code added (remove when complete)

None.

### Proposed fix

Back order on the phone: dialog, then side menu, then previous marker, then Dashboard. Back never quits.

Pick Back up at the Android layer. Do not use window `close-request` for Back. `close-request` stays the real close and quit path.

`ControllerActivity.onCreate` returns early below API 33. Those phones use `onBackPressed`.

[`controller/android/Window.vala`](../../controller/android/Window.vala) `add_mark` writes the current marker. `tabs.chosen` and the inner-tab notifies call it. The Back bind returns early.

#### Phase 1 — Keep markers for places and inner tabs ✔️

- Why: [`controller/TabList.vala`](../../controller/TabList.vala) has no history. Inner stacks are private or local, so Back cannot restore them.
- A marker is seven `|` fields: place, Assets half, Software tab, Machines detail tab, Monitoring half, Issues lower tab, Registration half.
- An empty Machines detail field means that pane is hidden.
- Recording a marker skips a restore. The same marker is not pushed twice in a row.

### 1. [`controller/tab/Assets.vala`](../../controller/tab/Assets.vala) — keep the Machines and Software pages

**Why:** restore needs those instances. Today both are anonymous stack children.

**Where:** class fields after `pages`, then the two `add_titled_with_icon` calls in the constructor.

#### Add — public page instances

After `public Adw.ViewStack pages;`:

```vala
		/**
		 * Machines half of this page.
		 */
		public Asset.SystemInfo machines;
		/**
		 * Software half of this page.
		 */
		public Asset.Software software;
```

#### Remove

```vala
			this.pages.add_titled_with_icon(
				new Asset.SystemInfo(window),
				"system-info",
				"Machines",
				"computer-symbolic"
			);
			this.pages.add_titled_with_icon(
				new Asset.Software(window),
				"software",
				"Software",
				"package-x-generic-symbolic"
			);
```

#### Replace with

```vala
			this.machines = new Asset.SystemInfo(window);
			this.software = new Asset.Software(window);
			this.pages.add_titled_with_icon(
				this.machines,
				"system-info",
				"Machines",
				"computer-symbolic"
			);
			this.pages.add_titled_with_icon(
				this.software,
				"software",
				"Software",
				"package-x-generic-symbolic"
			);
```

### 2. [`controller/tab/Asset/Software.vala`](../../controller/tab/Asset/Software.vala) — public stack and toggle group

**Why:** Software restore must set the toggle. The stack notify does not drive that group. The Debian and RPM labels currently use `#if ANDROID`. Those labels follow `window.is_narrow`, same as the other narrow layout.

**Where:** class fields, then the constructor locals `pages` and `group`, then the two `#if ANDROID` label blocks.

#### Add — public Software handles

After the class opens, before the constructor:

```vala
		/**
		 * Debian, RPM, and Windows pages.
		 */
		public Adw.ViewStack pages;
		/**
		 * Switcher for {@link pages}.
		 */
		public Adw.ToggleGroup group;
```

#### Remove

```vala
			var pages = new Adw.ViewStack() {
				hexpand = true,
				vexpand = true
			};
			var group = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				homogeneous = true,
				hexpand = true
			};
			group.add_css_class("both");
```

#### Replace with

```vala
			this.pages = new Adw.ViewStack() {
				hexpand = true,
				vexpand = true
			};
			this.group = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				homogeneous = true,
				hexpand = true
			};
			this.group.add_css_class("both");
```

#### Remove — constructor body after the field assignment

```vala
			var debian = new DebPackages(window);
			pages.add_titled_with_icon(debian, "debian", "Debian packages", "emblem-debian-symbolic");
			var debian_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var debian_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			debian_row.append(new Gtk.Image.from_icon_name("emblem-debian-symbolic"));
#if ANDROID
			debian_row.append(new Gtk.Label("Debian"));
#else
			debian_row.append(new Gtk.Label("Debian packages"));
#endif
			group.add(new Adw.Toggle() {
				name = "debian",
				child = new Gtk.CenterBox() {
					center_widget = debian_row,
					end_widget = debian_spin,
					hexpand = true
				}
			});
			debian.bind_property("refreshing", debian_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			var rpm = new RpmPackages(window);
			pages.add_titled_with_icon(rpm, "rpm", "RPM packages", "application-x-rpm-symbolic");
			var rpm_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var rpm_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			rpm_row.append(new Gtk.Image.from_icon_name("application-x-rpm-symbolic"));
#if ANDROID
			rpm_row.append(new Gtk.Label("RPM"));
#else
			rpm_row.append(new Gtk.Label("RPM packages"));
#endif
			group.add(new Adw.Toggle() {
				name = "rpm",
				child = new Gtk.CenterBox() {
					center_widget = rpm_row,
					end_widget = rpm_spin,
					hexpand = true
				}
			});
			rpm.bind_property("refreshing", rpm_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			var windows = new Programs(window);
			pages.add_titled_with_icon(windows, "windows", "Windows", "windows-symbolic");
			var windows_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var windows_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			windows_row.append(new Gtk.Image.from_icon_name("windows-symbolic"));
			windows_row.append(new Gtk.Label("Windows"));
			group.add(new Adw.Toggle() {
				name = "windows",
				child = new Gtk.CenterBox() {
					center_widget = windows_row,
					end_widget = windows_spin,
					hexpand = true
				}
			});
			windows.bind_property("refreshing", windows_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			group.notify["active-name"].connect(() => {
				var name = group.active_name;
				if (name == null || name == "") {
					return;
				}
				pages.visible_child_name = name;
			});
			group.active_name = "debian";
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0);
			/* Vala set_css_name renames the Gtk.Box class, so later
			 * pages lose Adwaita row padding. */
			bar.append(group);
			bar.margin_start = 12;
			bar.margin_end = 12;
			bar.margin_top = 0;
			bar.margin_bottom = 4;
			this.append(bar);
			this.append(pages);
```

#### Replace with

```vala
			var debian = new DebPackages(window);
			this.pages.add_titled_with_icon(debian, "debian", "Debian packages", "emblem-debian-symbolic");
			var debian_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var debian_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			debian_row.append(new Gtk.Image.from_icon_name("emblem-debian-symbolic"));
			debian_row.append(new Gtk.Label(window.is_narrow ? "Debian" : "Debian packages"));
			this.group.add(new Adw.Toggle() {
				name = "debian",
				child = new Gtk.CenterBox() {
					center_widget = debian_row,
					end_widget = debian_spin,
					hexpand = true
				}
			});
			debian.bind_property("refreshing", debian_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			var rpm = new RpmPackages(window);
			this.pages.add_titled_with_icon(rpm, "rpm", "RPM packages", "application-x-rpm-symbolic");
			var rpm_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var rpm_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			rpm_row.append(new Gtk.Image.from_icon_name("application-x-rpm-symbolic"));
			rpm_row.append(new Gtk.Label(window.is_narrow ? "RPM" : "RPM packages"));
			this.group.add(new Adw.Toggle() {
				name = "rpm",
				child = new Gtk.CenterBox() {
					center_widget = rpm_row,
					end_widget = rpm_spin,
					hexpand = true
				}
			});
			rpm.bind_property("refreshing", rpm_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			var windows = new Programs(window);
			this.pages.add_titled_with_icon(windows, "windows", "Windows", "windows-symbolic");
			var windows_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var windows_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			windows_row.append(new Gtk.Image.from_icon_name("windows-symbolic"));
			windows_row.append(new Gtk.Label("Windows"));
			this.group.add(new Adw.Toggle() {
				name = "windows",
				child = new Gtk.CenterBox() {
					center_widget = windows_row,
					end_widget = windows_spin,
					hexpand = true
				}
			});
			windows.bind_property("refreshing", windows_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.group.notify["active-name"].connect(() => {
				var name = this.group.active_name;
				if (name == null || name == "") {
					return;
				}
				this.pages.visible_child_name = name;
			});
			this.group.active_name = "debian";
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0);
			/* Vala set_css_name renames the Gtk.Box class, so later
			 * pages lose Adwaita row padding. */
			bar.append(this.group);
			bar.margin_start = 12;
			bar.margin_end = 12;
			bar.margin_top = 0;
			bar.margin_bottom = 4;
			this.append(bar);
			this.append(this.pages);
```

### 3. [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) — keep the machine detail pane

**Why:** a marker reads and restores that pane. The selection handler currently puts the nested reveal in the middle. That nested reveal moves to the tail.

**Where:** class fields, then every constructor use of local `detail`, then `selection.selection_changed`.

#### Add — public detail pane

After `public Argus.Controller.Window window;`:

```vala
		/**
		 * Per-machine tabs under the grid.
		 */
		public Machine.Detail detail;
```

#### Remove — constructor region that builds and uses the detail pane

```vala
			var detail = new Machine.Detail(window) {
				visible = false,
				hexpand = true,
				vexpand = true
			};
#if ANDROID
			var paned = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true
			};
			var sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			paned.append(this.overlay);
			paned.append(sep);
			paned.append(detail);
#else
			var paned = new Gtk.Paned(Gtk.Orientation.VERTICAL) {
				start_child = this.overlay,
				end_child = detail,
				resize_start_child = true,
				resize_end_child = true,
				hexpand = true,
				vexpand = true
			};
#endif
			var selection = (Gtk.MultiSelection) this.grid.model;
			selection.selection_changed.connect((position, n_items) => {
				var selected = selection.get_selection();
				if (selected.get_size() != 1) {
					detail.visible = false;
#if ANDROID
					sep.visible = false;
					this.overlay.height_request = -1;
					this.overlay.vexpand = true;
#endif
					detail.show_machine(new Argus.Shared.OSQuery.SystemInfo());
					return;
				}
				if (!detail.visible) {
					detail.visible = true;
#if ANDROID
					sep.visible = true;
					this.overlay.vexpand = false;
					this.overlay.height_request = paned.get_height() * 6 / 10;
					if (this.overlay.height_request < 1) {
						this.add_tick_callback(() => {
							if (paned.get_height() < 1) {
								return true;
							}
							this.overlay.height_request = paned.get_height() * 6 / 10;
							return false;
						});
					}
#else
					paned.position = paned.get_height() / 2;
#endif
				}
				var picked = selection.get_item(selected.get_minimum());
				if (picked is Gtk.TreeListRow) {
					picked = ((Gtk.TreeListRow) picked).item;
				}
				detail.show_machine((Argus.Shared.OSQuery.SystemInfo) picked);
			});
```

#### Replace with

```vala
			this.detail = new Machine.Detail(window) {
				visible = false,
				hexpand = true,
				vexpand = true
			};
#if ANDROID
			var paned = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true
			};
			var sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			paned.append(this.overlay);
			paned.append(sep);
			paned.append(this.detail);
#else
			var paned = new Gtk.Paned(Gtk.Orientation.VERTICAL) {
				start_child = this.overlay,
				end_child = this.detail,
				resize_start_child = true,
				resize_end_child = true,
				hexpand = true,
				vexpand = true
			};
#endif
			var selection = (Gtk.MultiSelection) this.grid.model;
			selection.selection_changed.connect((position, n_items) => {
				var selected = selection.get_selection();
				if (selected.get_size() != 1) {
					this.detail.visible = false;
#if ANDROID
					sep.visible = false;
					this.overlay.height_request = -1;
					this.overlay.vexpand = true;
#endif
					this.detail.show_machine(new Argus.Shared.OSQuery.SystemInfo());
					return;
				}
				var picked = selection.get_item(selected.get_minimum());
				if (picked is Gtk.TreeListRow) {
					picked = ((Gtk.TreeListRow) picked).item;
				}
				this.detail.show_machine((Argus.Shared.OSQuery.SystemInfo) picked);
				if (this.detail.visible) {
					return;
				}
				this.detail.visible = true;
#if ANDROID
				sep.visible = true;
				this.overlay.vexpand = false;
				this.overlay.height_request = paned.get_height() * 6 / 10;
				if (this.overlay.height_request >= 1) {
					return;
				}
				this.add_tick_callback(() => {
					if (paned.get_height() < 1) {
						return true;
					}
					this.overlay.height_request = paned.get_height() * 6 / 10;
					return false;
				});
#else
				paned.position = paned.get_height() / 2;
#endif
			});
```

### 4. [`controller/tab/Asset/Machine/Detail.vala`](../../controller/tab/Asset/Machine/Detail.vala) — public tab group

**Why:** a marker reads and restores `active-name`.

**Where:** the `group` field.

#### Remove

```vala
		private Adw.ToggleGroup group;
```

#### Replace with

```vala
		/**
		 * Detail tab names. A marker reads and restores ''active-name''.
		 */
		public Adw.ToggleGroup group;
```

### 5. [`controller/tab/Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala) — public stack and Issues page

**Why:** restore needs both.

**Where:** the two private fields.

#### Remove

```vala
		private Adw.ViewStack stack;
		private Issues issues;
```

#### Replace with

```vala
		/**
		 * Active Issues and Monitors.
		 */
		public Adw.ViewStack stack;
		/**
		 * Active Issues page, including Output and History.
		 */
		public Issues issues;
```

### 6. [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) — public Output / History handles

**Why:** setting the stack alone leaves the toggle on the old name.

**Where:** class fields, then the constructor locals `pages` and `tabs`.

#### Add — public Issues handles

After `private Argus.Controller.Widget.MachineDrop machine_drop;`:

```vala
		/**
		 * Output and History pages.
		 */
		public Adw.ViewStack pages;
		/**
		 * Switcher for {@link pages}.
		 */
		public Adw.ToggleGroup tabs;
```

#### Remove — constructor region that builds Output and History

```vala
			var pages = new Adw.ViewStack() { vexpand = true };
			var output = new Output();
			pages.add_titled(output, "output", "Output");
			pages.add_titled(new Gtk.Box(Gtk.Orientation.VERTICAL, 0), "history", "History");
			var tabs = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				valign = Gtk.Align.CENTER
			};
			tabs.add(new Adw.Toggle() {
				name = "output",
				label = "Output"
			});
			tabs.add(new Adw.Toggle() {
				name = "history",
				label = "History"
			});
			tabs.active_name = "output";
			tabs.notify["active-name"].connect(() => {
				var name = tabs.active_name;
				if (name == null || name == "") {
					return;
				}
				pages.visible_child_name = name;
			});
			var tab_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 6,
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12
			};
			tab_row.append(tabs);
```

#### Replace with

```vala
			this.pages = new Adw.ViewStack() { vexpand = true };
			var output = new Output();
			this.pages.add_titled(output, "output", "Output");
			this.pages.add_titled(new Gtk.Box(Gtk.Orientation.VERTICAL, 0), "history", "History");
			this.tabs = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				valign = Gtk.Align.CENTER
			};
			this.tabs.add(new Adw.Toggle() {
				name = "output",
				label = "Output"
			});
			this.tabs.add(new Adw.Toggle() {
				name = "history",
				label = "History"
			});
			this.tabs.active_name = "output";
			this.tabs.notify["active-name"].connect(() => {
				var name = this.tabs.active_name;
				if (name == null || name == "") {
					return;
				}
				this.pages.visible_child_name = name;
			});
			var tab_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 6,
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12
			};
			tab_row.append(this.tabs);
```

#### Remove — later `details.append(pages)`

```vala
			details.append(pages);
```

#### Replace with

```vala
			details.append(this.pages);
```

### 7. [`controller/tab/Register/Agent.vala`](../../controller/tab/Register/Agent.vala) — public Current / Bulk stack

**Why:** restore sets `visible-child-name`. The existing notify already paints the tabs.

**Where:** the `pages` field.

#### Remove

```vala
		private Adw.ViewStack pages;
```

#### Replace with

```vala
		/**
		 * Current and Bulk Registration pages.
		 */
		public Adw.ViewStack pages;
```

#### Phase 2 — Android Back calls the controller, and does not close the window ✔️

- Why: `ToplevelActivity` turns Back into `GDK_DELETE`. That is a window close. Back is not a close.
- `ControllerActivity` takes Back and calls native `nativeBack`. It does not call `notifyOnBackPress`.
- The Argus callback uses priority `1000000`, so the GTK callback at priority `0` never runs.
- Native Back is hopped onto the GTK thread with `GlibContext.runOnMain`, same as `ToplevelActivity`.
- The window handler: visible dialog first, then open menu, then previous marker, then Dashboard.
- A visible dialog uses `close()` so `can-close` and `close-attempt` still run.
- Bind that handler in the `Window` constructor, so Bootstrap Back works before `open`.
- Leave the existing `close-request` handler as the quit path.

### 8. [`shared/android/ControllerActivity.java`](../../shared/android/ControllerActivity.java) — own Back

**Why:** GTK never sees Back, so it never becomes a window close.

**Where:** new file.

#### Add — Argus activity

```java
package org.roojs.argus;

import android.os.Build;
import android.os.Bundle;
import android.window.OnBackInvokedCallback;
import org.gtk.android.GlibContext;
import org.gtk.android.ToplevelActivity;

public class ControllerActivity extends ToplevelActivity {
	private native void nativeBack();

	@Override
	protected void onCreate(Bundle savedInstanceState) {
		super.onCreate(savedInstanceState);
		if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
			return;
		}
		getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
			1000000,
			new OnBackInvokedCallback() {
				@Override
				public void onBackInvoked() {
					GlibContext.runOnMain(ControllerActivity.this::nativeBack);
				}
			});
	}

	@Override
	public void onBackPressed() {
		GlibContext.runOnMain(this::nativeBack);
	}
}
```

### 9. [`packaging/android/build-apk.sh`](../../packaging/android/build-apk.sh) — copy the activity and retarget the manifest

**Why:** the APK still launches `org.gtk.android.ToplevelActivity`.

**Where:** `install_argus_java` and `patch_argus_manifest`.

#### Remove

```bash
  local orientation_src="$ROOT_DIR/shared/android/Orientation.java"

  if [ ! -f "$app_src" ]; then
    echo "ArgusApplication.java missing: $app_src" >&2
    exit 1
  fi
  if [ ! -f "$browse_src" ]; then
    echo "PairBrowse.java missing: $browse_src" >&2
    exit 1
  fi
  if [ ! -f "$orientation_src" ]; then
    echo "Orientation.java missing: $orientation_src" >&2
    exit 1
  fi
  mkdir -p "$dest_dir"
  cp -a "$app_src" "$dest_dir/ArgusApplication.java"
  cp -a "$browse_src" "$dest_dir/PairBrowse.java"
  cp -a "$orientation_src" "$dest_dir/Orientation.java"
```

#### Replace with

```bash
  local orientation_src="$ROOT_DIR/shared/android/Orientation.java"
  local activity_src="$ROOT_DIR/shared/android/ControllerActivity.java"

  if [ ! -f "$app_src" ]; then
    echo "ArgusApplication.java missing: $app_src" >&2
    exit 1
  fi
  if [ ! -f "$browse_src" ]; then
    echo "PairBrowse.java missing: $browse_src" >&2
    exit 1
  fi
  if [ ! -f "$orientation_src" ]; then
    echo "Orientation.java missing: $orientation_src" >&2
    exit 1
  fi
  if [ ! -f "$activity_src" ]; then
    echo "ControllerActivity.java missing: $activity_src" >&2
    exit 1
  fi
  mkdir -p "$dest_dir"
  cp -a "$app_src" "$dest_dir/ArgusApplication.java"
  cp -a "$browse_src" "$dest_dir/PairBrowse.java"
  cp -a "$orientation_src" "$dest_dir/Orientation.java"
  cp -a "$activity_src" "$dest_dir/ControllerActivity.java"
```

#### Add — point the launcher activity at ControllerActivity

In `patch_argus_manifest`, after the `ArgusApplication` `sed`:

```bash
  sed -i 's/android:name="org.gtk.android.ToplevelActivity"/android:name="org.roojs.argus.ControllerActivity"/' "$manifest"
```

### 10. [`controller/android/back.h`](../../controller/android/back.h) and [`controller/android/back.c`](../../controller/android/back.c) — JNI Back reaches the window

**Why:** Java cannot touch GTK widgets. The window binds a callback.

**Where:** new files. [`controller/meson.build`](../../controller/meson.build) already adds `controller/android` to the include path.

#### Add — `back.h`

```c
#pragma once

#include <glib.h>

G_BEGIN_DECLS

typedef void (*ArgusAndroidBack) (void *user_data);

void argus_android_back_bind (ArgusAndroidBack handler, void *user_data);

void argus_android_back (void);

G_END_DECLS
```

#### Add — `back.c`

```c
#include "back.h"

#include <jni.h>

static ArgusAndroidBack argus_android_back_handler = NULL;
static void *argus_android_back_target = NULL;

void
argus_android_back_bind (ArgusAndroidBack handler, void *user_data)
{
	argus_android_back_handler = handler;
	argus_android_back_target = user_data;
}

void
argus_android_back (void)
{
	if (argus_android_back_handler == NULL) {
		return;
	}
	argus_android_back_handler (argus_android_back_target);
}

JNIEXPORT void JNICALL
Java_org_roojs_argus_ControllerActivity_nativeBack (JNIEnv *env, jobject self)
{
	argus_android_back ();
}
```

#### Add — compile `back.c` with the Android controller

In [`controller/meson.build`](../../controller/meson.build), Android `sources`:

```meson
		'android/android-gio-tls.c',
		'android/back.c',
```

### 11. [`controller/android/Window.vala`](../../controller/android/Window.vala) — bind Back, keep markers, restore on Back

**Why:** this window owns the dialog, the drawer, the place, and the inner tabs.

**Where:** file-level extern, class fields, constructor, `open`.

#### Add — C Back bind

After the existing `argus_android_portrait` extern:

```vala
[CCode (cheader_filename = "back.h", has_target = true)]
private extern void argus_android_back_bind (ArgusAndroidBack handler);

[CCode (has_target = true)]
private delegate void ArgusAndroidBack ();
```

#### Add — marker fields

After `private Gtk.ToggleButton menu_button;`:

```vala
		private Gee.ArrayList<string> marks {
			get; set; default = new Gee.ArrayList<string>();
		}
		private bool restoring = false;
		private Adw.OverlaySplitView split {
			get; set; default = new Adw.OverlaySplitView();
		}
```

#### Add — bind Back in the constructor

After the existing `close-request` connect, still inside the constructor. Bootstrap is on this window before `open`, so `this.pages` is still unset then. A dialog close is the only Back action in that state. Each Back case returns.

```vala
			argus_android_back_bind(() => {
				var dialog = this.get_visible_dialog();
				if (dialog != null) {
					dialog.close();
					return;
				}
				if (this.split.show_sidebar) {
					this.split.show_sidebar = false;
					return;
				}
				if (this.pages == null) {
					return;
				}
				if (this.marks.size < 1) {
					return;
				}
				if (this.marks.size < 2) {
					if (this.pages.visible_child_name == "dashboard") {
						return;
					}
					this.tabs.select_key("dashboard");
					return;
				}
				this.marks.remove_at(this.marks.size - 1);
				var parts = this.marks.get(this.marks.size - 1).split("|");
				this.restoring = true;
				this.tabs.select_key(parts[0]);
				this.assets_page.pages.visible_child_name = parts[1];
				this.assets_page.software.group.active_name = parts[2];
				if (parts[3] == "") {
					this.assets_page.machines.detail.visible = false;
				}
				if (parts[3] != "") {
					this.assets_page.machines.detail.visible = true;
					this.assets_page.machines.detail.group.active_name = parts[3];
				}
				this.monitoring_page.stack.visible_child_name = parts[4];
				this.monitoring_page.issues.tabs.active_name = parts[5];
				this.register_page.pages.visible_child_name = parts[6];
				this.restoring = false;
			});
```

#### Remove — local split in `open`

```vala
			var split = new Adw.OverlaySplitView() {
				sidebar = sidebar_bar,
				content = this.content_bar,
				collapsed = true,
				show_sidebar = false,
				min_sidebar_width = 240,
				max_sidebar_width = 300,
				hexpand = true,
				vexpand = true
			};
			split.bind_property("show-sidebar", this.menu_button, "active",
				GLib.BindingFlags.BIDIRECTIONAL | GLib.BindingFlags.SYNC_CREATE);
```

#### Replace with

```vala
			this.split = new Adw.OverlaySplitView() {
				sidebar = sidebar_bar,
				content = this.content_bar,
				collapsed = true,
				show_sidebar = false,
				min_sidebar_width = 240,
				max_sidebar_width = 300,
				hexpand = true,
				vexpand = true
			};
			this.split.bind_property("show-sidebar", this.menu_button, "active",
				GLib.BindingFlags.BIDIRECTIONAL | GLib.BindingFlags.SYNC_CREATE);
```

#### Remove — `chosen` still talks to the local split, and does not record a marker

```vala
			tabs.chosen.connect((key, title) => {
				pages.visible_child_name = key;
				this.place_title = title;
				this.content_title_label.label = "Argus RM Controller - " + title;
				if (key == "registration") {
					this.register_page.focus_current();
					this.check_bulk_open.begin();
				}
				if (!ready) {
					ready = true;
					return;
				}
				split.show_sidebar = false;
			});
			this.content = split;
```

#### Replace with

```vala
			tabs.chosen.connect((key, title) => {
				pages.visible_child_name = key;
				this.place_title = title;
				this.content_title_label.label = "Argus RM Controller - " + title;
				if (key == "registration") {
					this.register_page.focus_current();
					this.check_bulk_open.begin();
				}
				this.add_mark();
				if (!ready) {
					ready = true;
					return;
				}
				this.split.show_sidebar = false;
			});
			this.content = this.split;
```

#### Add — `add_mark` on the Android window

After `open`, before `check_bulk_open`. A restore skips the write. The same marker is not stored twice in a row.

```vala
		/**
		 * Push the current place and inner tabs onto {@link marks}.
		 *
		 * {@link tabs.chosen} and the inner-tab notifies call this.
		 * A restore skips the write. The same marker is not stored
		 * twice in a row.
		 */
		private void add_mark()
		{
			if (this.restoring) {
				return;
			}
			var detail_tab = "";
			if (this.assets_page.machines.detail.visible) {
				detail_tab = this.assets_page.machines.detail.group.active_name != null ?
					this.assets_page.machines.detail.group.active_name : "";
			}
			var mark = this.pages.visible_child_name + "|" +
				this.assets_page.pages.visible_child_name + "|" +
				this.assets_page.software.pages.visible_child_name + "|" +
				detail_tab + "|" +
				this.monitoring_page.stack.visible_child_name + "|" +
				this.monitoring_page.issues.pages.visible_child_name + "|" +
				this.register_page.pages.visible_child_name;
			if (this.marks.size > 0 &&
				this.marks.get(this.marks.size - 1) == mark) {
				return;
			}
			this.marks.add(mark);
		}
```

#### Add — record a marker when an inner tab changes

After `this.check_bulk_open.begin();` at the end of `open`. `tabs.chosen` already calls `add_mark`. The last call stores the opening Dashboard marker.

```vala
			this.assets_page.pages.notify["visible-child-name"].connect(() => {
				this.add_mark();
			});
			this.assets_page.software.pages.notify["visible-child-name"].connect(() => {
				this.add_mark();
			});
			this.assets_page.machines.detail.notify["visible"].connect(() => {
				this.add_mark();
			});
			this.assets_page.machines.detail.group.notify["active-name"].connect(() => {
				this.add_mark();
			});
			this.monitoring_page.stack.notify["visible-child-name"].connect(() => {
				this.add_mark();
			});
			this.monitoring_page.issues.pages.notify["visible-child-name"].connect(() => {
				this.add_mark();
			});
			this.register_page.pages.notify["visible-child-name"].connect(() => {
				this.add_mark();
			});
			this.add_mark();
```

#### Phase 3 — A refused dialog close toasts like the click ✔️

- Why: Android Back now calls `dialog.close()`. A `can-close` false dialog emits `close-attempt`. Edit Monitor already toasts the short-click text. Bootstrap and RegisterWindow Close buttons close, so Back should close those the same way.
- Edit Monitor keeps `All changes will be lost. Press and hold to cancel.`
- A machine Close that needs a hold keeps `Save first. Press and hold to close.`
- Bootstrap and RegisterWindow `close-attempt` call the same `request_close` as the header Close.
- Upload keeps cancel on `close-attempt`.

### 12. [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) — Back matches Close

**Why:** Android Back calls `close()`. `can-close` is false, so `close-attempt` must run `request_close`.

**Where:** after `this.can_close = false` on Android.

#### Add — `close-attempt` on Bootstrap

```vala
			this.close_attempt.connect(() => {
				this.request_close();
			});
```

### 13. [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) — Back matches Close

**Why:** same as Bootstrap. The header Close already calls `request_close`.

**Where:** after `this.can_close = false`.

#### Add — `close-attempt` on RegisterWindow

```vala
			this.close_attempt.connect(() => {
				this.request_close();
			});
```

### LLM

- ℹ️ GTK Android Back path: `ToplevelActivity.notifyOnBackPress` → `_gdk_android_toplevel_on_back_press` → `gdk_delete_event_new` → window `close-request`.
- ℹ️ Libadwaita `src/adw-dialog-host.c` `close_request_cb`: if any dialog is hosted, `adw_dialog_close` the visible one and return `GDK_EVENT_STOP`.
- ℹ️ `Adw.ApplicationWindow.get_visible_dialog` is available on the Android window. A null reply means no dialog. That is the Adwaita contract.
- ℹ️ `Gtk.Stack pages` is unset until `open`. Back during Bootstrap uses that.
- ℹ️ Android IME usually consumes the first Back while the keyboard is open. `emu-15-after-ime-back.png` matches that.
- ℹ️ Android `OnBackInvokedDispatcher` invokes only the highest priority callback. `PRIORITY_OVERLAY` is `1000000`.
- ✔️ User chose: never leave the app; empty history goes to Dashboard; inner tabs are markers; open menu only closes; toast matches click; hold close talks about losing changes.
- ✔️ User chose: pick Back up at the Android layer. Do not use `close-request` for Back.
- ✔️ User asked for an early return in `ControllerActivity.onCreate` below API 33.
- 🚫 Do not override window `close-request` for Back.
- ✔️ User asked for `add_mark` on `tabs.chosen`. Inner-tab notifies call the same method.
- ✔️ User asked for early return on the Back bind. Dashboard with no history returns without another select.
- ✔️ User asked for early return when `this.marks.size < 1`. Size under 2 then goes to Dashboard or stays there. Restore of the previous marker is the tail.
- ✔️ User asked to reorder `selection.selection_changed` so the nested reveal is the tail. One selected row shows the machine first. An already visible detail returns. The reveal and split layout run last.
- ✔️ User asked for early return when `this.overlay.height_request` is already at least 1. The tick callback is the tail.
- ℹ️ If Android Back no longer becomes `close-request`, the dialog host will not close the dialog. The window Back handler calls `dialog.close()`.
- ℹ️ Argus already ships Java through `shared/android/` and `packaging/android/build-apk.sh`. Orientation is the existing JNI pattern.
- ℹ️ Software restore sets `group.active-name`. Issues restore sets `tabs.active-name`. Those groups drive the stacks.
- ✔️ Phase 1 constructor edits now use one contiguous Remove / Replace with region per file. The earlier one-line fences were the same rename split apart.
- ✔️ User asked to fix the Software `#if ANDROID` label ifdefs. Those labels follow `window.is_narrow`.
- ✔️ User asked for a ternary on those labels, not two `if` blocks.
- ℹ️ Desktop [`controller/Window.vala`](../../controller/Window.vala) `is_narrow` is always false. Android [`controller/android/Window.vala`](../../controller/android/Window.vala) `is_narrow` is portrait. Landscape Android then uses the long Debian packages and RPM packages labels.
- 🚫 Do not start the controller UI from an agent session to collect Back evidence. Ask first.
- ✔️ Applied. Desktop `meson compile -C build` succeeded. Android `Window.vala` and `back.c` are Android-only sources, so that desktop compile did not build them.
- ⏳ Live Back on the already-running emulator after the fix: dialog, dirty Edit Monitor, open menu, inner tab, empty history.
- Paths
  - `docs/bug-fix-process.md`
  - `controller/android/Window.vala`
  - `controller/android/back.c`
  - `controller/android/back.h`
  - `controller/meson.build`
  - `shared/android/ArgusApplication.java`
  - `shared/android/ControllerActivity.java`
  - `shared/android/Orientation.java`
  - `packaging/android/build-apk.sh`
  - `controller/TabList.vala`
  - `controller/tab/Assets.vala`
  - `controller/tab/Asset/Software.vala`
  - `controller/tab/Asset/SystemInfo.vala`
  - `controller/tab/Asset/Machine/Detail.vala`
  - `controller/tab/Monitoring/Page.vala`
  - `controller/tab/Monitoring/Issues.vala`
  - `controller/tab/Register/Agent.vala`
  - `controller/dialog/EditMonitor.vala`
  - `controller/dialog/Bootstrap.vala`
  - `controller/dialog/Upload.vala`
  - `shared/RegisterWindow.vala`
