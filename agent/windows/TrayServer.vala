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

[CCode (cname = "argus_active_session", cheader_filename = "session.h")]
private extern uint32 argus_active_session ();

namespace Argus.Agent.Windows
{
	using Win32;

	/**
	 * Local TCP RPC server and process supervisor for ''argus-tray.exe''.
	 *
	 * Listens on ''127.0.0.1'' for the ''AgentService'' RPC methods,
	 * trying ports 4142 through 4151 and keeping the first that binds.
	 * Broadcasts ''agent.status'' when the server link changes,
	 * and checks every five seconds that ''argus-tray.exe'' is running in
	 * the active interactive user session.
	 */
	public class TrayServer : GLib.Object
	{
		internal bool connected = false;
		internal OLLMrpc.Transport.TcpListen local_listen;
		private Argus.Agent.Application application;
		private unowned Service service;
		private uint tick_id = 0;
		private int ticks = 0;
		internal Argus.Shared.Register registration;
		private uint browse_poll_id;
		private string lan_host = "";
		private int64 lan_checked = 0;
		private bool lan_ok = false;
		private string lan_warned = "";
		private uint lan_timer = 0;
		private int lan_tries = 0;

		/**
		 * Start listening for tray clients and supervising ''argus-tray.exe''.
		 *
		 * @param application owning agent application
		 * @param service owning Windows service
		 */
		internal void start(Argus.Agent.Application application, Service service)
		{
			this.application = application;
			this.service = service;
			this.registration = new Argus.Shared.Register() {
				data_dir = this.application.data_dir,
				client_db = this.application.client_db,
				host_name = GLib.Environment.get_host_name(),
			};
			OLLMrpc.Request.add_class(
				"AgentService", typeof(TrayServer),
				"hello", "is",
				"status", "",
				"retry", "",
				"register", "ss",
				"disconnect", "",
				"reset_registration", ""
			);
			OLLMrpc.Request.register("AgentService", this);
			var bound = false;
			for (var port = 4142; port < 4152; port++) {
				GLib.Thread.usleep(500 * 1000); // 500ms
				var listen = new OLLMrpc.Transport.TcpListen("127.0.0.1", (uint16) port);
				if (listen.start()) {
					this.local_listen = listen;
					bound = true;
					GLib.debug("tray rpc listening on 127.0.0.1:%d", port);
					break;
				}
			}
			if (!bound) {
				GLib.warning("local RPC listener did not bind");
				this.local_listen = new OLLMrpc.Transport.TcpListen("127.0.0.1", 4142);
			}
			this.registration.notify["status"].connect(() => {
				this.application.state_changed();
			});
			this.application.state_changed.connect(() => {
				var conn = this.application.connection;
				var linked = conn != null && !Argus.Agent.Application.connection_down;
				var tip = this.tray_tip(linked);
				var server_newer = this.application.server.client_newer;
				var flags = (int) this.registration.status << 2;
				if (server_newer) {
					flags |= 2;
				}
				if (linked) {
					flags |= 1;
				}
				if (this.service.tunnel != null) {
					flags |= 256;
				}
				var host = "";
				var seconds = 0;
				var now = GLib.get_monotonic_time();
				var until = this.application.server.reconnect_until;
				if (!linked && until > now) {
					flags |= 128;
					host = this.application.server.attempt_host;
					var remain = until - now;
					seconds = (int) ((remain + 999999) / 1000000);
					if (seconds > 30) {
						seconds = 30;
					}
				}
				if (host == "" &&
					this.registration.status == Argus.Shared.Register.Status.NEED_PIN &&
					this.registration.hostport != "") {
					host = this.registration.hostport;
				}
				this.local_listen.broadcast(new OLLMrpc.Notification() {
					method = "agent.status",
					args = OLLMrpc.args("issi", flags, tip, host, seconds)
				});
			});
			this.tick_id = GLib.Timeout.add_seconds(1, this.tick);
			var known = false;
			if (this.application.ensure_client_db()) {
				this.registration.client_db = this.application.client_db;
				try {
					var rows = new Gee.ArrayList<Argus.Agent.SQT.Server>();
					var int_binds = new Gee.HashMap<string, int>();
					var text_binds = new Gee.HashMap<string, string>();
					Argus.Agent.SQT.Server.query(this.application.client_db).selectWhere(
						"WHERE deleted_dt = 0", int_binds, text_binds, rows);
					known = rows.size > 0;
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
			}
			if (known) {
				this.registration.status = Argus.Shared.Register.Status.REGISTERED;
				this.application.state_changed();
				return;
			}
			this.browse_poll_id = GLib.Timeout.add(500, this.browse_poll);
			this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
			this.registration.status = Argus.Shared.Register.Status.LISTENING;
			this.application.state_changed();
			if (!this.lan_attempt()) {
				return;
			}
			this.lan_timer = GLib.Timeout.add_seconds(60, this.lan_attempt);
		}

		/**
		 * Stop the tray supervisor timer and local TCP listener.
		 */
		internal void stop()
		{
			if (this.browse_poll_id != 0) {
				GLib.Source.remove(this.browse_poll_id);
				this.browse_poll_id = 0;
			}
			if (this.lan_timer != 0) {
				GLib.Source.remove(this.lan_timer);
				this.lan_timer = 0;
			}
			if (this.tick_id != 0) {
				GLib.Source.remove(this.tick_id);
				this.tick_id = 0;
			}
			if (this.local_listen != null) {
				this.local_listen.stop();
			}
		}

		/**
		 * Answer the tray client's initial handshake.
		 *
		 * @param request inbound RPC from the tray
		 * @param protocol client protocol version
		 * @param client client name
		 */
		public void hello(OLLMrpc.Request request, int protocol, string client)
		{
			GLib.debug("local hello %s %d", client, protocol);
			this.connected = true;
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}

		/**
		 * Return registered flag, server connection flag, and tray tip.
		 *
		 * @param request inbound RPC from the tray
		 */
		public void status(OLLMrpc.Request request)
		{
			var conn = this.application.connection;
			var linked = conn != null && !Argus.Agent.Application.connection_down;
			var tip = this.tray_tip(linked);
			var server_newer = this.application.server.client_newer;
			var flags = (int) this.registration.status << 2;
			if (server_newer) {
				flags |= 2;
			}
			if (linked) {
				flags |= 1;
			}
			if (this.service.tunnel != null) {
				flags |= 256;
			}
			var host = "";
			var seconds = 0;
			var now = GLib.get_monotonic_time();
			var until = this.application.server.reconnect_until;
			if (!linked && until > now) {
				flags |= 128;
				host = this.application.server.attempt_host;
				var remain = until - now;
				seconds = (int) ((remain + 999999) / 1000000);
				if (seconds > 30) {
					seconds = 30;
				}
			}
			if (host == "" &&
				this.registration.status == Argus.Shared.Register.Status.NEED_PIN &&
				this.registration.hostport != "") {
				host = this.registration.hostport;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("i", flags),
				msg = tip,
				args = OLLMrpc.args("si", host, seconds)
			});
		}

