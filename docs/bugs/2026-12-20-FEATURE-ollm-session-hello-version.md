# Use OLLMchat session hello for RPC version gates — pending OLLMchat release

**Status:** ⏳ Held until **OLLMchat v1.4.28** is tagged (Session.hello); Argus Phase 2 stays out of the current release.

### User decisions required

- 💩 Confirm this stays a **separate phase** from the Android review easy-wins report (filename `2026-12-20-ISSUE-android-review-easy-wins.md`) — no coupling in the same release unless you want both.
- 💩 **Server peer version:** Phase 2 below only covers the **controller client** (server daemon from hello). Rebuilding `heard` on the server from `Argus.Shared.Agent.user(request).version` / Unix `Argus.VERSION` stays until OLLMchat exposes the **caller** hello on `OLLMrpc.Transport.Connection` (or we add a small Argus helper that centralizes today’s logic). Say whether Phase 3 should wait for that library field or ship a shared `peer_from_request` helper first.

### User reported

- 🔷 Treat migration to OLLMchat’s stored hello daemon as its own phase, not mixed into the Android review work.
- 🔷 OLLMchat now keeps the daemon from the hello that runs during `connect`, so the version is reachable without Argus re-fetching it.
- 🔷 Replace the previous hacky version fetching with that library support.

### Success scenario

- After `OLLMrpc.Client.Session.connect` succeeds, callers read the **server** hello daemon from `session.hello` only — no second `RPC-Daemon.hello` on the management link.
- Compatibility branches that today use `live.greeted.compare(...)` still work, backed by `live.hello`.
- Unix-socket controller paths (CLI local register/deregister) also use `hello` after one connect, not a follow-up hello solely to copy the daemon.
- Argus builds against an OLLMchat revision that defines `OLLMrpc.Client.Session.hello`.
- Monitoring/task wire gating on the server is unchanged in behavior until an explicit follow-up (Phase 3) lands.

### Current behavior

- What you said
  - Spin this migration out as its own bug report and phase.
  - Hold Argus work until **OLLMchat** ships a release that includes `Session.hello` (changelog **1.4.28**; latest tag today **v1.4.27**).
- Observable outcome
  - No Argus code change; controller still uses `greeted` and the second management hello.

### Codebase observed behavior

- `OLLMchat/libocrpc/Client/Session.vala` (sibling checkout, staged change — not in this repo)
  - `finish_hello` assigns `this.hello` from the hello/resume reply (`OLLMrpc.Daemon` or empty daemon).
  - Property doc: empty until connect succeeds; `disconnect` leaves the last successful value.

```vala
public OLLMrpc.Daemon hello { get; protected set; default = new OLLMrpc.Daemon(); }
// …
this.hello = daemon;
```

- [`controller/Session.vala`](../../controller/Session.vala)
  - Overrides `connect` after `base.connect` issues **another** `RPC-Daemon.hello` because the comment says the library did not keep the daemon.
  - Stores the result on `greeted`.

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
- [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md) documents `Session.greeted.compare(Argus.VERSION, 3)` for 0.1.158 list enums.
- **Server — peer version for bin wire shape** (caller **controller** version, not server hello)
  - [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) builds `heard` from `Agent.user(request).version`, Unix socket `Argus.VERSION`, or pending controller connection + `argus-user`.
  - [`server/SQV/MonitorSummary.vala`](../../server/SQV/MonitorSummary.vala) same pattern for `assets()`.
  - [`server/SQT/Task.vala`](../../server/SQT/Task.vala) uses target agent row `version` for `wire.peer` before send.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Separate from Android layout phases. Apply after OLLMchat’s `Session.hello` is in the revision Argus links against.

### Phase 1 — OLLMchat dependency ⏳ (release gate)

- Land the `hello` property and `finish_hello` assignment in OLLMchat (on main; **v1.4.28** tag not cut yet).
- Bump Argus’s OLLMchat checkout / package path so controller builds see `OLLMrpc.Client.Session.hello`.
- Extend or run existing RPC client tests that assert `rpc.hello.version` after connect (`OLLMchat/tests/rpc/values-test.vala` already expects this).

### Phase 2 — Controller client (management session)

**Why:** One hello per dial; use the library’s stored **server** daemon.

#### `controller/Session.vala`

- Remove the post-`base.connect` second `RPC-Daemon.hello` and the `greeted` property.
- Delete the `connect` override if it only existed for the second hello (retry/`attempt` still pass the initial hello request into `connect` as today).
- Update class doc to point at `OLLMrpc.Client.Session.hello`.

#### Replace `greeted` with `hello`

| File | Change |
| ---- | ------ |
| [`controller/store/Agent.vala`](../../controller/store/Agent.vala) | `live.greeted` → `live.hello` |
| [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala) | same |
| [`controller/store/MachineGeneral.vala`](../../controller/store/MachineGeneral.vala) | same |
| [`controller/store/SystemInfo.vala`](../../controller/store/SystemInfo.vala) | same |
| [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) | same |
| [`controller/tab/column_renderer/TreeMachine.vala`](../../controller/tab/column_renderer/TreeMachine.vala) | same |

- Where `app.rpc` is a plain `OLLMrpc.Client.SocketSession` (CLI, local deregister), use `this.rpc.hello` after `connect.end` instead of any extra hello copy pattern left from older bootstrap code.

#### Docs in the same change

- [`CHANGELOG.md`](../../CHANGELOG.md) — note management link uses library `hello`, not `greeted` + second call.
- [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md) — rename references from `Session.greeted` to `Session.hello` (behavior unchanged).

**Verify:** desktop and Android reconnect; bootstrap first connect; CLI hello; task/agent list enums still trust server capability when `hello.compare(Argus.VERSION, 3) >= 0`.

### Phase 3 — Server `heard` / `peer` (follow-up, optional)

**Why:** `Session.hello` on the client is the **server** daemon. Server-side `peer.compare` gates need the **controller client** version. Today that is inferred from `Agent.user(request)`, cert fingerprint, or agent row version — not from OLLMchat.

- **If** OLLMchat adds a client hello daemon on `OLLMrpc.Transport.Connection` when `RPC-Daemon.hello` / `resume` succeeds, set `row.peer` / `wire.peer` from that instead of local `heard` blocks in MonitorCheck, MonitorSummary, and Task dispatch.
- **Else** add one Argus server helper (e.g. on `Argus.Shared.Agent` or next to `SslConnection`) that encodes today’s rules once; delete repeated `new OLLMrpc.Daemon() { version = … }` copies.

No RPC wire change for Phase 2. Phase 3 is refactor-only unless the library changes what the server stores on the connection.

### LLM

- ℹ️ User asked for a **separate phase** from the Android review easy-wins report — monitoring factual wire work can keep using server `heard` until Phase 3.
- ℹ️ The closed session-connection-check report required `greeted` on `Argus.Controller.Session` while the library dropped the daemon; Phase 2 supersedes that with `OLLMrpc.Client.Session.hello`.
- ℹ️ OLLMchat change is on main (`9acb2fcd` onward); Argus CI still resolves **`v1.4.27`** until **v1.4.28** is published.
- ℹ️ User holds Argus Phase 2 for the current release — title/status flag **pending OLLMchat release**.
- ℹ️ Argus workspace rule **E** applies to editing OLLMchat unless the user allows it in chat.
- 🚫 Do not link sibling bug files from this report (`.cursor/rules/bug-logs-no-cross-links.mdc`).