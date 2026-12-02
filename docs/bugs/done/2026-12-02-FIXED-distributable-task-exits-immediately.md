# Distributable install starts, then the Windows process exits immediately

**Status:** ✅

### User decisions required

None.

### User reported

- ✔️ After Start the task now, the dialog should close, Tasks should open, and that run should be selected while it is running.
- ✔️ Clicking the machine row should tick the checkbox. The grid does not need row selection.
- ✔️ While the installer is downloading, the task log should say that the download started and that it ended.
- ✔️ If that file is already on the machine, do not download it again.
- 🔷 The install task failed. Find out why it did not install.
- 🔷 The service launch still fails and the exit code was not known. Find out why and fix it.
- 🔷 Distribution generally works. Close this. Distributing Argus over itself has not been tested.

### Success scenario

- The Windows service runs the installer through to completion.

### Current behavior

- Repro
  - Distributables, OLLMchat, snappr-win, Start the task now, twice (14:21 and 14:23).
- Server log `/var/log/argusrm/server.log`
  - `Task.submit` then `task 47 target 20 started 47` and `task 48 target 20 started 48`.
  - Download `GET /distributables/4c01f19b6e0c8b5da1ecc77fe7a7513c3059b991f47deacee9bfd6dc6a18173a.exe` from `192.168.88.244`, `200`, `67265995` bytes, both times.
  - `Command.stdin` then `Command.ended` about 20ms later. No stdout or stderr RPC.
- Command logs
  - `/var/log/argusrm/commands/2026/12/02/20-47.stdin` and `20-48.stdin` are `"C:\WINDOWS\TEMP\4c01f19b6e0c8b5da1ecc77fe7a7513c3059b991f47deacee9bfd6dc6a18173a.exe" /S`.
  - No `.stdout` or `.stderr` for those identifiers.
- Same file, launched from an SSH session as `alan` with `/S`
  - First run took about 6.5s.
  - `C:\Users\Alan\AppData\Local\OLLMchat` was created at 14:27, after the agent tasks.
  - Uninstall key `HKCU\...\Uninstall\OLLMchat`, `DisplayVersion` `1.4.21`.
  - Later runs with redirected stdio, and with `USERPROFILE` pointed at the system profile, still exited 0 in a few seconds.
- That SSH `/S` is what installed OLLMchat. The agent tasks did not.
- `task_target.success` is 2 for identifiers 47 and 48.
- Running that exe by hand opens the installer.
- The same exe with `/S`, started as LocalSystem by scheduled task `argus-nsis-test`, wrote `EXIT=0` to `C:\Windows\Temp\argus-nsis-test.txt`.
- Later install, 16:18, after the server restart
  - Controller hello `0.1.77`. Agent hello `0.1.63` at 16:18:14, then `0.1.77` at 16:18:18.
  - `task 51 target 20 started 51` at 16:18:25. No download `GET`. No `Command.stdin`, stdout, stderr, or ended.
  - Service log `C:\Windows\System32\config\systemprofile\AppData\Local\Microsoft\Windows\INetCache\argusrm\agent.log` (rewritten when the service started at 16:16). Last lines: `agent.task.run`, then `start downloading https://192.168.88.132:818/distributables/4c01f19b6e0c8b5da1ecc77fe7a7513c3059b991f47deacee9bfd6dc6a18173a.exe`. No `already downloaded`, no `download connected`, no `command` pid.
  - That exe is already `C:\Windows\Temp\4c01f19b6e0c8b5da1ecc77fe7a7513c3059b991f47deacee9bfd6dc6a18173a.exe`, 65MB, from 14:23. The next step in `Download.fetch` is that file check, then `Already downloaded` on the app socket. The debug line for that check was after the socket call.
  - `Task.logs` and `Task.watch` at 16:18:28, after the row was selected by hand.
  - The grid says Running because `started` is set and `ended` is 0. The log pane is a black `Gtk.TextView` and the buffer is empty.

### Codebase observed behavior

- [`agent/SQT/Task.vala`](../../agent/SQT/Task.vala) downloads `download_path`, then runs `"<temp>\<file>" /S` through [`agent/windows/Command.vala`](../../agent/windows/Command.vala) `start_in_session`.
- `Command.stdin` is sent only after `CreateProcess` succeeds, so the process did start.
- [`agent/Download.vala`](../../agent/Download.vala) keeps a non-empty temp file and emits `Already downloaded`. A new body is written to `name.partial`, then moved into place. `Download started` and `Download ended` go out on `progress`.
- `icacls` on that exe: `BUILTIN\Administrators:(I)(F)` and `NT AUTHORITY\SYSTEM:(I)(F)` only.
- The exe is NSIS 3.13, manifest `requestedExecutionLevel level="asInvoker"`.
- [`agent/windows/Command.vala`](../../agent/windows/Command.vala) `job_code` starts at `1` and changes only when a job exit message includes a process exit code.

### Debugging

#### Current debug output

