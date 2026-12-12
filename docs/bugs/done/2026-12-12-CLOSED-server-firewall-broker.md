# Run the server firewall in a root firewall server beside an argusrm worker
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Start the server as root and launch a second process as the `argusrm` user. Stop if that user does not exist.
- 🔷 Keep the root process for firewall changes only. It listens on a Unix socket owned by `argusrm`.
- 🔷 Run the normal listeners, registration, and downloads as `argusrm`. Use RPC over the private socket whenever the worker needs to change the firewall.
- 🔷 Prefer forking if it works. Keep it as one server to start and manage.
- 🔷 Keep the direct firewall operations in `Net.NFTables` instead of adding a separate firewall class.
- 🔷 The caller changes are the next report. This report is the firewall server support.

### Success scenario

- Starting the daemon produces two processes in one service. The root parent is the firewall server and has no TCP listener. The child is `argusrm` and serves management TLS, registration TLS, downloads, and `argus.sock`.
- If `argusrm` does not exist, startup exits nonzero before opening sockets or touching nftables.
- Help and `--give-me-a-certificate` do not fork and do not start the firewall server.
- The firewall socket is `/run/argusrm/firewall.sock`, mode `0600`, owned by `argusrm`. A caller whose uid is not `argusrm` is rejected. RPC arguments cannot name a port or pass raw nftables text.
- If the worker disconnects, the firewall server enables the registration policy again. If either process exits, the other exits too.
- Worker call sites still use `Net.NFTables`. Switching them is not this change.

### Current behavior

- `server/main.vala` constructs `Application` in the only process. That process is root and calls `Net.NFTables` directly.
- `enable()` and `disable()` already return bool. Startup already uses those results.

### Codebase observed behavior

- [`server/main.vala`](../../../server/main.vala) calls `Argus.Shared.Tls.prefer_hybrid()` and then `new Application()`. [`shared/Tls.vala`](../../../shared/Tls.vala) `prefer_hybrid()` only sets an environment variable. It does not start a main loop or a worker thread.
- [`server/Application.vala`](../../../server/Application.vala) opens sqlite, calls `Ggit.init()`, and refuses to continue in `command_line()` when `Posix.geteuid()` is not 0. That check is before the listeners and the firewall.
- [`server/Application.vala`](../../../server/Application.vala) constructs `this.firewall` as `Net.NFTables` for the management port. [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) constructs `this.firewall` as `Net.NFTables` for the registration port with `established = true`.
- [`server/Registration.vala`](../../../server/Registration.vala), [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala), [`server/Net/SslConnection.vala`](../../../server/Net/SslConnection.vala), [`server/SQT/Agent.vala`](../../../server/SQT/Agent.vala), and the desk methods in [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) call `apply()`, `enable()`, or `disable()` on those properties and ignore the bool.
- [`server/tests/offering-test-application.vala`](../../../server/tests/offering-test-application.vala) is a separate `Application` used only by the offering harness. Its `firewall` property stays `Net.NFTables`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

- None.

### Proposed fix

- `main()` runs help and `--give-me-a-certificate` in-process. Anything else calls `Application.fork()`. That static method forks before `new Application()`. The parent stays root and runs the firewall server. The child drops to `argusrm`, keeps only `CAP_NET_BIND_SERVICE`, then constructs `Application`.
- The firewall server owns both `Net.NFTables` instances and answers the Firewall RPCs. Worker call sites stay on `Net.NFTables`.
- `disable()` is registered only for the registration table. Management calls do not send it.
- Creating the `argusrm` account and the systemd `RuntimeDirectory` are not in this proposal. Startup fails if the account is missing. The firewall server creates `/run/argusrm` itself.

#### 1. `server/vapi/libcap.vapi` — prctl and libcap

- Why: `prctl` and the capability names are not in the Vala 0.56 bindings. `prctl` comes from glibc. Narrowing the capability set uses libcap (`cap_init`, `cap_set_flag`, `cap_set_proc`). The include list is once on `namespace LibCap`.
- Where: New file.
- Depends on: None.

