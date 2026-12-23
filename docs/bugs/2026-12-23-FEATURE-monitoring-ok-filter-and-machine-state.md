# Monitoring cannot show OK results, filter by machine, or check state on Edit Monitor Assets

**Status:** ✔️

### User decisions required

- 💩 Verify Active Issues dots, machine pickers, Refresh, dashboard tiles, and Edit Monitor Assets state icons.

### User reported

- 🔷 Active Issues has no green control for good results. The first Monitoring tab cannot show that the monitors are okay.
- 🔷 The first Monitoring tab has a green button so you can view good results and see that the monitors are okay.
- 🔷 The green control is just like Active Issues, except the rows are not active. They are actually good.
- 🔷 The default lists all monitors. Active monitors.
- 🔷 Monitoring has no machine filter. The list is always every machine.
- 🔷 On the left, on desktop and narrow, a filter defaults to **All**. Opening it lists machines by the name Monitoring already shows. An LXC guest shows parent, jigsaw, then the container hostname.
- 🔷 One picker on each tab. The pickers are not shared.
- 🔷 Monitors is not really per machine. Adding the picker there still makes some sense.
- 🔷 On a wide window, that Active Issues button is labelled **Refresh** and uses a recycle / refresh icon.
- 🔷 Dashboard **Warnings** counts Warning and Unknown, then opens the yellow Warning filter, which hides Unknown.
- 🔷 Dashboard **Warnings** opens Active Issues on the black dot, so the list matches the tile number.
- 🔷 Assets → Machines does not show the machine’s monitor state beside the name.
- 🔷 On desktop and narrow, Assets → Machines shows a green, black, yellow, or red state icon to the left of the machine name.
- 🔷 Black is Unknown or unchecked. There is no such thing as no monitors.
- 🔷 The default issues list does not show the green dots. Default shows warning, untested, and critical.
- 🔷 Green is shown only when the green button is selected.
- 🔷 The green button is a toggle on its own. The four dots act independently. They are not a toggle set.
- 🔷 Clicking an active dot again turns it off. Nothing selected on those four dots means all, and that disables the severity filters.
- 🔷 The default view is three of them pressed.
- 🔷 Dashboard **show_issues** sets that button list and the machine pull-down. From the dashboard, the machine filter resets to **All**.
- 🔷 From the left menu, Monitoring resumes where it was. It does not reset the issues filters.
- 🔷 OK results and machine state should be a flag on the issues call. They do not need their own RPC calls.
- 🔷 Use a bitwise flag for the states. Do not keep a pile of booleans.
- 🔷 `show_status` should use an enum, not a hard-coded string.
- 🔷 Active Issues and Monitors share one machine dropdown widget. The dropdown reads `Store.SystemInfo`.
- 🔷 Import `Argus.Shared.Monitoring` so the cases can say `CheckStatus.CRITICAL`. That import is accepted only in this change.
- 🔷 That sounds insane. Why do we want to add that? I never requested that feature.
- 🔷 That was in reference to the assets within the dialogue for viewing a single monitor. That needs to come from the database query.

### Success scenario

- Active Issues has four independent dots: green OK, black untested, yellow Warning, and red Critical.
- Default has untested, Warning, and Critical pressed. Green is off. OK rows stay hidden until green is pressed.
- Clicking a pressed dot turns it off. When none of the four are pressed, the severity filters are off and the list shows every loaded result, including OK.
- The machine picker on each Monitoring tab defaults to **All**. Active Issues and Monitors each have their own picker.
- An LXC guest in the picker uses parent, jigsaw, and the container hostname already on the row.
- On a wide window, the Active Issues toolbar button is **Refresh** with a recycle / refresh icon.
- Dashboard **Warnings** presses Warning and untested, clears green and Critical, and resets the machine picker to **All**.
- Dashboard **Critical** presses only Critical and resets the machine picker to **All**.
- Opening Monitoring from the left menu keeps the last dots and machine picker.
- Edit Monitor → Assets shows the check state icon to the left of the machine name, on desktop and narrow.
- That icon is green for OK, yellow for Warning, red for Critical, and black for Unknown or unchecked.
- Each Assets row’s state comes from the `MonitorSummary.assets` query.

### Current behavior

- What you said
  - The first Monitoring tab needs a green button so you can view good results and see that the monitors are okay.
  - The green control is just like Active Issues, except the rows are good.
  - The default lists all active monitors.
  - Desktop and narrow Monitoring need an **All** machine filter, using the names Monitoring already shows.
  - Each Monitoring tab gets its own picker. Monitors can have one even though that tab is not really per machine.
  - On a wide window, the Active Issues **Update** button should read **Refresh** and use a recycle icon.
  - Dashboard **Warnings** should open Active Issues on the black dot so the list matches the tile number.
  - Assets → Machines should show a green, black, yellow, or red state icon to the left of the machine name, on desktop and narrow.
  - Black is Unknown or unchecked. There is no no-monitors state.
  - Default issues show warning, untested, and critical. Green only when the green button is selected.
  - The four dots act independently. Clicking a pressed dot turns it off. Nothing selected means all.
  - Dashboard **show_issues** sets the dots and resets the machine pull-down to **All**. The left menu resumes the last filters.
  - That sounds insane. Why do we want to add that? I never requested that feature.
  - That was in reference to the assets within the dialogue for viewing a single monitor. That needs to come from the database query.
- Observable outcome
  - Active Issues severity toggles are black **All**, yellow **Warning**, and red **Critical**. They are one exclusive set.
  - Active Issues lists current non-OK results. OK results are absent.
  - Active Issues and Monitors list every machine.
  - The wide Active Issues toolbar button is still labelled **Update**.
  - Dashboard **Warnings** opens Active Issues on **Warning**.
  - Assets → Machines shows the computer name, with S/W and OS status circles, and no monitor-state icon.
  - Edit Monitor → Assets lists Machine, Use Default, and Edit. It has no check-state icon.

### Codebase observed behavior

- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) builds the Active Issues toggles as `all`, `warning`, and `critical`. There is no green OK toggle and no machine picker.

```72:98:controller/tab/Monitoring/Issues.vala
			status.add(new Adw.Toggle() {
				name = "all",
				tooltip = "All",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-all" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			});
			status.add(new Adw.Toggle() {
				name = "warning",
				tooltip = "Warning",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-warn" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			});
			status.add(new Adw.Toggle() {
				name = "critical",
				tooltip = "Critical",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-bad" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			});
```

- The same file still labels the wide toolbar button **Update**.

```110:111:controller/tab/Monitoring/Issues.vala
			var update = new Gtk.Button.with_label("Update") { visible = false };
			toolbar.append(update);
```

- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) has All / Enabled / Disabled. It has no machine picker.
- [`controller/filter/MonitorIssues.vala`](../../controller/filter/MonitorIssues.vala) `warning` matches only `WARNING`. `all` keeps every loaded issue row.
- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) counts `WARNING` and `UNKNOWN` on the Warnings tile, then opens `show_issues("warning")`.

```344:347:controller/tab/Dashboard.vala
			this.warnings_tile.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues("warning");
			});
```

- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) `issues` returns current non-OK results only.

```586:586:server/SQT/MonitorCheck.vala
					monitor_state.current_state > $((int) Argus.Shared.Monitoring.CheckStatus.OK) AND
```

- [`docs/rpc-commands.md`](../../docs/rpc-commands.md) `MonitorCheck.issues` is the current non-OK list and takes no arguments. `MonitorCheck.list` is one agent’s current checks, including OK and unchecked.
- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) `view_machine` for an LXC guest is `view_host · view_name`. `view_name` is computer name, otherwise hostname, otherwise requester.
- [`controller/resources/columns/monitor_issues.csv`](../../controller/resources/columns/monitor_issues.csv) Machine is plain `view-machine` text. The jigsaw is not in that cell.
- [`controller/resources/columns/monitor_edit_assets.csv`](../../controller/resources/columns/monitor_edit_assets.csv) has Machine, Use Default, and Edit. It has no Status column.
- [`server/SQV/MonitorSummary.vala`](../../server/SQV/MonitorSummary.vala) `assets` lists machines for one check. It does not join `monitor_state`.
- [`shared/SQV/MonitorAsset.vala`](../../shared/SQV/MonitorAsset.vala) has no `current_state`.
- [`controller/resources/style.css`](../../controller/resources/style.css) paints `.status-ok` green, `.status-warn` yellow on Active Issues, `.status-bad` red, and `.status-all` black.
- [`shared/Monitoring/CheckStatus.vala`](../../shared/Monitoring/CheckStatus.vala) maps OK to `status-ok`, Warning and Unknown to `status-warn`, and Critical to `status-bad`. Unchecked hides the check-row dot.
- [`controller/tab/Tasks.vala`](../../controller/tab/Tasks.vala) already uses `view-refresh-symbolic` for a refresh control.
- [`docs/rpc-commands.md`](../../docs/rpc-commands.md) `Agent.list` with `agent_id` 0 returns every registered machine. `SystemInfo.list` with `agent_id` 0 returns the Machines rows.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Edits are **Remove** / **Replace with** / **Add** from the tree. Verify surrounding context before applying. Narrow Active Issues layout stays in 2026-12-20-ISSUE-android-review-easy-wins.md Phase 3.1.

New methods named here: `MachineDrop.fill`, `CheckStatus.asset_class`. `MonitorCheck.issues` gains a bitwise `states` flag. There is no `MonitorCheck.ok` and no `MonitorCheck.states`.

No file imports `Argus.Shared.Monitoring`. Every `CheckStatus` use is the full name.

#### State bits

- One `int` holds the pressed dots. Bit `1 << current_state` is that state.
- OK is bit 0 (`1`). Warning is bit 1 (`2`). Critical is bit 2 (`4`). Unknown is bit 3 (`8`).
- `0` means every current state, including OK.
- Default Active Issues mask is Warning, Critical, and Unknown: `14`.
- Dashboard **Warnings** mask is Warning and Unknown: `10`.
- Dashboard **Critical** mask is Critical: `4`.
- Dashboard counts use mask `14`, today’s non-OK list.

#### Dashboard tiles set the independent dots

- Dashboard **Warnings** calls `show_issues` with `CheckStatus.WARNING`. That sets mask `10` and resets the machine picker to **All**.
- Dashboard **Critical** calls `show_issues` with `CheckStatus.CRITICAL`. That sets mask `4` and resets the machine picker to **All**.
- `show_issues` and `show_status` take `CheckStatus`.
- The Warnings count stays Warning plus Unknown. The Critical count stays Critical.
- Opening Monitoring from the left menu does not call `show_issues`. The last mask and machine picker stay.

#### Green OK control

- Active Issues replaces the exclusive **All** / **Warning** / **Critical** set with four independent toggles: green OK, black untested, yellow Warning, red Critical.
- Default mask is `14`. Green is off. OK rows stay hidden.
- Clicking a pressed toggle clears that bit. When the mask is `0`, every loaded row can show, including OK.
- Active Issues calls `issues` with `0`. The dashboard counts call `issues` with `14`.
- The Active Issues filter keeps a row when its state bit is set, or when the mask is `0`.

#### Edit Monitor Assets state icon

- The icon sits to the left of the machine name on Edit Monitor → Assets, on desktop and narrow.
- Green is OK. Yellow is Warning. Red is Critical. Black is Unknown or unchecked.
- Each row is one machine for the open check. The state is that check’s `current_state`, not a worst state across machines.
- `MonitorSummary.assets` joins `monitor_state` and returns `current_state`. A missing result is unchecked (`-1`).
- Assets → Machines is unchanged. `Store.SystemInfo` does not read monitor results.

### 2. `server/SQT/MonitorCheck.vala` — `issues` state bits

- Why: OK rows come from the existing issues list.
- Where: `rpc_register`, then `issues`.
- Depends on: none.