		/**
		 * Try the management server again.
		 *
		 * @param request inbound RPC from the tray
		 */
		public void retry(OLLMrpc.Request request)
		{
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
			if (!Argus.Agent.Application.connection_down) {
				return;
			}
			this.application.status_notice = "";
			this.application.server.schedule_retry(true);
		}

		/**
		 * Register this machine using a PIN and optional ''host:port''.
		 *
		 * @param request inbound RPC from the tray
		 * @param pin six-digit registration PIN
		 * @param hostport management server address, or empty to browse
		 */
		public void register(OLLMrpc.Request request, string pin, string hostport)
		{
			if (this.registration.status == Argus.Shared.Register.Status.REGISTERED &&
				this.application.connection != null &&
				!Argus.Agent.Application.connection_down) {
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("i", (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR),
					msg = "ok"
				});
				return;
			}
			var target = hostport.strip();
			if (target == "") {
				var line = this.application.browse.poll();
				var split = line.index_of("\n");
				if (split >= 1) {
					target = line.substring(split + 1);
				}
			}
			var colon = target.last_index_of(":");
			var host = colon >= 1 ? target.substring(0, colon) : "";
			var port = colon >= 1 ? int.parse(target.substring(colon + 1)) : 0;
			if (host == "" || port <= 0) {
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("i", (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR),
					msg = "ok"
				});
				return;
			}
			var code = this.registration.try_connection(host, (uint16) port, pin.strip());
			GLib.debug("registration %d", code);
			if (code != 0) {
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("i", code),
					msg = "ok"
				});
				return;
			}
			var row = new Argus.Agent.SQT.Server() {
				data_dir = this.registration.data_dir != "" ?
					this.registration.data_dir : this.application.data_dir,
			};
			if (!this.registration.save(row)) {
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("i", (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR),
					msg = "ok"
				});
				return;
			}
			this.registration.status = Argus.Shared.Register.Status.REGISTERED;
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("i", code),
				msg = "ok"
			});
			this.application.status_notice = "";
			GLib.Idle.add(() => {
				this.application.attach_connection();
				return false;
			});
		}

		public void reset_registration(OLLMrpc.Request request)
		{
			var pending =
				this.registration.status == Argus.Shared.Register.Status.BULK_PENDING;
			this.application.server.stand_down();
			this.application.inventory_started = false;
			if (this.application.client_db != null) {
				try {
					var rows = new Gee.ArrayList<Argus.Agent.SQT.Server>();
					var int_binds = new Gee.HashMap<string, int>();
					var text_binds = new Gee.HashMap<string, string>();
					Argus.Agent.SQT.Server.query(this.application.client_db).selectWhere(
						"WHERE deleted_dt = 0", int_binds, text_binds, rows);
					if (rows.size > 0) {
						var row = rows.get(0);
						row.data_dir = this.application.data_dir;
						row.load_certificates();
						row.remove(this.application.client_db);
						this.application.client_db.backup_real();
					} else {
						var leftover = new Argus.Agent.SQT.Server() {
							data_dir = this.application.data_dir,
						};
						leftover.clear_registration();
					}
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
			}
			this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
			if (pending) {
				this.registration.phase = Argus.Shared.Register.Phase.FAILED;
			}
			this.registration.status = Argus.Shared.Register.Status.LISTENING;
			if (this.browse_poll_id == 0) {
				this.browse_poll_id = GLib.Timeout.add(500, this.browse_poll);
			}
			if (this.lan_timer != 0) {
				GLib.Source.remove(this.lan_timer);
				this.lan_timer = 0;
			}
			this.lan_tries = 0;
			if (this.lan_attempt()) {
				this.lan_timer = GLib.Timeout.add_seconds(60, this.lan_attempt);
			}
			this.application.status_notice = "";
			this.application.state_changed();
			request.reply(new OLLMrpc.Response() { msg = "ok" });
		}

		/**
		 * End an active remote control session at the signed-in user's request.
		 *
		 * @param request inbound RPC from the tray
		 */
		public new void disconnect(OLLMrpc.Request request)
		{
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
			this.service.relay_stop(true);
		}

		private string tray_tip(bool linked)
		{
			var reg = this.registration;
			if (reg == null) {
				return "Not registered";
			}
			if (reg.status == Argus.Shared.Register.Status.REGISTERED) {
				if (linked) {
					return "Connected to management server";
				}
				if (this.application.server.reconnect_until > GLib.get_monotonic_time()) {
					return "Connecting";
				}
				return this.application.status_notice != "" ?
					this.application.status_notice : "Disconnected";
			}
			if (reg.status == Argus.Shared.Register.Status.IDLE) {
				return "Not registered";
			}
			switch (reg.status) {
				case Argus.Shared.Register.Status.LISTENING:
					return "Not registered — listening for server broadcast";
				case Argus.Shared.Register.Status.NEED_PIN:
					return "Not registered — need pin registration";
				case Argus.Shared.Register.Status.BULK_PENDING:
					return "Not registered — waiting for approval";
				case Argus.Shared.Register.Status.REJECTED:
					return "Registration rejected";
				default:
					return "Not registered";
			}
		}

		private bool browse_line_address(
			string line, out string host, out uint16 port)
		{
			host = "";
			port = 0;
			if (line == "" || line == "none") {
				return false;
			}
			var split = line.index_of("\n");
			if (split < 1) {
				return false;
			}
			var hostport = line.substring(split + 1);
			var colon = hostport.last_index_of(":");
			if (colon < 1) {
				return false;
			}
			host = hostport.substring(0, colon);
			var port_int = 0;
			if (!int.try_parse(hostport.substring(colon + 1), out port_int) ||
				port_int < 1 || port_int > 65535) {
				return false;
			}
			port = (uint16) port_int;
			return true;
		}

		private bool lan_matches(string host)
		{
			var now = GLib.get_monotonic_time();
			if (this.lan_host != host ||
				now - this.lan_checked >= 30 * 1000 * 1000) {
				this.lan_host = host;
				this.lan_checked = now;
				var route = new Argus.Shared.Net.Route();
				this.lan_ok = route.dns_lookup("argusrm-server.lan", host);
			}
			if (this.lan_ok) {
				this.lan_warned = "";
				return true;
			}
			if (this.lan_warned != host) {
				this.lan_warned = host;
				GLib.warning("broadcast %s is not argusrm-server.lan", host);
			}
			return false;
		}

		/**
		 * Look up ''argusrm-server.lan'' and enroll.
		 *
		 * Stops when this machine is registered.
		 * No address means no timer. The timer stays
		 * at one minute. After five tries, four calls
		 * return before the lookup.
		 *
		 * @return false when registered or the name misses
		 */
		private bool lan_attempt()
		{
			if (this.registration.status == Argus.Shared.Register.Status.REGISTERED) {
				this.lan_timer = 0;
				return false;
			}
			this.lan_tries++;
			if (this.lan_tries > 5 && this.lan_tries % 5 != 0) {
				return true;
			}
			if (this.registration.status != Argus.Shared.Register.Status.LISTENING &&
				this.registration.status != Argus.Shared.Register.Status.IDLE) {
				return true;
			}
			var host = "";
			try {
				var resolved = GLib.Resolver.get_default().lookup_by_name(
					"argusrm-server.lan");
				if (resolved.length() > 0) {
					host = resolved.nth_data(0).to_string();
				}
			} catch (GLib.Error e) {
				this.lan_timer = 0;
				return false;
			}
			if (host == "") {
				this.lan_timer = 0;
				return false;
			}
			this.registration.batch = true;
			var code = this.registration.try_connection(
				host, (uint16) Argus.REGISTER_PORT, "0000");
			if (code != 0) {
				return true;
			}
			var row = new Argus.Agent.SQT.Server() {
				data_dir = this.application.data_dir,
			};
			if (!this.registration.save(row)) {
				return true;
			}
			if (this.browse_poll_id != 0) {
				GLib.Source.remove(this.browse_poll_id);
				this.browse_poll_id = 0;
			}
			this.lan_timer = 0;
			this.registration.phase = Argus.Shared.Register.Phase.SUCCEEDED;
			this.registration.status = Argus.Shared.Register.Status.REGISTERED;
			this.application.state_changed();
			this.application.attach_connection();
			return false;
		}

		private bool browse_poll()
		{
			if (this.registration.status == Argus.Shared.Register.Status.BULK_PENDING) {
				this.application.state_changed();
			}
			var line = this.application.browse.poll();
			if (line == "" || line == "none") {
				if (this.registration.phase == Argus.Shared.Register.Phase.FAILED ||
					this.registration.phase == Argus.Shared.Register.Phase.AWAITING_PIN ||
					(this.registration.phase == Argus.Shared.Register.Phase.ENROLLING &&
						this.registration.status != Argus.Shared.Register.Status.BULK_PENDING)) {
					this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
					if (this.registration.status != Argus.Shared.Register.Status.REGISTERED) {
						this.registration.status = Argus.Shared.Register.Status.LISTENING;
						this.application.state_changed();
					}
				}
				if (this.ticks > 0 && this.ticks % 10 == 1 &&
					(this.registration.phase == Argus.Shared.Register.Phase.BROWSING ||
						this.registration.phase == Argus.Shared.Register.Phase.IDLE)) {
					this.application.browse.stop();
					this.application.browse.start();
				}
				return true;
			}
			switch (this.registration.phase) {
				case Argus.Shared.Register.Phase.IDLE:
				case Argus.Shared.Register.Phase.BROWSING:
					break;
				default:
					return true;
			}
			if (this.registration.status != Argus.Shared.Register.Status.LISTENING &&
				this.registration.status != Argus.Shared.Register.Status.IDLE) {
				return true;
			}
			var host = "";
			uint16 port = 0;
			if (!this.browse_line_address(line, out host, out port)) {
				return true;
			}
			var signed_early = GLib.Path.build_filename(
				this.application.data_dir, "client.pem");
			if (!this.application.browse.bulk &&
				!GLib.FileUtils.test(signed_early, GLib.FileTest.EXISTS)) {
				this.registration.phase = Argus.Shared.Register.Phase.AWAITING_PIN;
				this.registration.status = Argus.Shared.Register.Status.NEED_PIN;
				this.application.state_changed();
				return true;
			}
			if (this.application.browse.bulk && !this.lan_matches(host)) {
				return true;
			}
			this.registration.batch = true;
			GLib.Timeout.add(0, () => {
				if (this.registration.status == Argus.Shared.Register.Status.BULK_PENDING) {
					this.application.state_changed();
				}
				return false;
			});
			var code = this.registration.try_connection(host, port, "0000");
			var signed = GLib.Path.build_filename(this.application.data_dir, "client.pem");
			if (code != 0 &&
				this.registration.detail == "This machine is already registered." &&
				GLib.FileUtils.test(signed, GLib.FileTest.EXISTS)) {
				if (this.browse_poll_id != 0) {
					GLib.Source.remove(this.browse_poll_id);
					this.browse_poll_id = 0;
				}
				this.registration.phase = Argus.Shared.Register.Phase.SUCCEEDED;
				this.registration.status = Argus.Shared.Register.Status.REGISTERED;
				this.application.state_changed();
				GLib.Idle.add(() => {
					this.application.attach_connection();
					return false;
				});
				return true;
			}
			GLib.Idle.add(() => {
				if (this.registration.detail == "number rejected") {
					this.registration.adopt_probed_server(host, port);
					this.registration.phase = Argus.Shared.Register.Phase.AWAITING_PIN;
					this.registration.status = Argus.Shared.Register.Status.NEED_PIN;
					this.application.state_changed();
					return false;
				}
				if (this.registration.detail == "The server rejected this machine. Ask the server to restart registration if it should be let in.") {
					this.application.state_changed();
					return false;
				}
				if (this.registration.detail == "Registration failed") {
					this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
					this.registration.status = Argus.Shared.Register.Status.LISTENING;
					this.application.state_changed();
					return false;
				}
				if (code != 0) {
					this.registration.phase = Argus.Shared.Register.Phase.FAILED;
					this.registration.status = Argus.Shared.Register.Status.LISTENING;
					this.application.state_changed();
					return false;
				}
				var row = new Argus.Agent.SQT.Server() {
					data_dir = this.application.data_dir,
				};
				if (!this.registration.save(row)) {
					return false;
				}
				if (this.browse_poll_id != 0) {
					GLib.Source.remove(this.browse_poll_id);
					this.browse_poll_id = 0;
				}
				this.registration.phase = Argus.Shared.Register.Phase.SUCCEEDED;
				this.registration.status = Argus.Shared.Register.Status.REGISTERED;
				this.application.state_changed();
				this.application.attach_connection();
				return false;
			});
			return true;
		}

		/**
		 * Check every five seconds that ''argus-tray.exe'' is running in the active session.
		 *
		 * @return true so the timeout repeats
		 */
		private bool tick()
		{
			this.ticks++;
			if (this.ticks % 5 != 1) {
				return true;
			}
			var ids = new uint32[4096];
			uint32 needed = 0;
			if (!EnumProcesses(ids, (uint32) (ids.length * 4), out needed)) {
				return true;
			}
			var count = int.min((int) (needed / 4), ids.length);
			for (var i = 0; i < count; i++) {
				if (ids[i] == 0) {
					continue;
				}
				var proc = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, ids[i]);
				if (proc == null) {
					continue;
				}
				var image = g_utf8_to_utf16(string.nfill(259, ' '));
				uint32 size = 260;
				if (!QueryFullProcessImageNameW(proc, 0, image, ref size)) {
					CloseHandle(proc);
					continue;
				}
				var name = "";
				try {
					name = image.to_utf8().down();
				} catch (GLib.ConvertError e) {
					CloseHandle(proc);
					continue;
				}
				CloseHandle(proc);
				if (name.has_suffix("\\argus-tray.exe")) {
					return true;
				}
			}
			var session = argus_active_session();
			if (session == (uint32) 0xFFFFFFFF) {
				return true;
			}
			void* user;
			if (!WTSQueryUserToken(session, out user)) {
				return true;
			}
			void* dup;
			if (!DuplicateTokenEx(user, MAXIMUM_ALLOWED, null, SecurityIdentification, TokenPrimary, out dup)) {
				CloseHandle(user);
				return true;
			}
			CloseHandle(user);
			var exe = g_utf8_to_utf16(string.nfill(259, ' '));
			if (GetModuleFileNameW(null, exe, 260) == 0) {
				CloseHandle(dup);
				return true;
			}
			var path = "";
			try {
				path = exe.to_utf8();
			} catch (GLib.ConvertError e) {
				GLib.warning("tray path: %s", e.message);
				CloseHandle(dup);
				return true;
			}
			var slash = path.last_index_of("\\");
			if (slash < 0) {
				CloseHandle(dup);
				return true;
			}
			string16 tray_exe;
			string16 work_dir;
			try {
				tray_exe = (path.substring(0, slash + 1) + "argus-tray.exe").to_utf16();
				work_dir = path.substring(0, slash).to_utf16();
			} catch (GLib.ConvertError e) {
				GLib.warning("tray start: %s", e.message);
				CloseHandle(dup);
				return true;
			}
			var si = Win32.StartupInfo() {
				cb = (uint32) sizeof(Win32.StartupInfo),
				desktop = g_utf8_to_utf16("winsta0\\default"),
			};
			var info = ProcessInfo();
			var started = CreateProcessAsUserW(dup, tray_exe, null, null, null, false, 0, null, work_dir, &si, out info);
			CloseHandle(dup);
			if (!started) {
				GLib.warning("tray start failed: %u", GetLastError());
				return true;
			}
			CloseHandle(info.thread);
			CloseHandle(info.process);
			GLib.debug("starting tray");
			return true;
		}
	}
}
