# Suppress agent connection status churn while app socket is flapping

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Rapid `event.agent` `connected`/`disconnected` for one certificate floods the controller and drives repeated list reloads.
- 🔷 When a machine’s app socket is **flapping**, the product should treat that as a distinct state: tell the **server**, stop treating every toggle as a fresh connection status, and **keep the last stable status** until flapping stops (on the order of **five minutes** hold, not millisecond flicker).
- 🔷 **Defer** publishing a connection status change for up to **30 seconds** (not minutes).
- 🔷 If the socket **opens or closes again** during that defer window, status becomes **flapping** — not after counting four (or any N) events.
- 🔷 Show flapping with **`weather-windy-symbolic`** (Adwaita windy weather), not ✔️/❌ flicker.

### Success scenario

- A single open/close on an agent app socket does not update grids or controllers until it has stayed that way for **30 seconds**, or the row shows **flapping** if it toggles sooner.
- While **flapping**, registers and tasks show **`weather-windy-symbolic`** (tooltip e.g. **Connection flapping**), not ✔️/❌ flicker, and `event.agent` does not spam `connected`/`disconnected` per toggle.
- After the socket is **stable for 30 seconds**, one update shows the real online or offline state.
- No controller flap detector and no multi-minute hold.

### Current behavior

- Repro
  - Single fingerprint alternates `connected` and `disconnected` about every **250–350 ms** on controller debug (see **Debugging**).
  - Register **Current** and **Tasks** still react to every `event.agent` (with store coalescing only while `busy`).
- Server
  - [`server/Net/SslListen.vala`](../../../server/Net/SslListen.vala) broadcasts `event.agent` `connected` (with fingerprint) on each app-socket accept for a known row.
  - [`server/Net/SslConnection.vala`](../../../server/Net/SslConnection.vala) broadcasts `event.agent` `disconnected` on each close.
- Lists
  - [`server/SQT/Agent.vala`](../../../server/SQT/Agent.vala) sets `Argus.Shared.Agent.connected` from `ssl_listen.by_id` on every `Agent.list`.
  - [`shared/Agent.vala`](../../../shared/Agent.vala) `display_connected` is **✔️** or **❌** from live `connected` only.
- Agent
  - [`agent/Connection.vala`](../../../agent/Connection.vala) calls `schedule_retry(true)` on socket close, so reconnect is **immediate** (tight flap loop).

### Codebase observed behavior

- [`controller/Session.vala`](../../../controller/Session.vala) temporary debug logs `event.agent` `action` and fingerprint (see open `2026-12-19-ISSUE-controller-agent-list-rpc-timeout.md` log).
- [`controller/store/Agent.vala`](../../../controller/store/Agent.vala) merges list replies onto existing row objects for `connected` / `last_connected`.
- [`controller/tab/Register/Current.vala`](../../../controller/tab/Register/Current.vala) and [`controller/tab/Tasks.vala`](../../../controller/tab/Tasks.vala) call `store.load()` on `event.agent` when mapped and not `busy`.
- No server or shared **flapping** display today.

### Debugging

#### Current debug output

- `~/.cache/argusrm/controller.log` — 2026-12-19 ~11:29, `--debug`.

```text
11:29:48.866135: Session.vala:86: action=connected fingerprint=ce817f8398295a2b161ec3a952be4282f53bbc8f0da01c02bb6f29fedf32a39b
11:29:49.016290: Session.vala:90: action=disconnected
11:29:49.366937: Session.vala:86: action=connected fingerprint=ce817f8398295a2b161ec3a952be4282f53bbc8f0da01c02bb6f29fedf32a39b
…same fingerprint, ~250–350 ms between paired connected/disconnected…
```

- Takeaway
  - One registered cert is flapping; not multiple machines.

#### Debug code added (remove when complete)

- None for this report (instrumentation lives on `2026-12-19-ISSUE-controller-agent-list-rpc-timeout.md`).

### Proposed fix

