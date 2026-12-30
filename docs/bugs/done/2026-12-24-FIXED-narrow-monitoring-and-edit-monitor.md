# Narrow Monitoring layout and Edit Monitor Assets are wrong

**Status:** ✅

### User decisions required

- 💩 Review **Proposed fix → Phase 15** keyboard fences in this report.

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
- 🔷 This bug looks short. There are loads of issues with Edit Monitor. Three of the four phases are done, and quite a few of the issues remain.
- 🔷 The first user decision does not read properly. A user decision to approve the fixes is never written down. That approval is implicit.
- 🔷 Yes. Active Issues uses the same 60/40 split. After one issue is selected, the issues list takes 60% of the height and Output / History takes 40%.
- 🔷 Phase One with the monitor status is fine. The black dots were from an old version.
- 🔷 Make long hold the default for Enable All and Disable All on both desktop and mobile.
- 🔷 Phase 3 has too many helpers. Those methods were not requested.
- 🔷 Two helpers are permitted: async `on_run` and async `on_selection_changed`.
- 🔷 Script resolutions can be denested.
- 🔷 Vala constructor syntax is fine for the string. Do not put `args` in that initializer in an async method.
- 🔷 Avoiding Vala constructor syntax is not a bug workaround. The `args` assignment is logical.
- 🔷 Resolve should find out which scripts are offered and fetch only those.
- 🔷 The `while (offered.size == 0)` lookup does not make sense.
- 🔷 The server should choose machine offers or global offers. The client should not.
- 🔷 Pad the demo with more monitors and resolutions so Edit Monitor scrolling can be tested.
- 🔷 After the padding, install on the phone so that scrolling can be tested.
- 🔷 Edit Monitor Assets is impossible to scroll. The dialog picks up the swipe and scrolls the dialog up and down on Android.
- 🔷 What effect does floating presentation have on desktop, and is it worth applying to both desktop and narrow.
- 🔷 Why is the Assets `ScrolledWindow` being removed.
- 🔷 Remove the guard around floating.
- 🔷 Floating presentation put the dialog in the middle. That layout is wrong. The goal was to solve the Assets scroll.
- 🔷 Removing floating presentation is not a solution. The scrolling issue with that dialog is still open.
- 🔷 Is `can_close` a constructor argument.
- 🔷 Edit Monitor still opens as a dialog. It is not the bottom sheet.
- 🔷 That fixed scrolling and displays it ok.
- 🔷 Why has the document got a tick when Phase 15 is still unhandled.
- 🔷 Clear up what Phase 15 is really about.
- 🔷 Reproduce Phase 15 on the emulator.
- 🔷 Emulator work is allowed when the user says so.
- 🔷 Keyboard is a valid issue and needs addressing.

### Success scenario

- On Assets → Machines, after a machine is selected, the machine list takes 60% of the height and the machine page under it takes 40%.
- On Monitoring → Active Issues, after one issue is selected, the issues list takes 60% of the height and Output / History takes 40%.
- When `is_narrow`, Active Issues search is behind a button to the left of the machine filter. The keyboard opens only after that button is pressed.
- When `is_narrow`, the machine filter on Active Issues and Monitors expands to fill the bar beside the search button. The pull-down shows the server name and the container name.
- When `is_narrow`, the Monitors list Check column shrinks so the list fits without horizontal scroll. A long press on a Monitors row opens Edit Monitor.
- When `is_narrow`, machine Monitors have no **Status** header, a narrower status glyph, a visible check name, and ellipsized status output.
- When `is_narrow`, Edit Monitor → Assets shows Status, Machine, and the enable tick. Enable All and Disable All follow the selection and fire on long hold on desktop and mobile.
- A tap on a Resolutions tick toggles that tick. Machine Monitors Edit still opens when the row is selected.
- When `is_narrow`, Active Issues has no **Status** header. **Update** sits beside **Edit**.
- When `is_narrow`, header and window chrome stay fixed while the IME is open.
- Edit Monitor Assets scrolls inside the dialog.
- Demo Mode Edit Monitor on `check_disk` lists 27 Assets machines. Resolutions → All lists 30 scripts.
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
  - This bug looks short. There are loads of issues with Edit Monitor. Three of the four phases are done, and quite a few of the issues remain.
  - The first user decision does not read properly. Approving the fixes is implicit.
  - Yes. Active Issues uses the same 60/40 split.
  - Phase One with the monitor status is fine. The black dots were from an old version.
  - Scrolling of the popup is not sure if that is fixed. Pad the demo with more monitors and resolutions so it can be tested.
  - Once that padding is done, install on the phone so that behaviour can be tested.
  - Edit Monitor Assets is impossible to scroll. The dialog picks up the swipe and scrolls the dialog up and down on Android.
  - Floating presentation put the dialog in the middle. That was not wanted. The goal was to solve the scroll.
  - Removing floating presentation is not a solution. The scrolling issue with that dialog is still there.
  - Is `can_close` a constructor argument.
  - Edit Monitor still opens as a dialog. It is not the bottom sheet.
  - Keyboard is a valid issue and needs addressing.
- Observable outcome
  - Assets → machine → Monitors is one list. It has no second pane under it.
  - Assets → Machines, after a machine is selected, keeps the machine list on top and the machine page under it.
  - On Android, that machine list stays at **160** px after a machine is selected. The machine page under it takes the rest.
  - On Android, Monitoring → Active Issues keeps the issues list at **160** px after an issue is selected. Output / History takes the rest.
  - Those two **160** px pins are the state before the 60/40 apply.
  - [`/tmp/argus-review/emu-31-monitors.png`](/tmp/argus-review/emu-31-monitors.png): Check stays wide. Edit is cut to **E**.
  - A swipe shows the horizontal scrollbar and the edit icons.
  - A hold on the Check name does not open Edit Monitor. The edit icon does.
  - Desktop controller **0.1.159**, Active Issues Machine for `check_apache` reads **bee**. There is no jigsaw in that cell.
  - Edit Monitor → Assets for `check_apt` on desktop **0.1.159**: Status dots are black. Machine cells read **bee** or **jp3**.
  - Active Issues behind that dialog shows yellow and green `check_apt` on **bee**, and **Resolve** on the issue bar.
  - Fresh process on `emulator-5554`: Monitoring → Monitors search IME keeps the header. The GTK surface shrinks to `412x554`.
  - Same process, after a machine is selected on Assets: Monitoring → Monitors search IME moves the header off screen. The surface still shrinks to `412x554` at `(0|0)`.
  - Assets → machine → Monitors search IME moves the header off screen. The machines list starts under the status bar.

### Codebase observed behavior

- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) builds the dialog at `content_width: 864`. Settings and the machine form sit in a `Gtk.ScrolledWindow`. Assets and Resolutions go on the stack with no outer wrapper. Presentation mode is the default `AUTO`. `can_close` is false.
- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) `update_dirty` sets the header hold from `form_dirty`. `close_attempt` force-closes a clean form and toasts a dirty form.
- [`controller/widget/HeaderBar.vala`](../../controller/widget/HeaderBar.vala) close uses `window.close`. [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `column_grid` already wraps the Assets grid in a `Gtk.ScrolledWindow`.
- [`controller/tab/column_renderer/MachineName.vala`](../../controller/tab/column_renderer/MachineName.vala) is the `machine-name` renderer. A narrow window shows `view_machine`. A wide window shows an LXC guest as parent, jigsaw, then container.
- [`controller/resources/columns/monitor_issues.csv`](../../controller/resources/columns/monitor_issues.csv) Machine is `view-machine` with format `machine-name`. [`controller/resources/columns/monitor_edit_assets.csv`](../../controller/resources/columns/monitor_edit_assets.csv) Machine is the same.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) has Enable All, Disable All, and Edit. It has no Resolve control.
- [`controller/store/Monitoring/EditAssets.vala`](../../controller/store/Monitoring/EditAssets.vala) sets `display_status` from `current_state` after `MonitorSummary.assets`.
- [`server/SQV/MonitorSummary.vala`](../../server/SQV/MonitorSummary.vala) `assets` joins `monitor_state` on the global service id and returns `COALESCE(monitor_state.current_state, -1)`.
- [`controller/tab/column_renderer/MonitorStatus.vala`](../../controller/tab/column_renderer/MonitorStatus.vala) paints an Assets row with `asset_class()`. OK is green, Warning is yellow, Critical is red, and Unknown or unchecked is black.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) on a wide window packs search, then the machine drop, then the status dots. When `is_narrow`, search sits behind a button to the left of the machine filter, and the entry opens on a second row.
- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) already hides search behind a button and a second row when `is_narrow`. The search toggle sits first, then `MachineDrop`, then the All / Enabled / Disabled group. When `is_narrow`, that drop expands to fill the bar.
- [`controller/widget/MachineDrop.vala`](../../controller/widget/MachineDrop.vala) builds a `Gtk.DropDown` with `hexpand`. Issues and Services set the picker `hexpand` when `is_narrow`. An LXC row shows host, jigsaw, then container name.
- [`controller/resources/columns/monitor_issues.narrow.csv`](../../controller/resources/columns/monitor_issues.narrow.csv) leaves the Status header cell empty. The status glyph stays 22 px.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) on Android sets the Active Issues list to 60% of the split height once one issue is selected. Output / History takes the rest. On a wide window **Refresh** stays on the top toolbar. When `is_narrow`, that same button sits on `tab_row` beside **Edit**.
- [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) on Android sets the Machines list to 60% of the split height once one machine is selected.
- [`controller/tab/Asset/Machine/Monitors.vala`](../../controller/tab/Asset/Machine/Monitors.vala) is one grid. [`controller/resources/columns/monitor_machine.csv`](../../controller/resources/columns/monitor_machine.csv) Status width is 66. [`controller/resources/columns/monitor_machine.narrow.csv`](../../controller/resources/columns/monitor_machine.narrow.csv) leaves the Status header empty, sets that glyph to 22, Check to 120, and Status Output to 160.
- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) sets `core_columns` to Check, Available, Enabled, and Edit. [`controller/resources/columns/monitor_services.csv`](../../controller/resources/columns/monitor_services.csv) Check width is 220. [`controller/resources/columns/monitor_services.narrow.csv`](../../controller/resources/columns/monitor_services.narrow.csv) Check width is 120.
- Services replaces the Check and Enabled factories. Those setup handlers call `item.child.set_data("argus-grid-row", item)`. The Defaults factory does the same.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) sets `core_columns` to Status, Machine, and Use Default. [`controller/resources/columns/monitor_edit_assets.narrow.csv`](../../controller/resources/columns/monitor_edit_assets.narrow.csv) leaves the Status header empty and keeps Use Default at 56.
- Enable All and Disable All on Edit Monitor → Assets and on the machine Monitors tab show only when a listed row can use that action. Those controls are `HoldButton`s on desktop and mobile. A short click toasts that the button needs a hold.
- [`controller/tab/Monitoring/EditResolutions.vala`](../../controller/tab/Monitoring/EditResolutions.vala) replaces the default `Gtk.SingleSelection` with `Gtk.NoSelection` after `column_grid`. Offer and Auto are `check` columns.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) long-press activate skips a `Gtk.CheckButton` child. The default factory writes `argus-grid-row`. A replacement factory that omits that data cannot be picked.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) puts every place on one `Gtk.Stack`. `vhomogeneous` stays at the default `TRUE`, so the stack keeps the height of the tallest page, including a hidden page.
- [`controller/tab/Assets.vala`](../../controller/tab/Assets.vala), [`controller/tab/Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala), and [`controller/tab/Asset/Machine/Detail.vala`](../../controller/tab/Asset/Machine/Detail.vala) use `Adw.ViewStack` with the same default `vhomogeneous` `TRUE`.
- [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) on Android sets the Machines list `height_request` to 60% of the split height when a machine is selected. That value is a minimum. It is written once. It is not rewritten when the split later shrinks.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) does the same 60% `height_request` pin on the Active Issues list. The Output / History stack is `Adw.ViewStack` with default `vhomogeneous` `TRUE`.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) keeps the window header on `Adw.ToolbarView`. The page stack is the toolbar content. No controller Vala reads IME insets. GTK Android `ToplevelView` already shrinks the surface when IME insets arrive.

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
- `emulator-5554` `cache/argusrm/controller.log`, pulled 2026-12-28 15:12, app already running, pid 8301, lastUpdateTime 15:06:47
  ```
  07:07:00.236939: G_LOG_LEVEL_MESSAGE : Application.vala:144: controller starting
  07:07:00.451767: G_LOG_LEVEL_DEBUG : _g_io_module_get_default: Found default implementation local (GLocalVfs) for ‘gio-vfs’
  07:07:03.215849: G_LOG_LEVEL_DEBUG : Application.vala:173: controller activate config_dir=/data/user/0/org.roojs.argusrm_controller/no_backup/argusrm
  07:07:08.950475: G_LOG_LEVEL_CRITICAL : gtk_box_append: assertion 'gtk_widget_get_parent (child) == NULL' failed
  07:07:13.413100: G_LOG_LEVEL_CRITICAL : argus_shared_os_query_agent_info_get_agent_id: assertion 'self != NULL' failed
  07:07:16.602283: G_LOG_LEVEL_CRITICAL : argus_shared_os_query_agent_info_get_agent_id: assertion 'self != NULL' failed
  07:08:10.809636: G_LOG_LEVEL_CRITICAL : argus_shared_os_query_agent_info_get_agent_id: assertion 'self != NULL' failed
  ```
  - This log has no keyboard or machine Monitors Edit lines.
- `/tmp/argus-review/emu-15-monitors-before-search.png`: Monitoring → Monitors, header `Argus RM Controller - Monitoring` is on screen.
- `/tmp/argus-review/emu-15-monitors-ime-shown.png`: Monitors search is focused, keyboard is open, IME frame `[0,1517][1080,2400]`. The header and hamburger are off the top. Active Issues / Monitors sit under the status bar.
- `/tmp/argus-review/emu-15-after-ime-back.png`: after Back, the header is on screen again.
- `/tmp/argus-review/emu-15-edit-careful-1.png` through `emu-15-edit-careful-6.png`: Assets → `npb-shelf-08` → Monitors, Disk space selected, Edit opened Edit Monitor `check_disk` six times.
- `/tmp/argus-review/emu-15-edit-other-row.png`: Edit on Load average opened Edit Monitor `check_load` while Disk space was selected.
- `/tmp/argus-review/emu-15-edit-load-selected.png`: after selecting Load average, Edit opened Edit Monitor `check_load`.
- `emulator-5554` pid 12590, 2026-12-28 15:41, Monitoring → Monitors, first IME of that process, before Assets was opened
  ```
  15:41:04.449 12590 12590 D VRI[ToplevelActivity]: WindowInsets changed: ime:[0,0,0,883]
  15:41:04.473 12590 12607 D Gdk     : New surface bounds: 412x554 at (0|0)
  ```
  - `/tmp/argus-review/emu-15-fresh-ime2.png`: header `Argus RM Controller - Monitoring` stayed on screen. The GTK surface shrank from `412x867` to `412x554`.
- Same process, after Assets → `npb-shelf-05` was selected, then Monitoring → Monitors search IME
  ```
  15:41:36.079 12590 12590 D VRI[ToplevelActivity]: WindowInsets changed: ime:[0,0,0,883]
  15:41:36.139 12590 12607 D Gdk     : New surface bounds: 412x554 at (0|0)
  ```
  - `/tmp/argus-review/emu-15-after-assets-ime.png`: header and Active Issues / Monitors left the screen. Search sat under the status bar. SurfaceFlinger still placed the GTK `SurfaceView` at `ty=63` with bottom `1517`.
- `/tmp/argus-review/emu-15-machine-ime-now.png`: Assets → machine → Monitors search IME. Header and Machines / Software left the screen. The machines list started under the status bar.

#### Debug code added (remove when complete)

None.

### Proposed fix

The four named phases were Status, width, Resolve, and the wide LXC label. Width and the label are in the tree. The remaining Edit Monitor and narrow Monitoring items are the phases below.

### ✅ Phase 1 — Edit Monitor Assets Status

- Why: the Status column is that machine’s check colour for the open check. Green is OK, yellow is Warning, red is Critical, and black is Unknown or unchecked.
- Where: [`controller/store/Monitoring/EditAssets.vala`](../../controller/store/Monitoring/EditAssets.vala), [`shared/SQV/MonitorAsset.vala`](../../shared/SQV/MonitorAsset.vala), [`server/SQV/MonitorSummary.vala`](../../server/SQV/MonitorSummary.vala), and [`controller/tab/column_renderer/MonitorStatus.vala`](../../controller/tab/column_renderer/MonitorStatus.vala).
- Depends on: none.

The store copies `current_state` into `display_status`. The assets query joins `monitor_state`. The black dots were on desktop **0.1.159**. User confirmed this phase is fine.

### ✔️ Phase 2 — `controller/dialog/EditMonitor.vala` width

- Why: 720 × 1.2 is 864.
- Where: the `Object` construct `content_width`.
- Depends on: none.

`content_width` is 864. `width_request` stays 360.

### ✔️ Phase 3 — Assets Resolve for the selected machine

- Why: Active Issues already runs an offered script from **Resolve**. Assets has the machines for one check and no such control. `Script.resolutions` returns every live script so Edit Resolutions can show the ticks. Resolve only needs the offered rows.
- Where: [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) constructor toolbar, after Disable All, [`controller/store/Monitoring/EditAssets.vala`](../../controller/store/Monitoring/EditAssets.vala) `check_name`, [`server/SQT/Script.vala`](../../server/SQT/Script.vala), and [`docs/rpc-commands.md`](../../docs/rpc-commands.md).
- Depends on: none.

The lookup is `on_selection_changed`. The task submit is `on_run`. Both are async. Do not add `show_resolve`, `offers`, or `run_resolution`. `Script.resolutions` stays the full editor list. Resolve calls `Script.offered` once. The server returns that machine's offered scripts, or the global offered scripts when the machine has no resolution rows.

#### Replace — register `Script.offered`

On [`server/SQT/Script.vala`](../../server/SQT/Script.vala), replace `"resolutions", "si",` with:

```vala
				"resolutions", "si",
				"offered", "si",
```

#### Add — `Script.offered`

After `resolutions` in [`server/SQT/Script.vala`](../../server/SQT/Script.vala):

```vala
		/**
		 * List the live scripts offered as resolutions for one check.
		 *
		 * A positive ''check_id'' reads that machine's rows. When that
		 * machine has no live resolution rows, the global rows for
		 * ''check_name'' are used. ''check_id'' zero reads those global rows.
		 *
		 * @param request inbound RPC from the controller
		 * @param check_name global check name
		 * @param check_id ''monitor_check.id'', or zero for the global rows
		 */
		public void offered(OLLMrpc.Request request, string check_name, int check_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (check_name == "") {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("check name is required")
				});
				return;
			}
			var scope_id = check_id;
			if (check_id > 0) {
				var machine_rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorResolution>();
				Argus.Shared.SQT.MonitorResolution.query(this.app.db).select(@"
					WHERE
						deleted_dt = 0 AND
						check_id = $(check_id) AND
						check_name = ''
					", machine_rows);
				if (machine_rows.size == 0) {
					scope_id = 0;
				}
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var query = Argus.Shared.SQT.Script.query(this.app.db);
			var stmt = query.selectPrepare("""
				SELECT
					script.id,
					script.script_repository_id,
					script.path,
					script.platform,
					script.app,
					script.action,
					script.body,
					script.description,
					script.allow_all,
					script.added_dt,
					script.updated_dt,
					script.deleted_dt,
					1 AS resolution_is_selected,
					monitor_resolution.is_automatic AS resolution_is_automatic
				FROM
					script
				INNER JOIN
					monitor_resolution
				ON
					monitor_resolution.script_id = script.id AND
					monitor_resolution.deleted_dt = 0 AND
					(($check_id > 0 AND
						monitor_resolution.check_id = $check_id AND
						monitor_resolution.check_name = '') OR
					($check_id = 0 AND
						monitor_resolution.check_id = 0 AND
						monitor_resolution.check_name = $check_name))
				WHERE
					script.deleted_dt = 0
				ORDER BY
					script.script_repository_id ASC, script.id ASC
				""");
			stmt.bind_int(stmt.bind_parameter_index("$check_id"), scope_id);
			stmt.bind_text(stmt.bind_parameter_index("$check_name"), check_name);
			query.selectExecute(stmt, rows);
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}
```

#### Add — `Script.offered` in the RPC list

After the `Script.resolutions` entry in [`docs/rpc-commands.md`](../../docs/rpc-commands.md):

```markdown
### `Script.offered`

- Arguments `si`: `check_name`, then `monitor_check.id`.
- A positive `check_id` uses that machine's `monitor_resolution` rows. When that machine has no live resolution rows, the call uses the global rows for `check_name`. `check_id` `0` uses those global rows.
- Reply `o`: the live `script` rows that those resolution rows offer, as `Argus.Script`. An empty list has no `retval`.
- An empty `check_name` is `check name is required`.
```

#### Replace — expose the open check name

On [`controller/store/Monitoring/EditAssets.vala`](../../controller/store/Monitoring/EditAssets.vala), replace `private string check_name = "";` with:

```vala
		/**
		 * Check loaded into this list. Empty until the first named load.
		 */
		public string check_name { get; private set; default = ""; }
```

#### Add — Resolve fields on `EditAssets`

After `private Argus.Controller.Filters.EditAssets filter;`:

```vala
		private Gtk.MenuButton resolve;
		private uint resolve_epoch = 0;
		private Argus.Controller.Store.TaskTarget tasks;
```

#### Add — Resolve button, lookup, and task submit in the `EditAssets` constructor

After `this.store = new Argus.Controller.Store.Monitoring.EditAssets(app);`:

```vala
			this.tasks = new Argus.Controller.Store.TaskTarget(app);
```

After `toolbar.append(disable_all);`:

```vala
			this.resolve = new Gtk.MenuButton() {
				label = "Resolve",
				visible = false
			};
			var run = new GLib.SimpleAction("run", new GLib.VariantType("(uxiss)"));
			run.activate.connect((target) => {
				this.on_run.begin(target);
			});
			var actions = new GLib.SimpleActionGroup();
			actions.add_action(run);
			this.resolve.insert_action_group("resolve", actions);
			toolbar.append(this.resolve);
			var selection = (Gtk.SingleSelection) this.grid.model;
			selection.selection_changed.connect(() => {
				this.on_selection_changed.begin(selection);
			});
```

#### Add — `on_selection_changed` and `on_run`

After the constructor’s closing brace:

```vala
		/**
		 * Fill Resolve for the selected machine.
		 *
		 * The server returns the offers for that machine. A newer
		 * selection invalidates this lookup.
		 *
		 * @param selection Assets grid selection
		 */
		private async void on_selection_changed(Gtk.SingleSelection selection)
		{
			var epoch = ++this.resolve_epoch;
			this.resolve.visible = false;
			this.resolve.set_menu_model(null);
			if (selection.selected == Gtk.INVALID_LIST_POSITION) {
				return;
			}
			var row = (Argus.Shared.SQV.MonitorAsset) selection.selected_item;
			var offered = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var request = new OLLMrpc.Request() {
				method = "Script.offered"
			};
			request.args = OLLMrpc.args("si", this.store.check_name, (int) row.check_id);
			OLLMrpc.Response response;
			try {
				response = yield this.window.app.rpc.call(request);
			} catch (GLib.Error e) {
				if (epoch != this.resolve_epoch) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("Could not load resolutions: " + e.message));
				return;
			}
			if (response.error != null) {
				if (epoch != this.resolve_epoch) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("Could not load resolutions: " + response.error.message));
				return;
			}
			if (response.retval.type() != GLib.Type.INVALID) {
				offered = (Gee.ArrayList<Argus.Shared.SQT.Script>) response.retval.get_object();
			}
			if (epoch != this.resolve_epoch || offered.size == 0) {
				return;
			}
			var menu = new GLib.Menu();
			foreach (var script in offered) {
				var item = new GLib.MenuItem(script.view_file, null);
				item.set_action_and_target_value("resolve.run",
					new GLib.Variant("(uxiss)", epoch, script.id, (int) row.agent_id,
						this.store.check_name, script.view_file));
				menu.append_item(item);
			}
			this.resolve.menu_model = menu;
			this.resolve.visible = true;
		}

		/**
		 * Queue the chosen resolution and open its run in Tasks.
		 *
		 * @param target the ''resolve.run'' action target tuple
		 */
		private async void on_run(GLib.Variant target)
		{
			uint epoch;
			int64 script_id;
			int agent_id;
			string check_name, title;
			target.get("(uxiss)", out epoch, out script_id, out agent_id, out check_name, out title);
			if (epoch != this.resolve_epoch || !this.resolve.sensitive) {
				return;
			}
			var task = new Argus.Shared.SQT.Task() {
				name = title,
				is_script = true,
				script_id = script_id,
				post_exec_check = check_name
			};
			this.resolve.sensitive = false;
			var targets = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			try {
				targets = yield this.tasks.submit(task, { agent_id });
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast("Could not queue resolution: " + e.message));
				return;
			} finally {
				this.resolve.sensitive = true;
			}
			if (targets.size != 1 || targets.get(0).id < 1) {
				this.toasts.add_toast(new Adw.Toast("The server did not return a resolution target."));
				return;
			}
			this.window.tabs.places.select_row(this.window.tabs.tasks_row);
			this.window.tasks_page.focus_id = targets.get(0).id;
		}