#### Remove

```vala
				"issues", "",
```

#### Replace with

Add the bitwise `states` flag.

```vala
				"issues", "i",
```

#### Remove

```vala
		/**
		 * List current non-OK results for checks that are still enabled.
		 *
		 * @param request inbound RPC from a controller
		 */
		public void issues(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
```

#### Replace with

Read `states` and keep the same query. `0` returns every current state.

```vala
		/**
		 * List current results for checks that are still enabled.
		 *
		 * @param request inbound RPC from a controller
		 * @param states bits of ''1 << current_state''. ''0'' returns every current state
		 */
		public void issues(OLLMrpc.Request request, int states)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var state_where = @"monitor_state.current_state >= $((int) Argus.Shared.Monitoring.CheckStatus.OK) AND
				($(states) = 0 OR
					($(states) & (1 << monitor_state.current_state)) != 0)";
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
```

#### Remove

```vala
					monitor_state.current_state > $((int) Argus.Shared.Monitoring.CheckStatus.OK) AND
```

#### Replace with

Use the flag’s state clause.

```vala
					$(state_where) AND
```

### 4. `controller/store/Monitoring/Issues.vala` — load every current state

- Why: green and the unfiltered list need OK rows in the same store. The default filter hides them.
- Where: `load` request.
- Depends on: 2.

#### Remove

```vala
			var request = new OLLMrpc.Request();
			request.method = "MonitorCheck.issues";
```

#### Replace with

Ask `MonitorCheck.issues` for every current state.

```vala
			var request = new OLLMrpc.Request() {
				method = "MonitorCheck.issues"
			};
			request.args = OLLMrpc.args("i", 0);
```

### 5. `controller/filter/MonitorIssues.vala` — state bits and machine

- Why: the four dots share one bitwise mask. `0` means no severity filter. A chosen machine keeps that `agent_id`.
- Where: properties, then `match`.
- Depends on: 4.

#### Remove

```vala
		/**
		 * Name of the selected severity filter.
		 */
		public string status { get; set; default = "all"; }
```

#### Replace with

One mask for the pressed dots. Default is Warning, Critical, and Unknown.

```vala
		/**
		 * Pressed severity bits. ''1 << current_state''. Zero keeps every loaded state.
		 */
		public int states { get; set; default =
			(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
			(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
			(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN); }

		/**
		 * Machine to keep. Zero keeps every machine.
		 */
		public int agent_id { get; set; default = 0; }
```

#### Remove

```vala
			switch (this.status) {
				case "warning":
					if (row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.WARNING) {
						return false;
					}
					break;

				case "critical":
					if (row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) {
						return false;
					}
					break;
			}
```

#### Replace with

Keep a row when its state bit is set. Mask `0` keeps every loaded state.

```vala
			if (this.agent_id > 0 && row.agent_id != this.agent_id) {
				return false;
			}
			if (this.states != 0 && (row.current_state < 0 ||
				(this.states & (1 << row.current_state)) == 0)) {
				return false;
			}
```

### 6a. `controller/widget/MachineDrop.vala` — shared machine dropdown

- Why: Active Issues and Monitors both need the same **All** machine list.
- Where: new file. Also `controller/meson.build` and `docs/meson.build`.
- Depends on: none.

#### Add

New file `controller/widget/MachineDrop.vala`.

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Widget
{
	/**
	 * Machine picker for a Monitoring tab.
	 *
	 * The first row is ''All''. Later rows come from
	 * {@link Argus.Controller.Store.SystemInfo}. An LXC guest shows
	 * the parent host, the jigsaw, then the container name.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var drop = new Argus.Controller.Widget.MachineDrop(window.app, toasts);
	 * drop.fill.begin();
	 * }}}
	 */
	public class MachineDrop : Gtk.DropDown
	{
		private Argus.Controller.Store.SystemInfo store;
		private Adw.ToastOverlay toasts;
		private GLib.ListStore machines;

		/**
		 * Chosen machine. Zero is ''All''.
		 */
		public int agent_id { get; private set; default = 0; }

		/**
		 * Build the picker with ''All'' selected.
		 *
		 * @param app controller process
		 * @param toasts where a list failure appears
		 */
		public MachineDrop(Argus.Controller.Application app, Adw.ToastOverlay toasts)
		{
			Object();
			this.machines = new GLib.ListStore(typeof(Argus.Shared.OSQuery.SystemInfo));
			this.machines.append(new Argus.Shared.OSQuery.SystemInfo() {
				computer_name = "All"
			});
			this.model = this.machines;
			this.store = new Argus.Controller.Store.SystemInfo(app);
			this.toasts = toasts;
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			var factory = new Gtk.SignalListItemFactory();
			factory.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
				box.append(new Gtk.Label("") {
					xalign = 0
				});
				box.append(new Gtk.Image() {
					pixel_size = 16,
					visible = false
				});
				box.append(new Gtk.Label("") {
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END
				});
				item.child = box;
			});
			factory.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var machine = (Argus.Shared.OSQuery.SystemInfo) item.item;
				var box = (Gtk.Box) item.child;
				var host_label = (Gtk.Label) box.get_first_child();
				var kind_icon = (Gtk.Image) host_label.get_next_sibling();
				var name_label = (Gtk.Label) kind_icon.get_next_sibling();
				host_label.label = "";
				host_label.visible = false;
				kind_icon.icon_name = null;
				kind_icon.visible = false;
				name_label.label = machine.view_computer_name;
				if (machine.agent_id == 0) {
					name_label.label = "All";
					return;
				}
				if (machine.parent_id == 0) {
					return;
				}
				host_label.label = machine.host;
				host_label.visible = machine.host != "";
#if ANDROID
				kind_icon.icon_name = "application-x-addon-symbolic";
#else
				kind_icon.icon_name = "application-x-addon";
#endif
				kind_icon.visible = true;
			});
			this.factory = factory;
			this.list_factory = factory;
			this.notify["selected"].connect(() => {
				if (this.selected == 0) {
					this.agent_id = 0;
					return;
				}
				var machine = (Argus.Shared.OSQuery.SystemInfo) this.machines.get_item(this.selected);
				this.agent_id = (int) machine.agent_id;
			});
		}

		/**
		 * Reload the machine list and keep the current choice when it is still there.
		 */
		public async void fill()
		{
			var keep = this.agent_id;
			yield this.store.load();
			this.machines.remove_all();
			this.machines.append(new Argus.Shared.OSQuery.SystemInfo() {
				computer_name = "All"
			});
			foreach (var row in this.store.items) {
				if (row.agent_id < 1 || row.deleted_dt != 0) {
					continue;
				}
				this.machines.append(row);
			}
			this.selected = 0;
			this.agent_id = 0;
			if (keep < 1) {
				return;
			}
			for (var i = 1; i < this.machines.get_n_items(); i++) {
				var machine = (Argus.Shared.OSQuery.SystemInfo) this.machines.get_item(i);
				if ((int) machine.agent_id != keep) {
					continue;
				}
				this.selected = i;
				this.agent_id = keep;
				return;
			}
		}
	}
}
```

#### Add

In `controller/meson.build`, after `'widget/CategoryBar.vala',`.

```meson
	'widget/MachineDrop.vala',
