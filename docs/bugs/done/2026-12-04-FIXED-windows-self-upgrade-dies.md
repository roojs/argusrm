# Windows self-upgrade dies and the agent searches again

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Self-upgrade runs `"C:\WINDOWS\TEMP\<hash>.exe" /S`, then `Download started`, `Download ended`, then `The server is not running this command.` and `Command failed (exit 127)`.
- 🔷 The Windows machine then shows that it is not registered and starts searching for a server.
- 🔷 Searching is wrong. This machine already has a known server.
- 🔷 The agent has not come back and has not tried to start itself.
- 🔷 Self-upgrade is failing. This is a critical path.

### Success scenario

- This fix was applied in **0.1.97**. Check it on a management server and a Windows agent that are 0.1.97 or newer. The installed copy shows its version; a copy older than 0.1.97 does not have this fix. The current tree is 0.1.108, which includes 0.1.97.
- A newer Argus installer, started by the running agent, replaces that agent.
- Stopping the service during that install does not kill the installer.
- The installer starts `argus-agent` again.
- The new process connects to the saved server.
- It does not open the listening search when that server is already stored.
- The task stays open until the new process reports `install.log`.
- A log that contains `service is RUNNING` completes the task.
- The grid does not show exit 127 from `The server is not running this command.` for that upgrade.

### Current behavior

- The controller shows the silent installer command, the download lines, then `The server is not running this command.` and exit 127.
- On the Windows machine the tray goes to not registered and searches for a broadcast.
- The service does not come back on its own.

### Codebase observed behavior

- `server/SQT/Task.vala` `sweep` writes `The server is not running this command.` and exit 127 when the agent is connected and `Command.agents` has no live socket for that command.
- `server/Net/SslListen.vala` calls `sweep` as soon as a known agent connects, before `Task.agent_boot`.
- `agent/windows/Command.vala` starts an installer with `CreateProcessW` inside the service process. The service job kills that child when `sc stop` or `taskkill` ends `argus-agent.exe`.
- `packaging/windows/argusrm-agent.nsi` `StopArgusForUpgrade` stops the service and kills `argus-agent.exe` before it copies files and runs `sc start`.
- A silent install that is not already `/RELAUNCHED` starts itself again with `schtasks` and waits. That second process is outside the service job, so the currently installed agent can still be upgraded.
- `agent/windows/TrayServer.vala` and `agent/Application.vala` enter the broadcast search when `client.pem` is missing, without reading a saved server row.
- `agent/OSQuery/Execute.vala` `send_startup` returned before `Task.agent_boot` when `osqueryi` was missing, so a replaced agent never reported the install.

### Debugging

#### Current debug output

None.

#### Debug code added (remove when complete)

None.

### Proposed fix

**Installer survives the service stop** ✔️

- Why: the installer is a child of the service. The service job ends those children when the service stops, so `sc start` never runs.
- `shared/windows/bindings.h` starts that process with `PROC_THREAD_ATTRIBUTE_JOB_LIST`, so it is only in the command job.
- `agent/windows/Command.vala` uses that start for a service command. The process is already in the job, so it is not assigned again.

#### Replace with

```c
static inline BOOL argus_create_in_job(HANDLE job, const wchar_t *app,
	wchar_t *command, void *env, const wchar_t *cwd, STARTUPINFOW *startup,
	DWORD flags, PROCESS_INFORMATION *info)
```

**Sweep leaves a started command for the new agent** ✔️

- Why: the reconnecting agent is connected, and the old command socket is gone. `sweep` was closing the upgrade before `agent_boot` could store the install log.
- `sweep` skips a target that already has a stdin log. `agent_boot` closes it.

**A saved server is not a search** ✔️

- Why: the tray and the process treated a missing `client.pem` as "never registered" and listened for a broadcast.
- Startup reads `server.sqlite`. A saved row is registered and is dialed. The broadcast search runs only when there is no saved row and no certificate.

**The replacement still reports the install** ✔️

- `send_startup` calls `Task.agent_boot` even when osquery is missing.
- A fresh `install.log` without `service is RUNNING` yet is read again for up to twenty seconds.

### LLM

- ✅ 2026-12-09 the user confirmed a self-upgrade completed.
- ℹ️ The exit 127 line is only written by `sweep`.
- ℹ️ `connection_lost` already leaves a target alone when its stdin log exists. `sweep` now does the same.
- ℹ️ Third-party installers use the same service launch. If the job-list start fails, the old `CreateProcessW` path still runs.
- ✔️ Applied in 0.1.97. `CHANGELOG.md` records it under `[0.1.97]`. Later unreleased versions through 0.1.108 include that change. The management server has to be running this `sweep`, and the Windows agent has to be 0.1.97 or newer, before the next self-upgrade can be checked.
- 🚫 Do not wipe a saved server and start a broadcast search because the certificate was refused during an upgrade. That path was not changed. A machine with a saved row no longer enters the search at startup.
