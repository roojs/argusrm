# Narrow Monitoring layout and Edit Monitor Assets are wrong

**Status:** ⏳

### User decisions required

- 💩 Active Issues height: say whether Monitoring → Active Issues should also be 60/40 with the issues list on top. Assets → Machines is now named.

### User reported

- 🔷 Machine names in monitoring match Assets (**parent · jigsaw · container** for LXC guests).
- 🔷 Machine monitors split on phone is roughly 30/70 list vs detail.
- 🔷 Edit Monitors forces horizontal scroll because the Check column is too wide.
- 🔷 Focusing Monitors search shifts the whole app up and scrolls the header off screen.
- 🔷 Enable All and Disable All on Edit Monitor → Assets fire on single tap.
- 🔷 On narrow machine monitors: no **Status** column header; narrower status glyph; check name visible; ellipsize status output.
- 🔷 List vs detail split nearer **50/50** or **60/40**.
- 🔷 When `is_narrow`, Enable All / Disable All on Edit Monitor → Assets are long-press only.
- 🔷 With search toggled on, only content height shrinks when the keyboard opens; header and window chrome stay fixed.
- 🔷 Active Issues search is always on the bar. Opening the page can put the keyboard up.
- 🔷 The Active Issues grid still shows a **Status** header on the phone. That header is unreadable.
- 🔷 When one Active Issue is selected, the lower pane keeps a large blank area under the detail rows.
- 🔷 On mobile, **Update** sits on the top Active Issues bar.
- 🔷 In Edit Monitor, scrolling the Assets list moves the dialog instead of the list.
- 🔷 When `is_narrow`, Active Issues uses a search button and a second row, like Monitors already does. The keyboard opens only after that button is pressed.
- 🔷 When `is_narrow`, drop the **Status** header on the Active Issues grid. Selecting a row still shows the details.
- 🔷 The Active Issues lower pane height follows the detail rows, with a maximum at today’s size, so the list above gets more room.
- 🔷 When `is_narrow`, **Update** sits beside **Edit** on the Output / History bar. Only one issue updates at a time.
- 🔷 In Edit Monitor, a swipe scrolls the Assets list. It does not move the dialog.
- 🔷 Edit Monitor → Assets on mobile shows Status and Machine, and the enable tick box is missing.
- 🔷 Enable All and Disable All both show when nothing is selected. Those buttons should show or hide from how many rows are enabled or selected.
- 🔷 Edit Monitor → Resolutions has row selection on. Touch on the tick box is picking the row.
- 🔷 On machine Monitors, Edit is intermittent when the row is selected.
- 🔷 Edit Monitor → Assets shows the enable tick with Status and Machine.
- 🔷 Enable All and Disable All appear only when that action can apply.
- 🔷 A tap on a Resolutions tick toggles the tick. Row selection does not steal that tap.
- 🔷 A long press on machine Debian packages and a tap on machine Monitors Edit still work when a row is selected.
- 🔷 The Monitors list has horizontal scroll.
- 🔷 A long press does not work. Edit is only the edit button.
- 🔷 The Check column should be shrinking.
- 🔷 When `is_narrow`, the Check column shrinks so the Monitors list fits without horizontal scroll.
- 🔷 A long press on a Monitors row opens Edit Monitor, matching the edit button.
- 🔷 Active Issues has a search box on the header field. On Android it should have a search button.
- 🔷 The machine filter pull-down is not wide enough to show the server name and the container name.
- 🔷 The search button should sit to the left of that filter.
- 🔷 On Monitors the search-button layout is otherwise right. The filter should be left-aligned with the search button and expand to fill the space.
- 🔷 Monitors has the same pull-down width problem.
- 🔷 This is all on `is_narrow`.
- 🔷 The height is still wrong. It should be 60/40 favouring the top.
- 🔷 This also applies to the machine Assets tab. It should be 60/40, not 30/70 or whatever it is now.
- 🔷 When `is_narrow`, Active Issues uses a search button, like Monitors. The search button sits to the left of the machine filter.
- 🔷 When `is_narrow`, the machine filter on Active Issues and on Monitors is left-aligned with the search button and expands to fill the remaining bar.
- 🔷 The machine filter pull-down is wide enough to show the server name and the container name.
- 🔷 On Assets → Machines, after a machine is selected, the machine list on top takes 60% of the height and the machine page under it takes 40%.
- 🔷 On the desktop, Monitoring machine cells show the container or hostname alone. There is no parent name and no jigsaw.
- 🔷 On mobile, an LXC guest is the parent, a dot, then the container.
- 🔷 Edit Monitor is too narrow.
- 🔷 Edit Monitor → Assets Status is black even when many of those machines are okay.
- 🔷 Edit Monitor → Assets machine names are not correct. That was already on this review.
- 🔷 Edit Monitor → Assets has no Resolve button when a resolution is flagged for that check type.
- 🔷 On the desktop, show the parent, then the jigsaw, then the container.
- 🔷 On mobile, keep the parent, a dot, then the container.
- 🔷 Make the Edit Monitor dialog about twenty percent wider.
- 🔷 Edit Monitor → Assets Status shows the live check colour, including green for OK.
- 🔷 Edit Monitor → Assets uses the same machine label as Monitoring.
- 🔷 Edit Monitor → Assets shows Resolve when a resolution is flagged for that check type.
- 🔷 Make Phase 3.1 its own bug.
- 🔷 Edit Monitor → Assets Status is the check colour. It is not related to the Argus version.
- 🔷 There is already a column machine name renderer.