##### Add — new file `server/vapi/libcap.vapi`

```vala
/* Names match sys/prctl.h and sys/capability.h. sys/capability.h includes linux/capability.h. */

[CCode (cprefix = "", lower_case_cprefix = "", cheader_filename = "sys/prctl.h,sys/capability.h")]
namespace LibCap {

	public const int PR_SET_PDEATHSIG;
	public const int PR_GET_PDEATHSIG;
	public const int PR_GET_KEEPCAPS;
	public const int PR_SET_KEEPCAPS;

	[CCode (sentinel = "")]
	public int prctl (int option, ...);

	public const int CAP_CHOWN;
	public const int CAP_DAC_OVERRIDE;
	public const int CAP_DAC_READ_SEARCH;
	public const int CAP_FOWNER;
	public const int CAP_FSETID;
	public const int CAP_KILL;
	public const int CAP_SETGID;
	public const int CAP_SETUID;
	public const int CAP_SETPCAP;
	public const int CAP_LINUX_IMMUTABLE;
	public const int CAP_NET_BIND_SERVICE;
	public const int CAP_NET_BROADCAST;
	public const int CAP_NET_ADMIN;
	public const int CAP_NET_RAW;
	public const int CAP_IPC_LOCK;
	public const int CAP_IPC_OWNER;
	public const int CAP_SYS_MODULE;
	public const int CAP_SYS_RAWIO;
	public const int CAP_SYS_CHROOT;
	public const int CAP_SYS_PTRACE;
	public const int CAP_SYS_PACCT;
	public const int CAP_SYS_ADMIN;
	public const int CAP_SYS_BOOT;
	public const int CAP_SYS_NICE;
	public const int CAP_SYS_RESOURCE;
	public const int CAP_SYS_TIME;
	public const int CAP_SYS_TTY_CONFIG;
	public const int CAP_MKNOD;
	public const int CAP_LEASE;
	public const int CAP_AUDIT_WRITE;
	public const int CAP_AUDIT_CONTROL;
	public const int CAP_SETFCAP;
	public const int CAP_MAC_OVERRIDE;
	public const int CAP_MAC_ADMIN;
	public const int CAP_SYSLOG;
	public const int CAP_WAKE_ALARM;
	public const int CAP_BLOCK_SUSPEND;
	public const int CAP_AUDIT_READ;
	public const int CAP_PERFMON;
	public const int CAP_BPF;
	public const int CAP_CHECKPOINT_RESTORE;
	public const int CAP_LAST_CAP;

	[CCode (cname = "cap_flag_t", cprefix = "CAP_", has_type_id = false)]
	public enum CapFlag {
		EFFECTIVE,
		PERMITTED,
		INHERITABLE
	}

	[CCode (cname = "cap_flag_value_t", cprefix = "CAP_", has_type_id = false)]
	public enum CapFlagValue {
		CLEAR,
		SET
	}

	[Compact]
	[CCode (cname = "struct _cap_struct", free_function = "cap_free", has_type_id = false)]
	public class Cap {
		[CCode (cname = "cap_init")]
		public Cap ();
	}

	public int cap_set_flag (Cap cap, CapFlag flag, int ncap, [CCode (array_length = false)] int[] values, CapFlagValue value);
	public int cap_set_proc (Cap cap);
}
```

#### 2. `server/main.vala` — direct launch, otherwise `Application.fork`

- Why: Help and `--give-me-a-certificate` stay in this process. The split is the next call.
- Where: Replace `main()`.
- Depends on: §5.

##### Remove — the current `main()`

```vala
	int main(string[] args)
	{
		Argus.Shared.Tls.prefer_hybrid();
		var app = new Application();
		return app.run(args);
	}
```

##### Replace with — in-process for help and certificate, then fork

