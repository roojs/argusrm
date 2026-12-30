# Registration: bulk auto-accept prompt, force re-enroll, agent background retry

**Status:** ⏳

### User decisions required

- 💩 **Force re-enroll:** When bulk is open and enroll returns **already registered** for the **same** registration request / cert identity as the pending attempt, may the server **remove or replace** the existing agent row automatically? (Operator intent: manager is forcing registration.)
- 💩 **Background retry cadence:** Interval, backoff, and ceiling when registration port or bulk is not open — must not hammer the registration server.
- 💩 **Progression steps:** Which milestones the agent service reports (and retries between) after cert is saved — e.g. management hello, steady RPC, initial inventory/upload — vs a single “registered” flag.
- 💩 **Auto accept prompt** copy and whether **Yes** calls `Offering.auto_accept` before or after `Offering.open`.

### User reported

- 🔷 After **Start bulk registration**, operator should be prompted **Auto accept new machines?** — **Yes** default and primary, **No** turns it off.
- 🔷 Common ops flow: `argusrm-agent --clear-cert` → **already registered** → clear on server; when bulk is open and the agent shows the **same** identity (`registration.cer`), server should allow forced re-registration (detail in `docs/bugs/2026-12-30-ISSUE-registration-certificate-rejected-reregister.md`).
- 🔷 Registration should be **hands-off** once the operator has pointed the agent at a management server (CLI **IP** / `--server`, or LAN DNS / broadcast when available).
- 🔷 The **agent service** should **keep trying in the background** to register on that target — not a one-shot `--request` that blocks or exits and leaves the operator waiting on the terminal.
- 🔷 Retries must be **polite**: periodic attempts with backoff so the registration server is not hammered.
- 🔷 Until the machine is fully healthy on the management server, the agent should follow a **series of steps** (discover bulk / enroll / accepted / management connect / data flowing) — not “failed once, stop”.
- 🔷 CLI should report where it is in that journey: registered, or **trying to register** (and on which target), or **already trying** on the same IP if the operator runs the command again; bare `argusrm-agent` should not feel like a dead end.
- 🔷 Reduce friction; **keep security** (no open enrollment without bulk window / PIN rules in `docs/rpc-commands.md`).

### Success scenario

| Area | Done when |
| --- | --- |
| Controller | **Start bulk registration** shows auto-accept prompt; **Yes** is default; desk opens with auto accept on. |
| Server + bulk | Same-machine re-enroll during open bulk clears stale server row when request identity matches; new cert enroll completes. |
| Agent — hands-off | After a target server is known (CLI IP sticks until success), the **service** owns retry; operator can walk away. |
| Agent — polite | Registration attempts use backoff; no tight loop on closed registration port or repeated enroll errors. |
| Agent — progression | Service works toward enroll + connect + sync (Phase 3); **controller** three-step pie on Registration → Current in `docs/bugs/2026-12-30-FEATURE-agent-list-system-info-received.md`. |
| Agent — CLI | Non-blocking status: “will register when bulk is available” / “retrying…” / “already registering with \<host\>” / “registered and connected”. |
| Security | No PIN bypass; force clear only under bulk + matching request. |

### Current behavior

| Area | Today |
| --- | --- |
| Start bulk | [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) `on_bulk_registration_clicked` → DNS notice → `Offering.open` only; **no** auto-accept prompt. |
| Auto accept | Toggle on Pending desk after bulk is open (`Offering.auto_accept`). |
| Already registered | Bulk enroll: same accepted `request_hash` → **already registered**; operator deletes agent on controller. |
| CLI `--request` + IP | [`shared/Register.vala`](../../shared/Register.vala) `try_batch`: loops up to **~3 minutes**, **10 s** sleep, only while **foreground CLI** runs; retries mainly when connect fails (`INTERNAL_ERROR` / “not open”); many errors exit immediately. |
| After CLI exits | Linux **service** does not continue the same enroll/retry story for a saved target IP; Windows tray/LAN paths partially probe in [`shared/Register.vala`](../../shared/Register.vala) (`probe` / browse) but not unified with CLI IP persistence. |
| Pending enroll | `try_connection` can block in-process on accept/reject while CLI runs; not service-wide background state. |
| Post-register health | Separate daemon connect path; no single “steps toward upload complete” narrative for operators. |