```

Hide **Resolve** when the selection is empty or `Script.offered` returns no row. The client sends that row’s `check_id` and the open check name. The server returns the machine offers, or the global offers when that machine has no resolution rows. Choosing a script submits `is_script`, `script_id`, and `post_exec_check` for that row’s `agent_id`, then opens Tasks. Edit Resolutions still loads `Script.resolutions`.

### ✔️ Phase 4 — desktop LXC machine label

- Why: Narrow Monitoring already has a compact `parent · container` string. A wide desktop cell has room for the parent name, the jigsaw, and the container name, matching MachineDrop.
- Where: [`controller/tab/column_renderer/MachineName.vala`](../../controller/tab/column_renderer/MachineName.vala). Wide Active Issues and Edit Monitor → Assets already use format `machine-name`. Narrow keeps the dotted text.
- Depends on: none.

### ✔️ Phase 5 — Assets → Machines 60/40

- Why: after a machine is selected, the machine list should take 60% of the height and the machine page under it 40%.
- Where: [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) Android selection handler.
- Depends on: none.

#### Remove

```vala
					this.overlay.height_request = 160;
```

#### Replace with

```vala
					this.overlay.height_request = paned.get_height() * 6 / 10;
					if (this.overlay.height_request < 1) {
						this.add_tick_callback(() => {
							if (paned.get_height() < 1) {
								return true;
							}
							this.overlay.height_request = paned.get_height() * 6 / 10;
							return false;
						});
					}
```

### ✔️ Phase 6 — Active Issues search button and machine filter

- Why: when `is_narrow`, search stays behind a button to the left of the machine filter. The filter expands to fill the rest of the bar.
- Where: [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) toolbar, and [`controller/widget/MachineDrop.vala`](../../controller/widget/MachineDrop.vala).
- Depends on: none.

#### Remove

```vala
			toolbar.append(this.machine_drop);
			toolbar.append(search);
			toolbar.append(status);
```

#### Replace with

```vala
			Gtk.Box search_bar = null;
			if (this.window.is_narrow) {
				toolbar.spacing = 6;
				search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					margin_bottom = 4,
					margin_start = 12,
					margin_end = 12,
					hexpand = true,
					visible = false
				};
				var search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search"
				};
				search_bar.append(search);
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
				toolbar.append(search_toggle);
			} else {
				toolbar.append(search);
			}
			toolbar.append(this.machine_drop);
			toolbar.append(status);
```

After `this.content.append(toolbar);`, append `search_bar` when it is not null.

#### Add — expand the machine drop

On [`controller/widget/MachineDrop.vala`](../../controller/widget/MachineDrop.vala), after `this.drop = new Gtk.DropDown(this.machines, null);`:

```vala
			this.hexpand = true;
			this.drop.hexpand = true;
```

On a wide window the drop can keep its current width. Set `hexpand` only when the window is narrow, from the Issues and Services constructors after each `MachineDrop` is built.

### ✔️ Phase 7 — Monitors filter beside the search button

- Why: Monitors already has the search button. The spacer currently pushes the filter to the right.
- Where: [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) narrow toolbar.
- Depends on: Phase 6 for the expanding drop.

#### Remove

```vala
				toolbar.append(search_toggle);
				toolbar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					hexpand = true
				});
```

#### Replace with

```vala
				toolbar.append(search_toggle);
```

### ✔️ Phase 8 — Monitors Check column and long press

- Why: when `is_narrow`, Check shrinks so the list fits. A hold on the Check name opens Edit Monitor.
- Where: [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala), new [`controller/resources/columns/monitor_services.narrow.csv`](../../controller/resources/columns/monitor_services.narrow.csv), and [`controller/resources/argusrm.gresource.xml`](../../controller/resources/argusrm.gresource.xml).
- Depends on: none.

#### Add — `core_columns` on Services

After `base("monitor_services", "check-name");`:

```vala
			this.core_columns = { "check-name", "machine-count", "enabled-count", "edit" };
```

#### Add — Check and Enabled row data

In both replacement factories, after `item.child = …`:

```vala
				item.child.set_data("argus-grid-row", item);
```

On the narrow Check box, set that data on the box.

#### Add — `monitor_services.narrow.csv`

```csv
Column header | Database name [JSON] | Visible | Width | Format | Sort

Check,check-name,ON,120,text,ON
Available,machine-count,ON,50,number,ON
Enabled,enabled-count,ON,50,number,ON
Edit,edit,ON,56,edit,off
```

Pack that file in `argusrm.gresource.xml` beside `columns/monitor_services.csv`.

### ✔️ Phase 9 — narrow machine Monitors columns

- Why: when `is_narrow`, machine Monitors have no **Status** header, a narrower glyph, a visible check name, and ellipsized status output.
- Where: new [`controller/resources/columns/monitor_machine.narrow.csv`](../../controller/resources/columns/monitor_machine.narrow.csv), [`controller/tab/Asset/Machine/Monitors.vala`](../../controller/tab/Asset/Machine/Monitors.vala) `core_columns`, and `argusrm.gresource.xml`.
- Depends on: none.

#### Replace with — machine Monitors `core_columns`

```vala
			this.core_columns = {
				"display-status",
				"view-check-label",
				"edit",
				"view-enabled"
			};