```vala
	int main(string[] args)
	{
		Argus.Shared.Tls.prefer_hybrid();
		foreach (var arg in args) {
			if (arg == "--help" || arg == "-h" || arg == "--give-me-a-certificate") {
				var app = new Application();
				return app.run(args);
			}
		}
		return Application.fork(args);
	}
```

#### 3. `server/meson.build` — link libcap

- Why: `cap_set_flag` and `cap_set_proc` come from libcap. The dependency name selects `server/vapi/libcap.vapi`. `server_vala_args` already passes that vapidir.
- Where: The server `deps` list, after `libnftables`.
- Depends on: §1.

##### Add — libcap dependency

After `dependency('libnftables'),` in the server `deps` array:

```vala
	dependency('libcap'),
```

##### Add — firewall server source

After `'Net/NFTables.vala',` in `sources`:

```vala
	'Net/FirewallServer.vala',
```

#### 4. `server/Net/FirewallServer.vala` — root process, two `Net.NFTables` instances

- Why: This is the firewall server. The constructor reads the socket and register configs into port properties and builds both tables. `uid`, `gid`, `child`, and `ready_fd` are construct properties. `serve()` binds the socket and watches the worker.
- Where: New file.
- Depends on: None.

##### Add — new file `server/Net/FirewallServer.vala`

