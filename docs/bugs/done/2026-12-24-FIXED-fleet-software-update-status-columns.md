# Fleet Debian and RPM software lists hide update status, install count, and version on a narrow window

**Status:** ✅

Layout below maps to **`is_narrow`**. Phone is not a test target.

### User decisions required

None.

### User reported

- 🔷 The narrow Debian software list shows only the package name.
- 🔷 Version on that list would help.
- 🔷 A status circle should sit on the left: red when an update is needed, blank when it is not.
- 🔷 The update mark that belongs on the far side of the desktop list should be the first column on desktop and on mobile, as a small status column.
- 🔷 Mobile can show status, name, and version.
- 🔷 Desktop can keep its other columns, reordered so that status is first.
- 🔷 This is the fleet Assets software list, not the per-machine list.
- 🔷 On the fleet list the left mark is whether any machine has an update waiting. The install count is the number of machines that have the package. That count is wide. Max version belongs on the list.
- 🔷 The CSV column is update status. Using since there infers a date and other facts.
- 🔷 The server returns that update status. An older server leaves the controller to calculate it.
- 🔷 The Debian package list on a single machine should show that same coloured update icon.
- 🔷 This update-status work has actually been done.

### Success scenario

- A narrow fleet Debian or RPM list shows a status circle, the package name, and max version.
- The status circle is red when the package can be updated, and blank otherwise.
- The fleet CSV names that column `update-status`.
- `DebPackages.list` and `RpmPackages.list` return `update_status` (`1` when an update is waiting, `0` otherwise).
- A controller talking to a server older than 0.1.159 sets `update_status` from `update_since`.
- A wide fleet Debian or RPM list starts with that same status column, then the columns it already shows.
- The Installed count stays on the wide list. The narrow list leaves it off.
- A machine Debian package list starts with that same status circle.
- A narrow machine Debian list shows the circle, the package name, and version.
- The machine **Update waiting** date column stays on the wide list.

### Current behavior

- What you said
  - Why has the Debian software list only got one column.
  - Version would be handy.
  - Status should be a colour or a circle: red when an update is needed, blank when it is not.
  - Move that mark to the first column on desktop and mobile, as a small status column.
  - Mobile: status, name, and version.
  - Desktop: keep the current columns, with that reorder.
  - This is fleet Assets, not the machine-specific list.
  - Left: any update waiting. Then the install count, which is not narrow. Then max version.
- Observable outcome
  - [`/tmp/argus-review/emu-101-v3-fleet.png`](/tmp/argus-review/emu-101-v3-fleet.png): narrow fleet Debian shows **Name**, `nginx`, and `openssl`.
  - [`/tmp/argus-review/emu-machine-deb-stock2.png`](/tmp/argus-review/emu-machine-deb-stock2.png): `npb-stock` Debian packages show **Name**, **Leaf**, and **Version**. `nginx` and `openssl` have no update circle.

### Codebase observed behavior

- [`controller/tab/Asset/DebPackages.vala`](../../../controller/tab/Asset/DebPackages.vala) sets `core_columns` to `{ "name", "max-version" }`. When `window.is_narrow`, that becomes `{ "name" }`.
- [`controller/tab/Asset/RpmPackages.vala`](../../../controller/tab/Asset/RpmPackages.vala) uses the same pair.
- [`controller/resources/columns/deb_packages.narrow.csv`](../../../controller/resources/columns/deb_packages.narrow.csv) and [`controller/resources/columns/rpm_packages.narrow.csv`](../../../controller/resources/columns/rpm_packages.narrow.csv) are Name only.
- [`controller/resources/columns/deb_packages.csv`](../../../controller/resources/columns/deb_packages.csv) starts with Name. It has Installed and the edit Status column. It has no `update_since` column.
- [`controller/resources/columns/deb_packages_machine.csv`](../../../controller/resources/columns/deb_packages_machine.csv) starts with Name. **Update waiting** is a date on `update-since`. There is no `update-status` column.
- [`controller/tab/Asset/Machine/DebPackages.vala`](../../../controller/tab/Asset/Machine/DebPackages.vala) sets `core_columns` to `{ "name", "version" }`. A narrow machine list can also fit Leaf.
- [`shared/OSQuery/DebPackages.vala`](../../../shared/OSQuery/DebPackages.vala) `update_since` is the earliest waiting update for that name. Zero means none. Fleet `list` fills it for any machine.
- [`controller/tab/column_renderer/Status.vala`](../../../controller/tab/column_renderer/Status.vala) draws the Assets circle. Flag `0` is red, `1` is green, `2` is orange. A unix `update_since` does not match those flags.
- [`docs/bugs/done/2026-12-22-CLOSED-software-fleet-categories-and-package-open.md`](2026-12-22-CLOSED-software-fleet-categories-and-package-open.md) set the narrow Debian and RPM lists to Name.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Edits are **Remove** / **Replace with** / **Add** from the tree.

