# Machines tree search, nesting, and computer-name sort (controller)

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Search on nested Machines does not find parents/children or expand them.
- 🔷 Parent and child look disconnected on screen.
- 🔷 Sorting on computer name does not work (or does not match the names shown in the tree column).
- 🔷 Search and tree behaviour should match Router.
  - Child name matches → parent and child shown, branch expanded.
  - Parent name matches → parent shown collapsed; children appear only after the operator expands.
  - Active filter collapses hosts unless a descendant match requires expansion.

### Success scenario

- Search, OS type, and status filter the nested Machines tree through `Filters.SystemInfo.match`.
- Child-only match
  - Host visible.
  - Child list contains matching guests only.
  - Host branch expanded.
- Parent match (host row matches filter)
  - Host visible, branch collapsed.
  - Child model still holds all live guests; collapse hides them until expand.
- Host hidden when it does not match and no descendant matches.
- Computer-name column sorts by the painted name (`view_computer_name`).
- Spreadsheet save still uses flat `listed`.

### Current behavior

- Filter row updates `Filters.SystemInfo`; the tree uses `store.live` only.
- No Router-style visibility, child filtering, or expand/collapse on filter.
- `tree-machine` paints `view_computer_name`; search and sort use `computer_name`.

### Codebase observed behavior

- [`controller/tab/Asset/SystemInfo.vala`](../../../controller/tab/Asset/SystemInfo.vala)
  - `listed` wraps `this.store` with `this.filter`.
  - Tree roots and children wrap `store.live` only; `incremental = false` on both (`2026-12-29-FIXED-machines-tree-collapses-on-reload.md`).

```96:108:controller/tab/Asset/SystemInfo.vala
			var live_roots = new Gtk.FilterListModel(this.store.roots, this.store.live) {
				incremental = false
			};
			var tree = new Gtk.TreeListModel(live_roots, false, false, (item) => {
				var row = (Argus.Shared.OSQuery.SystemInfo) item;
				var id = (int) row.agent_id;
				if (!this.store.children.has_key(id)) {
					return null;
				}
				return new Gtk.FilterListModel(this.store.children.get(id), this.store.live) {
					incremental = false
				};
			});
```

- [`controller/filter/SystemInfo.vala`](../../../controller/filter/SystemInfo.vala) — flat row `match()` for search/OS/status; used by `listed`, not by the tree today.
- Draft proposals wrongly put tree `match()` logic and per-row guest filters in [`controller/tab/Asset/SystemInfo.vala`](../../../controller/tab/Asset/SystemInfo.vala); tree visibility belongs in `controller/filter/`.
- [`controller/store/SystemInfo.vala`](../../../controller/store/SystemInfo.vala) — `load` files guests under `children[parent_id]` when the parent is in the reply.
- [`controller/tab/column_renderer/TreeMachine.vala`](../../../controller/tab/column_renderer/TreeMachine.vala) — label `view_computer_name`.
- [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) — `column_sorter()` uses CSV name `computer-name` → stored field.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Edits are **Remove** / **Replace with** / **Add** from the tree; verify surrounding context before applying. Proposed Vala follows **`docs/coding-standards.md`**. Implement phases in order.

- **Split**
  - [`controller/filter/SystemInfo.vala`](../../../controller/filter/SystemInfo.vala) — one row, flat `match()` (search/OS/status, export `listed`).
  - [`controller/filter/SystemInfoTree.vala`](../../../controller/filter/SystemInfoTree.vala) — nested grid: rebuild id sets when the grid filter changes; `match()` reads sets only (RooTerm `search_uuids` pattern).
  - [`controller/tab/Asset/SystemInfo.vala`](../../../controller/tab/Asset/SystemInfo.vala) — wire models and apply `branch_expand_ids` to `Gtk.TreeListRow.expanded`; no filtering logic.

---

### ✔️ Phase 1 — `controller/filter/SystemInfoTree.vala` — index + tree `match()`

**Why:** Tree visibility must not scan `children` on every `match()` call. Rebuild `Gee.HashSet<int>` once per filter change, like RooTerm `app.RooTerm/src/Host/Tree.vala` `search_uuids` (sibling repo).

**Where:** New file under `controller/filter/`.

**Depends on:** none.

**Index (rebuild on `grid_filter` / `live` change, and after `store.items` changes)**

- `matching_ids` — agent ids whose row passes `live` and `grid_filter.match()`.
- `visible_ids` — each `matching_ids` entry plus every `parent_id` ancestor via `store.by_id`.
- `branch_expand_ids` — each `parent_id` of an entry in `matching_ids` (child hit → expand host; host-only hit stays out).

**`match()` (no child list walk)**

- Not live → false.
- Grid idle (`get_strictness() == ALL`) → true.
- `visible_ids` contains this `agent_id` → true.
- Walk `parent_id` chain: any ancestor in `matching_ids` → true (parent match shows guests when expanded).
- Else → false.

