# Show an agent's monitor results on its detail page
**Status:** ✔️

### User decisions required

- None.

### User reported

- 🔷 Add a Monitors tab on the asset machine page.
- 🔷 Show the results the way Active Issues does.
- 🔷 A green circle means the check is okay.
- 🔷 Leave out the machine column.
- 🔷 Put the edit button in the second to last column.
- 🔷 The last column is a tick box, so a check can be enabled or disabled quickly.
- 🔷 The page bar has a search, Enable All, and Disable All, so the machine's checks can be turned off quickly.
- 🔷 Editing a check waits for the next step.
- 🔷 This step is the tab, and it should follow the standard tab layout.
- 🔷 Call it an agent. Do not switch that to a machine or an asset.
- 🔷 Do not run a select for every check. Fetch the rows once and look them up in a hash.
- 🔷 Put the list call in `load`. Do not split it into another method.
- 🔷 After a save, do not remove the rows and load them again. Update the ticks on the rows already showing.
- 🔷 Do not rebuild a row to move its tick. Set the property the column is bound to.

### Success scenario

- The selected agent's detail shows a **Monitors** tab, after Storage.
- The tab is an icon and the label **Monitors**, with the same spinner the other detail tabs use while a later load is in flight.
- The page bar is the same filter bar as those tabs.
  - Search is on the left and grows to fill the bar.
  - **Enable All** and **Disable All** sit on the right.
  - Android collapses search to the search icon, the same way those tabs do.
- The grid fills the rest of the page.
- There is no Output pane, no History pane, and no Update button.
- Nothing for this tab is placed in the window header.
- The columns, left to right, are Check, Status, Duration, Last Report, Status Output, Edit, Enabled.
- Last Report starts hidden, as it does on Active Issues. The column menu can show it.
- There is no Machine column.
- Status is the Active Issues circle.
  - OK is the green circle.
  - Warning and Unknown use the warning circle.
  - Critical uses the critical circle.
  - A check that has never reported has no circle.
- The grid lists every current check on that agent.
  - An OK check stays in the list.
  - A disabled check stays in the list.
  - A check with no saved global defaults stays in the list.
- Search keeps a row whose check name, description, or reported output contains the text.
- Rows hidden by search are still included in Enable All and Disable All.
- Enabled is ticked only when the global Monitors default is on and this agent has no saved disable.
- Unticking writes a disable for that check on this agent.
- Ticking again removes that disable, so the check follows the global default.
- Ticking a check whose global default is off does not save. The box returns to unticked, and a toast says to enable it in Monitors.
- Enable All removes every saved disable on this agent. A check whose global default is off stays unticked.
- Disable All writes a disable for every check on this agent that does not already have one.
- Either button leaves the global defaults, intervals, and description unchanged.
- A successful change tells that agent to refresh its schedule.
- That save does not clear the grid and does not replace the list. It sets `view_enabled` and `view_forced_off` on the rows it is changing. The tick column is bound to `view_enabled`, so the box follows that property.
- A failed save sets those two properties back to the values they had. The box follows again.
- A tick the global default cannot honor does not save. Notifying `view-enabled` pushes the current value back to the box.
- The edit icon is shown. A click, double-click, or keyboard activation does not open a dialog and does not save.

### Current behavior

- An agent's detail tabs are General, Users, one package list, Interfaces, and Storage.
- There is no per-agent monitor list.
- Active Issues lists non-OK results for every agent, including the agent name.
- An OK result is not on that list.
- A disabled check is not on that list.
- Turning one agent's check off is done from Monitoring → Monitors → Edit, on that dialog's Assets page.

### Codebase observed behavior

- [`controller/tab/Asset/Machine/Detail.vala`](../../controller/tab/Asset/Machine/Detail.vala) builds the detail toggle group in `show_machine`. Storage is the last toggle. Each page loads when its toggle is selected.
- [`controller/tab/Asset/Machine/Storage.vala`](../../controller/tab/Asset/Machine/Storage.vala) is the page shape: a `machines-filter` bar, search on the left, the grid overlay underneath, and an Android search icon.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `column_grid` shows the empty-grid spinner while `busy` is true and the model is empty, and sets `refreshing` while `busy` is true and rows are already shown.
- [`controller/resources/columns/monitor_issues.csv`](../../controller/resources/columns/monitor_issues.csv) is Check, Machine, Status, Duration, Last Report, Status Output. Status format is `monitor-status`. Last Report is hidden. Machine is `view-machine`.
- [`shared/Monitoring/CheckStatus.vala`](../../shared/Monitoring/CheckStatus.vala) `css_class` returns `status-ok` for OK, `status-warn` for Warning and Unknown, `status-bad` for Critical, and an empty string for unchecked. The empty string hides the circle.
- [`controller/resources/style.css`](../../controller/resources/style.css) paints `status-ok` green (`#2ec27e`).
- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) `issues` returns only enabled checks whose `current_state` is greater than OK. `rpc_register` lists `sync`, `schedule`, `report`, `issues`, and `check`.
- [`server/SQT/MonitorService.vala`](../../server/SQT/MonitorService.vala) `save` writes the global row from the object it was given.
  - It loads the matching checks in one query and hashes them by id.
  - It loads the override rows in one query and hashes those by check id.
  - The loop uses the hashes. It does not select again.
  - An override value of `-1` stores a disable. `0` deletes that override. `1` is rejected on an override row.
  - After a real change it sends `agent.monitor_refresh` to the affected agents.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) puts search, **Enable All**, and **Disable All** on one bar. Enable All means follow the global setting. Disable All means a saved disable. Both apply to the whole store, not the search filter.
