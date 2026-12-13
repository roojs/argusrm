# Active Issues Resolve lists offered scripts and opens Tasks
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Hide Resolve on the monitor's lower horizontal bar when there are no resolutions.
- 🔷 When resolutions are available, list them in a pull-down.
- 🔷 Clicking a resolution runs it and opens Tasks on that run.
- 🔷 Follow the existing pattern for buttons that trigger a task.
- 🔷 Keep this in the bug report for now. Make `show_issue()` asynchronous and fill the Resolve menu there.
- 🔷 Keep the async lookup linear instead of wrapping it in a `while` loop.
- 🔷 Use the existing sidebar list directly. Do not add a wrapper method just to select a row.
- 🔷 Initialize resolution targets to an empty list to simplify validation.

### Success scenario

- Resolve is hidden unless exactly one issue is selected and it has offered scripts.
- Machine-specific offers replace global offers. A machine with no live offered scripts uses the global offers for the check.
- Switching issues while the menu loads never shows or runs options from the old issue.
- Saving changed offers in Edit Monitor refreshes the selected issue's menu.
- Selecting an entry submits that exact script on the issue's machine, even when two scripts share the same platform, app, and action.
- After successful submission, Tasks selects the returned target and opens its output, even if a previous Tasks filter would hide the row.
- A failed load is reported without falling back to global choices. A failed submission stays on the issue and reports the error.

### Current behavior

- What you said
  - Resolve should show only when there are choices, and selecting a choice should use the existing task-launch pattern.
  - Revise the report's code proposal before editing product code.
- Outcome
  - Before the fix, Resolve was a plain button with no action.
  - The first build stopped in `Restart.systemctl()` on a missing return. After that fix, Vala reported that the target list could be unassigned in `run_resolution()`.

### Codebase observed behavior

- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) creates the placeholder beside Edit in the lower detail bar. Both selection signals update the details.
- [`server/SQT/Script.vala`](../../server/SQT/Script.vala) `resolutions` returns live scripts with an Offer flag for either the machine or the global scope. It does not choose between scopes.
- [`controller/store/Monitoring/EditResolutions.vala`](../../controller/store/Monitoring/EditResolutions.vala) treats a machine with no selected live script rows as using global offers.
- [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala) `run_script` searches by platform, app, and action and takes the first match. That is suitable for the Upgrade button, but does not preserve the identity of a chosen menu entry.
- [`server/SQT/Task.vala`](../../server/SQT/Task.vala) `submit` accepts the exact `script_id`, checks permission on the target agent, and returns the created target. `finish` also supports rechecking the monitor via the existing `post_exec_check` field.
- [`controller/dialog/Upgrade.vala`](../../controller/dialog/Upgrade.vala) uses the `TaskTarget.submitted` signal to select Tasks and assign `focus_id` from the returned target ID.
- [`controller/TabList.vala`](../../controller/TabList.vala) builds the Tasks sidebar row and routes its selection to the window. The controller can already access the internal `places` list.
- [`controller/tab/Tasks.vala`](../../controller/tab/Tasks.vala) looks up `focus_id` in the filtered grid. An existing search, state, or date filter can prevent selection even when the target is present in the store.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Use one async `show_issue()` to update the selected issue's details immediately and populate Resolve after the lookup.
- Load machine offers with `yield offers()`. If that succeeds but returns nothing, explicitly `yield offers()` for the global scope. An epoch invalidates stale responses and actions.
- Register `resolve.run` once on the Resolve button. Each menu entry names that same action and carries its own target data. The menu builder does not connect activation handlers.
- Use a single async `TaskTarget.submit()` for the RPC and its existing completion signals. Resolve awaits its own result.
- Select the Tasks place directly through `TabList.places` and pass the returned target ID to the existing Tasks `focus_id`. Resolve does not look up or select grid rows.

#### Why these methods are needed

- `TaskTarget.submit()` replaces two copies of the submit RPC and gives Resolve a way to send the exact script ID. The same method emits the existing signals and returns the new targets. There is no separate completion method.
- `Issues.show_issue()` is the common entry point for selection changes, model changes, and saves. It updates Output and loads the menu in one coroutine. It does not delegate menu construction.
- `Issues.offers()` shares one RPC and its reply decoding between the two explicit lookups. Inlining it would duplicate filtering and error handling for the global fallback.
- `Issues.run_resolution()` is the action's async entry point. It owns the await and navigation for that click so the action binding does not need a nested completion callback or a store-wide signal listener.

#### `controller/store/TaskTarget.vala` — `run_script()` and `run_command()`

- Why: Let Resolve await its own submission result without changing how existing buttons receive `submitted` or `failed`.
- Where: Replace the final RPC block in both helpers and add the shared async submit path after `run_command()`.
- Depends on: No server or RPC changes.

