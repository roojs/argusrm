# Edit Monitor Assets shows every check as unchecked

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Make the Edit Monitor dialog about twenty percent wider.
- 🔷 The status on the Assets tab is not correct. It is showing black even though a large number are okay.
- 🔷 The machine name on there is not correct. That has already been reported.
- 🔷 From there, a Resolve button is wanted if a resolve is flagged for that type.

### Success scenario

- Edit Monitor is about twenty percent wider than 720.
- Edit Monitor → Assets shows green for OK, yellow for Warning, red for Critical, and black for Unknown or unchecked.
- An LXC guest on that list uses the same machine label Monitoring already uses for that guest.
- When that check has an offered resolution, Assets can run it on the selected machine. Resolve stays hidden when nothing is offered.
- Active Issues still shows the live check colours.

### Current behavior

- What you said
  - For Edit Monitor, make that dialog about twenty percent wider.
  - The status on the Assets tab is not correct. It is showing black even though a large number are okay.
  - The machine name on there is not correct, and that has already been reported.
  - From there, a Resolve button is wanted if a resolve is flagged for that type.
- Observable outcome
  - Desktop controller **0.1.159**, Edit Monitor → Assets for `check_apt`: every Status dot is black. Machine cells read **bee** or **jp3**. Several rows share **bee**.
  - Behind that dialog, Active Issues shows yellow `check_apt` on **bee**, and a green `check_apt` on **bee**. The issue detail bar has **Resolve**.
  - Assets → Machines already draws `sg2` with a jigsaw child. Package management lists three machines named **bee**.

### Codebase observed behavior

- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) builds the dialog at `content_width: 720`.

```127:133:controller/dialog/EditMonitor.vala
		public EditMonitor(Application app) {
			Object(
				title: "Edit Monitor",
				content_width: 720,
				content_height: 520,
				width_request: 360,
				height_request: 480
			);
```

- [`controller/resources/columns/monitor_edit_assets.csv`](../../controller/resources/columns/monitor_edit_assets.csv) Status is `display-status` with format `monitor-status`. Machine is `view-machine` text. There is no Resolve column.
- [`controller/store/Monitoring/EditAssets.vala`](../../controller/store/Monitoring/EditAssets.vala) sets `display_status` from `current_state` after `MonitorSummary.assets`.

```131:133:controller/store/Monitoring/EditAssets.vala
			foreach (var row in this.rows) {
				row.display_status = (Argus.Shared.Monitoring.CheckStatus) row.current_state;
				row.use_default = row.enabled == 0;
```

- [`shared/SQV/MonitorAsset.vala`](../../shared/SQV/MonitorAsset.vala) defaults `current_state` to `-1`. `bin_write_prop` omits `current-state` and the factual `view_*` fields when `peer.compare("0.1.158", 3) < 0`. On that path it still writes legacy `machine`. `view_machine` then returns that hostname.

```165:184:shared/SQV/MonitorAsset.vala
				case "current-state":
					if (this.peer.compare("0.1.158", 3) < 0) {
						return;
					}
					break;

				case "machine":
					if (this.peer.compare("0.1.158", 3) >= 0) {
						return;
					}
					break;

				case "agent-id":
				case "view-computer-name":
				case "view-parent-id":
				case "view-host":
				case "view-hostname":
				case "view-requester":
					if (this.peer.compare("0.1.158", 3) < 0) {
						return;
					}
					break;
```

- [`server/SQV/MonitorSummary.vala`](../../server/SQV/MonitorSummary.vala) `assets` joins `monitor_state` and sets `peer.version` from `Agent.user(request).version` on a TLS connection.

```289:295:server/SQV/MonitorSummary.vala
			var heard = new OLLMrpc.Daemon() {
				version = request.connection.cert_fingerprint == "" ?
					Argus.VERSION : Argus.Shared.Agent.user(request).version
			};
			foreach (var row in rows) {
				row.peer = heard;
			}
```

- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) `issues` uses the same `peer.version` source. `MonitorState.current_state` is always written. Factual machine fields are omitted for a peer older than **0.1.158**.
- [`server/Daemon.vala`](../../server/Daemon.vala) `hello` stores a non-empty client version on the TLS `agent` row. `resume` logs that version and does not store it.