- [`controller/resources/columns/monitor_edit_assets.csv`](../../controller/resources/columns/monitor_edit_assets.csv) uses format `check` for the tick box. Format `edit` is the icon button that emits `action_confirmed`.

### Debugging

#### Current debug output

`meson test -C build monitoring-agent-rpc` passed. `controller/argusrm-controller` linked.

#### Debug code added (remove when complete)

None.

### Proposed fix

- The agent tab shows the Active Issues columns except Machine, then Edit, then the enable tick box.
- Edit is drawn and not wired. Opening Edit Monitor for that row is the next report.
- The tick box and the two buttons save immediately.
- They call a new `MonitorCheck.enable`, not `MonitorService.save`.
  - `save` also writes the global intervals and description from the object it receives.
  - A tick box does not have those fields, and must not replace them.

#### Phase 1 — List one agent's checks, and enable them ✔️

- Why: Active Issues omits OK rows, disabled rows, and rows that have never reported. The tick box needs the global default and this agent's disable as separate flags.
- Where: [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala), [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala), [`docs/rpc-commands.md`](../../docs/rpc-commands.md), and a new server test.
- Depends on: nothing.

##### `shared/SQT/MonitorState.vala` — flags for the tick box

- Why: the `check` column binds a boolean. The page needs to know why a box is unticked.
- Where: properties after `view_service_description`, and the existing `view_check_name == ""` skip in `bin_write_prop`.
- Depends on: nothing.

###### Add — three booleans after `view_service_description`

An agent report leaves `view_check_name` empty, so these are not added to that payload. The agent list sets `view_check_name`, so the controller receives them.

```vala
		/**
		 * True when the global default is on and this agent has no disable.
		 */
		public bool view_enabled { get; set; default = false; }

		/**
		 * True when the global default for this check name is on.
		 */
		public bool view_global_enabled { get; set; default = false; }

		/**
		 * True when this agent has a saved disable.
		 */
		public bool view_forced_off { get; set; default = false; }
```

###### Remove — the view-field skip in `bin_write_prop`

```vala
				case "view-machine":
				case "view-check-name":
				case "view-service-description":
				case "issue-since-ts":
```

###### Replace with

```vala
				case "view-machine":
				case "view-check-name":
				case "view-service-description":
				case "view-enabled":
				case "view-global-enabled":
				case "view-forced-off":
				case "issue-since-ts":
```

##### `server/SQT/MonitorCheck.vala` — `list` and `enable`

- Why: the grid needs one call for the selected agent, and the tick box needs a write that does not touch global defaults.
- `enable` loads the checks once and the override rows once, then hashes the overrides by check id. The loop does not select. That is the same shape as `MonitorService.save`.
- Where: `rpc_register`, then both methods after `check`.
- Depends on: the three booleans above.

###### Remove — the method list in `rpc_register`

```vala
				"issues", "",
				"check", "ai"
```

###### Replace with

```vala
				"issues", "",
				"check", "ai",
				"list", "i",
				"enable", "aii"
```

###### Add — `list` and `enable` after `check`

`list` takes the agent id. `enable` takes check ids and `0` or `-1`.

