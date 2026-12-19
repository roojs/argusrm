# Opening Tasks aborts on the Connected column sorter

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 The controller aborted after connect with `gtk_string_sorter_set_expression` asserting that the expression value type is `G_TYPE_STRING`.
- 🔷 The gdb backtrace is `column_sorter` from `Tasks` constructing the column grid.

### Success scenario

- The controller stays up after hello and builds the Tasks grid.
- Register Current also builds, including the Connected column.
- Sorting Connected orders rows by `ConnectionStatus`.

### Current behavior

- What you said
  - After `RPC-Daemon.hello`, the controller logged `ScriptRepository.list`, then `Duplicate custom ID: view-name`, then the string-sorter critical, then aborted.
- Observable outcome
  - `argusrm-controller` received `SIGABRT`.
  - The backtrace ends in `Tab.Tasks` construct calling `column_grid` / `column_menu` / `column_sorter`.

### Codebase observed behavior

- [`controller/resources/columns/task_targets.csv`](../../../controller/resources/columns/task_targets.csv) Connected is `agent-id-connection-status` with Sort `ON`.
- [`controller/resources/columns/agent.csv`](../../../controller/resources/columns/agent.csv) and [`agent.narrow.csv`](../../../controller/resources/columns/agent.narrow.csv) Connected is `connection-status` with Sort `ON`.
- [`shared/SQT/TaskTarget.vala`](../../../shared/SQT/TaskTarget.vala) `agent_id_connection_status` is `ConnectionStatus`.
- [`shared/Agent.vala`](../../../shared/Agent.vala) `connection_status` is `ConnectionStatus`.
- [`shared/ConnectionStatus.vala`](../../../shared/ConnectionStatus.vala) is an enum.
- [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) `column_sorter` returns `Gtk.NumericSorter` for numbers and booleans. After that switch, a non-enum returns `Gtk.StringSorter`. An enum returns `Gtk.CustomSorter` on the enum value.

```673:709:controller/tab/Base.vala
			switch (prop.value_type) {
				case GLib.Type.INT:
				case GLib.Type.INT64:
				case GLib.Type.UINT:
				case GLib.Type.UINT64:
				case GLib.Type.FLOAT:
				case GLib.Type.DOUBLE:
				case GLib.Type.BOOLEAN:
					return new Gtk.NumericSorter(expr);

				default:
					break;
			}
			if (!prop.value_type.is_enum()) {
				return new Gtk.StringSorter(expr) {
					ignore_case = true
				};
			}
			return new Gtk.CustomSorter((oa, ob) => {
				var row_a = (GLib.Object) oa;
				var row_b = (GLib.Object) ob;
				if (row_a is Gtk.TreeListRow) {
					row_a = ((Gtk.TreeListRow) row_a).item;
					row_b = ((Gtk.TreeListRow) row_b).item;
				}
				var va = GLib.Value(prop.value_type);
				var vb = GLib.Value(prop.value_type);
				row_a.get_property(sort_name, ref va);
				row_b.get_property(sort_name, ref vb);
				if (va.get_enum() < vb.get_enum()) {
					return Gtk.Ordering.SMALLER;
				}
				if (va.get_enum() > vb.get_enum()) {
					return Gtk.Ordering.LARGER;
				}
				return Gtk.Ordering.EQUAL;
			});
```

- [`controller/Window.vala`](../../../controller/Window.vala) constructs `Tab.Tasks` while building the page stack, so the abort happens at startup.
- [`controller/Application.vala`](../../../controller/Application.vala) turns a GTK critical into `GLib.error` when `--debug-critical` is on.

### Debugging

#### Current debug output

- User gdb / controller log, 2026-12-19 16:22, `/usr/bin/argusrm-controller --debug --debug-critical`.

```text
16:22:18.177369: G_LOG_LEVEL_DEBUG :  : TlsSession.vala:255: id=3 method=ScriptRepository.list

(argusrm-controller:3824007): Gtk-WARNING **: 16:22:18.305: Duplicate custom ID: view-name
16:22:18.403673: G_LOG_LEVEL_CRITICAL : Gtk : gtk_string_sorter_set_expression: assertion 'expression == NULL || gtk_expression_get_value_type (expression) == G_TYPE_STRING' failed

** (process:3824007): ERROR (recursed) **: Application.vala:399: Critical warning: [Gtk] gtk_string_sorter_set_expression: assertion 'expression == NULL || gtk_expression_get_value_type (expression) == G_TYPE_STRING' failed
```

