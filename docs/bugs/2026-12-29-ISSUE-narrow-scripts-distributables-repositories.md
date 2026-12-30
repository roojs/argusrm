# Scripts, Distributables, and Repositories are hard to use on a narrow window

**Status:** ⏳

Split from Phase 14 of 2026-12-20-ISSUE-android-review-easy-wins.md. Layout below maps to **`is_narrow`**. Phone is not a test target.

### User decisions required

None.

### User reported

- 🔷 The scripts page shows a broken icon when the library is empty.
- 🔷 Scripts empty icon should be a simple fix.
- 🔷 On top of that, scripts layout on narrow.
- 🔷 Search: click to open.
- 🔷 Search bar: filter by application pull-down, and make that available on desktop.
- 🔷 Columns on mobile: script (with application/script), and description.
- 🔷 Use 60/40 split and show details in the lower 40.
- 🔷 All columns, and add a play on the lower section.
- 🔷 That is narrow only.
- 🔷 Split the bug for 14 to fix all of this.
- 🔷 Distributables: same idea.
- 🔷 Search expandable, filter platform.
- 🔷 Columns: name and version.
- 🔷 Lower 60/40 split with full details and install and archive (delete) on long press.
- 🔷 Icons on those are broken currently on mobile.
- 🔷 Repositories: make name width less on mobile, and ellipsize the URL.
- 🔷 Reuse the existing detail area design instead of hacking up a new one.
- 🔷 No shared `VerticalList` widget and no `wide` parameter on `read_columns`; each narrow detail pane gets its own class and CSV.
- 🔷 Put generic `fill_detail` in `Tab.Base`.
- 🔷 Avoid replicating the existing `.vertical-list` rendering in `fill_detail`.
- 🔷 Clean up `fill_detail`: return early on `status-` instead of two opposite branches, and rename `has_expander` to `in_expander`.
- 🔷 Do not add extra helper methods; move CSV/row data loading into a generic `KeyValueStore` so `Tab.Base.fill_detail` only renders.
- 🔷 Do not add constants; treat servers older than 0.1.157 as unhandled and drop the `MachineGeneral` 0.1.157 fallback.
- 🔷 Drop the manual child-removal loop in `fill_detail`; replace the `Gtk.ScrolledWindow` child directly.
- 🔷 Make `KeyValue.items` a plain property instead of a custom getter/setter emitting `items_changed`; manage `items` via `load(Gee.ArrayList<KeyValueData>)` and `load_object(GLib.Object)`.
- 🔷 Rename existing `Store.KeyValue` data class to `Store.KeyValueData`, and name the generic store `Store.KeyValue` (no redundant `Store` suffix inside `controller/store/`).
- 🔷 Name the file path on every `Add` / `Remove` heading in the proposal, and flip `fill_detail` to `continue` early on non-`status-` rows.
- 🔷 Extract `on_selection_changed` in `Scripts.vala`, extract `on_items_changed` and `on_selection_changed` in `Distributables.vala`, and return early on `!this.store.empty` in both `notify["empty"]` handlers (no helper for `notify["empty"]`).
- 🔷 The current version on the emulator shows the pull-down on the same row as the search box.
- 🔷 That looks like an old version.
- 🔷 We would never use that layout.

### Success scenario

- An empty Scripts page uses an icon that draws, including on the Android build.
- When `is_narrow`, Scripts search sits behind a button. The keyboard opens only after that button is pressed.
- When `is_narrow`, the application pull-down stays on the main bar beside the search button and expands to fill the remaining bar. The opened search row holds the search entry only.
- Scripts has an application pull-down on desktop as well.
- When `is_narrow`, the Scripts list shows script as application / script, and description. Repository and Play leave the grid.
- When `is_narrow` and one script is selected, the list takes 60% of the height and the lower pane takes 40%. That pane shows every Scripts column in the existing `.vertical-list` key-value layout and Play.
- A wide Scripts window keeps today’s columns, including Play on the row.
- When `is_narrow`, Distributables search sits behind a button. The platform pull-down stays on the main bar beside the search button and expands to fill the remaining bar. The opened search row holds the search entry only.
- Distributables has a platform pull-down on desktop as well.
- When `is_narrow`, the Distributables list shows name and version.
- When `is_narrow` and one distributable is selected, the list takes 60% of the height and the lower pane takes 40%. That pane shows the full row in the existing `.vertical-list` key-value layout, Install, and Archive. Archive still needs a long press.
- Install and Archive icons draw on mobile.
- When `is_narrow`, Repositories uses a shorter Name column. The URL ellipsizes instead of running off the grid.

### Current behavior

- What you said
  - Scripts empty icon should be a simple fix.
  - Scripts layout on narrow: search click to open, application pull-down on the search bar and on desktop, columns script with application/script and description, 60/40 with details and Play in the lower 40, narrow only.
  - Split bug for 14 to fix all of this.
  - Distributables: same idea, search expandable, filter platform, columns name and version, lower 60/40 with full details, install, and archive on long press. Those icons are broken on mobile.
  - Repositories: make name width less on mobile, and ellipsize the URL.
  - The emulator shows the pull-down on the same row as the search box. That looks like an old version. We would never use that layout.
- Tool calls
  - `adb devices -l`
  - `adb -s emulator-5554` `am start`, tap, swipe, and `screencap`
  - Gtk.IconTheme lookup on this desktop for the page icon names
  - `adb -s emulator-5554 shell dumpsys package org.roojs.argusrm_controller`
  - `adb -s emulator-5554 exec-out screencap` of the already-open controller
- Observable outcome
  - `emulator-5554`, controller **0.1.164**, Scripts: search is always on the bar. The grid shows Repository, Application, and Script. A swipe shows Description and Play. Play draws. There is no application pull-down and no lower pane.
  - Same session, Distributables: search is always on the bar. Install is a broken image. A swipe shows Size and Archive. Archive is a broken image.
  - Same session, Repositories: Name is wide. The URL is cut at `https://example.invalid/north-pier-`.
  - Demo Mode has scripts, so the empty Scripts icon was not on screen this pass.
  - This desktop Adwaita theme has no `text-x-script-symbolic` and no `archive-symbolic`. It has `text-x-generic-symbolic` and `system-software-install-symbolic`.
  - Later, `emulator-5554` has controller **0.1.165**, installed 2026-12-29 17:11:08. Scripts is already open. The first bar is the search button. The opened row under it is the search entry and the **Any** application pull-down on the same row.

### Codebase observed behavior

- [`controller/tab/Scripts.vala`](../../controller/tab/Scripts.vala) always puts a `Gtk.SearchEntry` on the bar. Empty page `icon_name` is `text-x-script-symbolic`.
- [`controller/resources/columns/scripts.csv`](../../controller/resources/columns/scripts.csv) columns are Repository, Application, Script, Description, and Play. There is no `scripts.narrow.csv` and no `script.csv`.
- [`controller/filter/Scripts.vala`](../../controller/filter/Scripts.vala) matches search text only. It has no application field.
- [`shared/SQT/Script.vala`](../../shared/SQT/Script.vala) has `app`, `view_file`, `view_repo`, and `description`. It has no application / script getter.
- Scripts does not connect `action_confirmed`. The Play cell still draws and emits that signal from [`controller/tab/Base.vala`](../../controller/tab/Base.vala).
- [`controller/tab/Distributables.vala`](../../controller/tab/Distributables.vala) always puts search on the bar. Install click opens Distribute. Archive hold calls `store.archive`.
- [`controller/resources/columns/distributables.csv`](../../controller/resources/columns/distributables.csv) columns are Install, Name, Platform, Version, Size, and Archive. There is no `distributables.narrow.csv` and no `distributable.csv`.
- [`controller/filter/Distributables.vala`](../../controller/filter/Distributables.vala) matches search text only. It has no platform field.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) Install uses `system-software-install-symbolic`. Archive HoldButton uses `archive-symbolic`.
- [`controller/tab/Repository.vala`](../../controller/tab/Repository.vala) expands `display-name`. [`controller/resources/columns/repository.csv`](../../controller/resources/columns/repository.csv) Name width is 200 and URL width is 240. There is no `repository.narrow.csv` and no `core_columns`.
- [`controller/store/Base.vala`](../../controller/store/Base.vala) `read_columns` loads `<table>.narrow.csv` when `window.is_narrow` and that file is packed. Singular detail CSVs like [`controller/resources/columns/monitor_issue.csv`](../../controller/resources/columns/monitor_issue.csv) have no `.narrow.csv` and load directly.
- [`controller/store/ColumnSchema.vala`](../../controller/store/ColumnSchema.vala) `display_value` formats any row property into a [`controller/store/KeyValue.vala`](../../controller/store/KeyValue.vala) entry (including `text`, `bytes`, `date`, `elapsed`, `status`, and `monitor-status`).
- [`controller/tab/Monitoring/Output.vala`](../../controller/tab/Monitoring/Output.vala) and [`controller/tab/Asset/Machine/General.vala`](../../controller/tab/Asset/Machine/General.vala) render `.vertical-list` key-value rows ([`controller/resources/style.css`](../../controller/resources/style.css)) inside a `Gtk.ScrolledWindow` with `Gtk.ListBox` (`.vertical-list-rows`, `show_separators = true`) and a horizontal `Gtk.SizeGroup`.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `fit_columns` runs on a narrow window only when `core_columns` is set. Dim-text and text labels already ellipsize at the end.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) and [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) hide search behind a button and a second row when `is_narrow`. The second row appends the search entry only. The machine pull-down stays on the main bar and `hexpand`s.
- [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) and [`controller/tab/Tasks.vala`](../../controller/tab/Tasks.vala) use the same split: the opened search row is the entry, and the OS or State pull-down stays on the main bar.
- Every `search_bar.append` in `controller/tab/` appends the search entry only. None append a `Gtk.DropDown`.
- [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) and [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) place a `Gtk.Separator` between the upper 60% list and the lower 40% detail pane, with action buttons in a top bar above the vertical list. `SystemInfo` fills an OS `Gtk.DropDown` from the loaded rows, with **Any** first.
- [`packaging/android/icons/manifest`](../../packaging/android/icons/manifest) packs a subset of Adwaita. It has `user-trash-symbolic`. It does not have `text-x-generic-symbolic` or `system-software-install-symbolic`.
- [`controller/Window.vala`](../../controller/Window.vala) `is_narrow` is always false. [`controller/android/Window.vala`](../../controller/android/Window.vala) `is_narrow` is portrait.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Edits are **Remove** / **Replace with** / **Add** from the tree. Apply in order.

