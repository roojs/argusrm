# Edit Monitor should edit one machine and offer resolution scripts
**Status:** ⏳

### User decisions required

- 💩 Phase 6 stays unbuilt. An empty machine override still has no marker.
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
- 🔷 Resolutions is its own phase, and it is the last one. It is not part of the dialog phase.
- 🔷 The standard dialog keeps the word **Settings**. **Global settings** is reserved for the dialog that has the machine page.
- 🔷 A wide dialog keeps **Edit Monitor** on the left column. The right header is the page name, with the check name underneath. A narrow dialog joins those three parts.
- 🔷 Split resolutions into two phases. Global resolutions first, then the machine resolutions.
- 🔷 Only one resolution can be automatic.
- 🔷 When a check already offers scripts, the resolutions filter starts on Selected and hides the others. The choices are Selected, All, and each application.
- 🔷 Phase 5 is the machine resolutions page.
- 🔷 Phase 6 runs that automatic script once when the check changes to a problem, and records the run on the monitor status.
- 🔷 That record is the task id on `monitor_state`. The same problem does not start another task.
- 🔷 Active Issues shows that task when one was run. The task may have failed, and the issue can still be an error. The lower view shows the task, the history, and the last resolution's logs.
- 🔷 Edit Monitor later gains **History** and **Graphs** pages. Graphs are not part of the first slice.

### Success scenario

- A wide dialog titles the left column **Edit Monitor**. The right header is the selected page name, with the check name underneath.
- A narrow dialog has no left column. The header is **Edit Monitor - ** plus the page name, with the check name underneath.
- Opened from the Monitors grid, the left list is **Settings**, **Assets**, and **Resolutions**. There is no machine section and no separator.
- **Settings** keeps that name on this open. The fields are the description, enabled, interval, timeout, retry, and max attempts.
- **Assets** stays the machine list with **Use Default**.
- Opened from a machine's Monitors **Edit**, that same page is labeled **Global settings**. **Assets** stays in the list. The left list is **Global settings**, **Assets**, **Resolutions**, a separator, the machine name, and **Resolutions** again.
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
- At most one **Auto** tick is on. Ticking **Auto** offers that script and clears **Auto** on the others. Clearing **Offer** clears **Auto**.
- When that script runs, `monitor_state` stores the task id. Active Issues can open that task, its history, and the last resolution's logs while the issue is still an error.
- Edit Monitor later adds **History** and **Graphs**. Those pages are not in the first slice of the automatic run.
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
  - The shared Resolutions page is in the dialog. Save writes `MonitorResolution.save`. One script can be automatic. The machine resolutions page and the automatic run are not built.

### Codebase observed behavior

- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) opens [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) from the Monitors grid edit icon, passing the check summary.
- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) title is `Edit Monitor`. The content header is the page name when the dialog is wide, and `Edit Monitor - ` plus the page name when it is narrow. The left list is **Settings**, **Assets**, and **Resolutions**. Below 600sp those names move into a menu and the rail shows one icon each. Wider than that, the same icons sit beside the names. A machine open keeps that **Resolutions** row above the separator. It does not add the machine resolutions row.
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

- Six phases. Phase 1 is the standard dialog and keeps the word **Settings**. Phase 2 adds the machine page and renames that shared page to **Global settings**. Phase 3 hooks the firing points. Phase 4 is the shared resolutions page. Phase 5 is the machine resolutions page. Phase 6 runs the one automatic script when the check fails.
- [`shared/SQT/MonitorResolution.vala`](../../shared/SQT/MonitorResolution.vala) and `Script.resolutions` are already applied. Phase 4 and Phase 5 use them.
- One `EditMonitor` dialog. A machine open adds a separator and the machine page. It does not open a second window.

#### ✔️ Phase 1 — Settings

- The **Settings** and **Assets** pages, the fields, Save, the narrow menu, and the wide icons are already in [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala).
- The titles already match the sketches. A wide dialog leaves **Edit Monitor** on the left column. The right header is the page name, with the check name underneath. A narrow dialog joins those into **Edit Monitor - ** plus the page name, with the check name underneath.
- There is no code in this phase.

#### Opened from the Monitors grid

- Left list: **Settings**, **Assets**.
- **Settings** is selected when the dialog opens.

