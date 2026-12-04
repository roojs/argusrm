# Machine detail: processes and listening ports (view-driven live sync)

**Status:** ⏳ opened — design only; no implementation

**Pointer:** `docs/bug-fix-process.md`, `docs/rpc-commands.md`, `docs/plans/1.1-implementation.md` (approved executables / sockets — later)

**Related:** 2026-11-16-FIXED-machine-additional-osquery-data.md — `uptime` and agent connection on **General**; **Storage** tab (startup `mounts`).

---

## Problem

- 🔷 **Processes** and **listening ports** are high-cardinality osquery tables. A one-shot startup sync would bloat the DB and still go stale quickly.
- 🔷 **Expected:** while a controller is actively viewing a machine’s **Processes** or **Listening ports** tab, the agent refreshes that table on an interval (order of **~60 seconds**), pushes to the server, and the controller reloads from `*.list(agent_id)`. When nobody is watching, the agent **stops** polling.
- 🔷 **Actual:** no schema, no RPC, no agent poll loop, no machine tabs.

ℹ️ **Approved vs new** (baseline inventory, sign-off UI) is product/security work on top of the same snapshots — likely one shared tab pair and one watch RPC with two table names. Defer comparison logic until live sync exists.

---

## Evidence

- 🚫 `processes` and `listening_ports` are not in `agent/OSQuery/Execute.vala` `send_startup()` or server `init_db`.
- ✔️ Today’s live-ish tables (`logged_in_users`, packages) use **agent-initiated** `OSQuery.sync` after local OS watches — there is **no** path for the **controller to ask the agent** to turn polling on or off (watch RPC is part of **this** bug’s proposed fix).
- ✔️ Server → agent notifications today: `agent.run`, `agent.send`, `agent.removed` (`agent/Application.vala` `notification`). Controller → server uses RPC; server → agent uses `connection.write(OLLMrpc.Notification)` (same pattern as tasks in `server/Command.vala`).
- ✔️ Controller refresh after server data changes is planned generically as `event.osquery` in 2026-11-14-CLOSED-package-status-cache-notification.md — these tabs should subscribe when implemented.

---

## Proposed fix (design sketch — confirm before code)

### 1. Controller ↔ server: watch session (new RPC)

- 💩 Example shape (names TBD): `OSQueryWatch.begin(agent_id, table_name, enable)` where `table_name` is `"Processes"` or `"ListeningPorts"` (Argus class names, not raw osquery strings).
- 🔷 **Enable** when the user opens the tab (or switches to it with that machine selected). **Disable** when the tab is hidden, the machine selection changes, or the machine detail pane closes.
- 🔷 Server maintains a **reference count** (or set of controller connection ids) per `(agent_id, table_name)` so two controllers viewing the same machine do not flap the agent off when one leaves.
- 💩 Optional: **one-shot refresh** RPC (`OSQueryWatch.refresh`) for an immediate pull when the tab opens, before the first interval tick.

### 2. Server ↔ agent: notification

- 💩 New notification method, e.g. `agent.osquery_watch`, arguments: `action` (`"start"` / `"stop"`), `table_name`, optional `interval_seconds` (default ~60).
- 🔷 Server sends **start** when refcount goes from 0 → 1; **stop** when it goes 1 → 0. Agent is disconnected: RPC fails or queues; UI shows last snapshot + connection state (see inventory bug — `agent.connected` on General).

### 3. Agent: interval poll while watched

- 🔷 Agent holds active watches in memory (lost on restart — server re-sends start on next controller RPC after reconnect).
- 🔷 On each tick for an active watch: `osqueryi` select → existing `sync_table` / `OSQuery.sync` for that class.
- 🚫 Do **not** add processes/ports to `send_startup()`.
- 💩 Debounce: skip tick if previous sync still running; coalesce back-to-back starts.

### 4. Server → controller: data ready

- 🔷 After successful `OSQuery.sync`, broadcast `event.osquery` with `agent_id` + table name (2026-11-14-CLOSED-package-status-cache-notification.md).
- 🔷 Processes / Listening ports tabs listen only while visible and matching `current_agent_id` (avoid reloading hidden tabs).

### 5. UI

