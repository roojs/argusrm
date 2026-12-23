# Windows programs grid — UI freeze on load

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Desktop: machine **Windows** programs tab (and fleet Software) can freeze the UI for seconds during load, then recover.

### Success scenario

- Spinner animates; no multi-second main-loop freeze while `Programs.list` applies to the grid.

### Current behavior

- Product grids use [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `column_grid` unchanged.
- [`controller/store/Programs.vala`](../../controller/store/Programs.vala) folds service rows after RPC.
- **2026-12-23:** Not reproducible on the current controller build against live use.

### What we ruled out (2026-12-22)

- Per-machine **agent 90**, **144** rows: store fold + `items =` **~75 µs** on one trace — not that path alone.
- **Phase 1** (`incremental` on global `Base`) — tried on product, **no perceived difference**, reverted.
- Server fleet fold — not pursuing.

### Proposed fix

None in product. Trial harness remains under `tests/programs-grid-offtest-lib/` if the symptom returns.

### LLM

- ✅ Closed 2026-12-23: user could not reproduce the freeze on the current build. No product port from off-test.
- ℹ️ Parent checklist: `docs/bugs/2026-12-20-ISSUE-android-review-easy-wins.md` Phase programs freeze pointer.
- 🚫 Do not change product `Base.vala` for this bug without user approval for all-tab impact.