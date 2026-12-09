# Run checks for selected Active Issues
**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 Make the Active Issues grid multi-select.
- 🔷 Show an **Update** button at the top right when at least one row is selected.
- 🔷 Pressing **Update** should call the server to update all selected rows, and the server should notify the agent.
- 🔷 Replace the current status in each selected row with a spinner while that check is running.
- 🔷 Pull back the implementation, write a bug report, and propose the change.
- 🔷 Show the proposed code for review. Call the action `check`.
- 🔷 Make `CHECKING` a `CheckStatus` value and render it through the normal Status renderer.
- 🔷 Keep check IDs numeric instead of converting them to strings. On the check path use `int`, not `int64`.
- 🔷 Add the display properties to `MonitorState`. Do not add an `IssueRow` class.
- 🔷 Return the updated check information and update only that row. Do not fetch the grid again when a check finishes.
- 🔷 Do not add a `CheckBatch` class for routing.
- 🔷 Attempt each result RPC at most once. Cast the warning's check ID to `int` once at the start of the send loop.
- 🔷 Move the Status binding out of the factory callback and use early returns. The toolbar should not save or restore selection around row updates.
- 🔷 Read the notification arguments as sent by the server, without repeating wire-format checks in the handlers.
- 🔷 Look up the selected check IDs in one query. Notify the agent once per matching check ID.
- 🔷 Do not invent batch tokens or UUIDs. Route and match by check ID only.

### Success scenario

- Select several rows on the same machine or on different machines. **Update** appears on the right of the page's toolbar.
- Press **Update** once. Only the selected rows show spinners in their **Status** cells.
- Each affected agent reruns only the selected checks assigned to it.
- If a fresh result is still a problem, its spinner gives way to the returned severity and output, even when the severity did not change.
- An OK result removes the row from Active Issues.
- Each completion updates the matching row without requesting `MonitorCheck.issues`.
- A periodic poll or a changed result keeps a row selected if the row is still visible. A recovered or filtered-out row drops out of the selection.
- An offline or failed target does not prevent other rows from updating. Its spinner clears and the controller reports the failure.
- If sending a result fails, the agent logs the failure and does not resend that result on reconnect.

### Current behavior

- First implementation attempt:
  - Changed the agent notification handler, the scheduler, the server RPC, and the shared result object before writing down the end-to-end contract.
  - The edits had no controller selection, **Update** action, or status spinner. They did not deliver the requested workflow.
- On the user's direction, those four edits were reverted. No product build or runtime verification was attempted with them.

### Codebase observed behavior

- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) creates the grid without the multi-select flag. Its page toolbar contains search and severity filters.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) already supports multi-select with the second argument to `column_grid`. Its Status format renders a dot with a tooltip.
- [`controller/store/Monitoring/Issues.vala`](../../controller/store/Monitoring/Issues.vala) replaces the list on each successful `MonitorCheck.issues` call. The page polls every 30 seconds while shown.
- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) returns a machine-specific `monitor_check.id` as `check_id`. This is the row's rerun target, even when two machines have a check with the same name.
- [`agent/Monitoring/Schedule.vala`](../../agent/Monitoring/Schedule.vala) runs checks serially and currently reports only when the current or confirmed state changes:
  ```vala
  if (state_changed || previous_hard_state != service.hard_state) {
      this.result_changed(service, (service.finished_at - started_at) / GLib.TimeSpan.MILLISECOND);
  }
  ```
- [`agent/Application.vala`](../../agent/Application.vala) handles `agent.monitor_refresh` by pulling schedule settings. That notification does not ask an agent to run a specific check.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### `shared/Monitoring/CheckStatus.vala` — `CHECKING`

**Where:** Extend the enum and `label()`. **Depends on:** none. `CHECKING = -2` is a display state outside the reported NRPE range; the server's validation and database schema stay unchanged.

#### Remove

```vala
	 * ''UNCHECKED'' is Argus-only: no result is available yet.
```

#### Replace with

Document both values that aren't NRPE results.

```vala
	 * ''UNCHECKED'' is Argus-only: no result is available yet.
	 * ''CHECKING'' is a display state while an on-demand check runs.
```

#### Add

Before `UNCHECKED = -1`, add the transient value.

```vala
		CHECKING = -2,
```

#### Remove

```vala
		 * Label for a reported check result.
		 *
		 * @return the status name, or an empty string before a result
```

#### Replace with

In the `label()` docblock, include display states.

```vala
		 * Label for the displayed status.
		 *
		 * @return the status name, or an empty string for unchecked
```

#### Add

In `label()`, before `case OK:`, supply the checking tooltip. The existing `css_class()` default remains empty, so this value has no dot.

```vala
				case CHECKING:
					return "Checking…";
```

#### `controller/tab/Base.vala` — `column_factory`: render `CHECKING` in the Status cell

**Where:** Change only the existing `status` format in setup and bind. Put the binding in one helper beside `column_factory()`. **Depends on:** `CheckStatus.CHECKING`.

##### Part 1 — Setup

#### Add

In the setup `case "status":`, after `cell.append(dot);`, add the spinner beside the dot.

```vala
						cell.append(new Adw.Spinner() {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER,
							hexpand = true,
							visible = false
						});
```

##### Part 2 — Binding

#### Add

In the first bind `switch (format)`, before `case "check":`, delegate the Status binding before the one-shot property read.

```vala
					case "status":
						this.bind_status((Gtk.Box) item.child, row, name);
						return;

```

#### Remove