### Phase 1 — Empty scripts icon and mobile action icons

**Why:** `text-x-script-symbolic` is missing. Distributables Install and Archive icons do not draw on the Android build. `archive-symbolic` is also missing from this desktop Adwaita theme.

**Where:** [`controller/tab/Scripts.vala`](../../controller/tab/Scripts.vala) empty page; [`controller/tab/Base.vala`](../../controller/tab/Base.vala) archive icon; [`packaging/android/icons/manifest`](../../packaging/android/icons/manifest).

**Depends on:** none.

#### Remove — `controller/tab/Scripts.vala`: empty icon

```vala
				icon_name = "text-x-script-symbolic",
```

#### Replace with

```vala
				icon_name = "text-x-generic-symbolic",
```

#### Remove — `controller/tab/Base.vala`: archive setup icon

```vala
						if (format == "archive") {
							hold_button.icon_name = "archive-symbolic";
						}
```

#### Replace with

```vala
						if (format == "archive") {
							hold_button.icon_name = "user-trash-symbolic";
						}
```

#### Remove — `controller/tab/Base.vala`: archive bind icon

```vala
						archive_button.icon_name = "archive-symbolic";
```

#### Replace with

```vala
						archive_button.icon_name = "user-trash-symbolic";
```

#### Add — `packaging/android/icons/manifest`: after `package-x-generic-symbolic`

```
symbolic/mimetypes/text-x-generic-symbolic.svg	Adwaita	symbolic/mimetypes/text-x-generic-symbolic.svg
symbolic/legacy/system-software-install-symbolic.svg	Adwaita	symbolic/legacy/system-software-install-symbolic.svg
```

### Phase 2 — Generic `Store.KeyValue`, Scripts search, application filter, narrow columns, and 60/40 details

**Why:** the narrow Scripts grid keeps the wide columns, search is always open, and there is no application filter or detail pane. Renaming the data item to `Store.KeyValueData`, putting CSV/row data loading into a generic `Store.KeyValue` (replacing `Store.Monitoring.IssueGeneral` and inherited by `Store.MachineGeneral`), and putting rendering into `Tab.Base.fill_detail` separates data from view and removes the duplicated `.vertical-list` builders.

**Where:** rename [`controller/store/KeyValue.vala`](../../controller/store/KeyValue.vala) to `controller/store/KeyValueData.vala`; new [`controller/store/KeyValue.vala`](../../controller/store/KeyValue.vala); [`controller/store/ColumnSchema.vala`](../../controller/store/ColumnSchema.vala); [`controller/store/MachineGeneral.vala`](../../controller/store/MachineGeneral.vala); delete [`controller/store/Monitoring/IssueGeneral.vala`](../../controller/store/Monitoring/IssueGeneral.vala); [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md); [`controller/tab/Base.vala`](../../controller/tab/Base.vala); [`controller/tab/Asset/Machine/General.vala`](../../controller/tab/Asset/Machine/General.vala); [`controller/tab/Monitoring/Output.vala`](../../controller/tab/Monitoring/Output.vala); [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala); [`shared/SQT/Script.vala`](../../shared/SQT/Script.vala); [`controller/filter/Scripts.vala`](../../controller/filter/Scripts.vala); new [`controller/resources/columns/scripts.narrow.csv`](../../controller/resources/columns/scripts.narrow.csv); new [`controller/resources/columns/script.csv`](../../controller/resources/columns/script.csv); [`controller/resources/argusrm.gresource.xml`](../../controller/resources/argusrm.gresource.xml); new [`controller/tab/ScriptDetail.vala`](../../controller/tab/ScriptDetail.vala); [`controller/meson.build`](../../controller/meson.build); [`docs/meson.build`](../../docs/meson.build); [`controller/tab/Scripts.vala`](../../controller/tab/Scripts.vala).

**Depends on:** Phase 1 empty icon.

#### Add — `controller/store/KeyValueData.vala` (renamed from existing `controller/store/KeyValue.vala`)

Move [`controller/store/KeyValue.vala`](../../controller/store/KeyValue.vala) to `controller/store/KeyValueData.vala` and rename the class from `KeyValue` to `KeyValueData`:

```vala
	public class KeyValueData : GLib.Object
```