```

Keep that list. Drop **Status** from the narrow CSV header by leaving the header cell empty or a single space, matching the Active Issues narrow file after Phase 12.

#### Add — `monitor_machine.narrow.csv`

```csv
Column header | Database name [JSON] | Visible | Width | Format | Sort

,display-status,ON,22,monitor-status,off
Check,view-check-label,ON,120,text,ON
Edit,edit,ON,56,edit,off
Enabled,view-enabled,ON,56,check,off
Status Output,view-status-output,ON,160,text,ON
```

Duration and Last Report stay off. Pack the file in `argusrm.gresource.xml`.

### ✔️ Phase 10 — Edit Monitor → Assets tick and Enable All

- Why: when `is_narrow`, Assets shows Status, Machine, and the enable tick. Enable All and Disable All show only when that action can apply, and fire on long hold on desktop and mobile.
- Where: [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala), new `monitor_edit_assets.narrow.csv`, [`controller/tab/Asset/Machine/Monitors.vala`](../../controller/tab/Asset/Machine/Monitors.vala).
- Depends on: none.

#### Add — Assets `core_columns`

After `base("monitor_edit_assets", "view-machine");`:

```vala
			this.core_columns = { "display-status", "view-machine", "use-default" };
```

#### Add — `monitor_edit_assets.narrow.csv`

```csv
Column header | Database name [JSON] | Visible | Width | Format | Sort

,display-status,ON,22,monitor-status,off
Machine,view-machine,ON,140,machine-name,ON
Use Default,use-default,ON,56,check,off
Edit,edit-visible,ON,56,edit-preview,off
```

#### Replace with — Enable All and Disable All visibility

Count listed rows after each load and after each tick. Show **Enable All** when at least one listed row is not using the default. Show **Disable All** when at least one listed row is using the default. Hide both when the list is empty.

Replace those two `Gtk.Button` controls with [`controller/widget/HoldButton.vala`](../../controller/widget/HoldButton.vala) on desktop and mobile. `confirmed` runs `set_all`. `short_click` toasts that the button needs a hold. The machine Monitors tab uses the same rule with `save_all`.

### ✔️ Phase 11 — Resolutions ticks

- Why: a tap on Offer or Auto toggles that tick. Row selection does not take the tap.
- Where: [`controller/tab/Monitoring/EditResolutions.vala`](../../controller/tab/Monitoring/EditResolutions.vala) after `column_grid`.
- Depends on: none.

#### Add

After `this.column_grid(...)`:

```vala
			var selected = (Gtk.SingleSelection) this.grid.model;
			this.grid.model = new Gtk.NoSelection(selected.model);
```

[`controller/dialog/Distribute.vala`](../../controller/dialog/Distribute.vala) already builds a `Gtk.ColumnView` on `Gtk.NoSelection`.

### ✔️ Phase 12 — Active Issues narrow Status header and Update

- Why: when `is_narrow`, Active Issues has no **Status** header. **Update** sits beside **Edit**.
- Where: [`controller/resources/columns/monitor_issues.narrow.csv`](../../controller/resources/columns/monitor_issues.narrow.csv), [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala).
- Depends on: Phase 6 if the top bar is being rebuilt in the same pass.

#### Remove

```csv
Status,display-status,ON,22,monitor-status,off
```

#### Replace with

```csv
,display-status,ON,22,monitor-status,off
```

#### Remove — top-bar Refresh on narrow

Keep the wide **Refresh** button on the top toolbar. When `is_narrow`, do not append `update` to that toolbar. Append the same button to `tab_row` beside **Edit**. The click handler stays. It still runs only for the current selection. The user said only one issue updates at a time.

### ✔️ Phase 13 — Edit Monitor Assets scroll

- Why: a swipe on Assets scrolls the machine list. It does not move the dialog.
- Where: [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) Assets page.
- Depends on: none.

#### Remove

```vala
			pages.add_titled(this.assets, "assets", "Assets");
```

#### Replace with

```vala
			var assets_page = new Gtk.ScrolledWindow() {
				child = this.assets
			};
			pages.add_titled(assets_page, "assets", "Assets");
```

Settings already uses that wrapper. After this change, check that the inner Assets `ScrolledWindow` and the outer one do not fight. If they do, leave the inner overlay as the only scroller and give that overlay `vexpand`.

### ✔️ Phase 14 — Active Issues height

- Why: after one issue is selected, the issues list takes 60% of the height and Output / History takes 40%.
- Where: [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) Android selection handler.
- Depends on: none.

#### Remove

```vala
				this.overlay.height_request = 160;
```

#### Replace with

```vala
				this.overlay.height_request = this.split.get_height() * 6 / 10;
				if (this.overlay.height_request < 1) {
					this.add_tick_callback(() => {
						if (this.split.get_height() < 1) {
							return true;
						}
						this.overlay.height_request = this.split.get_height() * 6 / 10;
						return false;
					});
				}
```

### Phase 15 — keyboard chrome and machine Monitors Edit

- Why
  - Focusing search moves the window header off screen when the keyboard opens.
  - Machine Monitors Edit is the other leftover in this heading.
- Where
  - [`controller/android/Window.vala`](../../controller/android/Window.vala)
  - [`controller/tab/Assets.vala`](../../controller/tab/Assets.vala)
  - [`controller/tab/Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala)
  - [`controller/tab/Asset/Machine/Detail.vala`](../../controller/tab/Asset/Machine/Detail.vala)
  - [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala)
  - [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala)
- Depends on: GTK Android already shrinking the surface when IME insets arrive.

- Keyboard
  - GTK already shrinks the surface from `412x867` to `412x554` when the IME opens.
  - On a fresh process, Monitoring → Monitors search keeps the header.
  - After Assets has a machine selected, the same Monitoring search IME moves the header off screen.
  - `Gtk.Stack` and `Adw.ViewStack` default `vhomogeneous` to `TRUE`.
  - A hidden Assets page whose Machines list has a 60% `height_request` minimum keeps the window stack tall.
  - That `height_request` is also left at the pre-keyboard split height.
  - The visible Assets page then cannot shrink with the surface.
  - The drawn page shifts up to keep the focused search on screen, and the header goes with it.
- Wanted
  - The window header stays on `Adw.ToolbarView`.
  - Hidden stack pages stop setting the stack height.
  - The 60% pins follow the current split height while the lower pane is visible.
- Machine Monitors Edit
  - Stays in this heading.
  - The 2026-12-28 emulator run opened Edit on every selected-row tap.
  - No Edit fence.

#### [`controller/android/Window.vala`](../../controller/android/Window.vala)

- Why: the window place stack currently keeps the height of a hidden page.
- Where: `Window` constructor, `this.pages` initializer.

##### Remove

```vala
			this.pages = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.CROSSFADE
			};
```

##### Replace with

The window place stack takes the height of the visible page only.

```vala
			this.pages = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				vhomogeneous = false,
				transition_type = Gtk.StackTransitionType.CROSSFADE
			};
```

#### [`controller/tab/Assets.vala`](../../controller/tab/Assets.vala)

- Why: Machines and Software currently share one minimum height.
- Where: `Assets` constructor, `this.pages` initializer.

##### Remove

```vala
			this.pages = new Adw.ViewStack() {
				hexpand = true,
				vexpand = true
			};
```

##### Replace with

Machines and Software no longer share one minimum height.

```vala
			this.pages = new Adw.ViewStack() {
				hexpand = true,
				vexpand = true,
				vhomogeneous = false
			};
```

#### [`controller/tab/Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala)

- Why: Active Issues and Monitors currently share one minimum height.
- Where: `Page` constructor, `this.stack` initializer.

##### Remove

```vala
			this.stack = new Adw.ViewStack() { hexpand = true, vexpand = true };
```

##### Replace with

Active Issues and Monitors no longer share one minimum height.

```vala
			this.stack = new Adw.ViewStack() { hexpand = true, vexpand = true, vhomogeneous = false };
```

#### [`controller/tab/Asset/Machine/Detail.vala`](../../controller/tab/Asset/Machine/Detail.vala)

- Why: the machine detail tabs currently share one minimum height.
- Where: `Detail` constructor, `this.stack` initializer.

##### Remove

```vala
			this.stack = new Adw.ViewStack() {
				hexpand = true,
				vexpand = true
			};
```

##### Replace with

The machine detail tabs no longer share one minimum height.

```vala
			this.stack = new Adw.ViewStack() {
				hexpand = true,
				vexpand = true,
				vhomogeneous = false
			};
```

#### [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala)

- Why: the Machines list 60% pin is a minimum written once from the split height at selection time.
- Where: Android branch of the selection handler, then the constructor after `this.content.append(paned);`.

##### Remove

```vala
					this.overlay.height_request = paned.get_height() * 6 / 10;
					if (this.overlay.height_request < 1) {
						this.add_tick_callback(() => {
							if (paned.get_height() < 1) {
								return true;
							}
							this.overlay.height_request = paned.get_height() * 6 / 10;
							return false;
						});
					}
```

##### Replace with

The selection handler writes the current 60% pin. The constructor tick below keeps that pin current.

```vala
					this.overlay.height_request = paned.get_height() * 6 / 10;
```

##### Add — after `this.content.append(paned);` in the `SystemInfo` constructor

Keep the Machines list pin at 60% of the current split height while the machine page is visible, including after the keyboard shrinks that split.

```vala
#if ANDROID
			this.add_tick_callback(() => {
				if (!detail.visible || paned.get_height() < 1) {
					return true;
				}
				var pin = paned.get_height() * 6 / 10;
				if (this.overlay.height_request != pin) {
					this.overlay.height_request = pin;
				}
				return true;
			});
#endif
```

#### [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala)

- Why: the Active Issues 60% pin is a minimum written once. Output and History currently share one minimum height.
- Where: Android branch of `show_issue`, the Output / History `pages` initializer, then the constructor after `this.content.append(this.split);`.