#### Add — new file `controller/filter/SystemInfoTree.vala`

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

namespace Argus.Controller.Filters
{
	/**
	 * Machines tree filter: rebuilt id sets + Router visibility in match().
	 */
	public class SystemInfoTree : Gtk.Filter
	{
		public Argus.Controller.Store.SystemInfo store { get; construct; }
		public Argus.Controller.Filters.SystemInfo grid_filter { get; construct; }
		public Gtk.CustomFilter live { get; construct; }
		/**
		 * Host agent ids to expand after a refilter (from matching guests).
		 */
		public Gee.HashSet<int> branch_expand_ids {
			get; private set;
			default = new Gee.HashSet<int>();
		}
		private Gee.HashSet<int> matching_ids = new Gee.HashSet<int>();
		private Gee.HashSet<int> visible_ids = new Gee.HashSet<int>();

		construct
		{
			this.grid_filter.notify.connect((pspec) => {
				this.rebuild_ids();
			});
			this.live.changed.connect(() => {
				this.rebuild_ids();
			});
			this.store.items_changed.connect(() => {
				this.rebuild_ids();
			});
			this.rebuild_ids();
		}

		private void rebuild_ids()
		{
			this.matching_ids.clear();
			this.visible_ids.clear();
			this.branch_expand_ids.clear();
			if (this.grid_filter.get_strictness() == Gtk.FilterMatch.ALL) {
				this.changed(Gtk.FilterChange.DIFFERENT);
				return;
			}
			foreach (var row in this.store.items) {
				if (!this.live.match(row)) {
					continue;
				}
				if (!this.grid_filter.match(row)) {
					continue;
				}
				var id = (int) row.agent_id;
				this.matching_ids.add(id);
				this.visible_ids.add(id);
				var parent = (int) row.parent_id;
				while (parent != 0) {
					this.visible_ids.add(parent);
					if (!this.store.by_id.has_key(parent)) {
						break;
					}
					parent = (int) this.store.by_id.get(parent).parent_id;
				}
				if (row.parent_id != 0) {
					this.branch_expand_ids.add((int) row.parent_id);
				}
			}
			this.changed(Gtk.FilterChange.DIFFERENT);
		}

		public override bool match(GLib.Object? item)
		{
			var row = (Argus.Shared.OSQuery.SystemInfo) item;
			if (!this.live.match(item)) {
				return false;
			}
			if (this.grid_filter.get_strictness() == Gtk.FilterMatch.ALL) {
				return true;
			}
			var id = (int) row.agent_id;
			if (this.visible_ids.contains(id)) {
				return true;
			}
			var parent = (int) row.parent_id;
			while (parent != 0) {
				if (this.matching_ids.contains(parent)) {
					return true;
				}
				if (!this.store.by_id.has_key(parent)) {
					break;
				}
				parent = (int) this.store.by_id.get(parent).parent_id;
			}
			return false;
		}
	}
}
```

---

### ✔️ Phase 2 — `controller/meson.build` — compile `SystemInfoTree`

**Why:** New filter source must link into the controller.

**Where:** `controller_sources` list next to `filter/SystemInfo.vala`.

**Depends on:** Phase 1.

#### Add — after `filter/SystemInfo.vala` line

```vala
	'filter/SystemInfoTree.vala',
```

---

### ✔️ Phase 3 — `controller/tab/Asset/SystemInfo.vala` — wire only

**Why:** The tab builds models. All visibility rules stay in `Filters.SystemInfoTree`.

**Where:** class field, constructor tree block. Expand walks the local `tree` (`Gtk.TreeListModel`); this page already knows that model. Do not unwrap `this.grid.model`.

**Depends on:** Phases 1–2.

#### Add — after `private Gtk.FilterListModel listed;`

```vala
		private Argus.Controller.Filters.SystemInfoTree tree_filter;
```

#### Remove

```vala
			var live_roots = new Gtk.FilterListModel(this.store.roots, this.store.live) {
				incremental = false
			};
			var tree = new Gtk.TreeListModel(live_roots, false, false, (item) => {
				var row = (Argus.Shared.OSQuery.SystemInfo) item;
				var id = (int) row.agent_id;
				if (!this.store.children.has_key(id)) {
					return null;
				}
				return new Gtk.FilterListModel(this.store.children.get(id), this.store.live) {
					incremental = false
				};
			});
			var group = this.column_grid(tree, true);
