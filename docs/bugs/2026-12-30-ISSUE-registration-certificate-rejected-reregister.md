# Certificate rejected — re-register flow still clunky

**Status:** ⏳

### User decisions required

- 💩 **Force re-enroll while bulk is open:** When enroll would reply **already registered** for the **same** registration identity the machine already generated (`registration.cer` / `request_hash`), may the server clear its accepted row so the manager is explicitly forcing registration again?

### User reported

- 🔷 Parenting on the estate is mostly fixed by **restart** or **re-register** when an agent had registered incorrectly; a painful subset remains when registration failed and the **server rejected the certificate**.
- 🔷 Re-register after that is still clunky and deserves its own bug (broader auto-retry and bulk UX live in `docs/bugs/2026-12-30-FEATURE-registration-retry-and-bulk-force.md`).
- 🔷 Usual ops path: `argusrm-agent --clear-cert`, then the CLI often says this machine is **already registered** and the operator must **clear it on the server** (delete the machine on the controller) before retry works.
- 🔷 When **bulk registration is open**, the machine still has a **stable unique identifier** from the registration cert it generated locally; in the already-registered case the manager is effectively **forcing registration** — the server side for that machine should be cleared and enroll allowed again.
- 🔷 That only applies when bulk is open **and** the server can tell it is the **same** machine identity, not a random hostname clash.

### Success scenario

- Certificate rejected or stale management cert: operator runs `--clear-cert`, then `--request` while bulk is open; registration completes **without** manually deleting the agent row on the controller first.
- `--clear-cert` stays operator-driven; hello must not silently delete management certs (`2026-12-24-FIXED-request-certificate-rejected-remove.md`).
- Security unchanged: no enrollment without bulk window / existing PIN rules (`docs/rpc-commands.md`).

### Current behavior

- Cert rejection / stale client
  - Saved management cert; `RPC-Daemon.hello` → **certificate not registered** or cannot connect → CLI tells operator `--clear-cert` ([`agent/linux/Application.cli.vala`](../../agent/linux/Application.cli.vala)).
- After `--clear-cert`
  - `registration.pem` and `registration.cer` remain; enroll reuses the same CSR.
  - No local mgmt cert; `--request` uses bulk enroll when broadcast/DNS finds bulk open.
  - Server has an accepted `agent` row with the same `request_hash` → **This machine is already registered.** (`RegistrationError.ALREADY_REGISTERED`).
  - CLI when no local cert ([`agent/linux/Application.cli.vala`](../../agent/linux/Application.cli.vala)): tells operator to **delete this machine on the server**, then run again.
- Operator workaround
  - Delete agent on controller → `--request` → pending / accept.
- Code note (why accept does not save the operator)
  - Bulk **accept** already replaces an older row with the same `request_hash` (`accept_single` in [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala)).
  - Bulk **enroll** refuses with `ALREADY_REGISTERED` on matching `request_hash` **before** a pending row exists (~623–647 in the same file) — that is the clunky step after `--clear-cert`.

### Codebase observed behavior

- Identity hook
  - `request_hash` = SHA-256 of CSR PEM ([`server/Offering/Certificate.vala`](../../server/Offering/Certificate.vala)); stable across `--clear-cert` while `registration.cer` is unchanged.
- Enroll gate (bulk queue)
  - [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `enroll`: `batch` + pin `0000` + bulk open → `same_request` lookup on `status = 1` → immediate `ALREADY_REGISTERED`.
- Management TLS
  - [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala): unknown fingerprint → `CERT_NOT_REGISTERED` on hello (drives first half of operator pain).

### Operator flow today (pain)

```
machine:  argusrm-agent --clear-cert
machine:  argusrm-agent --request  →  already registered (server row, same request_hash)
operator: delete machine on controller
machine:  argusrm-agent --request  →  pending / accept
```

### Target flow (user proposal — bulk open, same machine identity)

```
controller:  bulk registration open
machine:     --clear-cert  →  --request  (same registration.cer)
server:      same request_hash as accepted row  →  drop stale agent row  →  queue / auto-accept
machine:     new management cert, connected
```

### Proposed fix

#### Phase 1 — Server: force re-enroll during open bulk (this ISSUE)

- **Why:** User proposal — open bulk + same machine cert identity + already registered ⇒ treat as **forced registration**; clear server row and continue enroll.
- **Where:** [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `enroll`, `queued` branch, on `same_request` (and consider same-fingerprint stale row) **before** `ALREADY_REGISTERED` reply.
- **Behavior**
  - Bulk open only (`queued` true).
  - Incoming CSR `request_hash` matches an accepted `agent` row; newly signed fingerprint differs (normal after `--clear-cert`).
  - Delete stale row ( `agent.removed` + `deleteId` — same pattern as `accept_single`); continue into pending queue / auto-accept.
  - Do **not** run when bulk closed, PIN desk only, or `request_hash` does not match.
- **Docs / tests:** `docs/rpc-commands.md`, `docs/rpc-upgrades.md`, `server/tests/offering-registration.vala`.
- **Overlap:** Same server change as Phase 2 in `docs/bugs/2026-12-30-FEATURE-registration-retry-and-bulk-force.md` — implement once.

#### Phase 2 — Agent CLI copy (optional)

- Keep or tighten message after `ALREADY_REGISTERED` when bulk was open but server pre-fix: say bulk + delete-on-server less often once Phase 1 ships.

### Debugging

#### Current debug output

- None in repo from this session; repro is `--clear-cert` then `--request` with existing `agent.request_hash` row while bulk open.

#### Debug code added (remove when complete)

- None.

### LLM

- ℹ️ First ISSUE draft had **Proposed fix: TBD**; user detail was in the same chat turn as the FEATURE (`t18u`, [registration / parenting transcript](24a7c35e-798e-4a83-9770-8bb10fe943e1)).
- ℹ️ Hands-off registration after CLI IP, polite background retry with backoff, and stepped progress until connected/synced: `docs/bugs/2026-12-30-FEATURE-registration-retry-and-bulk-force.md` (Phase 3+).
- ℹ️ Auto-accept prompt on **Start bulk registration** is FEATURE Phase 1 — not duplicated here.
- ℹ️ Controller analogue: local **Re-register** / `--local-reregister` (`docs/bugs/done/2026-12-26-FIXED-local-controller-certificate-rejected.md`); agents need enroll-time replace, not a second agent CLI subcommand.