- Backtrace (user gdb)

```text
#15 gtk_string_sorter_new
#16 argus_controller_tab_base_column_sorter at ../controller/tab/Base.vala:682
#17 argus_controller_tab_base_column_menu at ../controller/tab/Base.vala:406
#18 argus_controller_tab_base_column_grid at ../controller/tab/Base.vala:619
#19 argus_controller_tab_tasks_construct at ../controller/tab/Tasks.vala:92
```

- `/tmp/probe_enum_sorter2 numeric` and `/tmp/probe_enum_sorter2 string` — GTK 4.18.5, enum property expression.

```text
=== numeric ===
mode=numeric expr=ProbeStatus
Gtk-CRITICAL: Invalid value type ProbeStatus for expression
numeric constructed
Gtk-CRITICAL: Invalid value type ProbeStatus for expression
compare=0

=== string ===
mode=string expr=ProbeStatus
Gtk-CRITICAL: gtk_string_sorter_set_expression: assertion 'expression == NULL || gtk_expression_get_value_type (expression) == G_TYPE_STRING' failed
```

- `/tmp/probe_enum_sorter3` — `Gtk.CustomSorter` comparing enum integers.

```text
custom offline vs online=-1 online vs flap=-1 flap vs offline=1 same=0
```

- `/tmp/probe_bool_sorter` — boolean `NumericSorter` still works.

```text
bool expr type=gboolean
false vs true=-1
```

- Rebuilt `build/controller/argusrm-controller --debug --debug-critical`, 2026-12-19 16:38 and 16:40.

```text
16:38:52.276610: TlsSession.vala:255: id=3 method=ScriptRepository.list
Gtk-WARNING: Duplicate custom ID: view-name
16:38:52.639072: Session.vala:436: replied id=3
16:38:52.639907: TlsSession.vala:255: id=4 method=Distributable.list
```

- Takeaway
  - The original abort was during `ScriptRepository.list`, before that reply, in `column_sorter`.
  - The rebuilt controller passed that point. No `gtk_string_sorter_set_expression` critical.
  - `Distributable.list` then failed with `Broken pipe` because `/usr/bin/argusrm-controller` was still connected and the server replaced agent 18.

```text
16:40:45.354391: recv id=3 method=ScriptRepository.list
16:40:45.362569: recv id=24 method=RPC-Daemon.resume
16:40:45.362901: agent 18 replaced an older connection
16:40:45.362923: closing connection 18
```

#### Debug code added (remove when complete)

- None in product code. Temporary probes lived under `/tmp`.

### ✅ Proposed fix

- Root cause
  - Connected used to be a boolean. `NumericSorter` accepts that.
  - The column now names the `ConnectionStatus` enum, and Sort stays `ON`.
  - `column_sorter` treats every non-numeric type as a string.
  - `Gtk.StringSorter` requires `G_TYPE_STRING`, so constructing the sorter raises the critical and the controller aborts.
- `Gtk.NumericSorter` is the wrong replacement. On GTK 4.18.5 it rejects an enum expression with `Invalid value type` and does not compare the values.
- Sort the enum with `Gtk.CustomSorter` on the integer value. Tree rows still read `Gtk.TreeListRow.item`, matching the existing expression path.

#### [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) — `column_sorter`

##### Remove

```vala
		 *  * Numeric and boolean properties return
		 *    {@link Gtk.NumericSorter}.
		 *  * ''remove'' sorts by ''installed''.
		 *  * String properties return {@link Gtk.StringSorter}
		 *    ignoring case.
		 *  * Returns null when the property is not on the row class yet.
```

##### Replace with

```vala
		 *  * Numeric and boolean properties return
		 *    {@link Gtk.NumericSorter}.
		 *  * Enum properties return {@link Gtk.CustomSorter}
		 *    on the enum value.
		 *  * ''remove'' sorts by ''installed''.
		 *  * String properties return {@link Gtk.StringSorter}
		 *    ignoring case.
		 *  * Returns null when the property is not on the row class yet.
```

##### Remove

