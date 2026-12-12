# Edit Monitor should edit one machine and offer resolution scripts
**Status:** ⏳

### User decisions required

- 💩 Approve **Phase 1** and **Phase 2** in **Proposed fix**. Phase 1 is the dialog. Phase 2 hooks the firing points.
- 💩 A machine that offers no scripts has no rows, which is the same as **Use global**. Say if an empty override needs its own marker.

### User reported

- 🔷 Edit Monitor has to do two things: edit a check globally, such as apt, and edit one specific machine.
- 🔷 Opened for one machine, such as server one, the first item in the left list is that machine's name.
- 🔷 The settings shown today move onto that machine page.
- 🔷 A tick, **Override global settings**, lets you edit those settings. Otherwise the details are ghosted.
- 🔷 The current Settings page becomes **Global settings**.
- 🔷 One window does both jobs by hiding and showing pages. Not a second window for the global settings.
- 🔷 The open choice is whether that machine dialog can also edit the global settings.
- 🔷 The Assets page does not appear when editing one machine.
- 🔷 Add a Resolutions page. A resolution can apply to one machine or to several, the same way settings can.
- 🔷 Resolutions is a grid of the scripts, with two tick columns: the script can be offered as a resolution, and it runs automatically as soon as there is a problem.
- 🔷 Sketch both layouts in ASCII before building either one.
- 🔷 The dialog title is Edit Monitor, a dash, then the check name, such as check_apt. Not the pretty name.
- 🔷 Opened for the check as a whole, the left list is Global settings, Assets, and Resolutions.
- 🔷 Opened for one machine, that same list stays, then a separator, then that machine's name, then Resolutions for that machine.
- 🔷 The machine name row is the settings for that machine.
- 🔷 That machine's Resolutions page defaults to using the global resolutions. Untick that to show the resolutions content.
- 🔷 Update the dialog design first. The resolutions grid is the next look.
- 🔷 Ghosted means read only. The settings stay on screen with sensitive off. You cannot edit them until **Override global settings** is ticked.
- 🔷 Opening Edit Monitor for a particular server should still include **Assets**.
- 🔷 **Use global** sits in the bar above the resolutions grid, not as a sentence on an empty page. The label is **Use global**.
- 🔷 That grid fills the page the way the Assets grid does.
- 🔷 The bar also has search, and on a wide dialog a dropdown for the application.
- 🔷 On a narrow screen, drop the dropdown and keep the search.
- 🔷 While **Use global** is ticked, search and the grid are hidden. The page is the bar and a placeholder that says it uses the global settings.
- 🔷 Untick **Use global** to show search and the grid.
- 🔷 **Use global** sits on the right of that bar.
- 🔷 Add a `monitor_resolution` table. It maps the check to a script, and stores whether that resolution is automatic.
- 🔷 Those columns exist only when the resolution is selected. An unselected script has no row.
- 🔷 Boolean columns are prefixed with `is_`.
- 🔷 Add the `monitor_resolution` table class, and a scripts RPC that lists scripts with the resolution columns.
- 🔷 Do the dialog UI first. Hooking in the firing points is the next phase.

### Success scenario

- The dialog title is `Edit Monitor - check_apt`, using the check name. The description is not in the title.
- The content header is the selected page name. It does not repeat the check name.
- Opened from the Monitors grid, the left list is **Global settings**, **Assets**, and **Resolutions**. There is no machine section and no separator.
- **Global settings** is today's Settings page, renamed. The fields are the description, enabled, interval, timeout, retry, and max attempts.
- **Assets** stays the machine list with **Use Default**.
- Opened from a machine's Monitors **Edit**, **Assets** stays in the list. The left list is **Global settings**, **Assets**, **Resolutions**, a separator, the machine name, and **Resolutions** again.
- The rows above the separator edit the shared check. The rows below it edit that machine.
- The machine name page shows the same setting fields, filled with the global values. Until **Override global settings** is ticked they are read only, with sensitive off. The tick makes them editable for that machine only. They are not hidden.
- Opening that dialog selects the machine name page.
- Both **Resolutions** pages use one bar. When the grid is shown it fills the page, as the Assets grid does.
- The upper page is the shared ticks. Its bar is search, plus an **Application** dropdown when the dialog is wide. That page has no **Use global** tick.
- The lower page is that machine. **Use global** is on the right of the bar and is ticked when the dialog opens.
- While that tick is on, search, the dropdown, and the grid are hidden. The space under the bar says **Uses global settings**.
- Clearing the tick shows search on the left, the dropdown when the dialog is wide, and the grid.
- A narrow dialog still omits the dropdown. Search is shown only after **Use global** is cleared.
- The grid rows are the script library. The tick columns are **Offer** and **Auto**. There is no Play column.
- **Offer** inserts a `monitor_resolution` row. **Auto** is the `is_automatic` column on that row. Clearing **Offer** removes the row, so `is_automatic` is not stored for a script that is not a resolution.
- A global row stores `check_name` and `check_id` 0. A machine row stores that machine's `monitor_check.id` in `check_id` and leaves `check_name` empty. **Use global** means the machine has no rows.
- Both widths use this list. Below 600sp it is the menu. Wider than that, each named row keeps an icon beside the label. The separator is not a row you can select.