### Success scenario

- On Assets → Machines, after a machine is selected, the machine list takes 60% of the height and the machine page under it takes 40%.
- When `is_narrow`, Active Issues search is behind a button to the left of the machine filter. The keyboard opens only after that button is pressed.
- When `is_narrow`, the machine filter on Active Issues and Monitors expands to fill the bar beside the search button. The pull-down shows the server name and the container name.
- When `is_narrow`, the Monitors list Check column shrinks so the list fits without horizontal scroll. A long press on a Monitors row opens Edit Monitor.
- When `is_narrow`, machine Monitors have no **Status** header, a narrower status glyph, a visible check name, and ellipsized status output.
- When `is_narrow`, Edit Monitor → Assets shows Status, Machine, and the enable tick. Enable All and Disable All follow the selection and, when `is_narrow`, fire on long press.
- A tap on a Resolutions tick toggles that tick. Machine Monitors Edit still opens when the row is selected.
- When `is_narrow`, Active Issues has no **Status** header. The detail pane follows the rows up to today’s cap. **Update** sits beside **Edit**.
- When `is_narrow`, header and window chrome stay fixed while the IME is open.
- Edit Monitor Assets scrolls inside the dialog.
- On a wide desktop window, Monitoring and Edit Monitor → Assets show an LXC guest as parent, jigsaw, then container. On `is_narrow`, that guest stays `parent · container`.
- Edit Monitor is about twenty percent wider than 720.
- Edit Monitor → Assets Status shows OK, Warning, Critical, and unchecked. Resolve is there when that check type has a resolution flagged.

### Current behavior

- What you said
  - The 23 December review said the machine monitors split on the phone is roughly 30/70, list vs detail. That note did not name the screen.
  - Active Issues has a search box on the header field. It should have a search button on Android.
  - The machine filter pull-down is not wide enough to show the server name and the container name.
  - The search button should be to the left of the filter.
  - Monitors already has the search-button layout, except the filter should be left-aligned with the search button and expand to fill the space.
  - The height should be 60/40 favouring the top. That also applies to the machine Assets tab.
  - Desktop only: on mobile the machine, a dot, then the container. On the desktop, the machine, the jigsaw, then the container.
  - Edit Monitor should be about twenty percent wider.
  - Assets Status is black even though a large number are okay.
  - The machine name on Assets is not correct, and that was already reported.
  - Assets wants a Resolve button if a resolve is flagged for that type.
  - Make Phase 3.1 its own bug.
- Observable outcome
  - Assets → machine → Monitors is one list. It has no second pane under it.
  - Assets → Machines, after a machine is selected, keeps the machine list on top and the machine page under it.
  - On Android, that machine list stays at **160** px after a machine is selected. The machine page under it takes the rest.
  - On Android, Monitoring → Active Issues keeps the issues list at **160** px after an issue is selected. Output / History takes the rest.
  - [`/tmp/argus-review/emu-31-monitors.png`](/tmp/argus-review/emu-31-monitors.png): Check stays wide. Edit is cut to **E**.
  - A swipe shows the horizontal scrollbar and the edit icons.
  - A hold on the Check name does not open Edit Monitor. The edit icon does.
  - Desktop controller **0.1.159**, Active Issues Machine for `check_apache` reads **bee**. There is no jigsaw in that cell.
  - Edit Monitor → Assets for `check_apt`: Status dots are black. Machine cells read **bee** or **jp3**.
  - Active Issues behind that dialog shows yellow and green `check_apt` on **bee**, and **Resolve** on the issue bar.