```vala
		/**
		 * List every current check on one agent, with its latest result.
		 *
		 * Includes OK, unchecked, and disabled checks. A missing result
		 * leaves the status unchecked.
		 *
		 * @param request inbound RPC from a controller
		 * @param agent_id agent whose checks are listed
		 */
		public void list(OLLMrpc.Request request, int agent_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (agent_id < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("agent id is required")
				});
				return;
			}
			var rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			Argus.Shared.SQT.MonitorState.query(this.app.db).selectQuery(@"
				SELECT
					COALESCE(monitor_state.id, 0) AS id,
					monitor_check.id AS check_id,
					monitor_check.agent_id AS agent_id,
					COALESCE(monitor_state.service_id, 0) AS service_id,
					COALESCE(monitor_state.current_state, -1) AS current_state,
					COALESCE(monitor_state.issue_since_ts, 0) AS issue_since_ts,
					COALESCE(monitor_state.last_state_change_ts, 0) AS last_state_change_ts,
					COALESCE(monitor_state.last_hard_change_ts, 0) AS last_hard_change_ts,
					COALESCE(monitor_state.received_ts, 0) AS received_ts,
					COALESCE(monitor_state.plugin_output, '') AS plugin_output,
					monitor_check.check_name AS view_check_name,
					COALESCE(global_service.service_description, '') AS view_service_description,
					CASE
						WHEN global_service.id IS NOT NULL AND global_service.enabled = 1 THEN 1
						ELSE 0
					END AS view_global_enabled,
					CASE
						WHEN override.id IS NOT NULL THEN 1
						ELSE 0
					END AS view_forced_off,
					CASE
						WHEN global_service.id IS NOT NULL AND global_service.enabled = 1 AND
							override.id IS NULL THEN 1
						ELSE 0
					END AS view_enabled
				FROM
					monitor_check
				LEFT JOIN
					monitor_service AS global_service ON global_service.check_id = 0 AND
						global_service.agent_group_id = 0 AND
						global_service.check_name = monitor_check.check_name AND
						global_service.deleted_dt = 0
				LEFT JOIN
					monitor_service AS override ON override.check_id = monitor_check.id AND
						override.enabled = -1 AND override.deleted_dt = 0
				LEFT JOIN
					monitor_state ON monitor_state.agent_id = monitor_check.agent_id AND
						monitor_state.service_id = global_service.id AND
						monitor_state.deleted_dt = 0
				WHERE
					monitor_check.agent_id = $(agent_id) AND monitor_check.deleted_dt = 0
				ORDER BY
					monitor_check.check_name COLLATE NOCASE
				", rows);
			var response = new OLLMrpc.Response() { msg = "ok" };
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}

		/**
		 * Save the same enablement for each listed check.
		 *
		 * Zero deletes that agent's disable. Minus one stores a disable.
		 * Global defaults are left as they are. A stale id writes nothing.
		 * Override rows are loaded once and hashed by check id.
		 *
		 * @param request inbound RPC from a controller
		 * @param ids monitor_check ids
		 * @param enabled 0 to follow the global setting, or -1 to disable
		 */
		public void enable(OLLMrpc.Request request, int[] ids, int enabled)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (enabled != 0 && enabled != -1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Invalid monitor enabled settings.")
				});
				return;
			}
			var reply = new OLLMrpc.Response() { msg = "ok" };
			if (ids.length == 0) {
				request.reply(reply);
				return;
			}
			var parts = new string[ids.length];
			for (var i = 0; i < ids.length; i++) {
				parts[i] = ids[i].to_string();
			}
			var id_list = string.joinv(",", parts);
			var found = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
			Argus.Shared.SQT.MonitorCheck.query(this.app.db).select(@"
				WHERE
					id IN ($(id_list)) AND deleted_dt = 0
				", found);
			if (found.size != ids.length) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("The agent check list has changed or contains invalid choices.")
				});
				return;
			}
			var services = Argus.Shared.SQT.MonitorService.query(this.app.db);
			var saved = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			services.select(@"
				WHERE
					check_id IN ($(id_list))
				", saved);
			var overrides = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
			foreach (var row in saved) {
				overrides.set(row.check_id.to_string(), row);
			}
			var now = (int) new GLib.DateTime.now_utc().to_unix();
			var checks = Argus.Shared.SQT.MonitorCheck.query(this.app.db);
			var changed_agents = new Gee.HashSet<int>();
			foreach (var check in found) {
				var key = check.id.to_string();
				if (enabled == 0) {
					if (!overrides.has_key(key)) {
						continue;
					}
					services.deleteId(overrides.get(key).id);
					check.updated_dt = now;
					checks.updateById(check);
					changed_agents.add((int) check.agent_id);
					continue;
				}
				if (!overrides.has_key(key)) {
					services.insert(new Argus.Shared.SQT.MonitorService() {
						check_id = check.id,
						enabled = -1,
						added_dt = now
					});
					check.updated_dt = now;
					checks.updateById(check);
					changed_agents.add((int) check.agent_id);
					continue;
				}
				var row = overrides.get(key);
				if (row.enabled == -1 && row.deleted_dt == 0) {
					continue;
				}
				row.enabled = -1;
				row.deleted_dt = 0;
				row.updated_dt = now;
				services.updateById(row);
				check.updated_dt = now;
				checks.updateById(check);
				changed_agents.add((int) check.agent_id);
			}
			if (changed_agents.size == 0) {
				request.reply(reply);
				return;
			}
			this.app.db.backupDB();
			request.reply(reply);
			foreach (var connection in this.app.ssl_listen.by_id.values.to_array()) {
				if (connection.user.is_controller ||
						!changed_agents.contains((int) connection.user.id)) {
					continue;
				}
				connection.write(new OLLMrpc.Notification() {
					method = "agent.monitor_refresh"
				});
			}
		}
```

##### `docs/rpc-commands.md` — the two calls

- Why: a new `Request.add_class` method is listed with its argument letters, socket, and reply.
- Where: after `MonitorCheck.check`, before `MonitorSummary.list`.
- Depends on: the methods above.

###### Add — `MonitorCheck.list` and `MonitorCheck.enable` before `MonitorSummary.list`

```markdown
### `MonitorCheck.list`

- Socket: Unix socket or controller TLS connection. Agents cannot call it.
- Direction: controller calls the server.
- Argument `i`: `agent.id`. An id below 1 is `agent id is required`.
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorState` rows, omitted when that agent has no current checks.
  - One row per non-deleted check on that agent. OK, unchecked, and disabled checks are included.
  - `view_check_name` is the check name. `view_service_description` is the global description, or empty when that check has no saved defaults.
  - `current_state` is the latest report, or `-1` when the agent has not reported. Timestamps are Unix seconds. A missing timestamp is zero.
  - `view_enabled` is true only when the global default is on and this agent has no disable.
  - `view_global_enabled` is true when the global default is on.
  - `view_forced_off` is true when this agent has a saved disable.

### `MonitorCheck.enable`

