# Run the server firewall in a root broker beside an argusrm worker
**Status:** ⏳

### User decisions required

- 💩 Review the code proposal below before it is applied.

### User reported

- 🔷 Start the server as root and launch a second process as the `argusrm` user. Stop if that user does not exist.
- 🔷 Keep the root process for firewall changes only. It listens on a Unix socket owned by `argusrm`.
- 🔷 Run the normal listeners, registration, and downloads as `argusrm`. Use RPC over the private socket whenever the worker needs to change the firewall.
- 🔷 Prefer forking if it works. Keep it as one server to start and manage.
- 🔷 Keep the direct firewall operations in `Net.NFTables` instead of adding a separate firewall class.

### Success scenario

- Starting the daemon produces two processes in one service. The root parent is the firewall broker and has no TCP listener. The child is `argusrm` and serves management TLS, registration TLS, downloads, and `argus.sock`.
- If `argusrm` does not exist, startup exits nonzero before opening sockets or touching nftables.
- Help and `--give-me-a-certificate` do not fork and do not start the broker.
- Opening and closing the registration desk and refreshing the management allowlist still work. Only the broker calls `Net.NFTables`.
- The broker socket is `/run/argusrm/firewall.sock`, mode `0600`, owned by `argusrm`. A caller whose uid is not `argusrm` is rejected. RPC arguments cannot name a port or pass raw nftables text.
- The worker does not listen until the initial management and registration firewall calls succeed.
- If the worker disconnects, the broker enables the registration policy again. If either process exits, the other exits too.

### Current behavior

- `server/main.vala` constructs `Application` in the only process. That process is root and calls `Net.NFTables` directly.
- `enable()` and `disable()` already return bool. Startup already uses those results.

### Codebase observed behavior

- [`server/main.vala`](../../server/main.vala) calls `Argus.Shared.Tls.prefer_hybrid()` and then `new Application()`. [`shared/Tls.vala`](../../shared/Tls.vala) `prefer_hybrid()` only sets an environment variable. It does not start a main loop or a worker thread.
- [`server/Application.vala`](../../server/Application.vala) opens sqlite, calls `Ggit.init()`, and refuses to continue in `command_line()` when `Posix.geteuid()` is not 0. That check is before the listeners and the firewall.
- [`server/Application.vala`](../../server/Application.vala) constructs `this.firewall` as `Net.NFTables` for the management port. [`server/Offering/Network.vala`](../../server/Offering/Network.vala) constructs `this.firewall` as `Net.NFTables` for the registration port with `established = true`.
- [`server/Registration.vala`](../../server/Registration.vala), [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala), [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala), [`server/SQT/Agent.vala`](../../server/SQT/Agent.vala), and the desk methods in [`server/Offering/Network.vala`](../../server/Offering/Network.vala) call `apply()`, `enable()`, or `disable()` on those properties and ignore the bool.
- [`server/tests/offering-test-application.vala`](../../server/tests/offering-test-application.vala) is a separate `Application` used only by the offering harness. Its `firewall` property stays `Net.NFTables`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

- None.

### Proposed fix

- `main()` runs help and `--give-me-a-certificate` in-process. Anything else calls `Application.fork()`. That static method forks before `new Application()`. The parent stays root and runs the broker. The child drops to `argusrm`, keeps only `CAP_NET_BIND_SERVICE`, then constructs `Application`.
- The broker owns both `Net.NFTables` instances. The worker talks to it through `Net.FirewallClient`, which has the same `apply()`, `enable()`, and `disable()` signatures. Call sites that already use those methods stay as they are.
- `disable()` is registered only for the registration table. The management client has no disable method.
- Creating the `argusrm` account and the systemd `RuntimeDirectory` are not in this proposal. Startup fails if the account is missing. The broker creates `/run/argusrm` itself.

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
- Depends on: §6.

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

##### Add — broker and client sources

After `'Net/NFTables.vala',` in `sources`:

```vala
	'Net/FirewallBroker.vala',
	'Net/FirewallClient.vala',
```

#### 4. `server/Net/FirewallBroker.vala` — root process, two `Net.NFTables` instances

- Why: The parent is the only process that may change nftables. Ports come from the same config files the worker uses, not from RPC.
- Where: New file.
- Depends on: None.

##### Add — new file `server/Net/FirewallBroker.vala`