### Current behavior

- What you said
  - The earlier sketches were the right shape.
  - The title should be Edit Monitor, a dash, and the check name, such as check_apt, not the pretty name.
  - A global open lists Global settings, Assets, and Resolutions.
  - A machine open keeps that list, then a separator, then the machine name, then Resolutions for that machine.
  - The machine Resolutions page starts on **Use the global resolutions**. Untick it to show the grid.
  - Update the dialog design now. The resolutions grid comes next.
  - Ghosted means read only. The fields stay visible with sensitive off until **Override global settings** is ticked.
  - A machine open keeps **Assets** in the list above the separator.
  - **Use global** is a short tick in the bar above the resolutions grid. The grid fills the page, like Assets.
  - The bar has search, and a wide dialog also has an application dropdown.
  - A narrow screen drops that dropdown and keeps the search.
  - While **Use global** is ticked, search and the grid stay hidden. A placeholder says the machine uses the global settings.
  - Untick it to show search and the grid. The tick is on the right of the bar.
  - Store a selected resolution as a row mapping the check to a script id, with an automatic flag. Do not store a row for a script that is not selected.
  - The flag column is `is_automatic`. Booleans use an `is_` prefix.
- Outcome
  - The table and `Script.resolutions` are in the tree. The dialog is unchanged.

### Codebase observed behavior

- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) opens [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) from the Monitors grid edit icon, passing the check summary.
- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) title is `Edit Monitor`. The content header is the page name when the dialog is wide, and `Edit Monitor - ` plus the page name when it is narrow. The left list is **Settings** and **Assets**. Below 600sp those names move into a menu and the rail shows one icon each. Wider than that, the same icons sit beside the names.
- Settings edits the description, the enabled tick, the interval, the timeout, the retry, and the max attempts. Save calls `MonitorService.save` with that global row and the Assets changes.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) lists machines for the check. **Use Default** follows the global row. Clearing it disables the check on that machine.
- [`controller/tab/Asset/Machine/Monitors.vala`](../../controller/tab/Asset/Machine/Monitors.vala) is the per-machine grid. Its **Edit** column is a live edit button. The page does not connect `action_confirmed`, so the button does not open a dialog. The class comment says Edit is shown and does not open a dialog.
- [`shared/SQT/MonitorService.vala`](../../shared/SQT/MonitorService.vala) stores global defaults on `check_name` with `check_id` 0. A machine row points at `monitor_check.id`, leaves `check_name` empty, and uses `enabled` -1 to disable that check. Following the defaults stores no machine row. The timing columns exist on that type, and a machine row is not used today to replace the interval, timeout, retry, or attempts.
- [`shared/SQT/Script.vala`](../../shared/SQT/Script.vala) stores each library file as `script.id`. [`shared/SQT/MonitorResolution.vala`](../../shared/SQT/MonitorResolution.vala) stores an offered script. `Script.resolutions` returns each live script with `resolution_is_selected` and `resolution_is_automatic`.
- [`controller/tab/Scripts.vala`](../../controller/tab/Scripts.vala) is the script library grid: Repository, Application, Script, Description, and Play. Play does not start a task. There is no resolution tick.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Two phases. The pictures in Phase 1 are the dialog. Phase 2 hooks the places that open it and the save that writes the new pages.
- [`shared/SQT/MonitorResolution.vala`](../../shared/SQT/MonitorResolution.vala) and `Script.resolutions` are already applied. They are not part of either phase.
- One `EditMonitor` dialog. A machine open adds a separator and two rows. It does not open a second window.

#### Phase 1 — Dialog