- **Defer rules (user):** 30 s before committing online/offline; second toggle during **`PENDING_*`** → **`ANNOUNCED_FLAPPING`** (one `event.agent` `flapping`) then **`FLAPPING_ONLINE`** or **`FLAPPING_OFFLINE`** (from which stable side the flap started); stable 30 s → commit **`ONLINE`**/**`OFFLINE`** from the live socket.
- **State machine:** one enum **`ConnectionStatus`** on cached rows — no **`link_deferring`**; **`notify_connection`** uses **`is_pending()`** / **`is_flapping()`** / **`is_stable()`** and enum transitions, not a long **`switch`**.
- **State:** cached **`Argus.Server.SQT.Agent`** rows in **`Application.connected_agents`** (all registered agents with defer state, not only live sockets); not SQLite.
- **Logic:** [`server/SQT/Agent.vala`](../../../server/SQT/Agent.vala) — one hook **`notify_connection`**; list/task overlays inline in existing `foreach` loops.
- **Hooks:** [`server/Net/SslListen.vala`](../../../server/Net/SslListen.vala) / [`SslConnection.vala`](../../../server/Net/SslConnection.vala) call the handler; no defer tables on the listener.
- **One field drives “connected”:** **`connection_status`** is authoritative on the server and in the controller store after merge. **`connected`** / **`agent_id_connected`** stay on the wire for older peers; list and **`all_targets`** set them from **`connection_status.wire_status().is_connected()`** when building each reply — not as a second cached truth.
- **Flapping subtype:** **`FLAPPING_ONLINE`** / **`FLAPPING_OFFLINE`** record which stable side the socket left before flap (pending-offline → online-side flap, pending-online → offline-side flap). **`is_connected()`** stays true for **`FLAPPING_ONLINE`** so the legacy **`connected`** bool does not chatter while the windy icon is shown on new grids.
- **Backward compatible**
  - **New server, old controller:** reply still includes **`connected`** (from **`is_connected()`**). **`connection_status`** on the wire may be **`FLAPPING_OFFLINE`**, **`FLAPPING_ONLINE`**, or collapsed **`FLAPPING`**; old controllers ignore the enum.
  - **Old server, new controller:** reply has **`connected`** / **`agent_id_connected`** only. Bin decode leaves **`connection_status`** at default **`OFFLINE`** on every row. Controllers must **not** trust that default (see **Old server — `connected` only** below).
  - **`connection_status`** and **`agent_id_connection_status`** are optional bin fields; omitting them on the wire must not break decode.

### Old server — `connected` only

An old server never sends **`connection_status`**. After bin decode each row looks like **`connection_status == OFFLINE`** and **`connected`** true or false. That is indistinguishable from a new server honestly reporting offline unless you use the hello version.

**Rule (controller):** this feature ships in the same release as the controller build, so gate on **`Argus.VERSION`** (depth 3), not a hard-coded string:

`live.greeted.compare(Argus.VERSION, 3) >= 0` → server was built with list **`connection_status`**; trust the enum on the row.

- **`greeted` older than `Argus.VERSION`:** **`ConnectionStatus.from_bool(row.connected, false)`** only (register merge and tasks apply). No client-side flapping; grids may flicker until the server is upgraded.
- **Otherwise:** use **`row.connection_status`**. Safety net only: if **`row.connected`** and **`!row.connection_status.is_connected()`**, promote with **`from_bool(row.connected, false)`**.

(If a server ever backported the RPC without bumping its hello version, add a named **`_SINCE`** constant like **`MachineGeneral.detail`** — not a **`???`** placeholder in the plan.)

Document the wire change in **`docs/rpc-upgrades.md`** with the **`CHANGELOG`** / **`meson.build`** version for that release.

Derive **`connected`** / **`agent_id_connected`** on the store object after status is fixed: **`current.connection_status.is_connected()`** so one field remains authoritative in the UI.

**Task targets:** **`controller/store/TaskTarget.vala`** replaces the whole list (no per-field merge). After **`Task.all_targets`** returns, run the same version branch on **each** row **`agent_id_connection_status`** / **`agent_id_connected`** before assigning **`items`**.

Edits below follow **`docs/guide-to-writing-plans.md`** (**Remove** / **Replace with** / **Add**).

## Phase 1 — `shared/ConnectionStatus.vala` (new)

**Why:** One enum for list wire values and UI.

**Where:** new file; add to [`shared/meson.build`](../../../shared/meson.build) `sources` next to `Agent.vala`.

#### Add — `shared/ConnectionStatus.vala`

```vala
namespace Argus.Shared
{
	/**
	 * Committed app-socket state on list rows.
	 *
	 * ''Agent.list'' and ''Task.all_targets'' set this on the server.
	 */
	public enum ConnectionStatus
	{
		OFFLINE,
		ONLINE,
		FLAPPING,
		PENDING_OFFLINE,
		PENDING_ONLINE,
		ANNOUNCED_FLAPPING,
		FLAPPING_OFFLINE,
		FLAPPING_ONLINE;

		/**
		 * True while grids should treat the machine as connected.
		 *
		 * ''OFFLINE''/''ONLINE'' are 0/1. Pending-offline and flapping-online
		 * still read as online (last stable side before flap).
		 */
		public bool is_connected()
		{
			return (int) this == 1 ||
				this == PENDING_OFFLINE ||
				this == FLAPPING_ONLINE;
		}

		/**
		 * True while the windy icon and flapping copy apply.
		 */
		public bool is_flapping()
		{
			return this == FLAPPING ||
				this == FLAPPING_OFFLINE ||
				this == FLAPPING_ONLINE ||
				this == ANNOUNCED_FLAPPING;
		}

		/**
		 * True during the 30 s defer before commit or flap.
		 */
		public bool is_pending()
		{
			return this == PENDING_OFFLINE || this == PENDING_ONLINE;
		}

		/**
		 * True when committed ''OFFLINE'' or ''ONLINE'' (not pending or flapping).
		 */
		public bool is_stable()
		{
			return this == OFFLINE || this == ONLINE;
		}

		/**
		 * Live socket → ''OFFLINE''/''ONLINE'' or ''PENDING_*'' only.
		 *
		 * @param live socket is up
		 * @param is_pending when true, returns pending pair; else stable pair
		 */
		public static ConnectionStatus from_bool(bool live, bool is_pending)
		{
			if (is_pending) {
				return live ? PENDING_ONLINE : PENDING_OFFLINE;
			}
			return live ? ONLINE : OFFLINE;
		}

		/**
		 * Pending → matching flapping subtype (call before overwriting status).
		 */
		public ConnectionStatus to_flapping()
		{
			return this == PENDING_OFFLINE ? FLAPPING_ONLINE : FLAPPING_OFFLINE;
		}

		/**
		 * Value sent on ''Agent.list'' / ''Task.all_targets'' wires.
		 */
		public ConnectionStatus wire_status()
		{
			switch (this) {
				case PENDING_OFFLINE:
					return ONLINE;
				case PENDING_ONLINE:
					return OFFLINE;
				case ANNOUNCED_FLAPPING:
					return FLAPPING;
				default:
					return this;
			}
		}

		/**
		 * Short text when status should override the task state column.
		 */
		public unowned string label()
		{
			switch (this) {
				case FLAPPING:
				case FLAPPING_OFFLINE:
				case FLAPPING_ONLINE:
				case ANNOUNCED_FLAPPING:
					return "Flapping";
				case OFFLINE:
				case PENDING_ONLINE:
					return "Offline";
				default:
					return "";
			}
		}

		/**
		 * Gtk icon for the register/tasks ''tick-connected'' column.
		 *
		 * Empty hides the cell. Pending states keep the last stable icon.
		 */
		public unowned string icon_name()
		{
			switch (this) {
				case ONLINE:
				case PENDING_OFFLINE:
					return "object-select-symbolic";
				case FLAPPING:
				case FLAPPING_OFFLINE:
				case FLAPPING_ONLINE:
				case ANNOUNCED_FLAPPING:
					return "weather-windy-symbolic";
				default:
					return "";
			}
		}
	}
}
```

## Phase 2 — `shared/Agent.vala` — row fields and display

**Why:** **`connection_status`** replaces live-socket **`connected`** as the server-side source of truth. **`connected`** remains a property so older controllers and joins (e.g. **MachineGeneral**) keep working.

**Where:** properties after `connected`; `construct`; `display_connected`.

#### Add — after `public bool connected { get; set; default = false; }`

```vala
		/**
		 * Committed link state for lists.
		 *
		 * {@link ConnectionStatus}. Server fills on list replies. Not a column.
		 */
		public ConnectionStatus connection_status {
			get; set; default = ConnectionStatus.OFFLINE;
		}
		/**
		 * ''GLib.Timeout'' id for the 30 s commit timer.
		 *
		 * Server cache only. Not sent on the wire.
		 */
		public uint defer_source { get; set; default = 0; }
