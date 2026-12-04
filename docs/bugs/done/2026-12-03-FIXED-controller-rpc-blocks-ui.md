# The controller window freezes when a server call does not return

**Status:** ✅ (2026-12-04 — user has not seen the freeze since the socket timeouts landed.)

### User decisions required

None.

### User reported

- 🔷 The controller seems to have hung.
- 🔷 Restarting Argus is not a solution. It must not lock up again.

### Success scenario

- A management call that gets no reply ends, and the window accepts input again.
- One app-socket peer that stops reading does not stop the server from serving the other peers.
- A call that the server answers still completes as soon as the reply arrives.

### Current behavior

- The controller window stopped accepting input.
- Tool calls: process list, gdb backtrace of `argusrm-controller`, `ss` on port 817, read of `/var/log/argusrm/server.log`, read of `/var/log/argusrm/agent.log`.
- The controller main thread was inside `g_application_run`, in `TlsSession.send_head`, blocked in `g_socket_condition_timed_wait` while reading the TLS reply.
- The server process did not schedule again after `17:39:02`. Its last log line is `disk backup requested` after `OSQuery.sync`. The local agent still received that `event.osquery`.
- Unread bytes sat on the server's app socket, including the controller's next request and a later handshake.
- The server process was restarted later from outside this change. The code below is what stops the same wait from lasting forever.

### Codebase observed behavior

- [`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) opens the management session with `call_timeout_seconds` 5.
- [`libocrpc/Client/TlsSession.vala`](../../../../OLLMchat/libocrpc/Client/TlsSession.vala) `send_head` sets the socket blocking and then parses the reply on the calling thread. That thread is the GTK thread.
- [`libocrpc/Client/Session.vala`](../../../../OLLMchat/libocrpc/Client/Session.vala) `wait_response` arms a main-loop timeout. That source does not run while `send_head` is blocked in the read.
- [`libocrpc/Transport/ReplyInputStream.vala`](../../../../OLLMchat/libocrpc/Transport/ReplyInputStream.vala) only applies its deadline when a read returns `WOULD_BLOCK`. A blocking socket read does not return that.
- GLib applies `GSocket.timeout` inside `g_socket_condition_timed_wait`, including when the caller passes no deadline.
- [`server/Net/SslListen.vala`](../../../server/Net/SslListen.vala) accepts app-socket connections and [`libocrpc/Transport/Connection.vala`](../../../../OLLMchat/libocrpc/Transport/Connection.vala) `write` flushes on that same thread. A flush that waits forever never returns to the main loop.

### Debugging

#### Current debug output

- `/var/log/argusrm/server.log`, lines at the end of the stall:

```text
17:39:02.517317: G_LOG_LEVEL_DEBUG : Connection.vala:389: recv id=0 method=OSQuery.sync conn=0x5ef4e6251570
17:39:02.597572: G_LOG_LEVEL_DEBUG : Database.vala:181: disk backup requested
```

- `/var/log/argusrm/agent.log`, the same second:

```text
17:39:02.601775: G_LOG_LEVEL_DEBUG : Application.vala:584: event.osquery
```

- Controller gdb, main thread, trimmed:

```text
g_socket_condition_timed_wait
g_input_stream_read
oll_mrpc_transport_reply_input_stream_real_read
oll_mrpc_bin_stream_parse
oll_mrpc_client_tls_session_real_send_head_co
g_main_context_iteration
g_application_run
argus_controller_main
```

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✔️ 1. `server/Net/SslListen.vala` — `listen`: bound app-socket waits

**Why:** A TLS read or write that waits forever never returns to the server main loop. Other peers, including the controller, then get no reply.

**Where:** `listen`, first lines of the `incoming` handler, before the TLS handshake.

**Depends on:** none.

#### Add

Set a 15 second inactivity timeout on the accepted socket. GLib uses it for condition waits.

```vala
				conn.socket.timeout = 15;
```

### ✔️ 2. `controller/dialog/Bootstrap.vala` — `use`: honor the call timeout

**Why:** `send_head` reads the reply on the GTK thread. The session's `call_timeout_seconds` is a main-loop source, so it does not run during that read. `GSocket.timeout` does.

**Where:** `use`, inside the existing `configure_tls` handler, after the certificate and trust are set. `configure_tls` runs after the TCP socket exists and before `send_head`.

**Depends on:** none.

#### Add

Copy `call_timeout_seconds` onto the underlying socket.

```vala
				var base_stream = tls.base_io_stream as GLib.SocketConnection;
				if (base_stream != null && rpc.call_timeout_seconds > 0) {
					base_stream.socket.timeout = rpc.call_timeout_seconds;
				}
```

### LLM

- ℹ️ The running `/usr/bin/argusrm-controller` and `/usr/bin/argusrm-server` do not contain this change until they are rebuilt and installed.
- ℹ️ While a call is waiting, the window still does not redraw until the socket timeout or the reply. The wait can no longer be unbounded. Removing the blocking parse in `TlsSession.send_head` would let the main loop run during the wait. That file is in OLLMchat and is not part of this change.
- ℹ️ The server stall matches a socket wait that started after `backupDB` returned: the agent had already received `event.osquery`, the process used no CPU, and context switches stayed still. A 15 second socket timeout makes that wait fail the one connection. `Connection.write` already closes on that error.
- 🚫 Do not treat a process restart as the fix.
- ℹ️ Unix-socket clients of `SocketListen` are unchanged. The stall observed here was on the TLS app socket, after the Unix broadcast had already returned.
- ✅ 2026-12-04: user closed this. The freeze has not come back. Both timeouts are in tree: `SslListen` 15s, `Bootstrap` `call_timeout_seconds`.
