# Monitors and Active Issues show the check_ prefix on every check name

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 The check name in Monitors and Active Issues can drop the `check_` prefix.

### Success scenario

- Monitoring → Monitors shows `apt` for `check_apt`, and `apache` for `check_apache`.
- Monitoring → Active Issues shows the same short name when that row has no description.
- A row with a description still shows the description.
- Assets → machine → Monitors uses that same Check label.
- Search still matches the stored name `check_apt`.
- Edit, Resolve, and save still use the stored name `check_apt`.

### Current behavior

- What you said
  - The check name in Monitors and Active Issues can remove the `check_` prefix.
- Observable outcome
  - Desktop controller **0.1.159**, Monitoring lists show names such as `check_apt`.

### Codebase observed behavior

- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) paints the Monitors Check cell from `row.check_name`.

```185:195:controller/tab/Monitoring/Services.vala
					wide.label = row.check_name;
					wide.tooltip_text = text != "" ? text : null;
					if (text == "" && row.check_name != "") {
						wide.tooltip_text = row.check_name;
					}
					return;
				}
				var name = (Gtk.Label) ((Gtk.Box) item.child).get_first_child();
				var description = (Gtk.Label) name.get_next_sibling();
				name.label = row.check_name;
				name.tooltip_text = row.check_name != "" ? row.check_name : null;
```

- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) `view_check_label` prefers the description, then the stored `view_check_name`.
- [`controller/resources/columns/monitor_issues.csv`](../../controller/resources/columns/monitor_issues.csv) and [`controller/resources/columns/monitor_machine.csv`](../../controller/resources/columns/monitor_machine.csv) Check is `view-check-label`.
- [`controller/filter/MonitorIssues.vala`](../../controller/filter/MonitorIssues.vala) search uses `view_check_name`. [`controller/filter/MonitorServices.vala`](../../controller/filter/MonitorServices.vala) search uses `check_name`.
- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) loads and saves with `row.check_name`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

**Why:** The stored check name stays `check_apt` for NRPE, RPC, and search. The lists only need the short label.

**Where:** `MonitorState.view_check_label` for Active Issues and machine Monitors. The Monitors Check factory in `Services.vala`.

### ✔️ Phase 1 — drop the `check_` prefix on the Check label

##### `shared/SQT/MonitorState.vala`

#### Replace

```vala
		/**
		 * Prefer the description, with the check name as a fallback.
		 */
		public string view_check_label {
			owned get {
				var description = this.view_service_description.strip();
				return description == "" ? this.view_check_name : description;
			}
		}
```

#### Replace with

```vala
		/**
		 * Prefer the description, with the check name as a fallback.
		 *
		 * A fallback that starts with ''check_'' drops that prefix.
		 */
		public string view_check_label {
			owned get {
				var description = this.view_service_description.strip();
				if (description != "") {
					return description;
				}
				if (this.view_check_name.has_prefix("check_")) {
					return this.view_check_name.substring(6);
				}
				return this.view_check_name;
			}
		}
```

##### `controller/tab/Monitoring/Services.vala`

#### Replace

```vala
				var row = (Argus.Shared.SQV.MonitorSummary) item.item;
				var text = row.service_description.strip();
				if (!window.is_narrow) {
					var wide = (Gtk.Label) item.child;
					wide.label = row.check_name;
					wide.tooltip_text = text != "" ? text : null;
					if (text == "" && row.check_name != "") {
						wide.tooltip_text = row.check_name;
					}
					return;
				}
				var name = (Gtk.Label) ((Gtk.Box) item.child).get_first_child();
				var description = (Gtk.Label) name.get_next_sibling();
				name.label = row.check_name;
				name.tooltip_text = row.check_name != "" ? row.check_name : null;
```

#### Replace with

```vala
				var row = (Argus.Shared.SQV.MonitorSummary) item.item;
				var text = row.service_description.strip();
				var shown = row.check_name;
				if (shown.has_prefix("check_")) {
					shown = shown.substring(6);
				}
				if (!window.is_narrow) {
					var wide = (Gtk.Label) item.child;
					wide.label = shown;
					wide.tooltip_text = text != "" ? text : null;
					if (text == "" && shown != "") {
						wide.tooltip_text = shown;
					}
					return;
				}
				var name = (Gtk.Label) ((Gtk.Box) item.child).get_first_child();
				var description = (Gtk.Label) name.get_next_sibling();
				name.label = shown;
				name.tooltip_text = shown != "" ? shown : null;
```

##### `server/tests/monitoring-agent.vala`

#### Replace

```vala
			assert(listed.get(1).view_check_label == "check_load");
```

#### Replace with

```vala
			assert(listed.get(1).view_check_label == "load");
```

##### `CHANGELOG.md`

#### Add

Under **0.1.161** **Changed**:

```markdown
- Monitoring → Monitors and Active Issues drop the `check_` prefix from the Check label. Search, Edit, and Resolve still use the stored name.
```

### LLM

- ℹ️ Stored names stay `check_*`. Agent NRPE, `MonitorSummary.assets`, and Edit Monitor keep that string.
- ℹ️ Active Issues Check already prefers `service_description`. The prefix is visible when that description is empty.
- ℹ️ Fleet Monitors always shows `check_name` in the cell. The description is the tooltip, or the second line when `is_narrow`.
- ℹ️ Issue detail Check is also `view-check-label`, so that pane follows the same getter.
- 🚫 Do not rename checks in the database or on the wire.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `shared/SQT/MonitorState.vala`
- ℹ️ `controller/tab/Monitoring/Services.vala`
- ✔️ 2026-12-24: `view_check_label` and the Monitors Check factory drop a leading `check_`. Stored `check_name` is unchanged. The monitoring-agent test now expects `load`.
- ⏳ `ninja -C build` stopped: `Error writing to deps log: Permission denied.` `build/.ninja_deps` is `root:root` and not writable. Controller compile and `monitoring-agent-rpc` were not run. The live window is still `/usr/bin/argusrm-controller` **0.1.159**.