```vala
					case "status":
						var flag = Argus.Shared.Monitoring.CheckStatus.UNCHECKED;
						if (prop.value_type == GLib.Type.INT) {
							flag = (Argus.Shared.Monitoring.CheckStatus) value.get_int();
						}
						if (prop.value_type == typeof(Argus.Shared.Monitoring.CheckStatus)) {
							flag = (Argus.Shared.Monitoring.CheckStatus) value.get_enum();
						}
						var cell = (Gtk.Box) item.child;
						var dot = (Gtk.Box) cell.get_first_child();
						var css_class = flag.css_class();
						dot.visible = css_class != "";
						dot.css_classes = dot.visible ?
							new string[] { "status-dot", css_class } : new string[] { "status-dot" };
						cell.tooltip_text = null;
						var tip_prop = row.get_class().find_property("tooltip-" + name);
						if (tip_prop != null && tip_prop.value_type == GLib.Type.STRING) {
							var tip_val = GLib.Value(GLib.Type.STRING);
							row.get_property("tooltip-" + name, ref tip_val);
							var tip = tip_val.get_string();
							if (tip != null && tip != "") {
								cell.tooltip_text = tip;
							}
						}
						break;

```

#### Add

After `column_factory()`, add `bind_status()`. The existing factory unbind handler releases the stored binding.

```vala
		/**
		 * Keep the Status cell in sync with its row.
		 *
		 * @param cell Status cell containing the dot and spinner
		 * @param row item displayed in the cell
		 * @param name status property on the row
		 */
		private void bind_status(Gtk.Box cell, GLib.Object row, string name)
		{
			if (row.get_class().find_property(name) == null) {
				return;
			}
			var dot = (Gtk.Box) cell.get_first_child();
			var tooltip = "tooltip-" + name;
			cell.set_data("argus-column-binding", row.bind_property(
				name, cell.get_last_child(), "visible", GLib.BindingFlags.SYNC_CREATE,
				(link, from_value, ref to_value) => {
					var flag = Argus.Shared.Monitoring.CheckStatus.UNCHECKED;
					if (from_value.holds(GLib.Type.INT)) {
						flag = (Argus.Shared.Monitoring.CheckStatus) from_value.get_int();
					}
					if (from_value.holds(typeof(Argus.Shared.Monitoring.CheckStatus))) {
						flag = (Argus.Shared.Monitoring.CheckStatus) from_value.get_enum();
					}
					var css_class = flag.css_class();
					dot.visible = css_class != "";
					dot.css_classes = dot.visible ?
						new string[] { "status-dot", css_class } : new string[] { "status-dot" };
					var checking = flag == Argus.Shared.Monitoring.CheckStatus.CHECKING;
					to_value.set_boolean(checking);
					cell.tooltip_text = null;
					if (checking) {
						cell.tooltip_text = flag.label();
						return true;
					}
					var prop = row.get_class().find_property(tooltip);
					if (prop == null || prop.value_type != GLib.Type.STRING) {
						return true;
					}
					var tip = GLib.Value(GLib.Type.STRING);
					row.get_property(tooltip, ref tip);
					var text = tip.get_string();
					if (text == null || text == "") {
						return true;
					}
					cell.tooltip_text = text;
					return true;
				}));
		}
```

#### `controller/resources/columns/monitor_issues.csv` — Status column

**Where:** Replace the Status entry after Check. **Depends on:** `MonitorState.display_status`.

#### Remove

```csv
Status,current-state,ON,66,status,off
```

#### Replace with

Read the controller's display enum through the existing `status` format.

```csv
Status,display-status,ON,66,status,off
```

#### `controller/tab/Monitoring/Issues.vala` — constructor: selection and Update

**Where:** Apply the following parts in order inside the constructor. **Depends on:** `Store.Monitoring.Issues.check` below.

##### Part 1 — Multi-selection

#### Remove

```vala
			this.column_grid(new Gtk.FilterListModel(this.store, this.filter));
```

#### Replace with

```vala
			this.column_grid(new Gtk.FilterListModel(this.store, this.filter), true);
			var selection = (Gtk.MultiSelection) this.grid.model;
```

##### Part 2 — Page toolbar

#### Add

After `toolbar.append(status);`, add Update. Listen for both selection changes and item removals; GTK emits only `items-changed` when the last selected row is removed.

```vala
			var update = new Gtk.Button.with_label("Update") { visible = false };
			toolbar.append(update);
			this.store.bind_property("checking", update, "sensitive",
				GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
			selection.selection_changed.connect((position, count) => {
				update.visible = !selection.get_selection().is_empty();
			});
			selection.items_changed.connect((position, removed, added) => {
				update.visible = !selection.get_selection().is_empty();
			});
			update.clicked.connect(() => {
				var positions = selection.get_selection();
				if (positions.is_empty()) {
					return;
				}
				var ids = new int[(int) positions.get_size()];
				for (var i = 0; i < ids.length; i++) {
					var row = (Argus.Shared.SQT.MonitorState) selection.get_item(positions.get_nth((uint) i));
					ids[i] = (int) row.check_id;
				}
				this.store.check.begin(ids);
			});
```

#### Add

After the `this.store.failed` handler, show submission, dispatch, or timeout errors.

```vala
			this.store.check_failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast(message));
			});
```

#### `shared/SQT/MonitorState.vala` — controller display properties and delivery count

**Where:** Add the properties after `current_state`, skip the writable property in `bin_write_prop()`, and remove the now-unused delivery counter. **Depends on:** `CheckStatus.CHECKING` and the single-attempt `send()` below.

