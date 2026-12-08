# Remote install stays on Waiting for the agent

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 Remote install seems clogged and may not be working.
- 🔷 It says waiting for the client and nothing happens.

### Success scenario

- This fix was applied in **0.1.123**. The Windows agent that receives the install has to be 0.1.123 or newer. Install that build on the machine. The copy that is running now dropped the task, so start a new install after that.
- A remote install shows `Download started` or `Already downloaded`, then the installer runs.
- The task log leaves `Waiting for the agent.`

### Current behavior

- 16:25, task 80, agent 78, server 0.1.114, Windows agent 0.1.119.
- The controller uploaded a distributable, submitted the task, and the task screen stayed on `Waiting for the agent.`
- The server log recorded `task 80 target 78 started 80` and then no download and no `Command.stdout`.
- The Windows service log recorded `agent.task.run`, then `ArgusSharedSQTTask`, and the agent kept sending `OSQuery.sync`.

### Codebase observed behavior

- [`agent/Application.vala`](../../agent/Application.vala) registers `Argus.Shared.SQT` before `Argus.Agent.SQT.Task`. Shared [`Task.rpc_register`](../../shared/SQT/Task.vala) takes the wire name `Argus.Task`. The agent register then throws `duplicate register of alias 'Argus.Task'`.
- The service log at startup is `uncaught error: duplicate register of alias 'Argus.Task'`.
- [`agent/Application.vala`](../../agent/Application.vala) `agent.task.run` returns when the object is not `Argus.Agent.SQT.Task`. The warning is the type name `ArgusSharedSQTTask`.
- [`server/SQT/Task.vala`](../../server/SQT/Task.vala) sends a shared `Argus.Task`. The agent would run that object if the wire name built `Argus.Agent.SQT.Task`.

### Debugging

#### Current debug output

- Source: Windows service `C:\Windows\System32\config\systemprofile\AppData\Local\Microsoft\Windows\INetCache\argusrm\agent.log`, 2026-12-08 16:30, after the service started.

```text
16:30:07.654552: G_LOG_LEVEL_CRITICAL : file agent/argus-agent.exe.p/windows/Task.c: line 82: uncaught error: duplicate register of alias 'Argus.Task' (oll-mrpc-bin-stream-error-quark, 1)
```

- Source: the same file, 16:25, task 80.

```text
16:25:16.340054: G_LOG_LEVEL_DEBUG : Application.vala:657: agent.task.run
16:25:16.340054: G_LOG_LEVEL_WARNING : Application.vala:705: ArgusSharedSQTTask
```

#### Debug code added (remove when complete)

None.

### Proposed fix

**The agent task replaces the shared alias** ✔️

- Why: `Argus.Shared.SQT.rpc_register` maps `Argus.Task` to the shared row. Registering that name again threw, so the received object stayed the shared row and the handler returned.
- Startup still calls the shared register first. The agent `rpc_register` then unsets `alias_to_gtype` for `Argus.Task` and registers this subclass. A received task is the subclass, and `run` is called on it.

### LLM

- ✔️ Applied in 0.1.123.
- ℹ️ Task 80 is already marked started. The 0.1.119 agent dropped that notification. A new install after 0.1.123 is the check.
- ℹ️ The running server is `/usr/bin/argusrm-server` 0.1.114. It already sends `Argus.Task`. This fix is the Windows agent.
- ℹ️ Controller text is `Waiting for the agent.`
