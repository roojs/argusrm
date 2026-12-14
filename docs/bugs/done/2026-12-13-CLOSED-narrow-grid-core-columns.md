# Narrow grids count extra columns before the minimum set
**Status:** ✅

### User decisions required

- 💩 Confirm on the emulator. Machines should fill the width, with Computer name taking the spare space. A machine's Monitors tab should lead with Status, then the check name, Edit, and Enabled. The edit icon should draw.

### User reported

- 🔷 On the Assets page, the Machines list and the software lists are not keeping the minimum columns when the width is narrow.
- 🔷 Those lists were meant to keep two or three columns and hide the others when the width is too narrow.
- 🔷 Propose the fix as a bug for review. After it is approved, apply it and test it on the emulator.
- 🔷 The columns that remain are too narrow. They should grow to fill the width. On Machines that may be because the expand column is not one of the columns still shown. On Android that column might be Hostname.
- 🔷 On a machine's Monitors tab, Status should be the first column. Edit, the on/off column, and the check name should stay visible. The edit icon is broken on Android.

### Success scenario

- A turned-on minimum column stays visible, including when that set is already wider than the grid.
- Its width is reserved before any other column is considered.
- Another turned-on column is shown only when its width still fits beside that reserved set and the extras already accepted.
- A shown column stays in its original place.
- A column turned off in the header menu stays off at every width.
- Machines below 502px hides Hostname.
- Machines at 342px or wider still shows Logged in users with S/W, OS, and Computer name.
- Debian packages below 438px hides Leaf.
- Debian packages still shows Name, Max version, and Remove.
- Windows programs below 488px hides Flag and Type.
- Windows programs still shows Name, Publisher, and Uninstall.
- RPM packages below 430px hides Arch.
- RPM packages still shows Name and Max version.
- A desktop build still shows every turned-on column.

### Current behavior

- On a 412px-wide grid, Machines was still showing Hostname and the columns after Computer name.
- The width pass never ran. `Adw.Bin` has a layout manager, so `size_allocate` is not called.
- After the fit moved to `map`, Machines showed S/W, OS, Logged in users, and Computer name.
- Debian showed Name, Max version, and Remove.

### Codebase observed behavior

- [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) `fit_columns` walks `menu_columns` once.
  - A turned-off menu action is hidden and skipped.
  - A minimum column is shown, and its `fixed_width` is added to `used`, at the moment the walk reaches it.
  - Any other turned-on column is shown when `used + fixed_width` is within the scrolled window width.

```vala
				if (cores.unset(column.get_data<string>("argus-column-name"))) {
					column.visible = true;
					if (column.fixed_width > 0) {
						used += column.fixed_width;
					}
					continue;
				}
```

- [`controller/tab/Asset/SystemInfo.vala`](../../../controller/tab/Asset/SystemInfo.vala) keeps `pkgs-status`, `os-status`, and `computer-name`.
- [`controller/resources/columns/system_info.csv`](../../../controller/resources/columns/system_info.csv) turned-on widths, in file order, are S/W 36, OS 36, Logged in users 120, Hostname 160, Computer name 150.
  - Hostname is tested while `used` is 72.
  - Computer name is forced on after Hostname has been accepted.
- [`controller/tab/Asset/DebPackages.vala`](../../../controller/tab/Asset/DebPackages.vala) keeps `name`, `max-version`, and `remove`.
- [`controller/resources/columns/deb_packages.csv`](../../../controller/resources/columns/deb_packages.csv) turned-on widths put Leaf 70 and Arch 90 before Max version 140 and Remove 48.
- [`controller/tab/Asset/Programs.vala`](../../../controller/tab/Asset/Programs.vala) keeps `name`, `publisher`, and `uninstall-count`.
- [`controller/resources/columns/programs.csv`](../../../controller/resources/columns/programs.csv) puts Flag 48 and Type 48 before Publisher 160 and Name 200.
- [`controller/tab/Asset/RpmPackages.vala`](../../../controller/tab/Asset/RpmPackages.vala) keeps `name` and `max-version`.
- [`controller/resources/columns/rpm_packages.csv`](../../../controller/resources/columns/rpm_packages.csv) puts Arch 90 between Name 180 and Max version 160.
- The same walk serves every tab that sets `core_columns`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

- None. The fit log in `fit_columns` was removed after the emulator run.

### Proposed fix

### ✔️ Phase 1 — Reserve the minimum columns first