- Socket: Unix socket or controller TLS connection. Agents cannot call it.
- Direction: controller calls the server.
- Arguments `aii`: check ids, then `enabled`. `0` removes each agent's disable so the check follows its global setting. `-1` stores a disable. Any other value is `Invalid monitor enabled settings.` and writes nothing.
- An unknown, deleted, or repeated id is `The agent check list has changed or contains invalid choices.` and writes nothing.
- The handler loads those checks in one query and their override rows in one query, then hashes the overrides by check id.
- An empty id list replies `ok` and writes nothing.
- Reply `msg`: `ok`. Global defaults, intervals, and descriptions are not modified.
- After a change, sends [`agent.monitor_refresh`](#agentmonitor_refresh) to each affected connected agent. A call that changes nothing sends no notification.

```

##### `server/tests/monitoring-agent.vala` — list and enable

- Why: the tick-box flags and the "write nothing on a bad id" rule need a server test.
- Where: new file, plus the test executable in [`server/meson.build`](../../server/meson.build) after `monitoring-issues-rpc`.
- Depends on: `list` and `enable`.

###### Add — test executable after `monitoring-issues-rpc` in `server/meson.build`

```meson
monitoring_agent_test = executable(
	'argus-monitoring-agent-rpc',
	sources,
	files('tests/monitoring-agent.vala'),
	dependencies: deps,
	c_args: ocsqlite_c_args,
	export_dynamic: true,
	vala_args: server_vala_args,
	build_by_default: false,
	install: false,
)
test('monitoring-agent-rpc', monitoring_agent_test, timeout: 30)
```

###### Add — `server/tests/monitoring-agent.vala`

The file uses the same copyright header as [`server/tests/monitoring-issues.vala`](../../server/tests/monitoring-issues.vala).

```vala
namespace Argus.Server
{
	class MonitoringAgentTestConnection : Net.SslConnection
	{
		public OLLMrpc.Response response { get; private set; default = new OLLMrpc.Response(); }
		public Gee.ArrayList<OLLMrpc.Notification> notifications { get; private set;
			default = new Gee.ArrayList<OLLMrpc.Notification>();
		}

		public MonitoringAgentTestConnection(Application app)
		{
			GLib.Object(app: app);
		}

		public override void write(GLib.Object message, OLLMrpc.Live.Buffer? buffer = null)
		{
			if (message is OLLMrpc.Notification) {
				this.notifications.add((OLLMrpc.Notification) message);
				return;
			}
			this.response = (OLLMrpc.Response) message;
		}
	}

	private int main()
	{
		try {
			typeof(Application).class_ref();
			Application.opt_data_dir = GLib.DirUtils.make_tmp("argus-monitoring-agent-XXXXXX");
			var app = new Application();
			Argus.Shared.Agent.init_db(app.db);
			Argus.Shared.SQT.init_db(app.db);
			OLLMrpc.rpc_register();
			SQT.MonitorCheck.rpc_register();
			OLLMrpc.Request.register("MonitorCheck", new SQT.MonitorCheck.for_rpc(app));

			var office = new Argus.Shared.Agent() {
				fingerprint = "monitor-agent", hostname = "office", status = 1
			};
			Argus.Shared.Agent.query(app.db).insert(office);
			var disk = new Argus.Shared.SQT.MonitorCheck() {
				agent_id = office.id, check_name = "check_disk"
			};
			var load = new Argus.Shared.SQT.MonitorCheck() {
				agent_id = office.id, check_name = "check_load"
			};
			Argus.Shared.SQT.MonitorCheck.query(app.db).insert(disk);
			Argus.Shared.SQT.MonitorCheck.query(app.db).insert(load);
			Argus.Shared.SQT.MonitorService.query(app.db).insert(new Argus.Shared.SQT.MonitorService() {
				check_name = "check_disk", service_description = "Disk space", enabled = 1
			});
			var agent = new MonitoringAgentTestConnection(app);
			agent.cert_fingerprint = office.fingerprint;
			agent.user = office;
			agent.running = true;
			agent.set_data("argus-user", office);
			app.ssl_listen.by_id.set((int) office.id, agent);
			var controller = new MonitoringAgentTestConnection(app);

			var denied = new OLLMrpc.Request() {
				id = 1, method = "MonitorCheck.list", connection = agent,
				args = OLLMrpc.args("i", (int) office.id)
			};
			assert(denied.dispatch());
			assert(agent.response.error != null);
			assert(agent.notifications.size == 0);

			var missing = new OLLMrpc.Request() {
				id = 2, method = "MonitorCheck.list", connection = controller,
				args = OLLMrpc.args("i", 0)
			};
			assert(missing.dispatch());
			assert(controller.response.error != null);

			var state = new Argus.Shared.SQT.MonitorState() {
				check_id = disk.id,
				current_state = (int) Argus.Shared.Monitoring.CheckStatus.OK,
				hard_state = (int) Argus.Shared.Monitoring.CheckStatus.OK,
				observed_ts = 50, last_report_seq = 50,
				plugin_output = "Disk OK\n/var 20%"
			};
			var report = new OLLMrpc.Request() {
				id = 3, connection = agent, method = "MonitorCheck.report",
				args = OLLMrpc.args("o", state)
			};
			assert(report.dispatch());
			assert(agent.response.error == null);

			var listed = rows_of(dispatch_list(controller, (int) office.id));
			assert(listed.size == 2);
			assert(listed.get(0).check_id == disk.id);
			assert(listed.get(0).view_check_label == "Disk space");
			assert(listed.get(0).current_state == (int) Argus.Shared.Monitoring.CheckStatus.OK);
			assert(listed.get(0).view_enabled && listed.get(0).view_global_enabled);
			assert(!listed.get(0).view_forced_off);
			assert(listed.get(0).view_status_output == "Disk OK");
			assert(((Argus.Shared.Monitoring.CheckStatus) listed.get(0).current_state).css_class() == "status-ok");
			assert(listed.get(1).check_id == load.id);
			assert(listed.get(1).view_check_label == "check_load");
			assert(listed.get(1).current_state == (int) Argus.Shared.Monitoring.CheckStatus.UNCHECKED);
			assert(!listed.get(1).view_enabled && !listed.get(1).view_global_enabled);
			assert(!listed.get(1).view_forced_off);
			assert(issues_size(controller) == 0);
			state.current_state = (int) Argus.Shared.Monitoring.CheckStatus.WARNING;
			state.hard_state = (int) Argus.Shared.Monitoring.CheckStatus.WARNING;
			state.last_report_seq = 51;
			state.plugin_output = "Disk warning";
			assert(report.dispatch());
			assert(issues_size(controller) == 1);

			var bad_flag = new OLLMrpc.Request() {
				id = 4, method = "MonitorCheck.enable", connection = controller,
				args = OLLMrpc.args("aii", new int[] { (int) disk.id }, 1, 1)
			};
			assert(bad_flag.dispatch());
			assert(controller.response.error != null);
			assert(agent.notifications.size == 0);

			var stale = new int[] { (int) disk.id, 0 };
			var stale_call = new OLLMrpc.Request() {
				id = 5, method = "MonitorCheck.enable", connection = controller,
				args = OLLMrpc.args("aii", stale, stale.length, -1)
			};
			assert(stale_call.dispatch());
			assert(controller.response.error != null);
			assert(rows_of(dispatch_list(controller, (int) office.id)).get(0).view_enabled);

			var off = new int[] { (int) disk.id };
			var disable = new OLLMrpc.Request() {
				id = 6, method = "MonitorCheck.enable", connection = controller,
				args = OLLMrpc.args("aii", off, off.length, -1)
			};
			assert(disable.dispatch());
			assert(controller.response.error == null);
			assert(agent.notifications.size == 1);
			assert(agent.notifications.get(0).method == "agent.monitor_refresh");
			var disabled = rows_of(dispatch_list(controller, (int) office.id)).get(0);
			assert(!disabled.view_enabled && disabled.view_global_enabled && disabled.view_forced_off);
			assert(issues_size(controller) == 0);

			agent.notifications.clear();
			assert(disable.dispatch());
			assert(controller.response.error == null);
			assert(agent.notifications.size == 0);

			var enable = new OLLMrpc.Request() {
				id = 7, method = "MonitorCheck.enable", connection = controller,
				args = OLLMrpc.args("aii", off, off.length, 0)
			};
			assert(enable.dispatch());
			assert(agent.notifications.size == 1);
			var restored = rows_of(dispatch_list(controller, (int) office.id)).get(0);
			assert(restored.view_enabled && !restored.view_forced_off);
			assert(restored.current_state == (int) Argus.Shared.Monitoring.CheckStatus.WARNING);
			assert(issues_size(controller) == 1);

			var globals = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
			Argus.Shared.SQT.MonitorService.query(app.db).select(
				"WHERE check_id = 0 AND check_name = 'check_disk'", globals);
			assert(globals.size == 1 && globals.get(0).enabled == 1);
			assert(globals.get(0).service_description == "Disk space");
		} catch (GLib.Error e) {
			GLib.printerr("Monitoring agent test: %s\n", e.message);
			return 1;
		}
		return 0;
	}

	private OLLMrpc.Response dispatch_list(MonitoringAgentTestConnection controller, int agent_id)
		throws GLib.Error
	{
		var request = new OLLMrpc.Request() {
			id = 10, method = "MonitorCheck.list", connection = controller,
			args = OLLMrpc.args("i", agent_id)
		};
		assert(request.dispatch());
		assert(controller.response.error == null && controller.response.msg == "ok");
		return (OLLMrpc.Response) round_trip(controller.response);
	}

	private Gee.ArrayList<Argus.Shared.SQT.MonitorState> rows_of(OLLMrpc.Response response)
	{
		assert(response.retval.type().is_a(typeof(GLib.Object)));
		return (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
	}

	private int issues_size(MonitoringAgentTestConnection controller) throws GLib.Error
	{
		var request = new OLLMrpc.Request() {
			id = 11, method = "MonitorCheck.issues", connection = controller
		};
		assert(request.dispatch());
		var response = (OLLMrpc.Response) round_trip(controller.response);
		if (response.retval.type() == GLib.Type.INVALID) {
			return 0;
		}
		var rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
		return rows.size;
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
}
```

#### Phase 2 — Monitors tab on the agent ✔️

- Why: the selected agent needs the results grid, the search, and the quick enable controls.
- Where: a new column file, the detail toggle, and the page, store, and filter.
- Depends on: Phase 1.

##### Columns and build files

###### Add — `controller/resources/columns/monitor_machine.csv`

Same column shape as Active Issues, without Machine. Edit is second to last. Enabled is last. Last Report stays hidden.

```text
Column header | Database name [JSON] | Visible | Width | Format | Sort

Check,view-check-label,ON,180,text,ON
Status,display-status,ON,66,monitor-status,off
Duration,view-issue-since-ts,ON,94,elapsed,ON
Last Report,view-received-ts,off,115,date,ON
Status Output,view-status-output,ON,280,text,ON
Edit,edit,ON,56,edit,off
Enabled,view-enabled,ON,88,check,off
```

###### Add — the column resource in `controller/resources/argusrm.gresource.xml` after `monitor_issues.csv`

```xml
    <file>columns/monitor_machine.csv</file>
```

###### Add — sources in `controller/meson.build`

After `store/Monitoring/EditAssets.vala`:

```meson
	'store/Monitoring/AgentChecks.vala',
```

After `filter/EditAssets.vala`:

```meson
	'filter/AgentChecks.vala',
```

Before `tab/Asset/Machine/Detail.vala`:

```meson
	'tab/Asset/Machine/Monitors.vala',
```

##### `controller/store/Monitoring/AgentChecks.vala`

- Why: the page loads one agent and saves a tick without the page building RPC ids.
- Where: new file. Copyright header matches [`controller/store/Monitoring/Issues.vala`](../../controller/store/Monitoring/Issues.vala).
- Depends on: `MonitorCheck.list` and `MonitorCheck.enable`.
- The list call is inside `load`, the same shape as [`controller/store/Mounts.vala`](../../controller/store/Mounts.vala). There is no second method for that fetch.
- A save does not call `load`. Replacing the list removes every row. The reply only updates `view_enabled` and `view_forced_off` on the rows that were saved.

###### Add — the store

`save_all(true)` clears saved disables. `save_all(false)` writes a disable on every check that does not have one. A newer `load` wins over an older reply.

```vala
namespace Argus.Controller.Store.Monitoring
{
	/**
	 * Checks and latest results for one agent.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var checks = new AgentChecks(app);
	 * checks.load(1);
	 * }}}
	 */
	public class AgentChecks : GLib.Object, GLib.ListModel
	{
		private Application app;
		private Gee.ArrayList<Argus.Shared.SQT.MonitorState> rows {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
		}
		private int epoch = 0;
		private int agent_id = 0;

		public bool busy { get; private set; default = false; }
		public signal void failed(string message);

		/**
		 * Create the model for the controller's server connection.
		 *
		 * @param app controller process
		 */
		public AgentChecks(Application app)
		{
			this.app = app;
		}

		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.SQT.MonitorState);
		}

		public uint get_n_items()
		{
			return (uint) this.rows.size;
		}

		public GLib.Object? get_item(uint position)
		{
			if (position >= (uint) this.rows.size) {
				return null;
			}
			return this.rows.get((int) position);
		}

		/**
		 * Replace the list for ''agent_id''.
		 *
		 * A repeat for the agent already loading is ignored.
		 * Switching agent drops the rows now showing.
		 *
		 * @param agent_id selected agent
		 */
		public void load(int agent_id)
		{
			if (this.busy && agent_id == this.agent_id) {
				return;
			}
			this.busy = true;
			if (agent_id != this.agent_id && this.rows.size > 0) {
				var removed = this.get_n_items();
				this.rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
				this.items_changed(0, removed, 0);
			}
			this.agent_id = agent_id;
			this.epoch++;
			var epoch = this.epoch;
			var request = new OLLMrpc.Request() {
				method = "MonitorCheck.list",
				args = OLLMrpc.args("i", agent_id)
			};
			this.app.rpc.call.begin(request, (obj, res) => {
				if (epoch != this.epoch) {
					return;
				}
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not load monitors: " + e.message);
					return;
				}
				if (response.error != null) {
					this.busy = false;
					this.failed("Could not load monitors: " + response.error.message);
					return;
				}
				var snapshot = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
				if (response.retval.type() != GLib.Type.INVALID) {
					snapshot = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
				}
				foreach (var row in snapshot) {
					row.display_status = (Argus.Shared.Monitoring.CheckStatus) row.current_state;
				}
				var removed = this.get_n_items();
				this.rows = snapshot;
				this.items_changed(0, removed, this.get_n_items());
				this.busy = false;
			});
		}

		/**
		 * Save one tick.
		 *
		 * True removes a disable. False stores one. The caller has
		 * already rejected a tick when the global default is off.
		 * The tick column is bound to ''view_enabled'', so setting
		 * that property moves the box.
		 *
		 * @param row check that was ticked
		 * @param active true when the box is now ticked
		 */
		public void save_one(Argus.Shared.SQT.MonitorState row, bool active)
		{
			if (this.busy || this.agent_id < 1 || row.check_id < 1) {
				return;
			}
			row.view_forced_off = !active;
			row.view_enabled = active && row.view_global_enabled;
			var changed = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			changed.add(row);
			this.send(changed, active ? 0 : -1);
		}

		/**
		 * Save every check on the loaded agent.
		 *
		 * True clears saved disables, including rows hidden by search.
		 * False writes a disable on each check that does not have one.
		 * A check whose global default is off stays unticked after a clear.
		 *
		 * @param enabled true to follow the global setting
		 */
		public void save_all(bool enabled)
		{
			if (this.busy || this.agent_id < 1) {
				return;
			}
			var changed = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			foreach (var row in this.rows) {
				if (row.view_forced_off != enabled) {
					continue;
				}
				row.view_forced_off = !enabled;
				row.view_enabled = enabled && row.view_global_enabled;
				changed.add(row);
			}
			if (changed.size == 0) {
				return;
			}
			this.send(changed, enabled ? 0 : -1);
		}

		/**
		 * Send one enablement for the rows already updated on screen.
		 *
		 * A failure writes the previous flags back onto those same rows.
		 * The tick column follows ''view_enabled''.
		 *
		 * @param changed rows whose flags were just set
		 * @param enabled 0 to follow the global setting, or -1 to disable
		 */
		private void send(Gee.ArrayList<Argus.Shared.SQT.MonitorState> changed, int enabled)
		{
			this.busy = true;
			var epoch = this.epoch;
			var agent_id = this.agent_id;
			var ids = new int[changed.size];
			for (var i = 0; i < changed.size; i++) {
				ids[i] = (int) changed.get(i).check_id;
			}
			var request = new OLLMrpc.Request() {
				method = "MonitorCheck.enable",
				args = OLLMrpc.args("aii", ids, ids.length, enabled)
			};
			this.app.rpc.call.begin(request, (obj, res) => {
				if (epoch != this.epoch || agent_id != this.agent_id) {
					return;
				}
				var failed = "";
				try {
					var response = this.app.rpc.call.end(res);
					if (response.error != null) {
						failed = response.error.message;
					}
				} catch (GLib.Error e) {
					failed = e.message;
				}
				if (failed != "") {
					var forced = enabled == 0;
					foreach (var row in changed) {
						row.view_forced_off = forced;
						row.view_enabled = !forced && row.view_global_enabled;
					}
					this.busy = false;
					this.failed("Could not update monitors: " + failed);
					return;
				}
				this.busy = false;
			});
		}
	}
}
```

##### `controller/filter/AgentChecks.vala`

###### Add — the filter

Copyright header matches [`controller/filter/MonitorIssues.vala`](../../controller/filter/MonitorIssues.vala). Search matches the check name, the description, and the full plugin output.

```vala
namespace Argus.Controller.Filters
{
	/**
	 * Search for one agent's monitor grid.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var filter = new AgentChecks() { search = "disk" };
	 * var rows = new Gtk.FilterListModel(store, filter);
	 * }}}
	 */
	public class AgentChecks : Gtk.Filter
	{
		public string search { get; set; default = ""; }