#### Add — `controller/store/KeyValue.vala`

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.Store
{
	/**
	 * Generic {@link GLib.ListModel} of {@link KeyValueData} rows backed by
	 * a column CSV.
	 *
	 * Loads ''<table>.csv'' once via {@link Base.read_columns}.
	 * {@link load} replaces {@link items} and emits ''items_changed''.
	 * {@link load_object} formats each visible column of a single
	 * {@link GLib.Object} row and passes the result to {@link load};
	 * {@link clear} empties the list. Subclasses such as
	 * {@link MachineGeneral} populate rows from RPC calls and pass them
	 * to {@link load}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.KeyValue("script");
	 * store.load_object(row);
	 * }}}
	 */
	public class KeyValue : GLib.Object, GLib.ListModel, Base
	{
		protected Gee.ArrayList<ColumnSchema> cols {
			get; set; default = new Gee.ArrayList<ColumnSchema>();
		}

		/**
		 * Current rows.
		 */
		public Gee.ArrayList<KeyValueData> items {
			get; private set; default = new Gee.ArrayList<KeyValueData>();
		}

		/**
		 * Read ''<table>.csv'' for later {@link load_object} or subclass loads.
		 *
		 * @param table file name under columns without ''.csv''
		 * @param has_indent true when column 0 is indent
		 */
		public KeyValue(string table, bool has_indent = false)
		{
			Object();
			this.cols = this.read_columns(table, has_indent);
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(KeyValueData);
		}

		/**
		 * Number of entries in this list.
		 */
		public uint get_n_items()
		{
			return (uint) this.items.size;
		}

		/**
		 * Entry at ''position''.
		 *
		 * @param position zero-based index
		 * @return the entry, or null when ''position'' is past the end
		 */
		public GLib.Object? get_item(uint position)
		{
			if (position >= (uint) this.items.size) {
				return null;
			}
			return this.items.get((int) position);
		}

		/**
		 * Replace {@link items} with ''rows'' and emit ''items_changed''.
		 *
		 * @param rows replacement key-value rows
		 */
		public void load(Gee.ArrayList<KeyValueData> rows)
		{
			var removed = (uint) this.items.size;
			this.items = rows;
			this.items_changed(0, removed, (uint) rows.size);
		}

		/**
		 * Replace {@link items} with the visible fields of ''row''.
		 *
		 * @param row selected row object
		 */
		public void load_object(GLib.Object row)
		{
			var built = new Gee.ArrayList<KeyValueData>();
			foreach (var col in this.cols) {
				if (!col.visible) {
					continue;
				}
				built.add(col.display_value(row));
			}
			this.load(built);
		}

		/**
		 * Drop every row.
		 */
		public void clear()
		{
			if (this.items.size == 0) {
				return;
			}
			this.load(new Gee.ArrayList<KeyValueData>());
		}
	}
}
```

#### Remove — `controller/store/ColumnSchema.vala`: `display_value` return type (lines 85–92)

```vala
		/**
		 * Format ''row'' for this schema entry into a {@link KeyValue}.
		 *
		 * @param row source row object
		 * @return formatted key-value entry
		 */
		public KeyValue display_value(GLib.Object row)
		{
			var ret = new KeyValue() {
```

#### Replace with

```vala
		/**
		 * Format ''row'' for this schema entry into a {@link KeyValueData}.
		 *
		 * @param row source row object
		 * @return formatted key-value entry
		 */
		public KeyValueData display_value(GLib.Object row)
		{
			var ret = new KeyValueData() {
```

#### Remove — `controller/store/Monitoring/IssueGeneral.vala`

Delete [`controller/store/Monitoring/IssueGeneral.vala`](../../controller/store/Monitoring/IssueGeneral.vala) (replaced by `new Argus.Controller.Store.KeyValue("monitor_issue")`).

#### Remove — `controller/meson.build`: store entries

```meson
	'store/KeyValue.vala',
```

and

```meson
	'store/Monitoring/IssueGeneral.vala',
```

#### Replace with

```meson
	'store/KeyValueData.vala',
	'store/KeyValue.vala',
```

(with `'store/Monitoring/IssueGeneral.vala',` removed).

#### Remove — `docs/meson.build`: store entries

```meson
  '../controller/store/KeyValue.vala',
```

and

```meson
  '../controller/store/Monitoring/IssueGeneral.vala',
```

#### Replace with

```meson
  '../controller/store/KeyValueData.vala',
  '../controller/store/KeyValue.vala',
```

(with `'../controller/store/Monitoring/IssueGeneral.vala',` removed).

#### Remove — `controller/store/MachineGeneral.vala` duplicated `ListModel`/`items`/`cols` boilerplate and `< 0.1.157` fallback (lines 38–165)

```vala
	public class MachineGeneral : GLib.Object, GLib.ListModel, Base
	{
		const string DETAIL_SINCE = "0.1.157";

		public Application app;
		private Gee.ArrayList<KeyValue> items_store {
			get; set; default = new Gee.ArrayList<KeyValue>();
		}
		private Gee.ArrayList<ColumnSchema> cols {
			get; set; default = new Gee.ArrayList<ColumnSchema>();
		}
		private Gee.ArrayList<KeyValue> built {
			get; set; default = new Gee.ArrayList<KeyValue>();
		}
		private int epoch = 0;
		public int loaded_agent { get; private set; default = -1; }
		public bool desktop { get; private set; default = false; }
		public string hostname { get; private set; default = ""; }
		private Argus.Shared.OSQuery.SystemInfo delete_me_after_0_1_157 {
			get; set; default = new Argus.Shared.OSQuery.SystemInfo();
		}

		/**
		 * Rows from the last load. This list is the model.
		 */
		public Gee.ArrayList<KeyValue> items {
			get {
				return this.items_store;
			}
			private set {
				if (this.items_store == value) {
					return;
				}
				var removed = (uint) this.items_store.size;
				this.items_store = value;
				this.items_changed(0, removed, (uint) value.size);
			}
		}

		/**
		 * True while subquery RPC calls are in flight.
		 */
		public bool busy { get; private set; default = false; }

		/**
		 * One of the subquery calls failed.
		 *
		 * @param heading short title for the notice
		 * @param message server or transport text
		 */
		public signal void failed(string heading, string message);

		/**
		 * @param app the controller process
		 */
		public MachineGeneral(Application app)
		{
			Object();
			this.app = app;
			this.cols = this.read_columns("machine_general", true);
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(KeyValue);
		}

		/**
		 * Number of entries in this list.
		 */
		public uint get_n_items()
		{
			return (uint) this.items.size;
		}

		/**
		 * Entry at ''position''.
		 *
		 * @param position zero-based index
		 * @return the entry, or null when ''position'' is past the end
		 */
		public GLib.Object? get_item(uint position)
		{
			if (position >= (uint) this.items.size) {
				return null;
			}
			return this.items.get((int) position);
		}

		/**
		 * Fetch General tab slices for ''agent_id'' and replace
		 * {@link items} using ''machine_general.csv''.
		 *
		 * @param agent_id selected machine agent id
		 */
		public async void load(int agent_id)
		{
			if (this.busy && agent_id == this.loaded_agent) {
				return;
			}
			this.busy = true;
			if (agent_id != this.loaded_agent) {
				this.desktop = false;
				this.hostname = "";
				if (this.items_store.size > 0) {
					this.items = new Gee.ArrayList<KeyValue>();
				}
			}
			this.loaded_agent = agent_id;
			this.epoch++;
			this.built = new Gee.ArrayList<KeyValue>();
			this.delete_me_after_0_1_157 = new Argus.Shared.OSQuery.SystemInfo();
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null && live.hello.compare(DETAIL_SINCE, 3) >= 0) {
				if (!yield this.load_detail(agent_id)) {
					return;
				}
			} else {
				if (!yield this.load_lists(agent_id)) {
					return;
				}
			}
			this.items = this.built;
			this.busy = false;
		}
```

#### Replace with

```vala
	public class MachineGeneral : KeyValue
	{
		public Application app;
		private Gee.ArrayList<KeyValueData> built {
			get; set; default = new Gee.ArrayList<KeyValueData>();
		}
		private int epoch = 0;
		public int loaded_agent { get; private set; default = -1; }
		public bool desktop { get; private set; default = false; }
		public string hostname { get; private set; default = ""; }

		/**
		 * True while subquery RPC calls are in flight.
		 */
		public bool busy { get; private set; default = false; }

		/**
		 * One of the subquery calls failed.
		 *
		 * @param heading short title for the notice
		 * @param message server or transport text
		 */
		public signal void failed(string heading, string message);

		/**
		 * @param app the controller process
		 */
		public MachineGeneral(Application app)
		{
			base("machine_general", true);
			this.app = app;
		}

		/**
		 * Fetch General tab slices for ''agent_id'' and replace
		 * {@link items} using ''machine_general.csv''.
		 *
		 * @param agent_id selected machine agent id
		 */
		public async void load_agent(int agent_id)
		{
			if (this.busy && agent_id == this.loaded_agent) {
				return;
			}
			this.busy = true;
			if (agent_id != this.loaded_agent) {
				this.desktop = false;
				this.hostname = "";
				this.clear();
			}
			this.loaded_agent = agent_id;
			this.epoch++;
			this.built = new Gee.ArrayList<KeyValueData>();
			if (!yield this.load_detail(agent_id)) {
				return;
			}
			this.load(this.built);
			this.busy = false;
		}
```

#### Remove — `controller/store/MachineGeneral.vala`: `append_cpus` `KeyValue` instantiation (line 313)

```vala
				this.built.add(new KeyValue() {
```

#### Replace with

```vala
				this.built.add(new KeyValueData() {
```

#### Remove — `controller/store/MachineGeneral.vala` `< 0.1.157` fallback methods and assignment

Delete `load_lists` (lines 219–246), `this.delete_me_after_0_1_157 = info;` in `append_section` (line 263), `load_cpu_section` (lines 327–366), `delete_me_when_no_server_older_than_0_1_157` (lines 368–468), and `load_section` (lines 470–517) in [`controller/store/MachineGeneral.vala`](../../controller/store/MachineGeneral.vala).

#### Remove — `docs/rpc-upgrades.md` `MachineGeneral.detail` fallback sentence (line 84)

```markdown
A new controller call. Arguments `i` (`agent_id`). Reply `retval` `o`: `Argus.MachineGeneralDetail` with `system_info`, `agent`, `os_version`, `os_releases`, `uptime`, and `cpus` (every `cpu_info` row for that host). `Agent.connected` is set from the open app sockets on the server. A server older than 0.1.157 has no handler. A controller at 0.1.157 or newer still talks to that server and keeps the six separate list calls when its hello version is below 0.1.157. Agents do not call this.
```

#### Replace with

```markdown
A new controller call. Arguments `i` (`agent_id`). Reply `retval` `o`: `Argus.MachineGeneralDetail` with `system_info`, `agent`, `os_version`, `os_releases`, `uptime`, and `cpus` (every `cpu_info` row for that host). `Agent.connected` is set from the open app sockets on the server. A server older than 0.1.157 has no handler and is no longer supported by `MachineGeneral` (the six-list-call fallback was dropped). Agents do not call this.
```

#### Add — `controller/tab/Base.vala`: `detail_scroll` field (after `dirty`)

```vala
		/**
		 * Scrolled container whose child is replaced by {@link fill_detail}.
		 */
		protected Gtk.ScrolledWindow detail_scroll;
```

#### Add — `controller/tab/Base.vala`: `detail_scroll` init in `Base` constructor (after `this.child = this.toasts;`)

```vala
			this.detail_scroll = new Gtk.ScrolledWindow() {
				hexpand = true,
				vexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			};
```

#### Add — `controller/tab/Base.vala`: `fill_detail` method (before `load`)

```vala
		/**
		 * Render {@link Argus.Controller.Store.KeyValue.items} into
		 * {@link detail_scroll}.
		 *
		 * Replaces {@link detail_scroll}'s child with a fresh ''.vertical-list''
		 * box. Renders collapsible {@link Gtk.Expander} sections when expander
		 * rows are present, otherwise one flat {@link Gtk.ListBox}.
		 *
		 * @param store key-value store backing this detail view
		 */
		public virtual void fill_detail(Argus.Controller.Store.KeyValue store)
		{
			var list = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				css_classes = { "vertical-list" },
				hexpand = true,
				valign = Gtk.Align.START
			};
			this.detail_scroll.child = list;
			if (store.items.size == 0) {
				return;
			}
			var key_group = new Gtk.SizeGroup(Gtk.SizeGroupMode.HORIZONTAL);
			var section = new Gtk.ListBox() {
				selection_mode = Gtk.SelectionMode.NONE,
				show_separators = true,
				css_classes = { "vertical-list-rows" },
				hexpand = true
			};
			var in_expander = false;
			if (!store.items.get(0).expander) {
				list.append(section);
			}
			foreach (var entry in store.items) {
				if (entry.expander) {
					section = new Gtk.ListBox() {
						selection_mode = Gtk.SelectionMode.NONE,
						show_separators = true,
						css_classes = { "vertical-list-rows" },
						hexpand = true
					};
					list.append(new Gtk.Expander(entry.key) {
						expanded = entry.expanded,
						css_classes = { "vertical-list-expander" },
						child = section
					});
					in_expander = true;
					continue;
				}
				if (in_expander && entry.indent == 0) {
					section = new Gtk.ListBox() {
						selection_mode = Gtk.SelectionMode.NONE,
						show_separators = true,
						css_classes = { "vertical-list-rows" },
						hexpand = true
					};
					list.append(section);
					in_expander = false;
				}
				var line = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
					css_classes = { "vertical-list-row" },
					margin_start = entry.indent > 1 ? (entry.indent - 1) * 16 : 0,
					hexpand = true
				};
				var key_label = new Gtk.Label(entry.key) {
					xalign = 0,
					yalign = 0,
					css_classes = { "dim-label", "vertical-list-key" }
				};
				key_group.add_widget(key_label);
				line.append(key_label);
				section.append(line);
				var val_label = new Gtk.Label(entry.val) {
					xalign = 0,
					yalign = 0,
					hexpand = true,
					wrap = true,
					wrap_mode = Pango.WrapMode.WORD_CHAR,
					selectable = true,
					valign = Gtk.Align.START,
					css_classes = { "vertical-list-value" }
				};
				if (!entry.css_class.has_prefix("status-")) {
					if (entry.css_class != "") {
						val_label.add_css_class(entry.css_class);
					}
					if (entry.tooltip != "") {
						val_label.tooltip_text = entry.tooltip;
					}
					line.append(val_label);
					continue;
				}
				var status_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
					hexpand = true
				};
				status_box.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					css_classes = { "status-dot", entry.css_class },
					halign = Gtk.Align.START,
					valign = Gtk.Align.CENTER
				});
				status_box.append(val_label);
				if (entry.tooltip != "") {
					status_box.tooltip_text = entry.tooltip;
				}
				line.append(status_box);
			}
		}
```

#### Remove — `controller/tab/Asset/Machine/General.vala` `list` field and scroll wiring

```vala
		public Argus.Controller.Store.MachineGeneral store { get; private set; }
		private Gtk.Box list;

		/**
		 * Build the per-machine General vertical key-value view.
		 *
		 * @param window the window this page belongs to
		 */
		public General(Argus.Controller.Window window)
		{
			base("", "");
			this.window = window;
			this.store = new Argus.Controller.Store.MachineGeneral(window.app);
			this.list = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				css_classes = { "vertical-list" },
				hexpand = true,
				valign = Gtk.Align.START
			};
			this.store.items_changed.connect(() => {
				this.on_items_changed();
			});
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			var spinner = new Adw.Spinner() {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				width_request = 48,
				height_request = 48,
				visible = false,
				css_classes = { "package-wait" }
			};
			var scroll = new Gtk.ScrolledWindow() {
				child = this.list,
				hexpand = true,
				vexpand = true
			};
			var overlay = new Gtk.Overlay() {
				child = scroll,
				hexpand = true,
				vexpand = true
			};
```

#### Replace with

```vala
		public Argus.Controller.Store.MachineGeneral store { get; private set; }

		/**
		 * Build the per-machine General vertical key-value view.
		 *
		 * @param window the window this page belongs to
		 */
		public General(Argus.Controller.Window window)
		{
			base("", "");
			this.window = window;
			this.store = new Argus.Controller.Store.MachineGeneral(window.app);
			this.store.items_changed.connect(() => {
				this.fill_detail(this.store);
			});
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			var spinner = new Adw.Spinner() {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				width_request = 48,
				height_request = 48,
				visible = false,
				css_classes = { "package-wait" }
			};
			var overlay = new Gtk.Overlay() {
				child = this.detail_scroll,
				hexpand = true,
				vexpand = true
			};
```

#### Remove — `controller/tab/Asset/Machine/General.vala` `on_items_changed` (lines 134–221) and `load` call (line 230)

Delete the `on_items_changed()` docblock and body in [`controller/tab/Asset/Machine/General.vala`](../../controller/tab/Asset/Machine/General.vala), and update `load`:

```vala
			this.store.load.begin(agent_id);
```

#### Replace with

```vala
			this.store.load_agent.begin(agent_id);
```

#### Remove — `controller/tab/Monitoring/Output.vala` class header, constructor, and `on_items_changed`

```vala
	public class Output : Gtk.Box
	{
		/**
		 * Store backing this view.
		 */
		public Argus.Controller.Store.Monitoring.IssueGeneral store { get; private set; }
		private Gtk.Box list;

		/**
		 * Build the key-value list.
		 */
		public Output()
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0
			);
			this.hexpand = true;
			this.vexpand = true;
			this.store = new Argus.Controller.Store.Monitoring.IssueGeneral();
			this.list = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				css_classes = { "vertical-list" },
				hexpand = true,
				valign = Gtk.Align.START
			};
			this.store.items_changed.connect(() => {
				this.on_items_changed();
			});
			var scroll = new Gtk.ScrolledWindow() {
				child = this.list,
				hexpand = true,
				vexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			};
			this.append(scroll);
		}
```

And delete `on_items_changed()` (lines 64–139) in [`controller/tab/Monitoring/Output.vala`](../../controller/tab/Monitoring/Output.vala).

#### Replace with

```vala
	public class Output : Argus.Controller.Tab.Base
	{
		/**
		 * Store backing this view.
		 */
		public Argus.Controller.Store.KeyValue store { get; private set; }

		/**
		 * Build the key-value list.
		 */
		public Output()
		{
			base("");
			this.store = new Argus.Controller.Store.KeyValue("monitor_issue");
			this.store.items_changed.connect(() => {
				this.fill_detail(this.store);
			});
			this.content.append(this.detail_scroll);
		}
	}
```

#### Remove — `controller/tab/Monitoring/Issues.vala` line 421

```vala
			var issue = (Argus.Shared.SQT.MonitorState) selection.get_item(picked.get_nth(0));
			output.store.show(issue);
```

#### Replace with

```vala
			var issue = (Argus.Shared.SQT.MonitorState) selection.get_item(picked.get_nth(0));
			output.store.load_object(issue);
```

#### Add — `shared/SQT/Script.vala`: `view_app_file` (after `view_file`)

```vala
		/**
		 * Application and script name for the narrow Scripts column.
		 *
		 * An empty application uses {@link view_file} alone.
		 */
		public string view_app_file {
			owned get {
				if (this.app == "") {
					return this.view_file;
				}
				return this.app + " / " + this.view_file;
			}
		}
```

#### Add — `controller/filter/Scripts.vala`: `app` property (after `search`)

```vala
		/**
		 * Application pull-down. Empty means any application.
		 */
		public string app { get; set; default = ""; }
```

#### Add — `controller/filter/Scripts.vala`: `match` (before the search needle)

```vala
			if (this.app != "" && row.app != this.app) {
				return false;
			}
```

#### Add — `controller/resources/columns/scripts.narrow.csv`

```
Column header | Database name [JSON] | Visible | Width | Format | Sort

Script,view-app-file,ON,160,text,ON
Description,description,ON,180,text,ON
```

#### Add — `controller/resources/columns/script.csv`

```
Column header | Database name [JSON] | Visible | Width | Format | Sort

Repository,view-repo,ON,0,text,off
Application,app,ON,0,text,off
Script,view-file,ON,0,text,off
Description,description,ON,0,text,off
```

#### Add — `controller/resources/argusrm.gresource.xml`: after `columns/scripts.csv`

```xml
    <file>columns/scripts.narrow.csv</file>
    <file>columns/script.csv</file>
```

#### Add — `controller/tab/ScriptDetail.vala`

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.Tab
{
	/**
	 * Narrow detail pane for the selected script.
	 *
	 * Renders {@link store} (''script.csv'') using the ''.vertical-list''
	 * layout with a Play button bar above it.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var detail = new Argus.Controller.Tab.ScriptDetail();
	 * detail.store.load_object(row);
	 * }}}
	 */
	public class ScriptDetail : Argus.Controller.Tab.Base
	{
		/**
		 * Store backing this view.
		 */
		public Argus.Controller.Store.KeyValue store { get; private set; }

		/**
		 * Emitted when the Play button is clicked.
		 */
		public signal void play();

		/**
		 * Build the action bar and scrolled key-value list.
		 */
		public ScriptDetail()
		{
			base("");
			this.store = new Argus.Controller.Store.KeyValue("script");
			this.store.items_changed.connect(() => {
				this.fill_detail(this.store);
			});
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			var run = new Gtk.Button.from_icon_name("media-playback-start-symbolic") {
				tooltip_text = "Run",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			run.clicked.connect(() => {
				this.play();
			});
			bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			bar.append(run);
			this.content.append(bar);
			this.content.append(this.detail_scroll);
		}
	}
}
```

#### Add — `controller/meson.build`, before `'tab/Scripts.vala',`

```meson
	'tab/ScriptDetail.vala',
```

#### Add — `docs/meson.build`, before `'../controller/tab/Scripts.vala',`

```meson
  '../controller/tab/ScriptDetail.vala',
```

#### Remove — `controller/tab/Scripts.vala`: class fields and constructor

```vala
		public Argus.Controller.Window window;
		private Argus.Controller.Store.Script store;
		private Argus.Controller.Filters.Scripts filter;
		private Gtk.Stack body;

		/**
		 * Build the search entry and the grid.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Scripts(Argus.Controller.Window window)
		{
			base("scripts", "description");
			this.window = window;
			this.store = new Argus.Controller.Store.Script(window.app);
			this.filter = new Argus.Controller.Filters.Scripts();
			var rows = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.column_grid(rows, false);

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search repository, application, script, or description",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			var bar_spinner = new Adw.Spinner() {
				visible = false
			};
			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 12,
				margin_bottom = 12,
				margin_start = 12,
				margin_end = 12
			};
			toolbar.append(search);
			toolbar.append(bar_spinner);

			var empty = new Adw.StatusPage() {
				title = "No scripts",
				description = "This library has no files under bin/.",
				icon_name = "text-x-script-symbolic",
				vexpand = true
			};
			this.body = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.NONE
			};
			this.body.add_named(this.overlay, "list");
			this.body.add_named(empty, "empty");
			this.body.visible_child_name = "list";
			this.content.append(toolbar);
			this.content.append(this.body);
			this.store.bind_property("busy", bar_spinner, "visible",
				GLib.BindingFlags.SYNC_CREATE);
			this.store.notify["empty"].connect(() => {
				if (this.store.empty) {
					this.body.visible_child_name = "empty";
					return;
				}
				this.body.visible_child_name = "list";
			});
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.window.app.scripts_changed.connect(() => {
				this.store.load();
			});
			this.store.load();
		}
```

#### Replace with

```vala
		public Argus.Controller.Window window;
		private Argus.Controller.Store.Script store;
		private Argus.Controller.Filters.Scripts filter;
		private Gtk.Stack body;
		private Gtk.SingleSelection selection;
		private ScriptDetail detail;
		private Gtk.Separator sep;
		private Gtk.Widget split;

		/**
		 * Build the search entry, the application pull-down, and the grid.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Scripts(Argus.Controller.Window window)
		{
			base("scripts", "description");
			this.window = window;
			if (window.is_narrow) {
				this.core_columns = { "view-app-file", "description" };
			}
			this.store = new Argus.Controller.Store.Script(window.app);
			this.filter = new Argus.Controller.Filters.Scripts();
			var rows = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.column_grid(rows, false);
			this.selection = (Gtk.SingleSelection) this.grid.model;
			this.selection.autoselect = false;
			this.selection.can_unselect = true;

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search repository, application, script, or description",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			var app_names = new Gtk.StringList(null);
			app_names.append("Any");
			var app_drop = new Gtk.DropDown(
				app_names,
				new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string"));
			if (window.is_narrow) {
				app_drop.hexpand = true;
			}
			var filling = false;
			app_drop.notify["selected"].connect(() => {
				if (filling) {
					return;
				}
				var selected = app_drop.selected;
				var model = (Gtk.StringList) app_drop.model;
				var label = "";
				if (selected > 0) {
					label = model.get_string(selected);
				}
				this.filter.app = label;
			});
			this.store.items_changed.connect((position, removed, added) => {
				filling = true;
				var next = new Gtk.StringList(null);
				next.append("Any");
				var seen = new Gee.ArrayList<string>();
				var keep = next.get_n_items() - 1;
				foreach (var row in this.store.items) {
					var name = row.app.strip();
					if (name == "" || seen.contains(name)) {
						continue;
					}
					seen.add(name);
					next.append(name);
					if (name == this.filter.app) {
						keep = next.get_n_items() - 1;
					}
				}
				app_drop.model = next;
				app_drop.selected = keep;
				if (keep == 0) {
					this.filter.app = "";
				}
				filling = false;
			});
			var bar_spinner = new Adw.Spinner() {
				visible = false
			};
			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 12,
				margin_bottom = 12,
				margin_start = 12,
				margin_end = 12
			};
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12,
				hexpand = true,
				visible = false
			};
			if (window.is_narrow) {
				toolbar.spacing = 6;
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
			}
			if (!window.is_narrow) {
				toolbar.append(search);
			}
			toolbar.append(app_drop);
			toolbar.append(bar_spinner);

			var empty = new Adw.StatusPage() {
				title = "No scripts",
				description = "This library has no files under bin/.",
				icon_name = "text-x-generic-symbolic",
				vexpand = true
			};
			this.body = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.NONE
			};
			this.body.add_named(this.overlay, "list");
			this.body.add_named(empty, "empty");
			this.body.visible_child_name = "list";
			this.detail = new ScriptDetail() {
				visible = false
			};
			this.detail.play.connect(() => {
				if (this.selection.selected_item != null) {
					this.action_confirmed((GLib.Object) this.selection.selected_item);
				}
			});
			this.sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			this.split = this.body;
			if (window.is_narrow) {
				var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
					hexpand = true,
					vexpand = true
				};
				box.append(this.body);
				box.append(this.sep);
				box.append(this.detail);
				this.split = box;
			}
			this.selection.selection_changed.connect(() => {
				this.on_selection_changed();
			});
			this.content.append(toolbar);
			if (window.is_narrow) {
				this.content.append(search_bar);
			}
			this.content.append(this.split);
			this.store.bind_property("busy", bar_spinner, "visible",
				GLib.BindingFlags.SYNC_CREATE);
			this.store.notify["empty"].connect(() => {
				if (!this.store.empty) {
					this.body.visible_child_name = "list";
					return;
				}
				this.body.visible_child_name = "empty";
				this.detail.store.clear();
				this.detail.visible = false;
				this.sep.visible = false;
				this.body.vexpand = true;
				this.body.height_request = -1;
			});
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.window.app.scripts_changed.connect(() => {
				this.store.load();
			});
			this.store.load();
		}

		/**
		 * Update the narrow 60/40 detail pane for the selected script.
		 */
		private void on_selection_changed()
		{
			if (!this.window.is_narrow) {
				return;
			}
			var row = this.selection.selected_item as Argus.Shared.SQT.Script;
			if (row == null) {
				this.detail.store.clear();
				this.detail.visible = false;
				this.sep.visible = false;
				this.body.vexpand = true;
				this.body.height_request = -1;
				return;
			}
			this.detail.store.load_object(row);
			this.sep.visible = true;
			this.detail.visible = true;
			this.body.vexpand = false;
			this.body.height_request = this.split.get_height() * 6 / 10;
			if (this.body.height_request >= 1) {
				return;
			}
			this.add_tick_callback(() => {
				if (this.split.get_height() < 1) {
					return true;
				}
				this.body.height_request = this.split.get_height() * 6 / 10;
				return false;
			});
		}
```

### Phase 3 — Distributables search, platform filter, narrow columns, and 60/40 details

**Why:** the narrow Distributables grid keeps Install, Platform, Size, and Archive, search is always open, and Install and Archive icons do not draw.

**Where:** [`controller/filter/Distributables.vala`](../../controller/filter/Distributables.vala); new [`controller/resources/columns/distributables.narrow.csv`](../../controller/resources/columns/distributables.narrow.csv); new [`controller/resources/columns/distributable.csv`](../../controller/resources/columns/distributable.csv); [`controller/resources/argusrm.gresource.xml`](../../controller/resources/argusrm.gresource.xml); new [`controller/tab/DistributableDetail.vala`](../../controller/tab/DistributableDetail.vala); [`controller/meson.build`](../../controller/meson.build); [`docs/meson.build`](../../docs/meson.build); [`controller/tab/Distributables.vala`](../../controller/tab/Distributables.vala).

**Depends on:** Phase 1 icons; Phase 2 `Store.KeyValue` and `Tab.Base.fill_detail`.

#### Add — `controller/filter/Distributables.vala`: `platform` property (after `search`)

```vala
		/**
		 * Platform pull-down. Empty means any platform.
		 */
		public string platform { get; set; default = ""; }
```

#### Add — `controller/filter/Distributables.vala`: `match` (before the search needle)

```vala
			if (this.platform != "" && row.platform != this.platform) {
				return false;
			}
```

#### Add — `controller/resources/columns/distributables.narrow.csv`

```
Column header | Database name [JSON] | Visible | Width | Format | Sort

Name,name,ON,180,text,ON
Version,version,ON,100,text,ON
```

#### Add — `controller/resources/columns/distributable.csv`

```
Column header | Database name [JSON] | Visible | Width | Format | Sort

Name,name,ON,0,text,off
Platform,platform,ON,0,text,off
Version,version,ON,0,text,off
Size,size,ON,0,bytes,off
File,filename,ON,0,text,off
```

#### Add — `controller/resources/argusrm.gresource.xml`: after `columns/distributables.csv`

```xml
    <file>columns/distributables.narrow.csv</file>
    <file>columns/distributable.csv</file>
```

#### Add — `controller/tab/DistributableDetail.vala`

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.Tab
{
	/**
	 * Narrow detail pane for the selected distributable.
	 *
	 * Renders {@link store} (''distributable.csv'') using the
	 * ''.vertical-list'' layout with Install and Archive buttons above it.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var detail = new Argus.Controller.Tab.DistributableDetail(toasts);
	 * detail.store.load_object(row);
	 * }}}
	 */
	public class DistributableDetail : Argus.Controller.Tab.Base
	{
		/**
		 * Store backing this view.
		 */
		public Argus.Controller.Store.KeyValue store { get; private set; }
		/**
		 * Install action button, disabled when the selected row has no file.
		 */
		public Gtk.Button install_button { get; private set; }
		private Argus.Controller.Widget.HoldButton archive_button;

		/**
		 * Emitted when Install is clicked.
		 */
		public signal void install();

		/**
		 * Emitted after Archive is held.
		 */
		public signal void archive();

		/**
		 * Build the action bar and scrolled key-value list.
		 *
		 * @param toasts where short-click hold reminders appear
		 */
		public DistributableDetail(Adw.ToastOverlay toasts)
		{
			base("");
			this.store = new Argus.Controller.Store.KeyValue("distributable");
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			this.install_button = new Gtk.Button.from_icon_name("system-software-install-symbolic") {
				tooltip_text = "Install",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			this.install_button.clicked.connect(() => {
				this.install();
			});
			this.archive_button = new Argus.Controller.Widget.HoldButton() {
				icon_name = "user-trash-symbolic",
				tooltip_text = "Archive",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			this.archive_button.short_click.connect(() => {
				toasts.add_toast(new Adw.Toast("Click and hold to archive"));
			});
			this.archive_button.confirmed.connect(() => {
				this.archive();
			});
			this.store.items_changed.connect(() => {
				this.fill_detail(this.store);
				this.archive_button.reset();
			});
			bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			bar.append(this.install_button);
			bar.append(this.archive_button);
			this.content.append(bar);
			this.content.append(this.detail_scroll);
		}
	}
}
```

#### Add — `controller/meson.build`, before `'tab/Distributables.vala',`

```meson
	'tab/DistributableDetail.vala',
```

#### Add — `docs/meson.build`, before `'../controller/tab/Distributables.vala',`

```meson
  '../controller/tab/DistributableDetail.vala',
```

#### Remove — `controller/tab/Distributables.vala`: class fields

```vala
		public Argus.Controller.Window window;
		private Argus.Controller.Store.Distributable store;
		private Argus.Controller.Filters.Distributables filter;
		private Gtk.Stack body;
		private Gtk.Button upload_button;
		private Argus.Controller.Dialog.Upload uploader;
		private Argus.Controller.Dialog.Distribute distribute;
```

#### Replace with

```vala
		public Argus.Controller.Window window;
		private Argus.Controller.Store.Distributable store;
		private Argus.Controller.Filters.Distributables filter;
		private Gtk.Stack body;
		private Gtk.Button upload_button;
		private Argus.Controller.Dialog.Upload uploader;
		private Argus.Controller.Dialog.Distribute distribute;
		private Gtk.SingleSelection selection;
		private DistributableDetail detail;
		private Gtk.Separator sep;
		private Gtk.Widget split;
		private Gtk.DropDown platform_drop;
		private bool filling = false;
```

#### Remove — `controller/tab/Distributables.vala`: constructor (from `base` through `this.store.load();`)

Use the current constructor body in [`controller/tab/Distributables.vala`](../../controller/tab/Distributables.vala) lines 53–152.

#### Replace with

```vala
			base("distributables", "name");
			this.window = window;
			if (window.is_narrow) {
				this.core_columns = { "name", "version" };
			}
			this.store = new Argus.Controller.Store.Distributable(window.app);
			this.filter = new Argus.Controller.Filters.Distributables();
			var rows = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.uploader = new Argus.Controller.Dialog.Upload(this.store);
			this.distribute = new Argus.Controller.Dialog.Distribute(window.app, this.store);
			this.column_grid(rows, false);
			this.selection = (Gtk.SingleSelection) this.grid.model;
			this.selection.autoselect = false;
			this.selection.can_unselect = true;

			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search name, platform, or version",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			var platform_names = new Gtk.StringList(null);
			platform_names.append("Any");
			this.platform_drop = new Gtk.DropDown(
				platform_names,
				new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string"));
			if (window.is_narrow) {
				this.platform_drop.hexpand = true;
			}
			this.platform_drop.notify["selected"].connect(() => {
				if (this.filling) {
					return;
				}
				var selected = this.platform_drop.selected;
				var model = (Gtk.StringList) this.platform_drop.model;
				var label = "";
				if (selected > 0) {
					label = model.get_string(selected);
				}
				this.filter.platform = label;
			});
			this.store.items_changed.connect(() => {
				this.on_items_changed();
			});
			var bar_spinner = new Adw.Spinner() {
				visible = false
			};
			this.upload_button = new Gtk.Button.with_label("Upload") {
				css_classes = { "suggested-action" },
				tooltip_text = "Upload an installer",
				halign = Gtk.Align.END
			};
			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 12,
				margin_bottom = 12,
				margin_start = 12,
				margin_end = 12
			};
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				margin_bottom = 4,
				margin_start = 12,
				margin_end = 12,
				hexpand = true,
				visible = false
			};
			if (window.is_narrow) {
				toolbar.spacing = 6;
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
			}
			if (!window.is_narrow) {
				toolbar.append(search);
			}
			toolbar.append(this.platform_drop);
			toolbar.append(bar_spinner);
			toolbar.append(this.upload_button);

			var empty = new Adw.StatusPage() {
				title = "No distributables",
				description = "Upload an installer to keep it here.",
				icon_name = "package-x-generic-symbolic",
				vexpand = true
			};
			this.body = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.NONE
			};
			this.body.add_named(this.overlay, "list");
			this.body.add_named(empty, "empty");
			this.body.visible_child_name = "list";
			this.detail = new DistributableDetail(this.toasts) {
				visible = false
			};
			this.detail.install.connect(() => {
				var item = this.selection.selected_item as Argus.Shared.SQT.Distributable;
				if (item == null || this.store.busy || this.store.uploading) {
					return;
				}
				this.distribute.open(this.window, item);
			});
			this.detail.archive.connect(() => {
				var item = this.selection.selected_item as Argus.Shared.SQT.Distributable;
				if (item == null || this.store.busy || this.store.uploading) {
					return;
				}
				this.store.archive((int) item.id);
			});
			this.sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			this.split = this.body;
			if (window.is_narrow) {
				var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
					hexpand = true,
					vexpand = true
				};
				box.append(this.body);
				box.append(this.sep);
				box.append(this.detail);
				this.split = box;
			}
			this.selection.selection_changed.connect(() => {
				this.on_selection_changed();
			});
			this.content.append(toolbar);
			if (window.is_narrow) {
				this.content.append(search_bar);
			}
			this.content.append(this.split);
			this.store.bind_property("busy", bar_spinner, "visible",
				GLib.BindingFlags.SYNC_CREATE);
			this.store.notify["empty"].connect(() => {
				if (!this.store.empty) {
					this.body.visible_child_name = "list";
					return;
				}
				this.body.visible_child_name = "empty";
				this.detail.install_button.sensitive = false;
				this.detail.store.clear();
				this.detail.visible = false;
				this.sep.visible = false;
				this.body.vexpand = true;
				this.body.height_request = -1;
			});
			this.store.notify["busy"].connect(() => {
				this.upload_button.sensitive = !this.store.busy && !this.store.uploading;
			});
			this.store.notify["uploading"].connect(() => {
				this.upload_button.sensitive = !this.store.busy && !this.store.uploading;
			});
			this.action_confirmed.connect((row) => {
				var item = row as Argus.Shared.SQT.Distributable;
				if (item == null || this.store.busy || this.store.uploading) {
					return;
				}
				this.distribute.open(this.window, item);
			});
			this.remove_confirmed.connect((row) => {
				var item = row as Argus.Shared.SQT.Distributable;
				if (item == null || this.store.busy || this.store.uploading) {
					return;
				}
				this.store.archive((int) item.id);
			});
			this.upload_button.clicked.connect(() => {
				this.uploader.open(this.window);
			});
			this.store.failed.connect((heading, message) => {
				if (this.distribute.showing) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.store.archived.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Archived"));
			});
			this.store.uploaded.connect((row) => {
				this.toasts.add_toast(new Adw.Toast(row.name + " " + row.version));
			});
			this.store.upload_cancelled.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Upload cancelled"));
			});
			this.store.load();
