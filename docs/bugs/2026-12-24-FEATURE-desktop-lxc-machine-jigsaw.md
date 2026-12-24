# Desktop LXC machine labels should show the parent, the jigsaw, and the container

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 This is for the desktop only.
- 🔷 On mobile we show the machine, then a dot, then the container.
- 🔷 On the desktop, show the machine, then the jigsaw, then the container.

### Success scenario

- On a wide desktop window, an LXC guest in Monitoring shows the parent name, the jigsaw, then the container name.
- A machine that is not a guest still shows its own name.
- On mobile / `is_narrow`, the same guest stays `parent · container`.
- Assets Machines on the desktop keeps the tree: parent row, then jigsaw and container under it.

### Current behavior

- What you said
  - Another one for the desktop only.
  - On mobile we show the machine and then a dot and then the container.
  - On the desktop, show the machine and the jigsaw on the container.
- Observable outcome
  - Desktop controller **0.1.159**, Monitoring → Active Issues: the Machine cell for `check_apache` reads **bee**.
  - Edit Monitor for that row also labels the machine **bee**.
  - The Machine column is plain text. There is no jigsaw in that cell.

### Codebase observed behavior

- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) `view_machine` for an LXC guest is `view_host · view_name`. The same getter is on [`shared/SQV/MonitorAsset.vala`](../../shared/SQV/MonitorAsset.vala).

```135:142:shared/SQT/MonitorState.vala
		public string view_machine {
			owned get {
				if (this.view_computer_name != "" || this.view_parent_id != 0 ||
					this.view_hostname != "" || this.view_requester != "") {
					if (this.view_parent_id != 0 && this.view_host != "") {
						return this.view_host + " · " + this.view_name;
					}
					return this.view_name;
```

- [`controller/resources/columns/monitor_issues.csv`](../../controller/resources/columns/monitor_issues.csv) Machine is `view-machine` with format `text`. [`controller/resources/columns/monitor_issues.narrow.csv`](../../controller/resources/columns/monitor_issues.narrow.csv) is the same text.
- [`controller/resources/columns/monitor_edit_assets.csv`](../../controller/resources/columns/monitor_edit_assets.csv) Machine is `view-machine` text. There is no `.narrow` file for that list.
- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) binds the sidebar machine label to `machine_name`, which is set from `asset.view_machine`.
- [`controller/widget/MachineDrop.vala`](../../controller/widget/MachineDrop.vala) already draws an LXC row as parent, jigsaw, then container, on both the closed button and the open list.
- [`controller/tab/column_renderer/TreeMachine.vala`](../../controller/tab/column_renderer/TreeMachine.vala) draws the Assets tree name: jigsaw and container on the guest row. The parent is the row above.
- [`controller/resources/columns/upgrade_machine.csv`](../../controller/resources/columns/upgrade_machine.csv) Machine is `view-computer-name` text, the container name alone.
- [`server/SQV/PackageMachine.vala`](../../server/SQV/PackageMachine.vala) `machine` is computer name, otherwise hostname, otherwise requester. It does not add the parent.
- [`controller/resources/columns/agent.csv`](../../controller/resources/columns/agent.csv) Current Hostname is `display-name` text. Design **6.1** already asks the desktop Current list for parent, jigsaw, then container.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

**Why:** Narrow Monitoring already has a compact `parent · container` string. A wide desktop cell has room for the parent name, the jigsaw, and the container name, matching MachineDrop.

**Where:** A new `machine-name` column renderer. Wide Monitoring Machine cells use it. Narrow keeps the dotted text. Other desktop machine lists wait on the open decision.

##### `controller/tab/column_renderer/MachineName.vala`

