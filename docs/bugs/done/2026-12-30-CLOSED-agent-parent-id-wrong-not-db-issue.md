# Stored agent parent_id wrong or missing — closed: registration, not database

**Status:** ✅

### User decisions required

- None.

### Closure (2026-12-30)

| Finding | Outcome |
| --- | --- |
| Symptom | Machines tree / parenting looked wrong on remote estate |
| Investigation | SQLite `parent_id`, `gateway_mac`, agent **50** = sgdb2 host |
| Root cause | **Not** `fix_parent()` / wrong stored links — agents incomplete or wrong after **failed or partial registration** |
| Resolution | **Restart agent** or **re-register** when registration had been wrong; parenting then corrects |
| Still open elsewhere | Registration friction → `docs/bugs/2026-12-30-FEATURE-registration-retry-and-bulk-force.md`; Machines search/tree → `docs/bugs/2026-12-30-ISSUE-machines-tree-search-nesting.md`; agent list system_info flag → `docs/bugs/2026-12-30-FEATURE-agent-list-system-info-received.md` |

No server code change for `parent_id` pursued under this report.

### User reported

- 🔷 **hk2** should have **icluster-hk2** as a child; database does not parent it under hk2.
- 🔷 **icluster-sgdb2** should sit under **sgdb2** (host agent is registered and connected); database has `parent_id` 0.

### Finding (registration / agent list)

- Thin **system_info** on **sgdb2** (**50**) while registered — ops visibility → `docs/bugs/2026-12-30-FEATURE-agent-list-system-info-received.md`

### Estate table (remote DB 2026-12-30, at investigation time)

| Child | Child id | Expected parent | Expected parent id | Stored parent | Parent id |
| --- | ---: | --- | ---: | --- | ---: |
| icluster-sg1 | 43 | sgdb1 | 56 | sgdb1 | 56 |
| icluster-hk2 | 35 | hk2 | 37 | sgdb1 | 56 |
| icluster-sgdb2 | 44 | sgdb2 | 50 | — | 0 |

- **sgdb2 host** = agent **50**. Guest **icluster-sgdb2** = **44**.
- Mismatches at investigation time were consistent with agents not fully enrolled / synced, not a bad parenting algorithm alone.

### Debugging (archive)

#### All agents — ids and names

```sql
SELECT
	a.id,
	a.parent_id,
	a.status,
	a.hostname AS agent_hostname,
	a.requester,
	si.hostname AS system_info_hostname,
	si.computer_name
FROM agent a
LEFT JOIN system_info si ON si.agent_id = a.id AND si.deleted_dt = 0
ORDER BY a.id;
```

```
id|parent_id|…|system_info_hostname|computer_name
50|0|…|sgdb2|
44|0|…|icluster-sgdb2|icluster-sgdb2
```

### Proposed fix

- **Withdrawn** — no `fix_parent()` change from this report.

### LLM

- Closed per user: real problem was registration / agent state, not DB parenting logic.
- Moved from `docs/bugs/2026-12-30-ISSUE-agent-parent-id-wrong.md`.