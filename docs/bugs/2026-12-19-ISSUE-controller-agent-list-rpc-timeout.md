# Controller aborts on Agent.list RPC timeout under debug-critical

**Status:** 🔷 open (controller refresh coalescing in progress)

### User decisions required

None.

### User reported

- 🔷 While debugging the controller under gdb, the process aborted during normal use.
- 🔷 Log line: `Session.vala:334: RPC failed Agent.list id=667: call timed out`
- 🔷 Followed by `Application.vala:399: Critical warning` and SIGABRT on the main thread inside `g_application_run`.

### Success scenario

- A management RPC that times out or fails is reported to the UI (toast or store `failed`) and the controller keeps running.
- `--debug-critical` still aborts on genuine programming errors; an expected transport timeout on a listed RPC call is not one of them unless explicitly chosen.
- Refreshes driven by `event.agent` do not enqueue unbounded `Agent.list` and `Task.all_targets` traffic while agents connect or disconnect.

### Current behavior

- `Agent.list` (request id 667) did not complete within the session call timeout (~5 seconds).
- `OLLMrpc` logs the failure with `GLib.critical` in `complete_pending`.
- With `--debug-critical`, the controller log handler turns that critical line into `GLib.error` and the process aborts.
- Without `--debug-critical`, the same timeout should surface as an RPC error to callers (for example `Argus.Controller.Store.Agent.failed`) rather than SIGABRT.

Evidence from `~/.cache/argusrm/controller.log` on 2026-12-19 ~10:13 local:

```text
10:13:35.222968: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=667 method=Agent.list
10:13:35.224135: G_LOG_LEVEL_DEBUG : Session.vala:448: notification method=event.agent object_type=
10:13:40.228968: G_LOG_LEVEL_WARNING : TlsSession.vala:286: Socket I/O timed out
```

Immediately before id 667, the same session alternated `Task.all_targets` and `Agent.list` about every 200–300 ms (ids 638–666 all received replies). No `replied id=667` line appears before the socket timeout.

Controller gdb backtrace (trimmed), main thread:

```text
g_log → argus_controller_application_debug_log (Application.vala:399)
oll_mrpc_client_session_complete_pending (Session.vala:334)
oll_mrpc_client_tls_session_real_send_head_co (TlsSession.vala:308)
g_main_context_iteration → g_application_run
```

`/var/log/argusrm/server.log` on this host contained only startup lines (~10:06) and did not show TLS app-socket handling at 10:13, so server-side correlation for id 667 was not captured in that file.

### Codebase observed behavior

- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) constructs `Argus.Controller.Session` with `call_timeout_seconds = 5` and copies that value onto the TLS socket in `configure_tls`.
- [`OLLMchat/libocrpc/Client/TlsSession.vala`](../../../../OLLMchat/libocrpc/Client/TlsSession.vala) `send_head` waits for one reply per outbound request; on expiry it completes the pending call with `GLib.IOError.TIMED_OUT("call timed out")`.
- [`OLLMchat/libocrpc/Client/Session.vala`](../../../../OLLMchat/libocrpc/Client/Session.vala) `complete_pending` logs `GLib.critical("RPC failed %s id=%d: %s", …)` for any completion error, then still delivers `Response.error` to the caller.
- [`controller/Application.vala`](../../controller/Application.vala) `--debug-critical` routes critical log lines to `GLib.error` in `debug_log`.
- [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) calls `this.store.load()` on every `event.agent` notification while the page is mapped (any `action`).
- [`controller/tab/Tasks.vala`](../../controller/tab/Tasks.vala) calls `this.store.load()` on `event.agent` (and `event.task`) while the tab is mapped.
- [`controller/store/Agent.vala`](../../controller/store/Agent.vala) `load` issues `Agent.list`; when `busy`, it sets `reload` and sends again after the in-flight call finishes.
- [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala) `load` issues `Task.all_targets` with the same `busy` / `reload` pattern.
- [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala) and [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala) broadcast `event.agent` on agent connect and disconnect; rapid connect/disconnect produces frequent notifications.
- [`server/SQT/Agent.vala`](../../server/SQT/Agent.vala) `list` is a short DB query and `request.reply`; a stall on id 667 implies the server did not answer that request on the controller TLS connection in time (overload, main-loop block, or lost connection), not necessarily a bug inside `list` itself.

