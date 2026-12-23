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
		public uint32 uid { get; set construct; }

		/**
		 * Gid of the ''argusrm'' worker. Socket group.
		 */
		public uint32 gid { get; set construct; }

		/**
		 * Worker pid. {@link serve} signals it when setup fails
		 * and returns when it exits.
		 */
		public int child { get; set construct; }

		/**
		 * Write end of the pipe the worker reads before it binds.
		 */
		public int ready_fd { get; set construct; }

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
		 * Firewall socket. Held for the life of this object.
		 * A local in {@link listen} is freed on return, and the
		 * worker hello then finds the socket closed.
		 */
		private OLLMrpc.Transport.SocketListen socket_listen;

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
		 * Register ''Firewall'' and the handshake ''RPC-Daemon.hello''.
		 */
		public static void rpc_register()
		{
			// S passes the Vala array length. as passes only the pointer,
			// and the next element is then the terminating null.
			OLLMrpc.Request.add_class(
				"Firewall", typeof(FirewallServer),
				"apply_management", "S",
				"enable_management", "",
				"apply_registration", "S",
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
		construct
		{
			this.management_port = (uint16) Argus.SOCKET_PORT;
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
			this.registration_port = (uint16) Argus.REGISTER_PORT;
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
				Posix.kill((Posix.pid_t) this.child, Posix.Signal.TERM);
				Posix.close(this.ready_fd);
				return 1;
			}
			if (!this.registration.enable()) {
				GLib.printerr("error: registration firewall was not enabled\n");
				Posix.kill((Posix.pid_t) this.child, Posix.Signal.TERM);
				Posix.close(this.ready_fd);
				return 1;
			}
			if (!this.listen()) {
				Posix.kill((Posix.pid_t) this.child, Posix.Signal.TERM);
				Posix.close(this.ready_fd);
				return 1;
			}
			uint8[] go = { 0 };
			if (Posix.write(this.ready_fd, go, 1) != 1) {
				Posix.close(this.ready_fd);
				Posix.kill((Posix.pid_t) this.child, Posix.Signal.TERM);
				return 1;
			}
			Posix.close(this.ready_fd);
			var loop = new GLib.MainLoop();
			GLib.ChildWatch.add(this.child, (pid, status) => {
				loop.quit();
			});
			GLib.Unix.signal_add(Posix.Signal.TERM, () => {
				Posix.kill((Posix.pid_t) this.child, Posix.Signal.TERM);
				loop.quit();
				return false;
			});
			GLib.Timeout.add_seconds(60, () => {
				return new Argus.Shared.Restart().run(Argus.SERVER_EXECUTABLE);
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
			this.socket_listen = new OLLMrpc.Transport.SocketListen("/run/argusrm/firewall.sock");
			if (!this.socket_listen.start()) {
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
				connection.stream.notify["closed"].connect((obj, pspec) => {
					this.registration.enable();
				});
			}
			Ucred cred = Ucred();
			Posix.socklen_t len = (Posix.socklen_t) sizeof(Ucred);
			var fd = connection.stream.get_socket().get_fd();
			var rc = Posix_getsockopt(fd, Linux.Socket.SOL_SOCKET, Linux.Socket.SO_PEERCRED, ref cred, ref len);
			if (rc != 0 || (uint32) cred.uid != this.uid) {
				GLib.debug("firewall peer uid %u pid %d gid %u rc %d", cred.uid, cred.pid, cred.gid, rc);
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
				retval = OLLMrpc.val("o", new OLLMrpc.Daemon() {
					version = Argus.VERSION
				})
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