```vala
namespace Argus.Server.Net
{
	/**
	 * Root-side nftables owner for the management and registration ports.
	 *
	 * Listens on {@link SOCKET}. Accepts only the ''argusrm'' uid.
	 * Registration starts enforced with an empty allowlist.
	 * A closed worker connection enforces it again.
	 */
	public class FirewallBroker : GLib.Object
	{
		public const string SOCKET = "/run/argusrm/firewall.sock";

		private NFTables management;
		private NFTables registration;
		private uint32 worker_uid = 0;
		private bool watching = false;

		/**
		 * Bind the broker socket, then watch the worker pid.
		 *
		 * @param worker account the child dropped to
		 * @param child worker pid
		 * @param ready_fd write end of the pipe the child reads
		 * @return child exit status, or 1 when setup fails
		 */
		public static int serve(Posix.Passwd worker, Posix.pid_t child, int ready_fd)
		{
			var broker = new FirewallBroker();
			broker.worker_uid = worker.pw_uid;
			var app_port = broker.configured_port("socket", Argus.SOCKET_PORT);
			var register_port = broker.configured_port("register", Argus.REGISTER_PORT);
			if (app_port == 0 || register_port == 0) {
				Posix.kill(child, Posix.Signal.TERM);
				Posix.close(ready_fd);
				return 1;
			}
			broker.management = new NFTables(app_port);
			broker.registration = new NFTables(register_port) {
				established = true
			};
			if (!broker.registration.enable()) {
				GLib.printerr("error: registration firewall was not enabled\n");
				Posix.kill(child, Posix.Signal.TERM);
				Posix.close(ready_fd);
				return 1;
			}
			if (!broker.listen(worker)) {
				Posix.kill(child, Posix.Signal.TERM);
				Posix.close(ready_fd);
				return 1;
			}
			uint8[] go = { 0 };
			if (Posix.write(ready_fd, go, 1) != 1) {
				Posix.close(ready_fd);
				Posix.kill(child, Posix.Signal.TERM);
				return 1;
			}
			Posix.close(ready_fd);
			var loop = new GLib.MainLoop();
			GLib.ChildWatch.add(child, (pid, status) => {
				loop.quit();
			});
			Posix.signal(Posix.Signal.TERM, () => {
				Posix.kill(child, Posix.Signal.TERM);
				loop.quit();
			});
			loop.run();
			return 0;
		}

		private bool listen(Posix.Passwd worker)
		{
			var dir = "/run/argusrm";
			if (GLib.DirUtils.create_with_parents(dir, 0755) != 0) {
				GLib.printerr("error: could not create %s\n", dir);
				return false;
			}
			OLLMrpc.rpc_register();
			OLLMrpc.Request.add_class(
				"Firewall", typeof(FirewallBroker),
				"apply_management", "as",
				"enable_management", "",
				"apply_registration", "as",
				"enable_registration", "",
				"disable_registration", ""
			);
			OLLMrpc.Request.register("Firewall", this);
			OLLMrpc.Request.add_class(
				"RPC-Daemon", typeof(FirewallBroker),
				"hello", "iss"
			);
			OLLMrpc.Request.register("RPC-Daemon", this);
			var socket = new OLLMrpc.Transport.SocketListen(SOCKET);
			if (!socket.start()) {
				GLib.printerr("error: firewall socket did not bind\n");
				return false;
			}
			if (Posix.chown(SOCKET, worker.pw_uid, worker.pw_gid) != 0) {
				GLib.printerr("error: could not give the firewall socket to argusrm\n");
				return false;
			}
			GLib.FileUtils.chmod(SOCKET, 0600);
			return true;
		}

		private uint16 configured_port(string filename, uint16 fallback)
		{
			var path = GLib.Path.build_filename(Argus.SERVER_SYSCONFDIR, filename);
			var text = "";
			try {
				GLib.FileUtils.get_contents(path, out text);
			} catch (GLib.Error e) {
				text = "";
			}
			text = text.strip();
			if (text == "") {
				return fallback;
			}
			var colon = text.last_index_of(":");
			var port = 0;
			if (colon < 0 || !int.try_parse(text.substring(colon + 1), out port)) {
				GLib.printerr("error: %s port is invalid\n", filename);
				return 0;
			}
			if (port < 1 || port > 65535) {
				GLib.printerr("error: %s port is invalid\n", filename);
				return 0;
			}
			return (uint16) port;
		}

		private bool peer_ok(OLLMrpc.Request request)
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
				cred.uid != this.worker_uid) {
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
		 * Answer the socket handshake. No version check.
		 *
		 * @param request broker RPC
		 * @param protocol client protocol number
		 * @param client client name
		 * @param version client version, ignored
		 */
		public void hello(OLLMrpc.Request request, int protocol, string client, string? version = null)
		{
			if (!this.peer_ok(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("s", Argus.VERSION)
			});
		}

		/**
		 * Replace the management allowlist.
		 *
		 * @param request broker RPC
		 * @param values dotted or colon addresses
		 */
		public void apply_management(OLLMrpc.Request request, string[] values)
		{
			if (!this.peer_ok(request)) {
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
		 * Enforce the management allowlist.
		 *
		 * @param request broker RPC
		 */
		public void enable_management(OLLMrpc.Request request)
		{
			if (!this.peer_ok(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.management.enable())
			});
		}

		/**
		 * Replace the registration allowlist.
		 *
		 * @param request broker RPC
		 * @param values dotted or colon addresses
		 */
		public void apply_registration(OLLMrpc.Request request, string[] values)
		{
			if (!this.peer_ok(request)) {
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
		 * Enforce the registration allowlist.
		 *
		 * @param request broker RPC
		 */
		public void enable_registration(OLLMrpc.Request request)
		{
			if (!this.peer_ok(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.registration.enable())
			});
		}

		/**
		 * Stop enforcing the registration allowlist.
		 *
		 * @param request broker RPC
		 */
		public void disable_registration(OLLMrpc.Request request)
		{
			if (!this.peer_ok(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.registration.disable())
			});
		}
	}
}
```