```

#### Remove — `bin_write_prop`

```vala
		public override void bin_write_prop(
			OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			if (prop.name == "installed" || prop.name.has_prefix("display-")) {
				return;
			}
			this.bin_default_write_prop(ctx, prop);
		}
```

#### Replace with

```vala
		public override void bin_write_prop(
			OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			if (prop.name == "installed" || prop.name.has_prefix("display-")) {
				return;
			}
			if (prop.name == "defer-source") {
				return;
			}
			this.bin_default_write_prop(ctx, prop);
		}
```

#### Remove

```vala
		construct {
			this.notify["status"].connect(() => {
				this.notify_property("display-registered");
			});
			this.notify["last-connected"].connect(() => {
				this.notify_property("display-last");
			});
			this.notify["connected"].connect(() => {
				this.notify_property("display-connected");
			});
		}
```

#### Replace with

```vala
		construct {
			this.notify["status"].connect(() => {
				this.notify_property("display-registered");
			});
			this.notify["last-connected"].connect(() => {
				this.notify_property("display-last");
			});
			this.notify["connected"].connect(() => {
				this.notify_property("display-connected");
			});
			this.notify["connection-status"].connect(() => {
				this.notify_property("connected");
				this.notify_property("display-connected");
			});
		}
```

#### Remove

```vala
		public string display_connected {
			owned get {
				if (this.connected) {
					return "✔️";
				}
				return "❌";
			}
		}