```

#### Add — `controller/tab/Distributables.vala`: `on_items_changed` and `on_selection_changed` (after constructor)

```vala
		/**
		 * Refill {@link platform_drop} from the loaded distributables.
		 */
		private void on_items_changed()
		{
			this.filling = true;
			var next = new Gtk.StringList(null);
			next.append("Any");
			var seen = new Gee.ArrayList<string>();
			var keep = next.get_n_items() - 1;
			foreach (var row in this.store.items) {
				var name = row.platform.strip();
				if (name == "" || seen.contains(name)) {
					continue;
				}
				seen.add(name);
				next.append(name);
				if (name == this.filter.platform) {
					keep = next.get_n_items() - 1;
				}
			}
			this.platform_drop.model = next;
			this.platform_drop.selected = keep;
			if (keep == 0) {
				this.filter.platform = "";
			}
			this.filling = false;
		}

		/**
		 * Update the narrow 60/40 detail pane for the selected distributable.
		 */
		private void on_selection_changed()
		{
			if (!this.window.is_narrow) {
				return;
			}
			var row = this.selection.selected_item as Argus.Shared.SQT.Distributable;
			if (row == null) {
				this.detail.install_button.sensitive = false;
				this.detail.store.clear();
				this.detail.visible = false;
				this.sep.visible = false;
				this.body.vexpand = true;
				this.body.height_request = -1;
				return;
			}
			this.detail.install_button.sensitive = row.version_id > 0 && row.filename != "";
			this.detail.store.load_object(row);
			this.sep.visible = true;
			this.detail.visible = true;
			this.body.vexpand = false;
			this.body.height_request = this.split.get_height() * 6 / 10;
			if (this.body.height_request >= 1) {
				return;
			}
			this.add_tick_callback(() => {
				if (this.split.get_height() < 1) {
					return true;
				}
				this.body.height_request = this.split.get_height() * 6 / 10;
				return false;
			});
		}