- 🔷 Two machine detail tabs (order TBD): **Processes**, **Listening ports** — `Tab.Base` + column CSVs; filters and column visibility like Users/Interfaces.
- 🔷 Tab shows **Refreshing…** / relative “last updated” from row `updated_dt` or sync time.
- 🔷 Agent offline: show cached rows if any; label data as stale; disable watch RPC or no-op with clear empty state.

### 6. Schema & startup inventory

- 💩 Add `shared/OSQuery/Processes.vala`, `ListeningPorts.vala`, `init_db`, `list(agent_id)`, column subset (not every osquery column on v1).
- 🔷 Document RPC + notifications in `docs/rpc-commands.md` in the same change.
- 🔷 Update [4.0-data-types.md](../plans/4.0-data-types.md) when columns are chosen.

---

## Flow (reference)

```mermaid
sequenceDiagram
  participant C as Controller
  participant S as Server
  participant A as Agent

  C->>S: OSQueryWatch.begin(agent_id, Processes, enable=true)
  S->>A: agent.osquery_watch start Processes interval=60
  loop while refcount > 0
    A->>S: OSQuery.sync Processes
    S-->>C: event.osquery Processes agent_id
    C->>S: Processes.list(agent_id)
  end
  C->>S: OSQueryWatch.begin(agent_id, Processes, enable=false)
  S->>A: agent.osquery_watch stop Processes
```

---

## Next

- ⏳ Confirm RPC + notification names and default interval (~60s).
- ⏳ Confirm refcount rules when controller disconnects without a polite stop (server timeout clearing watch?).
- ⏳ Pick v1 columns and whether processes and ports share one watch helper on the agent.
- ⏳ Major-change checkpoint: new RPC + agent notification method (per `docs/bug-fix-process.md`).

---

## Phases

Sockets are later (phase 5 or so). Not planned in this pass. The listening-ports sketch above stays where it was.

The live process rows are not stored. No `processes` table, no `OSQuery.sync`, no `Processes.list`. Memory on the agent, the server, and the open tab, dropped when the last viewer leaves. The flow diagram above is the old stored loop.

### ✔️ Phase 1 — watching signal

The tab tells the server it is looking. The server tells the agent to start. The agent only keeps going when the reply to its list says so.

A controller that crashes, or forgets to turn the watch off, stops being counted. The server drops a watcher whose last signal is more than 2 minutes old. The agent is not left streaming.

```mermaid
sequenceDiagram
  participant C as Controller
  participant S as Server
  participant A as Agent

  C->>S: Process.watch(agent_id, true)
  S->>A: agent.osquery_watch start
  loop every 2 minutes while the tab is open
    C->>S: Process.watch(agent_id, true)
  end
  A->>S: process list
  S-->>A: keep sending, or stop
  C->>S: Process.watch(agent_id, false)
  S-->>A: stop, on the next list
```

- Enable when the Processes tab is shown for a machine. The same call is repeated every 2 minutes while that tab stays open. Disable when it is hidden, the machine changes, or the detail closes.
- The server remembers each controller that has asked, and the time of its last signal. Start the agent when the first fresh signal arrives. Stop when none are fresher than 2 minutes, or when the last one sends false.
- The agent sends the list (phase 2a is what is in that list). The server's reply is keep sending, or stop. Stop means drop the watch and do not poll again. A lost stop notification does not matter. The next list gets the same answer.
- No fresh watcher: the reply is stop, and the server drops its in-memory set.

`server/SQT/Process.vala`. One `Process` type. `watch` and `report` are on it. The row fields are on it. `watching` and `started` are not written on the wire. Phase 1 replies with no rows. Phase 2a puts the process rows on the same call.