```
14:21:47.964740: Task.vala:1008: task 47 target 20 started 47
14:21:48.104258: Download.vala:102: download GET /distributables/4c01f19b6e0c8b5da1ecc77fe7a7513c3059b991f47deacee9bfd6dc6a18173a.exe from 192.168.88.244
14:21:48.287443: Download.vala:148: download /distributables/4c01f19b6e0c8b5da1ecc77fe7a7513c3059b991f47deacee9bfd6dc6a18173a.exe 200 67265995 bytes
14:21:59.551572: Connection.vala:389: recv id=0 method=Command.stdin
14:21:59.571544: Connection.vala:389: recv id=0 method=Command.ended
```

```
14:23:22.769047: Task.vala:1008: task 48 target 20 started 48
14:23:22.847605: Download.vala:102: download GET /distributables/4c01f19b6e0c8b5da1ecc77fe7a7513c3059b991f47deacee9bfd6dc6a18173a.exe from 192.168.88.244
14:23:22.977940: Download.vala:148: download ...exe 200 67265995 bytes
14:23:31.003516: Connection.vala:389: recv id=0 method=Command.stdin
14:23:31.095560: Connection.vala:389: recv id=0 method=Command.ended
```

#### Debug code added

- [`server/SQT/Task.vala`](../../server/SQT/Task.vala) `finish` logs `target <identifier> exit <code>`. Remove that line after the Windows test records the code.

### Proposed fix

#### Phase UI — dialog and Tasks — ✔️

- Close the dialog when `Task.submit` returns the new target.
- Select the Tasks place and that target, and open its log.
- Machine grid uses `Gtk.NoSelection`. A row click toggles `picked`. The checkbox does not take the click itself, so the row handles it once.

#### Phase download log and reuse — ✔️

- `Command.stdout` gets `Download started` before the body and `Download ended` after it is stored.
- A temp file that is already there and not empty is `Already downloaded`. The body is not transferred.
- A new body is written to `name.partial` and moved into place only after every byte is stored.
- The server records the command identifier before `agent.task.run`, so those lines are not rejected.
- `Task.finish` logs `target <identifier> exit <code>`.

#### Phase install

- Dialog, Tasks selection, the row checkbox, download lines, and skipping a file already on disk are built and tested.
- The service still starts the temp exe with `/S` and the process exits in about 20ms. A normal session with the same `/S` already succeeds. Running that exe by hand opens the installer.
- Identifiers 47 and 48 both stored `success` 2. For this NSIS installer that is a script abort.
- Scheduled task `argus-nsis-test` ran that exe with `/S` as LocalSystem. `C:\Windows\Temp\argus-nsis-test.txt` is `EXIT=0`.
- [`agent/windows/Command.vala`](../../agent/windows/Command.vala) `start_in_session` now duplicates the session token at `SecurityImpersonation`, the level [`agent/windows/DesktopShare.vala`](../../agent/windows/DesktopShare.vala) uses.
- Installer `ArgusAgent-0.1.77-Setup.exe` is on snappr-win. One `argus-agent.exe` is running from `C:\Program Files\Argus`.
- Task 51 did reach the service. `agent.log` shows `agent.task.run` and `start downloading`, then the file stops. The service did not get as far as launching the exe. There is no timeout in that download that ends the task.
- The replacement is compiled: a newer hello for the same agent id takes `by_id`, then the old socket is stopped. `build/server/argusrm-server` is `0.1.78`. `/usr/bin/argusrm-server` is still the `0.1.77` process from 16:17.
- [`controller/tab/Tasks.vala`](../../controller/tab/Tasks.vala) now opens the log when the row is selected while the list is still loading, and an empty running log says `Waiting for the agent.` `build/controller/argusrm-controller` is `0.1.78`. The window on screen is `/usr/bin/argusrm-controller` `0.1.77`.
- Left: restart that server and that controller, then run the install again. A finished run is `Download started` or `Already downloaded`, then `Command.stdin` for the `/S` exe. The impersonation change is still unconfirmed, because no task since 47 and 48 has reached `Command.stdin`.

### LLM

- ℹ️ Download path from `2026-11-30-ISSUE-windows-distributable-install-flow.md` is working on this repro.
- ℹ️ `GLib.Shell.parse_argv` of the logged command line yields the temp path and `/S`.
- 🚫 Ruled out for the SSH user: missing `/S`, stdio redirection, and a system-profile `USERPROFILE`. Those runs exited 0.
- 🚫 LocalSystem `/S` exited 0, so the service environment is not what aborts the installer.
- ✔️ `start_in_session` now uses `SecurityImpersonation`. Packaged through `ArgusAgent-0.1.77-Setup.exe`. Confirmed only after a task reaches `Command.stdin`.
- ✔️ Dialog, row checkbox, and download log lines are built and tested.
- ⏳ Task 52, 17:02, agent `0.1.79`. Service `agent.log` ends at `already downloaded C:\WINDOWS\TEMP\….exe`. No `command` session line after that. Server has no `Command.stdout`. The controller shows `Waiting for the agent`. `watch` still holds the app-socket lock while it delivers `agent.task.run`, and `connection.call` locks that same mutex. `0.1.80` returns from the notification first. The main loop downloads, sends the line, then `Command.run` starts the process thread.
- ✅ 2026-12-02 task 58, agent 0.1.83, `launch service`, pid 11140, exit 0. User closed this report. Installing Argus over itself is `2026-12-02-ISSUE-windows-agent-self-upgrade.md`.
