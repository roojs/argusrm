# The Android review's small layout mistakes

**Status:** ⏳

Continuation of [`done/2026-12-16-CLOSED-android-review-easy-wins.md`](done/2026-12-16-CLOSED-android-review-easy-wins.md). **Proposal fences and codebase notes for phases 1–16 live in that closed report** (and in linked spin-out reports). This file is the review checklist only.

In **Proposed fix**, each phase uses **Wrong** (what you see or what breaks today) and **Desired** (what should be true). **✔️** phases list **Desired** only — that work is already in the tree.

**Narrow vs Android build**

- You reviewed on the phone app, so **User reported** still says **Android**. For implementation, **layout and columns mean `window.is_narrow`** (under ~600 application pixels), same rule as [`2026-12-18-ISSUE-assets-software-windows-categories-and-status.md`](2026-12-18-ISSUE-assets-software-windows-categories-and-status.md) — not `#if ANDROID`.
- A narrow desktop window should get the same layout as a phone; a wide Android tablet should keep wide layout (except where a phase is tagged **Android build**).
- **Android build** (`#if ANDROID`) only when the fix is genuinely mobile-only: drawer defaults, Play Store About link, missing Android icon theme, mobile IME/chrome, Take Control on the controller APK.

### User decisions required

- 💩 Active Issues height: say whether Monitoring → Active Issues should also be 60/40 with the issues list on top. Assets → Machines is now named.

### User reported

Light split so wrong vs intent is obvious. Wording is still your review notes, not agent analysis.

**Still open from the closed report**

**Wrong**

- 🔷 Container expanders show the text **LXC web** instead of jigsaw + **web**.
- 🔷 The scripts page shows a broken icon when the library is empty.
- 🔷 While the link is down, **Could not list machines** modals keep stacking even though the dashboard already shows Offline / Reconnecting.
- 🔷 On narrow layout while Offline / Reconnecting, the dashboard still shows the main tile buttons and the place links below **Switch company**.

**Desired**

- 🔷 Container expanders show jigsaw and **web** (no **LXC web** text).
- 🔷 Machine names in monitoring match Assets (**parent · jigsaw · container** for LXC guests).
- 🔷 Offline / Reconnecting on the dashboard is enough; no repeated list-error modals for the same outage.
- 🔷 On narrow layout while Offline / Reconnecting, hide everything below **Switch company** (tile grid and place links); keep **Switch company** and the reconnect control.

**2026-12-23 — Phone review (homepage through monitoring)** — wording says Android; layout and columns below map to **`is_narrow`** in **Proposed fix**. Opening a software row is a double-click or a long press at every width.

**Wrong**

- 🔷 On the phone homepage, Critical Issues and Warnings tiles are too tall and push the rest of the dashboard down (three rows of tiles).
- 🔷 Assets → Machines still has a status filter on the phone layout.
- 🔷 The LXC jigsaw icon is missing in the machine list on the phone layout.
- 🔷 The narrow machine list is computer name, S/W, and OS status circles only; the OS circle spans the whole cell and does not help.
- 🔷 Debian OS version text is still wrong (may already be logged elsewhere).
- 🔷 Machine detail does not show the orange OS status circle beside a label when the list does (Windows example).
- 🔷 Take Control’s icon is broken on the Android controller build.
- 🔷 Selected software category buttons are white text on white (e.g. WeChat → Bad).
- 🔷 Enable All and Disable All on Edit Monitor → Assets fire on single tap.
- 🔷 Microsoft + Status on software shows no machines when you expect installs listed.
- 🔷 Machine monitors split on phone is roughly 30/70 list vs detail.
- 🔷 Edit Monitors forces horizontal scroll because the Check column is too wide.
- 🔷 Focusing Monitors search shifts the whole app up and scrolls the header off screen.

**Desired**

- 🔷 Squash Critical Issues and Warnings into two half-height boxes in the same combined square as today; dashboard is **two** tile rows; other dashboard tiles unchanged for now.
- 🔷 Remove the Machines status filter on narrow layout.
- 🔷 Add a text column for OS name and version on narrow layout (e.g. Debian 12, Windows 11).
- 🔷 On the Android build, hide **Groups**; show **Users** only for now.
- 🔷 Windows fleet software on narrow layout: flag and application name only, like Machines; no row edit icon.
- 🔷 Double-click or long-press opens a software row.
- 🔷 That open shows **Details** (full fields, like machine detail) then **Machines** (where installed).
- 🔷 On narrow machine monitors: no **Status** column header; narrower status glyph; check name visible; ellipsize status output.
- 🔷 List vs detail split nearer **50/50** or **60/40**.
- 🔷 When `is_narrow`, Enable All / Disable All on Edit Monitor → Assets are long-press only.
- 🔷 With search toggled on, only content height shrinks when the keyboard opens; header and window chrome stay fixed.

**2026-12-17 — Monitoring review (restored 2026-12-23)** — these notes were written into the working copy and never carried into this checklist.

**Wrong**

- 🔷 Active Issues search is always on the bar. Opening the page can put the keyboard up.
- 🔷 The Active Issues grid still shows a **Status** header on the phone. That header is unreadable.
- 🔷 When one Active Issue is selected, the lower pane keeps a large blank area under the detail rows.
- 🔷 On mobile, **Update** sits on the top Active Issues bar.
- 🔷 In Edit Monitor, scrolling the Assets list moves the dialog instead of the list.

**Desired**

- 🔷 When `is_narrow`, Active Issues uses a search button and a second row, like Monitors already does. The keyboard opens only after that button is pressed.
- 🔷 When `is_narrow`, drop the **Status** header on the Active Issues grid. Selecting a row still shows the details.
- 🔷 The Active Issues lower pane height follows the detail rows, with a maximum at today’s size, so the list above gets more room.
- 🔷 When `is_narrow`, **Update** sits beside **Edit** on the Output / History bar. Only one issue updates at a time.
- 🔷 In Edit Monitor, a swipe scrolls the Assets list. It does not move the dialog.

