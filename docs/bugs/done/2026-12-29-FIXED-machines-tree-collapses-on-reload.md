# Assets Machines collapses an open tree after reload

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 We are collapsing the machines list in Assets on load or reload, rather than progressive load and leaving it open, which is annoying.
- 🔷 The tree collapses after reload, which is really annoying.
- 🔷 It was open, then it closes without user interaction, which is very bad.
- 🔷 That data should never reload. It should progressively fill.
- 🔷 That is noted as BAD behaviour in our design already.
- 🔷 Collapsing it is annoying.

### Success scenario

- A host the operator expanded stays expanded after the machines data updates.
- The tree does not close unless the operator collapses it.
- Machines rows fill in and update in place. The list is not treated as a fresh load.

### Current behavior

- What you said
  - We are collapsing the machines list in Assets on load or reload, rather than progressive load and leaving it open, which is annoying.
  - No, you misread what I reported. The tree collapses after reload, which is really annoying. It was open, then it closes without user interaction, which is very bad.
  - That data should never reload. It should progressively fill. That is noted as BAD behaviour in our design already.
  - That open tree is annoying. I never said that. I said collapsing it is annoying.
  - The user reported is full of bullshit I never said.
- Tool calls
  - Read of [`controller/tab/Asset/SystemInfo.vala`](../../../controller/tab/Asset/SystemInfo.vala) and [`controller/store/SystemInfo.vala`](../../../controller/store/SystemInfo.vala).
  - GTK 4.18 probe: expand a host, then `gtk_filter_changed(..., GTK_FILTER_CHANGE_DIFFERENT)` on a `GtkFilterListModel`.
- Observable outcome
  - Incremental live filter: after expand the tree had 3 rows and the host was expanded. Immediately after `DIFFERENT` the tree had 0 rows. After idle the host was collapsed.
  - The same `DIFFERENT` with incremental off left the tree at 3 rows and the host expanded.

### Codebase observed behavior

- [`controller/tab/Asset/SystemInfo.vala`](../../../controller/tab/Asset/SystemInfo.vala) maps the page and calls `store.load()`. `db_changed` calls `store.load()` again while the page is mapped.

```259:272:controller/tab/Asset/SystemInfo.vala
			this.map.connect(() => {
				this.store.load();
			});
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

- The same file builds `live_roots` as an incremental `Gtk.FilterListModel`, then a `Gtk.TreeListModel` with `autoexpand` false.

```96:108:controller/tab/Asset/SystemInfo.vala
			var live_roots = new Gtk.FilterListModel(this.store.roots, this.store.live) {
				incremental = true
			};
			var tree = new Gtk.TreeListModel(live_roots, false, false, (item) => {
				var row = (Argus.Shared.OSQuery.SystemInfo) item;
				var id = (int) row.agent_id;
				if (!this.store.children.has_key(id)) {
					return null;
				}
				return new Gtk.FilterListModel(this.store.children.get(id), this.store.live) {
					incremental = true
				};
			});
```

- [`controller/store/SystemInfo.vala`](../../../controller/store/SystemInfo.vala) `load` copies onto a host that is already in the same place, then always calls `this.live.changed(Gtk.FilterChange.DIFFERENT)` and replaces the flat list.

```295:297:controller/store/SystemInfo.vala
			this.live.changed(Gtk.FilterChange.DIFFERENT);
			this.items = listed;
			this.busy = false;
