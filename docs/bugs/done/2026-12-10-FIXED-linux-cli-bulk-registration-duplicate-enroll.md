# Linux CLI bulk registration re-enrolls after accept and duplicates pending rows

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Bulk registration on Linux machines using command-line registration.
- 🔷 Registration reached the point where machines appeared on the bulk list.
- 🔷 They ticked accept on all of them.
- 🔷 The CLI showed something like waiting for accept for all four.
- 🔷 It then stopped and tried to register again, triggering another registration flow on the bulk.
- 🔷 Each server appeared twice in the bulk UI.
- 🔷 They killed everything.
- 🔷 This is pretty similar to what happened when they tried Windows registration.

### Success scenario

- Each machine appears once on the bulk pending list while bulk registration stays open (**6.6**).
- After **Accept**, each client completes registration without a second `Offering.enroll` during the same bulk opening (**8.10**).
- Linux `argusrm-agent --request` saves and restarts the service (**10.1**).

### Current behavior

- Four Linux CLIs enrolled; controller accepted all; clients kept waiting then enrolled again; each host showed twice on pending; user killed the session.

### Spec sections the code did not follow

- **8.10** ([`docs/registration-protocol.md`](../registration-protocol.md)) — After `pending`, the agent must not call `Offering.enroll` again while this bulk registration stays open. [`shared/Register.vala`](../../shared/Register.vala) re-called `Offering.enroll` when `await_verdict` failed.
- **6.6** ([`docs/windows-registration.md`](../windows-registration.md)) — One machine, one pending row. A second enroll after accept re-signed the CSR, new fingerprint, new `agent_pending` row ([`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) only deduped by fingerprint **8.4** and CSR in `received` **8.3**).

### Codebase observed behavior

- Bulk wait lives in [`shared/Register.vala`](../../shared/Register.vala) `try_connection` (`try_batch` / Linux `--request` and Windows tray bulk use the same path).
- Server bulk queue: [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `enroll`, `accept`, `status`.

### Debugging

#### Current debug output

- [`/var/log/argus/agent.log`](/var/log/argus/agent.log) ~2026-12-10 17:05–17:07: `event.agent`, then `agent.removed` — accept-then-remove, not the duplicate-row run. Server log for the duplicate session was not kept.

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✅ Phase 1 — **8.10** bulk wait without second enroll ([`shared/Register.vala`](../../shared/Register.vala))

When the registration connection drops during `pending`, reopen with the provisional certificate and call `Offering.status`, then resume `Offering.ping` on that socket. Do not call `Offering.enroll` again in the wait loop.

#### Remove

The `while (this.verdict == 0)` branch that built a new `TlsClient` and called `Offering.enroll` after `await_verdict` returned non-zero.

#### Replace with

On ping failure: new `TlsClient` with `server_row.tls_certificate()`, same notification handler as the first connection, then `Offering.status` (not `Offering.enroll`); continue the wait loop while still `pending`.

### ✅ Phase 2 — **6.6** server rejects queued enroll when host is already live ([`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala))

In the bulk `queued` path, after fingerprint **8.4**, if `hostname` matches an `agent` row with `status = 1`, reply `This machine is already registered.` and do not insert `agent_pending`.

### LLM

- ✔️ 2026-12-10: Phases 1–2 applied. Verify on lab: bulk + `--request` + accept → one pending row, CLI success.
- ✅ 2026-12-12: User confirmed the Linux CLI bulk run is done. One pending row, no second enroll.
- ℹ️ `docs/registration-protocol.md` **8.11** two-second delay text is stale (accept before notify is intentional).
- ℹ️ Log root on reporter machine: `/var/log/argus/`.