**2026-12-24 — Phone review (dashboard through monitors)** — wording says Android; layout below maps to **`is_narrow`**. Crash diagnosis is in **Debugging**.

**Wrong**

- 🔷 Dashboard Assets and Updates tiles have grown to about twice the square height.
- 🔷 Critical Issues and Warnings are square. They were asked to be horizontal rectangles stacked in one square.
- 🔷 Debian per-machine packages, expanding a machine, and Debian Assets crashed the controller.
- 🔷 After selecting a machine and opening the Debian tab, a long press on a package waits a long time before the popup appears.
- 🔷 The Machines tab of that popup lists no machines. This may be an old server.
- 🔷 The bar that holds search and Remove under Details and Machines has a large white gap above the machine list, and borders on the left and right.
- 🔷 On the demo company, select a machine, open Windows, long-press a Windows program: nothing happens.
- 🔷 On the test machine, Upgrade says the server is not new enough.
- 🔷 Holding trash on an apt package opens a popup titled with Search packages, No packages, and Start the task now. A machine and a package are already chosen, so that should go straight to the task.
- 🔷 Edit Monitor → Assets on mobile shows Status and Machine, and the enable tick box is missing.
- 🔷 Enable All and Disable All both show when nothing is selected. Those buttons should show or hide from how many rows are enabled or selected.
- 🔷 Edit Monitor → Resolutions has row selection on. Touch on the tick box is picking the row.
- 🔷 Long press on a machine’s Debian packages may be eaten because the row is selectable.
- 🔷 On machine Monitors, Edit is intermittent when the row is selected.

**Desired**

- 🔷 When `is_narrow`, Assets and Updates stay one square. Critical and Warnings are two half-height horizontal bars in that same square.
- 🔷 Debian fleet and per-machine software stay open. Expanding a machine does not kill the controller.
- 🔷 A long press on a Debian package opens the popup without that long wait.
- 🔷 The Machines tab lists the machines that have the package, including against the server this phone is using when that call can still be answered.
- 🔷 The Machines bar sits against the list, with no white gap and no side borders.
- 🔷 On a machine’s Windows list, a long press opens the same package popup.
- 🔷 Holding trash on an apt package that already has a machine and a package starts the remove task. The empty Search packages sheet does not appear.
- 🔷 Edit Monitor → Assets shows the enable tick with Status and Machine.
- 🔷 Enable All and Disable All appear only when that action can apply.
- 🔷 A tap on a Resolutions tick toggles the tick. Row selection does not steal that tap.
- 🔷 A long press on machine Debian packages and a tap on machine Monitors Edit still work when a row is selected.

**2026-12-24 — Emulator dashboard after Phase 17** — layout maps to **`is_narrow`**. Phone is not a test target.

**Wrong**

- 🔷 Font sizes on the dashboard tiles look dramatically smaller.
- 🔷 The titles may stay small. The count numbers have to stay the same size.
- 🔷 The first row is not aligned. Updates sits lower than Assets because Assets also lists the platforms.

**Desired**

- 🔷 Titles on the half-height bars may stay small. Each count number stays the same size as the Assets and Updates numbers.
- 🔷 Fake line breaks under the Updates count match the Assets platform list, so the first-row titles and numbers line up.

**2026-12-24 — Emulator Monitors list** — layout maps to **`is_narrow`**. Phone is not a test target.

**Wrong**

- 🔷 The Monitors list has horizontal scroll.
- 🔷 A long press does not work. Edit is only the edit button.
- 🔷 The Check column should be shrinking.

**Desired**

- 🔷 When `is_narrow`, the Check column shrinks so the Monitors list fits without horizontal scroll.
- 🔷 A long press on a Monitors row opens Edit Monitor, matching the edit button.

**2026-12-24 — Narrow Active Issues and Monitors bars** — wording says Android; layout maps to **`is_narrow`**.

**Wrong**

- 🔷 Active Issues has a search box on the header field. On Android it should have a search button.
- 🔷 The machine filter pull-down is not wide enough to show the server name and the container name.
- 🔷 The search button should sit to the left of that filter.
- 🔷 On Monitors the search-button layout is otherwise right. The filter should be left-aligned with the search button and expand to fill the space.
- 🔷 Monitors has the same pull-down width problem.
- 🔷 This is all on `is_narrow`.
- 🔷 The height is still wrong. It should be 60/40 favouring the top.
- 🔷 This also applies to the machine Assets tab. It should be 60/40, not 30/70 or whatever it is now.

**Desired**

- 🔷 When `is_narrow`, Active Issues uses a search button, like Monitors. The search button sits to the left of the machine filter.
- 🔷 When `is_narrow`, the machine filter on Active Issues and on Monitors is left-aligned with the search button and expands to fill the remaining bar.
- 🔷 The machine filter pull-down is wide enough to show the server name and the container name.
- 🔷 On Assets → Machines, after a machine is selected, the machine list on top takes 60% of the height and the machine page under it takes 40%.

**2026-12-24 — Desktop Monitoring labels and Edit Monitor** — UI refinement on this same review. Desktop LXC labels are wide-window drawing, not `is_narrow`.

**Wrong**

- 🔷 On the desktop, Monitoring machine cells show the container or hostname alone. There is no parent name and no jigsaw.
- 🔷 On mobile, an LXC guest is the parent, a dot, then the container.
- 🔷 Edit Monitor is too narrow.
- 🔷 Edit Monitor → Assets Status is black even when many of those machines are okay.
- 🔷 Edit Monitor → Assets machine names are not correct. That was already on this review.
- 🔷 Edit Monitor → Assets has no Resolve button when a resolution is flagged for that check type.

