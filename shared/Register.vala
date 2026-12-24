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

namespace Argus.Shared
{
	/**
	 * Registration outcomes.
	 *
	 * Enroll sends ''ALREADY_REGISTERED'' as the reply error code.
	 * Local enroll throws the same value.
	 */
	public errordomain RegistrationError {
		ALREADY_REGISTERED = -32004
	}

	/**
	 * Certificate registration and deregistration with Argus.
	 *
	 * {@link try_connection} and {@link try_batch} enroll a machine;
	 * {@link save} persists the outcome to SQLite. {@link remove} and
	 * {@link remove_local} drop a saved management-server row (controller
	 * deregister).
	 *
	 * == Example ==
	 *
	 * {{{
	 * var registration = new Argus.Shared.Register();
	 * var code = registration.try_connection(host, port, pin, "desktop");
	 * }}}
	 */
	public class Register : GLib.Object
	{
		/**
		 * Certificate storage directory.
		 *
		 * Empty uses the current user's ''argus'' data directory.
		 * A privileged caller may set a system agent directory.
		 */
		public string data_dir = "";

		/**
		 * Client SQLite for {@link save}.
		 *
		 * The agent or controller sets this before {@link save}.
		 */
		public SQ.Database? client_db = null;

		/**
		 * Device or host name for {@link try_connection} and {@link save}.
		 *
		 * Agents set this to {@link GLib.Environment.get_host_name}. When
		 * empty, that name is used at RPC time. Controllers use
		 * {@link hostname} for the management identity fields instead.
		 */
		public string host_name = "";

		/**
		 * True stores this registration as a control client.
		 *
		 * Agents leave this false. Controllers set it explicitly.
		 */
		public bool is_controller = false;

		/**
		 * True sends pin ''0000'' as a batch request.
		 *
		 * The Linux agent sets this for ''--request''. An open
		 * registration window queues that request and returns a
		 * temporary certificate.
		 */
		public bool batch = false;

		/**
		 * True when the reply was ''pending''.
		 *
		 * The certificate files are stored. The same registration
		 * connection stays open until accept or reject.
		 */
		public bool pending = false;

		/**
		 * 0 waiting, 1 accepted, -1 rejected.
		 *
		 * The handler on the registration client sets this when
		 * the client is constructed.
		 */
		public int verdict = 0;

		/**
		 * Open registration client for this attempt.
		 */
		private OLLMrpc.Transport.TlsClient? connection = null;

		/**
		 * Pin sent with the enroll.
		 */
		private string pin = "";

		/**
		 * Certificate request sent with the enroll.
		 */
		private string csr = "";

		/**
		 * Requester name sent with the enroll.
		 */
		private string device = "";

		/**
		 * Operating-system family sent with the enroll.
		 */
		private string family = "";

		/**
		 * Operating-system login name for a controller registration.
		 *
		 * Agents leave this empty.
		 */
		public string username = "";

		/**
		 * Machine name for a controller registration.
		 *
		 * Agents leave this empty.
		 */
		public string hostname = "";

		private string registration_dir()
		{
			if (this.data_dir != "") {
				return this.data_dir;
			}
			return GLib.Path.build_filename(
				GLib.Environment.get_user_data_dir(), "argus");
		}

		/**
		 * Reply material from the last successful {@link try_connection}.
		 * Null until a success path assigns it. Persist with
		 * {@link save} on a platform subclass instance.
		 */
		public Argus.Shared.SQT.Server? server_row { get; set; }

		public enum Phase
		{
			IDLE,
			BROWSING,
			PROBING,
			AWAITING_PIN,
			ENROLLING,
			SUCCEEDED,
			FAILED
		}

		public Phase phase { get; set; default = Phase.IDLE; }

		/**
		 * Tray and service enrollment line (Windows ''agent.status'').
		 */
		public enum Status {
			IDLE,
			LISTENING,
			NEED_PIN,
			BULK_PENDING,
			REGISTERED,
			REJECTED,
		}

