# Windows programs grid — UI freeze on load

**Status:** ⏳

### User decisions required

- 💩 Approve porting an off-test winner into product (never `controller/tab/Base.vala` for a global grid tweak without explicit sign-off).

### User reported

- 🔷 Desktop: machine **Windows** programs tab (and fleet Software) can freeze the UI for seconds during load, then recover.

### Success scenario

- Spinner animates; no multi-second main-loop freeze while `Programs.list` applies to the grid.

### Current behavior

- Product grids use [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `column_grid` unchanged.
- [`controller/store/Programs.vala`](../../controller/store/Programs.vala) folds service rows after RPC.

### What we ruled out (2026-12-22)

- Per-machine **agent 90**, **144** rows: store fold + `items =` **~75 µs** on one trace — not that path alone.
- **Phase 1** (`incremental` on global `Base`) — tried on product, **no perceived difference**, reverted.
- Server fleet fold — not pursuing.

### Gate

**No product freeze edits** until a variant wins in the off-test harness and you approve the port.

Trial code lives under [`tests/programs-grid-offtest-lib/`](../../tests/programs-grid-offtest-lib/) (snapshot `Tab.Base`, not product `Base`). Tune sort in [`tests/programs-grid-offtest-page.vala`](../../tests/programs-grid-offtest-page.vala) (`tune_sort`, `freeze_sort_while_busy`).

### Offline test

Build (not default target):

```bash
ninja -C build tests/argus-programs-grid-offtest
cp /var/lib/argusrm/argus.sqlite /tmp/argus.sqlite.copy
```

Fleet (fold + `programs.csv`):

```bash
xvfb-run -a build/tests/argus-programs-grid-offtest /tmp/argus.sqlite.copy
```

Per-machine (real `Programs.list` + `programs_machine.csv`):

```bash
xvfb-run -a build/tests/argus-programs-grid-offtest /tmp/argus.sqlite.copy --agent 90
```

Manual scroll:

```bash
build/tests/argus-programs-grid-offtest /tmp/argus.sqlite.copy --agent 90 --gui
```

Batch prints `prod`, `fixA_incr_sort`, `fixB_defer_sorter`, `fixC_freeze_sort` with `frozen_ms`. Exit **1** `REPRO_FAIL` if `prod_worst_frozen_ms` &lt; 3000 (harness has not matched your ~3–4 s on copy DB before). **REPRO_OK** does not mean product is fixed — only that the harness sees a slow `prod` path to compare against.

Live server compare (optional): `--rpc HOST PORT SERVER_NAME [--agent ID]`.

Prior trials table: [`done/2026-11-23-CLOSED-programs-fleet-grid-slow.md`](done/2026-11-23-CLOSED-programs-fleet-grid-slow.md).

### Proposed fix

None in product. Next ideas are tried in off-test first (`fixA`–`fixC` labels in harness output). Port only to **Windows programs tabs** or **`Store.Programs`** — not global `Base` unless you ask.

### LLM

- ℹ️ Parent: [`docs/bugs/2026-12-20-ISSUE-android-review-easy-wins.md`](2026-12-20-ISSUE-android-review-easy-wins.md).
- 🚫 Do not change product `Base.vala` for this bug without user approval for all-tab impact.