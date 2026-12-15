# The command-line controller disconnects during hello

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Ran `sudo argusrm-controller-cli` on the server.
- 🔷 It printed `Connecting to the local Argus Remote Manager server...`, then `Session.vala:198: hello failed id=1: Client: disconnected`, then `Client: disconnected`.

### Success scenario

- `sudo argusrm-controller-cli` on the server prints a registration PIN and leaves registration open.
- A hello that the server rejects prints the server's reason, not `Client: disconnected`.

### Current behavior

- What you said
  - The command was `sudo argusrm-controller-cli` on the server.
- Observable outcome
  - The process printed the connecting line, then one critical line, then `Client: disconnected`.
  - It did not print a PIN.

```
Connecting to the local Argus Remote Manager server...
09:05:58.047317: G_LOG_LEVEL_CRITICAL :  : Session.vala:198: hello failed id=1: Client: disconnected
Client: disconnected
```

### Codebase observed behavior

- [`controller/cli/Application.vala`](../../controller/cli/Application.vala) connects to `argus.sock` under the server data directory and sends `RPC-Daemon.hello` before any PIN call.

```vala
this.rpc = new OLLMrpc.Client.SocketSession("", "",
    GLib.Path.build_filename(Argus.SERVER_DATA_DIR, "argus.sock")) {
    live_handles = true
};
this.rpc.connect.begin(new OLLMrpc.Request() {
    method = "RPC-Daemon.hello",
    args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
}, null, this.on_connect);
```

- The same file prints `connect_error` and stops when that hello does not open.

```vala
var opened = this.rpc.connect.end(res);
if (!opened) {
    this.cli.printerr("%s\n", this.rpc.connect_error);
    this.loop.quit();
    return;
}
```

- [`controller/cli/Application.vala`](../../controller/cli/Application.vala) shows critical lines always. Other levels are shown only with `--debug`.

- [`server/Daemon.vala`](../../server/Daemon.vala) answers hello with an error reply when the client is newer on the first two version numbers. That reply text is the two versions.

### Debugging

#### Current debug output

- Source: the terminal paste, 09:05:58, no `--debug`.
  - The fence in **Current behavior** is the whole capture.
  - Takeaway: the hello call was aborted with `Client: disconnected`. The server's reason is not in this capture.

- Source: `/var/log/argusrm/server.log` on this machine, read after 09:05.
  - No `RPC-Daemon.hello` line at 09:05. The next lines are 09:03 and 09:13 on the TLS management connection.
  - Takeaway: this machine's server did not handle that hello.

- Source: `meson test -C build offering-registration --print-errorlogs`, 2026-12-15 09:38, no root.
  - Unix hello and the PIN call both passed. The process later exited 1 on a different check.

```
ok controller unix connected
ok Offering.open returns six-digit pin
fail Offering.status accepted after accept
```

  - Takeaway: this harness does not reproduce `Client: disconnected` on hello.

- Source: `meson test -C build controller-cli-hello --print-errorlogs`, then `build/tests/argus-controller-cli-hello`, 2026-12-15 09:50, no root.
  - A private `argus.sock` with `live_handles` answered `RPC-Daemon.hello` the way `server/Daemon.vala` does.
  - The client used the CLI call: `argus-controller`, `Argus.VERSION`, `live_handles`.

```
ok controller hello
ok agent hello
ok older controller hello
```

  - Takeaway: a peer that speaks the current hello shapes does not drop the socket. `Client: disconnected` is not reproduced.

- Source: Ubuntu VM `ubuntu26.04` (`192.168.122.115`), 2026-12-15 10:34. Current tree built on the VM. Server forked as root, worker `argusrm`, private data dir, `--debug`.
  - Worker firewall hello succeeded. The server logged `staying up`. `argus.sock` is mode `0755`, owner `argusrm`. The data directory is mode `0700`.
  - Root `argusrm-controller-cli` and `argusrm` with `--pin` both printed `Client: disconnected`. `--debug` showed `Unrecognized type alias: Daemon` first.
  - User `alan` stopped at `Could not connect: Permission denied` and did not send hello.