### Codebase observed behavior

- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) always packs `Gtk.SearchEntry` on the toolbar. The machine drop is first, then search, then the status dots. There is no `is_narrow` search button.
- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) already hides search behind a button and a second row when `is_narrow`. It puts the search toggle first, then a hexpand spacer, then `MachineDrop`, then the All / Enabled / Disabled group. The spacer pushes the filter to the right.
- [`controller/widget/MachineDrop.vala`](../../controller/widget/MachineDrop.vala) builds a `Gtk.DropDown` with no `hexpand`. An LXC row shows host, jigsaw, then container name. The closed list uses the same factory as the button.
- [`controller/resources/columns/monitor_issues.narrow.csv`](../../controller/resources/columns/monitor_issues.narrow.csv) still has a **Status** column.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) on Android sets the Active Issues list `height_request` to **160** once one issue is selected. Output / History takes the rest.
- [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) on Android sets the Machines list `height_request` to **160** once one machine is selected. The machine page under that list, including the Monitors tab, takes the rest of the height.
- [`controller/tab/Asset/Machine/Monitors.vala`](../../controller/tab/Asset/Machine/Monitors.vala) is the Monitors tab inside a selected machine. It is one grid. It has no list-over-detail split.
- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) sets no `core_columns`. [`controller/resources/columns/monitor_services.csv`](../../controller/resources/columns/monitor_services.csv) Check width is 220. There is no `monitor_services.narrow.csv`. [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `fit_columns` returns when `core_columns` is empty.
- Services replaces the Check and Enabled factories. Those setup handlers do not call `item.child.set_data("argus-grid-row", item)`. The Defaults factory does. Base `pick` walks that data. A hold on Check does not find the row. A hold on Defaults opens Edit Monitor. The edit icon still opens it.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) sets no `core_columns`. [`controller/resources/columns/monitor_edit_assets.csv`](../../controller/resources/columns/monitor_edit_assets.csv) columns are Status, Machine, Use Default (`check`), Edit.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) and [`controller/tab/Asset/Machine/Monitors.vala`](../../controller/tab/Asset/Machine/Monitors.vala) both have **Enable All** and **Disable All**. Those buttons fire on a single tap.
- [`controller/tab/Monitoring/EditResolutions.vala`](../../controller/tab/Monitoring/EditResolutions.vala) uses `column_grid` with the default `Gtk.SingleSelection`. Offer and Auto are `check` columns.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) long-press activate skips a `Gtk.CheckButton` child. Resolutions has no `edit` column, so that hold path is off. A tap still selects the row.
- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) builds the dialog at `content_width: 864`.
- [`controller/store/Monitoring/EditAssets.vala`](../../controller/store/Monitoring/EditAssets.vala) sets `display_status` from `current_state` after `MonitorSummary.assets`.
- [`shared/SQV/MonitorAsset.vala`](../../shared/SQV/MonitorAsset.vala) defaults `current_state` to `-1`. `bin_write_prop` omits `current-state` and the factual `view_*` fields when `peer.compare("0.1.158", 3) < 0`.
- [`server/SQV/MonitorSummary.vala`](../../server/SQV/MonitorSummary.vala) `assets` joins `monitor_state` and sets `peer.version` from `Agent.user(request).version` on a TLS connection.
- [`controller/tab/column_renderer/MonitorStatus.vala`](../../controller/tab/column_renderer/MonitorStatus.vala) paints an Assets row with `asset_class()`. OK is green, Warning is yellow, Critical is red, and Unknown or unchecked is black.
- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) `view_machine` for an LXC guest is `view_host · view_name`. The same getter is on [`shared/SQV/MonitorAsset.vala`](../../shared/SQV/MonitorAsset.vala).
- [`controller/tab/column_renderer/MachineName.vala`](../../controller/tab/column_renderer/MachineName.vala) is the `machine-name` renderer. A narrow window shows `view_machine`. A wide window shows an LXC guest as parent, jigsaw, then container. [`controller/tab/column_renderer/ColumnRenderer.vala`](../../controller/tab/column_renderer/ColumnRenderer.vala) registers it.
- [`controller/resources/columns/monitor_issues.csv`](../../controller/resources/columns/monitor_issues.csv) Machine is `view-machine` with format `machine-name`. [`controller/resources/columns/monitor_issues.narrow.csv`](../../controller/resources/columns/monitor_issues.narrow.csv) stays `text`.
- [`controller/resources/columns/monitor_edit_assets.csv`](../../controller/resources/columns/monitor_edit_assets.csv) Machine is `view-machine` with format `machine-name`.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) shows **Resolve** when one issue is selected and `Script.resolutions` has an offered script. [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) has Enable All and Disable All. It has no Resolve control.

