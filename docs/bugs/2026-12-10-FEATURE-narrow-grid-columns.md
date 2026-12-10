# Grids drop columns as the width gets smaller
**Status:** ✔️

### User decisions required

- None.

### User reported

- 🔷 Android screens are tiny, and a lot of the grids are quite wide.
- 🔷 Target the width of the grid. Do this on every screen.
- 🔷 As a grid gets narrower, knock off columns.
- 🔷 Each grid has a set of base columns.
- 🔷 That list lives on the tab class.
- 🔷 Leave the column file schema as it is.
- 🔷 Put the width behaviour in the base tab.
- 🔷 Machines keeps S/W, OS, and Computer name. Those are the little icons and the computer name.
- 🔷 Scan the other columns from the left and add any that still fit.
- 🔷 The column order stays the same. An extra column goes back in its own place.
- 🔷 On a phone, Machines would show S/W, OS, Logged in users, and Computer name.
- 🔷 Machine software keeps Name and Version.
- 🔷 IP addresses keep Interface and Address.
- 🔷 Mounts keep Mount, Total, and Free.
- 🔷 The % full column is twice as wide as it should be. Make it narrower.
- 🔷 Put a percent sign on the end of the % full text.
- 🔷 The Software page Debian grid keeps Name, Max version, and Remove.
- 🔷 The Software page RPM grid keeps Name, Max version, and Remove. There is nothing here to test that on.
- 🔷 The Software page Windows grid keeps Name, Publisher, and Uninstall.
- 🔷 Tasks uses the same width rule.
- 🔷 Connected on Tasks should be a tiny column. It is a big column now.
- 🔷 State on Tasks stays text. It may be too long. An icon was considered and dropped.
- 🔷 Tasks keeps Machine, Task, and State.
- 🔷 Monitoring is not on this phone, so leave it out.
- 🔷 Agents keeps Hostname, Kind, Remove, and Connected.
- 🔷 That set of grids is enough for now.
- 🔷 Do this on the touch device. Leave the desktop grids alone.
- 🔷 Android lays the grid out once. Do not fit again when the window resizes.

### Success scenario

- A desktop grid keeps every turned-on column.
- Android fits a grid with a core list once, the first time that grid has a width.
- A later resize does not fit again.
- The core columns stay shown.
- The other columns that are turned on are considered from left to right.
- One of those is shown when its width still fits beside the columns already chosen.
- One that does not fit stays off the grid, and the scan keeps going.
- A column that is shown sits in its original place.
- A column turned off in the header menu stays off at every width.
- The menu tick stays on the user's choice when the width hides a column.
- A grid with no core list shows the same columns it shows today.
- Machines, at a phone width, shows S/W, OS, Logged in users, and Computer name, in that order.
- A machine's package list shows Name and Version, then any other turned-on column that fits.
- That applies to the Windows, Debian, and RPM package lists on the machine.
- IP addresses shows Interface and Address, then any other turned-on column that fits.
- Mounts shows Mount, Total, and Free, then any other turned-on column that fits.
- The % full column is half its current width.
- A % full cell reads with a percent sign, such as `42%`.
- The Software page Debian grid shows Name, Max version, and Remove, then any other turned-on column that fits.
- The Software page Windows grid shows Name, Publisher, and Uninstall, then any other turned-on column that fits.
- Tasks shows Machine, Task, and State.
- State on Tasks is still the words, including a value such as running.
- Connected on Tasks is only wide enough for the tick.
- Agents shows Hostname, Kind, Connected, and Remove, in that order, then any other turned-on column that fits.
- Monitoring, Scripts, and the other grids with no core list are unchanged.

### Current behavior

- The Machines grid is wider than a phone.
- The turned-on columns stay on the grid, and the grid scrolls sideways.
- The same is true of the machine package list, IP addresses, mounts, the Software page, Tasks, and Agents.
- A % full cell is the number alone.
- Connected on Tasks takes a wide column for a tick.

### Codebase observed behavior

- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `column_menu` reads the column file and appends every column in that order. `visible` starts from `ON` or `off`. `fixed_width` is the pixel width. Nothing looks at the grid width.
- The header menu stores that same on or off choice on the column action and writes `column.visible` from it.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `column_grid` puts the grid in a `Gtk.ScrolledWindow`.
- A `number` cell takes the integer property and sets the label to that text. `% full` uses `number`, so the label is the digits alone.

