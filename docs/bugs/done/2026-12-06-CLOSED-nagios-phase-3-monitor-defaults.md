# Edit global monitor defaults in the desktop controller

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 **Active Problems** opens first and stays empty.
- 🔷 **Monitors** shows one row per check name, with the machine count and any saved defaults.
  - 🔷 The row's edit icon opens **Edit Monitor** for global defaults.
  - 🔷 Double-click or touch and hold an editable row to open the same editor.
  - 🔷 Search by check name or description. Keep the data columns sortable.
  - 🔷 Put an **All | Enabled | Disabled** filter to the right of search.
  - 🔷 Show **Description** and **Available** instead of the list of machine names.
  - 🔷 Add an **Enabled** count when per-machine settings can be edited.
  - 🔷 Start new monitors disabled. Timing fields accept digits only.
  - 🔷 Use an Adwaita-style sidebar in **Edit Monitor**: **Settings** and **Assets** on the left, the selected page on the right.
    - 🔷 **Assets** shows one **Use Default** checkbox per machine.
    - 🔷 Tick it to follow the global setting. Untick it to disable the check on that machine.
    - 🔷 Build **Assets** as a standard Monitoring tab named `EditAssets` for now. Give it a store and a machine-name search.
    - 🔷 Put **Enable All** and **Disable All** to the right of the search field.
    - 🔷 Add an **Edit** column for enabled machines. Defer the per-machine settings editor.
    - 🔷 Use `enabled = -1` for an explicit per-machine disable, even when the check is enabled globally.
  - 🔷 Use the existing press-and-hold button for **Cancel** when there are unsaved changes.
    - 🔷 A short click shows a toast. Press and hold to discard the changes.
- 🔷 Use `Issues` and `Services` in both monitoring namespaces.
- 🔷 Leave the per-machine timing editor until after Phase 5. Skip machine groups and a separate server list.
- 🔷 Do not migrate the old monitoring table.

### Success scenario

- Two machines offering `check_disk` produce one row with **Available** set to `2`, even before defaults are saved.
- Open an unconfigured monitor. **Enabled** is off until turned on explicitly.
- Untick **Enabled** on a saved monitor. The timing fields hide and **Save** and **Cancel** stay at normal button height.
- Enable the check in **Settings**, click **Disable All** in **Assets**, then tick **Use Default** on one machine. After saving, only that machine is enabled.
- Save a timeout, reopen the editor, and change it again. The same row updates without changing the audit list or other checks.

### Current behavior

- Before Phase 3, Monitoring opened an empty page. Agents already reported check names.

### Codebase observed behavior

- [`controller/Window.vala`](../../../controller/Window.vala) opens the Monitoring page.
- [`shared/SQT/namespace.vala`](../../../shared/SQT/namespace.vala) creates `monitor_check` and `monitor_service` at startup.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✅ 1. Create the settings table

- In [`shared/SQT/namespace.vala`](../../../shared/SQT/namespace.vala), create `monitor_service` when the server opens its database.

##### Add — after `MonitorCheck.init_db(db);` in `init_db()`

```vala
		MonitorService.init_db(db);
```

#### ✅ 2. Return one monitor summary per check name

- `MonitorSummary` runs two queries on the server:
  1. Group live `monitor_check` rows by name. Count available and enabled machines.
  2. Read live global defaults from `monitor_service` (`check_id = 0`, `agent_group_id = 0`).
- Overlay the defaults by check name. Keep checks with no saved defaults.
  - The SQV row carries the saved **Description** for the grid and search.
  - Only **Assets** loads machine names.
- Send the combined rows to `Store.Monitoring.Services`.

#### ✅ 3. Save defaults for one check name

- **Edit Monitor** applies its fields to a `MonitorService` object and sends it directly. The store only loads the grid.
- Apply editable properties to the global row matched by check name, using the shared SQL layer.
  - Always save the timing values from the dialog, even if the fields are hidden.
- Validate the settings. Reply `ok` after saving or return an error for the editor.

#### ✅ 4. Build the Monitoring page and stores

- `Tab.Monitoring.Page` switches between the two tabs. Keep controls on the page.
  - `Tab.Monitoring.Issues` is **Active Problems**. `Store.Monitoring.Issues` stays empty and makes no calls.
  - `Tab.Monitoring.Services` is the **Monitors** tab. `Store.Monitoring.Services` loads and holds the SQV rows.
    - Search filters the loaded rows by check name or description.
    - The status filter combines with search. **Enabled** shows checks enabled on at least one machine. **Disabled** shows checks enabled on none.
    - **Check**, **Description**, and **Available** use the standard column sorters.
    - **Available** counts machines that offer the check. This column is implemented.
    - **Enabled** counts machines after applying global defaults and per-machine overrides.

#### ✅ 5. Edit Monitor dialog

- Click the edit icon, double-click the row, or touch and hold it to open **Edit Monitor** for that check name.
  - `monitor_services.csv` uses the shared `edit` format. The tab opens the dialog on `action_confirmed`.
  - The shared grid enables row activation for `edit` columns only. `edit-preview` and `install` do not enable it.
