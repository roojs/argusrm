# Active Issues status spinner stays up for two seconds

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 On monitor Update, some checks return so fast that the status spinner is never visible.
- 🔷 Keep the grid spinner up for at least two seconds before showing the result, so the update is visible.

### Success scenario

- Select one or more Active Issues rows and press Update.
- Each selected status cell shows its spinner for at least two seconds.
- A check that finishes sooner stays on the spinner until two seconds from the press, then shows the returned status.
- A check that takes longer than two seconds leaves the spinner when its result arrives.
- An OK result stays on screen, spinning, until that minimum, then the row leaves the list.
- Update stays disabled until every selected spinner has finished.

### Current behavior

- What you said: a refresh of selected monitors can return before the spinner can be seen. The spinner should remain for two seconds.
- No live click was captured in this session.

### Codebase observed behavior

- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) shows Update when rows are selected and calls `store.check`.
- [`controller/store/Monitoring/Issues.vala`](../../controller/store/Monitoring/Issues.vala) sets `display_status` to `CHECKING` immediately, then applies `controller.monitor_checked` in the same turn the notification arrives.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) shows the status-cell spinner only while that value is `CHECKING`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✔️ Phase 1 — `controller/store/Monitoring/Issues.vala`: hold the status spinner

**Why:** A fast `controller.monitor_checked` was clearing `CHECKING` before the cell could paint.

**Where:** `Issues` notification handler, `load()`, and `check()`.

**Depends on:** none.

The batch records one start time. A result that arrives before two seconds is applied from a timeout. `load()` keeps a pending row that the server has already dropped, so a recovered check does not vanish during the hold.

### LLM

- ℹ️ Slugs read before the edit: docblocks, temporary-variables, brace-placement, this-prefix, reducing-nesting, glib-namespace-prefix, line-length-breaking, gee-hashmap-access, method-names-new-methods, property-initialization, avoiding-nullable-types, defensive-code-null-checks, agent-compliance-gate.
- ✔️ `apply()` exists because a local delegate cannot be passed to `GLib.Timeout.add` (Vala warning: copying delegates is not supported).
- ✔️ One `spin_from` timestamp covers the batch. Every selected check is marked in the same turn, before the RPC yield.
- 🚫 A `Gee.HashMap<int, int64>` does not compile. Vala will not use `int64` as a generic argument.
- 🚫 Rejected checks and a failed `MonitorCheck.check` still clear at once. Those paths toast an error rather than a completed check.
- ℹ️ `ninja -C build controller/argusrm-controller` linked. The UI was not clicked.
- ℹ️ Relaunch the controller from `build/controller/argusrm-controller` to see the hold. An already installed binary does not include it.
- ✅ 2026-12-09: the two-second hold is confirmed.
