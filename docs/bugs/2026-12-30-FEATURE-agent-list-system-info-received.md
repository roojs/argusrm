# Registration agent list: onboarding progress and LXC parenting

**Status:** ⏳

### User decisions required

- 💩 **Onboarding widget:** Single **Connected** column replaced by (or merged with) a **three-step progress** control — pie or arc showing cert → session → sysinfo — vs keeping separate ticks.
- 💩 **Step 3 “complete”:** `system_info` row exists only, or require non-empty `computer_name` / minimum fields (sgdb2 had hostname but empty computer name).
- 💩 **Partial tooltips:** Exact phrases for e.g. registered never connected, connected once now offline (`last_connected > 0`), connected but no sysinfo, flapping (reuse windy icon or fold into pie?).
- 💩 **LXC line:** Resolve parent label from `parent_id` via same `Agent.list` batch only, or server sends `view_parent_hostname` on each row.

### User reported

- 🔷 Registration → **Current** is a **management dashboard** for the fleet; operators should see how far each machine got without opening Assets or SQL.
- 🔷 **Onboarding progress:** Three steps — (1) **certificate issued** / registered on server, (2) **signed in** with that cert / management session, (3) **sysinfo** (initial asset snapshot) received. When all three are done → **green** / complete. Before that → **partial** fill (pie or similar), not only a blank or a single tick.
- 🔷 Can live in the **same column as Connected** today: full green or tick when “connected” step satisfied; earlier steps show partial progress; **tooltip** says where it stalled (e.g. never reconnected since first hello, registered but not connected).
- 🔷 **LXC parenting** on this list is **messy** today — does not need a **tree**, but each row should show **parent · child** (host and guest) when `parent_id` is set, similar in spirit to Monitoring **machine-name** (wide: parent label, jigsaw icon, guest name).
- 🔷 Earlier: agent **50** registered and connected but easy to miss thin **system_info** until SQL.

### Success scenario

| Area | Done when |
| --- | --- |
| Onboarding | Each row shows **3-step** progress; full green only when cert + live management link + sysinfo criterion met (per 💩). |
| Partial | Step 1 done, step 2 not → pie ⅓ or ⅔; tooltip names the gap. |
| Connected column | Replaced or extended — not a lone tick with only “flapping” tooltip unless folded into step 2. |
| LXC | Guest row shows parent hostname (or computer name) and guest identity on one line; host rows unchanged; narrow window degrades gracefully. |
| Ops | Spot “registered only” or “connected, no inventory” without SQLite. |

### Onboarding steps (target UI)

| Step | Meaning (data) | Progress slice |
| --- | --- | --- |
| 1 | Server row active — `status == 1` (management cert issued) | First third |
| 2 | Management app socket — `connection_status` online (💩 or `last_connected > 0` for “was connected once”) | Second third |
| 3 | Asset snapshot — live `system_info` for `agent_id` (per 💩 completeness) | Third third; **green** when all three done |

**Tooltip examples (💩):**

- Step 1 only — “Registered; not connected.”
- Step 2 offline but `last_connected > 0` — “Connected before; offline now.”
- Step 2 flapping — “Connection flapping.”
- Steps 1–2, no step 3 — “Connected; waiting for system info.”

### Current behavior

| Piece | Today |
| --- | --- |
| Page | [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) — narrow columns: hostname, kind, **connected**, remove. |
| Full grid | [`controller/resources/columns/agent.csv`](../../controller/resources/columns/agent.csv) — **tick-registered** (`status`), **tick-connected** (`connection_status` + flapping tooltip only in [`controller/tab/Base.vala`](../../controller/tab/Base.vala)). |
| Sysinfo | No list indicator; `Agent.list` does not flag `system_info` ([`server/SQT/Agent.vala`](../../server/SQT/Agent.vala)). |
| Hostname | [`shared/Agent.vala`](../../shared/Agent.vala) `display_name` — hostname / requester only; **`parent_id` not shown**. |
| LXC elsewhere | [`controller/tab/column_renderer/MachineName.vala`](../../controller/tab/column_renderer/MachineName.vala) — parent · icon · guest on Monitoring wide rows; **not** used on Registration agent list. |
| Machines tree | Assets nesting / search — separate issue `docs/bugs/2026-12-30-ISSUE-machines-tree-search-nesting.md`. |

### Evidence (dump 2026-12-30)

| id | system_info_hostname | computer_name | Note |
| ---: | --- | --- | --- |
| 50 | sgdb2 | (empty) | Host; minimal snapshot |
| 56 | sgdb1.media-outreach.com | sgdb1 | Fuller snapshot |
| 44 | icluster-sgdb2 | icluster-sgdb2 | Guest |

### Proposed fix

#### Phase 1 — Server fields for step 3 (and optional parent label)

- `Agent.list`: set `system_info_received` (or richer enum) via `EXISTS` on `system_info` where `agent_id` and `deleted_dt = 0` ([`server/SQT/Agent.vala`](../../server/SQT/Agent.vala)).
- Optional: `view_parent_hostname` from join on `parent_id` → parent row’s `hostname` / requester (avoids client-only resolve when parent not in list order).
- [`shared/Agent.vala`](../../shared/Agent.vala); `docs/rpc-commands.md`, `docs/rpc-upgrades.md`.

#### Phase 2 — `registration-progress` column renderer (controller)

- New format in `agent.csv` / `agent.narrow.csv` — likely **replaces** `tick-connected` on Registration → Current (user: same column).
- Widget: circular **pie** or **arc** with three segments bound to steps 1–3; full **green** when complete; partial fill otherwise.
- **Gtk.Widget** in [`controller/tab/column_renderer/`](../../controller/tab/column_renderer/) (new class); register in column schema like `controller-kind`.
- Tooltips from step state + `connection_status` + `last_connected` (see table above).
- Hide or demote standalone **tick-registered** if redundant with step 1 (💩).

#### Phase 3 — LXC parenting on hostname (controller)

- Extend hostname cell or add **`registration-machine-name`** renderer:
  - When `parent_id != 0`, wide layout like **MachineName**: parent `display_name`, LXC icon, guest name.
  - Resolve parent from [`controller/store/Agent.vala`](../../controller/store/Agent.vala) `items` by id, or use server `view_parent_hostname`.
  - Narrow: guest name + tooltip with parent (match Monitoring narrow behaviour).
- Optional: small **LXC** icon on host rows that have children (💩 — count children in store).

#### Phase 4 — Wire Registration → Current columns

- Update `core_columns` in [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) to use progress + parenting hostname column on wide/narrow CSVs.

### LLM

- ℹ️ User (2026-12-30): pie / three-step dashboard on agent tab; tooltips for partial paths; LXC parent–child on list without tree.
- ℹ️ Agent-side background retry steps live in `docs/bugs/2026-12-30-FEATURE-registration-retry-and-bulk-force.md`; **this** feature is **controller Registration → Current** visibility.
- ℹ️ Spawned from parent-id investigation (`docs/bugs/done/2026-12-30-CLOSED-agent-parent-id-wrong-not-db-issue.md`).