```text
+------------------+-----------------------------------------------+
| Edit Monitor     | Settings                                      |
|                  | check_apt                                     |
+------------------+-----------------------------------------------+
| Settings         | Description            [ APT updates        ] |
| Assets           | [x] Enabled                                   |
|                  | Check every            [ 5 ] [ Minutes    v]  |
|                  | Timeout (seconds)      [ 10                ]  |
|                  | Retry after (seconds)  [ 60                ]  |
|                  | Max attempts           [ 3                 ]  |
|                  |                                               |
|                  |                        [ Cancel ]  [ Save ]   |
+------------------+-----------------------------------------------+
```

Narrow, Android. The list is the menu.

```text
+------------------------------------------+
| Edit Monitor - Settings                  |
| check_apt                                |
+------------------------------------------+
| Description       [ APT updates       ]  |
| [x] Enabled                              |
| Check every       [ 5 ] [ Minutes    v]  |
| Timeout (seconds) [ 10                ]  |
| Retry after (s)   [ 60                ]  |
| Max attempts      [ 3                 ]  |
|                                          |
|              [ Cancel ]  [ Save ]        |
+------------------------------------------+
```

#### ✔️ Phase 2 — Machine page

- The machine settings are [`controller/tab/Monitoring/EditMachine.vala`](../../controller/tab/Monitoring/EditMachine.vala). The shared fields are [`controller/tab/Monitoring/EditSettings.vala`](../../controller/tab/Monitoring/EditSettings.vala). The Monitors page keeps one Edit Monitor dialog. `open` loads the check. An empty machine name hides the machine page. A name shows it.
- That open renames **Settings** to **Global settings**, then **Assets**, a separator, and the machine name. The machine page is selected.
- The fields start with the global values. **Override global settings** off leaves them visible and read only (`sensitive` off). The tick turns `sensitive` on. Clearing it puts the global values back.
- Phase 2 left Save of the override, and the machine Monitors **Edit** button, for Phase 3.

#### Opened for one machine

- Left list: **Global settings**, **Assets**, a separator, the machine name.
- The machine name page is selected when the dialog opens.

```text
+------------------+-----------------------------------------------+
| Edit Monitor     | server-1                                      |
|                  | check_apt                                     |
+------------------+-----------------------------------------------+
| Global settings  | [ ] Override global settings                  |
| Assets           |                                               |
| ---------------- | Description            [ APT updates        ] |
| server-1         | [x] Enabled                read only          |
|                  | Check every            [ 5 ] [ Minutes    v]  |
|                  | Timeout (seconds)      [ 10                ]  |
|                  | Retry after (seconds)  [ 60                ]  |
|                  | Max attempts           [ 3                 ]  |
|                  |                                               |
|                  | Fields stay visible. Tick override to edit.   |
|                  |                        [ Cancel ]  [ Save ]   |
+------------------+-----------------------------------------------+
```

Narrow, Android. The list is the menu. The machine name page is showing.

```text
+------------------------------------------+
| Edit Monitor - server-1                  |
| check_apt                                |
+------------------------------------------+
| [ ] Override global settings             |
| Description       [ APT updates       ]  |
| [x] Enabled              read only       |
| Check every       [ 5 ] [ Minutes    v]  |
| Timeout (seconds) [ 10                ]  |
| Retry after (s)   [ 60                ]  |
| Max attempts      [ 3                 ]  |
|                                          |
| Fields stay visible. Tick to edit.       |
|              [ Cancel ]  [ Save ]        |
+------------------------------------------+
```

#### ✔️ Phase 3 — Firing points

- The machine Monitors **Edit** opens the same dialog for that machine. The machine name page is selected. The name is the Assets Machine column from `MonitorCheck.list`.
- Save still writes the global settings and Assets changes. It also calls `MonitorService.machine` for that `monitor_check.id`.
- **Override global settings** stores the description and timing on the machine `monitor_service` row and leaves `enabled` as it was. A new row is not a disable.
- Clearing the tick and saving clears that override. A disable row stays, with the column defaults.
- The agent schedule uses that description and timing when the row is not a plain disable. This phase does not add **Resolutions** and does not write `monitor_resolution`.

#### ✔️ Phase 4 — Global resolutions