**Desired**

- 🔷 On the desktop, show the parent, then the jigsaw, then the container.
- 🔷 On mobile, keep the parent, a dot, then the container.
- 🔷 Make the Edit Monitor dialog about twenty percent wider.
- 🔷 Edit Monitor → Assets Status shows the live check colour, including green for OK.
- 🔷 Edit Monitor → Assets uses the same machine label as Monitoring.
- 🔷 Edit Monitor → Assets shows Resolve when a resolution is flagged for that check type.

### Success scenario

Plain **desired** outcomes for **⏳** phases only. Applied phases: closed report **Success scenario**.

- Edit Monitor Assets shows the enable tick. Enable All and Disable All follow the selection. Resolutions ticks and machine Monitors Edit still take the tap.
- When `is_narrow` and the management link is down, dashboard hides tile grid and place links below **Switch company**; reconnect control remains.
- When `is_narrow`, Machines: no status filter; jigsaw for LXC; OS name/version column (`operating_system`); detail shows OS circle + label.
- **Android build:** Take Control icon draws.
- When `is_narrow`, fleet software: readable category selection; flag + name columns; Microsoft + Status lists expected machines.
- Double-click or long-press on a software row opens **Details** then **Machines**, at every width.
- When `is_narrow`, the machine Monitors columns match **Desired** above. Edit Monitors fits without horizontal scroll. Edit Monitor Assets Enable All / Disable All on long-press. Search + IME does not scroll chrome away.
- On Assets → Machines, after a machine is selected, the machine list takes 60% of the height and the machine page under it takes 40%.
- When `is_narrow`, the Monitors list Check column shrinks so the list fits without horizontal scroll. A long press on a Monitors row opens Edit Monitor.
- When `is_narrow`, Active Issues search is behind a button to the left of the machine filter; the Status header is gone; the detail pane follows content up to today’s cap; **Update** sits beside **Edit**.
- When `is_narrow`, the machine filter on Active Issues and Monitors expands to fill the bar beside the search button. The pull-down shows the server name and the container name.
- Edit Monitor Assets scrolls inside the dialog.
- On a wide desktop window, Monitoring and Edit Monitor → Assets show an LXC guest as parent, jigsaw, then container. On `is_narrow`, that guest stays `parent · container`.
- Edit Monitor is about twenty percent wider than today.
- Edit Monitor → Assets Status shows OK, Warning, Critical, and unchecked. Resolve is there when that check type has a resolution flagged.
- **Android build:** empty scripts page uses an icon that draws.

### Current behavior

Wrong-state summary for **⏳** work only. Session detail and closed baseline: [`done/2026-12-16-CLOSED-android-review-easy-wins.md`](done/2026-12-16-CLOSED-android-review-easy-wins.md) **Current behavior** / **Codebase observed behavior**.

- Machines, software, and monitoring issues match **User reported → Wrong** until fixed.
- Phase 2.2 monitoring labels: **Desired** for LXC-style names is in tree at **0.1.158**; narrow Machines list issues in Phase 2.3 are separate.
- Software fleet grids already open [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) on a double-click or a long press, at every width.
- That dialog shows **Details** then **Machines** at every width. Open starts on **Details**.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) always shows the search entry.
- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) already hides search behind a button and a second row when `is_narrow`. Active Issues does not.
- [`controller/resources/columns/monitor_issues.narrow.csv`](../../controller/resources/columns/monitor_issues.narrow.csv) still has a **Status** column.
- On Android, selecting one issue still sets the list `height_request` to **160**.
- When `is_narrow`, Active Issues **Update** is still on the top toolbar. The detail bar has **Edit** only.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) and [`controller/tab/Asset/Machine/Monitors.vala`](../../controller/tab/Asset/Machine/Monitors.vala) both have **Enable All** and **Disable All**. Those buttons fire on a single tap.
- 2026-12-24 phone review, controller **0.1.159**
  - What you said
    - Dashboard Assets and Updates are about twice the square height. Critical and Warnings are square.
    - Debian per-machine packages, machine expansion, and Debian Assets crashed the controller.
    - Long press on a machine Debian package lags. The Machines tab lists no machines.
    - The Machines search and Remove bar has a white gap and side borders.
    - Demo company, machine Windows list, long press on a program: no response.
    - Test machine Upgrade: server is not new enough.
    - Hold trash on an apt package: Search packages, No packages, Start the task now.
    - Edit Monitor Assets: Status and Machine, no enable tick. Enable All and Disable All both show.
    - Resolutions tick tap selects the row. Machine Debian long press and Monitors Edit feel eaten by selection.
  - Tool calls
    - `adb devices -l`
    - `adb logcat` crash buffer and pid `20858`
    - `adb exec-out screencap`
  - Observable outcome
    - Process `org.roojs.argusrm_controller` pid `20858` died at 08:23:37.
    - The app was open again as pid `21420` at 08:34.
  - 2026-12-24 emulator follow-up, after Phase 17 tile height
    - What you said
      - Font sizes look dramatically smaller. Titles may stay small. The number has to be the same size.
      - Align the first row. Fake line breaks at the bottom of Updates should match the Assets platform list.
    - Observable outcome
      - [`/tmp/argus-review/emu-dash2.png`](/tmp/argus-review/emu-dash2.png): Assets **3** and Updates **0** are larger than Critical **1** and Warnings **1**.
      - Assets title and **3** sit higher than Updates title and **0**. Assets also shows **1 Windows** and **2 Debian**.
  - 2026-12-24 emulator Monitors list
    - What you said
      - The Monitors list has horizontal scroll.
      - A long press does not work. Edit is only the edit button.
      - The Check column should be shrinking.
    - Observable outcome
      - [`/tmp/argus-review/emu-31-monitors.png`](/tmp/argus-review/emu-31-monitors.png): Check stays wide. Edit is cut to **E**.
      - A swipe shows the horizontal scrollbar and the edit icons.
      - A hold on the Check name does not open Edit Monitor. The edit icon does.
  - 2026-12-24 afternoon review, narrow Active Issues and Monitors
    - What you said
      - Active Issues has a search box on the header field. It should have a search button on Android.
      - The machine filter pull-down is not wide enough to show the server name and the container name.
      - The search button should be to the left of the filter.
      - Monitors already has the search-button layout, except the filter should be left-aligned with the search button and expand to fill the space.
      - Monitors has the same pull-down width problem.
      - This is all on `is_narrow`.
      - The height is still wrong. It should be 60/40 favouring the top.
      - This also applies to the machine Assets tab. It should be 60/40, not 30/70 or whatever it is now.
    - Observable outcome
      - The 23 December note said “Machine monitors split on phone is roughly 30/70 list vs detail.” That note did not name the screen.
      - Assets → machine → Monitors is one list. It has no second pane under it.
      - Assets → Machines, after a machine is selected, keeps the machine list on top and the machine page under it.
  - 2026-12-24 desktop review, Monitoring and Edit Monitor
    - What you said
      - Desktop only: on mobile the machine, a dot, then the container. On the desktop, the machine, the jigsaw, then the container.
      - This LXC label is part of this UI review.
      - Edit Monitor should be about twenty percent wider.
      - Assets Status is black even though a large number are okay.
      - The machine name on Assets is not correct, and that was already reported.
      - Assets wants a Resolve button if a resolve is flagged for that type.
      - These Edit Monitor Assets items are UI refinements on this same review.
    - Observable outcome
      - Desktop controller **0.1.159**, Active Issues Machine for `check_apache` reads **bee**. There is no jigsaw in that cell.
      - Edit Monitor → Assets for `check_apt`: Status dots are black. Machine cells read **bee** or **jp3**.
      - Active Issues behind that dialog shows yellow and green `check_apt` on **bee**, and **Resolve** on the issue bar.

