# Use OLLMchat session hello for RPC version gates

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 Treat migration to OLLMchat’s stored hello daemon as its own phase, not mixed into the Android review work.
- 🔷 OLLMchat now keeps the daemon from the hello that runs during `connect`, so the version is reachable without Argus re-fetching it.
- 🔷 Replace the previous hacky version fetching with that library support.
- 🔷 The RPC library is about to be released, so do the hello bug now.

### Success scenario

- After `OLLMrpc.Client.Session.connect` succeeds, callers read the **server** hello daemon from `session.hello` only — no second `RPC-Daemon.hello` on the management link.
- Compatibility branches that today use `live.greeted.compare(...)` still work, backed by `live.hello`.
- Unix-socket controller paths (CLI local register/deregister) also use `hello` after one connect, not a follow-up hello solely to copy the daemon.
- Argus builds against an OLLMchat revision that defines `OLLMrpc.Client.Session.hello`.
- Monitoring/task wire gating on the server is unchanged in behavior until an explicit follow-up (Phase 3) lands.
- `controller-cli-hello` still proves a current controller connect, and still proves an agent hello reply is a version string.

### Current behavior

- What you said
  - The RPC library is about to be released, so do the hello bug now.
- Observable outcome
  - Phase 2 is in the tree. Callers read `live.hello`. `Argus.Controller.Session` no longer sends a second hello.
  - `meson test -C build controller-cli-hello --print-errorlogs` passes.
  - The installed `/usr/bin/argusrm-controller` is still the previous build until that binary is replaced.

### Codebase observed behavior

- Installed `libocrpc` already exports `oll_mrpc_client_session_get_hello`. `/usr/share/vala/vapi/ocrpc.vapi` has `public OLLMrpc.Daemon hello`.
- OLLMchat `v1.4.28` is tagged. `finish_hello` stores `this.hello` and no longer copies a string retval.
- [`controller/Session.vala`](../../controller/Session.vala) overrides `connect` after `base.connect` and issues another `RPC-Daemon.hello` because the comment says the library did not keep the daemon. It stores the result on `greeted`.

```vala
 * The library hello does not hand the daemon back.
 * This asks again and keeps it on {@link greeted}.
```

- Call sites that read `greeted` for **server** version / capability gates
  - [`controller/store/Agent.vala`](../../controller/store/Agent.vala)
  - [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala)
  - [`controller/store/MachineGeneral.vala`](../../controller/store/MachineGeneral.vala)
  - [`controller/store/SystemInfo.vala`](../../controller/store/SystemInfo.vala)
  - [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala)
  - [`controller/tab/column_renderer/TreeMachine.vala`](../../controller/tab/column_renderer/TreeMachine.vala)
- [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md) documents `Session.greeted.compare("0.1.158", 3)` for 0.1.158 list enums.
- [`tests/controller-cli-hello.vala`](../../tests/controller-cli-hello.vala) uses `SocketSession.connect` for `argus-agent` and for controller `0.1.147`. Those hellos still return a version string. The installed library leaves `hello.version` at `0.0.0` for a string retval, so connect fails.
- [`agent/Connection.vala`](../../agent/Connection.vala) does not use `Session.connect`. It calls `RPC-Daemon.hello` and reads `get_string`. That path stays valid while [`server/Daemon.vala`](../../server/Daemon.vala) still returns `s` to `argus-agent`.
- **Server — peer version for bin wire shape** (caller **controller** version, not server hello)
  - [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) builds `heard` from `Agent.user(request).version`, Unix socket `Argus.VERSION`, or pending controller connection + `argus-user`.
  - [`server/SQV/MonitorSummary.vala`](../../server/SQV/MonitorSummary.vala) same pattern for `assets()`.
  - [`server/SQT/Task.vala`](../../server/SQT/Task.vala) uses target agent row `version` for `wire.peer` before send.

### Debugging

#### Current debug output

- `/var/log/argusrm/server.log` — controller management open on 2026-12-23
  ```
  22:04:02.634057: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=1 method=RPC-Daemon.resume conn=0x55a9b46d5eb0
  22:04:02.667291: G_LOG_LEVEL_DEBUG : Daemon.vala:135: resume argus-controller 1 0.1.158
  22:04:02.670011: G_LOG_LEVEL_DEBUG : Connection.vala:415: recv id=2 method=RPC-Daemon.hello conn=0x55a9b46d5eb0
  22:04:02.670558: G_LOG_LEVEL_DEBUG : Daemon.vala:71: hello argus-controller 1 0.1.158
  ```
  - Library resume already completed. The next call on that socket is the controller’s second hello.

- `meson test -C build controller-cli-hello --print-errorlogs` — 2026-12-23
  ```
  ok controller hello

  ** (process:66053): CRITICAL **: 22:48:11.535: Session.vala:295: hello version id=1: The server is 0.0.0. This client is 0.1.158.
  fail argus-agent 0.1.158: The server is 0.0.0. This client is 0.1.158.
  ```
  - Current controller `Session.connect` succeeds against the object reply.
  - Agent `Session.connect` fails because the library no longer reads the string retval.

#### Debug code added (remove when complete)

None.

### Proposed fix

Phase 3 stays a follow-up. This change is the controller client plus the CLI hello test that already fails against the library being released.

### ✔️ Phase 1 — OLLMchat dependency

- `v1.4.28` is tagged and includes `Session.hello`.
- This machine’s installed library already has `get_hello`. Apt still lists `1.4.27`; the files on disk are the newer library.
- No Argus pin file change. Desktop builds use the installed `ocrpc`.

### ✔️ Phase 2 — Controller client (management session)

