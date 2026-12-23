# Controller logs Duplicate custom ID: view-name at startup

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Can we fix this one, the duplicate custom ID.
- 🔷 Mapping names directly onto those IDs is not a good idea. Prefix each tab so the names are unique throughout.
- 🔷 The fix for the duplicate custom id is fine. Apply that.
- 🔷 Close this up.

### Success scenario

- Starting `argusrm-controller --debug` does not print `Gtk-WARNING **: Duplicate custom ID: view-name`.
- Assets → Software → Windows still shows the Name column and the Status edit icon.
- The Status column menu checkbox still shows and hides that Status column.
- CSV database names stay the row property names. Status on the fleet package lists stays `view-name`.

### Current behavior

- What you said
  - Pasted a controller `--debug` run that reached `ScriptRepository.list`.
  - Asked to fix `Gtk-WARNING **: Duplicate custom ID: view-name`.
  - Rejected renaming the Status CSV column to `edit`.
  - Asked for a tab prefix on the custom ids so they are unique throughout.
- Observable product outcome
  - The controller window still opens.
  - GTK prints the duplicate-id warning during that startup list call.

### Codebase observed behavior

- [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) `column_menu` uses the CSV database name as the popover custom id.

```vala
item.set_attribute("custom", "s", col.name);
...
menu_popup.add_child(row, col.name);
```

- The same name is also `Gtk.ColumnViewColumn.id` and the `SimpleAction` name.
- [`controller/resources/columns/programs.csv`](../../../controller/resources/columns/programs.csv) uses `view-name` twice: Name, then Status.

```text
Name,view-name,ON,200,text,ON
...
Status,view-name,ON,48,edit,off
```

- [`controller/Window.vala`](../../../controller/Window.vala) builds [`controller/tab/Assets.vala`](../../../controller/tab/Assets.vala) at startup.
- [`controller/tab/Asset/Software.vala`](../../../controller/tab/Asset/Software.vala) constructs the Windows [`controller/tab/Asset/Programs.vala`](../../../controller/tab/Asset/Programs.vala) grid, which reads `programs.csv`.
- GTK 4 `GtkMenuSectionBox` keeps custom ids in a hash table on that popover. The warning fires when the same id is inserted twice in one menu.
- Format `edit` in `column_factory` bind returns without reading the row property.
- [`controller/dialog/PackageMachines.vala`](../../../controller/dialog/PackageMachines.vala) skips `format == "edit"` when it fills package details.
- [`controller/tab/Monitoring/Services.vala`](../../../controller/tab/Monitoring/Services.vala) looks up `columns_by_id` by database name (`check-name`, `enabled-count`).

### Debugging

#### Current debug output

- `/usr/bin/argusrm-controller --debug`, 2026-12-23 12:51, second instance while the earlier controller stayed up.

```text
12:51:36.044587: G_LOG_LEVEL_DEBUG :  : TlsSession.vala:255: id=3 method=ScriptRepository.list

(argusrm-controller:288838): Gtk-WARNING **: 12:51:37.651: Duplicate custom ID: view-name
12:51:37.951994: G_LOG_LEVEL_DEBUG :  : Session.vala:436: replied id=3
```

- Takeaway
  - One `Duplicate custom ID: view-name` during startup, after `ScriptRepository.list` starts.
  - No other duplicate custom id in that run.

- GTK 4.18 Python probe, 2026-12-23 13:04. Two popovers, then one popover with repeated ids.

```text
=== two popovers, same id view-name ===
done two popovers
=== one popover, duplicate view-name ===
(process:294995): Gtk-WARNING **: 13:04:42.916: Duplicate custom ID: view-name
done duplicate in one
=== one popover, tab-prefixed unique names ===
done prefixed
=== one popover, tab prefix but same column name twice ===
(process:294995): Gtk-WARNING **: 13:04:42.917: Duplicate custom ID: programs-view-name
done prefixed duplicate
```

- Takeaway
  - The same custom id on two popovers does not warn.
  - A tab prefix still warns when that prefixed id is used twice in one menu.

- `./build/controller/argusrm-controller --debug`, 2026-12-23 13:29, rebuilt after Phase 1. Second instance while pid 305264 stayed up. Process stopped after 15 s.