```88:97:server/Daemon.vala
			var ssl = request.connection as Argus.Server.Net.SslConnection;
			if (ssl != null && ssl.user.id > 0 && version != null && version != "" &&
				ssl.user.version != version) {
				ssl.user.version = version;
				Argus.Shared.Agent.query(ssl.app.db).updateById(ssl.user);
				ssl.app.broadcast(new OLLMrpc.Notification() {
					method = "event.agent",
					action = "version"
				});
			}
```

```133:136:server/Daemon.vala
		) {
			var theirs = version == "" ? "0.0.0" : version;
			GLib.debug("resume %s %d %s", client, protocol, theirs);
			var mine = new OLLMrpc.Daemon() {
```

- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) sets `allow_resume = true`. The first management call is `RPC-Daemon.resume`, including an empty session UUID.
- [`docs/rpc-commands.md`](../rpc-commands.md) says an accepted **hello** stores the client version. The **resume** entry does not.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) shows **Resolve** when one issue is selected and `Script.resolutions` has an offered script. Machine offers win over global offers (`check_id` 0). Choosing a script queues that task and opens Tasks.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) has Enable All and Disable All. It has no Resolve control. The grid uses the default single selection from `column_grid`.

### Debugging

#### Current debug output

- `sgdb1` `/var/log/argusrm/server.log`, 2026-12-24, controller connect and Assets loads

```
14:53:03.241418: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.159
15:01:06.544722: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=160 method=MonitorSummary.assets conn=0x5613339b7a70
15:19:07.696631: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=320 method=MonitorSummary.assets conn=0x5613339b7a70
```

- That log has no `hello argus-controller` line. Agent hellos on the same log are `0.1.161`.
- `dpkg -l argusrm-server` on `sgdb1` is `0.1.161-1`. The desktop window title is `Argus RM Controller 0.1.159`.
- `/tmp/argus-review/desktop-edit.png`: Assets Status dots for `check_apt` are black. Active Issues behind the dialog is yellow for the same check.

#### Debug code added (remove when complete)

None.

### Proposed fix

**Why:** The desktop controller talks to this server with `RPC-Daemon.resume`. Resume never stores `0.1.159` on the controller `agent` row. `MonitorSummary.assets` then treats the peer as older than **0.1.158**, omits `current_state` and the machine facts, and the Assets dots stay at the `-1` default. The same omit leaves Monitoring machine cells on the hostname. Storing the resume version is the same write `hello` already does.

**Where:** `server/Daemon.vala` `resume`, after the version warning and before the reply. Then the dialog width, the Assets Resolve control, and the RPC notes.

### Phase 1 — `server/Daemon.vala` `resume` stores the client version

- Why: `peer.version` is the stored controller version. Resume is the call this controller actually sends.
- Where: in `resume`, after the `order > 0` warning block, before the parked-session lookup.
- Depends on: none.

#### Add

```vala
			var ssl = request.connection as Argus.Server.Net.SslConnection;
			if (ssl != null && ssl.user.id > 0 && version != "" &&
				ssl.user.version != version) {
				ssl.user.version = version;
				Argus.Shared.Agent.query(ssl.app.db).updateById(ssl.user);
				ssl.app.broadcast(new OLLMrpc.Notification() {
					method = "event.agent",
					action = "version"
				});
			}
```

### Phase 2 — `controller/dialog/EditMonitor.vala` width

- Why: 720 × 1.2 is 864.
- Where: the `Object` construct `content_width`.
- Depends on: none.

#### Remove

```vala
				content_width: 720,
```

#### Replace with

```vala
				content_width: 864,
```

### Phase 3 — Assets Resolve for the selected machine

- Why: Active Issues already runs an offered script from **Resolve**. Assets has the machines for one check and no such control.
- Where: `controller/tab/Monitoring/EditAssets.vala` constructor toolbar, after Disable All. Reuse the Issues menu, epoch, `Script.resolutions` lookup, and task submit. No new method.
- Depends on: Phase 1, so the selected row has `agent_id`.