```

#### Replace with

```vala
		public string display_connected {
			owned get {
				if (this.connection_status.is_flapping()) {
					return "";
				}
				return this.connection_status.is_connected() ? "✔️" : "❌";
			}
		}
```

## Phase 3 — `shared/SQT/TaskTarget.vala`

**Why:** Same **`connection_status`** / derived **`agent_id_connected`** split as **Agent**.

**Where:** property after `agent_id_connected`; `construct`; `display_state`.

#### Add — after `public bool agent_id_connected { get; set; default = false; }`

```vala
		/**
		 * Same as {@link Argus.Shared.Agent.connection_status} for this target’s agent.
		 */
		public ConnectionStatus agent_id_connection_status {
			get; set; default = ConnectionStatus.OFFLINE;
		}
```

#### Add — inside `construct { }` before closing `}`

```vala
			this.notify["agent-id-connection-status"].connect(() => {
				this.notify_property("agent-id-connected");
				this.notify_property("display-state");
			});
```

#### Remove

```vala
				if (this.task_id_is_draft) {
					return "Draft";
				}
				if (!this.agent_id_connected) {
					return "Offline";
				}
```

#### Replace with

```vala
				if (this.task_id_is_draft) {
					return "Draft";
				}
				var link_label = this.agent_id_connection_status.label();
				if (link_label != "") {
					return link_label;
				}
				if (!this.agent_id_connection_status.is_connected()) {
					return "Offline";
				}
```

## Phase 4 — `server/Application.vala` — row cache

**Why:** Cached `Argus.Server.SQT.Agent` rows survive socket reconnects; listener stays thin.

**Where:** fields after `public Net.SslListen ssl_listen { get; private set; }`; initialise in constructor.

#### Add — after `ssl_listen` property

```vala
		/**
		 * Registered agents with in-memory connection state (defer / flapping).
		 *
		 * Key is ''agent.id''. Values are {@link SQT.Agent} instances, not DB handles.
		 */
		internal Gee.HashMap<int, SQT.Agent> connected_agents {
			get; set; default = new Gee.HashMap<int, SQT.Agent>();
		}