```vala
namespace Argus.Server.Net
{
	/**
	 * Root nftables owner for the management and registration ports.
	 *
	 * Listens on ''/run/argusrm/firewall.sock''. Accepts only the
	 * ''argusrm'' uid.
	 * Construction reads both config files and builds both tables.
	 * Registration starts enforced with an empty allowlist.
	 * A closed worker connection enforces it again.
	 */
	public class FirewallServer : GLib.Object
	{
		/**
		 * Uid of the ''argusrm'' worker. Peer check and socket owner.
		 */
		public uint32 uid { get; construct; }

		/**
		 * Gid of the ''argusrm'' worker. Socket group.
		 */
		public uint32 gid { get; construct; }

		/**
		 * Worker pid. {@link serve} signals it when setup fails
		 * and returns when it exits.
		 */
		public Posix.pid_t child { get; construct; }

		/**
		 * Write end of the pipe the worker reads before it binds.
		 */
		public int ready_fd { get; construct; }

		/**
		 * Management TCP port from the socket config.
		 * Zero when that line is invalid.
		 */
		public uint16 management_port { get; private set; default = 0; }

		/**
		 * Registration TCP port from the register config.
		 * Zero when that line is invalid.
		 */
		public uint16 registration_port { get; private set; default = 0; }

		private NFTables management;
		private NFTables registration;
		private bool watching = false;

		/**
		 * Register ''Firewall'' and the handshake ''RPC-Daemon.hello''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Request.add_class(
				"Firewall", typeof(FirewallServer),
				"apply_management", "as",
				"enable_management", "",
				"apply_registration", "as",
				"enable_registration", "",
				"disable_registration", ""
			);
			OLLMrpc.Request.add_class(
				"RPC-Daemon", typeof(FirewallServer),
				"hello", "iss"
			);
		}

		/**
		 * Read both port configs and build both tables.
		 *
		 * A missing ''socket'' file uses {@link Argus.SOCKET_PORT}.
		 * A missing ''register'' file uses {@link Argus.REGISTER_PORT}.
		 * An invalid line leaves that port at zero and skips both tables.
		 */
		public FirewallServer()
		{
			Object();
			this.management_port = Argus.SOCKET_PORT;
			var socket_path = GLib.Path.build_filename(Argus.SERVER_SYSCONFDIR, "socket");
			var socket_text = "";
			try {
				GLib.FileUtils.get_contents(socket_path, out socket_text);
			} catch (GLib.Error e) {
				socket_text = "";
			}
			socket_text = socket_text.strip();
			if (socket_text != "") {
				var colon = socket_text.last_index_of(":");
				var port = 0;
				if (colon < 0 || !int.try_parse(socket_text.substring(colon + 1), out port) ||
					port < 1 || port > 65535) {
					GLib.printerr("error: socket port is invalid\n");
					this.management_port = 0;
				} else {
					this.management_port = (uint16) port;
				}
			}
			this.registration_port = Argus.REGISTER_PORT;
			var register_path = GLib.Path.build_filename(Argus.SERVER_SYSCONFDIR, "register");
			var register_text = "";
			try {
				GLib.FileUtils.get_contents(register_path, out register_text);
			} catch (GLib.Error e) {
				register_text = "";
			}
			register_text = register_text.strip();
			if (register_text != "") {
				var colon = register_text.last_index_of(":");
				var port = 0;
				if (colon < 0 || !int.try_parse(register_text.substring(colon + 1), out port) ||
					port < 1 || port > 65535) {
					GLib.printerr("error: register port is invalid\n");
					this.registration_port = 0;
				} else {
					this.registration_port = (uint16) port;
				}
			}
			if (this.management_port == 0 || this.registration_port == 0) {
				return;
			}
			this.management = new NFTables(this.management_port);
			this.registration = new NFTables(this.registration_port) {
				established = true
			};
		}

		/**
		 * Enable registration, bind the socket, then watch the worker.
		 *
		 * @return zero after the worker exits, or 1 when setup fails
		 */
		public int serve()
		{
			if (this.management_port == 0 || this.registration_port == 0) {
				Posix.kill(this.child, Posix.Signal.TERM);
				Posix.close(this.ready_fd);
				return 1;
			}
			if (!this.registration.enable()) {
				GLib.printerr("error: registration firewall was not enabled\n");
				Posix.kill(this.child, Posix.Signal.TERM);
				Posix.close(this.ready_fd);
				return 1;
			}
			if (!this.listen()) {
				Posix.kill(this.child, Posix.Signal.TERM);
				Posix.close(this.ready_fd);
				return 1;
			}
			uint8[] go = { 0 };
			if (Posix.write(this.ready_fd, go, 1) != 1) {
				Posix.close(this.ready_fd);
				Posix.kill(this.child, Posix.Signal.TERM);
				return 1;
			}
			Posix.close(this.ready_fd);
			var loop = new GLib.MainLoop();
			GLib.ChildWatch.add(this.child, (pid, status) => {
				loop.quit();
			});
			Posix.signal(Posix.Signal.TERM, () => {
				Posix.kill(this.child, Posix.Signal.TERM);
				loop.quit();
			});
			loop.run();
			return 0;
		}

		private bool listen()
		{
			var dir = "/run/argusrm";
			if (GLib.DirUtils.create_with_parents(dir, 0755) != 0) {
				GLib.printerr("error: could not create %s\n", dir);
				return false;
			}
			var socket = new OLLMrpc.Transport.SocketListen("/run/argusrm/firewall.sock");
			if (!socket.start()) {
				GLib.printerr("error: firewall socket did not bind\n");
				return false;
			}
			if (Posix.chown("/run/argusrm/firewall.sock", this.uid, this.gid) != 0) {
				GLib.printerr("error: could not give the firewall socket to argusrm\n");
				return false;
			}
			GLib.FileUtils.chmod("/run/argusrm/firewall.sock", 0600);
			return true;
		}

		private bool is_allowed_user(OLLMrpc.Request request)
		{
			var connection = request.connection as OLLMrpc.Transport.Connection;
			if (connection == null || connection.stream == null) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("firewall socket owner only")
				});
				return false;
			}
			if (!this.watching) {
				this.watching = true;
				connection.stream.closed.connect(() => {
					this.registration.enable();
				});
			}
			Linux.Socket.ucred cred = {};
			Posix.socklen_t len = (Posix.socklen_t) sizeof(Linux.Socket.ucred);
			var fd = connection.stream.get_socket().get_fd();
			if (Posix.getsockopt(fd, Posix.SOL_SOCKET, Linux.Socket.SO_PEERCRED, &cred, out len) != 0 ||
				cred.uid != this.uid) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("firewall socket owner only")
				});
				return false;
			}
			return true;
		}

		private Gee.ArrayList<GLib.InetAddress>? addresses(string[] values)
		{
			var list = new Gee.ArrayList<GLib.InetAddress>((a, b) => {
				return a.equal(b);
			});
			foreach (var value in values) {
				var address = new GLib.InetAddress.from_string(value);
				if (address == null) {
					return null;
				}
				list.add(address);
			}
			return list;
		}

		/**
		 * RPC: Answer the socket handshake. No version check.
		 *
		 * @param request firewall server RPC
		 * @param protocol client protocol number
		 * @param client client name
		 * @param version client version, ignored
		 */
		public void hello(OLLMrpc.Request request, int protocol, string client, string? version = null)
		{
			if (!this.is_allowed_user(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("s", Argus.VERSION)
			});
		}

		/**
		 * RPC: Replace the management allowlist.
		 *
		 * @param request firewall server RPC
		 * @param values dotted or colon addresses
		 */
		public void apply_management(OLLMrpc.Request request, string[] values)
		{
			if (!this.is_allowed_user(request)) {
				return;
			}
			var list = this.addresses(values);
			if (list == null) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("invalid address")
				});
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.management.apply(list))
			});
		}

		/**
		 * RPC: Enforce the management allowlist.
		 *
		 * @param request firewall server RPC
		 */
		public void enable_management(OLLMrpc.Request request)
		{
			if (!this.is_allowed_user(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.management.enable())
			});
		}

		/**
		 * RPC: Replace the registration allowlist.
		 *
		 * @param request firewall server RPC
		 * @param values dotted or colon addresses
		 */
		public void apply_registration(OLLMrpc.Request request, string[] values)
		{
			if (!this.is_allowed_user(request)) {
				return;
			}
			var list = this.addresses(values);
			if (list == null) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("invalid address")
				});
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.registration.apply(list))
			});
		}

		/**
		 * RPC: Enforce the registration allowlist.
		 *
		 * @param request firewall server RPC
		 */
		public void enable_registration(OLLMrpc.Request request)
		{
			if (!this.is_allowed_user(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.registration.enable())
			});
		}

		/**
		 * RPC: Stop enforcing the registration allowlist.
		 *
		 * @param request firewall server RPC
		 */
		public void disable_registration(OLLMrpc.Request request)
		{
			if (!this.is_allowed_user(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.registration.disable())
			});
		}
	}
}
```

