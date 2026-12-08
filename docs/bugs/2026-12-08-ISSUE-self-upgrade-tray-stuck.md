# Windows self-upgrade leaves the tray on the listening screen

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 Self-upgrade installed the new version.
- 🔷 The tray stayed on the initial screen and never moved on.
- 🔷 It looked as if the service had not come back.

### Success scenario

- Applied in **0.1.127**. Install that agent on the machine directly. The running copy cannot upgrade itself to this build.
- A self-upgrade replaces the agent and starts the service.
- The tray leaves the listening screen and shows the management connection.
- The upgrade task receives the end of `install.log`, including `service is RUNNING`.

### Current behavior

- 18:03:15 task 81 downloaded the 0.1.126 installer (30395402 bytes) and the agent started it.
- 18:03:27 the new service logged `browsing` and listened on `127.0.0.1:4144` because `4142` was still taken. `4143` is SnapPR.
- 18:03:28 it said hello as 0.1.126 and posted the inventory. The tray was started.
- The certificate was already registered, so the service dialed the saved server and left the tray status on listening.
- 18:03:36 `Task.agent_boot` failed with `string value longer than 32767`. `install.log` is larger than one RPC string.
- 18:03:51 the server closed that socket (`Socket I/O timed out`). The tray had no registered status to move on to.

### Codebase observed behavior

- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `browse_poll` calls `attach_connection` when the server says the machine is already registered, and does not set `REGISTERED`.
- A browse that is not bulk sets `NEED_PIN` before that check, so an existing certificate still opens the PIN screen.
- A saved server row sets `REGISTERED` and does not dial.
- [`agent/OSQuery/Execute.vala`](../../agent/OSQuery/Execute.vala) `send_startup` sends the whole `install.log` as one string. The codec refuses a string longer than 32767.

### Debugging

#### Current debug output

None.

#### Debug code added (remove when complete)

None.

### Proposed fix

**A saved certificate is registered** ✔️

- The already-registered reply sets `REGISTERED`, stops the browse poll, and dials.
- A non-bulk browse with an existing `client.pem` does not ask for a PIN.
- A saved server row dials on service start.

**The install result fits in one call** ✔️

- `Task.agent_boot` is sent the last 30000 characters of `install.log`. That tail includes `service is RUNNING`.

### LLM

- ℹ️ The 0.1.126 service did start. The tray stayed on listening because the status never became `REGISTERED`.
- ℹ️ Linux `meson compile -C build` was not re-run. The previous attempt could not write the ninja deps log.