```

(Defer timer ids live on each cached row as **`defer_source`**, not a second map.)

## Phase 5 — `server/SQT/Agent.vala` — defer + list fill

**Why:** All toggle/timer/broadcast rules live with the fleet RPC class.

**Where:** end of class (before closing `}`); `list` overlay loop.

#### Add — one hook on `Argus.Server.SQT.Agent` (before class `}`)

Socket hooks call only this. It loads or reuses `Application.connected_agents`, advances **`connection_status`** by case, and sends `event.agent` when entering **`ANNOUNCED_FLAPPING`** or when a 30 s timer commits **`ONLINE`**/**`OFFLINE`**. **`@return`** `false` while the legacy immediate `connected`/`disconnected` from the hook must be skipped.

```vala
		internal bool notify_connection(int agent_id, bool live_online)
		{
			if (agent_id < 1) {
				return false;
			}
			var row = this.app.connected_agents.get(agent_id);
			if (row == null) {
				var rows = new Gee.ArrayList<Agent>();
				var int_binds = new Gee.HashMap<string, int>();
				var text_binds = new Gee.HashMap<string, string>();
				int_binds.set("id", agent_id);
				Agent.query(this.app.db).selectWhere(
					"WHERE id = $id", int_binds, text_binds, rows);
				if (rows.size < 1) {
					return false;
				}
				row = rows.get(0);
				this.app.connected_agents.set(agent_id, row);
			}
			if (row.defer_source != 0) {
				GLib.Source.remove(row.defer_source);
				row.defer_source = 0;
			}
			var status = row.connection_status;
			if (status.is_pending()) {
				row.connection_status = ConnectionStatus.ANNOUNCED_FLAPPING;
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.agent",
					action = "flapping"
				});
				row.connection_status = status.to_flapping();
			} else if (status.is_stable()) {
				row.connection_status = ConnectionStatus.from_bool(live_online, true);
			}
			row.defer_source = GLib.Timeout.add_seconds(30, () => {
				row.defer_source = 0;
				var link = this.app.ssl_listen.by_id.get(agent_id);
				var live = link != null && link.running;
				row.connection_status = ConnectionStatus.from_bool(live, false);
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.agent",
					action = live ? "connected" : "disconnected"
				});
				return false;
			});
			return false;
		}
```

#### Remove — `list` overlay loop

```vala
			foreach (var row in rows) {
				var open = this.app.ssl_listen.by_id.get((int) row.id);
				row.connected = open != null && open.running;
			}
```

#### Replace with — same `list` loop (inline overlay, no extra helpers)

```vala
			foreach (var row in rows) {
				var tracked = this.app.connected_agents.get((int) row.id);
				if (tracked != null) {
					row.connection_status = tracked.connection_status.wire_status();
				} else {
					var link = this.app.ssl_listen.by_id.get((int) row.id);
					var live = link != null && link.running;
					row.connection_status = ConnectionStatus.from_bool(live, false);
				}
				row.connected = row.connection_status.is_connected();
			}
```

## Phase 6 — `server/Net/SslListen.vala` — connect broadcast hook

**Why:** Delegate to fleet handler; do not add listener state.

**Where:** known-agent `event.agent` `connected` broadcast inside `listen` accept handler.

#### Remove

```vala
						this.app.broadcast(new OLLMrpc.Notification() {
							method = "event.agent",
							action = "connected",
							args = OLLMrpc.args("s", fingerprint)
						});
```

#### Replace with

```vala
						var agent_rpc = new Argus.Server.SQT.Agent.for_rpc(this.app);
						var agent_id = (int) rpc.user.id;
						if (agent_rpc.notify_connection(agent_id, true)) {
							this.app.broadcast(new OLLMrpc.Notification() {
								method = "event.agent",
								action = "connected",
								args = OLLMrpc.args("s", fingerprint)
							});
						}
```

## Phase 7 — `server/Net/SslConnection.vala` — disconnect broadcast hook

**Where:** `stop`, `if (tell)` block that broadcasts `disconnected`.

#### Remove

```vala
			if (tell) {
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.agent",
					action = "disconnected"
				});
			}
```

#### Replace with

```vala
			if (tell) {
				var agent_rpc = new Argus.Server.SQT.Agent.for_rpc(this.app);
				var send_disconnect = true;
				if (!controller) {
					send_disconnect = agent_rpc.notify_connection((int) user_id, false);
				}
				if (send_disconnect) {
					this.app.broadcast(new OLLMrpc.Notification() {
						method = "event.agent",
						action = "disconnected"
					});
				}
			}
```

## Phase 8 — `server/SQT/Task.vala` — `all_targets`

**Where:** overlay loop after SQL `foreach (var row in rows)`.

#### Remove

```vala
			// overlay if they are connected
			foreach (var row in rows) {
				row.agent_id_connected = false;
				if (!this.app.ssl_listen.by_id.has_key((int) row.agent_id)) {
					continue;
				}
				row.agent_id_connected = this.app.ssl_listen.by_id.get((int) row.agent_id).running;
			}