- **Why:** The running total grows as the walk meets each column.
  - A minimum column later in the file is still shown.
  - The grid is then wider than the width that was measured.
- **Where:** [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) `fit_columns`.
  - The doc comment above the method.
  - After `var used = 0`, before the visibility loop.
  - The minimum-column branch inside that loop.
- **Depends on:** none.

#### Remove

```vala
		 * Show the core columns, then turned-on columns that fit.
		 *
		 * The menu action keeps the user's choice. This only
```

#### Replace with — say that minimum widths are counted first

```vala
		 * Show the core columns, then turned-on columns that fit.
		 *
		 * Turned-on core widths are counted before that scan.
		 *
		 * The menu action keeps the user's choice. This only
```

#### Add — after `var used = 0`, before the visibility loop. Sum turned-on minimum widths, then restore the name map for the scan.

```vala
			foreach (var column in this.menu_columns) {
				if (!column.get_data<GLib.SimpleAction>(
					"argus-column-action").state.get_boolean()) {
					continue;
				}
				if (!cores.unset(column.get_data<string>("argus-column-name"))) {
					continue;
				}
				if (column.fixed_width > 0) {
					used += column.fixed_width;
				}
			}
			foreach (var name in this.core_columns) {
				cores.set(name, true);
			}
```

#### Remove

```vala
				if (cores.unset(column.get_data<string>("argus-column-name"))) {
					column.visible = true;
					if (column.fixed_width > 0) {
						used += column.fixed_width;
					}
					continue;
				}
```

#### Replace with — the width is already in `used`

```vala
				if (cores.unset(column.get_data<string>("argus-column-name"))) {
					column.visible = true;
					continue;
				}
```

### LLM

- ✔️ Phase 1 is applied in `controller/tab/Base.vala`.
- ℹ️ `ninja -C .pixiewood/bin-aarch64 controller/libargus-controller.so` regenerated with Meson 1.7.0 and stopped at `controller/meson.build:61` (`Android requires Meson >= 1.8.0`). `build.ninja` was still present.
- ✔️ `packaging/android/build-apk.sh` used Meson 1.12.1, compiled `tab_Base.c`, and wrote `.pixiewood/android/app/build/outputs/apk/debug/app-arm64-v8a-debug.apk` (versionName 0.1.147, versionCode 1171).
- ✔️ `adb -s emulator-5554 install -r` succeeded. `am start` brought `org.roojs.argusrm_controller/org.gtk.android.ToplevelActivity` up. The phone `SM_S9380` was left alone.
- 🚫 `size_allocate` does not run. [`gtk/gtkwidget.h`](../../../.pixiewood/pixie/include/gtk-4.0/gtk/gtkwidget.h) calls that vfunc only when the widget has no layout manager. {@link Adw.Bin} has one, so `fit_columns` never ran. The debug strings were in the installed library and never appeared in `cache/argusrm/controller.log`.
- ✔️ The fit runs from `map`, once. On `emulator-5554` the scrolled width was 412. Machines kept S/W, OS, Logged in users, and Computer name, and hid Hostname. Debian kept Name, Max version, and Remove, and hid Leaf.
- ℹ️ Hostname is not the column that grows. It is hidden below 502px. Computer name is the last visible text column, so it takes the spare width when CPU brand is hidden.
- ℹ️ Machine monitors now lead with Status, then Check, Edit, and Enabled. Those four are the core columns. `document-edit-symbolic.svg` is in the APK icon set.
- ℹ️ The edit button still drew the missing-image icon. Android recopies `files/` only when `assets/afpr` changes, and the incremental install kept the old fingerprint, so the new SVG never landed in the extracted theme. The file is now in that theme on `emulator-5554`, and the Monitors edit buttons draw the pencil. `install_argus_icons` rewrites `afpr` after the copy so the next full package extracts it.
- ℹ️ A column with `fixed_width` below 1 still stays shown and still does not consume width.
- ℹ️ The menu action still stores the user's choice. The pass only writes `column.visible`.
- 🚫 The core name lists on the tabs stay as they are. The walk is the defect.
- ℹ️ Machines reserves 36 + 36 + 150 = 222. Logged in users needs 342. Hostname needs 502.
- ℹ️ Debian reserves 180 + 140 + 48 = 368. Leaf needs 438.
- ℹ️ Windows reserves 200 + 160 + 80 = 440. Flag needs 488.
- ℹ️ RPM reserves 180 + 160 = 340. Arch needs 430.