		construct
		{
			this.notify["search"].connect(() => {
				this.changed(Gtk.FilterChange.DIFFERENT);
			});
		}

		/**
		 * Match the check name, description, or reported output.
		 *
		 * @param item a row from {@link Store.Monitoring.AgentChecks}
		 * @return true when the search is empty or one field contains it
		 */
		public override bool match(GLib.Object? item)
		{
			var row = (Argus.Shared.SQT.MonitorState) item;
			var needle = this.search.strip().casefold();
			return needle == "" || row.view_check_name.casefold().contains(needle) ||
				row.view_service_description.casefold().contains(needle) ||
				row.plugin_output.casefold().contains(needle);
		}
	}
}
```

##### `controller/tab/Asset/Machine/Monitors.vala`

###### Add — the page

Copyright header matches [`controller/tab/Asset/Machine/Storage.vala`](../../controller/tab/Asset/Machine/Storage.vala). The edit signal is left unconnected. A tick that the global default cannot honor snaps the box back.

```vala
namespace Argus.Controller.Tab.Asset.Machine
{
	/**
	 * Per-agent monitor results in {@link Detail}.
	 *
	 * The grid follows Active Issues, without the machine column.
	 * Edit is shown and does not open a dialog. The last column
	 * enables or disables that check on this agent.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var tab = new Argus.Controller.Tab.Asset.Machine.Monitors(window);
	 * tab.load(1);
	 * }}}
	 */
	public class Monitors : Argus.Controller.Tab.Base
	{
		private Argus.Controller.Store.Monitoring.AgentChecks store;
		private Argus.Controller.Filters.AgentChecks filter;

