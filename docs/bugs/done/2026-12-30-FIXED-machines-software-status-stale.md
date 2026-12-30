# Assets Machines S/W icon stays stale after an update

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 The software version icon on the main asset list is not refreshing after any kind of update.
- 🔷 I don't know if we're triggering when the software updates, whether the asset is flagged as dirty.
- 🔷 Some kind of hash map would be more suitable than storing the binding on the cell.
- 🔷 The binding paint should be a helper method, something like sync value.

### Success scenario

- After a machine's software updates, the S/W icon on Assets → Machines shows the new status while that page stays open.
- After any other machines-list update, that same S/W icon still matches the row.
- The OS icon on that list also matches the row after an update.
- A host the operator expanded stays expanded after the list updates.
- A recycled S/W or OS cell follows the machine currently on that row.

### Current behavior

- What you said
  - The software version icon on the main asset list is not refreshing after any kind of update.
  - You asked whether a software update flags the asset as dirty.
  - You asked why the proposal stores the binding on the cell.
  - You said some kind of hash map would be more suitable.
  - You asked for the binding paint to be a helper method, something like sync value.
- Tool calls
  - `Read` `docs/bug-fix-process.md`
  - `Read` `docs/guide-to-writing-bug-reports.md`
  - `Read` `controller/tab/Asset/SystemInfo.vala`
  - `Read` `controller/resources/columns/system_info.csv`
  - `Read` `controller/resources/columns/system_info.narrow.csv`
  - `Read` `controller/tab/column_renderer/Status.vala`
  - `Read` `controller/store/SystemInfo.vala`
  - `Read` `controller/tab/column_renderer/ColumnRenderer.vala`
  - `Read` `controller/Window.vala`
  - `Read` `shared/OSQuery/PackageUpdates.vala`
  - `Read` `shared/OSQuery/SystemInfo.vala`
  - `Read` `server/OSQuery.vala`
  - `Read` `~/.cache/argusrm/controller.log`
  - `Read` `controller/tab/column_renderer/MonitorStatus.vala`
  - `Read` `controller/tab/Base.vala`
  - `Shell` `strings /home/alan/.cache/argusrm/controller.log`
  - `Shell` `strings /home/alan/.cache/argusrm/server.log`
  - `Read` `controller/store/DebPackages.vala`
  - `Read` `agent/linux/PackageMonitor.vala`
  - `Write` `/tmp/status-rebind-probe.py`
  - `Shell` `python3 /tmp/status-rebind-probe.py`
  - `Write` `docs/bugs/2026-12-30-ISSUE-machines-software-status-stale.md`
  - `Read` `docs/bugs/2026-12-30-ISSUE-machines-software-status-stale.md`
  - `Grep` `argus-column-binding`
- Observable outcome
  - Assets → Machines was not opened in this session.
  - The S/W icon on that list was not watched across a live update.

### Codebase observed behavior

- [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala)
  - Core columns include `pkgs-status` and `os-status`.
  - The page has no `dirty` field.
  - `map` calls `store.load()`.
  - `db_changed` calls `store.load()` while the page is mapped.

```vala
			this.window.app.db_changed.connect((table, agent_id) => {
				if (agent_id < 1) {
					return;
				}
				if (table != "SystemInfo" && table != "OsVersion" &&
					table != "LoggedInUsers" && table != "PackageUpdates") {
					return;
				}
				if (this.get_mapped()) {
					this.store.load();
				}
			});
```

- [`controller/resources/columns/system_info.csv`](../../controller/resources/columns/system_info.csv)
  - S/W is `pkgs-status`, format `status`.
  - OS is `os-status`, format `status`.
- [`controller/resources/columns/system_info.narrow.csv`](../../controller/resources/columns/system_info.narrow.csv)
  - The same two `status` columns are on the narrow list.
- [`shared/OSQuery/PackageUpdates.vala`](../../shared/OSQuery/PackageUpdates.vala)
  - `sync` writes `os_version.pkgs_status` from the pending-name count.

