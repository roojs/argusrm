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
	 * Headless Argus process.
	 *
	 * A {@link GLib.Application} with no window. Arguments are the
	 * same shape as ''ollmfilesd'': {@link command_line} parses
	 * {@link app_options}, including ''--debug''. {@link socket} is
	 * the app RPC. {@link download} is the download socket, fixed
	 * in the config. The Unix socket under {@link Argus.SERVER_DATA_DIR}
	 * is how the controller opens the registration window.
	 * {@link hold} keeps the process up.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var app = new Argus.Server.Application();
	 * return app.run(args);
	 * }}}
	 */
	public class Application : GLib.Application
	{
		/**
		 * App socket, ''host:port''. Empty until {@link command_line}
		 * reads the config or ''--socket''.
		 */
		public string socket { get; set; default = ""; }

		/**
		 * Download socket, ''host:port''. Empty until
		 * {@link command_line} reads the config or ''--download''.
		 */
		public string download { get; set; default = ""; }

		/**
		 * Registration socket, ''host:port''. Empty until
		 * {@link command_line} reads the config or ''--register''.
		 * {@link Offering.Rpc.open} binds it. The app socket stays up.
		 */
		public string registration { get; set; default = ""; }

		/**
		 * Server certificate and product CA. {@link command_line}
		 * fills this before either socket binds.
		 */
		public OLLMrpc.Transport.Cert tls {
			get; set; default = new OLLMrpc.Transport.Cert();
		}

		/**
		 * App socket. {@link command_line} calls
		 * {@link Net.SslListen.listen}.
		 */
		public Net.SslListen ssl_listen { get; private set; }

		/**
		 * Registered agents with in-memory connection state (defer / flapping).
		 *
		 * Key is ''agent.id''. Values are {@link Argus.Shared.Agent} instances,
		 * not DB handles.
		 */
		internal Gee.HashMap<int, Argus.Shared.Agent> connected_agents {
			get; set; default = new Gee.HashMap<int, Argus.Shared.Agent>();
		}

		/**
		 * Registration desk: TLS, registration firewall, PairPublish.
		 */
		public Offering.Network? offering { get; internal set; }

		/**
		 * Download socket. {@link command_line} calls
		 * {@link Net.Download.listen}.
		 */
		public Net.Download download_listen { get; private set; }

		/**
		 * Local addresses. Construction marks which of them are internal.
		 */
		public Net.Interfaces interfaces { get; private set; }

		/**
		 * Certificate rows. The file is ''argus.sqlite'' under
		 * {@link Argus.SERVER_DATA_DIR}.
		 */
		public SQ.Database db { get; private set; }

		/**
		 * Background task scheduler.
		 */
		public SQT.Scheduler scheduler { get; private set; }

		/**
		 * OS release catalog syncer.
		 */
		public OsUpdate os_update { get; private set; }

		/**
		 * Debian ''Packages'' catalog refresh (daily).
		 */
		public Apt.CatalogRefresh catalog_refresh { get; private set; }

		/**
		 * Dated copies of the in-memory database.
		 */
		public BackupDB backup_db { get; private set; }

		/**
		 * Unix socket the controller uses for management RPC.
		 */
		public OLLMrpc.Transport.SocketListen listen { get; private set; }

		private static bool opt_debug;
		private static bool opt_debug_critical;
		private static bool opt_foreground;
		private static string opt_socket;
		private static string opt_download;
		private static string opt_register;
		private static string opt_give_certificate = "";
		public static string opt_data_dir = "";
		/**
		 * Skip scripts git init and other slow paths (integration tests only).
		 */
		public static bool opt_test_minimal = false;
		private static bool debug_on;
		private static bool debug_critical_enabled;
		private static string debug_log_name = "server.log";
		private static GLib.FileStream? debug_log_file;
		private static bool debug_log_in_progress;

		private const GLib.OptionEntry[] app_options = {
			{ "debug", 'd', 0, GLib.OptionArg.NONE, ref opt_debug, "Enable debug output", null },
			{ "debug-critical", 0, 0, GLib.OptionArg.NONE, ref opt_debug_critical, "Treat critical warnings as errors", null },
			{ "foreground", 0, 0, GLib.OptionArg.NONE, ref opt_foreground, "Run in this process and do not fork", null },
			{ "socket", 0, 0, GLib.OptionArg.STRING, ref opt_socket, "App socket host:port", "HOST:PORT" },
			{ "download", 0, 0, GLib.OptionArg.STRING, ref opt_download, "Download socket host:port", "HOST:PORT" },
			{ "register", 0, 0, GLib.OptionArg.STRING, ref opt_register, "Registration socket host:port", "HOST:PORT" },
			{ "data-dir", 0, 0, GLib.OptionArg.STRING, ref opt_data_dir, "Server state directory", "DIR" },
			{ "give-me-a-certificate", 0, 0, GLib.OptionArg.STRING,
				ref opt_give_certificate,
				"Local Unix enrollment", "agent|controller" },
			{ null }
		};

		private bool firewall_connected = false;
		private OLLMrpc.Client.SocketSession firewall_session;

		/**
		 * Send one call to the firewall server.
		 *
		 * The caller builds ''args'' with {@link OLLMrpc.args}.
		 * Yields the connect and the call on the worker main loop.
		 *
		 * @param method firewall server RPC name
		 * @param args request arguments
		 * @return true when the firewall server accepted it
		 */
		internal async bool firewall_send(string method, Gee.ArrayList<GLib.Value?> args)
		{
			if (!this.firewall_connected) {
				var session = new OLLMrpc.Client.SocketSession("", "", "/run/argusrm/firewall.sock") {
					live_handles = false,
					call_timeout_seconds = 5
				};
				var hello_args = OLLMrpc.args("iss", 1, "argusrm-server", Argus.VERSION);
				var hello = new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = hello_args
				};
				if (!yield session.connect(hello)) {
					return false;
				}
				this.firewall_session = session;
				this.firewall_connected = true;
			}
			var request = new OLLMrpc.Request() {
				method = method,
				args = args
			};
			try {
				var response = yield this.firewall_session.call(request);
				if (response.error != null) {
					return false;
				}
				return response.retval.get_boolean();
			} catch (GLib.Error e) {
				return false;
			}
		}

		private async void open_services(GLib.ApplicationCommandLine command_line)
		{
			string[] values = {};
			foreach (var address in SQT.Agent.allowlist(this.db, this.interfaces)) {
				values += address.to_string();
			}
			if (!yield this.firewall_send("Firewall.apply_management", OLLMrpc.args("as", values))) {
				this.listen.stop();
				command_line.printerr("error: firewall allowlist was not applied\n");
				Process.exit(1);
			}
			if (!yield this.firewall_send("Firewall.enable_management", OLLMrpc.args(""))) {
				this.listen.stop();
				command_line.printerr("error: firewall was not enabled\n");
				Process.exit(1);
			}
			if (!yield this.firewall_send("Firewall.apply_registration", OLLMrpc.args("as", new string[0]))) {
				this.listen.stop();
				command_line.printerr("error: registration firewall was not applied\n");
				Process.exit(1);
			}
			if (!yield this.firewall_send("Firewall.enable_registration", OLLMrpc.args(""))) {
				this.listen.stop();
				command_line.printerr("error: registration firewall was not enabled\n");
				Process.exit(1);
			}
			if (!this.ssl_listen.listen()) {
				this.listen.stop();
				command_line.printerr("error: app socket did not bind\n");
				Process.exit(1);
			}
			if (!this.download_listen.listen()) {
				command_line.printerr(
					"warning: download socket did not bind; registration and management stay up\n");
			}
			this.scheduler.start();
			this.os_update.start();
			this.catalog_refresh.start();
			this.backup_db.start();
			GLib.debug("staying up");
		}

		/**
		 * Fork the daemon into a root firewall server and an argusrm worker.
		 *
		 * The child drops to ''argusrm'', keeps
		 * {@link LibCap.CAP_NET_BIND_SERVICE}, then constructs. The
		 * parent registers {@link Net.FirewallServer} and runs
		 * {@link Net.FirewallServer.serve}. It does not construct
		 * this class. ''--help'',
		 * ''--give-me-a-certificate'', and ''--foreground'' are
		 * handled in ''main'' and do not reach here.
		 * ''--foreground'' runs the worker in this process so a
		 * debugger stays attached.
		 * The parent gives {@link Argus.SERVER_DATA_DIR} and the
		 * sqlite files to ''argusrm'' before the worker starts.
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
			unowned Posix.Passwd? worker = Posix.getpwnam("argusrm");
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
			if (GLib.FileUtils.test(Argus.SERVER_DATA_DIR, GLib.FileTest.IS_DIR) &&
				Posix.chown(Argus.SERVER_DATA_DIR, worker.pw_uid, worker.pw_gid) != 0) {
				GLib.printerr("error: could not give %s to argusrm\n", Argus.SERVER_DATA_DIR);
				return 1;
			}
			var sqlite = GLib.Path.build_filename(Argus.SERVER_DATA_DIR, "argus.sqlite");
			if (GLib.FileUtils.test(sqlite, GLib.FileTest.EXISTS) &&
				Posix.chown(sqlite, worker.pw_uid, worker.pw_gid) != 0) {
				GLib.printerr("error: could not give %s to argusrm\n", sqlite);
				return 1;
			}
			var sqlite_new = sqlite + ".new";
			if (GLib.FileUtils.test(sqlite_new, GLib.FileTest.EXISTS) &&
				Posix.chown(sqlite_new, worker.pw_uid, worker.pw_gid) != 0) {
				GLib.printerr("error: could not give %s to argusrm\n", sqlite_new);
				return 1;
			}
			Application.debug_log_name = "server-root.log";
			GLib.Log.set_default_handler((dom, lvl, msg) => {
				Application.debug_log(dom, lvl, msg);
			});
			var firewall = new Net.FirewallServer() {
				uid = (uint32) worker.pw_uid,
				gid = (uint32) worker.pw_gid,
				child = pid,
				ready_fd = pipe_fds[1]
			};
			OLLMrpc.rpc_register();
			OLLMrpc.Daemon.rpc_register();
			Net.FirewallServer.rpc_register();
			OLLMrpc.Request.register("Firewall", firewall);
			OLLMrpc.Request.register("RPC-Daemon", firewall);
			return firewall.serve();
		}

		/**
		 * Create the process.
		 *
		 * The id is ''org.roojs.Argus''. Flags are
		 * {@link GLib.ApplicationFlags.HANDLES_COMMAND_LINE} and
		 * {@link GLib.ApplicationFlags.NON_UNIQUE}, as in ''ollmfilesd''.
		 * Service mode is not used: it rejects arguments.
		 * The state directory is mode 0700, so only its owner can
		 * read the database and the socket.
		 * A root process gives that directory and the sqlite files
		 * to ''argusrm'' before the database opens.
		 */
		public Application()
		{
			Object(
				application_id: "org.roojs.Argus",
				flags: GLib.ApplicationFlags.HANDLES_COMMAND_LINE | GLib.ApplicationFlags.NON_UNIQUE
			);
			// Checkout and commits need libgit2 initialized.
			Ggit.init();
			this.ssl_listen = new Net.SslListen(this);
			this.download_listen = new Net.Download(this);
			this.interfaces = new Net.Interfaces();
			var data_dir = opt_data_dir != "" ? opt_data_dir : Argus.SERVER_DATA_DIR;
			if (!GLib.FileUtils.test(data_dir, GLib.FileTest.IS_DIR)) {
				GLib.DirUtils.create_with_parents(data_dir, 0700);
			}
			GLib.FileUtils.chmod(data_dir, 0700);
			var git_dir = GLib.Path.build_filename(data_dir, "git");
			var scripts_dir = GLib.Path.build_filename(data_dir, "scripts");
			if (!GLib.FileUtils.test(git_dir, GLib.FileTest.IS_DIR)) {
				GLib.DirUtils.create_with_parents(git_dir, 0700);
			}
			if (!GLib.FileUtils.test(scripts_dir, GLib.FileTest.IS_DIR)) {
				GLib.DirUtils.create_with_parents(scripts_dir, 0700);
			}
			if (Posix.geteuid() == 0) {
				unowned Posix.Passwd? worker = Posix.getpwnam("argusrm");
				if (worker == null) {
					GLib.printerr("error: user argusrm does not exist\n");
					Process.exit(1);
				}
				if (Posix.chown(data_dir, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", data_dir);
					Process.exit(1);
				}
				if (Posix.chown(git_dir, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", git_dir);
					Process.exit(1);
				}
				if (Posix.chown(scripts_dir, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", scripts_dir);
					Process.exit(1);
				}
				var sqlite = GLib.Path.build_filename(data_dir, "argus.sqlite");
				if (GLib.FileUtils.test(sqlite, GLib.FileTest.EXISTS) &&
					Posix.chown(sqlite, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", sqlite);
					Process.exit(1);
				}
				var sqlite_new = sqlite + ".new";
				if (GLib.FileUtils.test(sqlite_new, GLib.FileTest.EXISTS) &&
					Posix.chown(sqlite_new, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", sqlite_new);
					Process.exit(1);
				}
			}
			this.db = new SQ.Database(
				GLib.Path.build_filename(data_dir, "argus.sqlite"), true);
			if (Posix.geteuid() == 0) {
				unowned Posix.Passwd? worker = Posix.getpwnam("argusrm");
				if (worker == null) {
					GLib.printerr("error: user argusrm does not exist\n");
					Process.exit(1);
				}
				if (GLib.FileUtils.test(this.db.filename, GLib.FileTest.EXISTS) &&
					Posix.chown(this.db.filename, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", this.db.filename);
					Process.exit(1);
				}
				if (GLib.FileUtils.test(this.db.filename + ".new", GLib.FileTest.EXISTS) &&
					Posix.chown(this.db.filename + ".new", worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n",
						this.db.filename + ".new");
					Process.exit(1);
				}
			}
			this.scheduler = new SQT.Scheduler(this);
			this.os_update = new OsUpdate(this);
			this.catalog_refresh = new Apt.CatalogRefresh(this);
			this.backup_db = new BackupDB(this);
			this.listen = new OLLMrpc.Transport.SocketListen(
				GLib.Path.build_filename(data_dir, "argus.sock")) {
				live_handles = true
			};
			GLib.Log.set_default_handler((dom, lvl, msg) => {
				Application.debug_log(dom, lvl, msg);
			});
			this.shutdown.connect(() => {
				if (this.offering != null) {
					this.offering.pair_publish.stop();
					this.offering.listen.stop();
				}
				this.scheduler.stop();
				this.os_update.stop();
				this.catalog_refresh.stop();
				this.listen.stop();
				this.db.backup_real();
				if (Posix.geteuid() != 0) {
					this.ssl_listen.stop();
					this.download_listen.stop();
					return;
				}
				unowned Posix.Passwd? worker = Posix.getpwnam("argusrm");
				if (worker == null) {
					this.ssl_listen.stop();
					this.download_listen.stop();
					return;
				}
				if (GLib.FileUtils.test(this.db.filename, GLib.FileTest.EXISTS) &&
					Posix.chown(this.db.filename, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", this.db.filename);
				}
				if (GLib.FileUtils.test(this.db.filename + ".new", GLib.FileTest.EXISTS) &&
					Posix.chown(this.db.filename + ".new", worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n",
						this.db.filename + ".new");
				}
				this.ssl_listen.stop();
				this.download_listen.stop();
			});
		}

		/**
		 * Parse arguments, open both sockets, and stay up.
		 *
		 * {@link fork} checks root before the split. This method
		 * runs as ''argusrm'' in the worker. ''--help'' still prints.
		 * ''--debug''
		 * shows log lines on stderr. ''--socket'' is the
		 * app RPC. ''--download'' is the download socket.
		 * ''--register'' is the registration socket. When a flag
		 * is absent, the value is one line in the config under
		 * {@link Argus.SERVER_SYSCONFDIR}. The default build is
		 * ''/etc/argusrm/socket'', ''/etc/argusrm/download'', and
		 * ''/etc/argusrm/register''. Each line is ''host:port''.
		 * With no line, the process uses ''0.0.0.0'' and the build
		 * ports {@link Argus.SOCKET_PORT}, {@link Argus.DOWNLOAD_PORT},
		 * and {@link Argus.REGISTER_PORT}. The registration socket
		 * stays closed until {@link Offering.Rpc.open}.
		 * {@link Initialize.fetch_osquery}
		 * fetches the osquery installers into {@link Argus.SERVER_DATA_DIR}
		 * before the sockets bind. {@link Offering.Rpc} on the
		 * The Unix socket binds before nftables so local certificate
		 * issue still works when the firewall step fails. Unix socket
		 * opens the registration window.
		 *
		 * @param command_line arguments for this launch
		 * @return zero when both sockets are up or help was printed,
		 *   otherwise the option or bind error
		 */
		public override int command_line(GLib.ApplicationCommandLine command_line)
		{
			OLLMrpc.rpc_register();
			OLLMrpc.Daemon.rpc_register();
			Argus.Shared.SQT.Server.rpc_register();
			opt_debug = false;
			opt_debug_critical = false;
			opt_socket = "";
			opt_download = "";
			opt_register = "";
			opt_data_dir = "";
			opt_give_certificate = "";
			var args = command_line.get_arguments();
			var opt_context = new GLib.OptionContext(this.application_id);
			opt_context.set_help_enabled(true);
			opt_context.add_main_entries(app_options, null);
			foreach (var arg in args) {
				if (arg == "--help" || arg == "-h") {
					command_line.print("%s", opt_context.get_help(true, null));
					return 0;
				}
			}
			try {
				unowned string[] unowned_args = args;
				opt_context.parse(ref unowned_args);
			} catch (GLib.OptionError e) {
				command_line.printerr("error: %s\n", e.message);
				command_line.printerr("Run '%s --help' to see a full list of available command line options.\n",
					args[0]);
				return 1;
			}
			debug_on = opt_debug;
			debug_critical_enabled = opt_debug_critical;
			if (opt_give_certificate != "") {
				var code = this.issue_local_certificate(
					command_line, opt_give_certificate);
				if (Posix.geteuid() != 0) {
					Posix._exit(code);
					return code;
				}
				unowned Posix.Passwd? worker = Posix.getpwnam("argusrm");
				if (worker == null) {
					Posix._exit(code);
					return code;
				}
				if (GLib.FileUtils.test(this.db.filename, GLib.FileTest.EXISTS) &&
					Posix.chown(this.db.filename, worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n", this.db.filename);
				}
				if (GLib.FileUtils.test(this.db.filename + ".new", GLib.FileTest.EXISTS) &&
					Posix.chown(this.db.filename + ".new", worker.pw_uid, worker.pw_gid) != 0) {
					GLib.printerr("error: could not give %s to argusrm\n",
						this.db.filename + ".new");
				}
				Posix._exit(code);
				return code;
			}
			this.socket = opt_socket;
			this.download = opt_download;
			this.registration = opt_register;
			if (this.socket == "") {
				var path = GLib.Path.build_filename(Argus.SERVER_SYSCONFDIR, "socket");
				var text = "";
				try {
					GLib.FileUtils.get_contents(path, out text);
				} catch (GLib.Error e) {
					text = "";
				}
				this.socket = text.strip();
			}
			if (this.socket == "") {
				this.socket = "0.0.0.0:" + Argus.SOCKET_PORT.to_string();
			}
			if (this.download == "") {
				var path = GLib.Path.build_filename(Argus.SERVER_SYSCONFDIR, "download");
				var text = "";
				try {
					GLib.FileUtils.get_contents(path, out text);
				} catch (GLib.Error e) {
					text = "";
				}
				this.download = text.strip();
			}
			if (this.download == "") {
				this.download = "0.0.0.0:" + Argus.DOWNLOAD_PORT.to_string();
			}
			if (this.registration == "") {
				var path = GLib.Path.build_filename(Argus.SERVER_SYSCONFDIR, "register");
				var text = "";
				try {
					GLib.FileUtils.get_contents(path, out text);
				} catch (GLib.Error e) {
					text = "";
				}
				this.registration = text.strip();
			}
			if (this.registration == "") {
				this.registration = "0.0.0.0:" + Argus.REGISTER_PORT.to_string();
			}
			this.offering = new Offering.Network(this);
			this.offering.endpoint = this.registration;
			var data_dir = opt_data_dir != "" ? opt_data_dir : Argus.SERVER_DATA_DIR;
			var unix_sock = GLib.Path.build_filename(data_dir, "argus.sock");
			if (this.listen.socket_path != unix_sock) {
				this.listen = new OLLMrpc.Transport.SocketListen(unix_sock) {
					live_handles = true
				};
			}
			var scripts_dir = GLib.Path.build_filename(data_dir, "scripts");
			if (!GLib.FileUtils.test(scripts_dir, GLib.FileTest.IS_DIR)) {
				GLib.DirUtils.create_with_parents(scripts_dir, 0700);
			}
			if (!Application.opt_test_minimal) {
				SQT.Script.check_repo(scripts_dir);
			}
			var tls_dir = GLib.Path.build_filename(data_dir, "tls");
			if (!GLib.FileUtils.test(tls_dir, GLib.FileTest.IS_DIR)) {
				GLib.DirUtils.create_with_parents(tls_dir, 0700);
			}
			var ca_pem = GLib.Path.build_filename(tls_dir, "server-ca.pem");
			var ca_key = GLib.Path.build_filename(tls_dir, "server-ca-key.pem");
			if (!GLib.FileUtils.test(ca_pem, GLib.FileTest.EXISTS)
				|| !GLib.FileUtils.test(ca_key, GLib.FileTest.EXISTS)) {
				GLib.FileUtils.remove(ca_pem);
				GLib.FileUtils.remove(ca_key);
				GLib.FileUtils.remove(GLib.Path.build_filename(tls_dir, "server.pem"));
				GLib.FileUtils.remove(GLib.Path.build_filename(tls_dir, "server-key.pem"));
				GLib.FileUtils.remove(GLib.Path.build_filename(tls_dir, "server.csr"));
			}
			var ca = new OLLMrpc.Transport.Cert() {
				dir = tls_dir,
				cert_pem = "server-ca.pem",
				key_pem = "server-ca-key.pem",
				trust_pem = "server-ca.pem",
				cn = "Argus RM Server CA",
				certificate_authority = true
			};
			ca.ensure();
			GLib.FileUtils.chmod(ca_key, 0600);
			this.tls.dir = tls_dir;
			this.tls.ca_pem_path = ca_pem;
			this.tls.ca_key_path = ca_key;
			this.tls.server_san = true;
			this.tls.cn = "argus";
			this.tls.ensure();
			if (this.tls.trust == null) {
				command_line.printerr("error: CA trust was not loaded\n");
				return 1;
			}
			Registration.rpc_register();
			Argus.Shared.Agent.rpc_register();
			Argus.Shared.OsReleases.rpc_register();
			Daemon.rpc_register();
			OSQuery.rpc_register();
			Command.rpc_register();
			Rdp.Relay.rpc_register();
			SQT.rpc_register();
			Offering.rpc_register();
			SQV.rpc_register();
			Argus.Shared.Agent.init_db(this.db);
			Argus.Shared.AgentPending.init_db(this.db);
			Argus.Shared.OsReleases.init_db(this.db);
			Argus.Shared.OSQuery.init_db(this.db);
			Argus.Shared.SQT.init_db(this.db);
			Argus.Shared.OSQuery.AptSources.init_db(this.db);
			new SQT.Script.for_rpc(this).import_defaults();
			OLLMrpc.Request.register("Registration", new Registration(this));
			OLLMrpc.Request.register("RPC-Daemon", new Daemon());
			OLLMrpc.Request.register("OSQuery", new OSQuery(this));
			Argus.Shared.OSQuery.register();
			OLLMrpc.Request.register("OsReleases", new Argus.Shared.OsReleases());
			OLLMrpc.Request.register("Command", new Command.for_rpc(this));
			Offering.register(this);
			SQT.register(this);
			SQV.register(this);
			if (!(new Initialize()).fetch_osquery()) {
				command_line.printerr(
					"warning: download store was not created; registration stays up\n");
			}
			if (!this.listen.start()) {
				command_line.printerr("error: local socket did not bind at %s\n", unix_sock);
				return 1;
			}
			command_line.print("unix registration socket at %s\n", unix_sock);

			var colon = this.socket.last_index_of(":");
			var port = Argus.SOCKET_PORT;
			if (colon > 0 && !int.try_parse(this.socket.substring(colon + 1), out port)) {
				this.listen.stop();
				command_line.printerr("error: app socket port is invalid\n");
				return 1;
			}
			if (port < 1 || port > 65535) {
				this.listen.stop();
				command_line.printerr("error: app socket port is invalid\n");
				return 1;
			}
			var register_colon = this.registration.last_index_of(":");
			var register_port = Argus.REGISTER_PORT;
			if (register_colon > 0 && !int.try_parse(this.registration.substring(register_colon + 1), out register_port)) {
				this.listen.stop();
				command_line.printerr("error: registration socket port is invalid\n");
				return 1;
			}
			if (register_port < 1 || register_port > 65535) {
				this.listen.stop();
				command_line.printerr("error: registration socket port is invalid\n");
				return 1;
			}
			this.open_services.begin(command_line);
			this.hold();
			return 0;
		}

		/**
		 * Write one log line, and show it when ''--debug'' is on.
		 *
		 * Critical lines are always shown. ''--debug-critical'' aborts
		 * on a critical line. Every line is also appended to the cache
		 * log for this application.
		 *
		 * @param domain log domain, empty when the caller passed none
		 * @param level log level
		 * @param message log text
		 */
		private int issue_local_certificate(
			GLib.ApplicationCommandLine command_line,
			string role)
		{
#if LINUX
			if (Posix.geteuid() != 0) {
				command_line.print("%s\n", Json.gobject_to_data(
					new Argus.Shared.SQT.Server() {
						error = "root is required"
					}, null));
				return 1;
			}
#else
			command_line.print("%s\n", Json.gobject_to_data(
				new Argus.Shared.SQT.Server() {
					error = "local certificate issue is Linux only"
				}, null));
			return 1;
#endif
			if (role != "agent" && role != "controller") {
				command_line.print("%s\n", Json.gobject_to_data(
					new Argus.Shared.SQT.Server() {
						error = "use --give-me-a-certificate agent or controller"
					}, null));
				return 1;
			}
			var username = role == "controller" ?
				GLib.Environment.get_user_name() : "";
			var data_dir = opt_data_dir != "" ?
				opt_data_dir : Argus.SERVER_DATA_DIR;
			var sock = GLib.Path.build_filename(data_dir, "argus.sock");
			if (!GLib.FileUtils.test(sock, GLib.FileTest.EXISTS)) {
				command_line.print("%s\n", Json.gobject_to_data(
					new Argus.Shared.SQT.Server() {
						error = "The management server is not running."
					}, null));
				return 1;
			}
			var loop = new GLib.MainLoop();
			var exit_code = 1;
			var rpc = new OLLMrpc.Client.SocketSession("", "", sock) {
				live_handles = true,
				call_timeout_seconds = 5
			};
			rpc.debug = false;
			rpc.connect.begin(new OLLMrpc.Request() {
				method = "RPC-Daemon.hello",
				args = OLLMrpc.args("iss", 1, "argusrm-server", Argus.VERSION)
			}, null, (obj, res) => {
				try {
					if (!rpc.connect.end(res)) {
						throw new GLib.IOError.FAILED(rpc.connect_error.message);
					}
				} catch (GLib.Error e) {
					command_line.print("%s\n", Json.gobject_to_data(
						new Argus.Shared.SQT.Server() {
							error = e.message
						}, null));
					loop.quit();
					return;
				}
				rpc.call.begin(new OLLMrpc.Request() {
					method = "Registration.certificate",
					args = OLLMrpc.args("s", username)
				}, (call_obj, call_res) => {
					try {
						var response = rpc.call.end(call_res);
						if (response.error != null) {
							throw new GLib.IOError.FAILED(
								response.error.message);
						}
						command_line.print("%s\n", Json.gobject_to_data(
							(Argus.Shared.SQT.Server) response.retval, null));
						exit_code = 0;
					} catch (GLib.Error e) {
						command_line.print("%s\n", Json.gobject_to_data(
							new Argus.Shared.SQT.Server() {
								error = e.message
							}, null));
					}
					loop.quit();
					return;
				});
			});
			loop.run();
			return exit_code;
		}

		private static void debug_log(string? domain, GLib.LogLevelFlags level, string message)
		{
			if (debug_log_in_progress) {
				return;
			}
			var timestamp = (new GLib.DateTime.now_local()).format("%H:%M:%S.%f");
			var shown_domain = domain == null ? "" : domain;
			var show = debug_on || (level & GLib.LogLevelFlags.LEVEL_CRITICAL) != 0;
			if (show) {
				GLib.stderr.printf(timestamp + ": " + level.to_string() + " : " +
					shown_domain + " : " + message + "\n");
			}
			if ((level & GLib.LogLevelFlags.LEVEL_CRITICAL) != 0 && debug_critical_enabled) {
				GLib.error("Critical warning: [%s] %s", shown_domain, message);
			}
			debug_log_in_progress = true;
			if (debug_log_file == null) {
				var configured_log_dir = GLib.Environment.get_variable("ARGUS_LOG_DIR");
				var log_dir = configured_log_dir == null || configured_log_dir == "" ?
					GLib.Path.build_filename(GLib.Environment.get_user_cache_dir(), "argusrm") :
					configured_log_dir;
				var log_file_path = GLib.Path.build_filename(log_dir, debug_log_name);
				if (!GLib.FileUtils.test(log_dir, GLib.FileTest.IS_DIR)) {
					GLib.DirUtils.create_with_parents(log_dir, 0755);
				}
				debug_log_file = GLib.FileStream.open(log_file_path, "w");
				if (debug_log_file == null) {
					GLib.stderr.printf("ERROR: FAILED TO OPEN DEBUG LOG FILE: Unable to open file stream\n");
					debug_log_in_progress = false;
					return;
				}
			}
			debug_log_file.puts(timestamp + ": " + level.to_string() + " : " + message + "\n");
			debug_log_file.flush();
			debug_log_in_progress = false;
		}

		/**
		 * Send one notification on the Unix socket and the app socket.
		 *
		 * @param notification bin notification
		 */
		public void broadcast(OLLMrpc.Notification notification)
		{
			this.listen.broadcast(notification);
			this.ssl_listen.broadcast(notification);
		}
	}
}