- Why: the pages and both layouts are agreed. The dialog still shows Settings and Assets only.
- Where: [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala). [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) keeps opening it from the Monitors grid.
- Depends on: `Script.resolutions`, already in the tree.
- The title is `Edit Monitor - ` plus the check name. The content header is the selected page name.
- A global open shows **Global settings**, **Assets**, and **Resolutions**. **Global settings** is selected. That page is today's Settings page, renamed.
- The separator, the machine name page, and the lower **Resolutions** page are built in the dialog. This phase does not open them. No caller passes a machine.
- With **Override global settings** off, the machine setting rows stay visible, show the global values, and are read only (`sensitive` off). The tick turns `sensitive` on. This phase does not write that override.
- Both **Resolutions** pages use the Assets bar and a grid that fills the page. The grid loads live scripts from `Script.resolutions`. **Offer** and **Auto** show `resolution_is_selected` and `resolution_is_automatic`.
- Save still writes only today's global settings and the Assets changes. The new ticks do not write in this phase.
- Below 600sp the list is the menu. Wider than that, each named row keeps an icon beside the label. The separator is not selectable.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) puts search and the enable buttons in one horizontal bar. The grid is the rest of the page. Both **Resolutions** pages use that shape.
- Script names in the pictures are examples, not files in the library. **Application** is the script `app` value, the same column as on the Scripts page.

#### Opened from the Monitors grid

- Left list: **Global settings**, **Assets**, **Resolutions**.
- **Global settings** is selected when the dialog opens.

```text
+------------------------------------------------------------------+
| Edit Monitor - check_apt                                         |
+------------------+-----------------------------------------------+
| Global settings  | Global settings                               |
| Assets           |                                               |
| Resolutions      | Description            [ APT updates        ] |
|                  | [x] Enabled                                   |
|                  | Check every            [ 5 ] [ Minutes    v] |
|                  | Timeout (seconds)      [ 10                ] |
|                  | Retry after (seconds)  [ 60                ] |
|                  | Max attempts           [ 3                 ] |
|                  |                                               |
|                  |                        [ Cancel ]  [ Save ]  |
+------------------+-----------------------------------------------+
```

#### Opened for one machine

- Left list: **Global settings**, **Assets**, **Resolutions**, a separator, the machine name, **Resolutions**.
- The machine name is the same string as the Assets **Machine** column. The picture uses server-1.
- The machine name page is selected when the dialog opens.
- **Global settings**, **Assets**, and the upper **Resolutions** are the shared check, same as the Monitors-grid dialog.
- The machine name page is that machine's settings.
- **Assets** stays above the separator on a machine open. It is the same machine list as the Monitors-grid dialog.
- The lower **Resolutions** page is that machine only.

```text
+------------------------------------------------------------------+
| Edit Monitor - check_apt                                         |
+------------------+-----------------------------------------------+
| Global settings  | server-1                                      |
| Assets           |                                               |
| Resolutions      | [ ] Override global settings                  |
| ---------------- |                                               |
| server-1         | Description            [ APT updates        ] |
| Resolutions      | [x] Enabled                read only          |
|                  | Check every            [ 5 ] [ Minutes    v] |
|                  | Timeout (seconds)      [ 10                ] |
|                  | Retry after (seconds)  [ 60                ] |
|                  | Max attempts           [ 3                 ] |
|                  |                                               |
|                  | Fields stay visible. Tick override to edit.   |
|                  |                        [ Cancel ]  [ Save ]  |
+------------------+-----------------------------------------------+
```

#### Resolutions

- When the grid is shown, it fills the space under the bar. **Cancel** and **Save** stay under that, as on the other pages.
- Rows are the script library. Columns are **Script**, **Application**, **Offer**, and **Auto**. There is no Play column.
- **Offer** means the script can be offered as a resolution. **Auto** means it runs as soon as the check reports a problem.
- The upper **Resolutions** page edits the shared ticks. Its bar is search and, when the dialog is wide, an **Application** dropdown. There is no **Use global** tick on that page.
- The lower page is the machine. **Use global** is the right-hand control in the bar. It is ticked when the dialog opens.
- Ticked: no search, no dropdown, and no grid. The space under the bar says **Uses global settings**.
- Cleared: search on the left, the dropdown when the dialog is wide, and the grid. The tick stays on the right.
- Below 600sp, and on the phone, the bar has no **Application** dropdown. Search appears only after the tick is cleared.
- The dropdown lists **All** and each script application. **All** is the initial choice. Search filters the rows already limited by that choice.

