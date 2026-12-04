# Windows tray shows Disconnect remote control when nothing is connected

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 The window from the Argus icon has a Disconnect remote control button.
- 🔷 That button is for an actual remote desktop connection. It was not requested on the ordinary status window.
- 🔷 There is no remote desktop connection, and the button is still there.

### Success scenario

- Left-click and right-click show **Disconnect remote control** only while a remote desktop read is still running.
- When that read stops, the button is gone and the hover text is the management connection sentence again.

### Current behavior

- The tray shows the button while `remote_active` is true.
- The service sets that flag when the Windows tunnel opens.
- The desktop read can stop after its retries, and the service leaves the flag set. The button stays.

### Codebase observed behavior

- [`agent/windows/tray/Tray.vala`](../../agent/windows/tray/Tray.vala) adds **Disconnect remote control** only when `remote_active` is true.
- [`agent/windows/Service.vala`](../../agent/windows/Service.vala) broadcasts `agent.desktop_active` true after `open_windows` returns, including when the relay join already failed.
- [`agent/Rdp/Tunnel.vala`](../../agent/Rdp/Tunnel.vala) `desktop_loop` returns when the read cannot continue. Nothing calls `relay_stop`, so the tray is not told the session ended.

### Debugging

#### Current debug output

None.

#### Debug code added (remove when complete)

None.

### Proposed fix

- ✔️ Return false from `open_windows` when the relay join fails, and do not tell the tray a session started.
- ✔️ When the desktop read stops on its own, stop the tunnel. That broadcasts `agent.desktop_active` false.
- ✔️ `AgentService.status` and `agent.status` set bit 8 while the tunnel exists. The tray copies that into `remote_active` so a reconnect does not keep a stale button.

### LLM

- ℹ️ Bit 8 is `256` in the existing status flags. Bits 0–7 are unchanged.
- ℹ️ A user disconnect still uses `AgentService.disconnect`. The read-ended path uses `relay_stop(false)` and does not report `FAIL_USER_DISCONNECTED`.