```

### Phase 4 — Repositories name width and URL ellipsis

**Why:** on a narrow window the Name column stays 200 px and the URL is clipped off the grid.

**Where:** [`controller/tab/Repository.vala`](../../controller/tab/Repository.vala); new [`controller/resources/columns/repository.narrow.csv`](../../controller/resources/columns/repository.narrow.csv); [`controller/resources/argusrm.gresource.xml`](../../controller/resources/argusrm.gresource.xml).

**Depends on:** none.

#### Add — `controller/tab/Repository.vala`: narrow `expand_column` and `core_columns` (after `base("repository", "display-name");`)

```vala
			if (window.is_narrow) {
				this.expand_column = "url";
				this.core_columns = { "display-name", "url" };
			}
```

#### Add — `controller/resources/columns/repository.narrow.csv`

```
Column header | Database name [JSON] | Visible | Width | Format | Sort

Name,display-name,ON,96,text,ON
URL,url,ON,200,dim-text,ON
```

#### Add — `controller/resources/argusrm.gresource.xml`: after `columns/repository.csv`

```xml
    <file>columns/repository.narrow.csv</file>
```

### Phase 5 — Action button labels, script file viewer, and desktop 60/40 script pane

**Why:** icon-only buttons in the narrow lower pane are ambiguous, users need to inspect a script's contents before running it, and desktop Scripts benefits from the same 60/40 lower pane showing the script contents and `Run` button (without repeating the wide grid's key-value details).

**Where:** [`controller/store/Script.vala`](../../controller/store/Script.vala); [`controller/tab/ScriptDetail.vala`](../../controller/tab/ScriptDetail.vala); [`controller/tab/Scripts.vala`](../../controller/tab/Scripts.vala); [`controller/tab/DistributableDetail.vala`](../../controller/tab/DistributableDetail.vala); [`controller/resources/style.css`](../../controller/resources/style.css); [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala); [`controller/Demo/Rows.vala`](../../controller/Demo/Rows.vala).

**Depends on:** Phases 1–3.

#### Add — `controller/store/Script.vala`: `read(int id)` RPC helper (after `show`)

```vala
		/**
		 * Fetch one script's file body with ''Script.read''.
		 *
		 * @param id ''script.id''
		 * @return the file contents
		 */
		public async string read(int id) throws GLib.Error
		{
			var response = yield this.app.rpc.call(new OLLMrpc.Request() {
				method = "Script.read",
				args = OLLMrpc.args("i", id)
			});
			if (response.error != null) {
				throw new GLib.IOError.FAILED(response.error.message);
			}
			if (response.retval.type() == GLib.Type.INVALID) {
				return "";
			}
			if (!response.retval.type().is_a(typeof(string))) {
				throw new GLib.IOError.FAILED("invalid reply");
			}
			return response.retval.get_string();
		}