### Codebase observed behavior

- [`controller/tab/Asset/DebPackages.vala`](../../controller/tab/Asset/DebPackages.vala) and [`controller/tab/Asset/Machine/DebPackages.vala`](../../controller/tab/Asset/Machine/DebPackages.vala) open [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) on double-click and long press.
- [`controller/tab/Asset/Machine/Programs.vala`](../../controller/tab/Asset/Machine/Programs.vala) builds a `Gtk.MultiSelection` grid and has no double-click or long-press open.
- [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) `machines_filter_bar` uses CSS class `machines-filter` plus start, end, top, and bottom margins. [`controller/resources/style.css`](../../controller/resources/style.css) `.machines-filter` paints a filled bar with padding.
- Debian Remove in that dialog calls `this.depends.open(this, this.package_name)`.
- [`controller/dialog/AptDepends.vala`](../../controller/dialog/AptDepends.vala) placeholder is **Search packages**. Empty body is **No packages**. **Start the task now** is created `sensitive = false` and is never enabled in that file.
- [`controller/store/PackageMachines.vala`](../../controller/store/PackageMachines.vala) calls `PackageMachine.machines` with `sss`.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) sets no `core_columns`. [`controller/resources/columns/monitor_edit_assets.csv`](../../controller/resources/columns/monitor_edit_assets.csv) columns are Status, Machine, Use Default (`check`), Edit.
- [`controller/tab/Monitoring/EditResolutions.vala`](../../controller/tab/Monitoring/EditResolutions.vala) uses `column_grid` with the default `Gtk.SingleSelection`. Offer and Auto are `check` columns.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) long-press activate skips a `Gtk.CheckButton` child. Resolutions has no `edit` column, so that hold path is off. A tap still selects the row.
- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) sets no `core_columns`. [`controller/resources/columns/monitor_services.csv`](../../controller/resources/columns/monitor_services.csv) Check width is 220. There is no `monitor_services.narrow.csv`. [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `fit_columns` returns when `core_columns` is empty.
- Services replaces the Check and Enabled factories. Those setup handlers do not call `item.child.set_data("argus-grid-row", item)`. The Defaults factory does. Base `pick` walks that data. A hold on Check does not find the row. A hold on Defaults opens Edit Monitor. The edit icon still opens it.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) always packs `Gtk.SearchEntry` on the toolbar. The machine drop is first, then search, then the status dots. There is no `is_narrow` search button.
- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) puts the search toggle first when `is_narrow`, then a hexpand spacer, then `MachineDrop`, then the All / Enabled / Disabled group. The spacer pushes the filter to the right.
- [`controller/widget/MachineDrop.vala`](../../controller/widget/MachineDrop.vala) builds a `Gtk.DropDown` with no `hexpand`. An LXC row shows host, jigsaw, then container name. The closed list uses the same factory as the button.
- [`controller/tab/Asset/Machine/Monitors.vala`](../../controller/tab/Asset/Machine/Monitors.vala) is the Monitors tab inside a selected machine. It is one grid. It has no list-over-detail split.
- [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) on Android sets the Machines list `height_request` to **160** once one machine is selected. The machine page under that list, including the Monitors tab, takes the rest of the height.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) on Android sets the Active Issues list `height_request` to **160** once one issue is selected. Output / History takes the rest.

### Debugging

#### Current debug output

- `adb logcat`, SM-S9380, 2026-12-24 08:23:37, pid `20858`
  ```
  Adwaita:ERROR:../subprojects/libadwaita/src/adw-dialog-host.c:221:dialog_closing_cb: assertion failed: (g_ptr_array_find (self->dialogs, dialog, &index))
  Bail out! Adwaita:ERROR:../subprojects/libadwaita/src/adw-dialog-host.c:221:dialog_closing_cb: assertion failed: (g_ptr_array_find (self->dialogs, dialog, &index))
  Fatal signal 6 (SIGABRT), code -1 (SI_QUEUE) in tid 20879 (GTK Thread), pid 20858 (usrm_controller)
  ```
  - Touch release is at 08:23:37.530. The assertion is 5 ms later.
  - Tombstone backtrace includes `adw_bottom_sheet_set_open`.