##### Remove

```vala
				this.app.rpc.call.begin(new OLLMrpc.Request() {
					method = "Task.submit",
					args = OLLMrpc.args("oaib", task, ids, ids.length, false)
				}, (submit_obj, submit_res) => {
					OLLMrpc.Response submit_reply;
					try {
						submit_reply = this.app.rpc.call.end(submit_res);
					} catch (GLib.Error e) {
						this.failed("Could not queue task", e.message);
						return;
					}
					if (submit_reply.error != null) {
						this.failed("Could not queue task", submit_reply.error.message);
						return;
					}
					if (submit_reply.retval.type() == GLib.Type.INVALID ||
						!submit_reply.retval.type().is_a(typeof(Gee.ArrayList))) {
						this.submitted(agent_ids.size, 0);
						return;
					}
					var targets = (Gee.ArrayList<Argus.Shared.SQT.TaskTarget>)
						submit_reply.retval.get_object();
					if (targets.size != 1) {
						this.submitted(targets.size, 0);
						return;
					}
					this.submitted(1, targets.get(0).id);
				});
```

##### Replace with

Start `submit()` after `run_script()` builds the task. The action still receives the store's existing signals.

```vala
				this.submit.begin(task, ids);
```

##### Remove

```vala
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Task.submit",
				args = OLLMrpc.args("oaib", task, ids, ids.length, false)
			}, (submit_obj, submit_res) => {
				OLLMrpc.Response submit_reply;
				try {
					submit_reply = this.app.rpc.call.end(submit_res);
				} catch (GLib.Error e) {
					this.failed("Could not queue task", e.message);
					return;
				}
				if (submit_reply.error != null) {
					this.failed("Could not queue task", submit_reply.error.message);
					return;
				}
				if (submit_reply.retval.type() == GLib.Type.INVALID ||
					!submit_reply.retval.type().is_a(typeof(Gee.ArrayList))) {
					this.submitted(agent_ids.size, 0);
					return;
				}
				var targets = (Gee.ArrayList<Argus.Shared.SQT.TaskTarget>)
					submit_reply.retval.get_object();
				if (targets.size != 1) {
					this.submitted(targets.size, 0);
					return;
				}
				this.submitted(1, targets.get(0).id);
			});
```

##### Replace with

Start the same operation after `run_command()` builds the task.

```vala
			this.submit.begin(task, ids);
```

##### Add — after `run_command()`

Move the existing RPC and signals into a single method. A caller awaiting it gets the same outcome directly without connecting signals.

```vala
		/**
		 * Queue a prepared task without watching its output.
		 *
		 * Existing button callers observe ''submitted'' and ''failed''.
		 * A caller awaiting the request can use the result directly.
		 *
		 * @param task task to queue
		 * @param ids nonempty array of target agent IDs
		 * @return created targets, or an empty list if none were returned
		 * @throws GLib.Error if the request fails
		 */
		public async Gee.ArrayList<Argus.Shared.SQT.TaskTarget> submit(
			Argus.Shared.SQT.Task task,
			int[] ids
		) throws GLib.Error {
			var count = ids.length;
			var request = new OLLMrpc.Request();
			request.method = "Task.submit";
			request.args = OLLMrpc.args("oaib", task, ids, count, false);
			OLLMrpc.Response reply;
			try {
				reply = yield this.app.rpc.call(request);
				if (reply.error != null) {
					throw new GLib.IOError.FAILED(reply.error.message);
				}
			} catch (GLib.Error e) {
				this.failed("Could not queue task", e.message);
				throw e;
			}
			if (reply.retval.type() == GLib.Type.INVALID ||
				!reply.retval.type().is_a(typeof(Gee.ArrayList))) {
				this.submitted(count, 0);
				return new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			}
			var targets = (Gee.ArrayList<Argus.Shared.SQT.TaskTarget>) reply.retval.get_object();
			var target_id = targets.size == 1 ? targets.get(0).id : 0;
			this.submitted(targets.size, target_id);
			return targets;
		}
```

#### `controller/TabList.vala` — select the existing Tasks place

- Why: Selecting a row in `places` already emits `chosen` to switch pages. Keep the Tasks row available so Resolve does not need to look it up.
- Where: Remember the Tasks row when constructing the sidebar.
- Depends on: No window changes. Both controllers use `TabList`.

##### Add — after the `places` field

Keep a reference to the Tasks sidebar row.

```vala
		internal Gtk.ListBoxRow tasks_row { get; private set; }
```

##### Add — after `list.append(row)` inside the `TabList()` loop over `keys`

Remember the existing row by key, not by position.

```vala
				if (row.name == "tasks") {
					this.tasks_row = row;
				}
```

