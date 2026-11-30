# Windows distributable install tasks fail end-to-end (OLLMchat on test Windows)

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Distributables install flow: queueing install (e.g. **OLLMchat** / Llama Chat) on the **test Windows** machine fails **every** time tried from the controller.

### Success scenario

- Upload installer to Distributables, open Install, select test Windows host, **Start the task now** → task shows on **Tasks**, target runs, agent **downloads** the installer from the server, runs silent setup, task ends with success (or a clear installer error in logs), `programs` eventually shows the new version.

### Current behavior

- Repro (operator)
  - Distributables → double-click (today) product → pick machine → **Start the task now**.
  - Task is created but run **does not successfully install** on snappr-win test Windows (repeated attempts).
- UI gaps (same session)
  - **Existing** column in install dialog often **empty** even when software may be present (name match / sync — to verify per machine).
  - No navigation to Tasks after submit.
- Code path (observed in tree, not yet re-run with fresh logs on snappr-win)
  - Controller builds command `"<original-filename>.exe" /S` and sets `task.dist_version_id` — `controller/store/Distributable.vala`.
  - Server validates `dist_version_id` on submit — `server/SQT/Task.vala`.
  - Scheduler sends `Argus.Command` with **command line only** — `server/Command.vala` has `identifier`, `command`, `environment`, `cwd`; **no** download path field in the repo.
  - Windows agent runs `cmd.exe /c` with that string — `agent/windows/Command.vala`; no step fetches `packages/distributables/{sha256}.exe` from the download socket before spawn.
  - `agent/Download.vala` exists and works for osquery paths; **not** wired for distributable tasks.

### Codebase observed behavior

- [`controller/store/Distributable.vala`](../../controller/store/Distributable.vala) — `submit()` sets `command = "\"" + product.filename + "\" /S"` and `dist_version_id = product.version_id`; file lives on server under SHA256 name, not on the agent as `product.filename`.
- [`server/SQT/Distributable.vala`](../../server/SQT/Distributable.vala) — completed upload stored at `packages/distributables/{sha256}.exe`; `distributable_version.path` holds relative path for HTTP GET.
- [`server/Command.vala`](../../server/Command.vala) — no `dist_url_path` (or equivalent) on wire object.
- [`docs/bugs/done/2026-11-22-CLOSED-windows-fleet-upgrade-strategy.md`](../../docs/bugs/done/2026-11-22-CLOSED-windows-fleet-upgrade-strategy.md) — **Phase W0** documented `dist_url_path` on `Argus.Command`, server `Task.run` population, agent fetch-before-run; marked closed/parked — **not present** in current Vala (grep empty).
- [`server/SQV/DistributeMachine.vala`](../../server/SQV/DistributeMachine.vala) — `existing` from `programs` where `programs.name = $name`; wrong or missing DisplayName → empty **Existing** (separate from download failure).

### Debugging

#### Current debug output

None captured this session for the failing OLLMchat task — need snappr-win `task_target` logs and agent command stdout/stderr on next repro.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### Phase W0 — Download installer before run (root cause)

- Why: agents do not have the uploaded `.exe` under the original upload name; only the server stores `packages/distributables/{sha256}.exe`. Running `"Foo-Setup.exe" /S` locally fails immediately (file not found) regardless of product.
- Re-apply the W0 design from `docs/bugs/done/2026-11-22-CLOSED-windows-fleet-upgrade-strategy.md`:
  - Add `dist_url_path` `s` to shared/server/agent `Argus.Command` (register order preserved on wire).
  - When `Task.run` (or dispatch path) builds the command for a row with `dist_version_id > 0`, load `distributable_version.path` and set `dist_url_path` to `"/" + path` (leading slash).
  - Windows `Command.run`: if `dist_url_path` non-empty, `Download.fetch`, rewrite `command` to quoted temp path + original flags (e.g. `/S`).
  - Document in `docs/rpc-commands.md`.
- Android agent: stderr + exit 127 “not supported” until distributable install is defined there (per parked doc).

#### Phase W0.1 — Verify on snappr-win with OLLMchat

- After W0 lands: one distributable install to test Windows; capture Tasks target logs and `programs` row for product name.
- If **Existing** still empty while Add/Remove Programs shows the app, compare `distributable.name` to `programs.name` from inventory (NSIS `ProductName` / registry DisplayName).

#### Phase UI — (tracked in FEATURE report)

- Installer button, Tasks navigation, Existing highlighting: `docs/bugs/2026-11-30-FEATURE-distributables-installer-ui.md` — not required to fix download failure.

### LLM

- 💩 Failure mode on agent is likely exit code from `cmd` when executable missing — confirm with task logs on repro.
- ℹ️ `docs/bugs/done/2026-11-17-CLOSED-windows-exe-distribution.md` assumed download step in fleet upgrade follow-up; W0 was not merged.
- ⏳ Next debug pass: controller submit → DB `task` + `task_target` → server dispatch notification → agent log under `Argus.LOG_DIR` for that `identifier`.
- 🚫 Do not “fix” by copying filename-only command without fetch — masks root cause.