- Why: the shared resolutions page is its own pass, after the settings dialog and its firing points.
- Where: [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala), and `MonitorResolution.save`.
- Depends on: Phase 3.
- A standard open adds **Resolutions** under **Assets** and still calls the first page **Settings**. A machine open adds that same **Resolutions** row under **Global settings**. It does not add the second **Resolutions** row yet.
- The page uses the Assets bar and a grid that fills the page. [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) is that shape.
- The bar is search and, when the dialog is wide, an **Application** dropdown. There is no **Use global** tick.
- The grid loads live scripts from `Script.resolutions` with `check_id` 0. **Offer** and **Auto** show `resolution_is_selected` and `resolution_is_automatic`.
- Save writes the global `monitor_resolution` rows for that `check_name` with `MonitorResolution.save`. **Offer** inserts or removes one row. **Auto** sets `is_automatic` on that row.
- At most one **Auto** tick stays on. Ticking it also ticks **Offer** and clears **Auto** on every other script. Clearing **Offer** clears **Auto**. The server rejects a second automatic row.
- Below 600sp the bar has no **Application** dropdown.
- The dropdown lists **Selected**, **All**, and each script application. When the check already offers a script, **Selected** is the initial choice and the other scripts are hidden. Otherwise **All** is the initial choice. Search filters the rows already limited by that choice.
- Script names in the pictures are examples, not files in the library. **Application** is the script `app` value, the same column as on the Scripts page.
- When the grid is shown, it fills the space under the bar. **Cancel** and **Save** stay under that, as on the other pages.
- Columns are **Script**, **Application**, **Offer**, and **Auto**. There is no Play column. On a narrow dialog the **Application** column is omitted.
- **Offer** means the script can be offered as a resolution. **Auto** means it runs as soon as the check reports a problem.
- At most one **Auto** tick is on. Ticking **Auto** offers that script and clears **Auto** on the others. Clearing **Offer** clears **Auto**.

Wide, shared resolutions:

```text
+------------------+-----------------------------------------------+
| Edit Monitor     | Resolutions                                   |
|                  | check_apt                                     |
+------------------+-----------------------------------------------+
| Settings         | [ Search            ]  [ All            v ]   |
| Assets           |-----------------------------------------------|
| Resolutions      | Script         Application   Offer    Auto    |
|                  | apt-upgrade    apt            [x]     [ ]     |
|                  | clear-cache    apt            [x]     [x]     |
|                  | disk-free      disk           [ ]     [ ]     |
|                  |                                               |
|                  |                        [ Cancel ]  [ Save ]   |
+------------------+-----------------------------------------------+
```

Narrow, Android. No application dropdown, and no Application column.

```text
+------------------------------------------+
| Edit Monitor - Resolutions               |
| check_apt                                |
+------------------------------------------+
| [ Search                               ] |
|------------------------------------------|
| Script              Offer         Auto   |
| apt-upgrade          [x]          [ ]    |
| clear-cache          [x]          [x]    |
| disk-free            [ ]          [ ]    |
|                                          |
|              [ Cancel ]  [ Save ]        |
+------------------------------------------+
```

#### ✔️ Phase 5 — Machine resolutions

- Why: the machine resolutions page is a later pass than the shared page. It has **Use global** and its own rows.
- Where: [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala), using the same write call as Phase 4. ✔️
- Depends on: Phase 4. The empty-override marker stays unanswered, so **Use global** cleared with no **Offer** ticks is still no rows.
- A machine open adds a second **Resolutions** row under the machine name. The row above the separator stays the shared page from Phase 4.
- **Use global** is the right-hand control in the bar. It is ticked on open when that machine has no resolution rows. Rows of its own start with the tick off.
- Ticked: no search, no filter, and no grid. The space under the bar says **Uses global settings**.
- Cleared: search on the left, the same filter as the shared page, and the grid. The tick stays on the right. Search and the filter appear only after the tick is cleared.
- The grid loads `Script.resolutions` for that machine's `monitor_check.id`.
- Save writes that machine's `monitor_resolution` rows with the same `MonitorResolution.save` call. **Use global** leaves the machine with no rows. Those rows replace the global set. They are not merged with it.

Wide, one machine, as opened. **Use global** is ticked:

```text
+------------------+-----------------------------------------------+
| Edit Monitor     | Resolutions                                   |
|                  | check_apt                                     |
+------------------+-----------------------------------------------+
| Global settings  |                        [x] Use global         |
| Assets           |                                               |
| Resolutions      |              Uses global settings             |
| ---------------- |                                               |
| server-1         |                                               |
| Resolutions      |                                               |
|                  |                        [ Cancel ]  [ Save ]   |
+------------------+-----------------------------------------------+
```

Wide, one machine, after **Use global** is cleared:

```text
+------------------+-----------------------------------------------+
| Edit Monitor     | Resolutions                                   |
|                  | check_apt                                     |
+------------------+-----------------------------------------------+
| Global settings  | [ Search ]  [ All       v ]  [ ] Use global   |
| Assets           |-----------------------------------------------|
| Resolutions      | Script         Application   Offer    Auto    |
| ---------------- | apt-upgrade    apt            [x]     [ ]     |
| server-1         | clear-cache    apt            [x]     [x]     |
| Resolutions      | disk-free      disk           [ ]     [ ]     |
|                  |                                               |
|                  |                        [ Cancel ]  [ Save ]   |
+------------------+-----------------------------------------------+
```