- Crash buffer, same pid
  ```
  Process org.roojs.argusrm_controller (pid 20858) has died: fg TOP
  ```

#### Debug code added (remove when complete)

None.

### Proposed fix

**Read ⏳ only** unless checking a regression. **Wrong** / **Desired** under each phase.

| Review | Phases |
| ------ | ------ |
| ✅ Dashboard | **17** |
| ✔️ Assets | **2.3**, **2.4** |
| Moved Assets | **10.1** |
| ⏳ Monitoring | **3.1** |
| ⏳ About / connection | **14** |
| ✅ About / connection | **15** |

---

### Group — Dashboard

#### ✔️ Phase 1 — Updates opens Software

**Desired**

- Updates tile opens Assets on the **software** stack page.
- Distributables tile still opens Distributables.

- ℹ️ Closed report — Phase 1.

#### ✅ Phase 17 — Narrow dashboard tiles (reopened 2026-12-24)

**Desired**

- When `is_narrow`, Assets and Updates stay one square.
- When `is_narrow`, Critical and Warnings are two half-height horizontal bars in the footprint of one full tile; dashboard uses two tile rows.
- When `is_narrow`, Critical and Warnings titles may stay small. Their count numbers stay `.dashboard-count` size, same as Assets and Updates.
- When `is_narrow`, Updates has fake lines under the count matching the Assets platform list, so the first-row titles and numbers line up.
- Wide layout (`!is_narrow`) keeps today’s full dashboard whether connected or not.

---

### Group — Assets (Machines and machine detail)

#### ✔️ Phase 2 — Computer name carries tree and kind

**Desired**

- No Tree or Kind columns; expander on computer name; narrow list is name, S/W, OS status.

- ℹ️ Closed report — Phase 2.

##### ✔️ Phase 2.1 — `tree-machine` on Machines grid

- ℹ️ [`done/2026-12-17-CLOSED-column-renderer-registration.md`](done/2026-12-17-CLOSED-column-renderer-registration.md).

##### ✔️ Phase 2.2 — Monitoring machine label on the wire

**Desired**

- Monitoring rows use the same machine label rules as Assets (`view_name` / `view_machine`, **0.1.158**).

- ℹ️ Closed report — Phase 2.2; [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md).

#### ✔️ Phase 2.3 — Narrow Machines list and detail (reopened 2026-12-23)

**Wrong**

- When `is_narrow`, status filter is still on Assets → Machines.
- **Android build:** LXC jigsaw does not show in the machine list (`is_narrow` is separate).
- Narrow column file has no OS name/version text; OS status circle dominates the cell.
- Machine detail omits the OS status circle + explanatory label beside it.
- **Android build:** Take Control icon does not draw.

**Desired**

- When `is_narrow`, no status filter on Machines.
- **Android build:** LXC jigsaw visible in the list (`application-x-addon-symbolic` in `/argusrm/icons`).
- When `is_narrow`, OS name/version in a text column (`system_info.narrow.csv` or equivalent).
- Machine detail shows OS status circle beside an explanatory label (e.g. orange on Windows).
- **Android build:** Take Control icon draws (if regression, see [`done/2026-12-03-CLOSED-android-take-control-rdp.md`](done/2026-12-03-CLOSED-android-take-control-rdp.md)).

**Applied**

- ✔️ No Status filter when `is_narrow`.
- ✔️ `name` (`os_version.name`) in `system_info.narrow.csv` after `os-status` — wired on `SystemInfo.list(join=true)` ([`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala)).
- ✔️ LXC jigsaw (**Android build**).
- ✔️ OS status on Machine **General** under **OS version**.
- ✔️ Take Control icon bundled (**Android build**; confirm on device).

**Osquery `os_version` columns** (agent sync → [`shared/OSQuery/OsVersion.vala`](../../shared/OSQuery/OsVersion.vala))

| Column | Demo Debian | Demo Windows |
| --- | --- | --- |
| `name` | Debian GNU/Linux | Microsoft Windows 11 Pro |
| `version` | 12 | 24H2 |
| `major` | 12 | 10 |
| `minor` | 0 | 0 |
| `patch` | 0 | 0 |
| `build` | | 26200 |
| `platform` | debian | windows |
| `platform_like` | debian | windows |
| `codename` | bookworm | 24H2 |
| `arch` | x86_64 | x86_64 |

**Machines list (`SystemInfo.list` join) — CSV property on the row**

| CSV property in [`system_info.csv`](../../controller/resources/columns/system_info.csv) | From osquery `os_version`? | On row today? |
| --- | --- | --- |
| `name` | yes | yes (narrow column uses this) |
| `version` | yes | **no** |
| `major` | yes | yes |
| `minor` | yes | yes |
| `patch` | yes | yes |
| `build` | yes | yes |
| `platform` | yes | yes |
| `platform-like` | yes | yes |
| `codename` | yes | yes |
| `arch` | yes | yes |
| `operating-system` | uses `name` + `version` | yes — **server-generated** in `SystemInfo.list` join SQL, not an osquery column |

- Osquery **`system_info`** table has host/CPU/hardware fields only ([`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala)); no OS name or version there.
**Narrow column `name` — demo cell text**

| |
| --- |
| Debian GNU/Linux |
| Microsoft Windows 11 Pro |

#### ✔️ Phase 2.4 — Assets tabs: Users only (reopened 2026-12-23)

**Desired**

- When `is_narrow`, **Groups** hidden; **Users** shown.

**Applied**