#### Add

After `current_state`, add the displayed severity and tooltip directly to `MonitorState`.

```vala
		/**
		 * Controller-only severity, or CHECKING while awaiting a result.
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

#### Add

In `bin_write_prop()`, at the top of `switch (prop.name)`, omit the display value from the wire. The existing read-only check already omits the tooltip.

```vala
				case "display-status":
					return;

```

#### Remove

```vala
		// Agent-only delivery count, not stored or sent over RPC.
		public int send_attempts = 0;
```

#### `controller/store/Monitoring/Issues.vala` — pending state and notification

**Where:** Keep the existing `MonitorState` list. Add the pending state below `rows` and connect the notification in the constructor. **Depends on:** the completion RPC below.

##### Part 1 — Class state

#### Add

After the `rows` property, track pending IDs and invalidate any list snapshot overtaken by a check result.

```vala
		private Gee.HashSet<int> pending {
			get; set; default = new Gee.HashSet<int>();
		}
		private uint deadline_id = 0;
		private uint check_revision = 0;

		/**
		 * True while selected checks still await a result.
		 */
		public bool checking { get; private set; default = false; }

		/**
		 * Emitted when a requested check cannot finish in the grid.
		 *
		 * @param message details for the controller toast
		 */
		public signal void check_failed(string message);
```

##### Part 2 — Completion

#### Add

In the constructor after `this.app = app;`, read the server's `o` notification and apply results still pending locally.

```vala
			this.app.rpc.notification.connect((notification) => {
				if (notification.method != "controller.monitor_checked") {
					return;
				}
				var result = (Argus.Shared.SQT.MonitorState) notification.args.get(0).get_object();
				if (!this.pending.remove((int) result.check_id)) {
					return;
				}
				this.apply_check(result);
				this.finish_check();
			});
```

#### `controller/store/Monitoring/Issues.vala` — `load`: keep periodic polling separate

**Where:** Change how `load()` applies a snapshot; leave the list RPC and its existing error handling intact. **Depends on:** `check_revision` and `sync_checks()`.

#### Add

Before `OLLMrpc.Response response;`, capture the latest applied check revision.

```vala
			var revision = this.check_revision;
```

#### Add

After the RPC's `catch` block and before `var removed = this.get_n_items();`, discard a list snapshot that started before a row update arrived. Wait for the next regular poll.

```vala
			if (revision != this.check_revision) {
				this.busy = false;
				return;
			}
```

#### Remove

```vala
			var removed = this.get_n_items();
			this.rows.clear();
			if (response.retval.type() != GLib.Type.INVALID) {
				this.rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
			}
			this.items_changed(0, removed, this.get_n_items());
```

#### Replace with

Pass the snapshot to `merge_rows()` before clearing `busy`.

```vala
			var snapshot = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			if (response.retval.type() != GLib.Type.INVALID) {
				snapshot = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
			}
			this.merge_rows(snapshot);
```

#### Add

After `load()`, keep the existing row object for each surviving check ID. Publish the snapshot in server order so GTK can retain selection by object identity.

```vala
		/**
		 * Apply the latest list without replacing surviving row objects.
		 *
		 * @param snapshot active issues in the server's display order
		 */
		private void merge_rows(Gee.ArrayList<Argus.Shared.SQT.MonitorState> snapshot)
		{
			var previous = new Gee.HashMap<int64?, Argus.Shared.SQT.MonitorState>(
				GLib.int64_hash, GLib.int64_equal);
			foreach (var row in this.rows) {
				previous.set(row.check_id, row);
			}
			for (var i = 0; i < snapshot.size; i++) {
				var incoming = snapshot.get(i);
				var row = previous.get(incoming.check_id);
				if (row == null) {
					continue;
				}
				row.copy_from(incoming, { "display-status" });
				snapshot.set(i, row);
			}
			var removed = this.get_n_items();
			this.rows = snapshot;
			this.sync_checks();
			this.items_changed(0, removed, this.get_n_items());
		}
```

#### `controller/store/Monitoring/Issues.vala` — `apply_check`: change one row

**Where:** Insert after `merge_rows()`. **Depends on:** `MonitorState.display_status` and the result notification.

#### Add

Copy the result into the matching object, remove it for OK, or insert it if a background poll removed it and the new result is a problem. The targeted `items_changed` refreshes the cells, sort and filter.

```vala
		/**
		 * Apply a completed check without refreshing the list.
		 *
		 * @param result saved check result returned by the server
		 */
		private void apply_check(Argus.Shared.SQT.MonitorState result)
		{
			this.check_revision++;
			var index = 0;
			while (index < this.rows.size && this.rows.get(index).check_id != result.check_id) {
				index++;
			}
			var status = (Argus.Shared.Monitoring.CheckStatus) result.current_state;
			if (status == Argus.Shared.Monitoring.CheckStatus.OK) {
				if (index < this.rows.size) {
					this.rows.remove_at(index);
					this.items_changed((uint) index, 1, 0);
				}
				return;
			}
			if (index == this.rows.size) {
				result.display_status = status;
				this.rows.add(result);
				this.items_changed((uint) index, 0, 1);
				return;
			}
			var row = this.rows.get(index);
			row.copy_from(result, { "display-status" });
			row.display_status = status;
			this.items_changed((uint) index, 1, 1);
		}