- The name is read-only. Save applies the global defaults and machine changes. Cancel leaves saved settings unchanged.
- **Description** edits `service_description` and is always visible.
- Tick **Enabled** to show the timing fields. Unticking hides them without clearing their values.
- Timing fields block letters and other non-digit input, including pasted text.
- Leave day and time out of the Phase 3 dialog.
- Start with saved values or the built-in [`MonitorService`](../../../shared/SQT/MonitorService.vala) defaults.
- Refresh the row after saving. On error, keep the dialog open with the entered values.

##### Cancel with unsaved changes

- If nothing has changed, **Cancel** closes the dialog on a click.
- If **Settings** or **Assets** has unsaved changes, use the existing [`HoldButton`](../../../controller/widget/HoldButton.vala).
  - `short_click`: show “All changes will be lost. Press and hold to cancel.” Keep the dialog open.
  - `confirmed`: discard unsaved changes and close the dialog.
  - Keep the button row from expanding vertically when **Cancel** switches to the hold button.

##### Proposed sidebar layout

- Match the main window's split view, sidebar rows, and header styling.
- **Settings** opens first and edits the global defaults. This example shows **Enabled** ticked.
- **Assets** lists the machines that offer this check.
  - **Use Default** is checked unless the check is disabled on that machine.
    - Unticking it stages a disable. Ticking it stages removal of the machine's override row.
    - **Enable All** restores inheritance. It does not turn on a check that is off globally.
  - The **Edit** icon is shown only when the check is effectively enabled. It is inactive until the per-machine settings editor is implemented.
  - In this example, **Monitors** would show **Available: 2** and **Enabled: 1**.

```text
+--------------+------------------------------------------------------+
| Edit Monitor | Settings: check_disk                                 |
+--------------+------------------------------------------------------+
| > Settings   | Description   [ Disk space                         ] |
|   Assets     | Enabled       [x]                                    |
|              | Check every   [ 300 ] seconds                        |
|              | Timeout       [  10 ] seconds                        |
|              | Retry after   [  60 ] seconds                        |
|              | Max attempts  [   3 ]                                |
|              |                                                      |
|              |                                  [ Cancel ] [ Save ] |
+--------------+------------------------------------------------------+

+--------------+------------------------------------------------------+
| Edit Monitor | Assets: check_disk                                   |
+--------------+------------------------------------------------------+
|   Settings   | Search machines [   ] [ Enable All ] [ Disable All ] |
| > Assets     | Machine          | Use Default   | Edit              |
|              | ---------------- | ------------- | ----------------- |
|              | web-01           | [x]           | (edit icon)       |
|              | web-02           | [ ]           |                   |
|              |                                                      |
|              |                                  [ Cancel ] [ Save ] |
+--------------+------------------------------------------------------+
```

##### Assets tab and search

- `Tab.Monitoring.EditAssets` is a standard controller tab inside **Edit Monitor**. Its visible label is **Assets**.
  - Use the standard grid and CSV column definitions for **Machine**, **Use Default**, and **Edit**.
  - `Store.Monitoring.EditAssets` holds the machine rows for the check being edited.
  - `Filters.EditAssets` filters those rows by machine name. The search entry goes above the grid.
  - **Enable All** and **Disable All** act on all machines for this check, including rows hidden by search.
    - Apply the changes on **Save**. **Cancel** can discard them.

##### Load and save asset settings

- `MonitorSummary.assets` lists the machines for one check, with their saved override.
- `MonitorService.save` saves the defaults and any changed machine choices together.
  - Send an empty machine list when only the defaults have changed.
  - Send `-1` to save a disable and `0` to remove the override row. Inheritance has no machine service row.
  - The new table definition accepts `-1`. Existing tables are not migrated.
- `Store.Monitoring.EditAssets` loads rows with `load`, stages bulk changes with `set_all`, and supplies changed rows with `changes`.
  - Use the shared `MonitorAsset` row directly. Its `use_default` and `edit_visible` properties are for the dialog only.
  - `MonitorAsset.bin_write_prop` leaves those two properties out of the RPC payload.
- `monitor_edit_assets.csv` uses the shared `check` and `edit-preview` formats.
- `Tab.Monitoring.EditAssets` handles `toggle_changed` to stage the checkbox change.
- `EditMonitor.update_dirty` switches the Cancel button. `warn_discard` shows the toast, and `save` sends the edited settings.

### LLM

- ℹ️ Follow the shared row / server handler split in `shared/SQV/PackageMachine.vala` and `server/SQV/PackageMachine.vala`. No new table or SQL view for the summary.
- ℹ️ Use the existing controller access checks. Document new calls in `docs/rpc-commands.md`. Leave `MonitorCheck.sync` unchanged.
- ℹ️ The RPC `o` argument does not enforce the settings object's type. The save handler checks the type and validates timing limits.
- ℹ️ The dialog parses the timing fields. The controller's socket RPC already throws on server errors, so the dialog and store use that error path.
- ✔️ `monitoring-defaults-rpc` covers grouping, first save, update, disabled timing values, and controller-only access.
  - The test cases also cover machine disables, deleting overrides on restore, the Enabled count, and rejection of stale check IDs.