### Debugging

#### Current debug output

- `sgdb1` `/var/log/argusrm/server.log`, 2026-12-24, controller connect and Assets loads
  ```
  14:53:03.241418: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.159
  15:01:06.544722: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=160 method=MonitorSummary.assets conn=0x5613339b7a70
  15:19:07.696631: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=320 method=MonitorSummary.assets conn=0x5613339b7a70
  ```
  - That log has no `hello argus-controller` line. Agent hellos on the same log are `0.1.161`.
- `/tmp/argus-review/desktop-edit.png`: Assets Status dots for `check_apt` are black. Active Issues behind the dialog is yellow for the same check.
- `/tmp/argus-review/emu-31-monitors.png`: Monitors Check stays wide. Edit is cut to **E**.

#### Debug code added (remove when complete)

None.

### Proposed fix

**Wrong** / **Desired** for the open layout. Edit Monitor → Assets Status is that machine’s check colour. It is not an Argus version gate.

**Wrong**

- The 23 December review said the machine monitors split on the phone is roughly 30/70, list vs detail. That note did not name the screen.
- Assets → machine → Monitors is one list. There is no second pane on that tab.
- On Android, Assets → Machines keeps the machine list at **160** px after a machine is selected. The machine page under it, including Monitors, takes the rest.
- On Android, Monitoring → Active Issues keeps the issues list at **160** px after an issue is selected. Output / History takes the rest.
- When `is_narrow`, Active Issues still shows the search entry. The machine filter sits to the left of that entry.
- When `is_narrow`, Monitors already has the search button. A hexpand spacer then pushes the machine filter to the right of the bar.
- The machine filter pull-down on Active Issues and Monitors is too narrow to show an LXC parent name and container name.
- When `is_narrow`, machine monitors Status column header and glyph width waste space; status text layout is awkward.
- When `is_narrow`, Edit Monitors Check column forces horizontal scroll.
- When `is_narrow`, the Monitors list scrolls horizontally. The Check column stays wide. Edit sits off the right edge.
- A long press on a Monitors Check name does not open Edit Monitor. The edit icon does.
- When `is_narrow`, **Enable All** and **Disable All** on Edit Monitor → Assets fire on single tap. The machine Monitors tab has the same two buttons.
- When `is_narrow`, Edit Monitor → Assets shows Status and Machine. The enable tick (**Use Default**) is missing from the visible row.
- **Enable All** and **Disable All** both show when nothing is selected.
- Edit Monitor → Resolutions uses row selection. A tap on Offer or Auto selects the row.
- Machine Monitors **Edit** is intermittent when the row is selected.
- When `is_narrow`, [`controller/resources/columns/monitor_issues.narrow.csv`](../../controller/resources/columns/monitor_issues.narrow.csv) still shows a **Status** header.
- On Android, selecting one Active Issue still pins the list at **160** px, and the detail pane keeps unused space under the rows.
- When `is_narrow`, **Update** is still on the top Active Issues toolbar. The Output / History bar has **Edit** only.
- When `is_narrow`, focusing Monitors search after the Phase 6 toggle moves the whole app up and scrolls the header off screen.
- In Edit Monitor, scrolling the Assets list moves the dialog instead of the list.
- [`controller/tab/column_renderer/MachineName.vala`](../../controller/tab/column_renderer/MachineName.vala) already draws a wide LXC guest as parent, jigsaw, then container. Wide Active Issues and Edit Monitor → Assets already use that renderer.
- Edit Monitor is `content_width` 864.
- Edit Monitor → Assets Status dots stay black while Active Issues shows OK and Warning for the same check.
- Edit Monitor → Assets Machine cells use the same plain `view-machine` text.
- Edit Monitor → Assets has Enable All, Disable All, and Edit. It has no Resolve control.

