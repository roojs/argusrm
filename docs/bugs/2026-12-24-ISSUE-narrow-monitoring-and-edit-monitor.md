# Narrow Monitoring layout and Edit Monitor Assets are wrong

**Status:** ⏳

### User decisions required

None.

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

### Codebase observed behavior

- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) builds the dialog at `content_width: 864`. Settings, Assets, and the machine form sit in a `Gtk.ScrolledWindow`.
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

### Phase 3 — Assets Resolve for the selected machine

- Why: Active Issues already runs an offered script from **Resolve**. Assets has the machines for one check and no such control.
- Where: [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) constructor toolbar, after Disable All.
- Depends on: none.

#### Add — Resolve fields on `EditAssets`

After `private Argus.Controller.Filters.EditAssets filter;`:

```vala
		private Gtk.MenuButton resolve;
		private uint resolve_epoch = 0;
		private Argus.Controller.Store.TaskTarget tasks;
		private Application app;
```

#### Add — Resolve button, lookup, and task submit in the `EditAssets` constructor

After `this.window = app.window;`:

```vala
			this.app = app;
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
				this.run_resolution.begin(target);
			});
			var actions = new GLib.SimpleActionGroup();
			actions.add_action(run);
			this.resolve.insert_action_group("resolve", actions);
			toolbar.append(this.resolve);
			var selection = (Gtk.SingleSelection) this.grid.model;
			selection.selection_changed.connect(() => {
				this.show_resolve.begin(selection);
			});
```

After the constructor’s closing brace, add the same lookup and submit already used by Active Issues. Read the selected `MonitorAsset` from `selection`. Hide **Resolve** when the selection is empty or the lookup returns no offered script. Machine offers use that row’s `check_id`. Global offers use `check_id` 0. Choosing a script submits `is_script`, `script_id`, and `post_exec_check` for that row’s `agent_id`, then opens Tasks.

```vala
		private async void show_resolve(Gtk.SingleSelection selection)
		{
			var epoch = ++this.resolve_epoch;
			this.resolve.visible = false;
			this.resolve.set_menu_model(null);
			if (selection.selected == Gtk.INVALID_LIST_POSITION) {
				return;
			}
			var row = (Argus.Shared.SQV.MonitorAsset) selection.selected_item;
			Gee.ArrayList<Argus.Shared.SQT.Script> scripts;
			try {
				scripts = yield this.offers(this.store.check_name, (int) row.check_id);
				if (epoch == this.resolve_epoch && scripts.size == 0 && row.check_id > 0) {
					scripts = yield this.offers(this.store.check_name, 0);
				}
			} catch (GLib.Error e) {
				if (epoch == this.resolve_epoch) {
					this.toasts.add_toast(new Adw.Toast(@"Could not load resolutions: $(e.message)"));
				}
				return;
			}
			if (epoch != this.resolve_epoch || scripts.size == 0) {
				return;
			}
			var menu = new GLib.Menu();
			foreach (var script in scripts) {
				var item = new GLib.MenuItem(script.view_file, null);
				item.set_action_and_target_value("resolve.run",
					new GLib.Variant("(uxiss)", epoch, script.id, (int) row.agent_id,
						this.store.check_name, script.view_file));
				menu.append_item(item);
			}
			this.resolve.menu_model = menu;
			this.resolve.visible = true;
		}

		private async Gee.ArrayList<Argus.Shared.SQT.Script> offers(string check_name, int check_id)
			throws GLib.Error
		{
			var request = new OLLMrpc.Request();
			request.method = "Script.resolutions";
			request.args = OLLMrpc.args("si", check_name, check_id);
			var response = yield this.app.rpc.call(request);
			if (response.error != null) {
				throw new GLib.IOError.FAILED(response.error.message);
			}
			var offered = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			if (response.retval.type() == GLib.Type.INVALID) {
				return offered;
			}
			var scripts = (Gee.ArrayList<Argus.Shared.SQT.Script>) response.retval.get_object();
			foreach (var script in scripts) {
				if (script.resolution_is_selected) {
					offered.add(script);
				}
			}
			return offered;
		}

		private async void run_resolution(GLib.Variant target)
		{
			uint epoch;
			int64 script_id;
			int agent_id;
			string check_name, title;
			target.get("(uxiss)", out epoch, out script_id, out agent_id, out check_name, out title);
			if (epoch != this.resolve_epoch || !this.resolve.sensitive) {
				return;
			}
			var task = new Argus.Shared.SQT.Task();
			task.name = title;
			task.is_script = true;
			task.script_id = script_id;
			task.post_exec_check = check_name;
			this.resolve.sensitive = false;
			var targets = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			try {
				targets = yield this.tasks.submit(task, { agent_id });
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast(@"Could not queue resolution: $(e.message)"));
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

The store field `check_name` is private today. Phase 3 needs that name on the lookup. Read it from the open dialog row if the store does not already expose it.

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

### Phase 15 — keyboard and machine Monitors Edit

- Why: focusing search must not move the header off screen. Machine Monitors Edit must open when the row is selected.
- Where: still open.
- Depends on: a current emulator or narrow-window repro.

No fence yet. The IME path is not in the controller Vala that this review has already named. Machine Monitors Edit already calls `action_confirmed` from the edit button. Recheck both on `emulator-5554` after the column and selection phases.

### LLM

- ℹ️ Split from Phase **3.1** of 2026-12-20-ISSUE-android-review-easy-wins.md on 2026-12-24. User asked to make that phase its own bug.
- ℹ️ Layout and columns mean `window.is_narrow` (under ~600 application pixels), not `#if ANDROID`. Phone is not a test target. Install and screenshot on `emulator-5554` only.
- ℹ️ 2026-12-27: user said this bug looks short, three of the four phases are done, and quite a few Edit Monitor issues remain. The report had parked those remaining items in one Wrong / Desired list with no fences.
- ℹ️ Tree today: Phase 2 width and Phase 4 labels are applied. Phases 5–14 are applied. Phase 3 Resolve is not in `EditAssets.vala`. `/usr/bin/argusrm-controller` is dated 2026-12-26 07:42.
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
- ⏳ Phases 6–14 are in the tree. Narrow layout still needs an emulator or narrow-window check. Phase 13 still needs a look at whether the inner Assets scroller and the outer page scroller fight.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/rpc-commands.md`
- ℹ️ `docs/rpc-upgrades.md`
- ℹ️ `docs/windows-registration.md` **6.1**
- ✅ Edit Monitor → Assets Status: user confirmed the phase is fine. The black screenshot was **0.1.159**.
- ⏳ Phase 3 Resolve needs `EditAssets` to know the open check name. `store.check_name` is private.
- 🚫 Phase 3 as written adds `show_resolve`, `offers`, and `run_resolution`. Those are new methods. Inline them in the constructor and the Resolve action unless the user allows the methods.
- ⏳ Keyboard hide and intermittent machine Monitors Edit still need a current repro.
