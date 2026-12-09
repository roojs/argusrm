# Add connection says Not registered when a company is already saved

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 The two dialogs on add connection are fixed.
- 🔷 The remaining problem is that add connection shares the bootstrap window and shows Not registered.
- 🔷 That is not what is happening. It is adding a connection.
- 🔷 If there is already an existing connection, you are adding a connection.

### Success scenario

- Add a connection, when a company is already saved, shows one window.
- The large line is Add a connection.
- The line under it is Looking for a management server.
- The window does not say Not registered.
- A controller with no saved company still says Not registered.
- Closing the window returns to the main window.

### Current behavior

- What you said: add connection shares the bootstrap window and shows Not registered, but an existing connection means you are adding a connection.
- Tool calls: read of [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala), [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala), [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala), and [`docs/controller-startup.md`](../controller-startup.md).
- Observable outcome: Add a connection opens the same hunt as a controller with nothing saved, and the large line is Not registered.

### Codebase observed behavior

- [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) opens [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) with `add` when the Companies row is activated.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) `check` calls `connect_remote` when `adding` is set, after the saved servers are loaded.
- `connect_remote` presents [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) and calls `show_add`.
- `show_add` for a controller sets the large line to Not registered.

```vala
				this.status_heading.label = "Not registered";
```

### Debugging

#### Current debug output

None.

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✔️ Phase 1 — Heading when a company is already saved

The hunt stays the only window. A saved server changes the large line to Add a connection. No saved server keeps Not registered.

#### Replace with — `shared/RegisterWindow.vala` `show_add` controller heading

The large line is `listen_heading`. The default stays Not registered.

```vala
				this.status_heading.label = this.listen_heading;
```

#### Add — `controller/dialog/Bootstrap.vala` `connect_remote`, before `present`

A saved server sets the large line before the hunt is shown.

```vala
			if (this.servers.size > 0) {
				window.listen_heading = "Add a connection";
			}
```

### LLM

- ℹ️ The two-window report recorded Not registered as the expected add-connection heading. This report is the correction: that heading is only for a controller with nothing saved.
- ℹ️ `listen_heading` already defaults to Not registered. The controller branch was ignoring it and writing the same words again.
- ℹ️ Add new Management server uses this same hunt while saved servers remain, so that path gets Add a connection too.
- ℹ️ Deregister locally clears the saved list before the hunt, so that path stays Not registered.
- ℹ️ Slugs read before the edit: temporary-variables, this-prefix, reducing-nesting, line-length-breaking, string-interpolation, null-coalescing, docblocks, agent-compliance-gate.