```vala
public class Process : GLib.Object, OLLMrpc.Bin.Serializable {
	public Application app { get; private set; }
	private Gee.HashMap<int, Gee.HashMap<int, int>> watching;
	private Gee.HashMap<int, bool> started;

	public static void rpc_register() {
		OLLMrpc.Request.add_class(
			"Process", typeof(Process),
			"watch", "ib",
			"report", "");
	}

	public void watch(OLLMrpc.Request request, int agent_id, bool enable) {
		if (!Argus.Shared.Agent.is_a_controller(request)) {
			return;
		}
		var now = (int) (GLib.get_real_time() / 1000000);
		var caller = (Argus.Server.Net.SslConnection) request.connection;
		var controller_id = (int) caller.user.id;
		if (!this.watching.has_key(agent_id)) {
			this.watching.set(agent_id, new Gee.HashMap<int, int>());
		}
		var seen = this.watching.get(agent_id);
		if (!enable) {
			seen.unset(controller_id);
		}
		if (enable) {
			seen.set(controller_id, now);
		}
		var fresh = 0;
		var stale = new Gee.ArrayList<int>();
		foreach (var entry in seen.entries) {
			if (now - entry.value > 120) {
				stale.add(entry.key);
				continue;
			}
			fresh++;
		}
		foreach (var id in stale) {
			seen.unset(id);
		}
		if (fresh > 0 && !this.started.has_key(agent_id)) {
			var open = this.app.ssl_listen.by_id.get(agent_id);
			if (open != null) {
				open.write(new OLLMrpc.Notification() {
					method = "agent.osquery_watch",
					action = "start"
				});
				this.started.set(agent_id, true);
			}
		}
		if (fresh == 0) {
			this.started.unset(agent_id);
		}
		request.reply(new OLLMrpc.Response() {
			msg = "ok"
		});
	}

	public void report(OLLMrpc.Request request) {
		var connection = (Argus.Server.Net.SslConnection) request.connection;
		if (connection.user.is_controller || connection.user.id < 1) {
			request.reply(new OLLMrpc.Response() {
				error = new OLLMrpc.Error.INVALID_REQUEST("agent only")
			});
			return;
		}
		var agent_id = (int) connection.user.id;
		var now = (int) (GLib.get_real_time() / 1000000);
		var keep = false;
		if (this.watching.has_key(agent_id)) {
			foreach (var when in this.watching.get(agent_id).values) {
				if (now - when > 120) {
					continue;
				}
				keep = true;
				break;
			}
		}
		if (!keep) {
			this.started.unset(agent_id);
		}
		var response = new OLLMrpc.Response();
		response.msg = "stop";
		if (keep) {
			response.msg = "keep";
		}
		request.reply(response);
	}
}
```

`agent/Application.vala`, inside `notification`. Start begins a one-minute tick. The tick calls `Process.report`. A `stop` reply removes the tick. There is no stop notification.

```vala
case "agent.osquery_watch":
	if (notification.action != "start" || this.process_watch != 0) {
		return;
	}
	this.process_watch = GLib.Timeout.add_seconds(60, () => {
		var client = this.connection;
		if (client == null) {
			this.process_watch = 0;
			return false;
		}
		try {
			var response = client.call(new OLLMrpc.Request() {
				method = "Process.report"
			});
			if (response.error != null || response.msg != "keep") {
				this.process_watch = 0;
				return false;
			}
		} catch (GLib.Error e) {
			GLib.warning("%s", e.message);
			this.process_watch = 0;
			return false;
		}
		return true;
	});
	return;
```

The controller calls `Process.watch` directly. Shown: one call now, then the same call every 2 minutes. Hidden: remove that timeout and call with false. Phase 2b is the tab that does this. No wrapper around the call.

```vala
this.rpc.call.begin(new OLLMrpc.Request() {
	method = "Process.watch",
	args = OLLMrpc.args("ib", agent_id, true)
}, (obj, res) => {
	try {
		this.rpc.call.end(res);
	} catch (GLib.Error e) {
		GLib.warning("%s", e.message);
	}
});
this.process_watch = GLib.Timeout.add_seconds(120, () => {
	this.rpc.call.begin(new OLLMrpc.Request() {
		method = "Process.watch",
		args = OLLMrpc.args("ib", agent_id, true)
	}, (obj, res) => {
		try {
			this.rpc.call.end(res);
		} catch (GLib.Error e) {
			GLib.warning("%s", e.message);
		}
	});
	return true;
});
```

```vala
if (this.process_watch != 0) {
	GLib.Source.remove(this.process_watch);
	this.process_watch = 0;
}
this.rpc.call.begin(new OLLMrpc.Request() {
	method = "Process.watch",
	args = OLLMrpc.args("ib", agent_id, false)
}, (obj, res) => {
	try {
		this.rpc.call.end(res);
	} catch (GLib.Error e) {
		GLib.warning("%s", e.message);
	}
});
```

### Phase 2 — live process data

The row fields on `Argus.Server.SQT.Process`. Not a second type. No CPU percentage and no sample time. The controller works those out in phase 2b. `app`, `watching`, and `started` are not on the wire.