#### `controller/tab/Monitoring/Issues.vala` — lower bar and async menu

- Why: Keep RPC loading out of signal handlers and bind each choice to the issue and script used to build the menu.
- Where: Replace the placeholder, wire the detail signals, and add the async methods after the constructor.
- Depends on: `TaskTarget.submit()` and the Tasks row in `TabList`.

##### Add — after the `dialog` field

Keep the menu widget and revision on the page alongside the task store.

```vala
		private Argus.Controller.Window window;
		private Argus.Controller.Store.TaskTarget tasks;
		private Gtk.MenuButton resolve;
		private uint resolve_epoch = 0;
```

##### Add — after the `this.store` assignment in `Issues()`

Initialize the dependencies for queuing resolutions.

```vala
			this.window = window;
			this.tasks = new Argus.Controller.Store.TaskTarget(window.app);
```

##### Remove

```vala
			// Placeholder. Resolve is not wired yet.
			tab_row.append(new Gtk.Button.with_label("Resolve") {
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			});
```

##### Replace with

Keep the control beside Edit on the lower bar and register the shared action once.

```vala
			this.resolve = new Gtk.MenuButton() {
				label = "Resolve",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER,
				visible = false
			};
			// Action target: menu epoch, script ID, agent ID, check, title.
			var run = new GLib.SimpleAction("run", new GLib.VariantType("(uxiss)"));
			run.activate.connect((target) => {
				this.run_resolution.begin(target);
			});
			var actions = new GLib.SimpleActionGroup();
			actions.add_action(run);
			this.resolve.insert_action_group("resolve", actions);
			tab_row.append(this.resolve);
```

##### Remove

```vala
			selection.selection_changed.connect((position, n_items) => {
				var picked = selection.get_selection();
				if (picked.get_size() != 1) {
					output.store.clear();
					details.visible = false;
					return;
				}
				if (!details.visible) {
					details.visible = true;
					paned.position = paned.get_height() / 2;
				}
				output.store.show((Argus.Shared.SQT.MonitorState) selection.get_item(picked.get_nth(0)));
			});
			selection.items_changed.connect((position, removed, added) => {
				var picked = selection.get_selection();
				if (picked.get_size() != 1) {
					output.store.clear();
					details.visible = false;
					return;
				}
				if (!details.visible) {
					details.visible = true;
					paned.position = paned.get_height() / 2;
				}
				output.store.show((Argus.Shared.SQT.MonitorState) selection.get_item(picked.get_nth(0)));
			});
```

##### Replace with

Wire detail updates beside the existing lower pane. Keep the existing `dialog.saved` connection that reloads the issues store.

```vala
			selection.selection_changed.connect(() => {
				this.show_issue.begin(selection, output, paned, details);
			});
			selection.items_changed.connect(() => {
				this.show_issue.begin(selection, output, paned, details);
			});
			this.dialog.saved.connect(() => {
				this.show_issue.begin(selection, output, paned, details);
			});
```

##### Add — after the `Issues()` constructor

Update Output before the first `yield` in `show_issue()`. Reuse `offers()` for the machine and global lookups.

