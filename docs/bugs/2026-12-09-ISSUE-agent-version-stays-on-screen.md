# Machines list keeps the old agent version after the agent reconnects

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 A Debian upgrade of the Argus agent installed the new agent.
- 🔷 It is hard to tell whether the upgrade restarted the agent and its connection.
- 🔷 The controller lists every machine as the old version.
- 🔷 On the machine, the agent start time shows it has only been up for two minutes, so it did restart.

### Success scenario

- After an upgraded agent reconnects, the machines list Version column shows the version from that hello.
- The cell updates while the list is already open.
- A machine whose hello version did not change stays on the version already shown.

### Current behavior

- What you said: the package upgrade installed the new agent, the process had been up for about two minutes, and the controller still listed the old version on every machine.
- Tool calls: read of the agent postinst, `debian/rules`, hello in [`server/Daemon.vala`](../../server/Daemon.vala) and [`agent/Connection.vala`](../../agent/Connection.vala), the machines grid in [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala), [`controller/store/Agent.vala`](../../controller/store/Agent.vala), and the text cell in [`controller/tab/Base.vala`](../../controller/tab/Base.vala).
- Observable outcome: the open machines list can keep the version text from the first paint after the agent has already sent a newer hello.

### Codebase observed behavior

- [`agent/Connection.vala`](../../agent/Connection.vala) sends `Argus.VERSION` on `RPC-Daemon.hello` after the socket opens.
- [`server/Daemon.vala`](../../server/Daemon.vala) writes that string onto the agent row when it differs, then broadcasts `event.agent` action `version`.

```vala
			if (ssl != null && ssl.user.id > 0 && version != null && version != "" &&
				ssl.user.version != version) {
				ssl.user.version = version;
				Argus.Shared.Agent.query(ssl.app.db).updateById(ssl.user);
```

- [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) reloads `Agent.list` on `event.agent`.
- [`controller/store/Agent.vala`](../../controller/store/Agent.vala) copies `version` onto the object already in the grid and does not emit `items_changed` for that row.
- [`controller/resources/columns/agent.csv`](../../controller/resources/columns/agent.csv) formats Version as `text`.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `text` cells set the label during bind and do not follow later property changes. Connected and Last connected do follow their properties.
- [`debian/argusrm-agent.postinst`](../../debian/argusrm-agent.postinst) restarts an enabled agent after upgrade. [`debian/rules`](../../debian/rules) passes `--no-start` for the agent unit, so the restart is that postinst, not debhelper.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✔️ Phase 1 — `controller/store/Agent.vala` `load`: replace the row when the version changes

**Why:** The Version cell paints its text when the row is bound. Copying `version` onto the same object leaves that text in place. Connected and last connected already follow their properties.

**Where:** `load`, the branch that updates an id already in the grid.

**Depends on:** none.

#### Remove

```vala
					var current = by_id.get(key);
					current.status = row.status;
					current.version = row.version;
					current.last_connected = row.last_connected;
					current.connected = row.connected;
```

#### Replace with

A different version swaps in the reply row and tells the grid that position changed. The same version still updates the live fields on the object already shown.

```vala
					var current = by_id.get(key);
					if (current.version != row.version) {
						var index = this.items_store.index_of(current);
						this.items_store.set(index, row);
						this.items_changed((uint) index, 1, 1);
						continue;
					}
					current.status = row.status;
					current.last_connected = row.last_connected;
					current.connected = row.connected;
```

### LLM

- 🚫 The shared column factory. A binding there special-cased the name column and set the label by hand. That is not where one machines-list field is refreshed.
- ✔️ [`controller/tab/Base.vala`](../../controller/tab/Base.vala) is back to the one-shot text label.
- ✔️ Phase 1 applied in [`controller/store/Agent.vala`](../../controller/store/Agent.vala).
- ℹ️ Slugs read before the edit: `temporary-variables`, `this-prefix`, `reducing-nesting`, `line-length-breaking`, `agent-compliance-gate`.
- 🚫 Treating the two-minute start as a failed restart. The service had started. The list was still showing the previous hello.
- ℹ️ Reconnect is easy to miss. `Agent.list` runs after the new socket is already in `by_id`, so Connected stays ticked. Last connected is hidden in [`controller/resources/columns/agent.csv`](../../controller/resources/columns/agent.csv).
- ℹ️ Quit and open the controller to read the stored version with the current build. A new string there means hello saved it and the open grid was stale. The same old string means the process that connected still sent the previous `Argus.VERSION`.
- ℹ️ No `build.ninja` in the tree, so this edit was not compiled here.