```

#### Add

In `docs/meson.build`, after `'../controller/widget/CategoryBar.vala',`.

```meson
  '../controller/widget/MachineDrop.vala',
```

### 6. `controller/tab/Monitoring/Issues.vala` — independent dots, picker, Refresh

- Why: the first tab needs four independent dots, its own machine picker, and the wide **Refresh** button.
- Where: `Issues` fields and constructor, then `show_status`.
- Depends on: 4, 5, 6a.

#### Remove

```vala
		private Adw.ToggleGroup status_group;
```

#### Replace with

Keep the four dots and the machine picker.

```vala
		private Gtk.ToggleButton ok_dot;
		private Gtk.ToggleButton untested_dot;
		private Gtk.ToggleButton warning_dot;
		private Gtk.ToggleButton critical_dot;
		private Argus.Controller.Widget.MachineDrop machine_drop;
```

#### Remove

```vala
			var status = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL
			};
			this.status_group = status;
			status.add(new Adw.Toggle() {
				name = "all",
				tooltip = "All",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-all" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			});
			status.add(new Adw.Toggle() {
				name = "warning",
				tooltip = "Warning",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-warn" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			});
			status.add(new Adw.Toggle() {
				name = "critical",
				tooltip = "Critical",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-bad" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			});
			status.active_name = "all";
			status.bind_property("active-name", this.filter, "status", GLib.BindingFlags.SYNC_CREATE);
```

#### Replace with

Four independent dots write one bitwise mask. Default presses untested, Warning, and Critical.

```vala
			var status = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
			this.ok_dot = new Gtk.ToggleButton() {
				tooltip_text = "OK",
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-ok" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			this.untested_dot = new Gtk.ToggleButton() {
				tooltip_text = "Untested",
				active = true,
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-all" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			this.warning_dot = new Gtk.ToggleButton() {
				tooltip_text = "Warning",
				active = true,
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-warn" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			this.critical_dot = new Gtk.ToggleButton() {
				tooltip_text = "Critical",
				active = true,
				child = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", "status-bad" },
					halign = Gtk.Align.CENTER,
					valign = Gtk.Align.CENTER
				}
			};
			status.append(this.ok_dot);
			status.append(this.untested_dot);
			status.append(this.warning_dot);
			status.append(this.critical_dot);
			var dots = { this.ok_dot, this.untested_dot, this.warning_dot, this.critical_dot };
			foreach (var dot in dots) {
				dot.notify["active"].connect(() => {
					this.filter.states = 0;
					if (this.ok_dot.active) {
						this.filter.states |= 1 << (int) Argus.Shared.Monitoring.CheckStatus.OK;
					}
					if (this.untested_dot.active) {
						this.filter.states |= 1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN;
					}
					if (this.warning_dot.active) {
						this.filter.states |= 1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING;
					}
					if (this.critical_dot.active) {
						this.filter.states |= 1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL;
					}
				});
			}
			this.machine_drop = new Argus.Controller.Widget.MachineDrop(this.window.app, this.toasts);
			this.machine_drop.notify["agent-id"].connect(() => {
				this.filter.agent_id = this.machine_drop.agent_id;
			});
```

#### Remove

```vala
			toolbar.append(search);
			toolbar.append(status);
			var update = new Gtk.Button.with_label("Update") { visible = false };
			toolbar.append(update);
```

#### Replace with

Put the machine picker on the left. Label the wide button **Refresh**.

```vala
			toolbar.append(this.machine_drop);
			toolbar.append(search);
			toolbar.append(status);
			var update = new Gtk.Button() {
				visible = false
			};
			if (this.window.is_narrow) {
				update.icon_name = "view-refresh-symbolic";
				update.tooltip_text = "Refresh";
			} else {
				update.label = "Refresh";
				update.icon_name = "view-refresh-symbolic";
			}
			toolbar.append(update);
```

#### Remove

```vala
			this.map.connect(() => {
				this.store.load.begin();
				this.refresh_id = GLib.Timeout.add_seconds(30, () => {
					this.store.load.begin(true);
					return GLib.Source.CONTINUE;
				});
			});
```

#### Replace with

Load the machine picker with the issue list.

```vala
			this.map.connect(() => {
				this.store.load.begin();
				this.machine_drop.fill.begin();
				this.refresh_id = GLib.Timeout.add_seconds(30, () => {
					this.store.load.begin(true);
					return GLib.Source.CONTINUE;
				});
			});
```

#### Remove

```vala
		/**
		 * Select All, Warning, or Critical on Active Issues.
		 *
		 * @param name ''all'', ''warning'', or ''critical''
		 */
		public void show_status(string name)
		{
			this.status_group.active_name = name;
		}
```

#### Replace with

Dashboard **Warnings** presses Warning and untested. **Critical** presses only Critical. Both reset the machine picker to **All**.

```vala
		/**
		 * Set the Active Issues dots from the dashboard.
		 *
		 * @param status dashboard tile. ''WARNING'' also presses untested
		 */
		public void show_status(Argus.Shared.Monitoring.CheckStatus status)
		{
			this.ok_dot.active = false;
			this.untested_dot.active = false;
			this.warning_dot.active = false;
			this.critical_dot.active = false;
			switch (status) {
				case Argus.Shared.Monitoring.CheckStatus.WARNING:
					this.untested_dot.active = true;
					this.warning_dot.active = true;
					this.filter.states = (1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN);
					break;

				case Argus.Shared.Monitoring.CheckStatus.CRITICAL:
					this.critical_dot.active = true;
					this.filter.states = 1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL;
					break;
			}
			this.machine_drop.selected = 0;
			this.filter.agent_id = 0;
		}
```

### 7. `controller/tab/Monitoring/Page.vala` and `controller/tab/Dashboard.vala` — `CheckStatus` and counts

- Why: dashboard tiles should pass `CheckStatus`. `MonitorCheck.issues` now requires the `states` argument.
- Where: `show_issues`, the two tile clicks, then `fill` issues request.
- Depends on: 2, 6.

#### Remove

```vala
		 * @param name ''warning'' or ''critical''
		 */
		public void show_issues(string name)
		{
			this.stack.visible_child_name = "issues";
			this.issues.show_status(name);
		}
```

#### Replace with

```vala
		 * @param status ''WARNING'' or ''CRITICAL''
		 */
		public void show_issues(Argus.Shared.Monitoring.CheckStatus status)
		{
			this.stack.visible_child_name = "issues";
			this.issues.show_status(status);
		}
```

#### Remove

```vala
				this.window.monitoring_page.show_issues("critical");
```

#### Replace with

```vala
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.CRITICAL);
```

#### Remove

```vala
				this.window.monitoring_page.show_issues("warning");
```

#### Replace with

```vala
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.WARNING);
```

#### Remove

```vala
				var request = new OLLMrpc.Request() {
					method = "MonitorCheck.issues"
				};
```

#### Replace with

Ask for Warning, Critical, and Unknown.

```vala
				var request = new OLLMrpc.Request() {
					method = "MonitorCheck.issues",
					args = OLLMrpc.args("i",
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN))
				};
```

#### Machine filter

- Active Issues and Monitors each own a `MachineDrop`. The pickers are not shared.
- Default is **All**.
- The picker uses the Monitoring machine label already on the row. An LXC guest shows parent, jigsaw, then the container hostname already stored. Do not invent a separate container name.
- `MachineDrop.fill` loads `Store.SystemInfo`.
- Choosing a machine on Active Issues limits the loaded issue or OK rows to that `agent_id`.
- Choosing a machine on Monitors limits the catalog to checks that machine has. **All** keeps today’s fleet catalog.

### 8. `controller/filter/MonitorServices.vala` — machine checks

- Why: the Monitors picker keeps checks that the chosen machine has.
- Where: properties, then `match`.
- Depends on: none.

#### Add

After `status`.

```vala
		/**
		 * Machine to keep. Zero keeps every check.
		 */
		public int agent_id { get; set; default = 0; }

		/**
		 * Check names on the chosen machine.
		 */
		public Gee.HashSet<string> names {
			get; set; default = new Gee.HashSet<string>();
		}
```

#### Remove

```vala
			var row = (Argus.Shared.SQV.MonitorSummary) item;
			switch (this.status) {
```

#### Replace with

Drop a summary row the chosen machine does not have.

```vala
			var row = (Argus.Shared.SQV.MonitorSummary) item;
			if (this.agent_id > 0 && !this.names.contains(row.check_name)) {
				return false;
			}
			switch (this.status) {
```

### 9. `controller/tab/Monitoring/Services.vala` — machine picker

- Why: Monitors gets its own **All** picker.
- Where: `Services` fields and constructor.
- Depends on: 6a, 8.

#### Add

After `dialog`.

```vala
		private Argus.Controller.Window window;
		private Argus.Controller.Widget.MachineDrop machine_drop;
```

#### Add

After `this.dialog = new Argus.Controller.Dialog.EditMonitor(window.app);`.

```vala
			this.window = window;
```

#### Add

After the narrow/wide search block and before `toolbar.append(status);`. Build the Monitors machine picker.

```vala
			this.machine_drop = new Argus.Controller.Widget.MachineDrop(this.window.app, this.toasts);
			this.machine_drop.notify["agent-id"].connect(() => {
				this.filter.names.clear();
				if (this.machine_drop.agent_id < 1) {
					this.filter.agent_id = 0;
					return;
				}
				this.window.app.rpc.call.begin(new OLLMrpc.Request() {
					method = "MonitorCheck.list",
					args = OLLMrpc.args("i", this.machine_drop.agent_id)
				}, (obj, res) => {
					OLLMrpc.Response response;
					try {
						response = this.window.app.rpc.call.end(res);
					} catch (GLib.Error e) {
						if (this.window.app.rpc.connected) {
							this.toasts.add_toast(new Adw.Toast("Could not list monitors: " + e.message));
						}
						return;
					}
					if (response.error != null) {
						this.toasts.add_toast(new Adw.Toast("Could not list monitors: " + response.error.message));
						return;
					}
					if (response.retval.type() != GLib.Type.INVALID) {
						foreach (var row in (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object()) {
							this.filter.names.add(row.view_check_name);
						}
					}
					this.filter.agent_id = this.machine_drop.agent_id;
				});
			});
			toolbar.append(this.machine_drop);
```

#### Remove

```vala
			this.map.connect(() => {
				this.store.load.begin();
			});
```

#### Replace with

Load the Monitors machine picker with the catalog.

```vala
			this.map.connect(() => {
				this.store.load.begin();
				this.machine_drop.fill.begin();
			});
```

### 11. `shared/SQV/MonitorAsset.vala` — `current_state`

- Why: Edit Monitor → Assets needs the check state on each machine row. The assets query fills it.
- Where: after `override_attempts`, then `bin_write_prop`.
- Depends on: none.

#### Add

After `override_attempts`.

```vala
		/**
		 * Latest {@link Monitoring.CheckStatus} as an integer.
		 * Minus one when this machine has no result yet.
		 */
		public int current_state { get; set; default = -1; }

		/**
		 * Controller-only severity for the Status column.
		 */
		public Monitoring.CheckStatus display_status {
			get; set; default = Monitoring.CheckStatus.UNCHECKED;
		}

		/**
		 * Tooltip for the value shown by the Status renderer.
		 */
		public string tooltip_display_status {
			get { return this.display_status.label(); }
		}
```

#### Remove

```vala
				case "use-default":
				case "edit-visible":
				case "view-name":
				case "view-machine":
				case "peer":
					return;
```

#### Replace with

Keep dialog and derived fields off the wire. Omit `current_state` for a controller older than 0.1.158.

```vala
				case "use-default":
				case "edit-visible":
				case "view-name":
				case "view-machine":
				case "peer":
				case "display-status":
				case "tooltip-display-status":
					return;

				case "current-state":
					if (this.peer.compare("0.1.158", 3) < 0) {
						return;
					}
					break;
```

### 12. `server/SQV/MonitorSummary.vala` — join `monitor_state`

- Why: the Assets row state comes from the database query for that check.
- Where: `assets` SELECT and JOIN list.
- Depends on: 11.

#### Remove

```vala
					COALESCE(monitor_service.max_check_attempts, 0) AS override_attempts
				FROM
					monitor_check
```

#### Replace with

```vala
					COALESCE(monitor_service.max_check_attempts, 0) AS override_attempts,
					COALESCE(monitor_state.current_state, -1) AS current_state
				FROM
					monitor_check
```

#### Remove

```vala
				LEFT JOIN
					monitor_service ON monitor_service.check_id = monitor_check.id AND
						monitor_service.deleted_dt = 0
				WHERE
					monitor_check.check_name = $name AND monitor_check.deleted_dt = 0
```

#### Replace with

Join the global service, then that machine’s current result.

```vala
				LEFT JOIN
					monitor_service ON monitor_service.check_id = monitor_check.id AND
						monitor_service.deleted_dt = 0
				LEFT JOIN
					monitor_service AS global_service ON global_service.check_id = 0 AND
						global_service.agent_group_id = 0 AND
						global_service.check_name = monitor_check.check_name AND
						global_service.deleted_dt = 0
				LEFT JOIN
					monitor_state ON monitor_state.agent_id = monitor_check.agent_id AND
						monitor_state.service_id = global_service.id AND
						monitor_state.deleted_dt = 0
				WHERE
					monitor_check.check_name = $name AND monitor_check.deleted_dt = 0
```

### 13. `controller/store/Monitoring/EditAssets.vala` — `display_status`

- Why: the Status renderer reads `display_status`.
- Where: `load`, in the loop that sets `use_default`.
- Depends on: 11, 12.

#### Remove

```vala
			foreach (var row in this.rows) {
				row.use_default = row.enabled == 0;
```

#### Replace with

```vala
			foreach (var row in this.rows) {
				row.display_status = (Argus.Shared.Monitoring.CheckStatus) row.current_state;
				row.use_default = row.enabled == 0;
```

### 14. `controller/resources/columns/monitor_edit_assets.csv` — Status column

- Why: the icon sits to the left of the machine name.
- Where: first data row.
- Depends on: 11.

#### Remove

```csv
Machine,view-machine,ON,220,text,ON
```

#### Replace with

```csv
Status,display-status,ON,66,monitor-status,off
Machine,view-machine,ON,220,text,ON
```

### 15. `controller/tab/column_renderer/MonitorStatus.vala` — Assets black dot

- Why: Edit Monitor → Assets paints Unknown or unchecked black. Check rows still hide unchecked and paint Unknown yellow.
- Where: `on_bind` transform.
- Depends on: 11, 14.

#### Remove

```vala
					var flag = (Argus.Shared.Monitoring.CheckStatus) from_value.get_enum();
					var css_class = flag.css_class();
					dot.visible = css_class != "";
					dot.css_classes = dot.visible ?
						new string[] { "status-dot", css_class } : new string[] { "status-dot" };
```

#### Replace with

```vala
					var flag = (Argus.Shared.Monitoring.CheckStatus) from_value.get_enum();
					var css_class = flag.css_class();
					dot.visible = css_class != "";
					if (row is Argus.Shared.SQV.MonitorAsset) {
						css_class = flag.asset_class();
						dot.visible = true;
					}
					dot.css_classes = dot.visible ?
						new string[] { "status-dot", css_class } : new string[] { "status-dot" };
```

### 16. `controller/resources/style.css` — black state dot

- Why: Edit Monitor → Assets uses black for Unknown or unchecked. The current black rule is scoped to Active Issues.
- Where: after `.status-dot.status-bad`.
- Depends on: 15.

#### Add

After `.status-dot.status-bad`. Keep the existing `.monitor-issues .status-dot.status-all` rule.

```css
.status-dot.status-all {
	background-color: #000;
	box-shadow: 0 0 0 1px alpha(currentColor, 0.26);
}
```

### 17. `docs/rpc-commands.md` — `MonitorCheck.issues` state bits

- Why: a changed call is written into this file in the same change.
- Where: `MonitorCheck.issues` arguments and reply.
- Depends on: 2.

#### Remove

```markdown
- Arguments: none (empty signature).
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorState` rows, omitted when no enabled check has a current non-OK result.
```

#### Replace with

```markdown
- Arguments `i`: bitwise `states`. Bit `1 << current_state` selects that state. OK is `1`, Warning is `2`, Critical is `4`, Unknown is `8`. `0` returns every current state, including OK.
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorState` rows, omitted when no enabled check matches `states`.
```

### 18. `docs/rpc-commands.md` — `MonitorSummary.assets` `current_state`

- Why: a changed reply is written into this file in the same change.
- Where: `MonitorSummary.assets` reply.
- Depends on: 11, 12.

#### Remove

```markdown
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorAsset` rows, empty when no machine offers the check. Controllers at **0.1.158** or newer receive `check_id`, `agent_id`, factual `view_*` machine fields, `enabled`, and the override columns; `view_name` and `view_machine` are derived on the row. Older controllers still receive `check_id`, `machine` (hostname fallback), `enabled`, and the override columns.
```

#### Replace with

```markdown
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorAsset` rows, empty when no machine offers the check. Controllers at **0.1.158** or newer receive `check_id`, `agent_id`, factual `view_*` machine fields, `enabled`, `current_state`, and the override columns; `view_name` and `view_machine` are derived on the row. Older controllers still receive `check_id`, `machine` (hostname fallback), `enabled`, and the override columns.
  - `current_state` is that machine’s latest result for this check. `-1` means unchecked.
```

### 19. `docs/rpc-upgrades.md` — `MonitorCheck.issues` `states`

- Why: a shipped controller still sends `MonitorCheck.issues` with no arguments, and `MonitorAsset` gains `current_state`.
- Where: under **Changes**, before the `PackageMachine.machines` entry.
- Depends on: 2, 11.

#### Add

Before `#### \`PackageMachine.machines\` \`source\` — 0.1.158`.

```markdown
#### `MonitorCheck.issues` `states` — 0.1.158

Arguments change from none to `i` (`states`). Bit `1 << current_state` selects that state. `0` returns every current state, including OK. Controllers move with the server. An older controller still sending no arguments does not match this server. Agents do not call this list.

#### `MonitorSummary.assets` `current_state` — 0.1.158

Each `MonitorAsset` row gains `current_state`. A controller at **0.1.158** or newer receives it. A controller older than **0.1.158** does not. `bin_write_prop` omits `current-state` on that older path. `display_status` stays controller-only. Agents do not call this list.
```

### 20. `controller/Demo/Session.vala` — demo dispatch

- Why: the Android demo must pass the `states` argument through.
- Where: `MonitorCheck.issues` case.
- Depends on: 21.

#### Remove

```vala
				case "MonitorCheck.issues":
					return rows.issues();
```

#### Replace with

```vala
				case "MonitorCheck.issues":
					return rows.issues(request);
```

### 21. `controller/Demo/Rows.vala` — `issues` state bits

- Why: demo rows need the same `states` flag.
- Where: `issues` signature and WHERE.
- Depends on: none.

#### Remove

```vala
		 * @return the non-OK enabled checks
		 */
		public OLLMrpc.Response issues()
		{
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
```

#### Replace with

```vala
		 * @param request argument ''i'' is the bitwise ''states'' mask
		 * @return enabled checks matching ''states''
		 */
		public OLLMrpc.Response issues(OLLMrpc.Request request)
		{
			var states = request.args.get(0).get_int();
			var state_where = @"monitor_state.current_state >= $((int) Argus.Shared.Monitoring.CheckStatus.OK) AND
				($(states) = 0 OR
					($(states) & (1 << monitor_state.current_state)) != 0)";
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
```

#### Remove

```vala
	monitor_state.current_state > $((int) Argus.Shared.Monitoring.CheckStatus.OK)
```

#### Replace with

```vala
	$(state_where)
```

### 22. `controller/Demo/Rows.vala` — `monitor_assets` `current_state`

- Why: the demo Assets list needs the same query state.
- Where: `monitor_assets` SELECT and JOIN list.
- Depends on: 12.

#### Remove

```vala
	END AS enabled

FROM
	monitor_check
```

#### Replace with

```vala
	END AS enabled,
	COALESCE(monitor_state.current_state, -1) AS current_state

FROM
	monitor_check
```

#### Remove

```vala
LEFT JOIN
	system_info AS parent_system_info
ON
	parent_system_info.agent_id = parent_agent.id
AND
	parent_system_info.deleted_dt = 0

WHERE
	monitor_check.check_name = '$(name)'
```

#### Replace with

```vala
LEFT JOIN
	system_info AS parent_system_info
ON
	parent_system_info.agent_id = parent_agent.id
AND
	parent_system_info.deleted_dt = 0

LEFT JOIN
	monitor_service AS global_service
ON
	global_service.check_id = 0
AND
	global_service.agent_group_id = 0
AND
	global_service.check_name = monitor_check.check_name
AND
	global_service.deleted_dt = 0

LEFT JOIN
	monitor_state
ON
	monitor_state.agent_id = monitor_check.agent_id
AND
	monitor_state.service_id = global_service.id
AND
	monitor_state.deleted_dt = 0

WHERE
	monitor_check.check_name = '$(name)'
```

### 23. `server/tests/monitoring-issues.vala` — `states` argument

- Why: `MonitorCheck.issues` now requires `states`. Today’s asserts still use the non-OK mask. Mask `0` must include the recovered OK row.
- Where: every `MonitorCheck.issues` request, then after the remaining-issues assert.
- Depends on: 2.

#### Remove

```vala
			var denied = new OLLMrpc.Request() {
				id = 1, method = "MonitorCheck.issues", connection = agent
			};
```

#### Replace with

```vala
			var denied = new OLLMrpc.Request() {
				id = 1, method = "MonitorCheck.issues", connection = agent,
				args = OLLMrpc.args("i",
					(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
					(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
					(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN))
			};
```

#### Remove

```vala
				var list = new OLLMrpc.Request() {
					id = pass + 2, method = "MonitorCheck.issues", connection = controller
				};
```

#### Replace with

```vala
				var list = new OLLMrpc.Request() {
					id = pass + 2, method = "MonitorCheck.issues", connection = controller,
					args = OLLMrpc.args("i",
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
						(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN))
				};
```

#### Remove

```vala
		var remaining = new OLLMrpc.Request() {
			id = 109, connection = controller, method = "MonitorCheck.issues"
		};
```

#### Replace with

```vala
		var remaining = new OLLMrpc.Request() {
			id = 109, connection = controller, method = "MonitorCheck.issues",
			args = OLLMrpc.args("i",
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN))
		};
```

#### Add

After `assert(rows.size == 2 && rows.get(0).check_id == ids[2] && rows.get(1).check_id == ids[0]);`.

```vala
		var all_list = new OLLMrpc.Request() {
			id = 110, connection = controller, method = "MonitorCheck.issues",
			args = OLLMrpc.args("i", 0)
		};
		assert(all_list.dispatch());
		assert(controller.response.error == null && controller.response.msg == "ok");
		var all_rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) controller.response.retval.get_object();
		assert(all_rows.size == 3);
```

### 24. `server/tests/monitoring-agent.vala` — `states` argument

- Why: this test still calls `MonitorCheck.issues` with no arguments.
- Where: `issues_size`.
- Depends on: 2.

#### Remove

```vala
		var request = new OLLMrpc.Request() {
			id = 11, method = "MonitorCheck.issues", connection = controller
		};
```

#### Replace with

```vala
		var request = new OLLMrpc.Request() {
			id = 11, method = "MonitorCheck.issues", connection = controller,
			args = OLLMrpc.args("i",
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN))
		};
```

### 25. `server/tests/monitoring-defaults.vala` — assets `current_state`

- Why: `MonitorSummary.assets` now returns `current_state`. This fixture has no `monitor_state` rows, so each asset is unchecked.
- Where: assets asserts.
- Depends on: 12.

#### Remove

```vala
					assert(assets.size == 2 && assets.get(0).view_machine == "branch");
					assert(assets.get(0).enabled == (i == 13 || i == 18 ? -1 : 0));
```

#### Replace with

```vala
					assert(assets.size == 2 && assets.get(0).view_machine == "branch");
					assert(assets.get(0).enabled == (i == 13 || i == 18 ? -1 : 0));
					assert(assets.get(0).current_state == -1 && assets.get(1).current_state == -1);
```

### 26. `CHANGELOG.md` — unreleased notes

- Why: the unreleased 0.1.158 notes record the issues flag and the Edit Monitor Assets icon.
- Where: `## [0.1.158]` **Changed**.
- Depends on: 2, 6, 9, 14.

#### Add

Under **Changed**, after the Monitoring machine labels bullet.

```markdown
- ``MonitorCheck.issues`` takes a bitwise ``states`` flag. Active Issues has independent OK, untested, Warning, and Critical dots, plus a machine picker. Monitors has its own machine picker. A wide Active Issues toolbar button is Refresh. Dashboard Warnings presses Warning and untested. Edit Monitor Assets shows that check's state icon left of the machine name.
```

### LLM

- ℹ️ Split from 2026-12-20-ISSUE-android-review-easy-wins.md Phase 3.2 on 2026-12-23. Narrow Monitoring layout stays Phase 3.1 on that checklist.
- ℹ️ 2026-12-23: green control lists current OK results in the Active Issues grid. Default **All** stays current issues. Machine picker defaults to **All**.
- ℹ️ Active Issues and Monitors each have their own picker. Monitors picker keeps checks that the chosen machine has.
- ℹ️ Assets black is Unknown or unchecked. No no-monitors state.
- ℹ️ 2026-12-23: Proposed fix rewritten so every change is a Remove / Replace with / Add fence.
- ℹ️ Dashboard **Warnings** still opens `show_issues("warning")`. It does not already open the black **All** dot.
- ℹ️ `show_issues` and `show_status` take `CheckStatus`. Dashboard **Warnings** passes `WARNING`, and Active Issues then presses Warning and untested.
- ℹ️ 2026-12-23: `MonitorCheck.ok` and `MonitorCheck.states` are dropped. OK rows come from `MonitorCheck.issues` with bitwise `states`.
- ℹ️ Filter and RPC share the same bits: `1 << current_state`. `0` means every current state. Default Active Issues mask is `14`.
- ℹ️ 2026-12-23: the state icon is Edit Monitor → Assets, not Assets → Machines. `MonitorSummary.assets` joins `monitor_state` and returns `current_state`. A missing result is unchecked.
- ℹ️ `Store.SystemInfo` does not read monitor results. Assets Machines is unchanged.
- ℹ️ Active Issues and Monitors each construct `MachineDrop`. `fill` loads `Store.SystemInfo`.
- ℹ️ `CheckStatus` is always written with the `Argus.Shared.Monitoring` prefix.
- ℹ️ Monitoring LXC labels already use parent host and `view_name`. The jigsaw is on Assets Machines, not in the Monitoring Machine text cell.
- ℹ️ Warning and Unknown both use `.status-warn` on check rows today. Edit Monitor Assets uses black for Unknown or unchecked.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/guide-to-writing-plans.md`
- ℹ️ `controller/tab/Monitoring/Issues.vala`
- ℹ️ `controller/tab/Monitoring/Services.vala`
- ℹ️ `controller/tab/Monitoring/Page.vala`
- ℹ️ `controller/tab/Monitoring/EditAssets.vala`
- ℹ️ `controller/filter/MonitorIssues.vala`
- ℹ️ `controller/filter/MonitorServices.vala`
- ℹ️ `controller/tab/Dashboard.vala`
- ℹ️ `controller/store/Monitoring/Issues.vala`
- ℹ️ `controller/store/Monitoring/EditAssets.vala`
- ℹ️ `controller/tab/column_renderer/MonitorStatus.vala`
- ℹ️ `server/SQT/MonitorCheck.vala`
- ℹ️ `server/SQV/MonitorSummary.vala`
- ℹ️ `shared/SQV/MonitorAsset.vala`
- ℹ️ `docs/rpc-commands.md`
- ℹ️ `docs/rpc-upgrades.md`