#### Add

On [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala), add the same `Gtk.MenuButton` labelled **Resolve**, hidden until one machine is selected and that check has offered scripts. Load machine offers for the selected `check_id`, then global offers for `check_id` 0. Choosing a script uses the Issues `Task` submit (`is_script`, `script_id`, `post_exec_check`) for that row's `agent_id`, then opens Tasks.

The Assets grid is a `Gtk.SingleSelection`. Read the selected `MonitorAsset` from `this.grid.model`. Hide **Resolve** when the selection is empty or the lookup returns no offered script.

[`shared/SQV/MonitorAsset.vala`](../../shared/SQV/MonitorAsset.vala) already carries `agent_id` and `check_id` for a controller at **0.1.158** or newer.

### Phase 4 — RPC notes and changelog

- Why: resume now stores the client version, and a shipped controller still sends resume.
- Where: [`docs/rpc-commands.md`](../rpc-commands.md) `RPC-Daemon.resume`, [`docs/rpc-upgrades.md`](../rpc-upgrades.md) machine-fields entry, [`CHANGELOG.md`](../../CHANGELOG.md) **0.1.161**.
- Depends on: Phase 1, Phase 2, Phase 3.

#### Add

Under `RPC-Daemon.resume`, after the UUID bullet:

```markdown
- An accepted resume on the management socket stores that client version on the `agent` row, the same way hello does. A blank version is left unchanged. When the stored value changes, controllers are told with `event.agent` action `version`.
```

In the **0.1.158** machine-fields paragraph, change `from the TLS controller hello` to `from the TLS controller hello or resume`.

Under **0.1.161** **Fixed**:

```markdown
- `RPC-Daemon.resume` stores the controller version. Edit Monitor Assets then receives each machine's check state and machine facts. The dialog is wider. Assets can run an offered resolution on the selected machine.
```

### LLM

- ℹ️ Live desktop PID 654504 is `/usr/bin/argusrm-controller` **0.1.159**, connected to `139.162.44.215:817`.
- ℹ️ `sgdb1` SSH `alan@139.162.44.215` port 8022. Server package **0.1.161-1**. `/var/lib/argusrm` is not readable as `alan`. `sudo` needs a password. The stored controller `agent.version` was not read.
- ℹ️ Assets → Machines on this company already has parent rows and jigsaw guests, so `parent_id` is stored. Monitoring still labels those guests **bee**, which is the hostname fallback when facts are omitted.
- ℹ️ Warning rows on Active Issues are black on Assets. That rules out “OK `0` omitted as a default, warnings still yellow.” Every Assets `current_state` is staying at `-1`.
- ℹ️ `MonitorSummary.assets` SQL `COALESCE(monitor_state.current_state, -1)` is in the **0.1.159** and current trees. Isolated mapping of `current_state` onto the row is not the live failure.
- 🚫 Do not paint Assets dots from Active Issues. The Assets list has its own query.
- 🚫 Do not treat an older server as the cause. This server is **0.1.161**.
- ℹ️ Desktop LXC drawing of parent, jigsaw, then container is already in `docs/bugs/2026-12-24-FEATURE-desktop-lxc-machine-jigsaw.md`. After Phase 1, Monitoring labels should become `parent · container` until that report lands.
- ℹ️ `content_width: 864` keeps `width_request: 360`, so a narrow window can still shrink.
- ℹ️ Resolve on Issues needs `agent_id`. That field is omitted for a peer older than **0.1.158**, so Phase 3 waits on Phase 1.
- ℹ️ Build dir `build/` previously stopped on `Error writing to deps log: Permission denied.` Do not retry that verify until the user fixes the directory.
- ℹ️ 2026-12-24: user said Edit Monitor Assets width, Status, machine name, and Resolve are UI refinements on the Android review easy wins checklist, 2026-12-20-ISSUE-android-review-easy-wins.md Phase **3.1**. This file is not the work surface.
- ⏳ After approval: apply Phases 1–4, then the user reconnects the desktop controller so resume stores **0.1.159**, and reopens Edit Monitor → Assets for `check_apt`.