```

#### `controller/store/Monitoring/Issues.vala` — `check`, `sync_checks` and `finish_check`

**Where:** Insert after `apply_check()` inside `Issues`. **Depends on:** `MonitorCheck.check` below.

#### Add

Submit the selection once and clear rejected, failed, or timed-out rows without touching other checks.

```vala
		/**
		 * Ask the server to run the selected checks on their agents.
		 *
		 * @param ids check IDs captured from the grid selection
		 */
		public async void check(int[] ids)
		{
			this.checking = true;
			foreach (var id in ids) {
				this.pending.add(id);
			}
			this.sync_checks();
			if (this.deadline_id != 0) {
				GLib.Source.remove(this.deadline_id);
			}
			this.deadline_id = GLib.Timeout.add_seconds(120, () => {
				this.deadline_id = 0;
				this.check_failed("No result for %d checks".printf(this.pending.size));
				this.pending.clear();
				this.sync_checks();
				return GLib.Source.REMOVE;
			});

			var request = new OLLMrpc.Request() {
				method = "MonitorCheck.check"
			};
			request.args = OLLMrpc.args("ai", ids, ids.length);
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(request);
			} catch (GLib.Error e) {
				this.pending.clear();
				this.sync_checks();
				this.check_failed("Could not request checks: " + e.message);
				return;
			}
			var accepted = new Gee.HashSet<int>();
			if (response.retval.holds(typeof(GLib.Variant))) {
				var returned = response.retval.dup_variant();
				if (returned != null && returned.is_of_type(new GLib.VariantType("ai"))) {
					for (var i = 0; i < returned.n_children(); i++) {
						accepted.add(returned.get_child_value(i).get_int32());
					}
				}
			}
			var rejected = 0;
			foreach (var id in ids) {
				if (!accepted.contains(id)) {
					rejected++;
					this.pending.remove(id);
				}
			}
			this.sync_checks();
			if (rejected != 0) {
				this.check_failed("Could not send %d selected checks".printf(rejected));
			}
		}

		private void sync_checks()
		{
			foreach (var row in this.rows) {
				var status = (Argus.Shared.Monitoring.CheckStatus) row.current_state;
				if (this.pending.contains((int) row.check_id)) {
					status = Argus.Shared.Monitoring.CheckStatus.CHECKING;
				}
				if (row.display_status != status) {
					row.display_status = status;
				}
			}
			this.finish_check();
		}

		private void finish_check()
		{
			if (this.pending.size != 0 || !this.checking) {
				return;
			}
			if (this.deadline_id != 0) {
				GLib.Source.remove(this.deadline_id);
				this.deadline_id = 0;
			}
			this.checking = false;
		}
```

#### `docs/rpc-commands.md` — wire entries

**Where:** Insert each entry at the location below. **Depends on:** the proposed wire handlers.

#### Add

After `MonitorCheck.issues`, document the dispatch call. `ai` carries 32-bit check IDs. Completions reuse `MonitorCheck.report`.

```markdown
### `MonitorCheck.check`

- Socket: controller Unix socket or authenticated controller app TLS socket.
- Direction: controller to server. Arguments `ai`: the check IDs from `MonitorCheck.issues`.
- Reply `msg`: `ok`. `retval` `ai`: accepted check IDs, omitted if none were sent. A missing ID had no live agent connection.
```

#### Add

After `agent.monitor_refresh`, document dispatch to the owning agent.

```markdown
### `agent.monitor_check`

- Socket: the owning agent's app TLS socket. Direction: server to agent.
- Arguments `i`: one accepted check ID. Reply: none.
```

#### Add

Before `controller.stdin`, document completion on the initiating controller socket.

```markdown
### `controller.monitor_checked`

- Socket: the controller socket that submitted `MonitorCheck.check`. Direction: server to controller.
- Arguments `o`: the saved `Argus.MonitorState`, including its `check_id` and issue display fields. Reply: none.
- Sent after `MonitorCheck.report` stores a result for a check ID that was accepted by `MonitorCheck.check`.
```

#### `server/SQT/MonitorCheck.vala` — pending checks and RPC registration

**Where:** Insert the routing map after the `app` property. **Depends on:** none.

#### Add

Remember which controller socket asked for each check ID.

```vala
		private Gee.HashMap<int, OLLMrpc.Transport.Connection> pending {
			get; set; default = new Gee.HashMap<int, OLLMrpc.Transport.Connection>();
		}
```

#### Remove

```vala
				"report", "o",
				"issues", ""
```

#### Replace with

In `rpc_register()`, preserve the old calls and register `check`.

```vala
				"report", "o",
				"issues", "",
				"check", "ai"
```

#### `server/SQT/MonitorCheck.vala` — `check`: look up the agents and notify them

**Where:** Insert after `issues()`. Leave `issues()` unchanged. **Depends on:** the routing map.

#### Add

Load matching `monitor_check` rows in one query, then notify once per check.

```vala
		/**
		 * Ask connected agents to run the selected checks.
		 *
		 * @param request inbound RPC from a controller
		 * @param ids check IDs from the Active Issues selection
		 */
		public void check(OLLMrpc.Request request, int[] ids)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var reply = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (ids.length == 0) {
				request.reply(reply);
				return;
			}

			var parts = new string[ids.length];
			for (var i = 0; i < ids.length; i++) {
				parts[i] = ids[i].to_string();
			}
			var found = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.app.db).select(@"
				WHERE
					id IN ($(string.joinv(",", parts))) AND deleted_dt = 0
				", found);

			var accepted = new Gee.ArrayList<int>();
			foreach (var check in found) {
				var id = (int) check.id;
				var target = this.app.ssl_listen.by_id.get((int) check.agent_id);
				if (target == null || !target.running) {
					continue;
				}
				target.write(new OLLMrpc.Notification() {
					method = "agent.monitor_check",
					args = OLLMrpc.args("i", id)
				});
				if (!target.running) {
					continue;
				}
				this.pending.set(id, request.connection);
				accepted.add(id);
			}
			if (accepted.size != 0) {
				reply.retval = OLLMrpc.val("ai", accepted.to_array(), accepted.size);
			}
			request.reply(reply);
		}