#### 5. `server/Net/FirewallClient.vala` — worker calls with the same three methods

- Why: Registration, the desk, and the allowlist refresh keep calling `apply()`, `enable()`, and `disable()`. Those calls become RPC. A missing broker returns false.
- Where: New file.
- Depends on: §4.

##### Add — new file `server/Net/FirewallClient.vala`

```vala
namespace Argus.Server.Net
{
	/**
	 * Worker-side caller for {@link FirewallBroker}.
	 *
	 * Management and registration are two instances. Only the
	 * registration instance implements {@link disable}.
	 */
	public class FirewallClient : GLib.Object
	{
		private string apply_method = "";
		private string enable_method = "";
		private string disable_method = "";
		private OLLMrpc.Client.SocketSession? rpc = null;

		/**
		 * Client for the management table.
		 */
		public FirewallClient.for_management()
		{
			this.apply_method = "Firewall.apply_management";
			this.enable_method = "Firewall.enable_management";
		}

		/**
		 * Client for the registration table.
		 */
		public FirewallClient.for_registration()
		{
			this.apply_method = "Firewall.apply_registration";
			this.enable_method = "Firewall.enable_registration";
			this.disable_method = "Firewall.disable_registration";
		}

		/**
		 * Send the full allowlist.
		 *
		 * @param addresses complete IPv4 and IPv6 allowlist
		 * @return true when the broker applied it
		 */
		public bool apply(Gee.ArrayList<GLib.InetAddress> addresses)
		{
			string[] values = {};
			foreach (var address in addresses) {
				values += address.to_string();
			}
			return this.call(this.apply_method, OLLMrpc.args("as", values));
		}

		/**
		 * Ask the broker to enforce this table.
		 *
		 * @return true when the broker enabled it
		 */
		public bool enable()
		{
			return this.call(this.enable_method, null);
		}

		/**
		 * Ask the broker to stop enforcing the registration table.
		 *
		 * @return false for the management client
		 */
		public bool disable()
		{
			if (this.disable_method == "") {
				return false;
			}
			return this.call(this.disable_method, null);
		}

		private bool call(string method, GLib.Variant? args)
		{
			if (!this.ensure()) {
				return false;
			}
			var request = new OLLMrpc.Request();
			request.method = method;
			if (args != null) {
				request.args = args;
			}
			var loop = new GLib.MainLoop();
			var ok = false;
			this.rpc.call.begin(request, (obj, res) => {
				try {
					var response = this.rpc.call.end(res);
					if (response.error == null && response.retval != null) {
						ok = response.retval.get_boolean();
					}
				} catch (GLib.Error e) {
					ok = false;
				}
				loop.quit();
			});
			loop.run();
			return ok;
		}

		private bool ensure()
		{
			if (this.rpc != null) {
				return true;
			}
			var session = new OLLMrpc.Client.SocketSession("", "", FirewallBroker.SOCKET) {
				live_handles = false,
				call_timeout_seconds = 5
			};
			var loop = new GLib.MainLoop();
			var connected = false;
			session.connect.begin(new OLLMrpc.Request() {
				method = "RPC-Daemon.hello",
				args = OLLMrpc.args("iss", 1, "argusrm-server", Argus.VERSION)
			}, null, (obj, res) => {
				connected = session.connect.end(res);
				loop.quit();
			});
			loop.run();
			if (!connected) {
				return false;
			}
			this.rpc = session;
			return true;
		}
	}
}
```