#### 5. `server/Application.vala` — `fork()`

- Why: The split has to happen before the constructor. A static method runs before `new Application()`, so sqlite and `Ggit.init()` stay in the child.
- Where: `Application.fork()` immediately before the constructor. The root check in `command_line()`.
- Depends on: §1 and §4.

##### Add — `Application.fork()` before the constructor

Immediately before `public Application()`.

```vala
		/**
		 * Fork the daemon into a root firewall server and an argusrm worker.
		 *
		 * The child drops to ''argusrm'', keeps
		 * {@link LibCap.CAP_NET_BIND_SERVICE}, then constructs. The
		 * parent registers {@link Net.FirewallServer} and runs
		 * {@link Net.FirewallServer.serve}. It does not construct
		 * this class. ''--help'' and
		 * ''--give-me-a-certificate'' are handled in ''main'' and
		 * do not reach here.
		 *
		 * @param args process arguments
		 * @return process exit code
		 */
		public static int fork(string[] args)
		{
			if (Posix.geteuid() != 0) {
				GLib.printerr("root is required\n");
				return 1;
			}
			var worker = Posix.getpwnam("argusrm");
			if (worker == null) {
				GLib.printerr("error: user argusrm does not exist\n");
				return 1;
			}
			int[] pipe_fds = new int[2];
			if (Posix.pipe(pipe_fds) != 0) {
				GLib.printerr("error: could not create the ready pipe\n");
				return 1;
			}
			var pid = Posix.fork();
			if (pid < 0) {
				GLib.printerr("error: could not fork\n");
				return 1;
			}
			if (pid == 0) {
				Posix.close(pipe_fds[1]);
				if (LibCap.prctl(LibCap.PR_SET_PDEATHSIG, Posix.Signal.TERM) != 0) {
					Posix._exit(1);
				}
				uint8[] ready = new uint8[1];
				if (Posix.read(pipe_fds[0], ready, 1) != 1) {
					Posix._exit(1);
				}
				Posix.close(pipe_fds[0]);
				if (LibCap.prctl(LibCap.PR_SET_KEEPCAPS, 1) != 0) {
					Posix._exit(1);
				}
				Posix.gid_t[] groups = { worker.pw_gid };
				if (Linux.setgroups(groups) != 0 ||
					Posix.setgid(worker.pw_gid) != 0 ||
					Posix.setuid(worker.pw_uid) != 0) {
					Posix._exit(1);
				}
				int[] keep = { LibCap.CAP_NET_BIND_SERVICE };
				var caps = new LibCap.Cap();
				if (LibCap.cap_set_flag(caps, LibCap.CapFlag.PERMITTED, 1, keep, LibCap.CapFlagValue.SET) != 0 ||
					LibCap.cap_set_flag(caps, LibCap.CapFlag.EFFECTIVE, 1, keep, LibCap.CapFlagValue.SET) != 0 ||
					LibCap.cap_set_proc(caps) != 0) {
					GLib.printerr("error: could not keep the bind capability\n");
					Posix._exit(1);
				}
				var app = new Application();
				Posix._exit(app.run(args));
			}
			Posix.close(pipe_fds[0]);
			var firewall = new Net.FirewallServer() {
				uid = worker.pw_uid,
				gid = worker.pw_gid,
				child = pid,
				ready_fd = pipe_fds[1]
			};
			OLLMrpc.rpc_register();
			Net.FirewallServer.rpc_register();
			OLLMrpc.Request.register("Firewall", firewall);
			OLLMrpc.Request.register("RPC-Daemon", firewall);
			return firewall.serve();
		}

```