**Desired**

- On Assets → Machines, after a machine is selected, the machine list on top takes 60% of the height. The machine page under it takes 40%.
- When `is_narrow`, Active Issues uses a search button to the left of the machine filter. The keyboard opens only after that button is pressed.
- When `is_narrow`, the machine filter on Active Issues and on Monitors sits immediately after the search button and expands to fill the remaining bar.
- The machine filter pull-down is wide enough to show the server name and the container name.
- When `is_narrow`, machine monitors have no **Status** header; narrower status glyph; check name visible; ellipsize status output.
- When `is_narrow`, Edit Monitors fits without horizontal scroll.
- When `is_narrow`, the Monitors list Check column shrinks so Available, Enabled, Defaults, and Edit fit without horizontal scroll.
- A long press on a Monitors row, including the Check name, opens Edit Monitor.
- When `is_narrow`, **Enable All** and **Disable All** on Edit Monitor → Assets, and on the machine Monitors tab, are long-press only.
- When `is_narrow`, Edit Monitor → Assets shows Status, Machine, and the enable tick, without horizontal scroll.
- **Enable All** and **Disable All** show only when that action can apply to the current rows.
- A tap on a Resolutions Offer or Auto tick toggles that tick. Row selection does not take the tap.
- Machine Monitors **Edit** opens when the row is selected.
- When `is_narrow`, drop the **Status** header on the Active Issues grid. Selecting a row still shows the details.
- The Active Issues lower pane height follows the detail rows, with a maximum at today’s size, so the list above gets more room.
- When `is_narrow`, **Update** sits beside **Edit** on the Output / History bar. Only one issue updates at a time.
- When `is_narrow`, header and window chrome stay fixed; only the content area gives height to the IME.
- In Edit Monitor, a swipe scrolls the Assets list. It does not move the dialog.
- On a wide desktop window, Monitoring and Edit Monitor → Assets show an LXC guest as parent, jigsaw, then container. A machine that is not a guest still shows its own name.
- When `is_narrow`, that guest stays `parent · container`.
- Edit Monitor is about twenty percent wider than 720.
- Edit Monitor → Assets Status is green for OK, yellow for Warning, red for Critical, and black for Unknown or unchecked.
- Edit Monitor → Assets shows Resolve when a resolution is flagged for that check type.

### Phase 1 — Edit Monitor Assets Status

- Why: the Status column is that machine’s check colour for the open check. Green is OK, yellow is Warning, red is Critical, and black is Unknown or unchecked.
- Where: [`controller/store/Monitoring/EditAssets.vala`](../../controller/store/Monitoring/EditAssets.vala), [`shared/SQV/MonitorAsset.vala`](../../shared/SQV/MonitorAsset.vala), [`server/SQV/MonitorSummary.vala`](../../server/SQV/MonitorSummary.vala), and [`controller/tab/column_renderer/MonitorStatus.vala`](../../controller/tab/column_renderer/MonitorStatus.vala).
- Depends on: none.

The Status dots stay black while Active Issues shows OK and Warning for the same check. The cause is still open. Do not treat this as an Argus version gate.

### ✔️ Phase 2 — `controller/dialog/EditMonitor.vala` width

- Why: 720 × 1.2 is 864.
- Where: the `Object` construct `content_width`.
- Depends on: none.

#### Remove

```vala
				content_width: 720,
```

#### Replace with

```vala
				content_width: 864,
```

### Phase 3 — Assets Resolve for the selected machine

- Why: Active Issues already runs an offered script from **Resolve**. Assets has the machines for one check and no such control.
- Where: `controller/tab/Monitoring/EditAssets.vala` constructor toolbar, after Disable All. Reuse the Issues menu, epoch, `Script.resolutions` lookup, and task submit. No new method.
- Depends on: none.

#### Add

On [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala), add the same `Gtk.MenuButton` labelled **Resolve**, hidden until one machine is selected and that check has offered scripts. Load machine offers for the selected `check_id`, then global offers for `check_id` 0. Choosing a script uses the Issues `Task` submit (`is_script`, `script_id`, `post_exec_check`) for that row's `agent_id`, then opens Tasks.

