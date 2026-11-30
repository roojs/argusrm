# Distributables page — installer button, platform filter, and install dialog polish

**Status:** ⏳

### User decisions required

- 💩 Confirm column title on the main grid: **Current version** + **Installed versions** (min–max range), or only **Installed versions** with the latest upload version staying in **Version** as today.
- 💩 When installed min equals max on one machine, show a single version (e.g. `1.4.21`) with no range — same string in the grid and tooltip.
- 💩 **Existing** column in the install dialog: rename to **Installed version**, or keep **Existing** and only change the main-grid label.

### User reported

- 🔷 Add an **Install** control in the **left first column** of the Distributables grid; stop opening the install dialog via double-click (unreliable); a single click on Install opens it (long-press on touch can stay or move to the same button).
- 🔷 On the Distributables list, show **current** distributable version and **installed versions** across the fleet — a **min–max** range when they differ (e.g. `1.4.11` – `1.4.21`), wide enough for real spread.
- 🔷 Toolbar **platform filter**: three toggles — **Windows**, **RPM**, **Debian** — beside search; default **Windows** (same pattern as Assets → Software `Adw.ToggleGroup`).
- 🔷 Install dialog: **Existing** is not filling in today — fix or wire as already planned; when installed version **matches** the version being deployed, **light-grey** the row (still selectable for reinstall); mismatch stays normal emphasis.
- 🔷 Install dialog: **clicking a row** toggles the checkbox; no need to hit the tick box only.
- 🔷 **Start the task now**: close the dialog and **navigate to Tasks** (like other asset flows that toast “view them in the Tasks tab”, but actually switch page).

### Success scenario

- Operator opens **Distributables**, sees Windows products by default, reads fleet installed-version range per product, clicks **Install** on one row, picks machines (row click toggles selection), greys rows already on the target version, starts the task, lands on **Tasks** with the new run visible.

### Current behavior

- Grid
  - Columns from `controller/resources/columns/distributables.csv`: Name, Platform, Version, Size, Archive — no install column, no installed-range column.
  - `controller/tab/Distributables.vala` opens `Dialog.Distribute` on **double-click** or **long-press** only.
- Filter
  - `controller/filter/Distributables.vala` matches search text on name, platform, version only — no platform toggle.
- Install dialog
  - `controller/dialog/Distribute.vala`: checkbox column, Machine, Logged in users, **Existing**, **Version** (target version). No row-click toggle. No row styling for version match.
  - `Store.Distributable.submit` queues `Task.submit` but emits **no** success signal; dialog does not close; window does not switch to Tasks.
- Installed version data
  - Per-machine **Existing** comes from `DistributeMachine.machines` (`programs.version` for `distributable.name`). Main list has **no** fleet aggregate.

### Codebase observed behavior

- [`controller/tab/Distributables.vala`](../../controller/tab/Distributables.vala) — `Gtk.GestureClick` with `n_press < 2` return; hold gesture for touch.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) — column factories include **archive** hold button; new **install** format could mirror a normal `Gtk.Button` column, or the tab can append a column outside CSV (like custom dialogs).
- [`controller/tab/Asset/Software.vala`](../../controller/tab/Asset/Software.vala) — `Adw.ToggleGroup` for Debian / RPM / Windows sub-tabs; reuse for distributables toolbar.
- [`server/SQV/DistributeMachine.vala`](../../server/SQV/DistributeMachine.vala) — `existing` subquery on `programs` with exact `name` match.
- [`shared/SQT/Distributable.vala`](../../shared/SQT/Distributable.vala) — list row has `version` (latest upload) only; no `installed_min` / `installed_max` fields yet.

### Debugging

#### Current debug output

None yet for empty **Existing** on snappr-win test machines.

### Proposed fix

#### ✔️ Phase 1 — Distributables grid: Install column and drop double-click

- Why: explicit control; one click; no double-click race with selection or scroll.
- ✔️ `controller/resources/columns/distributables.csv` — first column `install` format.
- ✔️ `controller/tab/Base.vala` — `install` column renderer; click emits `action_confirmed`; bold row header uses {@link expand_column} when set.
- ✔️ `controller/tab/Distributables.vala` — connects `action_confirmed` to `Dialog.Distribute`; removed double-click and long-press.

#### Phase 2 — Platform filter (Windows / RPM / Debian)

- Add `platform` property on `Filters.Distributables` (`""` = all, or default **`windows`**).
- Toolbar: `Adw.ToggleGroup` with three `Adw.Toggle` names `windows`, `rpm`, `debian` (labels **Windows**, **RPM**, **Debian**); bind active toggle to `filter.platform`.
- `match()`: when `platform` set, require `row.platform.down() == filter.platform` (align stored values with upload paths — today uploads use `windows`; RPM/Debian when those installers exist).

#### Phase 3 — Main grid **Installed versions** column

- Extend shared `SQT.Distributable` with optional `installed_versions` string (not a DB column) filled by server on `Distributable.list`.
- Server aggregate per live row: over registered agents on `platform`, `MIN(programs.version)` and `MAX(programs.version)` where `programs.name = distributable.name` and live `programs` rows exist; format `min` when `min == max`, else `min + " – " + max`; empty when no installs.
- Keep **Version** column as latest uploaded **current** version (or rename header to **Current version** in CSV per user decision).
- CSV: add column **Installed versions** with adequate width (~200).

#### Phase 4 — Install dialog UX

- **Row click toggles `picked`**: `Gtk.GestureClick` on the column view (single press), `pick` row → flip `DistributeMachine.picked`; ignore presses on the checkbox column child (propagation) so checkbox still works.
- **Light grey when match**: in Existing/Version bind, if `row.existing != ""` and `row.existing == row.version` (or equals product.version), add css class e.g. `dim-label` on machine row widget (parent box if needed).
- **Existing empty**: reproduce on failing product; verify `distributable.name` equals `programs.name` for OLLMchat on snappr-win; fix data or query only if mismatch confirmed — no defensive blanking.
- **Start the task now**: on successful `Task.submit` reply in `Store.Distributable.submit`, emit `submitted` signal; in `Distribute`, connect: `close()`, `window.tabs` select **tasks** row (add `TabList.select_tasks()` mirroring `select_registration()`), optional toast.
- Reload Tasks store if needed so the new task appears immediately.

### LLM

- ℹ️ Related closed design: `docs/bugs/done/2026-11-17-CLOSED-windows-exe-distribution.md`, `docs/bugs/done/2026-11-14-FIXED-software-package-machines-grid.md`.
- ℹ️ End-to-end install failure on Windows is tracked separately: `docs/bugs/2026-11-30-ISSUE-windows-distributable-install-flow.md` (agent never downloads installer).
- ⏳ Phase 3 needs `docs/rpc-commands.md` note if list shape changes on the wire.
- 🚫 Do not put platform filter buttons in the window header bar (page toolbar only).