#### Add

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Tab.ColumnRenderer
{
	/**
	 * Machine name cell.
	 *
	 * A narrow window shows ''view-machine''.
	 * A wide window shows an LXC guest as parent, jigsaw, then container.
	 */
	public class MachineName : ColumnRenderer
	{
		public static void register()
		{
			ColumnRenderer.types.set("machine-name", typeof(MachineName));
		}

		protected override void on_setup(Gtk.ListItem item)
		{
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
		}

		protected override void on_bind(Gtk.ListItem item)
		{
			var row = (GLib.Object) item.item;
			if (item.child == null || row == null) {
				return;
			}
			if (row is Gtk.TreeListRow) {
				var listed = ((Gtk.TreeListRow) row).item;
				if (listed == null) {
					return;
				}
				row = listed;
			}
			var box = (Gtk.Box) item.child;
			var host_label = (Gtk.Label) box.get_first_child();
			var kind_icon = (Gtk.Image) host_label.get_next_sibling();
			var name_label = (Gtk.Label) kind_icon.get_next_sibling();
			host_label.label = "";
			host_label.visible = false;
			kind_icon.icon_name = null;
			kind_icon.visible = false;
			var machine_text = "";
			var machine_prop = row.get_class().find_property("view-machine");
			if (machine_prop != null) {
				var machine_value = GLib.Value(GLib.Type.STRING);
				row.get_property("view-machine", ref machine_value);
				machine_text = machine_value.get_string();
			}
			name_label.label = machine_text;
			name_label.tooltip_text = machine_text != "" ? machine_text : null;
			var window = this.page.get_root() as Argus.Controller.Window;
			if (window != null && window.is_narrow) {
				return;
			}
			var parent_prop = row.get_class().find_property("view-parent-id");
			var host_prop = row.get_class().find_property("view-host");
			var name_prop = row.get_class().find_property("view-name");
			if (parent_prop == null || host_prop == null || name_prop == null) {
				return;
			}
			var parent_value = GLib.Value(GLib.Type.INT64);
			row.get_property("view-parent-id", ref parent_value);
			if (parent_value.get_int64() == 0) {
				return;
			}
			var host_value = GLib.Value(GLib.Type.STRING);
			row.get_property("view-host", ref host_value);
			var host = host_value.get_string();
			var name_value = GLib.Value(GLib.Type.STRING);
			row.get_property("view-name", ref name_value);
			var shown = name_value.get_string();
			host_label.label = host;
			host_label.visible = host != "";
#if ANDROID
			kind_icon.icon_name = "application-x-addon-symbolic";
#else
			kind_icon.icon_name = "application-x-addon";
#endif
			kind_icon.visible = true;
			name_label.label = shown;
			name_label.tooltip_text = machine_text != "" ? machine_text : shown;
		}
	}
}
```

`on_setup`, `on_bind`, and `register` are the existing renderer contract.

##### `controller/tab/column_renderer/ColumnRenderer.vala`

#### Replace

```vala
			MonitorStatus.register();
			ControllerKind.register();
```

#### Replace with

```vala
			MonitorStatus.register();
			ControllerKind.register();
			MachineName.register();
```

##### `controller/meson.build`

#### Add

```meson
	'tab/column_renderer/MachineName.vala',
```

after `MonitorStatus.vala`.

##### `controller/resources/columns/monitor_issues.csv`

#### Replace

```csv
Machine,view-machine,ON,140,text,ON
```

#### Replace with

```csv
Machine,view-machine,ON,220,machine-name,ON
```

[`controller/resources/columns/monitor_issues.narrow.csv`](../../controller/resources/columns/monitor_issues.narrow.csv) stays `text`.

##### `controller/resources/columns/monitor_edit_assets.csv`

#### Replace

```csv
Machine,view-machine,ON,220,text,ON
```

#### Replace with

```csv
Machine,view-machine,ON,220,machine-name,ON
```

The renderer keeps `view_machine` on `is_narrow`.

##### `controller/dialog/EditMonitor.vala`

The sidebar label stays `view_machine` until the open decision includes that dialog. The Assets list in that dialog uses the renderer above.

### LLM

- ℹ️ Live desktop **0.1.159** is connected to `139.162.44.215:817`. Active Issues showed **bee**, not `parent · bee`. Assets earlier showed LXC children under `sg2`, so those guests have a parent on SystemInfo.
- ℹ️ If the remote server is older than **0.1.158**, `MonitorCheck.issues` still sends hostname as `view-machine` and omits the facts. The renderer would then have no parent to draw.
- ℹ️ MachineDrop already uses the jigsaw on the machine filter, including on a narrow window.
- ℹ️ Design **6.1** in `docs/windows-registration.md` already asks desktop Current for parent, jigsaw, container. That earlier note said Android lists already do the jigsaw. This review says mobile uses the dot.
- ℹ️ Package management, Software Machines, and Tasks still show the container or hostname alone.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/windows-registration.md` **6.1**
- ℹ️ `controller/widget/MachineDrop.vala`
- ℹ️ `controller/resources/columns/monitor_issues.csv`
- ℹ️ 2026-12-24: user said this desktop LXC label is UI refinement on the Android review easy wins checklist, 2026-12-20-ISSUE-android-review-easy-wins.md Phase **3.1**. This file is not the work surface.
- ℹ️ `controller/resources/columns/monitor_edit_assets.csv`
