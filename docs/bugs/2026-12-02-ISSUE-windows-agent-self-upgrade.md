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

None yet. The next step is to run the 0.1.84 installer over the agent that is on snappr-win and read `install.log`.

### LLM

- ℹ️ Closed distributable reports: `2026-12-02-FIXED-distributable-task-exits-immediately.md`, `2026-11-30-FIXED-windows-distributable-install-flow.md`.
- ℹ️ The installer is a child of the service. Stopping that service during the install can end the task before `Command.ended`.
- 🚫 Do not take the signed-in user's token for this install.
