# Installing a newer Argus agent over the one that is running

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 Distribution generally works. Distributing Argus over itself has not been tested.
- 🔷 Self-upgrade is the remaining critical item.
- 🔷 Success before backup cleanup is unclear. NSIS is not expected to detect whether the agent is connected. That check is probably not wanted, because it is not possible.
- 🔷 Remove the connected-state requirement. Success is that it installed and the process is running.

### Success scenario

- A newer Argus installer, started by the running agent, replaces that agent.
- The install is a success when the new files are in place and `argus-agent` is running.
- `C:\Program Files\Argus\install.log` shows the service stop, the file replace, the service start, and that running state.

### Current behavior

- A third-party installer launched by the 0.1.83 service as LocalSystem completed. Task 58 exited 0.
- The Argus installer stops `argus-agent`, kills `argus-agent.exe` and `argus-tray.exe`, renames in-use executables, then copies the new files and starts the service.
- That path has not been run as a distributable task.
- 0.1.84 writes `install.log` in the install directory. It has not been installed.

### Codebase observed behavior

- [`packaging/windows/argusrm-agent.nsi`](../../packaging/windows/argusrm-agent.nsi) — `ArmRollback` copies `$INSTDIR` to a same-volume sibling before `File /r`. `WaitServiceRunning` polls `sc query`. `.onInstFailed` swaps the backup back when that poll does not see `RUNNING`.
- [`agent/windows/Task.vala`](../../agent/windows/Task.vala) — an installer command sets `service` so the process is LocalSystem.
- [`agent/windows/Command.vala`](../../agent/windows/Command.vala) — `service` skips the signed-in user token and calls `CreateProcessW`.

### Debugging

#### Current debug output

None for an Argus-over-Argus install.

#### Debug code added (remove when complete)

None.

### Proposed fix

Near term only: extend `packaging/windows/argusrm-agent.nsi` with an Apache Maka–style rollback (sibling full-tree backup on the same volume, swap back on `.onInstFailed` / `Abort`, witness `argus-agent.exe`, version marker). No separate C watchdog and no VSS/ReFS clone APIs — Win32 file ops and existing `sc.exe` only.

**Installer success** ✔️

- After `sc start`, poll `sc query` until `argus-agent` is `RUNNING` (bounded timeout, logged).
- That is the success premise: the files were installed and the process is running.
- Delete the sibling backup only after that running check.
- If the service never reaches `RUNNING`, `Abort` so `.onInstFailed` swaps the backup back.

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
- ✔️ `packaging/windows/argusrm-agent.nsi` backs up `$INSTDIR` to `$INSTDIR.pre-upgrade-backup` with `xcopy`, writes `rollback-version.txt` from the uninstall `DisplayVersion`, and deletes that backup only after `sc query` reports `RUNNING`. `.onInstFailed` renames the failed tree to `$INSTDIR.pre-upgrade-aside` and the backup back to `$INSTDIR`, then creates and starts the service. A later run keeps a backup whose marker matches the registered version.
- ℹ️ Apache Maka NSIS rollback (merged PR on `apache/maka`, issue 2142) — mechanics adopted, not their registry layout.
- 🚫 No connected-state gate, pending-upgrade marker, or agent-side backup deletion. 🔷 2026-12-03: success is installed files and a running process.
- ℹ️ `Service.service_main` sets `SERVICE_RUNNING` before `application.run()`. `sc query` seeing `RUNNING` is the process-up check for this issue.
- ℹ️ The service command is in a job without kill-on-job-close. A third-party installer (task 58) kept running after the service stop. The Argus installer can too, which is why an `sc query` poll is possible.
- ✔️ 2026-12-03 packaged `C:\msys64\tmp\argusrm\dist-windows\ArgusAgent-0.1.86-Setup.exe`. Not run over the live agent yet.
- ℹ️ That build also needed `TrayServer` to use `Application.server` for `client_newer` and `stand_down`, and the tray to use `GLib.TimeSpan.HOUR`. The installed Vala binding has no `GLib.USEC_PER_HOUR`.