```

#### Replace with

Same `tree_filter` on roots and every child list (RooTerm reuses one `open_filter` on each `FilterListModel`).

```vala
			this.tree_filter = new Argus.Controller.Filters.SystemInfoTree(
				this.store, this.filter, this.store.live);
			var live_roots = new Gtk.FilterListModel(
				this.store.roots, this.tree_filter) {
				incremental = false
			};
			var tree = new Gtk.TreeListModel(live_roots, false, false, (item) => {
				var host = (Argus.Shared.OSQuery.SystemInfo) item;
				var id = (int) host.agent_id;
				if (!this.store.children.has_key(id)) {
					return null;
				}
				return new Gtk.FilterListModel(
					this.store.children.get(id), this.tree_filter) {
					incremental = false
				};
			});
			var group = this.column_grid(tree, true);
			this.tree_filter.changed.connect(() => {
				GLib.Idle.add(() => {
					if (this.filter.get_strictness() == Gtk.FilterMatch.ALL) {
						return false;
					}
					var n = tree.get_n_items();
					for (uint i = 0; i < n; i++) {
						var list_row = (Gtk.TreeListRow) tree.get_item(i);
						var host = (Argus.Shared.OSQuery.SystemInfo) list_row.item;
						list_row.expanded = this.tree_filter.branch_expand_ids.contains(
							(int) host.agent_id);
					}
					return false;
				});
			});
```

---

### ✔️ Phase 4 — `controller/filter/SystemInfo.vala` — search `view_computer_name`

**Why:** Search must use the same string as the tree column.

**Where:** `match()`, search `foreach` over `visible_text`.

**Depends on:** none (may land with Phase 1).

#### Remove

```vala
			foreach (var name in this.visible_text) {
				var value = GLib.Value(GLib.Type.STRING);
				((GLib.Object) row).get_property(name, ref value);
				if (value.get_string().down().contains(query)) {
					return true;
				}
			}
```

#### Replace with

```vala
			foreach (var name in this.visible_text) {
				if (name == "computer-name") {
					if (row.view_computer_name.down().contains(query)) {
						return true;
					}
					continue;
				}
				var value = GLib.Value(GLib.Type.STRING);
				((GLib.Object) row).get_property(name, ref value);
				if (value.get_string().down().contains(query)) {
					return true;
				}
			}
```

---

### ✔️ Phase 5 — `controller/tab/Base.vala` — sort painted computer name

**Why:** `tree-machine` column sorts must match `view_computer_name`.

**Where:** `column_sorter()`, first lines after `sort_name` assignment.

**Depends on:** none.

#### Remove

```vala
			var sort_name = format == "remove" ? "installed" : name;
			var model = (GLib.ListModel) this.grid.model;
```

#### Replace with

```vala
			var sort_name = format == "remove" ? "installed" : name;
			if (format == "tree-machine" && name == "computer-name") {
				sort_name = "view-computer-name";
			}
			var model = (GLib.ListModel) this.grid.model;
```

---

### ✅ Phase 6 — Verify (user, desktop controller)

**Why:** Confirm Router contract and sort; agent does not start the UI.

**Depends on:** Phases 1–5.

- Host-only search string → one collapsed host; expand → guests visible.
- Guest-only search string → host expanded; only matching guest rows under it.
- Clear search and filters → full live tree returns.
- Computer-name header sort orders rows by on-screen names.
- `listed` export still matches flat filter when search/OS/status active.

### LLM

- ℹ️ `docs/guide-to-writing-plans.md` **Checklist for plans** and **Edit syntax contract** apply to **Proposed fix** above.
- ℹ️ RooTerm search index: `app.RooTerm/src/Host/Tree.vala` (`search_uuids`, rebuild on `search` notify, one filter on every tree level).
- ℹ️ Parent_id DB closed: `docs/bugs/done/2026-12-30-CLOSED-agent-parent-id-wrong-not-db-issue.md`.
- 🔷 User 2026-12-30: tree filtering in `controller/filter/`, not in Asset `SystemInfo` (no guest `CustomFilter`, no `filter.match` loops in the tab).
- 🔷 User 2026-12-30: RooTerm-style hash sets on filter init/change, not per-`match()` child iteration.
- 🔷 User 2026-12-31: expand handler must not type-walk `this.grid.model`. The constructor already holds `tree`. `TreeListModel` items are `Gtk.TreeListRow`. This page already casts `this.grid.model` to `Gtk.MultiSelection` for selection.
- 🚫 Rebuild tree from filtered flat list on search (`2026-12-15-CLOSED-asset-lxc-and-vm-host.md`).
- 🚫 `FilterListModel` `incremental = true` on Machines tree (`2026-12-29-FIXED-machines-tree-collapses-on-reload.md`).
- 🚫 Agent-started controller for verify (`ask-before-debug-logs`).
- ✔️ 2026-12-31: Phases 1–5 applied. `SystemInfoTree` constructor added so the tab call in Phase 3 compiles. `docs/meson.build` lists the new filter.
- ✔️ 2026-12-31: `matching_ids` and `visible_ids` use `get; set; default`.
- ⏳ Build: `meson compile -C build argusrm-controller` stopped: `ninja: build stopped: Error writing to deps log: Permission denied.` Vala of the controller target had started; no Vala error from the new filter was printed. Did not retry.
- ✅ 2026-12-31: User confirmed the whole report. It works reasonably well.