		public Status status { get; set; default = Status.IDLE; }

		/**
		 * Registration host (from browse, manual entry, or
		 * {@link hostport} setter).
		 */
		public string host { get; private set; default = ""; }

		/**
		 * Registration port.
		 */
		public uint16 port { get; private set; default = 0; }

		/**
		 * ''host:port'' view of {@link host} and {@link port}.
		 *
		 * Set parses a combined string; get returns ''host:port'' or
		 * empty when either part is missing.
		 */
		public string hostport
		{
			owned get
			{
				if (this.host == "" || this.port < 1) {
					return "";
				}
				return this.host + ":" + this.port.to_string();
			}
			set
			{
				var mark = value.last_index_of(":");
				if (mark <= 0) {
					this.host = "";
					this.port = 0;
					return;
				}
				var parsed = 0;
				if (!int.try_parse(value.substring(mark + 1), out parsed) ||
					parsed < 1 || parsed > 65535) {
					this.host = "";
					this.port = 0;
					return;
				}
				this.host = value.substring(0, mark);
				this.port = (uint16) parsed;
			}
		}

		/**
		 * Server id from the browse TXT record.
		 */
		public string server_id { get; private set; default = ""; }

		/**
		 * Co-located {@link Argus.SERVER_EXECUTABLE} and loopback
		 * management port accept TCP.
		 */
		public bool local_registration { get; private set; default = false; }

		/**
		 * Label text for UI (status or last error).
		 */
		public string detail { get; set; default = ""; }

		/**
		 * True when {@link connect} is polling a typed host instead of browse.
		 */
		public bool probe_by_address { get; private set; default = false; }

		/**
		 * Registration finished; {@link server_row} is set.
		 */
		public signal void enrolled();

		private Browse browse = new Browse();
		private uint browse_source = 0;
		private uint poll_source = 0;
		private int poll_token = 0;

		/**
		 * Update {@link local_registration} without starting a flow.
		 */
		public void probe_local()
		{
			this.local_registration = false;
			if (!GLib.FileUtils.test(Argus.SERVER_EXECUTABLE, GLib.FileTest.IS_EXECUTABLE)) {
				return;
			}
			GLib.SocketConnection conn;
			try {
				var client = new GLib.SocketClient() {
					timeout = 2
				};
				conn = client.connect_to_host(
					"127.0.0.1", (uint16) Argus.SOCKET_PORT, null);
			} catch (GLib.Error e) {
				return;
			}
			try {
				conn.close();
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
			}
			this.local_registration = true;
		}

		public void stop()
		{
			this.poll_token++;
			if (this.browse_source != 0) {
				GLib.Source.remove(this.browse_source);
				this.browse_source = 0;
			}
			if (this.poll_source != 0) {
				GLib.Source.remove(this.poll_source);
				this.poll_source = 0;
			}
			this.browse.stop();
			this.host = "";
			this.port = 0;
			this.server_id = "";
			this.probe_by_address = false;
			this.phase = Phase.IDLE;
		}

		public void start_browse()
		{
			this.stop();
			this.phase = Phase.BROWSING;
			this.detail = "Looking for a management server…";
			this.browse.start();
			this.browse_source = GLib.Timeout.add(200, this.on_mdns_poll);
		}

		/**
		 * True when ''host'' matches a saved server row for controller
		 * add-connection ({@link is_controller} and {@link client_db}).
		 *
		 * @param host name or address from browse or tunnel scan
		 */
		public bool has_server(string host)
		{
			if (!this.is_controller || this.client_db == null || host == "") {
				return false;
			}
			var known = new Gee.ArrayList<Argus.Shared.SQT.Server>();
			var int_binds = new Gee.HashMap<string, int>();
			var text_binds = new Gee.HashMap<string, string>();
			text_binds.set("host", host);
			text_binds.set("addr_start", host + ":%");
			text_binds.set("addr_mid", "%\n" + host + ":%");
			Argus.Shared.SQT.Server.query(this.client_db).selectWhere("""
				WHERE deleted_dt = 0 AND (
					name = $host OR last_host = $host OR hostname = $host
					OR addresses LIKE $addr_start OR addresses LIKE $addr_mid)
				LIMIT 1
				""", int_binds, text_binds, known);
			return known.size > 0;
		}