Wide, shared resolutions:

```text
+------------------------------------------------------------------+
| Edit Monitor - check_apt                                         |
+------------------+-----------------------------------------------+
| Global settings  | Resolutions                                   |
| Assets           |                                               |
| Resolutions      | [ Search            ]  [ All            v ]   |
|                  |-----------------------------------------------|
|                  | Script         Application   Offer    Auto    |
|                  | apt-upgrade    apt            [x]     [ ]     |
|                  | clear-cache    apt            [x]     [x]     |
|                  | disk-free      disk           [ ]     [ ]     |
|                  |                                               |
|                  |                        [ Cancel ]  [ Save ]  |
+------------------+-----------------------------------------------+
```

Wide, one machine, as opened. **Use global** is ticked:

```text
+------------------------------------------------------------------+
| Edit Monitor - check_apt                                         |
+------------------+-----------------------------------------------+
| Global settings  | Resolutions                                   |
| Assets           | server-1                                      |
| Resolutions      |                                               |
| ---------------- |                        [x] Use global         |
| server-1         |                                               |
| Resolutions      |              Uses global settings             |
|                  |                                               |
|                  |                                               |
|                  |                        [ Cancel ]  [ Save ]  |
+------------------+-----------------------------------------------+
```

Wide, one machine, after **Use global** is cleared:

```text
+------------------------------------------------------------------+
| Edit Monitor - check_apt                                         |
+------------------+-----------------------------------------------+
| Global settings  | Resolutions                                   |
| Assets           | server-1                                      |
| Resolutions      |                                               |
| ---------------- | [ Search ]  [ All       v ]  [ ] Use global   |
| server-1         |-----------------------------------------------|
| Resolutions      | Script         Application   Offer    Auto    |
|                  | apt-upgrade    apt            [x]     [ ]     |
|                  | clear-cache    apt            [x]     [x]     |
|                  | disk-free      disk           [ ]     [ ]     |
|                  |                                               |
|                  |                        [ Cancel ]  [ Save ]  |
+------------------+-----------------------------------------------+
```

Narrow, as opened. No search and no dropdown:

```text
+------------------------------------------+
| Edit Monitor - check_apt                 |
+------------------------------------------+
| Resolutions                              |
| server-1                                 |
|                                          |
|                      [x] Use global      |
|                                          |
|         Uses global settings             |
|                                          |
|                [ Cancel ]  [ Save ]      |
+------------------------------------------+
```

Narrow, after **Use global** is cleared. Search is on the left. The tick stays on the right:

```text
+------------------------------------------+
| Edit Monitor - check_apt                 |
+------------------------------------------+
| Resolutions                              |
| server-1                                 |
|                                          |
| [ Search           ]    [ ] Use global   |
|------------------------------------------|
| Script              Offer         Auto   |
| apt-upgrade          [x]          [ ]    |
| clear-cache          [x]          [x]    |
| disk-free            [ ]          [ ]    |
|                                          |
|                [ Cancel ]  [ Save ]      |
+------------------------------------------+
```

#### Phase 2 — Firing points

- Why: the machine **Edit** button does nothing, and Phase 1 does not write the new pages.
- Where: [`controller/tab/Asset/Machine/Monitors.vala`](../../controller/tab/Asset/Machine/Monitors.vala), Save in [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala), and a write call beside `Script.resolutions`.
- Depends on: Phase 1. The empty-override marker stays unanswered, so **Use global** cleared with no **Offer** ticks is still no rows.
- The machine Monitors **Edit** opens this same dialog for that machine. The machine name page is selected.
- Save writes that machine's settings override on the existing `monitor_service` machine row.
- Save writes `monitor_resolution` for the resolutions page being saved. **Use global** leaves that machine with no rows. **Offer** inserts or removes one row. **Auto** sets `is_automatic` on that row.
- A machine's rows replace the global set. They are not merged with it.

#### `monitor_resolution`