- `connect.begin` sends `RPC-Daemon.hello`, the same way `--give-me-a-certificate` does. The broker answers that hello and does not compare versions.

#### 6. `server/Application.vala` — `fork()`, then the worker uses the client

- Why: The split has to happen before the constructor. A static method runs before `new Application()`, so sqlite and `Ggit.init()` stay in the child. The management object is a client. Startup still refuses to listen when the broker reports failure.
- Where: `Application.fork()` immediately before the constructor. The root check in `command_line()`, the `firewall` property, and the management construction.
- Depends on: §1 and §5.

##### Add — `Application.fork()` before the constructor

Immediately before `public Application()`.

```vala
		/**
		 * Fork the daemon into a root broker and an argusrm worker.
		 *
		 * The child drops to ''argusrm'', keeps
		 * {@link LibCap.CAP_NET_BIND_SERVICE}, then constructs. The
		 * parent runs {@link Net.FirewallBroker.serve} and does not
		 * construct this class. ''--help'' and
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
				GLib.printerr("error: could not create the broker pipe\n");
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
			return Net.FirewallBroker.serve(worker, pid, pipe_fds[1]);
		}

```

- `LibCap.prctl(LibCap.PR_SET_PDEATHSIG, Posix.Signal.TERM)` kills the child if the parent dies. `LibCap.prctl(LibCap.PR_SET_KEEPCAPS, 1)` keeps the permitted set across `setuid`. `new LibCap.Cap()` is an empty set; the two `cap_set_flag` calls put only `CAP_NET_BIND_SERVICE` in the permitted and effective sets, and `cap_set_proc` installs that set.
- The child waits on the pipe until the parent has the broker socket open. `app.run()` uses `_exit` so the child does not flush the parent's stdio buffers.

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

##### Remove — property type

```vala
		public Net.NFTables firewall { get; internal set; }
```

##### Replace with — management client

```vala
		public Net.FirewallClient firewall { get; internal set; }
```

##### Remove — construct a local management table

```vala
			this.firewall = new Net.NFTables((uint16) port);
```

##### Replace with — use the broker's management table

```vala
			this.firewall = new Net.FirewallClient.for_management();
```

The `apply()` and `enable()` checks under that line stay.

#### 7. `server/Offering/Network.vala` — registration client, same desk calls

- Why: The registration table lives in the broker, with `established` set there. Desk `enable()` and `disable()` calls stay on `this.firewall`.
- Where: The property and the end of `Network()`.
- Depends on: §5.

##### Remove — property type

```vala
		public Net.NFTables firewall { get; private set; }
```

##### Replace with — registration client

```vala
		public Net.FirewallClient firewall { get; private set; }
```

##### Remove — local registration table

```vala
			var register_port = Argus.REGISTER_PORT;
			var colon = registration.last_index_of(":");
			if (colon > 0) {
				int.try_parse(registration.substring(colon + 1), out register_port);
			}
			if (register_port < 1 || register_port > 65535) {
				register_port = Argus.REGISTER_PORT;
			}
			this.firewall = new Net.NFTables((uint16) register_port) {
				established = true
			};
```

##### Replace with — broker client

```vala
			this.firewall = new Net.FirewallClient.for_registration();
```

##### Remove — startup null check

In `server/Application.vala` `command_line()`, the registration apply condition:

```vala
			if (this.offering.firewall == null ||
				!this.offering.firewall.apply(
					new Gee.ArrayList<GLib.InetAddress>())) {
```

##### Replace with — the client is always constructed

```vala
			if (!this.offering.firewall.apply(
					new Gee.ArrayList<GLib.InetAddress>())) {
```

- These call sites keep their current lines because the client methods match `Net.NFTables`:
  - `server/Offering/Network.vala` desk `enable()` and `disable()`
  - `server/Offering/Rpc.vala` `apply()` and `enable()`
  - `server/Registration.vala` `apply()`
  - `server/Net/SslConnection.vala` `apply()`
  - `server/SQT/Agent.vala` `apply()`