```vala
				updated_os.pkgs_status = seen.size == 0 ? 1 : 0;
```

- [`server/OSQuery.vala`](../../server/OSQuery.vala)
  - `sync` broadcasts `event.osquery` with the table name.
- [`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala)
  - `list` sets `pkgs_status` from `package_updates`.
  - `list` sets `os_status` from the matched release.
- [`controller/store/SystemInfo.vala`](../../controller/store/SystemInfo.vala)
  - A later `load` copies onto the row already held.
  - That copy does not emit `items_changed`.
  - `load` then calls `this.live.changed(Gtk.FilterChange.DIFFERENT)`.

```vala
				var current = this.by_id.get(id);
				var was_gone = current.deleted_dt != 0;
				current.copy_from(row, {});
```

- [`controller/tab/column_renderer/Status.vala`](../../controller/tab/column_renderer/Status.vala)
  - `on_bind` reads the int property once.
  - `on_bind` paints the circle from that read.
  - `on_bind` does not bind the property.
  - The class has no binding map.

```vala
			var value = GLib.Value(GLib.Type.INT);
			((GLib.Object) row).get_property(prop.name, ref value);
			var flag = value.get_int();
```

- [`controller/tab/column_renderer/MonitorStatus.vala`](../../controller/tab/column_renderer/MonitorStatus.vala)
  - `on_bind` binds the status property onto the cell.
  - That binding is stored with `set_data` on `item.child`.
- [`controller/tab/column_renderer/ColumnRenderer.vala`](../../controller/tab/column_renderer/ColumnRenderer.vala)
  - `on_unbind` reads `argus-column-binding` from `item.child` and unbinds it.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala)
  - The default text cell writes the label in bind.
  - Date cells write the label in bind.
  - Bound columns also store `argus-column-binding` with `set_data`.

### Debugging

#### Current debug output

- `/tmp/status-rebind-probe.py`, 2026-12-30. One row, bind-once label, `FilterListModel` incremental off, `TreeListModel`, `ColumnView`.
  - ```
after map: ['0']
after property 1, no filter: ['0']
after DIFFERENT: ['0']
after property 0, no rebind: ['0']
```
  - The label stayed `0` after the property became `1`, and after `DIFFERENT`.

- `~/.cache/argusrm/controller.log`, controller start 2026-12-30 14:00.
  - ```
14:01:14.125664: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=15 method=SystemInfo.list
```
  - This start listed machines. It has no later `event.osquery` line.

#### Debug code added (remove when complete)

None in the product tree. The probe is `/tmp/status-rebind-probe.py`.

### Proposed fix

- A later Machines list copies onto the row already on screen.
- The S/W and OS circles have to follow that property.
- `Status` keeps each live binding in a `Gee.HashMap` keyed by the cell widget.
- `sync_value` paints the circle from the bound int.
- The bind transform calls `sync_value`.
- `on_unbind` drops that map entry, so a recycled cell does not keep the previous row.
- Replacing the row would drop the expanded tree.
- Machines already reloads on `PackageUpdates`.
- Dirty is not the missing step on this page.

### ✔️ 1. `controller/tab/column_renderer/Status.vala` — keep cell bindings in a HashMap

**Why:** `on_bind` reads the flag once. `copy_from` then changes `pkgs_status` and `os_status` on the held row. The circle keeps the old colour. The live binding has to be dropped when the cell is recycled.

**Where:** class body, `on_bind`, `sync_value`, and a new `on_unbind` override.

**Depends on:** none.

#### Add — `bindings` field after `register`

The map holds the live binding for each recycled status cell.

```vala
		/**
		 * Live status binding for each recycled cell widget.
		 *
		 * The key is ''item.child''. ''on_bind'' stores the binding.
		 * ''on_unbind'' drops it.
		 */
		private Gee.HashMap<Gtk.Widget, GLib.Binding> bindings {
			get; set; default = new Gee.HashMap<Gtk.Widget, GLib.Binding>();
		}
```

#### Remove

```vala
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
			var name = this.column.name;
			var prop = row.get_class().find_property(name);
			if (prop == null || prop.value_type != GLib.Type.INT) {
				return;
			}
			var value = GLib.Value(GLib.Type.INT);
			((GLib.Object) row).get_property(prop.name, ref value);
			var flag = value.get_int();
			var cell = (Gtk.Box) item.child;
			var dot = (Gtk.Box) cell.get_first_child();
			dot.remove_css_class("status-ok");
			dot.remove_css_class("status-warn");
			dot.remove_css_class("status-bad");
			if (this.column.format == "update-status") {
				dot.visible = flag > 0;
				if (flag > 0) {
					dot.add_css_class("status-bad");
				}
				cell.tooltip_text = null;
				return;
			}
			dot.visible = flag == 0 || flag == 1 || flag == 2;
			switch (flag) {
				case 1:
					dot.add_css_class("status-ok");
					break;

				case 2:
					dot.add_css_class("status-warn");
					break;

				case 0:
					dot.add_css_class("status-bad");
					break;

				default:
					break;
			}
			cell.tooltip_text = null;
			var tip_prop = row.get_class().find_property("tooltip-" + name);
			if (tip_prop == null || tip_prop.value_type != GLib.Type.STRING) {
				return;
			}
			var tip_val = GLib.Value(GLib.Type.STRING);
			((GLib.Object) row).get_property(tip_prop.name, ref tip_val);
			var tip = tip_val.get_string();
			if (tip != null && tip != "") {
				cell.tooltip_text = tip;
			}
		}