		public new void connect(string host, uint16 port)
		{
			this.stop();
			this.probe_by_address = true;
			this.host = host;
			this.port = port;
			this.server_id = "";
			this.detail = "Connecting to " + this.host + "…";
			this.phase = Phase.PROBING;
			this.poll_source = GLib.Timeout.add_seconds(20, this.probe);
			this.probe();
		}

		/**
		 * Stop browse and wait for the PIN on a host that already
		 * answered the registration port (for example
		 * {@link TunnelScan}).
		 *
		 * {@link detail} names that host so the PIN step shows the
		 * address.
		 */
		public void adopt_probed_server(string host, uint16 port)
		{
			this.stop();
			this.probe_by_address = true;
			this.host = host;
			this.port = port;
			this.server_id = "";
			this.detail = "Found on the VPN at " + host +
				". Enter the six-digit PIN.";
			this.phase = Phase.AWAITING_PIN;
		}

		/**
		 * Send the PIN on the current {@link hostport}.
		 *
		 * A refusal from the server is kept as {@link detail}. Any
		 * other failure says registration failed.
		 *
		 * @param pin six-digit registration PIN
		 */
		public async void submit_pin(string pin) throws GLib.Error
		{
			if (this.phase != Phase.AWAITING_PIN) {
				throw new GLib.IOError.FAILED("registration is not waiting for a PIN");
			}
			if (this.host == "" || this.port < 1) {
				this.detail = "Bad address";
				this.phase = Phase.FAILED;
				return;
			}
			var registering = "Registering with " + this.host + "…";
			this.detail = registering;
			this.phase = Phase.ENROLLING;
			var requester = this.host_name != "" ?
				this.host_name : GLib.Environment.get_host_name();
			var code = this.try_connection(this.host, this.port, pin, requester);
			if (code != 0) {
				if (this.detail == registering) {
					this.detail = "Registration failed";
				}
				this.phase = Phase.FAILED;
				return;
			}
			this.detail = "Registration succeeded";
			this.phase = Phase.SUCCEEDED;
			this.enrolled();
		}

		/**
		 * Poll mDNS while {@link phase} is ''BROWSING''.
		 */
		private bool on_mdns_poll()
		{
			if (this.phase != Phase.BROWSING) {
				return false;
			}
			var hit = this.browse.poll();
			if (hit == "") {
				return true;
			}
			if (hit == "none") {
#if ANDROID
				if (!this.probe_by_address) {
					this.detail = "No management server found";
					this.browse.start();
					return true;
				}
#endif
				this.detail = "No management server found";
				this.browse.start();
				return true;
			}
			var nl = hit.index_of("\n");
			if (nl <= 0 || !GLib.Uuid.string_is_valid(hit.substring(0, nl))) {
				this.browse.stop();
				this.browse_source = 0;
				this.phase = Phase.FAILED;
				this.detail = "No server id";
				return false;
			}
			this.server_id = hit.substring(0, nl);
			this.hostport = hit.substring(nl + 1);
			if (this.is_controller && this.browse.bulk) {
				this.browse.stop();
				this.browse.start();
				return true;
			}
			if (this.has_server(this.host)) {
				this.browse.stop();
				this.browse.start();
				return true;
			}
			this.browse.stop();
			this.browse_source = 0;
			this.probe_by_address = false;
			if (this.browse.bulk) {
				return false;
			}
			this.detail = "Management server found at " + this.host + ". Enter the six-digit PIN.";
			this.phase = Phase.AWAITING_PIN;
			return false;
		}