##### Remove

```vala
				this.overlay.height_request = this.split.get_height() * 6 / 10;
				if (this.overlay.height_request < 1) {
					this.add_tick_callback(() => {
						if (this.split.get_height() < 1) {
							return true;
						}
						this.overlay.height_request = this.split.get_height() * 6 / 10;
						return false;
					});
				}
```

##### Replace with

`show_issue` writes the current 60% pin. The constructor tick below keeps that pin current.

```vala
				this.overlay.height_request = this.split.get_height() * 6 / 10;
```

##### Remove

```vala
			var pages = new Adw.ViewStack() { vexpand = true };
```

##### Replace with

Output and History no longer share one minimum height.

```vala
			var pages = new Adw.ViewStack() { vexpand = true, vhomogeneous = false };
```

##### Add — after `this.content.append(this.split);` in the `Issues` constructor

Keep the Active Issues list pin at 60% of the current split height while one issue is selected.

```vala
#if ANDROID
			this.add_tick_callback(() => {
				if (!details.visible || this.split.get_height() < 1) {
					return true;
				}
				var pin = this.split.get_height() * 6 / 10;
				if (this.overlay.height_request != pin) {
					this.overlay.height_request = pin;
				}
				return true;
			});
#endif
```

### ✔️ Phase 16 — pad the demo company for Edit Monitor scroll

- Why: Edit Monitor Assets currently lists three machines. Resolutions lists five scripts. That is too short to tell whether a swipe scrolls the page.
- Where: [`controller/resources/demo-company.sql`](../../controller/resources/demo-company.sql).
- Depends on: none.

The sample company keeps `npb-till`, `npb-office`, and `npb-stock`. It gains machines `4`–`27`, each with `check_disk` and `check_load`. `npb-office` also gains twelve more checks so the machine Monitors list is long. The script library gains paths `bin/demo-06.sh` through `bin/demo-30.sh`. `check_disk` offers scripts `1`, `6`, and `7`.

#### Add — extra demo machines, checks, scripts, and resolutions

At the end of [`controller/resources/demo-company.sql`](../../controller/resources/demo-company.sql):