```

#### Replace with

```vala
		/**
		 * Bind this status cell to the row property.
		 *
		 * A later change of that int repaints the circle.
		 * Any binding already held for this cell is dropped first.
		 *
		 * @param item the list item being bound
		 */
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
			var prop = row.get_class().find_property(this.column.name);
			if (prop == null || prop.value_type != GLib.Type.INT) {
				return;
			}
			if (this.bindings.has_key(item.child)) {
				this.bindings.get(item.child).unbind();
				this.bindings.unset(item.child);
			}
			var cell = (Gtk.Box) item.child;
			this.bindings.set(item.child, ((GLib.Object) row).bind_property(
				prop.name, cell.get_first_child(), "visible", GLib.BindingFlags.SYNC_CREATE,
				(link, from_value, ref to_value) => {
					to_value.set_boolean(this.sync_value(row, cell, from_value.get_int()));
					return true;
				}));
		}

		/**
		 * Drop the binding held for this recycled cell.
		 *
		 * @param item the list item being unbound
		 */
		protected override void on_unbind(Gtk.ListItem item)
		{
			if (item.child != null && this.bindings.has_key(item.child)) {
				this.bindings.get(item.child).unbind();
				this.bindings.unset(item.child);
			}
			base.on_unbind(item);
		}

		/**
		 * Paint the status circle from the bound int.
		 *
		 * Format ''update-status'' shows the circle when ''flag'' is
		 * greater than zero. Other formats use the ok, warn, and bad flags.
		 *
		 * @param row the bound row
		 * @param cell the status cell
		 * @param flag the current status int
		 * @return true when the circle is shown
		 */
		private bool sync_value(GLib.Object row, Gtk.Box cell, int flag)
		{
			var dot = (Gtk.Box) cell.get_first_child();
			dot.remove_css_class("status-ok");
			dot.remove_css_class("status-warn");
			dot.remove_css_class("status-bad");
			if (this.column.format == "update-status") {
				if (flag > 0) {
					dot.add_css_class("status-bad");
				}
				cell.tooltip_text = null;
				return flag > 0;
			}
			switch (flag) {
				case 1:
					dot.add_css_class("status-ok");
					break;

				case 2:
					dot.add_css_class("status-warn");
					break;

				case 0:
					dot.add_css_class("status-bad");
					break;

				default:
					break;
			}
			cell.tooltip_text = null;
			var tip_prop = row.get_class().find_property("tooltip-" + this.column.name);
			if (tip_prop == null || tip_prop.value_type != GLib.Type.STRING) {
				return flag == 0 || flag == 1 || flag == 2;
			}
			var tip_val = GLib.Value(GLib.Type.STRING);
			((GLib.Object) row).get_property(tip_prop.name, ref tip_val);
			var tip = tip_val.get_string();
			if (tip != null && tip != "") {
				cell.tooltip_text = tip;
			}
			return flag == 0 || flag == 1 || flag == 2;
		}