Fleet Debian and RPM share the Name-only narrow list, so both lists take the same columns. The existing `status` format treats `0` as a red circle. `update_since` `0` means no update, so this uses a new format `update-status` on the existing Status renderer. No new method.

### Phase 1 — Status circle from `update_since`

**Why:** the fleet row already knows whether an update is waiting. The current circle format cannot read that value. The CSV column is `update-status`.

**Where:** [`controller/tab/column_renderer/Status.vala`](../../../controller/tab/column_renderer/Status.vala) `register` and `on_bind`.

**Depends on:** none.

#### Replace with — register

```vala
		public static void register()
		{
			ColumnRenderer.types.set("status", typeof(Status));
			ColumnRenderer.types.set("update-status", typeof(Status));
		}
```

#### Replace with — property name in `on_bind`

```vala
			var name = this.column.name;
			if (this.column.format == "update-status") {
				name = "update_since";
			}
```

#### Replace with — after the flag is read in `on_bind`

```vala
			var flag = value.get_int();
			var cell = (Gtk.Box) item.child;
			var dot = (Gtk.Box) cell.get_first_child();
			dot.remove_css_class("status-ok");
			dot.remove_css_class("status-warn");
			dot.remove_css_class("status-bad");
			if (this.column.format == "update-status") {
				dot.visible = flag > 0;
				if (flag > 0) {
					dot.add_css_class("status-bad");
				}
				cell.tooltip_text = null;
				return;
			}
			dot.visible = flag == 0 || flag == 1 || flag == 2;
```

Keep the existing `switch (flag)` after that block.

### Phase 2 — Fleet columns

**Why:** narrow `core_columns` and the narrow CSV keep Name only. The wide CSV has no update column, and Name is first.

**Where:** [`controller/resources/columns/deb_packages.csv`](../../../controller/resources/columns/deb_packages.csv), [`controller/resources/columns/deb_packages.narrow.csv`](../../../controller/resources/columns/deb_packages.narrow.csv), [`controller/resources/columns/rpm_packages.csv`](../../../controller/resources/columns/rpm_packages.csv), [`controller/resources/columns/rpm_packages.narrow.csv`](../../../controller/resources/columns/rpm_packages.narrow.csv), [`controller/tab/Asset/DebPackages.vala`](../../../controller/tab/Asset/DebPackages.vala), [`controller/tab/Asset/RpmPackages.vala`](../../../controller/tab/Asset/RpmPackages.vala).

**Depends on:** Phase 1.

#### Add — first data row of each wide CSV

```
,update-status,ON,36,update-status,off
```

Leave the other wide rows in their current order.

#### Replace with — `deb_packages.narrow.csv`

```
Column header | Database name [JSON] | Visible | Width | Format | Sort

,update-status,ON,36,update-status,off
Name,name,ON,180,text,ON
Max version,max-version,ON,140,maxver,ON
```

#### Replace with — `rpm_packages.narrow.csv`

```
Column header | Database name [JSON] | Visible | Width | Format | Sort

,update-status,ON,36,update-status,off
Name,name,ON,180,text,ON
Max version,max-version,ON,160,maxver,ON
```

#### Replace with — narrow `core_columns` in both fleet tabs

```vala
				this.core_columns = { "update-status", "name", "max-version" };
```

in place of `{ "name" }`.

### Phase 3 — Server `update_status`, controller fallback

**Why:** the fleet circle is whether the package can be updated. The list reply should carry that flag. An older server still sends only `update_since`.

**Where:** [`shared/OSQuery/DebPackages.vala`](../../../shared/OSQuery/DebPackages.vala), [`shared/OSQuery/RpmPackages.vala`](../../../shared/OSQuery/RpmPackages.vala), [`controller/store/DebPackages.vala`](../../../controller/store/DebPackages.vala), [`controller/store/RpmPackages.vala`](../../../controller/store/RpmPackages.vala), [`controller/Demo/Rows.vala`](../../../controller/Demo/Rows.vala), [`controller/tab/column_renderer/Status.vala`](../../../controller/tab/column_renderer/Status.vala), [`docs/rpc-commands.md`](../../../docs/rpc-commands.md), [`docs/rpc-upgrades.md`](../../../docs/rpc-upgrades.md).

**Depends on:** Phase 2.

#### Add — property after `update_since` on both package rows

```vala
		/**
		 * ''1'' when an update for this package is waiting. Zero otherwise.
		 *
		 * Filled by ''list'' from ''package_updates''. Not stored.
		 */
		public int update_status { get; set; default = 0; }
```

#### Add — select item beside each `update_since` fill when `since` is zero

