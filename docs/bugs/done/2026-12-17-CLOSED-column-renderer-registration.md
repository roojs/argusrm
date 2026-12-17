# Column renderers register like RPC handlers, starting with tree-machine

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `column_factory` switch is too large; new formats get their own class.
- 🔷 **`tree-machine`** first; one base class per CSV format, not delegates.

### Success scenario

- **`tree-machine`** lives only in **`TreeMachine`**.
- **`Application`** calls **`ColumnRenderer.register()`** before any grid; **`column_factory`** returns **`Object.new(renderer_type, …).factory`**.
- Legacy formats stay in the switch until moved.

### Resolution

- ✔️ [`ColumnRenderer.vala`](../../controller/tab/column_renderer/ColumnRenderer.vala) — base class, **`factory`**, **`ColumnRenderer.register()`** (allocates **`types`**, calls each format **`register()`**).
- ✔️ Formats shipped: [`TreeMachine`](../../controller/tab/column_renderer/TreeMachine.vala) (`tree-machine`), [`Status`](../../controller/tab/column_renderer/Status.vala), [`MonitorStatus`](../../controller/tab/column_renderer/MonitorStatus.vala).
- ✔️ [`controller/tab/Base.vala`](../../controller/tab/Base.vala) — `column_factory(Store.ColumnSchema, bool)`; registered path returns **`renderer.factory`**; **`status`** / **`monitor-status`** / **`bind_monitor_status`** removed from switch.
- ✔️ [`Application.vala`](../../controller/Application.vala) / [`android/Application.vala`](../../controller/android/Application.vala) — **`Tab.ColumnRenderer.ColumnRenderer.register()`** after RPC register.
- ✔️ Machines CSV — `tree-machine` on computer name.
- Further extractions — **Follow-on** below (out of scope for this report).
- Verified: `ninja -C build`.

### Proposed fix

#### ✔️ Phase 1 — `ColumnRenderer` base (type map) + `Tab.Base.column_factory` hook

##### Add `controller/tab/column_renderer/ColumnRenderer.vala`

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
	 * Abstract base for one CSV ''format'' string. Each format is a subclass.
	 */
	public abstract class ColumnRenderer : GLib.Object
	{
		public static Gee.HashMap<string, GLib.Type> types;

		public Gtk.SignalListItemFactory factory { get; private set; }

		public Tab.Base page { get; construct; }
		public Store.ColumnSchema column { get; construct; }
		public bool header_column { get; construct; }

		construct {
			this.factory = new Gtk.SignalListItemFactory();
			this.factory.setup.connect((obj) => {
				this.setup_cell((Gtk.ListItem) obj);
			});
			this.factory.bind.connect((obj) => {
				this.bind_cell((Gtk.ListItem) obj);
			});
			this.factory.unbind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				if (item.child == null) {
					return;
				}
				var binding = item.child.get_data<GLib.Binding>("argus-column-binding");
				if (binding != null) {
					binding.unbind();
				}
				item.child.set_data<GLib.Binding>("argus-column-binding", null);
				if (item.child is Gtk.Label) {
					((Gtk.Label) item.child).remove_css_class("argus-this-controller");
				}
				if (item.child is Argus.Controller.Widget.HoldButton) {
					((Argus.Controller.Widget.HoldButton) item.child).reset();
				}
			});
		}

		protected abstract void setup_cell(Gtk.ListItem item);
		protected abstract void bind_cell(Gtk.ListItem item);

		/**
		 * Unwrap {@link Gtk.TreeListRow} for tree columns.
		 *
		 * @return false when bind should stop early
		 */
		protected bool attach_expander(ref GLib.Object row, Gtk.TreeExpander expander)
		{
			if (!(row is Gtk.TreeListRow)) {
				expander.hide_expander = true;
				return true;
			}
			var list_row = (Gtk.TreeListRow) row;
			expander.list_row = list_row;
			expander.hide_expander = !list_row.expandable;
			if (list_row.item == null) {
				return false;
			}
			row = list_row.item;
			return true;
		}
	}
}
```

##### `controller/tab/Base.vala` — grid column loop

#### Replace

```vala
				var factory = this.column_factory(col.name, col.format, header_column);
```

#### With

```vala
				var factory = this.column_factory(col, header_column);
