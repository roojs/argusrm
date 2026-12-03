# SnapPR install is waiting on an error popup nobody can see

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 Using the task to install SnapPR, the command log keeps dumping the exe name and 0.7 seconds of CPU.
- 🔷 That output is not helpful.
- 🔷 The write-up did not say, in plain words, what happened or what the logon-task error means.
- 🔷 From our side, a jammed install must be stopped or failed. Do not leave it hanging, and do not read another program's window text.
- 🔷 Stopping the stuck install is fine. Find out why the install does not succeed.

### Success scenario

- A program that keeps running but uses no more CPU for a minute is stopped.
- The task ends as failed, with one line saying it was stopped because it made no progress.
- The same CPU line is not added again while nothing is changing.

### Current behavior

- What you saw
  - The task log prints the installer's long temp filename and `0.7s cpu`, again every five seconds.
  - SnapPR itself printed nothing into that log.
- What the install did
  - It downloaded and started. It copied SnapPR into `C:\Program Files\Media Outreach\SnapPR`.
  - That part worked. The program files are on disk.
- Where it stopped
  - After the copy, the installer tried to create a Windows scheduled task named `SnapPR`.
  - That task is how SnapPR starts its tray program each time someone logs on to the PC.
  - It creates the task for whoever is running the installer, and does not name the person at the keyboard.
  - Argus runs the installer as the Windows service account. Windows refused that account for a "only when a user is logged on" task.
  - The message from Windows is `No mapping between account names and security IDs was done.` `schtasks` then exits 1.
  - The installer shows that as `Could not register the SnapPR logon task (error 1).`
- Same command as Alan
  - Run as `desktop-gitpjff\alan`, the same `schtasks /Create` succeeds.
- What that left behind
  - The installer first turned off the existing `SnapPR` and `SnapPR Watch` tasks. Those were set to run as Alan.
  - It did not create them again, so both are still disabled. SnapPR will not start at logon until they are turned back on.
- Why you cannot click it
  - Argus started the installer as the Windows service, not as the person at the keyboard.
  - A program started that way does not appear on the normal desktop.
  - The popup is open. It is not on your screen. There is nothing to click, so the install waits forever.
- Why the log looks like that
  - Argus cannot see the popup.
  - Every five seconds, while the installer is silent, Argus writes the program name and how much processor time it has used.
  - The installer is sitting still, so that stays at 0.7 seconds, and the same line is added again.

### Codebase observed behavior

- [`server/SQT/Task.vala`](../../server/SQT/Task.vala) tells the agent to run the installer with `/S`, which means a quiet install with no wizard.
- [`agent/windows/Task.vala`](../../agent/windows/Task.vala) still starts that installer as the Windows service account. The window never lands on the signed-in desktop.
- [`agent/windows/Command.vala`](../../agent/windows/Command.vala) writes `name + " " + cpu + "s cpu"` into the task log every five seconds when the installer prints nothing.
- The installer's own log, `C:\Program Files\Media Outreach\SnapPR\install.log`, is where the real error was written. The last lines are the scheduled-task command, then the popup text.

### Debugging

#### Current debug output

None.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### Why

- The installer is still running and has stopped using the CPU. Argus keeps the task open and repeats the CPU line.
- We do not read the popup. A minute with no extra CPU is the jam.

#### Phase stop — end a stalled program — ✔️

- In [`agent/windows/Command.vala`](../../agent/windows/Command.vala) `activity`, remember the last CPU tick count, when it last changed, and the last line sent.
- Fields: `cpu_ticks`, `cpu_moved`, `cpu_sent`.
- Send the CPU line only when that text is different from `cpu_sent`.
- If the tick count is unchanged for 60 seconds, stop every process still in the job and send one failure line.
- The task then ends with that process exit code.

#### Replace with

```vala
		/**
		 * CPU ticks last read for {@link live}.
		 */
		private uint64 cpu_ticks;

		/**
		 * Monotonic time, in microseconds, when {@link cpu_ticks} last changed.
		 *
		 * Zero means no sample yet.
		 */
		private int64 cpu_moved;

		/**
		 * Last idle line sent on ''Command.stderr''.
		 *
		 * The same text is not sent again.
		 */
		private string cpu_sent = "";
```

```vala
			if (read && (this.cpu_moved == 0 || ticks != this.cpu_ticks)) {
				this.cpu_ticks = ticks;
				this.cpu_moved = now;
			}
			var line = name + " " + cpu + "s cpu\n";
			if (this.cpu_moved != 0 && now - this.cpu_moved >= 60 * 1000000) {
				if (this.job_processes != null) {
					foreach (var tracked in this.job_processes.values) {
						Win32.TerminateProcess(tracked.handle, 1);
					}
				}
				line = "Stopped. This program is still running but has not " +
					"used any more CPU, so the task was ended.\n";
			}
			if (line == this.cpu_sent) {
				return "";
			}
			this.cpu_sent = line;
			return line;
```

### LLM

- ℹ️ Installer is NSIS 3.12, product SnapPR 2.1.63. Task 61, target 20, process 2596, parent `argus-agent` pid 1012. Started 12:41:34. CPU times still kernel 1093750 and user 5468750. No child process. Main thread wait `UserRequest`.
- ℹ️ Popup flag 16 is an error icon. NSIS `Exec: success` only means `schtasks.exe` started, not that the task was created. The script then shows the popup because the exit code was 1.
- ℹ️ Command in the installer log: `schtasks /Create /F /TN "SnapPR" /SC ONLOGON /RL LIMITED /IT /TR "C:\Program Files\Media Outreach\SnapPR\snappr-tray-task.bat"`.
- ℹ️ `install.log` was empty on the first look, then 72228 bytes after the copy. The process CPU times never moved after that.
- 🚫 The CPU line is not output from SnapPR.
- 🚫 The copy did not fail. The hang is the popup after the copy.
- ✔️ `activity` now sends a CPU line only when the text changes. After 60 seconds with the same tick count it calls `TerminateProcess` on each job handle and sends the failure line. Child handles are opened with `PROCESS_TERMINATE` so that stop can reach them.
- ⏳ Process 2596 was still the old agent when this was written. The new behavior is in the tree, not on snappr-win until that agent is installed.
- ℹ️ 60 seconds is the stall limit. A program that uses any more CPU within that minute keeps running.
- ✔️ 2026-12-03: the same `schtasks /Create /SC ONLOGON /RL LIMITED /IT` command succeeds as `Alan` and fails as `NT AUTHORITY\SYSTEM` with `No mapping between account names and security IDs was done.` The probe task was deleted.
- ✔️ The service account can create that task when the command also names `/RU Alan`. This installer does not pass `/RU`. Argus only supplies `/S` and cannot change the command inside the exe.
- 🚫 The file copy is not the failure. The logon-task registration is.
