# A manual monitor check does not rescan the local NRPE addresses

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 If the controller requests a manual check, force it to rescan the interfaces again.

### Success scenario

- A controller `MonitorCheck.check`, or a task `post_exec_check`, makes the agent probe `127.0.0.1` and each local IPv4 address again, with TLS and then plaintext.
- That rescan runs even when an earlier probe already stored an address, and even when an earlier probe stored `NOT_FOUND`.
- A scheduled check still reuses the saved address and TLS mode, or the saved miss, without scanning again.
- The rescan starts when the requested check actually runs, after any check that was already in progress.

### Current behavior

- What you said
  - The NRPE client tries loopback and the other local interfaces, with SSL and without.
  - Once it finds an address it saves that and keeps using it.
  - If it never succeeds, later checks do not try again.
  - A manual check from the controller should rescan the interfaces.
- Observable outcome
  - After the first probe, later checks, including a controller recheck, keep the saved host or the saved miss for the rest of the process.

### Codebase observed behavior

- [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) `probe` stores `FOUND` or `NOT_FOUND` in a process static. Later `probe` calls copy the saved client or throw `NRPE did not accept a local address` without dialing.

```117:125:agent/Monitoring/Client.vala
			switch (Client.test_status) {
				case ProbeStatus.FOUND:
					this.host = Client.discovered.host;
					this.plaintext = Client.discovered.plaintext;
					return;
				case ProbeStatus.NOT_FOUND:
					throw new GLib.IOError.FAILED("NRPE did not accept a local address");
				case ProbeStatus.UNTESTED:
					break;
			}
```

- [`agent/Application.vala`](../../agent/Application.vala) handles `agent.monitor_check` by calling `this.server.monitor.check`.
- [`agent/Monitoring/Schedule.vala`](../../agent/Monitoring/Schedule.vala) `check` queues that id in `requested`. `run` builds a new `Client` and calls `run` on the check name. That client probes with the cached status.
- [`docs/rpc-commands.md`](../rpc-commands.md) `agent.monitor_check` is also sent by `Task.finish` when `post_exec_check` matches a live check.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ Phase 1 — A requested check clears the saved probe before it runs

- Why: the saved `FOUND` or `NOT_FOUND` is why a manual check never looks at the interfaces again. Clearing that status on the requested run reuses the existing probe.
- Where: [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) and [`agent/Monitoring/Schedule.vala`](../../agent/Monitoring/Schedule.vala).
- Depends on: none.
- No new method. `Schedule.run` already knows whether the check was requested.

### 1. `agent/Monitoring/Client.vala` — `rescan` clears the saved probe

**Why:** `run` is the only path that probes. A flag on that client lets a requested check forget `FOUND` and `NOT_FOUND` before `probe`.

**Where:** Field after `is_probe`. Clear in `run` immediately before `probe`. Update the `probe` docblock so a later miss is not permanent after a rescan.

**Depends on:** none.

#### Add — `rescan` after `is_probe`

```vala
		/**
		 * Forget the saved address and TLS mode so {@link probe}
		 * scans the local interfaces again.
		 */
		internal bool rescan = false;
```

#### Replace with — `probe` docblock, later calls

```vala
		 * answers, sets {@link ProbeStatus.NOT_FOUND} so later calls
		 * do not probe again unless {@link rescan} is set. A failure
		 * on one candidate, including a timeout, tries the next.
```

#### Remove — `probe` docblock, later calls

```vala
		 * answers, sets {@link ProbeStatus.NOT_FOUND} so later calls
		 * do not probe again. A failure on one candidate, including a
		 * timeout, tries the next.
```

#### Replace with — `run` probes after an optional rescan

```vala
			if (this.rescan) {
				Client.test_status = ProbeStatus.UNTESTED;
			}
			if (!this.is_probe) {
				yield this.probe();
			}
```

#### Remove — `run` always uses the saved probe

```vala
			if (!this.is_probe) {
				yield this.probe();
			}
```

### 2. `agent/Monitoring/Schedule.vala` — a requested check sets `rescan`

**Why:** `requested` is already true for `agent.monitor_check`. Setting it on the client when that check starts avoids clearing the cache while another check is still probing.

**Where:** `run`, on the `Client` built for the due or requested service. Update `check` so the docblock says the requested run rescans.

**Depends on:** `Client.rescan`.

#### Replace with — `check` docblock

```vala
		/**
		 * Queue one enabled check ahead of its scheduled time.
		 *
		 * The run that takes this request scans the local NRPE
		 * addresses again.
		 *
		 * @param id check ID for this machine from the server
		 */
```

#### Remove — `check` docblock

```vala
		/**
		 * Queue one enabled check ahead of its scheduled time.
		 *
		 * @param id check ID for this machine from the server
		 */
```

#### Replace with — `run` marks a requested client for rescan

```vala
			var client = new Client();
			client.timeout_sec = (uint) service.timeout_sec;
			client.rescan = requested;
```

#### Remove — `run` builds a client that keeps the saved probe

```vala
			var client = new Client();
			client.timeout_sec = (uint) service.timeout_sec;
```

### LLM

- ℹ️ Conversation started by asking whether the NRPE client tries other local interfaces, then what happens when the probe never succeeds.
- ℹ️ `Task.finish` uses the same `agent.monitor_check` path, so a post-exec recheck also rescans.
- ℹ️ Each requested check rescans. A multi-row Active Issues recheck therefore probes once per selected check.
- 🚫 Do not add a `Client` reset method. The user did not permit a new method.
- 🚫 Do not rescan on the schedule timer. The request is only for a controller or post-exec check.
- ✔️ Phase 1 is in the tree. `ninja -C build agent/argusrm-agent agent/argusrm-agent-gtk` linked.
- ✅ User confirmed the whole report done.