- `LibCap.prctl(LibCap.PR_SET_PDEATHSIG, Posix.Signal.TERM)` kills the child if the parent dies. `LibCap.prctl(LibCap.PR_SET_KEEPCAPS, 1)` keeps the permitted set across `setuid`. `new LibCap.Cap()` is an empty set; the two `cap_set_flag` calls put only `CAP_NET_BIND_SERVICE` in the permitted and effective sets, and `cap_set_proc` installs that set.
- The child waits on the pipe until the parent has the firewall socket open. `app.run()` uses `_exit` so the child does not flush the parent's stdio buffers.

##### Remove — daemon root sentence in the `command_line` docblock

```vala
		 * The process must be root. Otherwise it prints
		 * ''root is required'' and returns before certificates
		 * or the firewall. ''--help'' still prints.
```

##### Replace with — the worker is already `argusrm`

```vala
		 * {@link fork} checks root before the split. This method
		 * runs as ''argusrm'' in the worker. ''--help'' still prints.
```

##### Remove — daemon root check in `command_line()`

Delete these lines. `Application.fork()` already rejects a non-root daemon. `--give-me-a-certificate` still checks root inside `issue_local_certificate()`.

```vala
			if (Posix.geteuid() != 0) {
				command_line.printerr("root is required\n");
				return 1;
			}
```

#### 6. `docs/rpc-commands.md` — firewall server methods

- Why: A new `Request.add_class` entry is recorded with the change.
- Where: New section after `## Direction`.
- Depends on: §4.

##### Add — after the Direction bullets

