# Show active issues in the Monitoring tab

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 Phase 4.6 should show reported active issues on Monitoring's first tab.
- 🔷 Below the grid, use the standard tab layout with two blank tabs: **Output** and **History**.
- 🔷 Show how long the check has been bad. Put the one-line Nagios message on the right and hide Last Report by default.
- 🔷 Show a coloured circle in each Status cell, with the status name in a tooltip.
- 🔷 Show the description in preference to the check name. Search the check, description, machine name, and status output.
- 🔷 Use three coloured circle toggles beside search: black for All, yellow for Warning, and red for Critical.
- 🔷 Show check status on individual machines later, when their Monitors tab is added under Assets.
- 🔷 Show status on the main Monitors settings tab later. How to show it there is undecided.
- 🔷 Show a check in Active Issues on its first failed result. The retry threshold is for notification alerts, not for whether the check appears in the list.
- 🔷 Keep the three-failure threshold for urgent alerts, like the existing Nagios phone app. The Argus dashboard should show the problem before it becomes urgent.

### Success scenario

- **Monitoring → Active Issues** lists the affected machines and checks.
- **Output** and **History** are selectable below the grid. Both stay blank even when an issue is selected.
- A check appears once for each affected machine as soon as its latest result is non-OK. It no longer appears after the next reported OK.
- The displayed severity and severity filters follow the latest result, even if the confirmed notification state is different.
- Duration keeps counting when an issue changes from Warning to Critical.
- A check that is disabled or removed no longer appears as an active issue.
- Search and severity filtering work together. An empty filtered list means no matching issues.

### Current behavior

- The installed agent reported results after restarting, but Active Issues was gated on the retry threshold.

### Codebase observed behavior

- [`Page.vala`](../../controller/tab/Monitoring/Page.vala) opens **Active Issues** before **Monitors**.
- [`Tab.Monitoring.Issues`](../../controller/tab/Monitoring/Issues.vala) refreshes through [`Store.Monitoring.Issues`](../../controller/store/Monitoring/Issues.vala) when shown and every 30 seconds while visible.
- [`MonitorCheck.issues`](../rpc-commands.md#monitorcheckissues) lists issue rows with the machine name and check details filled in.
- [`MonitorCheck.report`](../../server/SQT/MonitorCheck.vala) stores the start of the active issue separately from the time of the last severity change.
- [`Monitoring.Client`](../../agent/Monitoring/Client.vala) puts everything after the first `|` in performance data. This can leave later lines of Nagios output out of the reported message.

### Debugging

#### Current debug output

- The RPC regression against the previous code expects one row after the first Warning:
  ```text
  G_LOG_LEVEL_CRITICAL : GLib-GObject : ../../../gobject/gvalue.c:104: cannot initialize GValue with type '(null)', this type has no GTypeValueTable implementation
  ERROR:../../server/tests/monitoring-issues.vala:126:argus_server_main: assertion failed: (rows.size == 1)
  ```

#### Debug code added (remove when complete)

None.

### Proposed fix

- Label the first Monitoring tab **Active Issues** and populate it with a read-only list of current issues from the server.
  - Use `current_state > 0` without changing the agent retry count or `hard_state` tracking.
  - Include only checks that are still configured to run. Do not turn a disconnected agent into an issue for this phase.
- Keep the start of the issue from its first observed failure. Do not reset it on confirmation or severity change. Clear it on a reported OK.
- Preserve stored issue start times. For older active rows without one, use the last observed status change, or the stored confirmed-change timestamp when no observed timestamp exists.
- Omit the list payload when nothing matches. This follows `MonitorSummary.list` and lets the controller clear the grid without trying to decode an empty object array.
- Use an `Adw.ViewSwitcher` above an `Adw.ViewStack` for the lower tabs, following [`Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala).
  - Use empty `Gtk.Box` pages for **Output** and **History**. Select **Output** by default.
  - Defer full output display, multiline parsing changes, and history loading.
- Leave **Assets → Machines** and the **Monitors** settings tab unchanged in this phase.

#### Active Issues layout

```text
+--------------------------------------------------------------------------+
| Monitoring                                                               |
| [ Active Issues ]   Monitors                                             |
| [ Search issues...                                ]   [ ●* | ● | ● ]     |
+------------+-------------+--------+----------+---------------------------+
|   Machine  | Check       | Status | Duration | Status Output             |
+------------+-------------+--------+----------+---------------------------+
| > web-01   | Disk space  |   ●    | 1h 12m   | DISK CRITICAL - /var 96%  |
|   db-02    | check_load  |   ●    | 18m      | LOAD WARNING - load 5.2   |
|   app-03   | check_http  |   ●    | 5m       | UNKNOWN - no response     |
+------------+-------------+--------+----------+---------------------------+
| [ Output ]   History                                                     |
|                                                                          |
|                                                                          |
|                                                                          |
+--------------------------------------------------------------------------+
```

- Grid columns: **Machine**, **Check**, **Status**, **Duration**, and **Status Output**. **Last Report** is available but hidden by default. When shown, it goes before **Status Output**.
- **Check** shows the configured description if present. Otherwise, show the check name.
- Search matches the check name, description, machine name, or full reported output.
- To the right of search, show three circle-only toggles: black **All**, yellow **Warning**, and red **Critical**.
  - The filter name appears in a tooltip. Only one toggle can be selected at a time.
  - **All** is selected by default (`*` in the mockup) and includes Unknown.
- **Status** always shows a circle, never a letter. Critical is red. Warning and Unknown use yellow, with the exact status in the tooltip.
- **Duration** shows how long the issue has been active, such as `1h 12m`.
- **Status Output** is the first line of the Nagios message.

#### Remove

From `MonitorCheck.report`, remove the notification-state gate for the issue timestamp.

```vala
			if (row.current_state != report.current_state) {
				row.last_state_change_ts = report.observed_ts;
			}
			if (report.hard_state == 0) {
				row.issue_since_ts = 0;
			}
			if (report.hard_state > 0 && row.issue_since_ts == 0) {
				row.issue_since_ts = report.observed_ts;
				if (row.hard_state > 0 && row.last_hard_change_ts > 0) {
					row.issue_since_ts = row.last_hard_change_ts;
				}
			}
```

#### Replace with

Record display duration before updating the state-change timestamp.

```vala
			if (report.current_state == 0) {
				row.issue_since_ts = 0;
			}
			if (report.current_state > 0 && row.issue_since_ts == 0) {
				row.issue_since_ts = row.current_state > 0 && row.view_issue_since_ts > 0 ?
					row.view_issue_since_ts : report.observed_ts;
			}
			if (row.current_state != report.current_state) {
				row.last_state_change_ts = report.observed_ts;
			}
```

### LLM

- ℹ️ See [Phase 4.6](../plans/8.0-nagios.md#phase-46--show-active-issues) and the [report RPC](../rpc-commands.md#monitorcheckreport).
- ℹ️ [`monitoring-issues-rpc`](../../server/tests/monitoring-issues.vala) covers access, the first failure, severity changes before confirmation, overrides, and recovery.
- ✔️ All three monitoring RPC tests passed. The issues test also passed with fatal GLib criticals enabled.
- ✔️ The server and desktop controller built. The installed processes were not changed.