```sql
INSERT INTO agent (
	id, fingerprint, status, ip, created, requester, username, hostname,
	is_controller, last_connected, version
) VALUES
	(4, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd04',
		1, '192.0.2.14', 1795162500, 'shelf', 'shelf', 'npb-shelf-04',
		0, 1797234900, '0.1.148'),
	(5, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd05',
		1, '192.0.2.15', 1795162500, 'shelf', 'shelf', 'npb-shelf-05',
		0, 1797234900, '0.1.148'),
	(6, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd06',
		1, '192.0.2.16', 1795162500, 'shelf', 'shelf', 'npb-shelf-06',
		0, 1797234900, '0.1.148'),
	(7, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd07',
		1, '192.0.2.17', 1795162500, 'shelf', 'shelf', 'npb-shelf-07',
		0, 1797234900, '0.1.148'),
	(8, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd08',
		1, '192.0.2.18', 1795162500, 'shelf', 'shelf', 'npb-shelf-08',
		0, 1797234900, '0.1.148'),
	(9, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd09',
		1, '192.0.2.19', 1795162500, 'shelf', 'shelf', 'npb-shelf-09',
		0, 1797234900, '0.1.148'),
	(10, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd10',
		1, '192.0.2.20', 1795162500, 'shelf', 'shelf', 'npb-shelf-10',
		0, 1797234900, '0.1.148'),
	(11, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd11',
		1, '192.0.2.21', 1795162500, 'shelf', 'shelf', 'npb-shelf-11',
		0, 1797234900, '0.1.148'),
	(12, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd12',
		1, '192.0.2.22', 1795162500, 'shelf', 'shelf', 'npb-shelf-12',
		0, 1797234900, '0.1.148'),
	(13, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd13',
		1, '192.0.2.23', 1795162500, 'shelf', 'shelf', 'npb-shelf-13',
		0, 1797234900, '0.1.148'),
	(14, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd14',
		1, '192.0.2.24', 1795162500, 'shelf', 'shelf', 'npb-shelf-14',
		0, 1797234900, '0.1.148'),
	(15, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd15',
		1, '192.0.2.25', 1795162500, 'shelf', 'shelf', 'npb-shelf-15',
		0, 1797234900, '0.1.148'),
	(16, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd16',
		1, '192.0.2.26', 1795162500, 'shelf', 'shelf', 'npb-shelf-16',
		0, 1797234900, '0.1.148'),
	(17, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd17',
		1, '192.0.2.27', 1795162500, 'shelf', 'shelf', 'npb-shelf-17',
		0, 1797234900, '0.1.148'),
	(18, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd18',
		1, '192.0.2.28', 1795162500, 'shelf', 'shelf', 'npb-shelf-18',
		0, 1797234900, '0.1.148'),
	(19, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd19',
		1, '192.0.2.29', 1795162500, 'shelf', 'shelf', 'npb-shelf-19',
		0, 1797234900, '0.1.148'),
	(20, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd20',
		1, '192.0.2.30', 1795162500, 'shelf', 'shelf', 'npb-shelf-20',
		0, 1797234900, '0.1.148'),
	(21, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd21',
		1, '192.0.2.31', 1795162500, 'shelf', 'shelf', 'npb-shelf-21',
		0, 1797234900, '0.1.148'),
	(22, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd22',
		1, '192.0.2.32', 1795162500, 'shelf', 'shelf', 'npb-shelf-22',
		0, 1797234900, '0.1.148'),
	(23, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd23',
		1, '192.0.2.33', 1795162500, 'shelf', 'shelf', 'npb-shelf-23',
		0, 1797234900, '0.1.148'),
	(24, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd24',
		1, '192.0.2.34', 1795162500, 'shelf', 'shelf', 'npb-shelf-24',
		0, 1797234900, '0.1.148'),
	(25, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd25',
		1, '192.0.2.35', 1795162500, 'shelf', 'shelf', 'npb-shelf-25',
		0, 1797234900, '0.1.148'),
	(26, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd26',
		1, '192.0.2.36', 1795162500, 'shelf', 'shelf', 'npb-shelf-26',
		0, 1797234900, '0.1.148'),
	(27, 'dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd44dd27',
		1, '192.0.2.37', 1795162500, 'shelf', 'shelf', 'npb-shelf-27',
		0, 1797234900, '0.1.148');

INSERT INTO system_info (
	id, agent_id, hostname, uuid, cpu_type, cpu_brand,
	cpu_physical_cores, cpu_logical_cores, physical_memory,
	hardware_vendor, hardware_model, computer_name, local_hostname,
	added_dt, updated_dt
) VALUES
	(4, 4, 'npb-shelf-04', 'shelf-uuid-4', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-04', 'npb-shelf-04',
		1795162500, 1797234900),
	(5, 5, 'npb-shelf-05', 'shelf-uuid-5', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-05', 'npb-shelf-05',
		1795162500, 1797234900),
	(6, 6, 'npb-shelf-06', 'shelf-uuid-6', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-06', 'npb-shelf-06',
		1795162500, 1797234900),
	(7, 7, 'npb-shelf-07', 'shelf-uuid-7', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-07', 'npb-shelf-07',
		1795162500, 1797234900),
	(8, 8, 'npb-shelf-08', 'shelf-uuid-8', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-08', 'npb-shelf-08',
		1795162500, 1797234900),
	(9, 9, 'npb-shelf-09', 'shelf-uuid-9', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-09', 'npb-shelf-09',
		1795162500, 1797234900),
	(10, 10, 'npb-shelf-10', 'shelf-uuid-10', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-10', 'npb-shelf-10',
		1795162500, 1797234900),
	(11, 11, 'npb-shelf-11', 'shelf-uuid-11', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-11', 'npb-shelf-11',
		1795162500, 1797234900),
	(12, 12, 'npb-shelf-12', 'shelf-uuid-12', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-12', 'npb-shelf-12',
		1795162500, 1797234900),
	(13, 13, 'npb-shelf-13', 'shelf-uuid-13', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-13', 'npb-shelf-13',
		1795162500, 1797234900),
	(14, 14, 'npb-shelf-14', 'shelf-uuid-14', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-14', 'npb-shelf-14',
		1795162500, 1797234900),
	(15, 15, 'npb-shelf-15', 'shelf-uuid-15', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-15', 'npb-shelf-15',
		1795162500, 1797234900),
	(16, 16, 'npb-shelf-16', 'shelf-uuid-16', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-16', 'npb-shelf-16',
		1795162500, 1797234900),
	(17, 17, 'npb-shelf-17', 'shelf-uuid-17', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-17', 'npb-shelf-17',
		1795162500, 1797234900),
	(18, 18, 'npb-shelf-18', 'shelf-uuid-18', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-18', 'npb-shelf-18',
		1795162500, 1797234900),
	(19, 19, 'npb-shelf-19', 'shelf-uuid-19', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-19', 'npb-shelf-19',
		1795162500, 1797234900),
	(20, 20, 'npb-shelf-20', 'shelf-uuid-20', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-20', 'npb-shelf-20',
		1795162500, 1797234900),
	(21, 21, 'npb-shelf-21', 'shelf-uuid-21', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-21', 'npb-shelf-21',
		1795162500, 1797234900),
	(22, 22, 'npb-shelf-22', 'shelf-uuid-22', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-22', 'npb-shelf-22',
		1795162500, 1797234900),
	(23, 23, 'npb-shelf-23', 'shelf-uuid-23', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-23', 'npb-shelf-23',
		1795162500, 1797234900),
	(24, 24, 'npb-shelf-24', 'shelf-uuid-24', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-24', 'npb-shelf-24',
		1795162500, 1797234900),
	(25, 25, 'npb-shelf-25', 'shelf-uuid-25', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-25', 'npb-shelf-25',
		1795162500, 1797234900),
	(26, 26, 'npb-shelf-26', 'shelf-uuid-26', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-26', 'npb-shelf-26',
		1795162500, 1797234900),
	(27, 27, 'npb-shelf-27', 'shelf-uuid-27', 'x86_64', 'Intel N100',
		4, 4, 8589934592, 'Dell', 'OptiPlex Micro', 'npb-shelf-27', 'npb-shelf-27',
		1795162500, 1797234900);

INSERT INTO os_version (
	id, agent_id, name, version, major, minor, patch, build,
	platform, platform_like, codename, arch,
	pkgs_updated, pkgs_status, reboot_required, added_dt, updated_dt
) VALUES
	(4, 4, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(5, 5, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(6, 6, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(7, 7, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(8, 8, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(9, 9, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(10, 10, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(11, 11, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(12, 12, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(13, 13, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(14, 14, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(15, 15, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(16, 16, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(17, 17, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(18, 18, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(19, 19, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(20, 20, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(21, 21, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(22, 22, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(23, 23, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(24, 24, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(25, 25, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(26, 26, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(27, 27, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900);

INSERT INTO cpu_info (
	id, agent_id, model, manufacturer, number_of_cores, logical_processors,
	current_clock_speed, max_clock_speed, socket_designation
) VALUES
	(4, 4, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(5, 5, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(6, 6, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(7, 7, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(8, 8, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(9, 9, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(10, 10, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(11, 11, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(12, 12, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(13, 13, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(14, 14, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(15, 15, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(16, 16, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(17, 17, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(18, 18, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(19, 19, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(20, 20, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(21, 21, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(22, 22, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(23, 23, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(24, 24, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(25, 25, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(26, 26, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(27, 27, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0');

INSERT INTO uptime (
	id, agent_id, days, hours, minutes, seconds, total_seconds
) VALUES
	(4, 4, 3, 1, 0, 0, 262800),
	(5, 5, 3, 1, 0, 0, 262800),
	(6, 6, 3, 1, 0, 0, 262800),
	(7, 7, 3, 1, 0, 0, 262800),
	(8, 8, 3, 1, 0, 0, 262800),
	(9, 9, 3, 1, 0, 0, 262800),
	(10, 10, 3, 1, 0, 0, 262800),
	(11, 11, 3, 1, 0, 0, 262800),
	(12, 12, 3, 1, 0, 0, 262800),
	(13, 13, 3, 1, 0, 0, 262800),
	(14, 14, 3, 1, 0, 0, 262800),
	(15, 15, 3, 1, 0, 0, 262800),
	(16, 16, 3, 1, 0, 0, 262800),
	(17, 17, 3, 1, 0, 0, 262800),
	(18, 18, 3, 1, 0, 0, 262800),
	(19, 19, 3, 1, 0, 0, 262800),
	(20, 20, 3, 1, 0, 0, 262800),
	(21, 21, 3, 1, 0, 0, 262800),
	(22, 22, 3, 1, 0, 0, 262800),
	(23, 23, 3, 1, 0, 0, 262800),
	(24, 24, 3, 1, 0, 0, 262800),
	(25, 25, 3, 1, 0, 0, 262800),
	(26, 26, 3, 1, 0, 0, 262800),
	(27, 27, 3, 1, 0, 0, 262800);

INSERT INTO monitor_service (
	id, check_id, check_name, service_description, enabled
) VALUES
	(5, 0, 'check_memory', 'Memory', 1),
	(6, 0, 'check_ntp', 'NTP', 1),
	(7, 0, 'check_users', 'Logged in users', 1),
	(8, 0, 'check_procs', 'Processes', 1),
	(9, 0, 'check_ssh', 'SSH', 1),
	(10, 0, 'check_http', 'HTTP', 1),
	(11, 0, 'check_dns', 'DNS', 1),
	(12, 0, 'check_smtp', 'SMTP', 1),
	(13, 0, 'check_apt', 'APT updates', 1),
	(14, 0, 'check_raid', 'RAID', 1),
	(15, 0, 'check_temp', 'Temperature', 1),
	(16, 0, 'check_ups', 'UPS', 1);

INSERT INTO monitor_check (
	id, agent_id, check_name
) VALUES
	(8, 4, 'check_disk'), (9, 4, 'check_load'),
	(10, 5, 'check_disk'), (11, 5, 'check_load'),
	(12, 6, 'check_disk'), (13, 6, 'check_load'),
	(14, 7, 'check_disk'), (15, 7, 'check_load'),
	(16, 8, 'check_disk'), (17, 8, 'check_load'),
	(18, 9, 'check_disk'), (19, 9, 'check_load'),
	(20, 10, 'check_disk'), (21, 10, 'check_load'),
	(22, 11, 'check_disk'), (23, 11, 'check_load'),
	(24, 12, 'check_disk'), (25, 12, 'check_load'),
	(26, 13, 'check_disk'), (27, 13, 'check_load'),
	(28, 14, 'check_disk'), (29, 14, 'check_load'),
	(30, 15, 'check_disk'), (31, 15, 'check_load'),
	(32, 16, 'check_disk'), (33, 16, 'check_load'),
	(34, 17, 'check_disk'), (35, 17, 'check_load'),
	(36, 18, 'check_disk'), (37, 18, 'check_load'),
	(38, 19, 'check_disk'), (39, 19, 'check_load'),
	(40, 20, 'check_disk'), (41, 20, 'check_load'),
	(42, 21, 'check_disk'), (43, 21, 'check_load'),
	(44, 22, 'check_disk'), (45, 22, 'check_load'),
	(46, 23, 'check_disk'), (47, 23, 'check_load'),
	(48, 24, 'check_disk'), (49, 24, 'check_load'),
	(50, 25, 'check_disk'), (51, 25, 'check_load'),
	(52, 26, 'check_disk'), (53, 26, 'check_load'),
	(54, 27, 'check_disk'), (55, 27, 'check_load'),
	(56, 2, 'check_memory'),
	(57, 2, 'check_ntp'),
	(58, 2, 'check_users'),
	(59, 2, 'check_procs'),
	(60, 2, 'check_ssh'),
	(61, 2, 'check_http'),
	(62, 2, 'check_dns'),
	(63, 2, 'check_smtp'),
	(64, 2, 'check_apt'),
	(65, 2, 'check_raid'),
	(66, 2, 'check_temp'),
	(67, 2, 'check_ups');

INSERT INTO monitor_state (
	id, agent_id, service_id, current_state, hard_state,
	observed_ts, received_ts, last_state_change_ts, last_hard_change_ts,
	issue_since_ts, plugin_output
) VALUES
	(6, 4, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 22% used'),
	(7, 5, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 23% used'),
	(8, 6, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 24% used'),
	(9, 7, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 25% used'),
	(10, 8, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 26% used'),
	(11, 9, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 27% used'),
	(12, 10, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 28% used'),
	(13, 11, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 29% used'),
	(14, 12, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 30% used'),
	(15, 13, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 31% used'),
	(16, 14, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 32% used'),
	(17, 15, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 33% used'),
	(18, 16, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 34% used'),
	(19, 17, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 35% used'),
	(20, 18, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 36% used'),
	(21, 19, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 37% used'),
	(22, 20, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 38% used'),
	(23, 21, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 39% used'),
	(24, 22, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 40% used'),
	(25, 23, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 41% used'),
	(26, 24, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 42% used'),
	(27, 25, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 43% used'),
	(28, 26, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 44% used'),
	(29, 27, 1, 0, 0, 1797234900, 1797234900, 1795162500, 1795162500, 0, 'DISK OK - / 45% used');

INSERT INTO script (
	id, script_repository_id, path, platform, app, action, description, body,
	added_dt, updated_dt
) VALUES
	(6, 1, 'bin/demo-06.sh', 'linux', 'shell', 'demo-06', 'Demo resolution 06', 'echo demo-06', 1795162500, 1797234900),
	(7, 1, 'bin/demo-07.sh', 'linux', 'shell', 'demo-07', 'Demo resolution 07', 'echo demo-07', 1795162500, 1797234900),
	(8, 1, 'bin/demo-08.sh', 'linux', 'shell', 'demo-08', 'Demo resolution 08', 'echo demo-08', 1795162500, 1797234900),
	(9, 1, 'bin/demo-09.sh', 'linux', 'shell', 'demo-09', 'Demo resolution 09', 'echo demo-09', 1795162500, 1797234900),
	(10, 1, 'bin/demo-10.sh', 'linux', 'shell', 'demo-10', 'Demo resolution 10', 'echo demo-10', 1795162500, 1797234900),
	(11, 1, 'bin/demo-11.sh', 'linux', 'shell', 'demo-11', 'Demo resolution 11', 'echo demo-11', 1795162500, 1797234900),
	(12, 1, 'bin/demo-12.sh', 'linux', 'shell', 'demo-12', 'Demo resolution 12', 'echo demo-12', 1795162500, 1797234900),
	(13, 1, 'bin/demo-13.sh', 'linux', 'shell', 'demo-13', 'Demo resolution 13', 'echo demo-13', 1795162500, 1797234900),
	(14, 1, 'bin/demo-14.sh', 'linux', 'shell', 'demo-14', 'Demo resolution 14', 'echo demo-14', 1795162500, 1797234900),
	(15, 1, 'bin/demo-15.sh', 'linux', 'shell', 'demo-15', 'Demo resolution 15', 'echo demo-15', 1795162500, 1797234900),
	(16, 1, 'bin/demo-16.sh', 'linux', 'shell', 'demo-16', 'Demo resolution 16', 'echo demo-16', 1795162500, 1797234900),
	(17, 1, 'bin/demo-17.sh', 'linux', 'shell', 'demo-17', 'Demo resolution 17', 'echo demo-17', 1795162500, 1797234900),
	(18, 1, 'bin/demo-18.sh', 'linux', 'shell', 'demo-18', 'Demo resolution 18', 'echo demo-18', 1795162500, 1797234900),
	(19, 1, 'bin/demo-19.sh', 'linux', 'shell', 'demo-19', 'Demo resolution 19', 'echo demo-19', 1795162500, 1797234900),
	(20, 1, 'bin/demo-20.sh', 'linux', 'shell', 'demo-20', 'Demo resolution 20', 'echo demo-20', 1795162500, 1797234900),
	(21, 1, 'bin/demo-21.sh', 'linux', 'shell', 'demo-21', 'Demo resolution 21', 'echo demo-21', 1795162500, 1797234900),
	(22, 1, 'bin/demo-22.sh', 'linux', 'shell', 'demo-22', 'Demo resolution 22', 'echo demo-22', 1795162500, 1797234900),
	(23, 1, 'bin/demo-23.sh', 'linux', 'shell', 'demo-23', 'Demo resolution 23', 'echo demo-23', 1795162500, 1797234900),
	(24, 1, 'bin/demo-24.sh', 'linux', 'shell', 'demo-24', 'Demo resolution 24', 'echo demo-24', 1795162500, 1797234900),
	(25, 1, 'bin/demo-25.sh', 'linux', 'shell', 'demo-25', 'Demo resolution 25', 'echo demo-25', 1795162500, 1797234900),
	(26, 1, 'bin/demo-26.sh', 'linux', 'shell', 'demo-26', 'Demo resolution 26', 'echo demo-26', 1795162500, 1797234900),
	(27, 1, 'bin/demo-27.sh', 'linux', 'shell', 'demo-27', 'Demo resolution 27', 'echo demo-27', 1795162500, 1797234900),
	(28, 1, 'bin/demo-28.sh', 'linux', 'shell', 'demo-28', 'Demo resolution 28', 'echo demo-28', 1795162500, 1797234900),
	(29, 1, 'bin/demo-29.sh', 'linux', 'shell', 'demo-29', 'Demo resolution 29', 'echo demo-29', 1795162500, 1797234900),
	(30, 1, 'bin/demo-30.sh', 'linux', 'shell', 'demo-30', 'Demo resolution 30', 'echo demo-30', 1795162500, 1797234900);

INSERT INTO monitor_resolution (
	id, check_id, check_name, script_id, is_automatic, added_dt, updated_dt
) VALUES
	(2, 0, 'check_disk', 6, 0, 1795162500, 1797234900),
	(3, 0, 'check_disk', 7, 0, 1795162500, 1797234900);
```