```

#### `server/SQT/MonitorCheck.vala` — `report`: notify the waiting controller

**Where:** Keep the existing authentication, enabled-service lookup, and result update. After a stored result, complete any waiting check ID. **Depends on:** `checked()` below.

#### Add

After `var row = rows.get(0);`, fill the issue-list display fields when this check ID is waiting for a controller.

```vala
			if (this.pending.has_key((int) report.check_id)) {
				row.check_id = report.check_id;
				row.view_machine = agent.hostname != "" ? agent.hostname : agent.requester;
				if (row.view_machine == "") {
					row.view_machine = agent.id.to_string();
				}
				row.view_check_name = checks.get(0).check_name;
				row.view_service_description = services.get(0).service_description;
			}
```

#### Add

Inside `if (row.last_report_seq == report.last_report_seq)`, after `request.reply(reply);` and before `return;`, complete a waiting check for a retransmitted report.

```vala
				this.checked(row);
```

#### Remove

```vala
				"view-machine", "view-check-name", "view-service-description"
```

#### Replace with

In the `row.copy_from(report, ...)` exclusions, keep the display status out of the stored result.

```vala
				"view-machine", "view-check-name", "view-service-description", "display-status"
```

#### Add

Inside `if (row.id != 0)`, after `request.reply(reply);` and before `return;`, complete the waiting check after updating an existing row.

```vala
				this.checked(row);
```

#### Add

After `query.insert(row);` and its `request.reply(reply);`, complete the waiting check after inserting a new row.

```vala
			this.checked(row);
```

#### `server/SQT/MonitorCheck.vala` — `checked`: notify only the requesting controller

**Where:** Insert after `report()`. **Depends on:** the routing map. `report()` has already matched the reported check to the authenticated agent.

#### Add

Consume the route for this check ID and deliver the saved result.

```vala
		private void checked(Argus.Shared.SQT.MonitorState result)
		{
			OLLMrpc.Transport.Connection controller;
			if (!this.pending.unset((int) result.check_id, out controller)) {
				return;
			}
			if (!controller.running) {
				return;
			}
			controller.write(new OLLMrpc.Notification() {
				method = "controller.monitor_checked",
				args = OLLMrpc.args("o", result)
			});
		}
```

#### `agent/Application.vala` — `notification`: receive `agent.monitor_check`

**Where:** In the switch, immediately after the `agent.monitor_refresh` case and before `default`. **Depends on:** `Schedule.check()`.

#### Remove

```vala
		 * once a minute. ''agent.monitor_refresh'' queues one schedule
		 * pull. Any other method returns.
```

#### Replace with

In the `notification()` docblock, describe both monitoring notifications.

```vala
		 * once a minute. ''agent.monitor_refresh'' queues a schedule
		 * pull. ''agent.monitor_check'' queues one selected check.
```

#### Add

Read the server's check ID and queue that check on the main loop, as with schedule refresh.

```vala
				case "agent.monitor_check":
					GLib.Idle.add(() => {
						this.server.monitor.check(notification.args.get(0).get_int());
						return GLib.Source.REMOVE;
					});
					return;

```

#### `agent/Monitoring/Schedule.vala` — pending checks and `check`

**Where:** Replace the `pending_reports` property and add the requested set beside it. **Depends on:** the notification above.

#### Remove

```vala
		/**
		 * Latest unacknowledged result for each check ID.
		 */
		private Gee.HashMap<string, Argus.Shared.SQT.MonitorState> pending_reports {
			get; set; default = new Gee.HashMap<string, Argus.Shared.SQT.MonitorState>();
		}
```

#### Replace with

Key pending reports and requested checks by `int` check ID.

```vala
		/**
		 * Latest unsent result for each check ID.
		 */
		private Gee.HashMap<int, Argus.Shared.SQT.MonitorState> pending_reports {
			get; set; default = new Gee.HashMap<int, Argus.Shared.SQT.MonitorState>();
		}

		private Gee.HashSet<int> requested {
			get; set; default = new Gee.HashSet<int>();
		}
```

#### Add

After `pull()`, queue one enabled check and wake the runner.

```vala
		/**
		 * Queue one enabled check ahead of its scheduled time.
		 *
		 * @param id check ID for this machine from the server
		 */
		internal void check(int id)
		{
			foreach (var service in this.services) {
				if ((int) service.check_id != id) {
					continue;
				}
				this.requested.add(id);
				break;
			}
			if (!this.requested.contains(id)) {
				return;
			}
			if (this.wake_id != 0) {
				GLib.Source.remove(this.wake_id);
				this.wake_id = 0;
			}
			this.run.begin();
		}
```

#### `agent/Monitoring/Schedule.vala` — `pull` and `stop`: discard removed work

**Where:** Apply to the existing schedule update and stop paths. **Depends on:** the requested set above.

#### Add

In `pull()`, immediately before `this.services.remove_at(index);` inside the disabled-row branch, discard requests for the service being removed.

```vala
						this.requested.remove((int) this.services.get(index).check_id);
```

#### Add

In `pull()`, inside `if (service.check_id != row.check_id)`, before assigning `row.due_at`, discard requests for the replaced check ID.

```vala
					this.requested.remove((int) service.check_id);