```

##### `controller/tab/Base.vala` — `column_factory` signature and renderer branch

#### Replace

```vala
		private Gtk.SignalListItemFactory column_factory(string name, string format, bool header_column)
		{
			var attrs = new Pango.AttrList();
```

#### With

```vala
		private Gtk.SignalListItemFactory column_factory(
			Store.ColumnSchema column,
			bool header_column
		) {
			var renderer_type =
				Tab.ColumnRenderer.ColumnRenderer.types.get(column.format);
			if (renderer_type != null) {
				return ((Tab.ColumnRenderer.ColumnRenderer) GLib.Object.new(
					renderer_type,
					page: this,
					column: column,
					header_column: header_column
				)).factory;
			}
			var name = column.name;
			var format = column.format;
			var attrs = new Pango.AttrList();
```

#### ✔️ Phase 2 — `TreeMachine`

##### Add `controller/tab/column_renderer/TreeMachine.vala`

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
	 * Machines computer name: expander, jigsaw for LXC guests, kind prefix otherwise.
	 */
	public class TreeMachine : ColumnRenderer
	{
		public static void register()
		{
			ColumnRenderer.types.set("tree-machine", typeof(TreeMachine));
		}

		protected override void setup_cell(Gtk.ListItem item)
		{
			var attrs = new Pango.AttrList();
			attrs.insert(Pango.attr_weight_new(Pango.Weight.SEMIBOLD));
			var kind_icon = new Gtk.Image() {
				valign = Gtk.Align.CENTER,
				pixel_size = 16,
				visible = false
			};
			var name_label = new Gtk.Label("") {
				xalign = 0,
				hexpand = true,
				ellipsize = Pango.EllipsizeMode.END,
				attributes = this.header_column ? attrs : null
			};
			var row_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
			row_box.append(kind_icon);
			row_box.append(name_label);
			item.child = new Gtk.TreeExpander() {
				indent_for_depth = true,
				indent_for_icon = false,
				child = row_box
			};
			item.child.set_data("argus-grid-row", item);
		}

		protected override void bind_cell(Gtk.ListItem item)
		{
			var row = (GLib.Object) item.item;
			if (item.child == null || row == null) {
				return;
			}
			var expander = (Gtk.TreeExpander) item.child;
			if (!this.attach_expander(ref row, expander)) {
				return;
			}
			var row_box = (Gtk.Box) expander.child;
			var kind_icon = (Gtk.Image) row_box.get_first_child();
			var name_label = (Gtk.Label) kind_icon.get_next_sibling();
			var shown_name = "";
			var name_prop = row.get_class().find_property(this.column.name);
			if (name_prop != null && name_prop.value_type == GLib.Type.STRING) {
				var name_value = GLib.Value(GLib.Type.STRING);
				row.get_property(this.column.name, ref name_value);
				shown_name = name_value.get_string() != null ? name_value.get_string() : "";
			}
			var lxc_guest = row is Argus.Shared.OSQuery.SystemInfo &&
				((Argus.Shared.OSQuery.SystemInfo) row).parent_id != 0;
			if (lxc_guest) {
				kind_icon.icon_name = "application-x-addon";
				kind_icon.tooltip_text = "LXC";
				kind_icon.visible = true;
				name_label.label = shown_name;
				name_label.tooltip_text = shown_name != "" ? shown_name : null;
				return;
			}
			kind_icon.icon_name = null;
			kind_icon.tooltip_text = null;
			kind_icon.visible = false;
			var kind_prop = row.get_class().find_property("kind");
			if (kind_prop == null || kind_prop.value_type != GLib.Type.STRING) {
				name_label.label = shown_name;
				name_label.tooltip_text = shown_name != "" ? shown_name : null;
				return;
			}
			var kind_value = GLib.Value(GLib.Type.STRING);
			row.get_property("kind", ref kind_value);
			var kind_text = kind_value.get_string();
			if (kind_text != null && kind_text != "") {
				shown_name = kind_text + " " + shown_name;
			}
			name_label.label = shown_name;
			name_label.tooltip_text = shown_name != "" ? shown_name : null;
		}
	}
}
```

##### `controller/meson.build`

After **`tab/Base.vala`**, add:

#### Add

```meson
	'tab/column_renderer/ColumnRenderer.vala',
	'tab/column_renderer/TreeMachine.vala',
```

##### `docs/meson.build`

Add the same two paths to the valadoc source list beside **`tab/Base.vala`**.

#### ✔️ Phase 3 — `Application` init (with RPC)

##### `controller/Application.vala`

In **`command_line`**, immediately after **`Argus.Controller.Command.rpc_register();`**

#### Add

```vala
			Tab.ColumnRenderer.ColumnRenderer.register();
```

##### `controller/android/Application.vala`

In **`activate`**, immediately after **`Argus.Controller.Command.rpc_register();`**

#### Add

```vala
				Tab.ColumnRenderer.ColumnRenderer.register();
```

#### ✔️ Phase 4 — Machines CSV (`2026-12-16-ISSUE-android-review-easy-wins.md` Phase 2.1)

##### `controller/resources/columns/system_info.csv`

#### Replace

```text
Computer name,computer-name,ON,150,tree-text,ON
```

#### With

```text
Computer name,computer-name,ON,150,tree-machine,ON
```

##### `controller/resources/columns/system_info.narrow.csv`

#### Replace

```text
Computer name,computer-name,ON,160,tree-text,ON
```

#### With

```text
Computer name,computer-name,ON,160,tree-machine,ON
```

### Follow-on — extractions from [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `column_factory`

PoC pattern: one subclass per CSV **`format`**, **`static void register()`** → **`ColumnRenderer.types.set`**; **`ColumnRenderer.register()`** allocates **`types`** and calls each format **`register()`**. Lift **`setup`** + **`bind`** into the subclass; use **`this.page`** where needed.

Rough size is **bind** (+ dedicated **`setup`**) lines in **`column_factory`** today (~865–1590).

#### Tier 1 — large / you called these out

| CSV `format` | Proposed class | ~lines | CSV / notes |
| --- | --- | --- | --- |
| `install` | `Install` | setup 12, bind 25 | [`distributables.csv`](../../controller/resources/columns/distributables.csv); FIXME in Base; **`page.action_confirmed`**, version-id / filename sensitivity |
| ✔️ `status` | `Status` | — | [`Status.vala`](../../controller/tab/column_renderer/Status.vala) |
| ✔️ `monitor-status` | `MonitorStatus` | — | [`MonitorStatus.vala`](../../controller/tab/column_renderer/MonitorStatus.vala); **`bind_monitor_status`** removed from **`Tab.Base`** |
| `controller-kind` | `ControllerKind` | setup 7 (shared label), bind 32 | [`agent.csv`](../../controller/resources/columns/agent.csv); narrow **C**/**A**; **`fingerprint`** → **`argus-this-controller`** |
| `elapsed` | `Elapsed` | setup 7, bind 44 | monitor_issues / machine; relative time + full tooltip |
| `cidr` | `Cidr` | setup 7, bind 53 | [`interface_addresses_machine.csv`](../../controller/resources/columns/interface_addresses_machine.csv); mask → prefix bit walk |

#### Tier 2 — medium (still worth a class)

| CSV `format` | Proposed class | ~lines | Notes |
| --- | --- | --- | --- |
| `bytes` | `Bytes` | bind 15 | IEC **`format_size`** + label setup (right-align group) |
| `date` | `Date` | bind 25 | unix → `%Y-%m-%d` + tooltip |
| `mhz` | `Mhz` | bind 13 | grouped with number/percent setup in switch today |
| `tree-text` | `TreeText` | setup 12, bind 40 | generic kind prefix; **`tree-machine`** already split for Machines |
| `bin` / `remove` / `archive` | `HoldRemove` (one class, three **`register`** keys) | setup 21, bind 10–8 each | **`HoldButton`**; same **`Type`** for all three formats |
| `edit` | `Edit` | setup 15, bind early return | **`bind_property("refreshing")`** on **`page`** |
| `tick-connected` | `TickConnected` | bind 18 | custom **`bind_property`** transform for icon |
| `rating` | `Rating` | bind 10 | **`ProgramClass.Rating.show`** |
| `leaf` | `Leaf` | bind 25 | top-level package tooltips |
| `machine-kind` | `MachineKind` | bind 18 | LXC / VM icons (Assets monitoring grids) |
| `kind` | `Kind` | bind 10 | Programs application vs service icons |
| `maxver` | `MaxVer` | bind 15 | **`version-spread`** css vs min-version |

#### Tier 3 — leave in switch for now

Small **`setup`** only or thin **`bind`**: `play`, `edit-preview`, `check`, `tick`, `tick-registered`, `percent`, `number`, `text`, `dim-text`, `tree`, default label + **`mark_explicit`** on **`name`**.

**`mark_explicit`**: stays on **`Tab.Base`** until a **`Text`** / packages **`name`** renderer is extracted; that renderer would call the same logic via **`page`** or a moved package-only helper you approve later.

#### Suggested order

1. ✔️ **`Status`** + **`MonitorStatus`**.
2. **`Install`** (isolates distributables FIXME).
3. **`ControllerKind`**, **`Elapsed`**, **`Cidr`** (agent + issues + interfaces).
4. **`TreeText`**, **`Bytes`**, **`Date`**, hold/archive group, then tier 2 as touched.

Each extraction: add **`tab/column_renderer/{Name}.vala`**, **`register()`** line in both **`Application`** files, delete matching **`case`** branches from **`column_factory`** only when that format has no remaining callers in the switch.

### LLM

- **`ColumnRenderer.factory`** is the **`Gtk.SignalListItemFactory`**; base **`construct`** wires **`setup`** / **`bind`** / **`unbind`** (same body as legacy **`column_factory`** **`unbind`**). **`Tab.Base`** returns **`renderer.factory`** only — no **`connect`** there for registered formats.
- 🚫 **`ColumnRenderer`** does **not** extend **`Gtk.SignalListItemFactory`** — composition via **`factory`** property.
- 🚫 Extra methods on **`Tab.Base`** / **`ColumnRenderer`** — only **`setup_cell`** / **`bind_cell`** / **`attach_expander`** on the base; **`static void register()`** on each format class.
- **`bind_cell`** uses **early `return`** guards (no nested **`if`/`else`** branches for alternate paths).
- **`ColumnRenderer.register()`** allocates **`types`** and calls every format **`register()`**; **`Application`** calls that once beside RPC register.
- 🚫 **`null`** check or lazy init of **`types`** inside **`column_factory`**.
- 🚫 No **`docs/rpc-commands.md`**.