```markdown
## Firewall server

Private root helper. Not a management or registration call.

Socket: `/run/argusrm/firewall.sock`, mode `0600`, owner `argusrm`. The firewall server checks `SO_PEERCRED` and accepts only uid `argusrm`.

The firewall server reads the management port from `/etc/argusrm/socket` and the registration port from `/etc/argusrm/register`. Missing files use `Argus.SOCKET_PORT` and `Argus.REGISTER_PORT`. The RPC arguments do not carry a port.

- `Firewall.apply_management` arguments `as`: address strings. Reply `retval` `b`.
- `Firewall.enable_management` arguments: none. Reply `retval` `b`.
- `Firewall.apply_registration` arguments `as`: address strings. Reply `retval` `b`.
- `Firewall.enable_registration` arguments: none. Reply `retval` `b`.
- `Firewall.disable_registration` arguments: none. Reply `retval` `b`.
- `RPC-Daemon.hello` arguments `iss`: protocol, client name, version. Reply `retval` `s` is `Argus.VERSION`. This is the socket handshake only.

There is no management disable call. An address that is not an IP string is `invalid address`. Any other uid is `firewall socket owner only`.

The firewall server implements them in `server/Net/FirewallServer.vala` by calling `Net.NFTables`. Existing worker call sites stay on `Net.NFTables`.
```

#### 7. `docs/meson.build` — valadoc inputs

- Why: New server sources are listed for valadoc.
- Where: The server source list, after `NFTables.vala`.
- Depends on: §3.

##### Add — after `'../server/Net/NFTables.vala',`

```vala
  '../server/Net/FirewallServer.vala',
```

### LLM

- ℹ️ Applied 2026-12-12. `ninja -C build server/argusrm-server` succeeded after the Vala fixes below. The caller report is still open. Do not restart the service until that lands: the worker is `argusrm` with only `CAP_NET_BIND_SERVICE` and still calls `Net.NFTables`.
- ℹ️ Compile fixes: port constants cast to `uint16`. `child` is `int` because `Posix.pid_t` cannot be a property. `uid` and `gid` are `set construct`, assigned from `(uint32)` casts. `getpwnam` is `unowned`. `SIGTERM` uses `GLib.Unix.signal_add`. Peer uid is `SO_PEERCRED` into a `uint32[3]` because `struct ucred` is incomplete without `_GNU_SOURCE` at the `linux/socket.h` include. Worker disconnect uses `stream.notify["closed"]`. Port setup is a `construct` block so the object initializer can set the properties.
- ℹ️ `enable()` and `disable()` already return bool. That work is closed.
- ℹ️ Caller changes, including async `firewall_send`, are `docs/bugs/done/2026-12-12-CLOSED-server-firewall-callers.md`. After the fork the worker is `argusrm` with only `CAP_NET_BIND_SERVICE`, so its current `Net.NFTables` calls fail until the callers move.
- ℹ️ `Application.fork` is a static method. Vala does not call `get_type()` from a static method, so class init, `Ggit.init()`, and sqlite stay inside `new Application()`, which the parent never calls.
- ℹ️ `server/vapi/libcap.vapi` binds `prctl` from glibc and `cap_init` / `cap_set_flag` / `cap_set_proc` from libcap. A scratch `valac` of that vapi produced `prctl(PR_SET_PDEATHSIG, SIGTERM)`, `cap_set_flag(..., CAP_NET_BIND_SERVICE, ...)`, and `cap_set_proc`. `Posix.SIGTERM` is deprecated; the proposal uses `Posix.Signal.TERM`.
- ℹ️ Package creation of the `argusrm` user, ownership of the database and TLS files, and the systemd `User=` / `RuntimeDirectory` stay out of this proposal. The firewall server creates `/run/argusrm` at runtime. Startup exits if `getpwnam("argusrm")` fails.
- ℹ️ The firewall server's `RPC-Daemon.hello` only finishes the Unix socket handshake. It is not the management hello in `server/Daemon.vala`.
- 🚫 Do not run `registration-certificate` or `registration-local-login` as part of applying this. They still clear `opt_data_dir` inside `new Application()` and then bind `/var/lib/argusrm`.
- ℹ️ 08:24:30 and 08:32:40 runs of those tests updated `/var/lib/argusrm`. Restart `argusrm-server` once after the last of those runs.
