# Bulk registration leaves pending agent completion rows after the machine is registered

**Status:** ⏳

### User decisions required

- 💩 Approve **Proposed fix** before any product code changes.

### User reported

- 🔷 Bulk registration seems to leave **pending agent completion** lines lying around.
- 🔷 Those machines are already registered, because they are listed in Assets.

### Success scenario

- After Accept, or after Auto accept, the row shows **pending agent completion** until that agent connects.
- When the agent connects, the row leaves the pending list.
- The same machine is on Assets and on Agent / Controller registration → Current.
- A row whose agent never connects stays, and can become **failed**.

### Current behavior

- What you said
  - Bulk registration leaves **pending agent completion** lines lying around.
  - Those machines are already registered. They are listed in Assets.
- Observable outcome
  - Design **6.4** says the row leaves when the agent connects.
  - Assets can already list that machine while the pending line is still there.

### Codebase observed behavior

- [`docs/windows-registration.md`](../../docs/windows-registration.md) **6.4**: until the agent finishes connecting, the status is **pending agent completion**. When the agent connects, the row leaves this list.
- [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala) drops that row only on `event.agent` action `connected` when the notification has a fingerprint argument.

```173:186:controller/tab/Register/Pending.vala
				if (notification.method == "event.agent" &&
					notification.action == "connected" &&
					notification.args.size >= 1) {
					var fp = notification.args.get(0).get_string();
					var row_at = 0;
					while (row_at < this.queue.store.items.size) {
						if (this.queue.store.items.get(row_at).fingerprint != fp) {
							row_at++;
							continue;
						}
						var pending_id = (int) this.queue.store.items.get(row_at).id;
						this.queue.store.completion.unset(pending_id);
						this.queue.store.drop(pending_id);
					}
					return;
				}
```

- [`docs/rpc-commands.md`](../../docs/rpc-commands.md) `event.agent` action `connected`: argument `s` is that certificate fingerprint.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) sends `event.pair` `pending` or `completing` with the pending fingerprint. [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala) stores that fingerprint on the row.
- [`server/Net/SslListen.vala`](../../server/Net/SslListen.vala) broadcasts immediate `connected` with the fingerprint only when `notify_connection` returns true.
- [`server/SQT/Agent.vala`](../../server/SQT/Agent.vala) `notify_connection` always returns false. After 30 seconds it broadcasts `connected` with no arguments.

```213:225:server/SQT/Agent.vala
			row.defer_source = GLib.Timeout.add_seconds(30, () => {
				row.defer_source = 0;
				var link = this.app.ssl_listen.by_id.get(agent_id);
				var live = link != null && link.running;
				row.connection_status =
					Argus.Shared.ConnectionStatus.from_bool(live, false);
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.agent",
					action = live ? "connected" : "disconnected"
				});
				return false;
			});
			return false;
```

- Assets and Current load `Agent.list`. That list does not wait for the pending row to drop. A registered machine can show in Assets while Bulk Registration still shows **pending agent completion**.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

**Why:** Pending drops the row only when `connected` carries the fingerprint. The deferred `connected` notice no longer carries it, so the line stays after the machine is already on Assets.

**Where:** [`server/SQT/Agent.vala`](../../server/SQT/Agent.vala) `notify_connection` deferred broadcast. [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md) records the restored argument.

##### `server/SQT/Agent.vala` — deferred `connected` keeps the fingerprint

The timeout already has the cached agent row. `disconnected` stays without arguments.

#### Replace

```vala
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.agent",
					action = live ? "connected" : "disconnected"
				});
```

#### Replace with

```vala
				var notice = new OLLMrpc.Notification() {
					method = "event.agent",
					action = live ? "connected" : "disconnected"
				};
				if (live) {
					notice.args = OLLMrpc.args("s", row.fingerprint);
				}
				this.app.broadcast(notice);
```

##### `docs/rpc-upgrades.md`

#### Add

```text
#### `event.agent` `connected` fingerprint — 0.1.161

From 0.1.158 the stable `connected` notice after the 30 s defer window omitted the certificate fingerprint. Controllers that drop a bulk **pending agent completion** row match that fingerprint. The deferred `connected` notice again carries argument `s`, the fingerprint, as `docs/rpc-commands.md` already says. `disconnected` still has no arguments.
```

### LLM

- ℹ️ Design for the desktop Current name column is in `docs/windows-registration.md` **6.1**. That change is not this bug.
- ℹ️ Immediate `connected` with fingerprint is now unreachable: `notify_connection` always returns false, and `SslListen` sends the fingerprinted notice only when that return is true.
- ℹ️ A live bulk run was not repeated on this pass. The leftover line follows from the missing fingerprint on the deferred `connected` notice.
- ℹ️ `docs/windows-registration.md` **6.4** and **6.7**.
- ℹ️ `docs/rpc-commands.md` `event.agent`.
- ℹ️ `docs/bug-fix-process.md`.