```655:663:controller/tab/Base.vala
					case "number":
					case "bytes":
					case "mhz":
						item.child = new Gtk.Label("") {
							xalign = 1,
							hexpand = true,
							ellipsize = Pango.EllipsizeMode.END,
							attributes = header_column ? attrs : null
						};
						break;
```

- [`shared/OSQuery/Mounts.vala`](../../shared/OSQuery/Mounts.vala) `display_percent_full` is an `int` from 0 to 100.
- [`controller/resources/columns/system_info.csv`](../../controller/resources/columns/system_info.csv) is the Machines grid. Turned on, in order: S/W `pkgs-status` 36, OS `os-status` 36, Logged in users `logged-in-users` 120, Hostname `hostname` 160, Computer name `computer-name` 150, Hardware vendor `hardware-vendor` 130, CPU brand `cpu-brand` 240, Operating system `operating-system` 180, OS status `os-status` 90.
- S/W and OS are `status` circles. Computer name is text.
- The file has two columns named `os-status`. The 36px one is titled OS. The 90px one is titled OS status.
- [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) is that grid. The expanding column is `cpu-brand`.
- [`controller/resources/columns/programs_machine.csv`](../../controller/resources/columns/programs_machine.csv) is the machine Windows list. Name `name` 220, Version `version` 120.
- [`controller/resources/columns/deb_packages_machine.csv`](../../controller/resources/columns/deb_packages_machine.csv) is the machine Debian list. Name `name` 200, Version `version` 140.
- [`controller/resources/columns/rpm_packages_machine.csv`](../../controller/resources/columns/rpm_packages_machine.csv) is the machine RPM list. Name `name` 200, Version `version` 140.
- [`controller/tab/Asset/Machine/Detail.vala`](../../controller/tab/Asset/Machine/Detail.vala) shows one of those three package tabs for the selected machine.
- [`controller/resources/columns/interface_addresses_machine.csv`](../../controller/resources/columns/interface_addresses_machine.csv) is Interface `interface` 120, Address `address` 240, then Point-to-point.
- [`controller/resources/columns/mounts_machine.csv`](../../controller/resources/columns/mounts_machine.csv) is Mount `path` 200, Device, Type, Total `display-total-bytes` 96, Used, Free `display-free-bytes` 96, % full `display-percent-full` 72 `number`.
- [`controller/resources/columns/deb_packages.csv`](../../controller/resources/columns/deb_packages.csv) is the Software page Debian grid. Name `name`, Max version `max-version`, Remove `remove`.
- [`controller/resources/columns/rpm_packages.csv`](../../controller/resources/columns/rpm_packages.csv) is the Software page RPM grid. Name `name`, Max version `max-version`. There is no Remove column.
- [`controller/tab/Asset/RpmPackages.vala`](../../controller/tab/Asset/RpmPackages.vala) does not add one.
- [`controller/resources/columns/programs.csv`](../../controller/resources/columns/programs.csv) is the Software page Windows grid. Name `name`, Publisher `publisher`, Uninstall `uninstall-count`.
- [`controller/resources/columns/task_targets.csv`](../../controller/resources/columns/task_targets.csv) is Tasks. Machine `agent-id-hostname` 160, Connected `agent-id-connected` 84 `tick-connected`, Task `display-task` 260, State `display-state` 100 `text`.
- [`controller/resources/columns/agent.csv`](../../controller/resources/columns/agent.csv) is Agents. Hostname `display-name`, Kind `display-kind`, Connected `connected` 64, Remove `remove`. Address, User, Version, and Registered on sit between those and are turned on.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- The column CSV keeps the fields it has now.
- A tab with an empty core list keeps every turned-on column.
- The menu action stays the user's choice. Width only changes `visible` on the grid.
- RPM Remove is not in these hunks until the decision above is answered.

### ✔️ Phase 1 — Fit columns from the base

#### `controller/tab/Base.vala` — core list

**Why:** Each tab names the columns that stay. The base remembers the columns it built.

**Where:** Class body, immediately after `expand_column`.

**Depends on:** none.

#### Add — `core_columns` and `menu_columns`

