# RDP hang on first open and controller crash on tab close

**Status:** ✅ closed 2026-11-30 — user confirmed; server seat lifecycle + controller teardown shipped.

### User decisions required

- None.

### User reported

- 🔷 First Take control on a Windows machine (agent 0.1.72, controller 0.1.72) reaches “The desktop data is coming through” then hangs.
- 🔷 Closing and trying again sometimes works.
- 🔷 Closing the working session crashed the controller application.

### Success scenario

- Each Take control run goes through a full `Relay.start` → share ticket → join → view handshake, or reuses a seat only while bytes are actively forwarding.
- After a failed or abandoned desktop (90s with no agent bytes, or user closed the tab), the next open does not hit “The desktop is already open” with a dead agent stream.
- Closing the RDP tab tears down FreeRDP and the viewer relay connection without segfaulting the controller.

### Current behavior

- Server log `/var/log/argusrm/server.log` on this machine (2026-11-30 ~15:34–15:50 UTC+8):
  - `15:34:57` `Relay.start` → agent `Relay.join`, controller `Relay.view`, no `Relay.write` until `15:36:28` `Relay.report` “The machine could not send the desktop.” attempts 1–3 at 90s spacing.
  - `15:47:40` second `Relay.start` logs “The desktop is already open” (seat still had `agent_conn` from the failed run), one controller `Relay.write`, “desktop data is coming through”, then silence until user `Relay.stop` at `15:49:10`.
  - `15:49:14` third `Relay.start` runs the full ask/ticket/join path; heavy bidirectional `Relay.write` (working session).
  - `15:49:44` `Relay.stop` then controller TLS reset / broken pipe on connection 19; `15:50:20` new `RPC-Daemon.hello` (controller restarted after crash).
  - `15:50:30` fourth `Relay.start` → view joined → `15:50:31` “TLS connection closed unexpectedly” on the view connection; `15:52:00` “could not send the desktop. 1” again.

### Codebase observed behavior

- [`server/Rdp/Relay.vala`](../../server/Rdp/Relay.vala): `start()` treats `seat.agent_conn != null` as “already open” and skips `relay.start` to the agent.
- Same file: `report()` clears `agent_conn` only for consent/share failures, not after `RETRY_MACHINE_STREAM` attempt 3.
- Same file: `stop()` nulls `agent_conn` / `view_conn` but does not reset `begun`, `forwarded`, `holding`, or ticket fields on [`Seat`](../../server/Rdp/Seat.vala).
- [`controller/Rdp/Screen.vala`](../../controller/Rdp/Screen.vala): `stop()` does not wait for the FreeRDP thread; `publish()` reads `instance.context` without checking `stopping` / null instance.
- [`controller/Rdp/Viewer.vala`](../../controller/Rdp/Viewer.vala): `stop()` closes sockets but does not wait for the view copy thread.

### Debugging

#### Current debug output

```text
15:47:40.584172: relay.status The desktop is already open. 0
15:47:40.710847: relay.status The desktop data is coming through. 0
(no further Relay.write until Relay.stop ~89s later)
```

#### Debug code added (remove when complete)

- None.

### Proposed fix

#### Phase 1 — Server relay seat lifecycle ✔️

- Add `Seat.clear_relay()` to drop agent/view/holding/ticket/forwarding flags while keeping `watcher`.
- Call it from `Relay.stop()` and from `Relay.report()` when `RETRY_MACHINE_STREAM` `attempt >= 3` (and existing fatal share/consent states).

#### Phase 2 — Controller shutdown ✔️

- `Screen.stop()`: close viewer first, poll until the screen thread exits (same pattern as `Tunnel.retire()`), guard `publish()` when stopping or `instance` is null.
- `Viewer.stop()`: set `stopping`, close listener and plain socket, brief poll until the view thread is not in a blocking read (via `stopping` + closed socket).

### LLM

- ℹ️ Primary evidence: `/var/log/argusrm/server.log` (not controller log) on the machine running `argusrm-server`.
- ℹ️ 90s between first join (`15:34:58`) and first `could not send the desktop` matches agent `plain.read` blocking until Windows/share times out, not server RPC timeout.
- ℹ️ Zombie seat explains second-open hang with misleading “data coming through” (one FreeRDP handshake byte from controller only).
- ℹ️ Related: `docs/bugs/done/2026-11-30-CLOSED-windows-rdp-session-takeover.md` (share path); this ticket is relay lifecycle + controller teardown.
- 💩 First-connect 90s stall may still need agent/share timing work if it persists after seat fix — verify after server + controller patches land.