Narrow, Android, as opened. No search and no dropdown:

```text
+------------------------------------------+
| Edit Monitor - Resolutions               |
| check_apt                                |
+------------------------------------------+
|                      [x] Use global      |
|                                          |
|         Uses global settings             |
|                                          |
|                [ Cancel ]  [ Save ]      |
+------------------------------------------+
```

Narrow, Android, after **Use global** is cleared. Search is on the left. The tick stays on the right:

```text
+------------------------------------------+
| Edit Monitor - Resolutions               |
| check_apt                                |
+------------------------------------------+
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

#### Phase 6 — Run the automatic resolution

- Why: **Auto** does not run the script. This phase runs it when the check fails, then shows that attempt on the issue.
- Where: the monitor schedule, after a check changes to a problem, and the lower view of Active Issues. Not started.
- Depends on: Phase 4. A machine uses its own automatic script when Phase 5 has stored one, and the global script otherwise.
- One check has one automatic script. When the check changes to a problem, run that script once as a task.
- Store that task id on the `monitor_state` row. The same problem does not start another task. The id is how Active Issues finds the attempt.
- The task may fail. The issue stays an error. Active Issues still shows the task.
- The lower view of that issue shows the task, the check history, and the last resolution, including the task logs.
- Edit Monitor later gains **History** and **Graphs** pages. Those pages are not the first slice of this phase.

#### `monitor_resolution`

- One row is one script offered as a resolution for one check. A script that is not offered has no row, so it has no `is_automatic` value.
- The check key matches `monitor_service`. Global rows use `check_name` and `check_id` 0. Machine rows use `check_id` from `monitor_check` and an empty `check_name`.
- `script_id` is `script.id`. `is_automatic` is 1 when **Auto** is ticked and 0 when it is not. One live row for a check can have it set.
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
CREATE UNIQUE INDEX monitor_resolution_auto
    ON monitor_resolution(check_name)
    WHERE check_id = 0 AND is_automatic = 1 AND deleted_dt = 0;
CREATE UNIQUE INDEX monitor_resolution_auto_check
    ON monitor_resolution(check_id)
    WHERE check_id > 0 AND is_automatic = 1 AND deleted_dt = 0;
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
- ℹ️ A plain disable still uses `enabled` -1 and the column defaults. Phase 3 stores a description and timing override on that same row, and the schedule reads it.
- ℹ️ The machine Monitors **Enabled** column still disables that check. The override tick is the timing and description, not that column.
- 🚫 Hiding the machine settings until **Override global settings** is ticked. They stay on screen, read only, `sensitive` off.
- 🚫 Leaving search and the grid up while **Use global** is ticked. They appear only after the tick is cleared.
- 🚫 **Use global** on the left of the bar. It is the right-hand control.
- 🚫 The label **Use the global resolutions**. The tick says **Use global**. The placeholder says **Uses global settings**.
- ℹ️ `apt-upgrade`, `clear-cache`, and `disk-free` in the pictures are stand-ins. The grid would list `bin/` scripts.
- ℹ️ `monitor_resolution` uses both `check_name` and `check_id` because `monitor_service` already does. The name is the global check. The id is one machine's `monitor_check` row.
- ✔️ Phase 1 is the current dialog. No change.
- ✔️ Phase 2 keeps one dialog. `open` loads the check and shows the machine page when `machine_name` is set.
- ✔️ Phase 3 opens that dialog from the machine Monitors **Edit** button and writes the machine override with `MonitorService.machine`.
- ✔️ Phase 4 adds the shared Resolutions page and `MonitorResolution.save`. One script can be automatic.
- ✔️ Phase 5 adds the machine Resolutions page under the machine name. **Use global** clears that machine's rows through `MonitorResolution.save`. An empty override still has no marker.
- ℹ️ Phase 6 runs the automatic script once when the check changes to a problem and stores that task id on `monitor_state`. Active Issues shows the task, the history, and the last resolution's logs. Edit Monitor later adds **History** and **Graphs**. It is not built.
- ✔️ `shared/SQT/MonitorResolution.vala`, `Script.resolutions`, and `MonitorResolution.save` are in the tree.
- ℹ️ `docs/rpc-commands.md` `Script.resolutions` and `MonitorResolution.save`