### Debugging

#### Current debug output

- `~/.cache/argusrm/controller.log` — RPC id/method trace and timeout (see **Current behavior**).
- User gdb session — backtrace through `complete_pending` and `Application.debug_log`.
- `/var/log/argusrm/server.log` — no lines at crash time in the captured tail.

```text
11:29:48.466450: Session.vala:90: action=disconnected
11:29:48.866135: Session.vala:86: action=connected fingerprint=ce817f8398295a2b161ec3a952be4282f53bbc8f0da01c02bb6f29fedf32a39b
11:29:49.016290: Session.vala:90: action=disconnected
11:29:49.366937: Session.vala:86: action=connected fingerprint=ce817f8398295a2b161ec3a952be4282f53bbc8f0da01c02bb6f29fedf32a39b
…same fingerprint, ~250–350 ms between paired connected/disconnected…
```

#### Debug code added (remove when complete)

- `controller/Session.vala` — one `GLib.debug` on `event.agent`: `action` and fingerprint when present (library line omits `action`).

### Proposed fix

Phased; confirm with server log at timeout before treating as controller-only.

#### ✔️ 1. Refresh only the active place; otherwise mark `Tab.Base.dirty`

**Why:** Register Current and Tasks each called `store.load()` while `get_mapped()` was true even when another sidebar place was selected, which matches the `Agent.list` / `Task.all_targets` alternation in the log.

**Where:** `controller/tab/Register/Current.vala`, `controller/tab/Tasks.vala`.

**Done:** Mapped tab reloads on the notification; unmapped tab sets `Tab.Base.dirty`. `map` reloads when `dirty` or the grid is empty.

#### 2. Timeouts and `--debug-critical`

**Why:** Callers already handle `Response.error`; `GLib.critical` plus `--debug-critical` makes a timeout indistinguishable from a fatal bug during gdb runs.

**Where:** `OLLMchat/libocrpc/Client/Session.vala` and/or controller policy.

**Sketch:** Log recoverable I/O timeouts as `GLib.warning`; reserve `GLib.critical` for invariant breaks. Alternatively document that `--debug-critical` must not be used when exercising live server RPC (already documented in `debug_log` comment; gdb launch scripts may still pass the flag).

#### 3. Server stall (if reproduction shows no reply)

**Why:** Same symptom class as a server main-loop or app-socket block: client sends `Agent.list`, receives `event.agent` notification, never receives `replied id=667`.

**Where:** `server/` TLS handler, `backupDB`, `Task.sweep` on connect (`server/Net/SslListen.vala`), etc.

**Depends on:** Capturing `argusrm-server` with `--debug` (or gdb) at the moment `Agent.list` stops replying.

### LLM

- `controller/Application.vala`, `controller/dialog/Bootstrap.vala`, `controller/tab/Register/Current.vala`, `controller/tab/Tasks.vala`, `controller/store/Agent.vala`, `controller/store/TaskTarget.vala`
- `server/SQT/Agent.vala`, `server/Net/SslListen.vala`, `server/Net/SslConnection.vala`
- `OLLMchat/libocrpc/Client/Session.vala`, `OLLMchat/libocrpc/Client/TlsSession.vala`
- `docs/bug-fix-process.md`
- ℹ️ 2026-12-19 ~11:29 debug: single cert `ce817f8398295a2b161ec3a952be4282f53bbc8f0da01c02bb6f29fedf32a39b` alternates `connected` / `disconnected` about every 250–350 ms — one agent app socket flapping, not many machines.
- ℹ️ Agent [`agent/Connection.vala`](../../agent/Connection.vala) `schedule_retry(true)` on socket close reconnects immediately (no 5 s wait); explains tight cadence.
- 💩 Next evidence: server `--debug` on same window for `closing connection` / `agent N replaced`; agent log on row matching fingerprint for drop reason after hello.