```sql
						CASE
							WHEN COALESCE(package_updates.since, 0) > 0 THEN 1
							ELSE 0
						END AS update_status
```

Fleet Debian and RPM use `COALESCE(pkg_updates.update_since, 0)` in that `CASE`. Demo Debian uses `MAX(COALESCE(package_updates.since, 0))`.

#### Add — after the list reply is decoded, in both stores

```vala
				this.delete_me_when_no_server_older_than_0_1_159(listed);
```

#### Add — helper on both stores

```vala
		/*
		 * DELETE ME when no deployed server is older than 0.1.159.
		 *
		 * An older list omits ''update_status''.
		 * This sets that flag from ''update_since''.
		 *
		 * @param listed rows from the list reply
		 */
		private void delete_me_when_no_server_older_than_0_1_159(
			Gee.ArrayList<Argus.Shared.OSQuery.DebPackages> listed
		) {
			if (this.app.rpc.hello.compare("0.1.159", 3) >= 0) {
				return;
			}
			foreach (var row in listed) {
				row.update_status = 0;
				if (row.update_since > 0) {
					row.update_status = 1;
				}
			}
		}
```

RPM uses `RpmPackages` in that signature.

#### Replace with — Status `on_bind` property name

```vala
			var name = this.column.name;
```

Drop the remap from `update-status` to `update_since`. CSV `update-status` is the `update_status` property.

### Phase 4 — Machine Debian status circle

**Why:** opening a machine lists that host's Debian packages. Those rows already carry `update_status`. The list has no circle.

**Where:** [`controller/resources/columns/deb_packages_machine.csv`](../../../controller/resources/columns/deb_packages_machine.csv), [`controller/tab/Asset/Machine/DebPackages.vala`](../../../controller/tab/Asset/Machine/DebPackages.vala).

**Depends on:** Phase 3.

#### Add — first data row of `deb_packages_machine.csv`

```
,update-status,ON,36,update-status,off
```

Leave **Update waiting** as the date column.

#### Replace with — machine Debian `core_columns`

```vala
			this.core_columns = { "update-status", "name", "version" };
```

### LLM

- ℹ️ 2026-12-24: user asked why fleet Debian shows one column, then named the fleet columns. Per-machine lists stay out of this report.
- 🚫 Phone is not a test target. Verify on `emulator-5554` and a wide desktop window.
- ℹ️ Narrow Debian and RPM were Name only from [`done/2026-12-22-CLOSED-software-fleet-categories-and-package-open.md`](2026-12-22-CLOSED-software-fleet-categories-and-package-open.md).
- ℹ️ Fleet **Update pending** is a Filters tick. The wide CSV has no `update_since` column. The per-machine **Update waiting** column is a date.
- ℹ️ Installed count stays on the wide list. The user said that count is not narrow.
- ℹ️ RPM fleet has the same Name-only narrow list, so Phase 2 includes it.
- ℹ️ Empty CSV header is kept when the database name is set.
- ℹ️ `expand_column` stays `name`, so Name still takes the spare width.
- ✔️ 2026-12-24: Phases 1 and 2 applied. User asked to apply.
- ℹ️ 2026-12-24: user said the CSV must not use `update-since`. Fleet columns now name `update-status`. The renderer still reads `update_since` for that format.
- ✔️ 2026-12-24 emulator: narrow fleet Debian showed a red circle, Name, and Max version for `nginx` and `openssl`.
- ℹ️ 2026-12-24: user asked the server to return update status, and the controller to calculate it when the server is old.
- ✔️ 2026-12-24: Phase 3 applied. `list` fills `update_status`. A hello older than 0.1.159 sets it from `update_since`. The Status renderer reads the CSV name `update-status`.
- ✔️ 2026-12-24: user asked the old-server fill to be a helper titled for deletion after 0.1.159. Both stores use `delete_me_when_no_server_older_than_0_1_159`.
- ✔️ 2026-12-24 emulator: Demo Mode hello is 0.1.159, so the helper did not run. Narrow fleet Debian still showed a red circle for `nginx` and `openssl` from Demo `update_status`. [`/tmp/argus-review/emu-update-status-software.png`](/tmp/argus-review/emu-update-status-software.png).
- ℹ️ 2026-12-24: user asked for that circle on the Debian package list of one machine. RPM machine list was not named.
- ℹ️ [`/tmp/argus-review/emu-machine-deb-stock2.png`](/tmp/argus-review/emu-machine-deb-stock2.png): `npb-stock` packages showed Name, Leaf, and Version, with no circle.
- ✔️ 2026-12-24: Phase 4 applied. Machine Debian CSV starts with `update-status`. `core_columns` is `update-status`, `name`, `version`.
- ✔️ User asked for this report to move to `done/`.