```

- GTK 4.18 `gtkfilterlistmodel.c` handles `GTK_FILTER_CHANGE_DIFFERENT` by setting `matches` to empty, then starting incremental filtering. The emit that follows removes every currently visible row. Idle then adds them back.
- [`controller/store/Agent.vala`](../../../controller/store/Agent.vala) `load` keeps the same agent object on a later reply. The grid is not cleared.
- `2026-12-15-FEATURE-asset-lxc-and-vm-host.md` says a row already in the same place stays that object, and the lists are not rebuilt.

### Debugging

#### Current debug output

- GTK 4.18 probe, 2026-12-29, two hosts with one guest each, first host expanded, then `gtk_filter_changed(live, GTK_FILTER_CHANGE_DIFFERENT)`

```
=== incremental 1, no delete ===
incremental=1 delete=0 after expand n=3 expanded=1
immediately after DIFFERENT n=0
after idle n=2 first expanded=0
=== incremental 0, no delete ===
incremental=0 delete=0 after expand n=3 expanded=1
immediately after DIFFERENT n=3
after idle n=3 first expanded=1
=== incremental 1, delete other host ===
incremental=1 delete=1 after expand n=3 expanded=1
immediately after DIFFERENT n=0
after idle n=1 first expanded=0
=== incremental 0, delete other host ===
incremental=0 delete=1 after expand n=3 expanded=1
immediately after DIFFERENT n=2
after idle n=2 first expanded=1
```

  - Incremental `DIFFERENT` drops every tree row. The host comes back collapsed.
  - The same `DIFFERENT` with incremental off keeps the expanded host open.

#### Debug code added (remove when complete)

None in the product tree. The probes lived in `/tmp/tree-reload-probe.c` and `/tmp/tree-reload-probe2.c`.

### Proposed fix

A later `SystemInfo.list` reply updates the rows already on screen. The live tree filters run in one pass, so `deleted_dt` can hide a row without dropping every `Gtk.TreeListRow`. The flat list keeps the objects already held.

### ✅ 1. `controller/tab/Asset/SystemInfo.vala` — live tree filters: apply `deleted_dt` in one pass

**Why:** Incremental `Gtk.FilterListModel` plus `Gtk.FilterChange.DIFFERENT` empties the match set first. The tree then rebuilds every host collapsed.

**Where:** constructor, the `live_roots` model and the child model returned by the `Gtk.TreeListModel` create function.

**Depends on:** none.

#### Remove

```vala
			var live_roots = new Gtk.FilterListModel(this.store.roots, this.store.live) {
				incremental = true
			};
```

#### Replace with

```vala
			var live_roots = new Gtk.FilterListModel(this.store.roots, this.store.live) {
				incremental = false
			};
```

#### Remove

```vala
				return new Gtk.FilterListModel(this.store.children.get(id), this.store.live) {
					incremental = true
				};
```

#### Replace with

```vala
				return new Gtk.FilterListModel(this.store.children.get(id), this.store.live) {
					incremental = false
				};
```

### ✅ 2. `controller/store/SystemInfo.vala` — `load`: fill `items` in the same filing loops

**Why:** A later reply already `copy_from`s, appends, and sets `deleted_dt`. A second walk of `listed` duplicated that work. `this.items = listed` only on the first fill. After that, the same loops add, replace, or drop the matching `items_store` row with `index_of` on the object already held.

**Where:** `load` filing loops and the three lines after them.

**Depends on:** none.

The first-fill assignment stays:

```vala
			this.live.changed(Gtk.FilterChange.DIFFERENT);
			if (this.items_store.size == 0) {
				this.items = listed;
			}
			this.busy = false;
```

### ✅ 3. Drop the 0.1.152 `Agent.list` patch

**Why:** No deployed server is that old. The method copied the filing loops. That was the duplicate.

**Where:** `load` hello branch, `delete_me_when_no_server_older_than_0_1_152`, `TreeMachine` kind patch, and the old-server half of `controller/tests/system-info-tree.vala`.

**Depends on:** §2.

The method, the `0.1.152` branch in `load`, and the TreeMachine helper are gone. `SystemInfo.list` is expected to send `kind`, `host`, and `parent_id`.

### LLM

- ℹ️ 2026-12-29: Earlier drafts of this report inverted the complaint. Those drafts said the open tree was annoying and that load should collapse hosts. That text is withdrawn.
- 🚫 A walk that force-collapses every host on `store.busy` is the wrong repair.
- ℹ️ Probe: `/tmp/tree-reload-probe.c` and `/tmp/tree-reload-probe2.c` against GTK 4.18.5.
- ℹ️ The search `FilterListModel` on `this.store` stays `incremental = true`. Only the live `deleted_dt` filters change.
- 🚫 A second walk of `listed` into `items_store` after the filing loops is withdrawn. The first fill still assigns `this.items = listed`. Later replies update `items_store` in those same loops.
- ✔️ 2026-12-29: `delete_me_when_no_server_older_than_0_1_152` and the TreeMachine 0.1.152 kind patch are removed.
- ✔️ Applied. Expand a host on Assets → Machines, wait for a `db_changed` list update, and confirm the host stays open.
- ✅ 2026-12-29: user confirmed the whole fix.
