# User-side policy when staff take control of a desktop

**Status:** ⏳

### User decisions required

- 💩 **Permission levels** — user proposed **Always allow** (default) and **Requires authorization**. Confirm that two-level model, or add others (e.g. **Never allow**, **Allow when idle**, per-controller trust).
- 💩 **Where the setting lives** — local only (tray / agent on the machine), server-pushed policy for managers, or both (server may tighten but not loosen below user choice).
- 💩 **What “Requires authorization” means** — every **Take control** request, only when someone is at the keyboard, and whether **30 minutes idle** still auto-allows without a prompt (Phase 6.5 in `docs/bugs/2026-11-17-remote-desktop.md`).

### User reported

- 🔷 Managers and similar roles do not want staff to take over their PC remotely without permission.
- 🔷 There should be a **user-side** option — a permission layer for remote takeover.
- 🔷 Default should stay **allow all the time** (today’s behavior).
- 🔷 Another layer is **requires authorization**; no other levels named yet.

### Success scenario

- Signed-in user chooses a **remote control policy** on the agent (Windows tray first).
- **Always allow** — **Take control** works as today: no consent step; tray may still show **Remote control active** and **Disconnect**.
- **Requires authorization** — on **Take control**, the agent waits for explicit user consent before opening the desktop stream; the controller RDP page shows that the machine is **waiting for authorization** instead of hanging or looking broken.
- Denial or timeout is reported to the controller with a clear status message (not a generic failure).
- Default for new installs and upgrades is **Always allow** so existing fleet behavior does not change until the user opts in.

### Current behavior

- Product
  - Any enrolled operator with access can press **Take control**; the Windows agent opens sharing without asking the signed-in user.
  - CHANGELOG (recent): removed the Windows tray permission prompt (`agent.desktop` / `AgentService.allow`) so sharing attaches immediately.
- Windows agent
  - [`agent/windows/Service.vala`](../../agent/windows/Service.vala): `relay_start` opens the tunnel without a consent gate; `agent.desktop_active` notifies the tray when control is active.
  - [`agent/windows/tray/Tray.vala`](../../agent/windows/tray/Tray.vala): handles `agent.desktop_active`, **Disconnect remote control**, and status UI; no `agent.desktop` listener or consent balloon in the current tree.
- Controller
  - [`controller/tab/Asset/Machine/General.vala`](../../controller/tab/Asset/Machine/General.vala): **Take control** → `Relay.start` → RDP tab; no “waiting for user authorization” state wired.
- Wire (documented, not used end-to-end today)
  - [`docs/rpc-commands.md`](../../docs/rpc-commands.md): `AgentService.allow`, notification `agent.desktop` — intended tray consent path from Phase 6.5.

### Codebase observed behavior

- [`docs/bugs/2026-11-17-remote-desktop.md`](2026-11-17-remote-desktop.md) Phase 6.5 — tray ask before Remote Desktop when someone is at the keyboard; idle auto-allow; controller notice while waiting; optional operator **Force** off by default.
- [`docs/bugs/done/2026-11-30-CLOSED-windows-rdp-session-takeover.md`](done/2026-11-30-CLOSED-windows-rdp-session-takeover.md) — takeover via sharing session shipped; pre-takeover tray consent described but not re-enabled after prompt removal.
- [`server/Rdp/Relay.vala`](../../server/Rdp/Relay.vala) + [`shared/Rdp.vala`](../../shared/Rdp.vala) — `relay.status` steps; may need a new state or message for “waiting for authorization” / “user denied”.
- Linux agent — no equivalent tray policy UI yet (Phase 7 in remote-desktop plan).

### Debugging

#### Current debug output

- None — design / feature capture only.

#### Debug code added (remove when complete)

- None.

### Proposed fix

#### Phase 1 — policy model and persistence

- Define an enum (e.g. `AlwaysAllow`, `RequireAuthorization`) stored per machine (registry / agent config file on Windows).
- Default `AlwaysAllow` on upgrade and fresh install.
- Expose read/write via tray (settings or submenu) without putting controls in the window header bar.

#### Phase 2 — Windows consent path when `RequireAuthorization`

- On `relay.start`, if policy is `RequireAuthorization` and an interactive session exists, service notifies tray (`agent.desktop` with operator identity); block tunnel until `AgentService.allow(true)` or timeout/deny.
- Tray: balloon or small dialog — Allow / Deny; optional reuse of idle-time auto-allow only if user decision **💩** approves it.
- Service reports denial/timeout to relay → controller `relay.status` (new or existing sentence in `Argus.Rdp.State`).

#### Phase 3 — controller UX

- RDP tab and toasts show **Waiting for authorization on this machine.** until allow or failure.
- Machine General **Take control** still opens the tab; no silent failure.

#### Phase 4 — optional fleet policy (defer unless **User decisions required** chooses server push)

- Server-stored policy template or per-agent row; agent pulls on connect; cannot widen past user-chosen minimum if “local wins” rule applies.

### LLM

- ℹ️ Process: `docs/bug-fix-process.md`, `docs/guide-to-writing-bug-reports.md`, `docs/rpc-commands.md` on any wire change.
- ℹ️ Related: `docs/bugs/2026-11-17-remote-desktop.md` Phase 6.5; `docs/plans/5.15-windows-desktop-takeover-architecture.md`.
- ℹ️ Distinct from `2026-11-30-ISSUE-android-rdp-take-control-crash.md` (false **desktop active** / relay timing) — this feature is consent policy, not Android stability.
- 🚫 Do not re-enable mandatory tray ask for everyone — only when user selects **Requires authorization** or server policy demands it.
- ⏳ **Force** override for operators stays out of scope until user asks; Phase 6.5 listed it as separate.