```vala
public class Process : GLib.Object, OLLMrpc.Bin.Serializable {
	public int pid { get; set; default = 0; }
	public int start_time { get; set; default = 0; }
	public string name { get; set; default = ""; }
	public string path { get; set; default = ""; }
	public int parent { get; set; default = 0; }
	public int uid { get; set; default = 0; }
	public string state { get; set; default = ""; }
	public int64 resident_size { get; set; default = 0; }
	public int64 total_size { get; set; default = 0; }
	public int64 user_time { get; set; default = 0; }
	public int64 system_time { get; set; default = 0; }
}
```

- Key is `pid` and `start_time`. A restart is a remove and an add.
- `path` is the executable. `cmdline` stays off the row.
- `resident_size` and `total_size` are bytes. `user_time` and `system_time` are cumulative CPU milliseconds since the process started.

```text
snapshot  first picture for a watcher, every current row
added     key present now, absent last poll
removed   key gone, pid and start_time only
updated   same key, and CPU time gained is at least 1% of one core
```

#### Phase 2a — agent and server relay

The agent polls osquery `processes` once a minute while the phase 1 watch is on. That interval can be tightened later. Osquery still returns a full result each poll. The diff starts at the agent.

- The agent keeps the last `user_time` and `system_time` it sent for that key. It sends the row again only when the CPU time gained since then is at least 1% of one core. Over the minute poll that is 600 ms. A smaller tick stays on the agent. On a 20 second sample of this machine, that cutoff was 18 processes out of 635.
- The server holds the current set in memory for the watchers and forwards `snapshot`, `added`, `removed`, and `updated` to those controllers only. The reply to the agent is still keep sending, or stop. This relay is the small part.

#### Phase 2b — UI

The Processes tab on the machine. It applies the four messages to the grid.

- The CPU percentage is the difference in `user_time` plus `system_time`, divided by the time since the controller last updated that row. That is `top`'s `%CPU`. One full core is 100%. The first picture has no previous totals, so there is no percentage yet.
- That percentage is the average across the poll. A spike that starts and ends between two polls is only there as its share of the whole gap. A shorter interval is how a peak gets seen.

### Phase 3 — tagging

Per machine, keyed by `path`. Not global.

- Uncategorised: question mark. Opens a dialog.
- Permitted: green. Not permitted: red.
- Two ticks on that dialog: permitted, not permitted.

### Later

- A log of processes that ran. Windows can watch process start. Linux polls and remembers last seen. That is stored. The live grid is not.
- Assets rollup of processes across machines. Windows and Linux as sub-tabs. A server is a search filter.
- Sockets.

---

## LLM notes

- 🚫 Do not ship full-table startup sync for these tables.
- 🚫 Do not plan sockets in this pass. Phase 5 or later. The listening-ports sketch above is left in place. Do not extend it.
- 🚫 Do not put user-facing notes after this section.
- ℹ️ Unix times are `(int) (GLib.get_real_time() / 1000000)`, as in `shared/SQT/Server.vala`. Do not store that clock as `int64`. Byte sizes and cumulative CPU milliseconds stay `int64` because they do not fit in `int`.
- ✔️ 2026-12-04 Phase 1: `server/SQT/Process.vala` (`Process.watch`, `Process.report`) and `agent/Application.vala` (`agent.osquery_watch`). The handler maps are skipped in `bin_write_prop`. The controller calls stay in this section until the Processes tab in phase 2b.
- ℹ️ `event.osquery` already exists in `server/OSQuery.vala` and broadcasts after a stored sync. Phase 2 does not use it.
- ℹ️ Windows `percent_processor_time` is a running total in 100-nanosecond ticks, not a 0–100 percent.
- ℹ️ Watch lifetime is the controller repeat every 2 minutes. Agent keeps polling only while the list reply says keep sending.
- ℹ️ No `cpu_percent` and no sample time on the wire. The controller subtracts the totals it already has and divides by the time since it last updated that row. An update is sent when CPU time gained since the last send is at least 1% of one core (600 ms on the 60 second poll).
- ℹ️ Process poll starts at 60 seconds. CPU percent is the average over that gap, so peaks inside the minute are diluted. Tighten the interval if that matters. Controller keepalive stays 2 minutes.