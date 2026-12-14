# Controller sends a full list call for every agent notice

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Can we explain the flood of RPC calls on the controller on starting connection with one of the servers.
- 🔷 So do we need to debounce the task or target call so that we don't send multiple.
- 🔷 I have a proposed bug report with a proposed code fix.

### Success scenario

- Connecting to one server does not send `Agent.list` and `Task.all_targets` once per `event.agent`.
- A burst that arrives while a list call is already in flight produces one follow-up of that call after the reply.
- A load when nothing is in flight still starts immediately.
- The tasks grid and the registration list still update after the burst.

### Current behavior

- Starting a server connection logs a clump of `event.agent`, then `Agent.list` and `Task.all_targets` alternating until that queue drains.
- Another clump of `event.agent` starts the same pair again.
- `object_type` is empty on those notice lines.

### Codebase observed behavior

- [`controller/tab/Tasks.vala`](../../controller/tab/Tasks.vala) calls `store.load()` on every `event.agent` and every `event.task`.
- That load is `Task.all_targets`.
- [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) calls `store.load()` on every `event.agent`.
- That load is `Agent.list` with agent id 0.
- Both handlers are connected when the window is built.
- The dashboard being the visible page does not disconnect them.
- [`controller/store/Agent.vala`](../../controller/store/Agent.vala) `load` always sends the request.
- A newer reply is dropped by `epoch`.
- The request is still sent.

```vala
		public void load()
		{
			this.busy = true;
			this.empty = false;
			this.epoch++;
			var epoch = this.epoch;
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Agent.list",
				args = OLLMrpc.args("i", 0)
			}, (obj, res) => {
```

- [`controller/store/TaskTarget.vala`](../../controller/store/TaskTarget.vala) `load` does the same for `Task.all_targets`.
- `Agent.list` and `Task.all_targets` do not broadcast `event.agent`.

### Debugging

#### Current debug output

- Source: controller debug paste, 2026-12-14 10:02:51–10:02:57, one server connection.

```
10:02:51.103351: G_LOG_LEVEL_DEBUG :  : Session.vala:406: notification method=event.agent object_type=
10:02:51.103719: G_LOG_LEVEL_DEBUG :  : Session.vala:406: notification method=event.agent object_type=
…
10:02:51.106706: G_LOG_LEVEL_DEBUG :  : Session.vala:406: notification method=event.agent object_type=
10:02:51.291493: G_LOG_LEVEL_DEBUG :  : Session.vala:394: replied id=135
10:02:51.291623: G_LOG_LEVEL_DEBUG :  : TlsSession.vala:255: id=136 method=Agent.list
10:02:51.408173: G_LOG_LEVEL_DEBUG :  : Session.vala:394: replied id=136
10:02:51.408329: G_LOG_LEVEL_DEBUG :  : TlsSession.vala:255: id=137 method=Task.all_targets
…
10:02:55.388133: G_LOG_LEVEL_DEBUG :  : Session.vala:394: replied id=166
10:02:57.044606: G_LOG_LEVEL_DEBUG :  : Session.vala:406: notification method=event.agent object_type=
10:02:57.044779: G_LOG_LEVEL_DEBUG :  : TlsSession.vala:255: id=167 method=Task.all_targets
10:02:57.048626: G_LOG_LEVEL_DEBUG :  : Session.vala:406: notification method=event.agent object_type=
```

- Takeaway: the notices arrive together, then the two list calls drain one at a time for about four seconds.

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✔️ Phase 1 — one list call in flight

- **Why:** Each notice calls both loads, and each load sends immediately.
  - Skipping a load while `busy` is true, then running one more after the reply, collapses a burst.
  - The pages keep calling `load` on every notice.
- **Where:** `load` in both list stores.
- **Depends on:** none.

### 1. `controller/store/Agent.vala` — `load`: skip while busy

- **Why:** `Agent.list` is half of the pair.
- **Where:** class comment, the `epoch` field, `load`, and a `finish_load` method before `remove`.
- **Depends on:** none.

#### Remove

```vala
	 * A newer {@link load} drops a reply that is still waiting.
```

#### Replace with — a load during a list call waits for one follow-up

```vala
	 * A {@link load} while one is already in flight does not
	 * send another request. One more {@link load} runs after
	 * that reply when a load was skipped.
```