		/**
		 * Start one async TCP check to the registration port on
		 * {@link host} and {@link port}. The 20 s timer calls this again until the
		 * port answers or the flow is cancelled.
		 *
		 * @return true to leave the timer running
		 */
		private bool probe()
		{
			if (this.phase != Phase.PROBING) {
				return false;
			}
			if (this.host == "" || this.port < 1) {
				this.phase = Phase.FAILED;
				this.detail = "Not active";
				return false;
			}
			var token = this.poll_token;
			var client = new GLib.SocketClient () {
				timeout = 5
			};
			client.connect_to_host_async.begin(
				this.host, this.port, null,
				(obj, res) => {
					this.on_probe_complete(token, client, res);
				}
			);
			return true;
		}

		/**
		 * Handle {@link GLib.SocketClient.connect_to_host_async} for
		 * {@link probe}.
		 *
		 * @param token {@link poll_token} when the probe started
		 * @param client socket client for this attempt
		 * @param res async result
		 */
		private void on_probe_complete(
			int token, GLib.SocketClient client, GLib.AsyncResult res)
		{
			if (token != this.poll_token) {
				return;
			}
			if (this.phase != Phase.PROBING) {
				return;
			}
			var opened = false;
			try {
				var conn = client.connect_to_host_async.end(res);
				opened = true;
				try {
					conn.close();
				} catch (GLib.Error close_error) {
					GLib.warning("%s", close_error.message);
				}
			} catch (GLib.Error e) {
				opened = false;
			}
			if (!opened) {
				this.detail = this.host + " is not active";
				return;
			}
			if (this.poll_source != 0) {
				GLib.Source.remove(this.poll_source);
				this.poll_source = 0;
			}
			this.poll_token++;
			if (this.has_server(this.host)) {
				this.phase = Phase.BROWSING;
				this.detail = "Looking for a management server…";
				this.browse.start();
				this.browse_source = GLib.Timeout.add(200, this.on_mdns_poll);
				return;
			}
			this.detail = "Management server found at " + this.host + ". Enter the six-digit PIN.";
			this.phase = Phase.AWAITING_PIN;
		}

		/**
		 * Deregister could not complete.
		 */
		public signal void remove_failed(string message);

		/**
		 * {@link Registration.deregister} did not complete (timeout or transport).
		 * UI may still call {@link remove_local}.
		 */
		public signal void remove_server_unreachable(string message);

		/**
		 * The saved server row was removed from {@link client_db}.
		 */
		public signal void remove_row_deleted();