		/**
		 * Build the results grid and the enable bar.
		 *
		 * @param window the window this page belongs to
		 */
		public Monitors(Argus.Controller.Window window)
		{
			base("monitor_machine", "view-status-output");
			this.store = new Argus.Controller.Store.Monitoring.AgentChecks(window.app);
			this.filter = new Argus.Controller.Filters.AgentChecks();
			this.column_grid(new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			});
			this.toggle_changed.connect((row, column, active) => {
				var check = (Argus.Shared.SQT.MonitorState) row;
				if (active && !check.view_global_enabled) {
					check.notify_property("view-enabled");
					this.toasts.add_toast(new Adw.Toast(
						"Enable this check in Monitors first."));
					return;
				}
				this.store.save_one(check, active);
			});
			this.store.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast(message));
			});
			var search = new Gtk.SearchEntry() {
				hexpand = true,
				placeholder_text = "Search checks"
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			var enable_all = new Gtk.Button.with_label("Enable All") {
				tooltip_text = "Follow the Monitors setting for every check on this agent"
			};
			enable_all.clicked.connect(() => {
				this.store.save_all(true);
			});
			var disable_all = new Gtk.Button.with_label("Disable All") {
				tooltip_text = "Turn off every check on this agent"
			};
			disable_all.clicked.connect(() => {
				this.store.save_all(false);
			});
			this.store.bind_property("busy", enable_all, "sensitive",
				GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
			this.store.bind_property("busy", disable_all, "sensitive",
				GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
			var filter_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				margin_start = 12,
				margin_end = 12,
				margin_top = 8,
				margin_bottom = 4
			};
#if ANDROID
			filter_bar.spacing = 6;
			filter_bar.margin_start = 0;
			filter_bar.margin_end = 0;
			filter_bar.margin_top = 0;
			filter_bar.margin_bottom = 0;
			var search_toggle = new Gtk.ToggleButton() {
				icon_name = "system-search-symbolic",
				tooltip_text = "Search"
			};
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				css_classes = { "machines-filter" },
				hexpand = true,
				visible = false
			};
			search_bar.append(search);
			search_toggle.toggled.connect(() => {
				search_bar.visible = search_toggle.active;
				if (search_toggle.active) {
					search.grab_focus();
				}
			});
			filter_bar.append(search_toggle);
			filter_bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			filter_bar.append(enable_all);
			filter_bar.append(disable_all);
			this.content.append(filter_bar);
			this.content.append(search_bar);
#else
			filter_bar.append(search);
			filter_bar.append(enable_all);
			filter_bar.append(disable_all);
			this.content.append(filter_bar);
#endif
			this.content.append(this.overlay);
		}

		/**
		 * Load checks for ''agent_id''.
		 *
		 * @param agent_id selected agent id
		 */
		public void load(int agent_id)
		{
			this.store.load(agent_id);
		}
	}
}
```

##### `controller/tab/Asset/Machine/Detail.vala` — the toggle

- Why: the page has to appear with the other detail tabs and load when it is selected.
- Where: the storage toggle is the pattern. Monitors is added after it.
- Depends on: `Monitors`.

###### Remove — the class overview list of tabs

```vala
	 * {@link InterfaceAddresses}, and {@link Storage}. Tabs lazy-load