**Why:** One hello per dial; use the library’s stored **server** daemon.

#### [`controller/Session.vala`](../../controller/Session.vala)

#### Replace with

```vala
	 * paints. {@link OLLMrpc.Client.Session.hello} is the hello
	 * daemon from the last {@link connect}.
```

#### Remove

```vala
		/**
		 * Daemon from the hello that followed the last
		 * successful {@link connect}.
		 *
		 * Empty until that hello returns a daemon.
		 */
		public OLLMrpc.Daemon greeted { get; set; default = new OLLMrpc.Daemon(); }
```

#### Remove

```vala
		/**
		 * Open the link and store the hello daemon.
		 *
		 * The library hello does not hand the daemon back.
		 * This asks again and keeps it on {@link greeted}.
		 * Bootstrap and both windows drop their own copies
		 * of that second ask.
		 *
		 * @param hello_request the first hello
		 * @param boot ignored on this TCP session
		 * @return true when the library hello succeeded
		 */
		public override async bool connect(
			OLLMrpc.Request hello_request,
			OLLMrpc.ClientBoot? boot = null
		) {
			var opened = yield base.connect(hello_request, boot);
			if (!opened) {
				return false;
			}
			OLLMrpc.Response response;
			try {
				response = yield this.call(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				});
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return true;
			}
			if (response.error != null) {
				return true;
			}
			if (!response.retval.holds(typeof(OLLMrpc.Daemon))) {
				return true;
			}
			this.greeted = (OLLMrpc.Daemon) response.retval.get_object();
			return true;
		}

```

#### Replace with

```vala
		 * {@link connect} stores {@link OLLMrpc.Client.Session.hello}.
```

#### Replace `greeted` with `hello`

| File | Change |
| ---- | ------ |
| [`controller/store/Agent.vala`](../../controller/store/Agent.vala) | `live.greeted` → `live.hello` |
| [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala) | same |
| [`controller/store/MachineGeneral.vala`](../../controller/store/MachineGeneral.vala) | same |
| [`controller/store/SystemInfo.vala`](../../controller/store/SystemInfo.vala) | same |
| [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) | same |
| [`controller/tab/column_renderer/TreeMachine.vala`](../../controller/tab/column_renderer/TreeMachine.vala) | same |

- CLI and local deregister already stop after one `connect`. They do not copy a second hello. After this change they can read `this.rpc.hello` if a later caller needs the daemon.

#### [`tests/controller-cli-hello.vala`](../../tests/controller-cli-hello.vala)

- Current controller connect stays on `SocketSession.connect`. After it opens, require `rpc.hello.version == Argus.VERSION`.
- Agent and `0.1.147` controller hellos still return a string. Send those as a raw Unix `RPC-Daemon.hello` and read `get_string`, the same way the agent does. Do not use `Session.connect` for a string retval.

#### Docs in the same change

- [`CHANGELOG.md`](../../CHANGELOG.md) — note management link uses library `hello`, not `greeted` + second call.
- [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md) — rename references from `Session.greeted` to `Session.hello` (behavior unchanged).

**Verify:** `ninja -C build controller/argusrm-controller tests/argus-controller-cli-hello`; `meson test -C build controller-cli-hello --print-errorlogs`; desktop reconnect; task/agent list enums still trust server capability when `hello.compare(Argus.VERSION, 3) >= 0`.

### Phase 3 — Server `heard` / `peer` (follow-up, optional)

**Why:** `Session.hello` on the client is the **server** daemon. Server-side `peer.compare` gates need the **controller client** version. Today that is inferred from `Agent.user(request)`, cert fingerprint, or agent row version — not from OLLMchat.

- **If** OLLMchat adds a client hello daemon on `OLLMrpc.Transport.Connection` when `RPC-Daemon.hello` / `resume` succeeds, set `row.peer` / `wire.peer` from that instead of local `heard` blocks in MonitorCheck, MonitorSummary, and Task dispatch.
- **Else** add one Argus server helper (e.g. on `Argus.Shared.Agent` or next to `SslConnection`) that encodes today’s rules once; delete repeated `new OLLMrpc.Daemon() { version = … }` copies.

No RPC wire change for Phase 2. Phase 3 is refactor-only unless the library changes what the server stores on the connection.

### LLM

- ℹ️ User unblocked this report because the RPC library is about to be released. `v1.4.28` is already tagged.
- ℹ️ Phase 2 is the controller `greeted` migration. Phase 3 stays optional and is not in this apply.
- ℹ️ Agent management hello stays a raw call plus `get_string`. Library `Session.connect` is not on that path.
- ℹ️ Firewall hello already returns an `OLLMrpc.Daemon`, so `server/Application.vala` `Session.connect` still works after the library dropped string retval.
- ℹ️ Windows tray `AgentService.hello` returns no retval. `finish_hello` keeps the default daemon `0.0.0`. Tray hello args have no version, so client version stays `0.0.0` and compare matches.
- ℹ️ CLI and local deregister do not copy a second hello today.
- 🚫 Do not change `server/Daemon.vala` agent string replies in this report. Shipped agents still read `get_string`.
- ✔️ 2026-12-23: Phase 2 applied. `ninja -C build` succeeded. `controller-cli-hello` passed.
- ⏳ Desktop reconnect and list enums on a running window still need a controller started from `build/controller/argusrm-controller`.
- 🚫 Do not link sibling bug files from this report.
- `docs/bug-fix-process.md`
- `controller/Session.vala`
- `docs/rpc-upgrades.md`
- `docs/rpc-commands.md`
- `tests/controller-cli-hello.vala`