```vala
		/**
		 * Database names that stay visible on a narrow grid.
		 *
		 * Empty means the grid keeps every turned-on column.
		 * A repeated name marks the first column only.
		 */
		protected string[] core_columns = {};
		/**
		 * Columns from {@link column_menu}, in file order.
		 */
		private Gee.ArrayList<Gtk.ColumnViewColumn> menu_columns {
			get; set; default = new Gee.ArrayList<Gtk.ColumnViewColumn>();
		}
		/**
		 * True after the grid has fitted once.
		 */
		private bool fitted = false;
```

#### `controller/tab/Base.vala` — `column_menu` column list

**Why:** The width pass and the menu handler share one list.

**Where:** First line of `column_menu`.

**Depends on:** the fields above.

#### Remove

```vala
			var columns = new Gee.ArrayList<Gtk.ColumnViewColumn>();
```

#### Replace with — clear the field instead of a local list

```vala
			this.menu_columns.clear();
```

#### `controller/tab/Base.vala` — `column_menu` append

**Why:** The width pass looks up the database name on the column.

**Where:** `column_menu`, where the column is appended.

**Depends on:** the field above.

#### Remove

```vala
				this.grid.append_column(column);
				columns.add(column);
```

#### Replace with — keep the name on the column

```vala
				this.grid.append_column(column);
				column.set_data("argus-column-name", col.name);
				this.menu_columns.add(column);
```

#### `controller/tab/Base.vala` — `column_menu` menu handler

**Why:** The tick stays on the action. A grid with a core list asks the width pass to show or hide. The last-column guard counts menu choices, so a column hidden by width still counts as on.

**Where:** `column_menu`, the stateful action and its `change_state` handler.

**Depends on:** `fit_columns` below.

#### Remove

```vala
				var action = new GLib.SimpleAction.stateful(
					col.name, null, new GLib.Variant.boolean(col.visible));
				action.change_state.connect((value) => {
					if (value.get_boolean()) {
						action.set_state(value);
						column.visible = true;
						return;
					}
					var others = 0;
					foreach (var other in columns) {
						if (other == column || !other.visible) {
							continue;
						}
						others++;
					}
					if (others < 1) {
						return;
					}
					action.set_state(value);
					column.visible = false;
				});
```

#### Replace with — store the action, then fit

```vala
				var action = new GLib.SimpleAction.stateful(
					col.name, null, new GLib.Variant.boolean(col.visible));
				column.set_data("argus-column-action", action);
				action.change_state.connect((value) => {
					if (!value.get_boolean()) {
						var others = 0;
						foreach (var other in this.menu_columns) {
							if (other == column) {
								continue;
							}
							if (!other.get_data<GLib.SimpleAction>(
								"argus-column-action").state.get_boolean()) {
								continue;
							}
							others++;
						}
						if (others < 1) {
							return;
						}
					}
					action.set_state(value);
					if (this.core_columns.length > 0) {
						this.fit_columns();
						return;
					}
					column.visible = value.get_boolean();
				});
```

#### `controller/tab/Base.vala` — `fit_columns` and `size_allocate`

**Why:** Android lays the grid out once. Only that allocation is behind `#if ANDROID`. `fit_columns` stays in the shared code.

**Where:** `size_allocate` is inside `#if ANDROID`, immediately after the `Base()` constructor. `fit_columns` follows it, outside the ifdef, before `column_menu`.

**Depends on:** the fields and the column data above.

#### Add — fit once on Android

```vala
#if ANDROID
		/**
		 * Allocate the page, then fit the grid the first time it has a width.
		 *
		 * @param width allocated width
		 * @param height allocated height
		 * @param baseline allocated baseline
		 */
		public override void size_allocate(int width, int height, int baseline)
		{
			base.size_allocate(width, height, baseline);
			if (this.fitted || this.core_columns.length < 1) {
				return;
			}
			if (this.grid.parent.get_width() < 1) {
				return;
			}
			this.fitted = true;
			this.fit_columns();
		}
#endif

		/**
		 * Show the core columns, then turned-on columns that fit.
		 *
		 * The menu action keeps the user's choice. This only
		 * changes whether the column is on the grid. An empty
		 * {@link core_columns} leaves the grid alone.
		 * Core names are a {@link Gee.HashMap}. The first
		 * column of a repeated name takes that entry.
		 * A column whose width is not positive stays shown and
		 * does not consume width.
		 */
		private void fit_columns()
		{
			if (this.core_columns.length < 1) {
				return;
			}
			var space = this.grid.parent.get_width();
			if (space < 1) {
				return;
			}
			var cores = new Gee.HashMap<string, bool>();
			foreach (var name in this.core_columns) {
				cores.set(name, true);
			}
			var used = 0;
			foreach (var column in this.menu_columns) {
				if (!column.get_data<GLib.SimpleAction>(
					"argus-column-action").state.get_boolean()) {
					column.visible = false;
					continue;
				}
				if (cores.unset(column.get_data<string>("argus-column-name"))) {
					column.visible = true;
					if (column.fixed_width > 0) {
						used += column.fixed_width;
					}
					continue;
				}
				if (column.fixed_width < 1) {
					column.visible = true;
					continue;
				}
				if (used + column.fixed_width > space) {
					column.visible = false;
					continue;
				}
				column.visible = true;
				used += column.fixed_width;
			}
		}
```