```text
13:29:36.275521: G_LOG_LEVEL_DEBUG :  : TlsSession.vala:255: id=3 method=ScriptRepository.list
13:29:38.864634: G_LOG_LEVEL_DEBUG :  : Session.vala:436: replied id=3
```

- Takeaway
  - Startup reached `ScriptRepository.list` and the reply.
  - No `Duplicate custom ID` line in that run.

#### Debug code added (remove when complete)

None.

### Proposed fix

Keep CSV database names as they are. Stop using the CSV name as the popover custom id. Build the custom id from the tab table, the column name, and the column index so every menu row has its own id.

`Gtk.ColumnViewColumn.id`, the `SimpleAction` name, and `columns_by_id` stay the database name. Those lookups are per grid, and `column_sorter` reads the row property from that name.

### Phase 1 — popover custom id is table, name, and index ✔️

#### [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) `column_menu`

#### Replace

```vala
		 *  * An ''edit'' column enables row activation by double click,
		 *    keyboard, or touch and hold.
		 *
		 * @return the group whose actions show and hide columns
```

#### Replace with

```vala
		 *  * An ''edit'' column enables row activation by double click,
		 *    keyboard, or touch and hold.
		 *  * The popover custom id is {@link table}, the column name,
		 *    and the column index. Two columns may share a database name.
		 *
		 * @return the group whose actions show and hide columns
```

#### Replace

```vala
			var first = true;
			var editable = false;
			this.insert_action_group(this.table, this.column_actions);
			foreach (var col in this.columns) {
```

#### Replace with

```vala
			var first = true;
			var editable = false;
			var menu_index = 0;
			this.insert_action_group(this.table, this.column_actions);
			foreach (var col in this.columns) {
```

#### Replace

```vala
				var item = new GLib.MenuItem(null, null);
				item.set_attribute("custom", "s", col.name);
				menu.append_item(item);
```

#### Replace with

```vala
				var menu_id = this.table + "-" + col.name + "-" + menu_index.to_string();
				var item = new GLib.MenuItem(null, null);
				item.set_attribute("custom", "s", menu_id);
				menu.append_item(item);
```

#### Replace

```vala
				menu_popup.add_child(row, col.name);
			}
```

#### Replace with

```vala
				menu_popup.add_child(row, menu_id);
				menu_index++;
			}
```

#### [`CHANGELOG.md`](../../../CHANGELOG.md)

#### Add under `## [0.1.158]` **Fixed**

```markdown
- The controller no longer logs `Duplicate custom ID: view-name` when the Windows Software grid builds its column menu.
```

### LLM

- ℹ️ User paste was `argusrm-controller` pid 287429 at 12:49:56, same warning, during `ScriptRepository.list`.
- ℹ️ `programs.narrow.csv` has Name `view-name` once and no Status row, so a narrow Windows list does not emit this warning.
- ℹ️ An earlier CSV rename of Status to `edit` was applied, then reverted. The CSVs and changelog are back to `Status,view-name`.
- ℹ️ `ninja -C build controller/argusrm-controller` failed earlier: `build/controller/argus-controller-resources.c` is `root:root`.
- 🚫 Do not rename Status in the CSV to make the custom id unique. The user rejected that.
- 🚫 Do not use `{table}-{name}` alone. The probe still warns `Duplicate custom ID: programs-view-name`.
- 🚫 Do not skip `add_child` when the id is already present.
- 🚫 Do not rekey `columns_by_id` or `SimpleAction` names in this change. `Services.vala` and `fit_columns` look up the database name.
- ✔️ User approved Phase 1. Custom ids are `{table}-{name}-{index}`. CSV names stay `view-name`.
- ✔️ `ninja -C build controller/argusrm-controller` succeeded. `--debug` start reached `ScriptRepository.list` with no `Duplicate custom ID`.
- ✅ User confirmed the duplicate custom id fix done on 2026-12-23.
- Paths
  - `docs/bug-fix-process.md`
  - `controller/tab/Base.vala`
  - `controller/resources/columns/programs.csv`
  - `controller/tab/Asset/Programs.vala`
  - `controller/tab/Asset/Software.vala`
  - `controller/Window.vala`
  - `controller/tab/Monitoring/Services.vala`