```

#### Replace with

```vala
			foreach (var row in rows) {
				var tracked = this.app.connected_agents.get((int) row.agent_id);
				if (tracked != null) {
					row.agent_id_connection_status = tracked.connection_status.wire_status();
				} else {
					var link = this.app.ssl_listen.by_id.get((int) row.agent_id);
					var live = link != null && link.running;
					row.agent_id_connection_status = ConnectionStatus.from_bool(live, false);
				}
				row.agent_id_connected = row.agent_id_connection_status.is_connected();
			}
```

## Phase 9 — Controller UI

### 9a — `controller/resources/columns/agent.csv`

#### Remove

```text
Connected,connected,ON,64,tick-connected,ON
```

#### Replace with

```text
Connected,connection-status,ON,64,tick-connected,ON
```

(Apply the same line change in [`agent.narrow.csv`](../../../controller/resources/columns/agent.narrow.csv).)

### 9b — `controller/resources/columns/task_targets.csv`

#### Remove

```text
Connected,agent-id-connected,ON,36,tick-connected,ON
```

#### Replace with

```text
Connected,agent-id-connection-status,ON,36,tick-connected,ON
```

### 9c — `controller/tab/Base.vala` — `tick-connected`

**Why:** CSV columns bind **`connection-status`** / **`agent-id-connection-status`** (enum), not **`connected`** (bool). The transform always receives **`ConnectionStatus`**; no **`holds`** guard (that was only for the old bool column).

#### Remove

```vala
					case "tick-connected":
						var connected_tick = (Gtk.Image) item.child;
						item.child.set_data("argus-column-binding",
							((GLib.Object) row).bind_property(
								lookup, connected_tick, "icon-name",
								GLib.BindingFlags.SYNC_CREATE,
								(binding, from_value, ref to_value) => {
									var on = from_value.holds(typeof(bool)) &&
										from_value.get_boolean();
									connected_tick.icon_name = on ?
										"object-select-symbolic" : null;
									connected_tick.visible = on;
									return false;
								}));
						break;
```

#### Replace with

```vala
					case "tick-connected":
						var connected_tick = (Gtk.Image) item.child;
						connected_tick.tooltip_text = null;
						item.child.set_data("argus-column-binding",
							((GLib.Object) row).bind_property(
								lookup, connected_tick, "icon-name",
								GLib.BindingFlags.SYNC_CREATE,
								(binding, from_value, ref to_value) => {
									var status = (Argus.Shared.ConnectionStatus) from_value.get_enum();
									var icon = status.icon_name();
									connected_tick.icon_name = icon;
									connected_tick.visible = icon != "";
									if (status.is_flapping()) {
										connected_tick.tooltip_text = "Connection flapping";
									}
									return false;
								}));
						break;
```

### 9d — `controller/store/Agent.vala` — merge list reply

#### Remove

```vala
					current.status = row.status;
					current.last_connected = row.last_connected;
					current.connected = row.connected;
```

#### Replace with

```vala
					current.status = row.status;
					current.last_connected = row.last_connected;
					var live = this.app.rpc as Argus.Controller.Session;
					var speaks = live != null &&
						live.greeted.compare(Argus.VERSION, 3) >= 0;
					if (!speaks) {
						current.connection_status =
							ConnectionStatus.from_bool(row.connected, false);
					} else {
						current.connection_status = row.connection_status;
						if (row.connected &&
							!current.connection_status.is_connected()) {
							current.connection_status =
								ConnectionStatus.from_bool(row.connected, false);
						}
					}
					current.connected = current.connection_status.is_connected();
```

### 9e — `controller/store/TaskTarget.vala` — after `all_targets` reply

**Why:** Task store replaces the list in one step; same old-server rule as **9d**.

#### Remove

```vala
				this.items = (Gee.ArrayList<Argus.Shared.SQT.TaskTarget>) response.retval.get_object();
				this.finish_load();
```

#### Replace with

```vala
				var listed = (Gee.ArrayList<Argus.Shared.SQT.TaskTarget>) response.retval.get_object();
				var live = this.app.rpc as Argus.Controller.Session;
				var speaks = live != null &&
					live.greeted.compare(Argus.VERSION, 3) >= 0;
				foreach (var row in listed) {
					if (!speaks) {
						row.agent_id_connection_status =
							ConnectionStatus.from_bool(row.agent_id_connected, false);
					} else if (row.agent_id_connected &&
						!row.agent_id_connection_status.is_connected()) {
						row.agent_id_connection_status =
							ConnectionStatus.from_bool(row.agent_id_connected, false);
					}
					row.agent_id_connected = row.agent_id_connection_status.is_connected();
				}
				this.items = listed;
				this.finish_load();