- ✔️ [`controller/tab/Asset/Machine/Users.vala`](../../controller/tab/Asset/Machine/Users.vala) omits the groups list and `Groups.list` when `window.is_narrow`. Wide layout shows Groups beside Users on every build.

---

### Group — Assets (Software and categories)

#### Phase 10 — Moved

- [`docs/bugs/2026-12-18-ISSUE-assets-software-windows-categories-and-status.md`](2026-12-18-ISSUE-assets-software-windows-categories-and-status.md).

#### Phase 10.1 — Moved

- [`docs/bugs/done/2026-12-24-FIXED-software-package-open-and-remove.md`](done/2026-12-24-FIXED-software-package-open-and-remove.md).

---

### Group — Monitoring (issues, monitors, defaults, search)

#### ✔️ Phase 3 — Active Issues pane on Android build

**Desired**

- **`#if ANDROID`:** Active Issues uses a vertical box, fixed list height when selected (wide Android tablet keeps paned — not `is_narrow`).

- ℹ️ Closed report — Phase 3. **Exception:** shipped as Android build, not narrow-width test.

#### ✔️ Phase 4 — Unknown issues count as warnings

**Desired**

- Dashboard **Warnings** count includes `UNKNOWN`; issue row label stays Unknown.

- ℹ️ Closed report — Phase 4.

#### ✔️ Phase 5 — Edit is a pencil

**Desired**

- Issue pane edit control is `document-edit-symbolic` with tooltip **Edit**.

- ℹ️ Closed report — Phase 5.

#### ✔️ Phase 6 — Search is a button when narrow

**Desired**

- On narrow width, Monitors-related search is behind a toggle; keyboard does not open with the page.

- ℹ️ Closed report — Phase 6.

#### ✔️ Phase 7 — Defaults are a short frequency

**Desired**

- One Check column; defaults show short intervals; Enabled blank when count is zero.

- ℹ️ Closed report — Phase 7.

#### ✔️ Phase 7.1 — Drawer starts collapsed (**Android build**)

**Desired**

- **Android build:** cold open and company switch start with drawer collapsed; menu button still opens it.

- ℹ️ Closed report — Phase 7.1.

#### ✔️ Phase 7.2 — Warm open keyboard

**Desired**

- Warm resume does not show keyboard with nothing focused (closed on distro build; reopen if regresses).

- ℹ️ Closed report — Phase 7.2.

#### ⏳ Phase 3.1 — Narrow issues for monitoring

**Wrong**

- The 23 December review said the machine monitors split on the phone is roughly 30/70, list vs detail. That note did not name the screen.
- Assets → machine → Monitors is one list. There is no second pane on that tab.
- On Android, Assets → Machines keeps the machine list at **160** px after a machine is selected. The machine page under it, including Monitors, takes the rest. That is the current split on the machine Assets tab, about 30/70 with the list as the smaller share.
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
- When `is_narrow`, [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) always shows `Gtk.SearchEntry` on the toolbar. Monitors already uses a search button and a second row.
- When `is_narrow`, focusing Monitors search after the Phase 6 toggle moves the whole app up and scrolls the header off screen.
- In Edit Monitor, scrolling the Assets list moves the dialog instead of the list.
- On a wide desktop window, Monitoring Machine cells are plain text. An LXC guest reads as the container or hostname alone. There is no parent name and no jigsaw.
- Edit Monitor is `content_width` 720.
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
- When `is_narrow`, Active Issues uses the same search button and second row as Monitors, with that button to the left of the machine filter. The keyboard opens only after that button is pressed.
- When `is_narrow`, header and window chrome stay fixed; only the content area gives height to the IME.
- In Edit Monitor, a swipe scrolls the Assets list. It does not move the dialog.
- On a wide desktop window, Monitoring and Edit Monitor → Assets show an LXC guest as parent, jigsaw, then container. A machine that is not a guest still shows its own name.
- When `is_narrow`, that guest stays `parent · container`.
- Edit Monitor is about twenty percent wider than 720.
- Edit Monitor → Assets Status is green for OK, yellow for Warning, red for Critical, and black for Unknown or unchecked.
- Edit Monitor → Assets shows Resolve when a resolution is flagged for that check type.

#### Phase 3.2 — Moved

- General Monitoring work is 2026-12-23-FEATURE-monitoring-ok-filter-and-machine-state.md.
- That report holds the green OK control, the machine filter, desktop **Refresh**, the Warnings tile, and the Edit Monitor Assets state icon.

#### Moved — Phases 8–9, 11–12

- Phase 8 — [`done/2026-12-16-CLOSED-monitor-editor-header-close.md`](done/2026-12-16-CLOSED-monitor-editor-header-close.md)
- Phase 9 — [`done/2026-12-16-CLOSED-package-machines-dialog.md`](done/2026-12-16-CLOSED-package-machines-dialog.md)
- Phase 11 — [`done/2026-12-19-CLOSED-android-agent-controller-registration-layout.md`](done/2026-12-19-CLOSED-android-agent-controller-registration-layout.md)
- Phase 12 — [`done/2026-12-19-CLOSED-switch-company-open-company-row.md`](done/2026-12-19-CLOSED-switch-company-open-company-row.md)

---

### Group — About, scripts, and connection UX

#### ✔️ Phase 13 — About Play Store link

**Desired**

- About shows website and Play Store listing link.

- ℹ️ Closed report — Phase 13.

#### ⏳ Phase 14 — Scripts empty icon (**Android build**)

**Wrong**

- **Android build:** empty scripts page uses `text-x-script-symbolic`, which the Android icon theme does not ship; icon is broken.

**Desired**

- **Android build:** empty scripts page uses `text-x-generic-symbolic` (or another icon that draws).

#### ✅ Phase 15 — No list-error spam while offline

**Desired**

- A drop locks the menu, shows reconnect attempts, then either **Reconnect** or the previous place.
- List and load failures do not stack as dialogs while the link is down.