#### Add — after `private int epoch = 0`. Remember a load that arrived while a call was in flight.

```vala
		/**
		 * A {@link load} arrived while {@link busy} was true.
		 */
		private bool reload = false;
```

#### Remove

```vala
		 * is not cleared. A newer call drops a reply that is
		 * still waiting.
```

#### Replace with — the skipped load runs once after the reply

```vala
		 * is not cleared. A call while {@link busy} is true
		 * does not send another request. {@link finish_load}
		 * sends one more after that reply when a load was skipped.
```

#### Remove

```vala
		public void load()
		{
			this.busy = true;
			this.empty = false;
```

#### Replace with — return when a list call is already in flight

```vala
		public void load()
		{
			if (this.busy) {
				this.reload = true;
				return;
			}
			this.busy = true;
			this.empty = false;
```

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list machines", e.message);
					return;
				}
```

#### Replace with — clear the in-flight call, then report the failure

```vala
				} catch (GLib.Error e) {
					this.finish_load();
					this.failed("Could not list machines", e.message);
					return;
				}
```

#### Remove

```vala
				if (response.error != null) {
					this.busy = false;
					this.failed("Could not list machines", response.error.message);
					return;
				}
```

#### Replace with — clear the in-flight call, then report the server error

```vala
				if (response.error != null) {
					this.finish_load();
					this.failed("Could not list machines", response.error.message);
					return;
				}
```

#### Remove

```vala
				} else {
					this.busy = false;
					this.failed("Could not list machines", "invalid reply");
					return;
				}
```

#### Replace with — clear the in-flight call, then report an invalid reply

```vala
				} else {
					this.finish_load();
					this.failed("Could not list machines", "invalid reply");
					return;
				}
```

#### Remove

```vala
				if (this.items_store.size == 0) {
					this.items = listed;
					this.busy = false;
					return;
				}
```

#### Replace with — the first fill ends the call

```vala
				if (this.items_store.size == 0) {
					this.items = listed;
					this.finish_load();
					return;
				}
```

#### Remove

```vala
					this.items_changed((uint) i, 1, 0);
				}
				this.busy = false;
			});
		}
```

#### Replace with — the update ends the call

```vala
					this.items_changed((uint) i, 1, 0);
				}
				this.finish_load();
			});
		}
```

#### Add — immediately after `load`, before `remove`. End the list call and run one skipped load.

```vala
		/**
		 * End this list call.
		 *
		 * {@link busy} is cleared. When {@link reload} is set,
		 * one more {@link load} starts.
		 */
		private void finish_load()
		{
			this.busy = false;
			if (!this.reload) {
				return;
			}
			this.reload = false;
			this.load();
		}
```

### 2. `controller/store/TaskTarget.vala` — `load`: skip while busy

- **Why:** `Task.all_targets` is the other half of the pair.
- **Where:** the `epoch` field, the `load` comment, `load`, and a `finish_load` method before `run_script`.
- **Depends on:** none.

#### Add — after `private int epoch = 0`. Remember a load that arrived while a call was in flight.

```vala
		/**
		 * A {@link load} arrived while {@link busy} was true.
		 */
		private bool reload = false;