```

## Phase 10 — RPC docs

**Where:** [`docs/rpc-commands.md`](../../../docs/rpc-commands.md), [`docs/rpc-upgrades.md`](../../../docs/rpc-upgrades.md).

#### Add — `event.agent` notification (after existing actions)

- Action `flapping`: entering **`ANNOUNCED_FLAPPING`** (second toggle while **`PENDING_*`**). No arguments.

#### Add — `Agent.list` reply row

- Property `connection_status` (`int` enum): **`OFFLINE`**, **`ONLINE`**, **`FLAPPING`** (legacy collapsed), **`FLAPPING_OFFLINE`**, **`FLAPPING_ONLINE`** on the wire; **`PENDING_*`** never sent (`wire_status()` in `list` / `all_targets`).
- Property `connected` (`bool`): still sent every reply. New server sets **`connected`** from **`connection_status.wire_status().is_connected()`** so old controllers need not read the enum.

#### Add — `Task.all_targets` reply row

- Same pair: optional **`agent_id_connection_status`**; **`agent_id_connected`** derived on the server when building the reply.

#### Add — `docs/rpc-upgrades.md` entry (version TBD)

- **`Agent.list`** / **`Task.all_targets`** gain optional **`connection_status`** / **`agent_id_connection_status`**. A controller older than this change ignores unknown bin fields and keeps using **`connected`** / **`agent_id_connected`**.
- A server older than this change omits the enum fields. A new controller uses **`greeted.compare(Argus.VERSION, 3)`** and **`from_bool(…, false)`** on the legacy bool — not the decoded default enum (Phase **9d** / **9e**).
- Agents do not call these lists.

#### Not in scope

- Root cause of ~300 ms agent reconnect ([`agent/Connection.vala`](../../../agent/Connection.vala)) — separate ISSUE.

### LLM

- Related symptom: `2026-12-19-ISSUE-controller-agent-list-rpc-timeout.md`
- User rejected event-count trip (e.g. four open/close) and multi-minute hold; **30 s** defer + **any** second toggle → **flapping**.
- 🚫 Controller → server flap RPC in this feature.
- ℹ️ Implementation may use a `GLib.Timeout` per agent id for commit_deadline; cancel/restart on each toggle while pending.
- ℹ️ Flapping icon locked: **`weather-windy-symbolic`** (user 2026-12-19).
- ℹ️ Use **`ConnectionStatus`** enum — no `CONNECTION_*` int constants (user 2026-12-19).
- ℹ️ **`ConnectionStatus`**: **`from_bool(live, is_pending)`** and **`to_flapping()`**; stable **OFFLINE**/**ONLINE** stay **0**/**1**.
- 🚫 No **`private const`** (or other constants) in proposed code unless the user asks.
- 🚫 Method names **`note_*`** — reads like notation; hook is **`notify_connection`** (user 2026-12-19).
- ℹ️ **`server/SQT/Agent.vala`**: one hook **`notify_connection`** only; list/task overlays inline — no extra fleet helpers.
- ℹ️ Flap flow: **`PENDING_OFFLINE`** → **`FLAPPING_ONLINE`**, **`PENDING_ONLINE`** → **`FLAPPING_OFFLINE`** (after one **`ANNOUNCED_FLAPPING`** / `event.agent`); bare **`FLAPPING`** is wire/legacy decode only (user 2026-12-19).
- ℹ️ Old-server bool → enum: **`from_bool(connected, false)`** only; no wrapper method (user 2026-12-19).
- ℹ️ **`Gee.HashMap.get`** + null test on the row; do not **`has_key`** then **`get`** (user 2026-12-19). Same for **`ssl_listen.by_id.get`** and the open connection.
- ℹ️ Server cache map: **`Application.connected_agents`**; defer timer **`defer_source`** on the row (user 2026-12-19).
- ✅ User asked to close today's applied bugs. The report already had **Status:** ✅ and still sat in `docs/bugs/`.