```vala
		/**
		 * Show the issue details and populate its Resolve menu.
		 *
		 * Machine offers take precedence over global offers. A newer
		 * selection or edit invalidates this lookup and its actions.
		 *
		 * @param selection active issues selection
		 * @param output current check output page
		 * @param paned split between the grid and details
		 * @param details lower details pane
		 */
		private async void show_issue(
			Gtk.MultiSelection selection,
			Output output,
			Gtk.Paned paned,
			Gtk.Box details
		) {
			var epoch = ++this.resolve_epoch;
			this.resolve.visible = false;
			this.resolve.set_menu_model(null);
			var picked = selection.get_selection();
			if (picked.get_size() != 1) {
				output.store.clear();
				details.visible = false;
				return;
			}
			if (!details.visible) {
				details.visible = true;
				paned.position = paned.get_height() / 2;
			}
			var issue = (Argus.Shared.SQT.MonitorState) selection.get_item(picked.get_nth(0));
			output.store.show(issue);

			// Snapshot values because refreshes can update the issue in place.
			var check_name = issue.view_check_name;
			var check_id = (int) issue.check_id;
			var agent_id = (int) issue.agent_id;
			Gee.ArrayList<Argus.Shared.SQT.Script> scripts;
			try {
				scripts = yield this.offers(check_name, check_id);
				if (epoch == this.resolve_epoch && scripts.size == 0 && check_id > 0) {
					scripts = yield this.offers(check_name, 0);
				}
			} catch (GLib.Error e) {
				if (epoch == this.resolve_epoch) {
					this.toasts.add_toast(new Adw.Toast(@"Could not load resolutions: $(e.message)"));
				}
				return;
			}
			if (epoch != this.resolve_epoch || scripts.size == 0) {
				return;
			}

			var menu = new GLib.Menu();
			foreach (var script in scripts) {
				var item = new GLib.MenuItem(script.view_file, null);
				item.set_action_and_target_value("resolve.run",
					new GLib.Variant("(uxiss)", epoch, script.id, agent_id, check_name, script.view_file));
				menu.append_item(item);
			}
			this.resolve.menu_model = menu;
			this.resolve.visible = true;
		}

		/**
		 * Load the offered scripts for one resolution scope.
		 *
		 * @param check_name check name used for the global scope
		 * @param check_id machine check ID, or zero for global offers
		 * @return scripts marked as offered in that scope
		 * @throws GLib.Error if the lookup fails
		 */
		private async Gee.ArrayList<Argus.Shared.SQT.Script> offers(string check_name, int check_id)
			throws GLib.Error
		{
			var request = new OLLMrpc.Request();
			request.method = "Script.resolutions";
			request.args = OLLMrpc.args("si", check_name, check_id);
			var response = yield this.window.app.rpc.call(request);
			if (response.error != null) {
				throw new GLib.IOError.FAILED(response.error.message);
			}
			var offered = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			if (response.retval.type() == GLib.Type.INVALID) {
				return offered;
			}
			var scripts = (Gee.ArrayList<Argus.Shared.SQT.Script>) response.retval.get_object();
			foreach (var script in scripts) {
				if (script.resolution_is_selected) {
					offered.add(script);
				}
			}
			return offered;
		}

		/**
		 * Queue the chosen resolution and open its run in Tasks.
		 *
		 * @param target the ''resolve.run'' action target tuple
		 */
		private async void run_resolution(GLib.Variant target)
		{
			uint epoch;
			int64 script_id;
			int agent_id;
			string check_name, title;
			target.get("(uxiss)", out epoch, out script_id, out agent_id, out check_name, out title);
			if (epoch != this.resolve_epoch || !this.resolve.sensitive) {
				return;
			}

			var task = new Argus.Shared.SQT.Task();
			task.name = title;
			task.is_script = true;
			task.script_id = script_id;
			task.post_exec_check = check_name;
			this.resolve.sensitive = false;
			var targets = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			try {
				targets = yield this.tasks.submit(task, { agent_id });
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast(@"Could not queue resolution: $(e.message)"));
				return;
			} finally {
				this.resolve.sensitive = true;
			}
			if (targets.size != 1 || targets.get(0).id < 1) {
				this.toasts.add_toast(new Adw.Toast("The server did not return a resolution target."));
				return;
			}
			this.window.tabs.places.select_row(this.window.tabs.tasks_row);
			this.window.tasks_page.focus_id = targets.get(0).id;
		}
```

#### `controller/tab/Tasks.vala` — existing `pick_focus` callback

- Why: A target can exist in the store while search, date, or state hides it from the grid.
- Where: After the `focus_hold` guard and before `var total = selection.get_n_items()`.
- Depends on: The existing focus ID and the existing search, date, and state controls.

##### Add — reveal a filtered-out focus target

Reset the controls only when the target has loaded but does not pass the active filter. Wait one tick for the grid to pick up the change.

```vala
				foreach (var target in this.store.items) {
					if (target.id != this.focus_id) {
						continue;
					}
					if (this.filter.match(target)) {
						break;
					}
					search.text = "";
					this.filter.search = "";
					state_drop.selected = 1;
					this.filter.date_from = 0;
					this.filter.date_to = 0;
					date_button.label = "Date: Any";
					return true;
				}
```

### LLM

- ℹ️ Manual Resolve is separate from the automatic task recorded by `monitor_state.task_id` in `2026-12-12-FEATURE-automatic-resolution.md`.
- ℹ️ Both RPCs already exist. `Task.submit` validates permissions and schedules now when the caller leaves `scheduled` unset.
- 🚫 Do not search again by platform, app, and action when the menu already holds a script ID.
- ✔️ Applied the approved controller changes. The IDE reported no linter errors in the changed files.
- ✔️ Fixed both Vala build errors. `run_resolution()` starts with an empty list, and `TaskTarget.submit()` returns an empty list if the reply has no target list. RPC errors still throw.
- ✔️ `ninja -C build all docs/valadoc` linked all native Linux binaries and generated the API docs.
- ⏳ The menu and task flow runtime checks are not recorded in this log: no offers, machine overrides, global fallback, rapid selection changes, duplicate script metadata, a rejected submit, and focus with a conflicting Tasks filter.
- ✅ 2026-12-13: User confirmed the Resolve menu work is complete. Report closed and moved to `docs/bugs/done/`.