```

###### Replace with

```vala
	 * {@link InterfaceAddresses}, {@link Storage}, and {@link Monitors}.
	 * Tabs lazy-load
```

###### Add — fields after `storage_loaded`

```vala
		private Adw.Toggle monitors_toggle;
		private Monitors monitors;
		private bool monitors_loaded = false;
```

###### Add — the Monitors toggle after the Storage `bind_property` call, before `group.notify`

Same icon as Monitoring → Monitors. The label is hidden on Android, like the other toggles.

```vala
			this.monitors = new Monitors(window);
			this.pages.add_titled_with_icon(
				this.monitors, "monitors", "Monitors", "utilities-system-monitor-symbolic");
			var monitors_spin = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var monitors_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			monitors_row.append(new Gtk.Image.from_icon_name("utilities-system-monitor-symbolic"));
#if !ANDROID
			monitors_row.append(new Gtk.Label("Monitors"));
#endif
			this.monitors_toggle = new Adw.Toggle() {
				name = "monitors",
				tooltip = "Monitors",
				child = new Gtk.CenterBox() {
					center_widget = monitors_row,
					end_widget = monitors_spin,
					hexpand = true
				}
			};
			this.monitors.bind_property("refreshing", monitors_spin, "visible", GLib.BindingFlags.SYNC_CREATE);