		/**
		 * Ensure ''registration.pem'' and a CSR in ''registration.cer'' exist.
		 *
		 * Startup calls this before enroll. A good pair is left in place.
		 * Reset does not delete the pair. The first create runs
		 * {@link OLLMrpc.Transport.Cert.ensure}, copies ''registration.csr''
		 * over ''registration.cer'', and deletes the csr file. When ensure
		 * was interrupted, a leftover ''registration.csr'' is copied over
		 * ''registration.cer'' on the next call. When ''registration.cer''
		 * is not a request and no csr file remains, the broken pair is
		 * removed and created again.
		 *
		 */
		public void certificate()
		{
			var dir = this.registration_dir();
			if (GLib.DirUtils.create_with_parents(dir, 0700) != 0) {
				GLib.warning("Could not create the data directory");
				return;
			}
			var reg_key = GLib.Path.build_filename(dir, "registration.pem");
			var reg_cer = GLib.Path.build_filename(dir, "registration.cer");
			var reg_csr = GLib.Path.build_filename(dir, "registration.csr");
			if (GLib.FileUtils.test(reg_csr, GLib.FileTest.EXISTS)) {
				var request_text = "";
				try {
					GLib.FileUtils.get_contents(reg_csr, out request_text);
					GLib.FileUtils.set_contents(reg_cer, request_text);
					GLib.FileUtils.remove(reg_csr);
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
			}
			if (GLib.FileUtils.test(reg_cer, GLib.FileTest.EXISTS)) {
				var cer_text = "";
				try {
					GLib.FileUtils.get_contents(reg_cer, out cer_text);
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
				if (cer_text.index_of("CERTIFICATE REQUEST") >= 0) {
					return;
				}
			}
			GLib.FileUtils.remove(reg_cer);
			GLib.FileUtils.remove(reg_key);
			GLib.FileUtils.remove(reg_csr);
			if (GLib.FileUtils.test(reg_key, GLib.FileTest.EXISTS) ||
				GLib.FileUtils.test(reg_cer, GLib.FileTest.EXISTS)) {
				return;
			}
			var made = new OLLMrpc.Transport.Cert() {
				dir = dir,
				cert_pem = "registration.cer",
				key_pem = "registration.pem",
				cn = "argus-agent",
			};
			made.ensure();
			var created_request = "";
			try {
				GLib.FileUtils.get_contents(reg_csr, out created_request);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return;
			}
			try {
				GLib.FileUtils.set_contents(reg_cer, created_request);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return;
			}
			GLib.FileUtils.remove(reg_csr);
		}

		/**
		 * Ping the open registration connection once.
		 *
		 * The reply is ''ok''. {@link OLLMrpc.Transport.TlsClient.call}
		 * emits a notification that arrives during that read.
		 * {@link OLLMrpc.Transport.TlsClient.watch} then reads
		 * one that arrives before the next ping. This thread
		 * runs the main context for 5s so that read stays on
		 * the thread that owns the connection. A missed call
		 * returns an error code.
		 *
		 * @return zero to keep waiting, otherwise an
		 *   {@link OLLMrpc.RpcErrorCode} value
		 */
		private int await_verdict()
		{
			var connection = this.connection;
			if (connection == null || !connection.connected) {
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			try {
				var ping = connection.call(new OLLMrpc.Request() {
					method = "Offering.ping"
				});
				if (this.verdict != 0) {
					return 0;
				}
				if (ping.error != null) {
					GLib.warning("%s", ping.error.message);
					return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
				}
			} catch (GLib.Error e) {
				if (this.verdict != 0) {
					return 0;
				}
				if (e.code == GLib.IOError.TIMED_OUT) {
					return 0;
				}
				GLib.warning("%s", e.message);
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			if (this.verdict != 0) {
				return 0;
			}
			connection.watch();
			var until = GLib.get_monotonic_time() + 5 * 1000 * 1000; // 5s
			while (this.verdict == 0 && GLib.get_monotonic_time() < until) {
				// This thread owns the connection. watch() reads Offering.accept or Offering.reject.
				GLib.MainContext.@default().iteration(true);
			}
			return 0;
		}

		/**
		 * Register this machine while the Argus RM window is open.
		 *
		 * Sends ''pin'', the certificate request, ''requester'',
		 * the OS family, the batch flag, and the controller identity fields.
		 * Windows sends ''windows''. Android sends ''android''. Linux asks
		 * {@link GLib.Environment.get_os_info} for ''ID'' and
		 * ''ID_LIKE''. That reads ''/etc/os-release''. Debian and
		 * Ubuntu send ''debian''.
		 * Fedora, RHEL, CentOS, and SUSE send ''rpm''. When that
		 * file does not decide, ''dpkg'' on ''PATH'' sends
		 * ''debian'' and ''rpm'' on ''PATH'' sends ''rpm''.
		 * Stores the signed certificate, the CA, the download
		 * path, and the app socket. The download address is the
		 * host this call connected to and {@link Argus.DOWNLOAD_PORT}.
		 * A stored certificate is replaced. A ''pending'' reply
		 * stores those files and sets {@link pending}.
		 * Each pass calls {@link await_verdict}.
		 *
		 * @param host Argus Remote Manager address
		 * @param port Argus Remote Manager port
		 * @param pin number from the registration window
		 * @param requester device string stored with the machine
		 * @return zero when the files are stored, otherwise an
		 *   {@link OLLMrpc.RpcErrorCode} value
		 */
		public int try_connection(string host, uint16 port, string pin, string requester = "")
		{
			this.server_row = null;
			this.pending = false;
			var device = requester;
			if (device == "") {
				device = this.host_name;
			}
			if (device == "") {
				device = GLib.Environment.get_host_name();
			}
			OLLMrpc.rpc_register();
			this.certificate();
			var dir = this.registration_dir();
			var csr = "";
			try {
				GLib.FileUtils.get_contents(GLib.Path.build_filename(dir, "registration.cer"), out csr);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			var family = "linux";
#if G_OS_WIN32
			family = "windows";
#elif ANDROID
			family = "android";
#else
			var os_id = "";
			var id_value = GLib.Environment.get_os_info(GLib.OsInfoKey.ID);
			if (id_value != null) {
				os_id = id_value;
			}
			var os_like = "";
			var like_value = GLib.Environment.get_os_info("ID_LIKE");
			if (like_value != null) {
				os_like = like_value;
			}
			var os_text = os_id + " " + os_like;
			if (os_text.contains("debian") || os_text.contains("ubuntu")) {
				family = "debian";
			}
			if (family == "linux" &&
				(os_text.contains("fedora") || os_text.contains("rhel") ||
				os_text.contains("centos") || os_text.contains("suse") ||
				os_text.contains("sles"))) {
				family = "rpm";
			}
			var dpkg = GLib.Environment.find_program_in_path("dpkg");
			if (family == "linux" && dpkg != null) {
				family = "debian";
			}
			var rpm = GLib.Environment.find_program_in_path("rpm");
			if (family == "linux" && rpm != null) {
				family = "rpm";
			}
#endif
			if (family == "linux") {
				GLib.warning("os-release did not name debian or rpm");
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			this.pin = pin;
			this.csr = csr;
			this.device = device;
			this.family = family;
			this.verdict = 0;
			this.connection = new OLLMrpc.Transport.TlsClient(host, port) {
				accept_any = true,
				timeout = 1
			};
			this.connection.notification.connect((notif) => {
				if (notif.method == "Offering.accept") {
					this.verdict = 1;
				}
				if (notif.method == "Offering.reject") {
					this.verdict = -1;
				}
			});
			OLLMrpc.Response response;
			try {
				response = this.connection.call(new OLLMrpc.Request() {
					method = "Offering.enroll",
					args = OLLMrpc.args("ssssbbss", this.pin, this.csr, this.device,
						this.family, this.is_controller, this.batch, this.username, this.hostname)
				});
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				this.detail = e.message;
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			if (response.error != null) {
				GLib.warning("%s", response.error.message);
				this.detail = response.error.message;
				return response.error.code;
			}
			if (response.retval.type() == GLib.Type.INVALID) {
				GLib.warning("enroll reply %s retval invalid from %s",
					response.msg, host);
				this.detail = "Invalid registration reply from " + host;
				return (int) OLLMrpc.RpcErrorCode.INVALID_REQUEST;
			}
			var row = response.retval.get_object() as Argus.Shared.SQT.Server;
			if (row == null || row.pem_client_certificate == "") {
				GLib.warning("enroll reply %s %s from %s",
					response.msg, response.retval.type().name(), host);
				this.detail = "Invalid registration reply from " + host;
				return (int) OLLMrpc.RpcErrorCode.INVALID_REQUEST;
			}
			var key_pem = "";
			try {
				GLib.FileUtils.get_contents(GLib.Path.build_filename(dir, "registration.pem"), out key_pem);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				this.detail = e.message;
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			var announced = row.name;
			row.name = device;
			if (announced != "" &&
				new GLib.InetAddress.from_string(announced) == null) {
				row.hostname = announced;
			}
			row.pem_private_key = key_pem.strip();
			row.pem_client_certificate = row.pem_client_certificate.strip();
			row.pem_ca_certificate = row.pem_ca_certificate.strip();
			if (row.download == "") {
				row.download = host + ":" + Argus.DOWNLOAD_PORT.to_string();
			}
			this.server_row = row;
			if (response.msg != "pending") {
				return 0;
			}
			this.pending = true;
			this.phase = Phase.ENROLLING;
			this.status = Status.BULK_PENDING;
			var reg_host = host;
			var reg_port = port;
			while (this.verdict == 0) {
				var code = this.await_verdict();
				if (code == 0) {
					continue;
				}
				var again_host = reg_host;
				var again_port = reg_port;
				if (this.connection != null) {
					again_host = this.connection.host;
					again_port = this.connection.port;
				}
				GLib.TlsCertificate? tls_cert = null;
				try {
					tls_cert = this.server_row.tls_certificate();
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					continue;
				}
				this.connection = new OLLMrpc.Transport.TlsClient(again_host, again_port) {
					accept_any = true,
					timeout = 1,
					tls_certificate = tls_cert
				};
				this.connection.notification.connect((notif) => {
					if (notif.method == "Offering.accept") {
						this.verdict = 1;
					}
					if (notif.method == "Offering.reject") {
						this.verdict = -1;
					}
				});
				if (this.verdict != 0) {
					continue;
				}
				try {
					response = this.connection.call(new OLLMrpc.Request() {
						method = "Offering.enroll",
						args = OLLMrpc.args("ssssbbss", this.pin, this.csr, this.device,
							this.family, this.is_controller, this.batch, this.username, this.hostname)
					});
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					continue;
				}
				if (response.error != null) {
					GLib.warning("%s", response.error.message);
					continue;
				}
				if (response.msg != "pending" && this.verdict == 0) {
					this.verdict = 1;
				}
			}
			if (this.verdict < 0) {
				this.detail = "The server rejected this machine. Ask the server to restart registration if it should be let in.";
				this.phase = Phase.FAILED;
				this.status = Status.REJECTED;
				this.pending = false;
				return (int) OLLMrpc.RpcErrorCode.INVALID_REQUEST;
			}
			this.pending = false;
			this.phase = Phase.SUCCEEDED;
			this.status = Status.REGISTERED;
			return 0;
		}

		/**
		 * Register this machine without a typed number.
		 *
		 * Sends pin ''0000'' with the batch flag. A closed
		 * registration port is tried again every ten seconds for
		 * about three minutes. A pending reply stays on that
		 * connection until accept or reject.
		 *
		 * @param host Argus Remote Manager address
		 * @param port registration port
		 * @param requester device string stored with the machine
		 * @return zero when the certificate is accepted, otherwise
		 *   an {@link OLLMrpc.RpcErrorCode} value
		 */
		public int try_batch(string host, uint16 port, string requester = "")
		{
			this.batch = true;
			var device = requester;
			if (device == "") {
				device = this.host_name;
			}
			if (device == "") {
				device = GLib.Environment.get_host_name();
			}
			var started = GLib.get_monotonic_time();
			while (true) {
				var code = this.try_connection(host, port, "0000", device);
				if (code == 0) {
					break;
				}
				if (this.detail == "Registration failed") {
					GLib.stderr.printf("Registration failed: %d\n", code);
					return code;
				}
				if (code != (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR) {
					GLib.stderr.printf("Registration failed: %d\n", code);
					return code;
				}
				if (GLib.get_monotonic_time() - started >= 3 * 60 * 1000 * 1000) {
					GLib.stderr.printf("Registration failed: %d\n", code);
					return code;
				}
				if (this.detail == "" || this.detail.has_prefix("Could not connect")) {
					GLib.stdout.printf("Registration is not open.\n");
				} else {
					GLib.stderr.printf("%s\n", this.detail);
					return code;
				}
				GLib.stdout.flush();
				GLib.Thread.usleep(10 * 1000 * 1000);
			}
			return 0;
		}

		/**
		 * Copy {@link server_row} into a platform {@link Argus.Shared.SQT.Server}
		 * subclass and {@link Argus.Shared.SQT.Server.save} to the client database.
		 *
		 * The caller constructs ''row'' (for example
		 * {@link Argus.Agent.SQT.Server} with {@link Argus.Agent.SQT.Server.data_dir}
		 * set). Column fields and PEM strings come from {@link server_row}.
		 * When ''row.name'' is still empty, ''default_name'' is used if the
		 * reply name is empty.
		 *
		 * Controllers usually persist through
		 * {@link Argus.Controller.Dialog.Bootstrap.finish_registration} (CA policy on
		 * Linux). Agents may call {@link save} directly.
		 *
		 * @param row agent or controller {@link Argus.Shared.SQT.Server} subclass
		 * @return false when there is no row, certificates are incomplete, or save failed
		 */
		public bool save(Argus.Shared.SQT.Server row) {
			var src = this.server_row;
			var db = this.client_db;
			if (db == null || row == null || src == null || !src.has_certificate) {
				return false;
			}
			if (row.name == "") {
				if (src.name != "") {
					row.name = src.name;
				} else if (this.host_name != "") {
					row.name = this.host_name;
				} else {
					row.name = GLib.Environment.get_host_name();
				}
			}
			if (src.hostname != "") {
				row.hostname = src.hostname;
			}
			row.port = src.port;
			row.addresses = src.addresses;
			row.download = src.download;
			row.download_path = src.download_path;
			row.pem_private_key = src.pem_private_key;
			row.pem_client_certificate = src.pem_client_certificate;
			row.pem_ca_certificate = src.pem_ca_certificate;
			try {
				row.save(db);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return false;
			}
			db.backup_real();
			return true;
		}

		/**
		 * Ask the management server to drop this certificate, then remove the
		 * local {@link Argus.Shared.SQT.Server} row.
		 *
		 * Uses the TLS {@link OLLMrpc.Client.TlsSession} already open for this
		 * registration. Emits {@link remove_server_unreachable}, {@link remove_failed},
		 * or {@link remove_row_deleted}. {@link client_db} must be set.
		 */
		public void remove(Argus.Shared.SQT.Server row, OLLMrpc.Client.SocketSession rpc)
		{
			if (this.client_db == null) {
				this.remove_failed("The client database is not set.");
				return;
			}
			if (row.pem_client_certificate == "") {
				this.remove_failed("The saved server has no certificate.");
				return;
			}
			GLib.TlsCertificate cert;
			try {
				cert = new GLib.TlsCertificate.from_pem(
					row.pem_client_certificate, row.pem_client_certificate.length);
			} catch (GLib.Error e) {
				this.remove_failed(e.message);
				return;
			}
			var fingerprint = GLib.Checksum.compute_for_data(
				GLib.ChecksumType.SHA256, cert.certificate.data);
			if (!rpc.connected) {
				this.remove_server_unreachable("The server did not answer.");
				return;
			}
			var settled = false;
			uint wait = 0;
			wait = GLib.Timeout.add_seconds(5, () => {
				if (settled) {
					return false;
				}
				settled = true;
				wait = 0;
				this.remove_server_unreachable("The server did not answer.");
				return false;
			});
			rpc.call.begin(new OLLMrpc.Request() {
				method = "Registration.deregister",
				args = OLLMrpc.args("s", fingerprint)
			}, (call_obj, call_res) => {
				if (settled) {
					return;
				}
				settled = true;
				if (wait != 0) {
					GLib.Source.remove(wait);
					wait = 0;
				}
				var response = new OLLMrpc.Response();
				try {
					response = rpc.call.end(call_res);
				} catch (GLib.Error e) {
					this.remove_server_unreachable(e.message);
					return;
				}
				if (response.error != null) {
					this.remove_failed(response.error.message);
					return;
				}
				rpc.disconnect();
				this.remove_local(row);
			});
		}

		/**
		 * Remove the local row only (after {@link remove_server_unreachable}).
		 */
		public void remove_local(Argus.Shared.SQT.Server row)
		{
			var db = this.client_db;
			if (db == null) {
				this.remove_failed("The client database is not set.");
				return;
			}
			try {
				row.remove(db);
			} catch (GLib.Error e) {
				this.remove_failed(e.message);
				return;
			}
			db.backup_real();
			this.remove_row_deleted();
		}
	}
}