```

#### Remove — `controller/tab/ScriptDetail.vala`: icon-only `Run` and details-only body

```vala
	public class ScriptDetail : Argus.Controller.Tab.Base
	{
		/**
		 * Store backing this view.
		 */
		public Argus.Controller.Store.KeyValue store { get; private set; }

		/**
		 * Emitted when the Play button is clicked.
		 */
		public signal void play();

		/**
		 * Build the action bar and scrolled key-value list.
		 */
		public ScriptDetail()
		{
			base("");
			this.store = new Argus.Controller.Store.KeyValue("script");
			this.store.items_changed.connect(() => {
				this.fill_detail(this.store);
			});
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			var run = new Gtk.Button.from_icon_name("media-playback-start-symbolic") {
				tooltip_text = "Run",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			run.clicked.connect(() => {
				this.play();
			});
			bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			bar.append(run);
			this.content.append(bar);
			this.content.append(this.detail_scroll);
		}
	}
```

#### Add — `controller/tab/ScriptDetail.vala`: narrow `Details` / `View` toggle, desktop `View`-only mode, icon + `Run` label, and on-demand `Script.read`

```vala
	public class ScriptDetail : Argus.Controller.Tab.Base
	{
		/**
		 * Store backing the narrow key-value details view.
		 */
		public Argus.Controller.Store.KeyValue store { get; private set; }
		private Argus.Controller.Store.Script scripts;
		private Adw.ToastOverlay page_toasts;
		private Gtk.Stack pages;
		private Gtk.TextBuffer buffer;
		private Adw.Spinner view_spinner;
		private int script_id = 0;
		private int loaded_id = 0;
		private int read_epoch = 0;

		/**
		 * Emitted when the Run button is clicked.
		 */
		public signal void play();

		/**
		 * Build the action bar, narrow Details/View switcher, and script body viewer.
		 *
		 * Narrow windows default to Details and switch to View on demand.
		 * Desktop windows skip Details and show the script body directly.
		 *
		 * @param window the controller window this pane belongs to
		 * @param scripts script store used to call ''Script.read''
		 * @param toasts where read errors appear
		 */
		public ScriptDetail(
			Argus.Controller.Window window,
			Argus.Controller.Store.Script scripts,
			Adw.ToastOverlay toasts
		) {
			base("");
			this.window = window;
			this.scripts = scripts;
			this.page_toasts = toasts;
			this.store = new Argus.Controller.Store.KeyValue("script");
			this.store.items_changed.connect(() => {
				this.fill_detail(this.store);
			});
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			this.pages = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.NONE
			};
			var tabs = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				valign = Gtk.Align.CENTER,
				visible = window.is_narrow
			};
			tabs.add(new Adw.Toggle() {
				name = "details",
				label = "Details"
			});
			tabs.add(new Adw.Toggle() {
				name = "view",
				label = "View"
			});
			tabs.active_name = window.is_narrow ? "details" : "view";
			tabs.notify["active-name"].connect(() => {
				var name = tabs.active_name;
				if (name == null || name == "") {
					return;
				}
				this.pages.visible_child_name = name;
				if (name == "view") {
					this.load_body.begin();
				}
			});
			bar.append(tabs);
			this.pages.add_named(this.detail_scroll, "details");
			var run = new Gtk.Button() {
				child = new Adw.ButtonContent() {
					icon_name = "media-playback-start-symbolic",
					label = "Run"
				},
				tooltip_text = "Run",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			run.clicked.connect(() => {
				this.play();
			});
			bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			bar.append(run);
			this.buffer = new Gtk.TextBuffer(null);
			var text = new Gtk.TextView.with_buffer(this.buffer) {
				editable = false,
				cursor_visible = false,
				monospace = true,
				wrap_mode = Gtk.WrapMode.NONE,
				left_margin = 12,
				right_margin = 12,
				top_margin = 8,
				bottom_margin = 8,
				css_classes = { "monospace", "script-preview" }
			};
			var view_scroll = new Gtk.ScrolledWindow() {
				child = text,
				hexpand = true,
				vexpand = true,
				hscrollbar_policy = Gtk.PolicyType.AUTOMATIC,
				vscrollbar_policy = Gtk.PolicyType.AUTOMATIC
			};
			this.view_spinner = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			var view_overlay = new Gtk.Overlay() {
				child = view_scroll,
				hexpand = true,
				vexpand = true
			};
			view_overlay.add_overlay(this.view_spinner);
			this.pages.add_named(view_overlay, "view");
			this.pages.visible_child_name = window.is_narrow ? "details" : "view";
			this.content.append(bar);
			this.content.append(this.pages);
		}

		/**
		 * Display ''row'' or clear the pane when ''row'' is null.
		 *
		 * @param row selected script, or null when nothing is selected
		 */
		public void show_script(Argus.Shared.SQT.Script? row)
		{
			if (row == null) {
				this.read_epoch++;
				this.script_id = 0;
				this.loaded_id = 0;
				this.view_spinner.visible = false;
				this.buffer.text = "";
				this.store.clear();
				return;
			}
			if (this.window.is_narrow) {
				this.store.load_object(row);
			}
			if ((int) row.id != this.script_id) {
				this.read_epoch++;
				this.script_id = (int) row.id;
				this.loaded_id = 0;
				this.buffer.text = "";
			}
			if (this.pages.visible_child_name == "view") {
				this.load_body.begin();
			}
		}

		/**
		 * Load the selected script's body via ''Script.read'' when not cached.
		 */
		private async void load_body()
		{
			if (this.script_id < 1 || this.loaded_id == this.script_id) {
				return;
			}
			var id = this.script_id;
			var epoch = ++this.read_epoch;
			this.view_spinner.visible = true;
			try {
				var body = yield this.scripts.read(id);
				if (epoch != this.read_epoch) {
					return;
				}
				this.buffer.text = body;
				this.loaded_id = id;
			} catch (GLib.Error e) {
				if (epoch == this.read_epoch) {
					this.page_toasts.add_toast(new Adw.Toast("Could not read script: " + e.message));
				}
			}
			if (epoch == this.read_epoch) {
				this.view_spinner.visible = false;
			}
		}
	}