### ✔️ Phase 2 — % full

#### `controller/resources/columns/mounts_machine.csv` — narrower percent column

**Why:** The column is twice as wide as it needs to be, and the cell is a bare number.

**Where:** The `% full` row.

**Depends on:** the `percent` format below.

#### Remove

```text
% full,display-percent-full,ON,72,number,ON
```

#### Replace with — half the width, percent format

```text
% full,display-percent-full,ON,36,percent,ON
```

#### `controller/tab/Base.vala` — `column_factory` setup

**Why:** A percent cell is the same right-aligned label as a number.

**Where:** `column_factory` setup, the `number` case.

**Depends on:** none.

#### Remove

```vala
					case "number":
					case "bytes":
					case "mhz":
```

#### Replace with — `percent` builds that label

```vala
					case "number":
					case "percent":
					case "bytes":
					case "mhz":
```

#### `controller/tab/Base.vala` — `column_factory` bind

**Why:** The stored value stays an `int`, so sorting stays numeric. The label gains the sign.

**Where:** `column_factory` bind, immediately before `default:`.

**Depends on:** the setup case above.

#### Add — append `%`

```vala
					case "percent":
						((Gtk.Label) item.child).label = shown + "%";
						break;

```

#### `controller/tab/Base.vala` — `column_factory` doc

**Why:** The format list has to name `percent`.

**Where:** The `column_factory` docblock, the `number` bullet and the `@param format` list.

**Depends on:** the cases above.

#### Add — bullet after the `number` line

```vala
		 *  * ''percent'' is that number with a ''%'' sign.
```

#### Remove

```vala
		 *   recent-last-connected, tick-registered, tick-connected, number,
		 *   bytes, mhz, date, elapsed, cidr, status, monitor-status, tick, leaf, bin, remove,
```

#### Replace with — name `percent` in the format list

```vala
		 *   recent-last-connected, tick-registered, tick-connected, number, percent,
		 *   bytes, mhz, date, elapsed, cidr, status, monitor-status, tick, leaf, bin, remove,
```

### ✔️ Phase 3 — Tasks Connected

#### `controller/resources/columns/task_targets.csv` — tick width

**Why:** Connected is a tick. 36 matches the S/W and OS circles. It is not a core column.

**Where:** The Connected row.

**Depends on:** none.

#### Remove

```text
Connected,agent-id-connected,ON,84,tick-connected,ON
```

#### Replace with — 36px

```text
Connected,agent-id-connected,ON,36,tick-connected,ON
```

### ✔️ Phase 4 — Core lists

The first `os-status` in `system_info.csv` is the OS circle. The later column titled OS status is an extra.

#### `controller/tab/Asset/SystemInfo.vala` — Machines

**Why:** S/W, OS, and Computer name stay. Logged in users is the extra a phone still fits.

**Where:** `SystemInfo()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("system_info", "cpu-brand");
```

#### Replace with — Machines core columns

```vala
			base("system_info", "cpu-brand");
			this.core_columns = { "pkgs-status", "os-status", "computer-name" };
```

#### `controller/tab/Asset/Machine/Programs.vala` — machine Windows packages

**Why:** Name and Version stay.

**Where:** `Programs()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("programs_machine", "name");
```

#### Replace with — machine Windows core columns

```vala
			base("programs_machine", "name");
			this.core_columns = { "name", "version" };
```

#### `controller/tab/Asset/Machine/DebPackages.vala` — machine Debian packages

**Why:** Name and Version stay.

**Where:** `DebPackages()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("deb_packages_machine", "name");
```

#### Replace with — machine Debian core columns