```

### LLM

- ℹ️ Assets → Machines is the main asset list. S/W is `pkgs-status`. OS is `os-status`. Both use `Status`.
- ℹ️ The Machines page does not use `dirty`. A mapped page calls `store.load()` on `PackageUpdates`. An unmapped page loads again from `map`.
- ℹ️ `PackageUpdates.sync` updates `pkgs_status`. `SystemInfo.list` reads `package_updates` for the circle. The reload path is present.
- ℹ️ In-place `copy_from` keeps the held row so an expanded host stays open. A later list used to replace `items` and rebind every cell.
- 🚫 Do not emit `items_changed` replace after `copy_from`. That drops the expanded tree.
- 🚫 Do not add a `dirty` flag on Machines for this. The list already reloads. The circle does not follow the copied property.
- 🚫 Do not store the Status binding with `set_data`. The user asked for a hash map.
- ℹ️ `ColumnRenderer.on_unbind` still looks up `argus-column-binding`. Status overrides `on_unbind` and then calls the base method.
- ℹ️ `Base` and `MonitorStatus` still use `set_data`. This report changes `Status` only.
- 💩 `Gee.HashMap<Gtk.Widget, GLib.Binding>` uses pointer identity for the cell widget. That matches one binding per recycled child.
- 💩 `copy_from` writes `pkgs_status` before `pkgs_updates`, and `os_status` before `os_eol` and `os_latest`. A bind on the status int repaints the circle. Hover count or EOL text can lag until the next bind if only those later fields change.
- 💩 Text, date, and computer-name cells on this grid also paint once. This report leaves those cells unless a later list change is visible there.
- ℹ️ Probe: `/tmp/status-rebind-probe.py`.
- ℹ️ Live verify still needs a package change while Assets → Machines stays open. Ask before starting the controller.
- ℹ️ 2026-12-30: the first draft of this report was rewritten to the bug-report guide.
- ℹ️ 2026-12-30: Proposed fix now keeps Status bindings in a HashMap keyed by the cell widget.
- ℹ️ 2026-12-30: User asked for a helper. Proposed name is `sync_value`. The bind transform calls it.
- ✔️ 2026-12-30: section 1 applied in `controller/tab/column_renderer/Status.vala`.
- ℹ️ `ninja -C build` compiled the controller Vala, then stopped: `Error writing to build log: Permission denied`. The controller binary was not fully rebuilt. Live Machines verify is still open.
- `docs/bug-fix-process.md`
- `docs/guide-to-writing-bug-reports.md`
- `controller/tab/column_renderer/Status.vala`
- `controller/tab/column_renderer/MonitorStatus.vala`
- `controller/tab/column_renderer/ColumnRenderer.vala`
- `controller/store/SystemInfo.vala`
- `controller/tab/Asset/SystemInfo.vala`
- `controller/tab/Base.vala`
- `controller/resources/columns/system_info.csv`
- `controller/resources/columns/system_info.narrow.csv`
- `shared/OSQuery/PackageUpdates.vala`
- `shared/OSQuery/SystemInfo.vala`
- `server/OSQuery.vala`
- `agent/linux/PackageMonitor.vala`
