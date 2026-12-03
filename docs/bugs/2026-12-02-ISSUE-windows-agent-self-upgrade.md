# Installing a newer Argus agent over the one that is running

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Distribution generally works. Distributing Argus over itself has not been tested.
- 🔷 Self-upgrade is the remaining critical item.

### Success scenario

- A newer Argus installer, started by the running agent, replaces that agent and the machine comes back on the controller.
- `C:\Program Files\Argus\install.log` shows the service stop, the file replace, and the service start.

### Current behavior

- A third-party installer launched by the 0.1.83 service as LocalSystem completed. Task 58 exited 0.
- The Argus installer stops `argus-agent`, kills `argus-agent.exe` and `argus-tray.exe`, renames in-use executables, then copies the new files and starts the service.
- That path has not been run as a distributable task.
- 0.1.84 writes `install.log` in the install directory. It has not been installed.

### Codebase observed behavior

- [`packaging/windows/argusrm-agent.nsi`](../../packaging/windows/argusrm-agent.nsi) — `StopArgusForUpgrade` runs before `File /r`. `LogSet on` in `.onInit`.
- [`agent/windows/Task.vala`](../../agent/windows/Task.vala) — an installer command sets `service` so the process is LocalSystem.
- [`agent/windows/Command.vala`](../../agent/windows/Command.vala) — `service` skips the signed-in user token and calls `CreateProcessW`.

### Debugging

#### Current debug output

None for an Argus-over-Argus install.

#### Debug code added (remove when complete)

None.

### Proposed fix

Near term only: extend `packaging/windows/argusrm-agent.nsi` with an Apache Maka–style rollback (sibling full-tree backup on the same volume, swap back on `.onInstFailed` / `Abort`, witness `argus-agent.exe`, version marker). No separate C watchdog and no VSS/ReFS clone APIs — Win32 file ops and existing `sc.exe` only.

**Success before backup cleanup**

1. **Required (NSIS):** After `sc start`, poll until `argus-agent` is `RUNNING` (bounded timeout, logged). If not, trigger the rollback swap and fail the install (`Abort` where possible so `.onInstFailed` runs).
2. **Optional (agent):** Leave the sibling backup until the new service reaches a connected management-server state, then delete the backup and clear a pending-upgrade marker. Defers cleanup until the controller sees the machine again without a second helper process.

**Scope**

- Backup `$INSTDIR` only. Registration and `server.sqlite` stay under the user data dir and are not part of the tree swap.
- Maka-style rollback covers installer-time failures. `Quit` paths without `Abort` may still leave a broken partial tree; retention + marker allows a cautious re-run adoption (same idea as Maka RECOVERY).
- A pure-C post-install watchdog (Datadog-style) is out of scope until this path is exercised on snappr-win.

**Still separate:** stopping the service during install can end the distributable task before `Command.ended` on the controller.

### LLM

- ℹ️ Closed distributable reports: `2026-12-02-FIXED-distributable-task-exits-immediately.md`, `2026-11-30-FIXED-windows-distributable-install-flow.md`.
- ℹ️ The installer is a child of the service. Stopping that service during the install can end the task before `Command.ended`.
- 🚫 Do not take the signed-in user's token for this install.
- ⏳ Validate baseline on snappr-win: run current installer over the running agent and read `install.log` before or in parallel with NSIS rollback work.
- ⏳ Reference pattern: Apache Maka NSIS rollback (merged PR on `apache/maka`, issue 2142) — adopt mechanics, not their product-specific registry layout.