- ℹ️ [`done/2026-12-23-FIXED-controller-reconnect-lockdown.md`](done/2026-12-23-FIXED-controller-reconnect-lockdown.md).

#### ✔️ Phase 16 — About copy

**Desired**

- About text is a short feature list with no WIP/beta status line.

- ℹ️ Closed report — Phase 16.

### LLM

- ℹ️ 2026-12-23: **Wrong** / **Desired** labels on all agent-written phase bullets; **User reported** split the same way.
- ℹ️ **Narrow vs Android build:** default layout scope is **`window.is_narrow`**; exceptions called out (**Phase 3** applied as `#if ANDROID`, **7.1**, **13**–**14**, Take Control).
- ℹ️ Thinned report — no proposal fences here; closed archive holds detail.
- ℹ️ Reopen map: **17**, **2.3–2.4**, **10.1**, **3.1**. **3.1** is narrow Monitoring layout. Phase **3.2** moved to 2026-12-23-FEATURE-monitoring-ok-filter-and-machine-state.md.
- ℹ️ 2026-12-21: Phase **17** is all **`is_narrow`** dashboard work — half tiles plus hide below Switch company while offline (`show_link` on shared Dashboard).
- ✔️ 2026-12-21: Phase **17** applied — [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) `refresh_layout` / `set_link_connected`; [`controller/resources/style.css`](../../controller/resources/style.css) `dashboard-tile-half`; wired from desktop and Android `show_link`.
- ✔️ Phase 2.2 shipped **0.1.158**.
- ✔️ 2026-12-21: Phase **2.4** applied — narrow Users page is the users grid only (`window.is_narrow` in [`controller/tab/Asset/Machine/Users.vala`](../../controller/tab/Asset/Machine/Users.vala)). Wide layout keeps the Groups paned on every build. The old `#if ANDROID` stack was only for showing Groups on a narrow phone.
- ℹ️ 2026-12-21: Phase **10.1** source edits are in the tree. `ninja -C build` stopped: `Error writing to build log: Permission denied`. `build/.ninja_log` is `root:root` and not writable.
- ℹ️ Desktop ToggleGroup child order was dumped on libadwaita 1.7: hidden separator, then toggles on even nth-child indexes. Android pixie is 1.10. A default `Adw.Toggle` has a null child, so CategoryBar sets a face widget on each toggle and paints `face.get_parent()`.
- ℹ️ Live `/var/lib/argusrm` is not readable in this session. Microsoft Status empty list is explained by `source = 'programs'` against a fleet list that includes `appx`.
- ℹ️ 2026-12-22: a software row opens on a double-click or a long press, at every width. **Details** then **Machines** is that open. `is_narrow` is the fleet columns, the search button, and the shorter machine columns.
- 🚫 Do not gate the software-row open, or **Details** then **Machines**, on `is_narrow`.
- ℹ️ 2026-12-22: CategoryBar maps are object properties. Each toggle owns a face. The button is that face’s parent after `add`.
- ℹ️ 2026-12-22: each `Adw.Toggle` is a local, then `categories.add` of that local. `add` takes owned, so the button is still taken from the face parent.
- ℹ️ 2026-12-22: the `buttons` and `paint` maps and the paint loop are gone. Each button gets its CSS class as soon as that toggle is added.
- ℹ️ 2026-12-22: the toggle notify handler parses `active-name` directly. Programmatic unselect runs while `painting` is true, so that handler does not see a null name.
- ℹ️ 2026-12-22: `CategoryBar.fill` is async and yields `ProgramClass.classify`. The toggle and Apply start it with `.begin()`.
- ℹ️ 2026-12-22: Phase **10.1** layout closed in [`docs/bugs/done/2026-12-22-CLOSED-software-fleet-categories-and-package-open.md`](done/2026-12-22-CLOSED-software-fleet-categories-and-package-open.md). Freeze: `docs/bugs/done/2026-12-23-CLOSED-windows-programs-grid-freeze.md`.
- ℹ️ 2026-12-23: Phase **15** continued in the reconnect-lockdown report. List errors toast. A drop locks the menu and reconnects on the current page.
- ✅ 2026-12-23: User confirmed Phase **15** done. Title stays **No list-error spam while offline**. Closed report: [`done/2026-12-23-FIXED-controller-reconnect-lockdown.md`](done/2026-12-23-FIXED-controller-reconnect-lockdown.md).
- ℹ️ 2026-12-23: Restored the 2026-12-17 monitoring notes that never landed in git. Narrow layout, search, pane, **Update**, and Edit Monitor scroll sit in Phase **3.1**. Green OK, machine filter, desktop **Refresh**, Warnings tile, and Edit Monitor Assets state icon moved to 2026-12-23-FEATURE-monitoring-ok-filter-and-machine-state.md.
- ℹ️ 2026-12-17 also asked for LXC names, container expanders, disconnect handling, and OS flags. Those later landed or stayed on this checklist under other phases.
- ℹ️ 2026-12-23: **Enable All** / **Disable All** live on Edit Monitor → Assets and on Assets → machine → Monitors. Phase **3.1** names both.
- ℹ️ 2026-12-23: When `is_narrow`, Monitors search is already a button with a second row. Active Issues search is not.
- ⏳ 2026-12-16 larger items still only in the closed report: long-press multi-select on monitors, and the colored circle plus output summary when editing one machine’s monitor.
- ℹ️ 2026-12-24: phone review reopened Phase **17** and Phase **10.1**. Phase **3.1** stays open and gained Assets tick, Enable All / Disable All visibility, Resolutions ticks, and machine Monitors Edit.
- ℹ️ 2026-12-24 crash: pid `20858`, 08:23:37, Adwaita `dialog_closing_cb` / `adw_bottom_sheet_set_open`. User was on Debian fleet and per-machine Debian.
- ℹ️ [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) presents AptDepends on the package dialog (`this`), so two sheets can be open.
- ℹ️ [`controller/tab/Asset/Machine/Programs.vala`](../../controller/tab/Asset/Machine/Programs.vala) has no package-open gesture. Fleet [`controller/tab/Asset/Programs.vala`](../../controller/tab/Asset/Programs.vala) does.
- ℹ️ `PackageMachine.machines` is `sss` since 0.1.158. An older server does not match that call. Empty Machines on this pass may be that mismatch.
- ℹ️ AptDepends **Start the task now** is still `sensitive = false` in the constructor. Empty **No packages** matches `AptDepends.removed` returning no dependents.
- 🚫 Do not add new phases for this review. Fill **17**, **10.1**, and **3.1**. The Monitors list notes sit in **3.1**.
- ℹ️ 2026-12-24: Phase **10.1** moved to [`2026-12-24-FIXED-software-package-open-and-remove.md`](done/2026-12-24-FIXED-software-package-open-and-remove.md). User asked to split that phase out and apply the fixes.
- ✔️ 2026-12-24: that split report is applied and verified on `emulator-5554`. User has not confirmed it done.
- ℹ️ 2026-12-24: first `Medium_Phone` launch segfaulted (`exit 139`). A later `emulator-5554` came up, `boot_completed=1`, ABI list `x86_64,arm64-v8a`. Installed controller is **0.1.154** from 2026-12-17.
- ℹ️ 2026-12-24: user asked to download latest Pixie. Moved `.pixiewood/pixie` to `.pixiewood/pixie-1.4.26`. `packaging/android/fetch-pixie-deps.sh` activated `ocrpc` and `ocsqlite` 1.4.28.
- ✔️ 2026-12-24: Phase **17** tile height applied. Narrow Critical and Warnings `height_request` is 72. CSS min-height is 72.
- ✔️ 2026-12-24: `packaging/android/build-apk.sh` produced 0.1.159 (`versionCode` 1183). `adb -s emulator-5554 install -r` succeeded. Dashboard: Assets and Updates are squares on the first row; Critical and Warnings are half-height bars stacked on the second row. Offline hide was not retested. User has not confirmed.
- ℹ️ 2026-12-24: user reviewed the emulator dashboard. Half-tile `label { font-size: 0.85em }` also hits `.dashboard-count`. Updates lacks the Assets platform lines, so the first row does not line up.
- 🚫 Phone is not a test target. Install and screenshot on `emulator-5554` only.
- ℹ️ 2026-12-24: Phase **17** follow-up proposal is count size `2em` plus invisible platform lines under Updates. User named that alignment trick.
- ✔️ 2026-12-24: Phase **17** follow-up applied. Half-tile counts are `2em`. Updates gets opacity-0 copies of the Assets platform lines. APK rebuilt and installed on `emulator-5554` only. [`/tmp/argus-review/emu-dash3.png`](/tmp/argus-review/emu-dash3.png): Assets **3** and Updates **0** line up; Critical **1** and Warnings **1** match that count size.
- ✅ 2026-12-24: User confirmed the Phase **17** dashboard tile bits: two square tiles, half-height Critical and Warnings, count size, and first-row alignment. Offline hide was not part of that tick-off.
- ℹ️ 2026-12-24: user asked to add the Monitors list notes to the monitoring phase. That is Phase **3.1**. No new phase.
- ℹ️ 2026-12-24 emulator, `emulator-5554`, controller **0.1.159**: [`/tmp/argus-review/emu-31-monitors.png`](/tmp/argus-review/emu-31-monitors.png) cuts Edit to **E**. [`/tmp/argus-review/emu-31-monitors-scroll.png`](/tmp/argus-review/emu-31-monitors-scroll.png) shows the horizontal scrollbar and the edit icons. A 1.5 s hold on `check_load` Check did not open Edit Monitor. The edit icon did. A hold on Defaults **5m** opened Edit Monitor.
- 🚫 Phone is not a test target. This Monitors pass used `emulator-5554` only.
- ℹ️ 2026-12-24 afternoon: Active Issues search-as-entry was already in Phase **3.1**. The machine-filter pull-down width, search-left-of-filter, and Monitors filter left-align / expand notes were not. They sit in Phase **3.1**. No new phase.
- ℹ️ 2026-12-24 afternoon: the 30/70 note was already logged. Desired was **50/50 or 60/40**. User now says **60/40 favouring the top**.
- ℹ️ 2026-12-24 afternoon: `adb devices` listed none. Emulator `Medium_Phone` was not running. Desktop `is_narrow` is always false, so this pass did not screenshot the bars.
- ℹ️ 2026-12-24: the Phase **3.1** line “machine monitors split 60/40 … separate from Phase 3 Active Issues pane, `#if ANDROID`” did not name a screen or say what is on top. User could not judge it.
- 💩 The 23 December “machine monitors split” may have meant Assets → Machines with the Monitors tab open in the lower pane. That is a guess until the user names the screen.
- ℹ️ 2026-12-24: user said the 60/40 height also applies to the machine Assets tab, and that it should be 60/40 rather than 30/70 or whatever it is now. Speech-to-text wrote “sixty fourteen”; that is read as 60/40, matching the earlier “sixty forty favouring the top”.
- ⏳ Active Issues 60/40 is still unnamed.
- ℹ️ 2026-12-24: desktop LXC labels and Edit Monitor Assets width, Status, machine name, and Resolve sit on this review as UI refinement. They are in Phase **3.1**. No new phase.
- ℹ️ Desktop LXC drawing is wide-window UI. Narrow keeps `parent · container`.
- ℹ️ 2026-12-24-FEATURE-desktop-lxc-machine-jigsaw.md and 2026-12-24-ISSUE-edit-monitor-assets-status.md now point here.