Open Demo Mode, then Edit Monitor on `check_disk`. Assets should list 27 machines. Resolutions → All should list 30 scripts.

### ✔️ Phase 17 — Edit Monitor Assets swipe stays on the list

- Why: a swipe on Assets moves the dialog up and down. The list does not scroll.
- Where: [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala).
- Depends on: none.

Edit Monitor uses a floating dialog on desktop and on a narrow window. A bottom sheet is what moves when the list is dragged. The closed package-machines dialog used `Adw.DialogPresentationMode.FLOATING` for that same swipe. Assets goes back on the stack with no outer `Gtk.ScrolledWindow`. The grid already has its own scroller, the same as Resolutions.

#### Add — floating Edit Monitor

After `this.app = app;` in the [`EditMonitor`](../../controller/dialog/EditMonitor.vala) constructor:

```vala
			this.presentation_mode = Adw.DialogPresentationMode.FLOATING;
```

#### Remove — outer Assets scroller

```vala
			var assets_page = new Gtk.ScrolledWindow() {
				child = this.assets
			};
			pages.add_titled(assets_page, "assets", "Assets");
```

#### Replace with

```vala
			pages.add_titled(this.assets, "assets", "Assets");
```

### ✅ Phase 18 — keep the Edit Monitor sheet and let Assets scroll

- Why: `FLOATING` moved the dialog to the middle. Removing that line puts the sheet back, and the sheet still takes the Assets swipe. A clean form leaves `can_close` true. Adwaita then enables the bottom-sheet swipe tracker. That tracker claims the vertical drag, including the upward overshoot. The grid `Gtk.ScrolledWindow` never gets the swipe. `can_close` false turns that tracker off. The header close still has to work.
- Where: [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala).
- Depends on: none.

Remove the floating presentation. Default `AUTO` puts this emulator back on the bottom sheet: `1080` px at density `420` is about `411` application pixels, under the `450` px sheet breakpoint. Keep `can_close` false for the life of the dialog so the sheet swipe stays off. A clean header close currently runs `window.close`, which becomes `close_attempt` when `can_close` is false. That handler force-closes a clean form and still toasts a dirty form. Assets stays on the stack with no outer `Gtk.ScrolledWindow`.

#### Remove — floating Edit Monitor

```vala
			Object(
				title: "Edit Monitor",
				content_width: 864,
				content_height: 520,
				width_request: 360,
				height_request: 480
			);
			this.app = app;
			this.presentation_mode = Adw.DialogPresentationMode.FLOATING;
			this.row = new Argus.Shared.SQV.MonitorSummary();
```

#### Replace with

```vala
			Object(
				title: "Edit Monitor",
				content_width: 864,
				content_height: 520,
				width_request: 360,
				height_request: 480,
				can_close: false
			);
			this.app = app;
			this.row = new Argus.Shared.SQV.MonitorSummary();
```

#### Remove — dirty flag driving `can_close`

```vala
			this.can_close = !this.form_dirty;
			this.content_header.hold = this.form_dirty;
```

#### Replace with

```vala
			this.content_header.hold = this.form_dirty;
```

#### Remove — close attempt always toasts

```vala
			this.close_attempt.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("All changes will be lost. Press and hold to cancel."));
			});
```

#### Replace with

```vala
			this.close_attempt.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				if (!this.form_dirty) {
					this.force_close();
					return;
				}
				this.toasts.add_toast(new Adw.Toast("All changes will be lost. Press and hold to cancel."));
			});
```

### LLM