- One row is one script offered as a resolution for one check. A script that is not offered has no row, so it has no `is_automatic` value.
- The check key matches `monitor_service`. Global rows use `check_name` and `check_id` 0. Machine rows use `check_id` from `monitor_check` and an empty `check_name`.
- `script_id` is `script.id`. `is_automatic` is 1 when **Auto** is ticked and 0 when it is not.
- **Use global** on a machine stores no rows for that `check_id`. The machine then uses the `check_name` rows.
- Clearing **Offer** removes that row. Clearing **Use global** and then ticking **Offer** inserts machine rows. Those rows replace the global set for that machine. They are not merged with it.
- `added_dt`, `updated_dt`, and `deleted_dt` match the other monitor tables. A removed resolution is a deleted row, not `is_automatic` left behind.
- ✔️ [`shared/SQT/MonitorResolution.vala`](../../shared/SQT/MonitorResolution.vala) creates the table.
- ✔️ `Script.resolutions` `si` lists live scripts as `Argus.Script`. `resolution_is_selected` and `resolution_is_automatic` are the joined fields on that row. `check_id` 0 reads the global rows for `check_name`. A positive id reads that machine's rows.

```sql
CREATE TABLE monitor_resolution (
    id           INTEGER PRIMARY KEY AUTOINCREMENT,
    check_id     INT64 NOT NULL DEFAULT 0,
    check_name   TEXT NOT NULL DEFAULT '',
    script_id    INT64 NOT NULL CHECK (script_id > 0),
    is_automatic INTEGER NOT NULL DEFAULT 0 CHECK (is_automatic IN (0, 1)),
    added_dt     INTEGER NOT NULL DEFAULT 0,
    updated_dt   INTEGER NOT NULL DEFAULT 0,
    deleted_dt   INTEGER NOT NULL DEFAULT 0,
    CHECK ((check_id = 0 AND check_name <> '') OR (check_id > 0 AND check_name = ''))
);

CREATE UNIQUE INDEX monitor_resolution_default
    ON monitor_resolution(check_name, script_id)
    WHERE check_id = 0 AND deleted_dt = 0;
CREATE UNIQUE INDEX monitor_resolution_check
    ON monitor_resolution(check_id, script_id)
    WHERE check_id > 0 AND deleted_dt = 0;
```

### LLM

- ℹ️ `controller/dialog/EditMonitor.vala`
- ℹ️ `controller/tab/Monitoring/Services.vala`
- ℹ️ `controller/tab/Monitoring/EditAssets.vala`
- ℹ️ `controller/tab/Asset/Machine/Monitors.vala`
- ℹ️ `controller/tab/Scripts.vala`
- ℹ️ `controller/resources/columns/scripts.csv`
- ℹ️ `controller/resources/columns/monitor_machine.csv`
- ℹ️ `shared/SQT/MonitorService.vala`
- ℹ️ `shared/SQT/MonitorCheck.vala`
- ℹ️ `shared/SQT/Script.vala`
- ℹ️ `shared/SQT/namespace.vala`
- ℹ️ `docs/rpc-commands.md` `MonitorService.save`
- 🚫 A second dialog that only edits global settings.
- 🚫 Option A and Option B. The machine dialog keeps the global pages, then a separator, then the machine.
- 🚫 Hiding **Assets** on a machine open. It stays above the separator, with **Global settings** and the upper **Resolutions**.
- ℹ️ The first note that the machine name is the first row is replaced by this list. The machine name is the first row below the separator, and it is the page selected on open.
- ℹ️ A machine override of interval, timeout, retry, and attempts is not stored today. `enabled` -1 is only the disable. Storage waits with the later passes.
- ℹ️ The machine Monitors **Enabled** column still disables that check. The override tick is the timing and description, not that column.
- 🚫 Hiding the machine settings until **Override global settings** is ticked. They stay on screen, read only, `sensitive` off.
- 🚫 Leaving search and the grid up while **Use global** is ticked. They appear only after the tick is cleared.
- 🚫 **Use global** on the left of the bar. It is the right-hand control.
- 🚫 The label **Use the global resolutions**. The tick says **Use global**. The placeholder says **Uses global settings**.
- ℹ️ `apt-upgrade`, `clear-cache`, and `disk-free` in the pictures are stand-ins. The grid would list `bin/` scripts.
- ℹ️ `monitor_resolution` uses both `check_name` and `check_id` because `monitor_service` already does. The name is the global check. The id is one machine's `monitor_check` row.
- ℹ️ Phase 1 is the dialog only. The machine **Edit** button and the new writes wait for Phase 2.
- ℹ️ Running a resolution when a check fails is not in these two phases.
- ✔️ `shared/SQT/MonitorResolution.vala` and `Script.resolutions` are in the tree. The dialog is not.
- ℹ️ `docs/rpc-commands.md` `Script.resolutions`