```

#### Remove — `controller/tab/Scripts.vala`: narrow-only detail construction, empty reset, and `on_selection_changed`

```vala
			this.detail = new ScriptDetail() {
				visible = false
			};
			this.detail.play.connect(() => {
				if (this.selection.selected_item != null) {
					this.action_confirmed((GLib.Object) this.selection.selected_item);
				}
			});
			this.sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			this.split = this.body;
			if (window.is_narrow) {
				var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
					hexpand = true,
					vexpand = true
				};
				box.append(this.body);
				box.append(this.sep);
				box.append(this.detail);
				this.split = box;
			}
```

```vala
				this.body.visible_child_name = "empty";
				this.detail.store.clear();
				this.detail.visible = false;
				this.sep.visible = false;
				this.body.vexpand = true;
				this.body.height_request = -1;
```

```vala
		private void on_selection_changed()
		{
			if (!this.window.is_narrow) {
				return;
			}
			var row = this.selection.selected_item as Argus.Shared.SQT.Script;
			if (row == null) {
				this.detail.store.clear();
				this.detail.visible = false;
				this.sep.visible = false;
				this.body.vexpand = true;
				this.body.height_request = -1;
				return;
			}
			this.detail.store.load_object(row);
			this.sep.visible = true;
			this.detail.visible = true;
			this.body.vexpand = false;
			this.body.height_request = this.split.get_height() * 6 / 10;
			if (this.body.height_request >= 1) {
				return;
			}
			this.add_tick_callback(() => {
				if (this.split.get_height() < 1) {
					return true;
				}
				this.body.height_request = this.split.get_height() * 6 / 10;
				return false;
			});
		}