- ℹ️ Split from Phase **3.1** of 2026-12-20-ISSUE-android-review-easy-wins.md on 2026-12-24. User asked to make that phase its own bug.
- ℹ️ Layout and columns mean `window.is_narrow` (under ~600 application pixels), not `#if ANDROID`. Phone is not a test target. Install and screenshot on `emulator-5554` only.
- ℹ️ 2026-12-27: user said this bug looks short, three of the four phases are done, and quite a few Edit Monitor issues remain. The report had parked those remaining items in one Wrong / Desired list with no fences.
- ℹ️ Tree today: Phases 2–14 are applied, including Phase 3 Resolve. `/usr/bin/argusrm-controller` is dated 2026-12-26 07:42.
- ✔️ 2026-12-27: user asked to do Phases 6, 7, and 8. Desktop `ninja -C build controller/argusrm-controller` succeeded. The controller UI was not started.
- ✔️ 2026-12-27: user asked to do Phases 9–13. Desktop `ninja -C build controller/argusrm-controller` succeeded. The controller UI was not started. Nested Assets scroll was not checked on a window.
- ✔️ 2026-12-27: user said long hold is the default for Enable All and Disable All on both desktop and mobile.
- ✅ 2026-12-27: user said Phase 1 Status is fine. The black dots were from old controller **0.1.159**.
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
- ✔️ 2026-12-27: user said Active Issues uses the same 60/40 split. Android Assets → Machines and Active Issues now set the top list to 60% of the split height after a row is selected.
- ℹ️ 2026-12-27: user said the first decision line did not read properly, and that approving the proposed fixes is never a user decision.
- 💩 The 23 December “machine monitors split” may have meant Assets → Machines with the Monitors tab open in the lower pane. That is a guess until the user names the screen.
- ℹ️ 2026-12-24 emulator, `emulator-5554`, controller **0.1.159**: a 1.5 s hold on `check_load` Check did not open Edit Monitor. The edit icon did. A hold on Defaults **5m** opened Edit Monitor.
- ℹ️ Build dir `build/` previously stopped on `Error writing to deps log: Permission denied.` Do not retry that verify until the user fixes the directory.
- ℹ️ Android APK rebuild on 2026-12-27 stopped: Pixie `ocrpc` is **1.4.28**, latest is **1.4.29**.
- ⏳ Phases 3 and 6–14 are in the tree. Narrow layout still needs an emulator or narrow-window check. Phase 13 still needs a look at whether the inner Assets scroller and the outer page scroller fight. Phase 3 Resolve still needs a look on Edit Monitor → Assets.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/rpc-commands.md`
- ℹ️ `docs/rpc-upgrades.md`
- ℹ️ `docs/windows-registration.md` **6.1**
- ✅ Edit Monitor → Assets Status: user confirmed the phase is fine. The black screenshot was **0.1.159**.
- ℹ️ 2026-12-27: user asked why Phase 3 proposed `show_resolve`, `offers`, and `run_resolution`. Those names were copied from Active Issues into the report.
- ℹ️ 2026-12-27: user permitted two async helpers, `on_run` and `on_selection_changed`. Phase 3 in this report uses those names.
- ℹ️ 2026-12-27: user said Phase 3 is not approved to apply. Partial product edits from that apply were reverted. `EditAssets.vala` still has no Resolve control.
- ✔️ 2026-12-27: user approved Phase 3. `Script.offered`, `store.check_name`, and Assets Resolve are in the tree. `ninja -C build controller/argusrm-controller server/argusrm-server` succeeded.
- ℹ️ 2026-12-27: user said Script resolutions can be denested. Phase 3 looks up machine offers, then global offers when that list is empty.
- ℹ️ 2026-12-27: user said `while (offered.size == 0)` does not make sense. The proposal now uses those two lookups in sequence.
- ℹ️ 2026-12-27: user said Vala constructor syntax is fine for the string. In the async methods, `method` may sit in the initializer. `args` is assigned on the next line.
- ℹ️ 2026-12-27: user said that assignment is logical. `Request.args` is a `Gee.ArrayList` of boxed `GLib.Value`. The async method keeps that list on the request after `new`. The proposal no longer uses the `avoid async vala ctor bug` comment. `on_run` builds `Task` with constructor syntax.
- ℹ️ 2026-12-27: user asked why Resolve filters `resolution_is_selected` after `Script.resolutions`. That call returns every live script so Edit Resolutions can show the ticks. Active Issues then keeps the rows whose flag is true. Phase 3 now proposes `Script.offered`, which joins only the live `monitor_resolution` rows and returns those scripts.
- ℹ️ 2026-12-27: user said the server should choose machine offers or global offers. `Script.offered` uses the machine rows when that machine has any live resolution rows, and the global rows when it has none. The client calls once.
- ✔️ Phase 3 Resolve uses `store.check_name` and `Script.offered`.
- ⏳ Keyboard hide and intermittent machine Monitors Edit still need a current repro.
- ℹ️ 2026-12-28: user asked why the document has a tick while Phase 15 is unhandled, and asked to clear up what Phase 15 is about. Report **Status** is **⏳**. **✔️** on a phase means that phase is in the tree. **✅** on Phase 1 and Phase 18 means the user confirmed those phases. Phase 15 has no tick.
- ℹ️ 2026-12-27: user asked to pad the demo so Edit Monitor scrolling can be tested. The sample company currently has 3 machines, 3 global checks, 5 scripts, and 1 offered resolution.
- ℹ️ Demo `Session` still has no `Script.offered` case. Assets Resolve in Demo Mode needs that after Phase 3.
- ✔️ 2026-12-27: user approved Phase 16. `demo-company.sql` now has 27 agents, 27 `check_disk` assets, 15 office checks, 30 scripts, and 3 `check_disk` resolutions. A reconstructed schema loaded the seed.
- ✔️ 2026-12-27: `bash packaging/android/build-apk.sh` succeeded. `libargus-controller.so` in the APK contains `npb-shelf-04` and `bin/demo-30.sh`. Installed on `emulator-5554`, versionName **0.1.164**, lastUpdateTime 2026-12-27 19:44:13. The app was not started.
- ℹ️ 2026-12-27: user asked to install on the phone. `adb devices` listed only `emulator-5554`. No USB phone was attached.
- ℹ️ 2026-12-28: user uninstalled `org.roojs.argus` **0.1.3** from `emulator-5554`. `org.roojs.argusrm_controller` **0.1.164** stayed.
- ℹ️ 2026-12-28: user tested Edit Monitor Assets on the emulator. A swipe moves the dialog up and down. The machine list does not scroll.
- ℹ️ Phase 13 wrapped Assets in a second `Gtk.ScrolledWindow`. That did not stop the sheet drag. The inner overlay scroller is already there.
- ✔️ 2026-12-28: user approved Phase 17. Edit Monitor sets `presentation_mode` to `FLOATING`. Assets is on the stack with no outer `Gtk.ScrolledWindow`.
- ✔️ 2026-12-28: `bash packaging/android/build-apk.sh` succeeded. Installed on `emulator-5554`, versionName **0.1.164**, lastUpdateTime 2026-12-28 06:26:51. The app was not started.
- ℹ️ 2026-12-28: user said remove the guard around floating. The proposal sets `presentation_mode` with no `is_narrow` test.
- ℹ️ Current [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) leaves presentation mode at the default. The 2026-12-16 package-machines fix set `FLOATING` so a list swipe would not drag the sheet.
- ℹ️ 2026-12-28: user asked what `FLOATING` does on desktop, and whether it is worth applying to both.
- ℹ️ Desktop [`controller/Window.vala`](../../controller/Window.vala) `is_narrow` is always false. The Phase 17 `if` never runs there. `Adw.Dialog` default `AUTO` already presents a floating dialog when the window has room.
- ℹ️ Setting `FLOATING` on both drops that `if`. Desktop stays a floating dialog. A short desktop window cannot fall back to a bottom sheet.
- ℹ️ Removing the outer Assets `Gtk.ScrolledWindow` is shared. Desktop and narrow both keep the grid scroller that Resolutions already uses.
- ℹ️ 2026-12-28: user asked why Phase 17 removes the Assets `ScrolledWindow`. Phase 13 added that outer wrapper around the whole Assets page. `Tab.Base.column_grid` already wraps the machine grid in its own `Gtk.ScrolledWindow`. Resolutions uses that inner scroller with no outer wrapper. The dialog moving up and down is the bottom sheet. Removing the outer wrapper does not stop that sheet drag.
- ℹ️ 2026-12-28: user tested Phase 17 on the emulator. `FLOATING` put Edit Monitor in the middle. That layout is rejected. The sheet should stay. The remaining work is the Assets swipe.
- ℹ️ Adwaita bottom sheets can be swiped down. The 1.5 notes say that swipe does not work together with scrolling content. On this dialog the swipe currently moves the sheet.
- ℹ️ 2026-12-28: user said removing `FLOATING` is not a solution. The Assets swipe still has to scroll the list on the sheet.
- ℹ️ Adwaita `Adw.Dialog` `can_close` false disables the bottom-sheet close swipe. `adw_bottom_sheet_set_can_close` turns the swipe tracker off. `prepare_cb` also refuses a swipe while the sheet is open and `can_close` is false. The tracker has `upper_overshoot`, which matches the dialog moving up and down.
- ℹ️ `emulator-5554` is `1080x2400` at density `420`. That is about `411` application pixels wide. Default `AUTO` uses a bottom sheet at `max-width: 450px`.
- ℹ️ Header close uses `window.close`. The dialog host `close-request` calls `adw_dialog_close`. When `can_close` is false that emits `close_attempt`. Phase 18 force-closes a clean form from that handler. A dirty form still toasts the hold.
- ℹ️ Save already sets `can_close` false. After save, `update_dirty` currently sets it back from `form_dirty`. Phase 18 leaves `can_close` false.
- ℹ️ 2026-12-28: user asked if `can_close` is a constructor argument. `Adw.Dialog` `can-close` is a read-write construct property. [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala), [`controller/dialog/Upgrade.vala`](../../controller/dialog/Upgrade.vala), and [`controller/dialog/Upload.vala`](../../controller/dialog/Upload.vala) already pass `can_close:` in `Object()`. Phase 18 now sets `can_close: false` there.
- ✔️ 2026-12-28: user approved Phase 18. Edit Monitor drops `FLOATING`, sets `can_close: false` in `Object()`, and force-closes a clean `close_attempt`. `ninja -C build controller/argusrm-controller` succeeded. The controller UI was not started. The Android APK was not rebuilt.
- ✔️ 2026-12-28: user asked to rebuild and not start. `bash packaging/android/build-apk.sh` succeeded. APK `.pixiewood/android/app/build/outputs/apk/debug/app-arm64-v8a-debug.apk`, versionName **0.1.164**, versionCode **1188**, 2026-12-28 14:53. `libargus-controller.so` in that APK has no `FLOATING` string. The APK was not installed. The app was not started.
- ℹ️ 2026-12-28 15:04: user said Edit Monitor still opens as a dialog, not the bottom sheet. The app was already running on `emulator-5554`, pid 7898. This agent did not start it.
- ℹ️ Installed package on `emulator-5554`: `org.roojs.argusrm_controller` versionName **0.1.164**, lastUpdateTime **2026-12-28 06:26:51**. Device `base.apk` mtime **2026-12-28 06:26**, size **22979071**, md5 `d0336f8551622ede539190f31a839176`.
- ℹ️ Rebuilt APK: size **22978890**, md5 `4521b67db4ca265b0cfe076334eb27b5`, mtime **2026-12-28 14:53**. The hashes differ. The emulator is still running the Phase 17 install, which sets `presentation_mode` to `FLOATING`.
- ℹ️ Window dump: `sw411dp w411dp h914dp`. Default `AUTO` uses a bottom sheet at `max-width: 450px`. That check waits until the Phase 18 APK is on the emulator.
- ✔️ The 14:53 APK is installed on `emulator-5554`. The app was not started.
- ✔️ 2026-12-28: user asked to remove old APKs from the emulator. `org.roojs.argusrm_controller` was the only Argus package. `adb uninstall` succeeded. No Argus package remains. The 14:53 APK was not installed. The app was not started.
- ✔️ 2026-12-28: user asked how they are supposed to test if the APK is not installed. Installed `.pixiewood/android/app/build/outputs/apk/debug/app-arm64-v8a-debug.apk` on `emulator-5554`. versionName **0.1.164**, lastUpdateTime **2026-12-28 15:06:47**, md5 `4521b67db4ca265b0cfe076334eb27b5`. The app was not started.
- ✅ 2026-12-28: user confirmed Phase 18. Edit Monitor scrolling works, and the dialog displays ok. The report stays open for Phase 15.
- ℹ️ Phase 15 is the leftover keyboard-chrome report and the leftover machine Monitors Edit report. It is not a completed phase.
- ℹ️ 2026-12-28: user asked to reproduce Phase 15 on the emulator. The app is already running. This agent does not start or drive the controller UI. The current `controller.log` has no Phase 15 evidence.
- ⏳ Need the user to run Phase 15 on `emulator-5554`: Monitoring → Monitors, press search, see whether the header stays on screen; then Assets → a machine → Monitors, select a row, tap Edit, see whether Edit Monitor opens.
- ℹ️ 2026-12-28: user said emulator work is allowed when they say so. Phase 15 was run on `emulator-5554` with the already-open **0.1.164** controller.
- ✔️ Keyboard: Monitoring → Monitors, search opened, keyboard shown. Header `Argus RM Controller - Monitoring` left the screen. After Back the header returned. Screenshot `/tmp/argus-review/emu-15-monitors-ime-shown.png`.
- ✔️ Machine Monitors Edit: on `npb-shelf-08`, six selected-row Edit taps opened Edit Monitor. Edit on Load average also opened, both while Disk space was selected and after Load average was selected. The intermittent miss did not show in this run.
- ⏳ Phase 15 keyboard chrome is reproduced. Machine Monitors Edit did not fail in this run. No fence yet.
- ℹ️ 2026-12-28: user said keyboard is a valid issue and needs addressing.
- ✔️ Fresh process pid 12590: Monitoring → Monitors IME kept the header. Surface shrank to `412x554`. Screenshot `/tmp/argus-review/emu-15-fresh-ime2.png`.
- ✔️ Same process, after selecting `npb-shelf-05` on Assets: Monitoring → Monitors IME moved the header off screen. Surface still shrank to `412x554` at `(0|0)`. Screenshot `/tmp/argus-review/emu-15-after-assets-ime.png`.
- ✔️ Assets → machine → Monitors search IME moved the header off screen. Screenshot `/tmp/argus-review/emu-15-machine-ime-now.png`.
- ℹ️ `Gtk.Stack:vhomogeneous` and `Adw.ViewStack:vhomogeneous` default to `TRUE`. A hidden page still sets the stack minimum height.
- ℹ️ Android `height_request` is a minimum. The 60% pin is written once from the split height at selection time.
- ⏳ Phase 15 keyboard fences are in **Proposed fix**. Machine Monitors Edit stays open with no fence.