```
Unrecognized type alias: Daemon
hello failed id=1: Client: disconnected
Client: disconnected
```

  - Takeaway: the server accepted hello and stayed up. The CLI closed the socket because it could not read the Daemon object.

- Source: same VM, 2026-12-15 10:36, after `OLLMrpc.Daemon.rpc_register()` in the command-line controller.
  - Root `argusrm-controller-cli --debug` logged `connect ok hello id=1` and printed a registration PIN. The process was then stopped by the 8 second timeout while it waited.

```
connect ok hello id=1
Registration PIN: 821242
```

  - Takeaway: hello stays open and the PIN is printed.

#### Debug code added (remove when complete)

None.

### LLM

- ✅ 2026-12-15: User confirmed closed.
- ℹ️ The paste is the whole CLI stderr. `--debug` would also show the warning from the socket close.
- ℹ️ `Client: disconnected` is the client aborting the pending hello after the socket drops. It is not the version-mismatch text from [`server/Daemon.vala`](../../server/Daemon.vala).
- ℹ️ At 09:05:50 this machine started `ssh -p 8022 alan-key@roojs.com`, and that host started `lxc-console -n argusrm` in the same second. The hello time is 09:05:58.
- ℹ️ Inside that container, at 09:32, `/var/lib/argusrm/argus.sock` and `argus.sock.fd` were listening, and TCP 817 and 818 were listening. `argusrm-server` had been running since Dec 14 11:39. The container log was not read. Host user `alan-key` cannot read `/var/lib/lxc/argusrm`.
- ℹ️ Installed CLI and server on this machine are 0.1.148 from Dec 14 10:14. The container binaries were not compared.
- ✔️ 2026-12-15: `offering-registration` unix hello and `Offering.open` pin succeeded without root. stderr also has `Operation not permitted (you must be root)` from nftables before those checks. The failing check is `Offering.status accepted after accept`.
- ℹ️ The harness client name is `offering-test`. It uses the registration test server, not `argusrm-controller-cli`.
- ✔️ 2026-12-15: `controller-cli-hello` passed. Current controller (object reply), agent (string reply), and controller `0.1.147` (string reply) all opened. The test disconnects the session before the next hello. Dropping the session without `disconnect()` segfaults in `BufferStream.close` on the `.fd` watch. That crash is after a successful hello. It is not the first-hello `Client: disconnected`.
- ℹ️ `tests/controller-cli-hello.vala` is an in-process peer. It is not `argusrm-controller-cli` and it is not the forked server.
- ✔️ 2026-12-15: On the VM, the forked server's firewall hello succeeded and the process stayed up. Root and `argusrm` CLI hellos then failed with `Unrecognized type alias: Daemon`, then `Client: disconnected`. The worker log shows `hello argus-controller 1 0.1.151` and the process was still running afterward.
- ℹ️ [`controller/cli/Application.vala`](../../controller/cli/Application.vala) calls `OLLMrpc.rpc_register()` and does not call `OLLMrpc.Daemon.rpc_register()`. [`controller/Application.vala`](../../controller/Application.vala) and [`controller/android/Application.vala`](../../controller/android/Application.vala) do call it. The server reply for a controller at 0.1.148 or newer is a Daemon object.
- ℹ️ User `alan` cannot open the socket. The data directory is mode `0700` and owned by `argusrm`. That failure is `Permission denied`, before hello.
- ✔️ 2026-12-15: [`controller/cli/Application.vala`](../../controller/cli/Application.vala) now calls `OLLMrpc.Daemon.rpc_register()` with the other registrations. On the VM, root hello logged `connect ok hello id=1` and printed `Registration PIN: 821242`.
- `docs/bug-fix-process.md`
- `controller/cli/Application.vala`
- `server/Daemon.vala`
- `docs/rpc-commands.md`
- `docs/rpc-upgrades.md`