```

#### Remove

```vala
		/**
		 * Fetch ''Task.all_targets'' and apply it to {@link items}.
		 */
		public void load()
		{
			this.busy = true;
```

#### Replace with — return when a list call is already in flight

```vala
		/**
		 * Fetch ''Task.all_targets'' and apply it to {@link items}.
		 *
		 * A call while {@link busy} is true does not send another
		 * request. {@link finish_load} sends one more after that
		 * reply when a load was skipped.
		 */
		public void load()
		{
			if (this.busy) {
				this.reload = true;
				return;
			}
			this.busy = true;
```

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list tasks", e.message);
					return;
				}
```

#### Replace with — clear the in-flight call, then report the failure

```vala
				} catch (GLib.Error e) {
					this.finish_load();
					this.failed("Could not list tasks", e.message);
					return;
				}
```

#### Remove

```vala
				if (response.error != null) {
					this.busy = false;
					this.failed("Could not list tasks", response.error.message);
					return;
				}
```

#### Replace with — clear the in-flight call, then report the server error

```vala
				if (response.error != null) {
					this.finish_load();
					this.failed("Could not list tasks", response.error.message);
					return;
				}
```

#### Remove

```vala
				if (response.retval.type() == GLib.Type.INVALID ||
					!response.retval.type().is_a(typeof(Gee.ArrayList))) {
					this.items = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
					this.busy = false;
					return;
				}
				this.items = (Gee.ArrayList<Argus.Shared.SQT.TaskTarget>) response.retval.get_object();
				this.busy = false;
			});
		}
```

#### Replace with — either reply ends the call

```vala
				if (response.retval.type() == GLib.Type.INVALID ||
					!response.retval.type().is_a(typeof(Gee.ArrayList))) {
					this.items = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
					this.finish_load();
					return;
				}
				this.items = (Gee.ArrayList<Argus.Shared.SQT.TaskTarget>) response.retval.get_object();
				this.finish_load();
			});
		}
```

#### Add — immediately after `load`, before `run_script`. End the list call and run one skipped load.

```vala
		/**
		 * End this list call.
		 *
		 * {@link busy} is cleared. When {@link reload} is set,
		 * one more {@link load} starts.
		 */
		private void finish_load()
		{
			this.busy = false;
			if (!this.reload) {
				return;
			}
			this.reload = false;
			this.load();
		}
```

### ✔️ Phase 2 — hello reply matches the caller

- **Why:** `RPC-Daemon.hello` started returning an `OLLMrpc.Daemon` object.
  - Agents at 0.1.144 and 0.1.146 read the reply with `get_string`.
  - The parse fails, the agent resets, and the server closes that socket.
  - Each close broadcasts `event.agent`, and the agent tries again about six seconds later.
  - The object reply stays for a newer controller hello. Resume is unchanged.
- **Where:** [`server/Daemon.vala`](../../server/Daemon.vala) `hello`, and the hello entry in [`docs/rpc-commands.md`](../../docs/rpc-commands.md).
- **Depends on:** none.

#### Remove

```vala
			request.reply(new OLLMrpc.Response() {
				msg = notice,
				retval = OLLMrpc.val("o", mine)
			});
```

#### Replace with — string for an agent or for a client older than 0.1.148, object otherwise

```vala
			var retval = OLLMrpc.val("o", mine);
			// 0.1.148 is the first hello that returns an object.
			// compare at depth 3 includes the patch, so an older
			// client still reads a version string. Agents do too:
			// they call get_string, even on a newer build.
			var first_object = new OLLMrpc.Daemon() {
				version = "0.1.148"
			};
			if (client == "argus-agent" || first_object.compare(theirs, 3) > 0) {
				retval = OLLMrpc.val("s", mine.version);
			}
			request.reply(new OLLMrpc.Response() {
				msg = notice,
				retval = retval
			});
```

### LLM

- ✅ User confirmed closed 2026-12-14.
- ✔️ Phase 1 applied in `controller/store/Agent.vala` and `controller/store/TaskTarget.vala`.
- ℹ️ Both stores. Coalescing only `Task.all_targets` still leaves one `Agent.list` per notice.
- 🚫 A delay timer. The first load still starts immediately. The TLS client already sends one call at a time.
- ℹ️ `controller/tab/Tasks.vala` and `controller/tab/Register/Current.vala` stay as they are. They call `load` on every notice. The store is what stops the extra requests.
- ℹ️ `event.agent` leaves `object_type` empty. The notice uses `action`. `Session.vala` logs `object_type`.
- ℹ️ The server broadcasts `event.agent` from `server/Net/SslListen.vala` (`connected`), `server/Net/SslConnection.vala` (`disconnected`), `server/Daemon.vala` (`version`), `server/Offering/Rpc.vala` (`accepted`), and `server/SQT/Agent.vala` (`removed`). This paste does not show `action`.
- ℹ️ `OLLMchat/libocrpc/Client/TlsSession.vala` `send_head` writes one pending call and reads until that reply. That is why the two methods alternate instead of overlapping.
- ℹ️ Calls 136–166 are the backlog from notices parsed while call 135 was in flight. The 10:02:57 lines are a new burst.
- ℹ️ `docs/bug-fix-process.md`, `docs/guide-to-writing-bug-reports.md`, `docs/rpc-commands.md`.