### Operator flow today (pain)

```
operator:  argusrm-agent --request --server <IP>   (terminal blocked or gives up)
operator:  waits, re-runs, or deletes server row manually (cert path)
```

### Target flow (hands-off after IP)

```
operator:  argusrm-agent --request --server <IP>   →  “Registering with <IP>; agent will keep trying.”
service:   backoff timer  →  probe registration  →  enroll when bulk open  →  save cert  →  connect management  →  sync
operator:  argusrm-agent   →  “Registered” or “Trying to register with <IP> (bulk not open yet).”
```

### Agent service progression (target — CLI / daemon)

| Step | Agent is trying to… | Operator-visible (example) |
| --- | --- | --- |
| 1 | Remember target (`--server`, last CLI IP, DNS, or broadcast) | Using management server \<host\>. |
| 2 | Reach registration socket (polite probe) | Waiting for registration on \<host\>… |
| 3 | Enroll (bulk `0000` when desk open) | Queued / waiting for accept… |
| 4 | Persist management cert | Registered; connecting… |
| 5 | `RPC-Daemon.hello` / steady session | Connected to \<host\>. |
| 6 | Post **system_info** / routine sync | (Controller pie step 3 on Registration → Current.) |

Between steps: **backoff retry**, not spin. Terminal `--request` **kicks** step 1–2 and returns; service continues.

### Agent target states (CLI / service)

| State | Operator sees (example) |
| --- | --- |
| Registered + healthy | Registered and connected to \<server\>. |
| Working toward it | Trying to register with \<server\>. Next attempt in … (optional). |
| Same CLI again | Already trying to register with \<server\>. |
| No target yet | No management server configured; use `--request --server` or LAN discovery. |

### Proposed fix (phases)

#### Phase 1 — Controller auto-accept prompt

- On **Start bulk registration**, after DNS notice (or before open): Adw dialog **Auto accept new machines?** — default **Yes** (`suggested-action`), **No** cancels auto accept only.
- **Yes:** `Offering.open` then `Offering.auto_accept` true (order per 💩).
- **No:** `Offering.open` only; desk behaves as today.

#### Phase 2 — Bulk force re-enroll (server)

- When `Offering.enroll` batch + bulk open + matching `request_hash`, remove or supersede stale **agent** row and continue enroll (same as ISSUE cert-rejected log).
- Must **not** apply when bulk closed, PIN-only, or request does not match.
- `docs/rpc-commands.md`, `docs/rpc-upgrades.md`, `server/tests/offering-registration.vala`.

#### Phase 3 — Agent background registration (service-owned)

- **Persist target** in agent SQLite or existing server row: CLI `--server` / `--request` host, `argusrm-server.lan`, or last valid broadcast.
- **Service timer** (not CLI loop): run progression steps above until step 5 (and 6 if in scope) succeed; reuse [`shared/Register.vala`](../../shared/Register.vala) enroll helpers from a single non-blocking driver.
- **Backoff:** e.g. longer interval after repeated “registration closed” / connection failures; reset shorter when bulk opens or enroll returns `pending`; cap max interval (💩).
- **Do not hammer:** one registration attempt per backoff window; avoid parallel enrolls; status `Offering.ping` only on an open pending connection (existing pattern).
- **CLI changes:** `--request` with IP sets target, starts or confirms service retry, prints status, **returns** unless 💩 wants optional `--wait`.
- **Linux + Windows:** align tray/service semantics; lift `try_batch`’s 3-minute foreground cap into indefinite service retry with backoff.

#### Phase 4 — Status API / CLI (optional polish)

- D-Bus or `argusrm-agent --status` exposing current step + target for scripts.
- 💩 scope.

### LLM

- ℹ️ User (2026-12-30): hands-off after IP; background polite retry; stepped path until management has full agent data — not operator waiting on `--request` response.
- ℹ️ `try_batch` today is CLI-bound ~3 min / 10 s — starting point, not the end state.
- ℹ️ Cert-rejected + server row: `docs/bugs/2026-12-30-ISSUE-registration-certificate-rejected-reregister.md`.
- ℹ️ Parent-id estate: restart/re-register often enough; this FEATURE is registration UX and service behaviour.