```

#### Add — `controller/tab/Scripts.vala`: 60/40 split switched on `window.is_narrow` (`Gtk.Box` when narrow, `Gtk.Paned` when wide), wired to `ScriptDetail.show_script`

```vala
			this.detail = new ScriptDetail(window, this.store, this.toasts) {
				visible = false
			};
			this.detail.play.connect(() => {
				if (this.selection.selected_item != null) {
					this.action_confirmed((GLib.Object) this.selection.selected_item);
				}
			});
			this.sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			if (window.is_narrow) {
				var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
					hexpand = true,
					vexpand = true
				};
				box.append(this.body);
				box.append(this.sep);
				box.append(this.detail);
				this.split = box;
			}
			if (!window.is_narrow) {
				var paned = new Gtk.Paned(Gtk.Orientation.VERTICAL) {
					start_child = this.body,
					end_child = this.detail,
					resize_start_child = true,
					resize_end_child = true,
					shrink_end_child = true,
					hexpand = true,
					vexpand = true
				};
				this.split = paned;
			}
```

```vala
				this.body.visible_child_name = "empty";
				this.detail.show_script(null);
				this.detail.visible = false;
				if (this.window.is_narrow) {
					this.sep.visible = false;
					this.body.vexpand = true;
					this.body.height_request = -1;
				}
```

```vala
		/**
		 * Update the 60/40 lower pane for the selected script.
		 */
		private void on_selection_changed()
		{
			var row = this.selection.selected_item as Argus.Shared.SQT.Script;
			if (row == null) {
				this.detail.show_script(null);
				this.detail.visible = false;
				if (this.window.is_narrow) {
					this.sep.visible = false;
					this.body.vexpand = true;
					this.body.height_request = -1;
				}
				return;
			}
			var was_visible = this.detail.visible;
			this.detail.show_script(row);
			this.detail.visible = true;
			if (was_visible) {
				return;
			}
			if (!this.window.is_narrow) {
				var paned = (Gtk.Paned) this.split;
				paned.position = paned.get_height() * 6 / 10;
				return;
			}
			this.sep.visible = true;
			this.body.vexpand = false;
			this.body.height_request = this.split.get_height() * 6 / 10;
			if (this.body.height_request >= 1) {
				return;
			}
			this.add_tick_callback(() => {
				if (this.split.get_height() < 1) {
					return true;
				}
				this.body.height_request = this.split.get_height() * 6 / 10;
				return false;
			});
		}
```

#### Remove — `controller/tab/DistributableDetail.vala`: icon-only `Install` and `Archive` buttons

```vala
			this.install_button = new Gtk.Button.from_icon_name("system-software-install-symbolic") {
				tooltip_text = "Install",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			this.install_button.clicked.connect(() => {
				this.install();
			});
			this.archive_button = new Argus.Controller.Widget.HoldButton() {
				icon_name = "user-trash-symbolic",
				tooltip_text = "Archive",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
```

#### Add — `controller/tab/DistributableDetail.vala`: icon + one-word labels (`Install` and `Archive`)

```vala
			this.install_button = new Gtk.Button() {
				child = new Adw.ButtonContent() {
					icon_name = "system-software-install-symbolic",
					label = "Install"
				},
				tooltip_text = "Install",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			this.install_button.clicked.connect(() => {
				this.install();
			});
			this.archive_button = new Argus.Controller.Widget.HoldButton() {
				icon_name = "user-trash-symbolic",
				label = "Archive",
				tooltip_text = "Archive",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
```

#### Add — `controller/resources/style.css`: preformatted monospace font for script preview (after `.tool-output`)

```css
.script-preview,
.script-preview text {
	font-family: "Droid Sans Mono", monospace;
}
```

#### Add — `controller/Demo/Session.vala`: dispatch `Script.read` (after `case "Script.resolutions":`)

```vala
				case "Script.read":
					return rows.script_read(request);
```

#### Add — `controller/Demo/Rows.vala`: `script_read(OLLMrpc.Request request)` (after `resolutions`)

```vala
		/**
		 * ''Script.read''.
		 *
		 * @param request argument ''i'' is ''script.id''
		 * @return the demo script body
		 */
		public OLLMrpc.Response script_read(OLLMrpc.Request request)
		{
			var id = request.args.get(0).get_int();
			var rows = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			Argus.Shared.SQT.Script.query(this.database).select(@"

WHERE
	id = $(id)
	AND deleted_dt = 0

LIMIT 1

", rows);
			if (rows.size == 0) {
				return new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("unknown script")
				};
			}
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("s", rows.get(0).body)
			};
		}
```

### LLM

- ℹ️ Split from Phase 14 of 2026-12-20-ISSUE-android-review-easy-wins.md. User asked to split bug 14 and cover Scripts, Distributables, and Repositories.
- ℹ️ Layout scope is `window.is_narrow`. Desktop `is_narrow` is always false. Android landscape keeps the wide layout.
- ℹ️ Phone is not a test target. This pass used `emulator-5554` only.
- ℹ️ Screenshots: `/tmp/argus-review/emu-14-scripts.png`, `emu-14-scripts-scroll.png`, `emu-14-scripts-play.png`, `emu-14-dist.png`, `emu-14-dist-scroll.png`, `emu-14-repos.png`.
- ℹ️ Demo Mode Scripts list is not empty, so the empty icon was not photographed. Desktop Gtk.IconTheme `has_icon("text-x-script-symbolic")` is false. `text-x-generic-symbolic` is true.
- ℹ️ Desktop Gtk.IconTheme `has_icon("archive-symbolic")` is false. `user-trash-symbolic` is true and already packed for Android. Phase 1 uses that trash icon for Archive, matching the user’s archive (delete) wording.
- ℹ️ Play already draws on the emulator. `media-playback-start-symbolic` is not in the Android icon manifest. Search on Monitoring already draws `system-search-symbolic`, also absent from that manifest.
- ℹ️ Scripts Play still does not start a task. This report moves Play to the narrow lower pane. It does not wire a run.
- ℹ️ Platform pull-down on desktop follows the Scripts application pull-down. The user named desktop only for Scripts.
- ℹ️ Narrow search follows Active Issues, Machines, and Tasks: the opened row holds the search entry only. The application or platform pull-down stays on the main bar beside the search button and expands to fill the remaining bar. Upload stays on the Distributables main bar.
- 🚫 Do not put a pull-down on the opened narrow search row.
- ℹ️ 60/40 uses the Android Machines / Active Issues pattern: `Gtk.Box` with `Gtk.Separator` between list and detail, list `height_request` is 60% of the split after one row is selected, and action buttons sit in a `.machines-filter` bar above the scrolled `.vertical-list`.
- ℹ️ 2026-12-30: renamed existing data class `Store.KeyValue` to `Store.KeyValueData` and added generic `Store.KeyValue` (replacing `Store.Monitoring.IssueGeneral` and subclassed by `Store.MachineGeneral`). `Tab.Base.fill_detail(Store.KeyValue)` renders `store.items` only (no `read_columns`, no nullable parameter, no helper methods) and is shared by `Machine/General`, `Monitoring/Output`, `ScriptDetail`, and `DistributableDetail`.
- ✔️ 2026-12-30: applied Phases 1–4, verified desktop build (`ninja -C build` exit 0), built Android APK (`PIXIEWOOD_USE_PIXIE=1 bash packaging/android/build-apk.sh` exit 0), and installed `.pixiewood/android/app/build/outputs/apk/debug/app-universal-debug.apk` on `emulator-5554`.
- ✔️ 2026-12-30: applied Phase 5, verified desktop build (`ninja -C build` exit 0), built Android APK (`PIXIEWOOD_USE_PIXIE=1 bash packaging/android/build-apk.sh` exit 0), and installed `.pixiewood/android/app/build/outputs/apk/debug/app-universal-debug.apk` on `emulator-5554`.
- ℹ️ `controller/store/Script.vala`
- ℹ️ `controller/resources/style.css`
- ℹ️ `controller/Demo/Session.vala`
- ℹ️ `controller/Demo/Rows.vala`
- ℹ️ `view_app_file` is a getter on Script, same shape as `view_file`. No new method.
- ℹ️ Application and platform pull-downs refill from the loaded rows, same shape as the Assets OS drop (`keep = next.get_n_items() - 1` so type is `uint`).
- 🚫 Do not add a shared `VerticalList` widget or a `wide` flag to `Store.Base.read_columns`.
- 🚫 Do not gate the application or platform pull-down on `#if ANDROID`.
- 🚫 2026-12-29: user said continue meant finish this report, not apply. Product code, changelog, and the three `.narrow.csv` files were reverted. The emulator still has a 0.1.165 install from that apply.
- ℹ️ docs/bug-fix-process.md
- ℹ️ docs/guide-to-writing-bug-reports.md
- ℹ️ docs/rpc-upgrades.md
- ℹ️ controller/store/KeyValueData.vala
- ℹ️ controller/store/KeyValue.vala
- ℹ️ controller/store/ColumnSchema.vala
- ℹ️ controller/store/MachineGeneral.vala
- ℹ️ controller/store/Monitoring/IssueGeneral.vala
- ℹ️ controller/tab/ScriptDetail.vala
- ℹ️ controller/tab/DistributableDetail.vala
- ℹ️ controller/tab/Scripts.vala
- ℹ️ controller/tab/Distributables.vala
- ℹ️ controller/tab/Repository.vala
- ℹ️ controller/tab/Base.vala
- ℹ️ controller/tab/Asset/Machine/General.vala
- ℹ️ controller/tab/Monitoring/Output.vala
- ℹ️ controller/tab/Monitoring/Issues.vala
- ℹ️ controller/filter/Scripts.vala
- ℹ️ controller/filter/Distributables.vala
- ℹ️ shared/SQT/Script.vala
- ℹ️ packaging/android/icons/manifest
- ℹ️ controller/resources/argusrm.gresource.xml
- ℹ️ controller/meson.build
- ℹ️ docs/meson.build