The Assets grid is a `Gtk.SingleSelection`. Read the selected `MonitorAsset` from `this.grid.model`. Hide **Resolve** when the selection is empty or the lookup returns no offered script.

[`shared/SQV/MonitorAsset.vala`](../../shared/SQV/MonitorAsset.vala) already carries `agent_id` and `check_id` for a controller at **0.1.158** or newer.

### ✔️ Phase 4 — desktop LXC machine label

- Why: Narrow Monitoring already has a compact `parent · container` string. A wide desktop cell has room for the parent name, the jigsaw, and the container name, matching MachineDrop.
- Where: the existing [`controller/tab/column_renderer/MachineName.vala`](../../controller/tab/column_renderer/MachineName.vala) renderer. Wide Active Issues and Edit Monitor → Assets already use format `machine-name`. Narrow keeps the dotted text.
- Depends on: none.

Do not add another machine-name renderer. The class, the register call, and the two wide CSV formats are already in the tree.

The remaining narrow layout items still need **Remove** / **Replace with** / **Add** fences before apply.

### LLM

- ℹ️ Split from Phase **3.1** of 2026-12-20-ISSUE-android-review-easy-wins.md on 2026-12-24. User asked to make that phase its own bug.
- ℹ️ Layout and columns mean `window.is_narrow` (under ~600 application pixels), not `#if ANDROID`. Phone is not a test target. Install and screenshot on `emulator-5554` only.
- ℹ️ Live desktop PID 654504 is `/usr/bin/argusrm-controller` **0.1.159**, connected to `139.162.44.215:817`.
- ℹ️ `sgdb1` SSH `alan@139.162.44.215` port 8022. Server package **0.1.161-1**. `/var/lib/argusrm` is not readable as `alan`. `sudo` needs a password. The stored controller `agent.version` was not read.
- ℹ️ Assets → Machines on this company already has parent rows and jigsaw guests, so `parent_id` is stored.
- 🚫 Do not treat Edit Monitor → Assets Status as an Argus version gate. The Status column is that machine’s check colour.
- 🚫 Do not paint Assets dots from Active Issues. The Assets list has its own query.
- 🚫 Do not treat an older server as the cause. This server is **0.1.161**.
- ℹ️ `content_width: 864` keeps `width_request: 360`, so a narrow window can still shrink.
- ℹ️ [`controller/tab/column_renderer/MachineName.vala`](../../controller/tab/column_renderer/MachineName.vala) is already registered. Wide Active Issues and Edit Monitor → Assets already use `machine-name`. Do not add another renderer.
- ℹ️ MachineDrop already uses the jigsaw on the machine filter, including on a narrow window.
- ℹ️ Design **6.1** in `docs/windows-registration.md` already asks desktop Current for parent, jigsaw, container. This review says mobile uses the dot.
- ℹ️ Package management, Software Machines, and Tasks still show the container or hostname alone.
- ℹ️ 2026-12-24 afternoon: the 30/70 note was already logged. Desired was **50/50 or 60/40**. User now says **60/40 favouring the top**.
- ℹ️ 2026-12-24: user said the 60/40 height also applies to the machine Assets tab, and that it should be 60/40 rather than 30/70 or whatever it is now. Speech-to-text wrote “sixty fourteen”; that is read as 60/40, matching the earlier “sixty forty favouring the top”.
- ⏳ Active Issues 60/40 is still unnamed.
- 💩 The 23 December “machine monitors split” may have meant Assets → Machines with the Monitors tab open in the lower pane. That is a guess until the user names the screen.
- ℹ️ 2026-12-24 emulator, `emulator-5554`, controller **0.1.159**: a 1.5 s hold on `check_load` Check did not open Edit Monitor. The edit icon did. A hold on Defaults **5m** opened Edit Monitor.
- ℹ️ Build dir `build/` previously stopped on `Error writing to deps log: Permission denied.` Do not retry that verify until the user fixes the directory.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/rpc-commands.md`
- ℹ️ `docs/rpc-upgrades.md`
- ℹ️ `docs/windows-registration.md` **6.1**
- ⏳ Edit Monitor → Assets Status is still black while Active Issues shows OK and Warning for the same check. The cause is still open.
- ⏳ Narrow layout items still need proposal fences before apply.