```vala
			switch (prop.value_type) {
				case GLib.Type.INT:
				case GLib.Type.INT64:
				case GLib.Type.UINT:
				case GLib.Type.UINT64:
				case GLib.Type.FLOAT:
				case GLib.Type.DOUBLE:
				case GLib.Type.BOOLEAN:
					return new Gtk.NumericSorter(expr);

				default:
					return new Gtk.StringSorter(expr) {
						ignore_case = true
					};
			}
```

##### Replace with

```vala
			switch (prop.value_type) {
				case GLib.Type.INT:
				case GLib.Type.INT64:
				case GLib.Type.UINT:
				case GLib.Type.UINT64:
				case GLib.Type.FLOAT:
				case GLib.Type.DOUBLE:
				case GLib.Type.BOOLEAN:
					return new Gtk.NumericSorter(expr);

				default:
					break;
			}
			if (!prop.value_type.is_enum()) {
				return new Gtk.StringSorter(expr) {
					ignore_case = true
				};
			}
			return new Gtk.CustomSorter((oa, ob) => {
				var row_a = (GLib.Object) oa;
				var row_b = (GLib.Object) ob;
				if (row_a is Gtk.TreeListRow) {
					row_a = ((Gtk.TreeListRow) row_a).item;
					row_b = ((Gtk.TreeListRow) row_b).item;
				}
				var va = GLib.Value(prop.value_type);
				var vb = GLib.Value(prop.value_type);
				row_a.get_property(sort_name, ref va);
				row_b.get_property(sort_name, ref vb);
				if (va.get_enum() < vb.get_enum()) {
					return Gtk.Ordering.SMALLER;
				}
				if (va.get_enum() > vb.get_enum()) {
					return Gtk.Ordering.LARGER;
				}
				return Gtk.Ordering.EQUAL;
			});
```

#### [`CHANGELOG.md`](../../../CHANGELOG.md)

##### Add

Under `## [0.1.158]` add `### Fixed` with:

```markdown
- The controller no longer aborts when Tasks or Register builds a Connected column whose row property is `ConnectionStatus`.
```

### LLM

- ℹ️ Repro: user started `/usr/bin/argusrm-controller --debug --debug-critical` at 16:22. Tasks is constructed from `controller/Window.vala` during page setup, which matches the backtrace.
- ℹ️ The Connected CSV names changed from `connected` / `agent-id-connected` to `connection-status` / `agent-id-connection-status` in the uncommitted 0.1.158 flap work.
- 🚫 Do not pass the enum `PropertyExpression` to `Gtk.StringSorter`.
- 🚫 Do not pass the enum `PropertyExpression` to `Gtk.NumericSorter`. The probe showed `Invalid value type` and `compare=0`.
- 🚫 Do not turn Sort `OFF` on Connected to hide the abort.
- 🚫 Do not special-case `tick-connected` back onto the boolean `connected` property. The column property is the enum, and `column_sorter` should sort that type.
- ℹ️ `Duplicate custom ID: view-name` is a separate GTK warning from the programs grids. It is not this abort.
- ℹ️ `tests/programs-grid-offtest-lib/tab/Base.vala` is a snapshot copy. This crash is on the controller Tasks/Register grids.
- ✔️ Applied the `column_sorter` enum branch. `ninja -C build controller/argusrm-controller` linked.
- ✔️ User asked to move the enum `CustomSorter` out of the switch. Numeric types return from the switch. After the switch, a non-enum returns `StringSorter`; an enum returns `CustomSorter`.
- ✔️ Rebuilt controller passed Tasks construct and `ScriptRepository.list` with no string-sorter critical.
- ℹ️ Stay-up verify then hit `Distributable.list` `Broken pipe` because `/usr/bin/argusrm-controller --debug` was still connected and replaced the server session. That is not this sorter abort.
- ✅ User confirmed the whole bug done and asked to close it.
- Paths
  - `docs/bug-fix-process.md`
  - `controller/tab/Base.vala`
  - `controller/tab/Tasks.vala`
  - `controller/resources/columns/task_targets.csv`
  - `controller/resources/columns/agent.csv`
  - `shared/ConnectionStatus.vala`
  - `shared/Agent.vala`
  - `shared/SQT/TaskTarget.vala`
