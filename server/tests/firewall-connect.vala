/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Server
{
	/**
	 * Unix hello between a root parent and an unprivileged worker.
	 *
	 * With no argument the child execs this program again as the
	 * same user. With a username, run as root. That path follows
	 * the server: the parent keeps the listen socket, gives it to
	 * the worker, and accepts the hello only from that uid.
	 */
	public class FirewallConnect : GLib.Object
	{
		private static GLib.WeakRef firewall_listener;
		private static OLLMrpc.Transport.SocketListen? kept_listener;
		private static bool hello_seen = false;
		private static uint32 peer_uid;

		private struct Ucred {
			public int pid;
			public uint uid;
			public uint gid;
		}

		// Posix.getsockopt marks optlen as out, so Vala passes 0.
		// getsockopt needs the buffer size on the way in.
		[CCode (cname = "getsockopt", cheader_filename = "sys/socket.h")]
		private static extern int Posix_getsockopt (int sockfd, int level, int optname, ref Ucred optval, ref Posix.socklen_t optlen);

		/**
		 * Register ''RPC-Daemon.hello''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Request.add_class(
				"RPC-Daemon", typeof(FirewallConnect),
				"hello", "iss"
			);
		}

		/**
		 * RPC: Answer the socket handshake.
		 *
		 * @param request inbound RPC
		 * @param protocol client protocol number
		 * @param client client name
		 * @param version client version, ignored
		 */
		public void hello(OLLMrpc.Request request, int protocol, string client, string? version = null)
		{
			Ucred cred = Ucred();
			Posix.socklen_t len = (Posix.socklen_t) sizeof(Ucred);
			var connection = request.connection as OLLMrpc.Transport.Connection;
			var fd = connection != null && connection.stream != null ?
				connection.stream.get_socket().get_fd() : -1;
			var rc = fd < 0 ? -1 : Posix_getsockopt(fd, Linux.Socket.SOL_SOCKET, Linux.Socket.SO_PEERCRED, ref cred, ref len);
			stdout.printf("server hello from %s protocol %d peer %u pid %d gid %u rc %d\n",
				client, protocol, cred.uid, cred.pid, cred.gid, rc);
			stdout.flush();
			if (rc != 0 || cred.uid != peer_uid) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("firewall socket owner only")
				});
				return;
			}
			hello_seen = true;
			var mine = new OLLMrpc.Daemon() {
				version = "1.0.0"
			};
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", mine)
			});
		}

		private static async int client_connect(string socket_path)
		{
			var session = new OLLMrpc.Client.SocketSession("", "", socket_path) {
				live_handles = false,
				call_timeout_seconds = 5
			};
			var hello_args = OLLMrpc.args("iss", 1, "firewall-connect", "1.0.0");
			var hello = new OLLMrpc.Request() {
				method = "RPC-Daemon.hello",
				args = hello_args
			};
			if (!yield session.connect(hello)) {
				stdout.printf("client connect failed: %s\n", session.connect_error.message);
				stdout.flush();
				return 1;
			}
			stdout.printf("client connect ok uid %u\n", (uint) Posix.getuid());
			stdout.flush();
			return 0;
		}

		private static int client_main(string socket_path)
		{
			var loop = new GLib.MainLoop();
			int code = 1;
			client_connect.begin(socket_path, (obj, res) => {
				code = client_connect.end(res);
				loop.quit();
			});
			loop.run();
			return code;
		}

		/**
		 * Bind the firewall socket and hand it to the worker.
		 *
		 * The listen object is stored for the life of the parent.
		 */
		private static bool bind_firewall(string socket_path, Posix.uid_t uid, Posix.gid_t gid)
		{
			var socket = new OLLMrpc.Transport.SocketListen(socket_path);
			if (!socket.start()) {
				return false;
			}
			if (Posix.chown(socket_path, uid, gid) != 0 ||
				GLib.FileUtils.chmod(socket_path, 0600) != 0) {
				return false;
			}
			kept_listener = socket;
			firewall_listener.set(socket);
			return true;
		}

		/**
		 * Worker side of the two-user hello.
		 *
		 * Drops privileges before this runs. Owns a private socket
		 * the way the server owns ''argus.sock'', then says hello
		 * on the firewall socket.
		 */
		private class FirewallWorker : GLib.Application
		{
			public string socket_path { get; construct; }
			private OLLMrpc.Transport.SocketListen own_listen;

			public FirewallWorker(string socket_path)
			{
				Object(
					application_id: "org.roojs.ArgusFirewallConnect",
					flags: GLib.ApplicationFlags.HANDLES_COMMAND_LINE | GLib.ApplicationFlags.NON_UNIQUE,
					socket_path: socket_path
				);
			}

			public override int command_line(GLib.ApplicationCommandLine command_line)
			{
				GLib.TlsBackend.get_default();
				GLib.NetworkMonitor.get_default();
				var own_path = "/tmp/argus-firewall-worker-%d.sock".printf(Posix.getpid());
				this.own_listen = new OLLMrpc.Transport.SocketListen(own_path) {
					live_handles = true
				};
				if (!this.own_listen.start()) {
					stderr.printf("worker listen failed\n");
					Posix._exit(1);
				}
				this.worker_connect.begin();
				this.hold();
				return 0;
			}

			private async void worker_connect()
			{
				var resolver = GLib.Resolver.get_default();
				try {
					resolver.lookup_by_name("api.github.com");
				} catch (GLib.Error e) {
				}
				Posix._exit(yield client_connect(this.socket_path));
			}
		}

		public static int main(string[] args)
		{
			if (args.length == 3 && args[1] == "client") {
				return client_main(args[2]);
			}
			string? drop_user = null;
			if (args.length == 2) {
				drop_user = args[1];
			}
			Posix.uid_t drop_uid = 0;
			Posix.gid_t drop_gid = 0;
			if (drop_user != null) {
				if (Posix.geteuid() != 0) {
					stderr.printf("root is required to run the client as %s\n", drop_user);
					return 1;
				}
				unowned Posix.Passwd? pw = Posix.getpwnam(drop_user);
				if (pw == null) {
					stderr.printf("user %s does not exist\n", drop_user);
					return 1;
				}
				drop_uid = pw.pw_uid;
				drop_gid = pw.pw_gid;
			}
			var socket_path = "/tmp/argus-firewall-connect-%d.sock".printf(Posix.getpid());
			int[] pipe_fds = new int[2];
			if (Posix.pipe(pipe_fds) != 0) {
				stderr.printf("pipe failed\n");
				return 1;
			}
			var pid = Posix.fork();
			if (pid < 0) {
				stderr.printf("fork failed\n");
				return 1;
			}
			if (pid == 0) {
				Posix.close(pipe_fds[1]);
				uint8[] ready = new uint8[1];
				if (Posix.read(pipe_fds[0], ready, 1) != 1) {
					Posix._exit(1);
				}
				Posix.close(pipe_fds[0]);
				if (drop_user != null) {
					if (Posix.setgid(drop_gid) != 0 || Posix.setuid(drop_uid) != 0) {
						Posix._exit(1);
					}
					var worker = new FirewallWorker(socket_path);
					Posix._exit(worker.run({ args[0] }));
				}
				Posix.execv(args[0], { args[0], "client", socket_path });
				Posix._exit(1);
			}
			Posix.close(pipe_fds[0]);
			peer_uid = drop_user != null ? (uint32) drop_uid : (uint32) Posix.getuid();
			stdout.printf("parent uid %u\n", (uint) Posix.getuid());
			stdout.flush();
			OLLMrpc.rpc_register();
			FirewallConnect.rpc_register();
			var hello = new FirewallConnect();
			OLLMrpc.Request.register("RPC-Daemon", hello);
			OLLMrpc.Transport.SocketListen? listen = null;
			if (drop_user != null) {
				if (!bind_firewall(socket_path, drop_uid, drop_gid)) {
					stderr.printf("listen failed\n");
					Posix.kill(pid, Posix.Signal.TERM);
					return 1;
				}
				stdout.printf("listener %s\n",
					firewall_listener.get() != null ? "held" : "released");
				stdout.flush();
			} else {
				listen = new OLLMrpc.Transport.SocketListen(socket_path);
				if (!listen.start()) {
					stderr.printf("listen failed\n");
					Posix.kill(pid, Posix.Signal.TERM);
					return 1;
				}
			}
			uint8[] go = { 1 };
			if (Posix.write(pipe_fds[1], go, 1) != 1) {
				stderr.printf("ready write failed\n");
				Posix.kill(pid, Posix.Signal.TERM);
				return 1;
			}
			Posix.close(pipe_fds[1]);
			var loop = new GLib.MainLoop();
			int child_status = -1;
			bool child_done = false;
			GLib.ChildWatch.add((GLib.Pid) pid, (child, status) => {
				child_status = status;
				child_done = true;
				loop.quit();
			});
			GLib.Timeout.add_seconds(5, () => {
				stderr.printf("timeout\n");
				loop.quit();
				return false;
			});
			loop.run();
			if (listen != null) {
				listen.stop();
			}
			var held_listen = firewall_listener.get() as OLLMrpc.Transport.SocketListen;
			if (held_listen != null) {
				held_listen.stop();
			}
			if (!child_done || child_status != 0 || !hello_seen) {
				stderr.printf("failed hello_seen=%s child_status=%d\n",
					hello_seen.to_string(), child_status);
				return 1;
			}
			stdout.printf("ok\n");
			stdout.flush();
			return 0;
		}
	}
}
