# Windows upgrade leaves the tray on the opening screen

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 A self-upgrade from 0.1.128 to 0.1.129 installed.
- 🔷 The agent did not seem to restart and stayed stuck.
- 🔷 The controller shows the machine connected.

### Success scenario

- Applied in **0.1.130**. The connected 0.1.129 service can take this installer. The open tray does not repair itself.
- After the upgrade the tray shows the management connection.
- The controller stays on connected, and the upgrade task ends once the new service has started.

### Current behavior

- Upgrade from 0.1.128 to 0.1.129
  - The installer ran and the new service said hello.
  - The upgrade task ended with exit 0.
  - The controller lists the machine connected.
  - The tray window stayed on the opening screen.
- Local ports after that start
  - The agent is listening on 4144 and has no tray client.
  - SnapPR is listening on 4143.
  - The tray process is connected to 4143.

### Codebase observed behavior

- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) binds the first of 4142–4151 that is free at that moment. During the upgrade 4142 was still held, so this start used 4144.
- [`agent/windows/tray/Tray.vala`](../../agent/windows/tray/Tray.vala) `connect_service` keeps the first port that accepts a TCP connection, then sends `AgentService.hello`. A failed hello retries from 4142 and hits the same port again.

```vala
chosen = port;
break;
```

### Debugging

#### Current debug output

- `/var/log/argusrm/server.log` around the 0.1.129 upgrade

```text
11:42:26.634230: hello argus-agent 1 0.1.129
11:42:35.785917: agent_boot caller 82 running 1
11:42:35.786534: task 82 target 82 ended 0
```

- Windows `agent.log` at the new process start

```text
11:42:25.109466: failed to bind TCP listener 127.0.0.1:4142
11:42:25.110481: failed to bind TCP listener 127.0.0.1:4143
11:42:25.110481: tray rpc listening on 127.0.0.1:4144
11:42:26.677713: starting tray
11:42:26.713092: watching the server connection
```

- `netstat` on the machine after the upgrade

```text
127.0.0.1:4143 LISTENING 1544
127.0.0.1:4143 ESTABLISHED 1544  from 6624
127.0.0.1:4144 LISTENING 5316
```

### Proposed fix

**The tray keeps the port that answers the agent handshake** ✔️

- A TCP accept is not enough. `AgentService.hello` has one second to succeed. A miss closes that socket and the next port is tried.
- Each port waits 500ms, then tries to bind.

#### Replace with

```vala
// agent/windows/tray/Tray.vala connect_service
// A port that does not finish AgentService.hello within one second
// is skipped. The next port is tried.
if (!hello_ok) {
    this.rpc.disconnect();
    continue;
}
```

```vala
// agent/windows/TrayServer.vala start
GLib.Thread.usleep(500 * 1000); // 500ms
if (listen.start()) {
    this.local_listen = listen;
    bound = true;
    GLib.debug("tray rpc listening on 127.0.0.1:%d", port);
    break;
}
```

### LLM

- ✅ 2026-12-09 the user confirmed a self-upgrade completed.
- ℹ️ 0.1.128 stayed connected from 11:24:25 until this upgrade. The double dial from 0.1.127 did not return.
- ℹ️ PID 1544 is the SnapPR tray that already owned 4143. PID 5316 is `argus-agent.exe` on 4144.
- ℹ️ Linux `meson compile` was not re-run.