```

###### Add — `monitors` in the toggle `notify` switch, before `default`

```vala
					case "monitors":
						if (this.monitors_loaded) {
							break;
						}
						this.monitors_loaded = true;
						this.monitors.load(this.current_agent_id);
						break;
```

###### Add — reset `monitors_loaded` wherever `storage_loaded` is set false

In `clear` and at the start of `show_machine`, next to `this.storage_loaded = false`.

```vala
			this.monitors_loaded = false;
```

###### Add — the toggle after `this.group.add(this.storage_toggle)`

```vala
				this.group.add(this.monitors_toggle);
```

###### Add — `"monitors"` to the preserved-tab switch

```vala
					case "storage":
					case "monitors":
```

That replaces the existing `case "storage":` in the `previous` switch.

###### Add — `monitors` in the `show_machine` load switch, before `default`

```vala
				case "monitors":
					if (this.monitors_loaded) {
						break;
					}
					this.monitors_loaded = true;
					this.monitors.load(agent_id);
					break;
```

##### `controller/tab/Asset/Machine/namespace.vala`

###### Remove — the list of detail pages

```vala
 * {@link RpmPackages}, {@link Programs}, {@link InterfaceAddresses}, and {@link Storage}
```

###### Replace with

```vala
 * {@link RpmPackages}, {@link Programs}, {@link InterfaceAddresses}, {@link Storage}, and {@link Monitors}
```

- Not in this report: the edit icon does not open Edit Monitor. Intervals and the description for one agent stay on the global dialog until that next step.

### LLM

- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/guide-to-writing-bug-reports.md`
- ℹ️ `docs/rpc-commands.md`
- ℹ️ `shared/SQT/MonitorState.vala`
- ℹ️ `shared/Monitoring/CheckStatus.vala`
- ℹ️ `server/SQT/MonitorCheck.vala`
- ℹ️ `server/SQT/MonitorService.vala`
- ℹ️ `server/tests/monitoring-issues.vala`
- ℹ️ `controller/tab/Asset/Machine/Detail.vala`
- ℹ️ `controller/tab/Asset/Machine/Storage.vala`
- ℹ️ `controller/tab/Monitoring/Issues.vala`
- ℹ️ `controller/tab/Monitoring/EditAssets.vala`
- ℹ️ `controller/tab/Base.vala`
- ℹ️ `controller/resources/columns/monitor_issues.csv`
- ℹ️ `controller/resources/style.css`
- ⏳ Edit Monitor from this row is the next report. This one only reserves the column.
- ⏳ No 30 second refresh. The list loads when the tab is shown and when the agent changes.
- 🚫 A save does not call `load`, and it does not call `items_changed` to move a tick. The column is bound to `view_enabled`. Setting that property is the update, the same way Edit Assets sets `use_default`.
- 🚫 Do not send `MonitorService.save` from the tick box. That call rewrites global timing from the object it is given.
- 🚫 Do not select override rows inside the enable loop. One fetch, then a hash, as in `MonitorService.save`.
- 🚫 Do not add a `begin` method. The list call stays in `load`.
- ℹ️ Enable All matches Edit Monitor: it clears this agent's disables. It does not force a check on when the global default is off.
- ℹ️ Disable All writes `-1` even when the global default is already off, so a later global enable does not turn that agent back on.
- ℹ️ `monitor_machine.csv` keeps that file name. It matches `mounts_machine.csv` and the other per-agent grids. The host in this report is an agent.
- ℹ️ `show_machine` and `view-machine` are existing names. This report does not rename them.
- ℹ️ A second tick while a save is in flight is ignored. That save does not reload the grid.
- ✔️ Phases 1 and 2 are in the tree. `docs/meson.build` lists the three new controller sources for valadoc.
- ✔️ `monitoring-agent-rpc` passed. `argusrm-controller` linked. `title` is an `owned get` so `"" + hosts.get(0)` can be returned.
- ✔️ The Monitors tab icon is `argus-monitors-symbolic`. The theme name `utilities-system-monitor-symbolic` draws broken.