```vala
			base("deb_packages_machine", "name");
			this.core_columns = { "name", "version" };
```

#### `controller/tab/Asset/Machine/RpmPackages.vala` — machine RPM packages

**Why:** Name and Version stay.

**Where:** `RpmPackages()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("rpm_packages_machine", "name");
```

#### Replace with — machine RPM core columns

```vala
			base("rpm_packages_machine", "name");
			this.core_columns = { "name", "version" };
```

#### `controller/tab/Asset/Machine/InterfaceAddresses.vala` — IP addresses

**Why:** Interface and Address stay.

**Where:** `InterfaceAddresses()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("interface_addresses_machine", "address");
```

#### Replace with — IP address core columns

```vala
			base("interface_addresses_machine", "address");
			this.core_columns = { "interface", "address" };
```

#### `controller/tab/Asset/Machine/Storage.vala` — mounts

**Why:** Mount, Total, and Free stay.

**Where:** `Storage()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("mounts_machine", "path");
```

#### Replace with — mount core columns

```vala
			base("mounts_machine", "path");
			this.core_columns = { "path", "display-total-bytes", "display-free-bytes" };
```

#### `controller/tab/Asset/DebPackages.vala` — Software page Debian

**Why:** Name, Max version, and Remove stay.

**Where:** `DebPackages()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("deb_packages", "name");
```

#### Replace with — fleet Debian core columns

```vala
			base("deb_packages", "name");
			this.core_columns = { "name", "max-version", "remove" };
```

#### `controller/tab/Asset/Programs.vala` — Software page Windows

**Why:** Name, Publisher, and Uninstall stay.

**Where:** `Programs()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("programs", "name");
```

#### Replace with — fleet Windows core columns

```vala
			base("programs", "name");
			this.core_columns = { "name", "publisher", "uninstall-count" };
```

#### `controller/tab/Asset/RpmPackages.vala` — Software page RPM

**Why:** Name and Max version stay. Remove is waiting on the decision above.

**Where:** `RpmPackages()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("rpm_packages", "name");
```

#### Replace with — fleet RPM core columns

```vala
			base("rpm_packages", "name");
			this.core_columns = { "name", "max-version" };
```

#### `controller/tab/Tasks.vala` — Tasks

**Why:** Machine, Task, and State stay. State stays text.

**Where:** `Tasks()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("task_targets", "display-task");
```

#### Replace with — task core columns

```vala
			base("task_targets", "display-task");
			this.core_columns = { "agent-id-hostname", "display-task", "display-state" };
```

#### `controller/tab/Register/Current.vala` — Agents

**Why:** Hostname, Kind, Connected, and Remove stay. File order puts Connected before Remove.

**Where:** `Current()`, immediately after `base(...)`.

**Depends on:** Phase 1.

#### Remove

```vala
			base("agent", "display-name");
```

#### Replace with — agent core columns

```vala
			base("agent", "display-name");
			this.core_columns = { "display-name", "display-kind", "connected", "remove" };
```

### LLM

- ℹ️ The phone Machines example is the cores plus Logged in users. Widths: 36 + 36 + 120 + 150 = 342. The next column, Hostname, is 160, so it needs 502 before it fits. Hardware vendor is 130 and needs 472 once Logged in users is in.
- ℹ️ Connected on Tasks is not a core column. It is only a width change, from 84 to 36, so a tick stops taking a text column.
- ℹ️ Monitoring was skipped because it was not on the phone. Scripts and the other grids get no core list in this pass.
- ℹ️ The user asked for this report only. Proposed fix now has the hunks.
- ℹ️ `fit_columns` reads `grid.parent` width. That parent is the scrolled window from `column_grid`. The column view's own width tracks the columns, so it is the wrong measure.
- ℹ️ Only `size_allocate` is inside `#if ANDROID`. It fits once, on the first positive width. `fitted`, `fit_columns`, and the column menu stay in the shared code. Desktop leaves `fitted` unread.
- ℹ️ Core names are a `Gee.HashMap`. `unset` both tests the name and drops it, so the second `os-status` column is an ordinary extra.
- ℹ️ `tests/programs-grid-offtest-lib/tab/Base.vala` is a separate copy. These hunks do not change it. That test sets no core list.
- ✔️ Applied. `ninja -C build controller/argusrm-controller` succeeded. RPM core columns are Name and Max version. The Software page has no Remove column to keep.