- [`server/tests/offering-test-application.vala`](../../server/tests/offering-test-application.vala) keeps `Net.NFTables` on its own `Application.firewall`. That binary does not run the broker. Its registration desk uses `Network.firewall`, which becomes the client and returns false when `/run/argusrm/firewall.sock` is absent.

#### 8. In-process tests that assign `Application.firewall`

- Why: The property type changes, so those two assignments have to construct the client or the test binaries do not build.
- Where: The single assignment in each test.
- Depends on: §6.

##### Remove — `server/tests/registration-certificate.vala`

```vala
			app.firewall = new Net.NFTables(test_port);
```

##### Replace with

```vala
			app.firewall = new Net.FirewallClient.for_management();
```

##### Remove — `server/tests/registration-local-login.vala`

```vala
			app.firewall = new Net.NFTables(test_port);
```

##### Replace with

```vala
			app.firewall = new Net.FirewallClient.for_management();
```

The following `apply()` and `enable()` lines stay. Do not run either test until `opt_data_dir` survives `new Application()`.

#### 9. `docs/rpc-commands.md` — broker methods

- Why: A new `Request.add_class` entry is recorded with the change.
- Where: New section after `## Direction`.
- Depends on: §4.

##### Add — after the Direction bullets

```markdown
## Firewall broker

Private root helper. Not a management or registration call.

Socket: `/run/argusrm/firewall.sock`, mode `0600`, owner `argusrm`. The broker checks `SO_PEERCRED` and accepts only uid `argusrm`.

The broker reads the management port from `/etc/argusrm/socket` and the registration port from `/etc/argusrm/register`. Missing files use `Argus.SOCKET_PORT` and `Argus.REGISTER_PORT`. The RPC arguments do not carry a port.

- `Firewall.apply_management` arguments `as`: address strings. Reply `retval` `b`.
- `Firewall.enable_management` arguments: none. Reply `retval` `b`.
- `Firewall.apply_registration` arguments `as`: address strings. Reply `retval` `b`.
- `Firewall.enable_registration` arguments: none. Reply `retval` `b`.
- `Firewall.disable_registration` arguments: none. Reply `retval` `b`.
- `RPC-Daemon.hello` arguments `iss`: protocol, client name, version. Reply `retval` `s` is `Argus.VERSION`. This is the socket handshake only.

There is no management disable call. An address that is not an IP string is `invalid address`. Any other uid is `firewall socket owner only`.

The worker calls these through `server/Net/FirewallClient.vala`. The broker implements them in `server/Net/FirewallBroker.vala` by calling `Net.NFTables`.
```

#### 10. `docs/meson.build` — valadoc inputs

- Why: New server sources are listed for valadoc.
- Where: The server source list, after `NFTables.vala`.
- Depends on: §3.

##### Add — after `'../server/Net/NFTables.vala',`

```vala
  '../server/Net/FirewallBroker.vala',
  '../server/Net/FirewallClient.vala',
```

### LLM

- ℹ️ `enable()` and `disable()` already return bool. That work is closed.
- ℹ️ `Application.fork` is a static method. Vala does not call `get_type()` from a static method, so class init, `Ggit.init()`, and sqlite stay inside `new Application()`, which the parent never calls.
- ℹ️ `server/vapi/libcap.vapi` binds `prctl` from glibc and `cap_init` / `cap_set_flag` / `cap_set_proc` from libcap. A scratch `valac` of that vapi produced `prctl(PR_SET_PDEATHSIG, SIGTERM)`, `cap_set_flag(..., CAP_NET_BIND_SERVICE, ...)`, and `cap_set_proc`. `Posix.SIGTERM` is deprecated; the proposal uses `Posix.Signal.TERM`.
- ℹ️ Package creation of the `argusrm` user, ownership of the database and TLS files, and the systemd `User=` / `RuntimeDirectory` stay out of this proposal. The broker creates `/run/argusrm` at runtime. Startup exits if `getpwnam("argusrm")` fails.
- ℹ️ The broker's `RPC-Daemon.hello` only finishes the Unix socket handshake. It is not the management hello in `server/Daemon.vala`.
- 🚫 Do not run `registration-certificate` or `registration-local-login` as part of applying this. They still clear `opt_data_dir` inside `new Application()` and then bind `/var/lib/argusrm`.
- ℹ️ 08:24:30 and 08:32:40 runs of those tests updated `/var/lib/argusrm`. Restart `argusrm-server` once after the last of those runs.