```

#### Add

In `stop()`, after `this.pending_reports.clear();`, clear requested checks for the old registration.

```vala
			this.requested.clear();
```

#### `agent/Monitoring/Schedule.vala` — `run`: manual checks through the existing runner

**Where:** Apply in order inside `run()`. **Depends on:** `requested` and `queue_result()` below.

##### Part 1 — Priority and start time

#### Add

At the start of the `this.services.sort` callback, prefer requested checks over regular due times.

```vala
				var a_requested = this.requested.contains((int) a.check_id);
				var b_requested = this.requested.contains((int) b.check_id);
				if (a_requested != b_requested) {
					return a_requested ? -1 : 1;
				}
```

#### Remove

```vala
			if (service.due_at > GLib.get_monotonic_time()) {
```

#### Replace with

After selecting the first service, wait for the due time only for a regular check.

```vala
			if (!this.requested.contains((int) service.check_id) && service.due_at > GLib.get_monotonic_time()) {
```

#### Add

After the due-time branch, immediately before `this.running = true;`, take ownership of a manual request before yielding to the NRPE client. Requests arriving during this run stay queued.

```vala
			var requested = this.requested.remove((int) service.check_id);
```

##### Part 2 — Report even with unchanged severity

#### Remove

```vala
			if (state_changed || previous_hard_state != service.hard_state) {
				this.result_changed(service, (service.finished_at - started_at) / GLib.TimeSpan.MILLISECOND);
			}
```

#### Replace with

After setting `service.due_at`, keep ordinary unchanged results silent and send all manually requested results.

```vala
			if (state_changed || previous_hard_state != service.hard_state || requested) {
				this.queue_result(service, (service.finished_at - started_at) / GLib.TimeSpan.MILLISECOND);
			}
```

#### `agent/Monitoring/Schedule.vala` — `queue_result` and `send`: one attempt

**Where:** Apply in order to the existing `result_changed()` and `send()` methods. **Depends on:** numeric `pending_reports`.

##### Part 1 — Rename and key by check ID

#### Remove

```vala
		/**
		 * Queue the latest result and try to send it.
		 *
		 * @param service the service whose result changed
		 * @param elapsed_ms how long the check took in milliseconds
		 */
		private void result_changed(Argus.Shared.SQT.MonitorService service, int64 elapsed_ms)
		{
```

#### Replace with

```vala
		/**
		 * Queue a changed or manually requested result and try to send it.
		 *
		 * @param service the service whose check finished
		 * @param elapsed_ms how long the check took in milliseconds
		 */
		private void queue_result(Argus.Shared.SQT.MonitorService service, int64 elapsed_ms)
		{
```

#### Remove

```vala
			this.pending_reports.set(report.check_id.to_string(), report);
```

#### Replace with

```vala
			this.pending_reports.set((int) report.check_id, report);
```

##### Part 2 — Send each result once

#### Remove

```vala
		/**
		 * Send queued results, with at most three attempts per result.
		 */
		internal void send()
		{
			var opened = this.connection.client();
			if (opened == null) {
				return;
			}
			foreach (var key in this.pending_reports.keys.to_array()) {
				var report = this.pending_reports.get(key);
				var request = new OLLMrpc.Request() {
					method = "MonitorCheck.report",
					args = OLLMrpc.args("o", report)
				};
				var response = (OLLMrpc.Response?) null;
				report.send_attempts++;
				try {
					response = opened.call(request);
				} catch (GLib.Error e) {
					GLib.warning("Could not send a monitoring result: %s", e.message);
				}
				if (response != null && response.error != null) {
					GLib.warning("Monitoring result was not saved: %s", response.error.message);
				}
				var acknowledged = response != null && response.error == null && response.msg == "ok";
				if ((acknowledged || report.send_attempts == 3) &&
						this.pending_reports.get(key) == report) {
					this.pending_reports.unset(key);
					if (!acknowledged) {
						GLib.warning("Monitoring result for check %s was dropped after three attempts", key);
					}
				}
				if (response == null) {
					return;
				}
			}
		}
```

#### Replace with

Dequeue the result before the RPC. If disconnected, leave unsent results queued. A manual request uses the same `MonitorCheck.report` call; the server completes any waiting controller from the check ID.

```vala
		/**
		 * Attempt each queued result once when connected.
		 */
		internal void send()
		{
			var opened = this.connection.client();
			if (opened == null) {
				return;
			}
			foreach (var key in this.pending_reports.keys.to_array()) {
				var report = this.pending_reports.get(key);
				var log_id = (int) report.check_id;
				this.pending_reports.unset(key);
				var request = new OLLMrpc.Request() {
					method = "MonitorCheck.report",
					args = OLLMrpc.args("o", report)
				};
				try {
					var response = opened.call(request);
					if (response.error != null) {
						GLib.warning("Monitoring result for check %d was rejected: %s",
							log_id, response.error.message);
					} else if (response.msg != "ok") {
						GLib.warning("Unexpected monitoring reply for check %d: %s",
							log_id, response.msg);
					}
				} catch (GLib.Error e) {
					GLib.warning("Could not send monitoring result for check %d: %s", log_id, e.message);
					return;
				}
			}
		}
```

#### `server/tests/monitoring-issues.vala` — capture notifications and test routing

**Where:** In `MonitoringIssuesTestConnection`, add the notification list before the constructor and update its `write` override. **Depends on:** the proposed wire handlers.

#### Add

Keep notifications separate from the most recent RPC response.

```vala
		public Gee.ArrayList<OLLMrpc.Notification> notifications { get; private set;
			default = new Gee.ArrayList<OLLMrpc.Notification>();
		}
```

#### Add

In the `write()` override, immediately before assigning `this.response`, record notifications from the handler.

```vala
			if (message is OLLMrpc.Notification) {
				this.notifications.add((OLLMrpc.Notification) message);
				return;
			}
```

#### Add

After the existing issue-list loop in `main()` and before `catch`, exercise the new calls.

```vala
			check_rpc(app, agent, controller, check);
```

#### Add

After `main()`, inside the namespace, add the dispatch and wire tests.

```vala
	private void check_rpc(
		Application app,
		MonitoringIssuesTestConnection first,
		MonitoringIssuesTestConnection controller,
		Argus.Shared.SQT.MonitorCheck check
	) throws GLib.Error {
		first.running = true;
		controller.running = true;
		first.user = first.get_data<Argus.Shared.Agent>("argus-user");
		app.ssl_listen.by_id.set((int) check.agent_id, first);
		var ids = new int[] { (int) check.id, 0, 0 };
		var peers = new Gee.ArrayList<MonitoringIssuesTestConnection>();
		for (var i = 1; i < ids.length; i++) {
			var machine = new Argus.Shared.Agent() {
				fingerprint = "monitor-agent-" + i.to_string(), status = 1
			};
			Argus.Shared.Agent.query(app.db).insert(machine);
			var sibling = new Argus.Shared.SQT.MonitorCheck() {
				agent_id = machine.id, check_name = check.check_name
			};
			Argus.Shared.SQT.MonitorCheck.query(app.db).insert(sibling);
			ids[i] = (int) sibling.id;
			var peer = new MonitoringIssuesTestConnection(app);
			peer.cert_fingerprint = machine.fingerprint;
			peer.user = machine;
			peer.set_data("argus-user", machine);
			peers.add(peer);
			if (i == 1) {
				peer.running = true;
				app.ssl_listen.by_id.set((int) machine.id, peer);
			}
			var initial = new OLLMrpc.Request() {
				id = 100, connection = peer, method = "MonitorCheck.report",
				args = OLLMrpc.args("o", new Argus.Shared.SQT.MonitorState() {
					check_id = sibling.id,
					current_state = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN,
					hard_state = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN,
					last_report_seq = 100, observed_ts = 100
				})
			};
			assert(initial.dispatch());
			assert(peer.response.error == null);
		}

		var request = (OLLMrpc.Request) round_trip(new OLLMrpc.Request() {
			id = 101, method = "MonitorCheck.check",
			args = OLLMrpc.args("ai", ids, ids.length)
		});
		assert(request.args.get(0).dup_variant().n_children() == 3);
		request.connection = first;
		assert(request.dispatch());
		assert(first.response.error != null);
		assert(first.notifications.size == 0);

		request.connection = controller;
		assert(request.dispatch());
		var reply = (OLLMrpc.Response) round_trip(controller.response);
		assert(reply.error == null);
		var returned = reply.retval.dup_variant();
		assert(returned.is_of_type(new GLib.VariantType("ai")) && returned.n_children() == 2);
		var accepted = new Gee.HashSet<int>();
		for (var i = 0; i < returned.n_children(); i++) {
			accepted.add(returned.get_child_value(i).get_int32());
		}
		assert(accepted.contains(ids[0]) && accepted.contains(ids[1]));
		for (var i = 0; i < 2; i++) {
			var target = i == 0 ? first : peers.get(0);
			assert(target.notifications.size == 1);
			var notification = (OLLMrpc.Notification) round_trip(target.notifications.get(0));
			assert(notification.method == "agent.monitor_check" && notification.args.size == 1);
			assert(notification.args.get(0).get_int() == ids[i]);
		}
		assert(peers.get(1).notifications.size == 0);

		var state = new Argus.Shared.SQT.MonitorState() {
			check_id = check.id,
			current_state = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN,
			hard_state = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN,
			last_report_seq = 200, observed_ts = 200
		};
		var routine = new OLLMrpc.Request() {
			id = 102, connection = first, method = "MonitorCheck.report",
			args = OLLMrpc.args("o", state)
		};
		state.current_state = (int) Argus.Shared.Monitoring.CheckStatus.CHECKING;
		assert(routine.dispatch());
		assert(first.response.error != null);
		state.current_state = (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN;
		assert(routine.dispatch());
		assert(first.response.error == null);
		assert(controller.notifications.size == 1);
		var completion = (OLLMrpc.Notification) round_trip(controller.notifications.get(0));
		assert(completion.method == "controller.monitor_checked" && completion.args.size == 1);
		var updated = (Argus.Shared.SQT.MonitorState) completion.args.get(0).get_object();
		assert(updated.check_id == check.id && updated.current_state == state.current_state);

		state.last_report_seq = 201;
		state.plugin_output = "Updated check output";
		state.display_status = Argus.Shared.Monitoring.CheckStatus.CHECKING;
		var result = (OLLMrpc.Request) round_trip(new OLLMrpc.Request() {
			id = 103, method = "MonitorCheck.report",
			args = OLLMrpc.args("o", state)
		});
		var reported = (Argus.Shared.SQT.MonitorState) result.args.get(0).get_object();
		assert(reported.display_status == Argus.Shared.Monitoring.CheckStatus.UNCHECKED);
		result.connection = peers.get(0);
		assert(result.dispatch());
		assert(controller.notifications.size == 1);
		result.connection = first;
		assert(result.dispatch());
		assert(first.response.error == null);
		assert(controller.notifications.size == 1);
		assert(updated.plugin_output != "Updated check output");
		assert(result.dispatch());
		assert(first.response.error == null);
		assert(controller.notifications.size == 1);

		app.ssl_listen.by_id.set((int) check.agent_id, first);
		var again = new OLLMrpc.Request() {
			id = 104, connection = controller, method = "MonitorCheck.check",
			args = OLLMrpc.args("ai", new int[] { (int) check.id }, 1)
		};
		assert(again.dispatch());
		assert(controller.response.error == null);
		state.last_report_seq = 202;
		state.plugin_output = "Updated check output";
		var waiting = new OLLMrpc.Request() {
			id = 105, connection = first, method = "MonitorCheck.report",
			args = OLLMrpc.args("o", state)
		};
		assert(waiting.dispatch());
		assert(first.response.error == null);
		assert(controller.notifications.size == 2);
		var refreshed = (Argus.Shared.SQT.MonitorState)
			controller.notifications.get(1).args.get(0).get_object();
		assert(refreshed.check_id == check.id && refreshed.plugin_output == "Updated check output");
		assert(refreshed.view_check_name == check.check_name && refreshed.view_machine == "office");
		assert(refreshed.issue_since_ts == 108);

		var unknown_ids = new int[] { ids[0] + 1000000 };
		var inactive = new OLLMrpc.Request() {
			id = 106, connection = controller, method = "MonitorCheck.check",
			args = OLLMrpc.args("ai", unknown_ids, unknown_ids.length)
		};
		assert(inactive.dispatch());
		assert(controller.response.error == null);
		assert(controller.response.retval.type() == GLib.Type.INVALID);

		again = new OLLMrpc.Request() {
			id = 107, connection = controller, method = "MonitorCheck.check",
			args = OLLMrpc.args("ai", new int[] { ids[1] }, 1)
		};
		assert(again.dispatch());
		state.check_id = ids[1];
		state.current_state = (int) Argus.Shared.Monitoring.CheckStatus.OK;
		state.hard_state = state.current_state;
		state.last_report_seq = 203;
		var recovery = new OLLMrpc.Request() {
			id = 108, connection = peers.get(0), method = "MonitorCheck.report",
			args = OLLMrpc.args("o", state)
		};
		assert(recovery.dispatch());
		assert(peers.get(0).response.error == null);
		assert(controller.notifications.size == 3);
		var recovered = (Argus.Shared.SQT.MonitorState)
			controller.notifications.get(2).args.get(0).get_object();
		assert(recovered.check_id == state.check_id && recovered.current_state == state.current_state);
		var remaining = new OLLMrpc.Request() {
			id = 109, connection = controller, method = "MonitorCheck.issues"
		};
		assert(remaining.dispatch());
		var rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) controller.response.retval.get_object();
		assert(rows.size == 1 && rows.get(0).check_id == ids[2]);
	}

	private OLLMrpc.Bin.Serializable round_trip(OLLMrpc.Bin.Serializable message) throws GLib.Error
	{
		var memory = new GLib.MemoryOutputStream.resizable();
		new OLLMrpc.Bin.Stream(null, new GLib.DataOutputStream(memory)).write(message);
		memory.close();
		var reader = new OLLMrpc.Bin.Stream(new GLib.DataInputStream(
			new GLib.MemoryInputStream.from_bytes(memory.steal_as_bytes())), null, true);
		return reader.parse();
	}
```

#### Verification

- Run `monitoring-issues-rpc` for integer wire dispatch, recovery, and notification routing by check ID.
- Exercise the agent scheduler with a check already running when an on-demand request arrives. Confirm that run does not satisfy the new request.
- Fail one `MonitorCheck.report` send and confirm it is not sent again on reconnect. A result queued while disconnected should still get its first send on reconnect.
- Verify that each result changes only the matching grid row and sends no `MonitorCheck.issues` call.
- Test that sorting and polling preserve selected rows that remain visible. Confirm that recovery or a severity/search filter can remove the last selected row and hide Update.
- Confirm an in-flight periodic poll cannot overwrite a result that arrived while it was waiting.
- Test mixed success and failure, and clicking **Update** again after timeout.
- Build and test from the existing build directory. Follow the Windows release rule if the approved implementation changes the shared Windows agent. No installer is built as part of this proposal.

### LLM

- ℹ️ The existing 30-second list refresh alone cannot prove the requested check ran. Routine unchanged results are not sent, and a scheduled run can finish while a manual request waits.
- ℹ️ A GTK 4.18 probe with `FilterListModel` → `SortListModel` → `MultiSelection` retained selection through same-object updates and reordering, and dropped selection for removed and filtered-out rows.
- 🚫 Do not invent batch tokens or a separate `report_check` RPC. Match waiting controllers by check ID on `MonitorCheck.report`.
- 🚫 Do not use `int64` maps or `ax` on the check path. Cast stored `check_id` values to `int` at the boundary.
- 🚫 Do not broadcast completion or serialize the transient `MonitorState.display_status` property.
- ℹ️ Phase 4.7 supersedes the Phase 4.5 result-delivery retry policy. Configured NRPE confirmation attempts and the existing Active Issues poll interval are unchanged.
- ℹ️ 2026-12-09: the feature is in the tree. The toast that said the checks were not sent was a later Vala `int[]` yield bug, and that one is closed. The two-second spinner hold is closed too. This report stays applied until Update is tried again on the grid.
