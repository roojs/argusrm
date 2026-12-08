/**
 * Registration connection with the read errors printed.
 */
public class Session : OLLMrpc.Transport.Connection
{
	/**
	 * @param stream the accepted TCP connection
	 */
	public Session(GLib.SocketConnection stream)
	{
		GLib.Object(stream: stream);
	}

	/**
	 * Print the condition, then read the same way as the server.
	 *
	 * @param source the socket channel
	 * @param condition the poll result
	 * @return true while the connection stays open
	 */
	protected override bool on_input_ready(
		GLib.IOChannel source,
		GLib.IOCondition condition
	) {
		var now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d input %u\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000, condition);
		stdout.flush();
		return base.on_input_ready(source, condition);
	}
}

/**
 * Same registration connection as the server.
 *
 * Ping replies ''ok'' and does not carry the verdict.
 * Accept is a later call. It writes ''Offering.accept'' on
 * the waiting connection when that connection is still running.
 */
public class Offering : GLib.Object
{
	public OLLMrpc.Transport.Connection? live { get; set; default = null; }
	public string program { get; set; default = ""; }
	private bool armed = false;

	/**
	 * Keep the registration connection that is waiting.
	 *
	 * The reply is ''ok''. Accept and reject are notifications
	 * on that connection. This reply does not carry them.
	 *
	 * @param request the ping call
	 */
	public void ping(OLLMrpc.Request request)
	{
		var now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d got Offering.ping\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000);
		stdout.flush();
		request.reply(new OLLMrpc.Response() {
			msg = "ok"
		});
		now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d sent ok\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000);
		stdout.flush();
		if (this.armed) {
			return;
		}
		this.armed = true;
		var program = this.program;
		new GLib.Thread<bool>("controller", () => {
			// 4.7s, the desktop accept landed in the last part of the 5s watch.
			GLib.Thread.usleep((ulong) 4700 * 1000);
			var stamp = new GLib.DateTime.now_local();
			stdout.printf("%s.%03d controller Offering.accept\n",
				stamp.format("%H:%M:%S"), stamp.get_microsecond() / 1000);
			stdout.flush();
			string[] argv = { program, "accept" };
			try {
				GLib.Process.spawn_async(
					null, argv, null, GLib.SpawnFlags.SEARCH_PATH,
					null, null);
			} catch (GLib.Error e) {
				stamp = new GLib.DateTime.now_local();
				stdout.printf("%s.%03d controller %s\n",
					stamp.format("%H:%M:%S"), stamp.get_microsecond() / 1000, e.message);
				stdout.flush();
			}
			return true;
		});
	}

	/**
	 * Queue the machine and leave the connection open.
	 *
	 * @param request the enroll call
	 * @param pin the number the agent sent
	 * @param csr the certificate request text
	 * @param requester the device name
	 * @param family the OS family
	 * @param is_controller true for a controller enroll
	 * @param batch true for bulk registration
	 * @param username the account name
	 * @param hostname the machine name
	 */
	public void enroll(
		OLLMrpc.Request request,
		string pin,
		string csr,
		string requester,
		string family,
		bool is_controller,
		bool batch,
		string username,
		string hostname
	) {
		var now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d got Offering.enroll\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000);
		stdout.flush();
		this.live = request.connection;
		var certificate = string.nfill(8000, 'A');
		var retval = GLib.Value(typeof(string));
		retval.set_string(certificate);
		request.reply(new OLLMrpc.Response() {
			msg = "pending",
			retval = retval
		});
		now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d sent pending\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000);
		stdout.flush();
	}

	/**
	 * Write ''Offering.accept'' on the waiting connection.
	 *
	 * The reply to this call is ''ok''. The verdict is the
	 * notification, not this reply.
	 *
	 * @param request the controller call
	 * @param ids ticked pending ids
	 */
	public void accept(OLLMrpc.Request request, int[] ids)
	{
		if (ids.length < 1) {
			request.reply(new OLLMrpc.Response() {
				error = new OLLMrpc.Error.INVALID_REQUEST("nothing selected")
			});
			return;
		}
		if (this.live != null && this.live.running) {
			this.live.write(new OLLMrpc.Notification() {
				method = "Offering.accept"
			});
			var now = new GLib.DateTime.now_local();
			stdout.printf("%s.%03d sent Offering.accept\n",
				now.format("%H:%M:%S"), now.get_microsecond() / 1000);
			stdout.flush();
		}
		request.reply(new OLLMrpc.Response() {
			msg = "ok"
		});
	}
}

/**
 * One Offering.accept from a separate process.
 *
 * The listening process owns the registration TLS session.
 * A second handshake in that process resets the socket.
 *
 * @return zero when the call returns ok
 */
public int controller_accept()
{
	// Drop the listening socket and the registration socket inherited from the server.
	for (var fd = 3; fd < 256; fd++) {
		Posix.close(fd);
	}
	OLLMrpc.rpc_register();
	try {
		var controller = new OLLMrpc.Transport.TlsClient("127.0.0.1", 18219) {
			accept_any = true,
			timeout = 5
		};
		int[] ids = { 1 };
		var response = controller.call(new OLLMrpc.Request() {
			method = "Offering.accept",
			args = OLLMrpc.args("ai", ids, ids.length)
		});
		var now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d controller reply %s\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000, response.msg);
		stdout.flush();
	} catch (GLib.Error e) {
		var now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d controller %s\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000, e.message);
		stdout.flush();
		return 1;
	}
	return 0;
}

/**
 * Listen on 18219 and run the registration connection.
 *
 * @param args the program path, and ''accept'' for the controller call
 * @return zero after that connection closes
 */
public int main(string[] args)
{
	if (args.length > 1 && args[1] == "accept") {
		return controller_accept();
	}
	GLib.DirUtils.create_with_parents("/tmp/flow-dummy", 0700);
	string[] openssl = {
		"openssl", "req", "-x509", "-newkey", "rsa:2048",
		"-keyout", "/tmp/flow-dummy/key.pem",
		"-out", "/tmp/flow-dummy/cert.pem",
		"-days", "1", "-nodes", "-subj", "/CN=flow-dummy"
	};
	int status;
	try {
		GLib.Process.spawn_sync(
			null, openssl, null, GLib.SpawnFlags.SEARCH_PATH,
			null, null, null, out status);
	} catch (GLib.Error e) {
		stdout.printf("openssl %s\n", e.message);
		return 1;
	}
	if (status != 0) {
		stdout.printf("openssl status %d\n", status);
		return 1;
	}
	GLib.TlsCertificate cert;
	try {
		cert = new GLib.TlsCertificate.from_files(
			"/tmp/flow-dummy/cert.pem", "/tmp/flow-dummy/key.pem");
	} catch (GLib.Error e) {
		stdout.printf("certificate %s\n", e.message);
		return 1;
	}
	OLLMrpc.rpc_register();
	OLLMrpc.Request.add_class(
		"Offering", typeof(Offering),
		"ping", "",
		"enroll", "ssssbbss",
		"accept", "ai");
	var offering = new Offering();
	offering.program = args[0];
	OLLMrpc.Request.register("Offering", offering);
	var service = new GLib.SocketService();
	var where = new GLib.InetSocketAddress(
		new GLib.InetAddress.any(GLib.SocketFamily.IPV4), 18219);
	GLib.SocketAddress? bound;
	try {
		service.add_address(
			where, GLib.SocketType.STREAM, GLib.SocketProtocol.TCP,
			null, out bound);
	} catch (GLib.Error e) {
		stdout.printf("listen %s\n", e.message);
		return 1;
	}
	var loop = new GLib.MainLoop();
	OLLMrpc.Transport.Connection? rpc = null;
	var sessions = new Gee.ArrayList<Session>();
	service.incoming.connect((conn) => {
		conn.socket.timeout = 0;
		GLib.TlsServerConnection tls;
		try {
			tls = GLib.TlsServerConnection.@new(conn, cert);
		} catch (GLib.Error e) {
			stdout.printf("tls %s\n", e.message);
			return true;
		}
		tls.authentication_mode = GLib.TlsAuthenticationMode.NONE;
		tls.accept_certificate.connect((peer, errors) => {
			return true;
		});
		tls.handshake_async.begin(GLib.Priority.DEFAULT, null, (obj, res) => {
			try {
				tls.handshake_async.end(res);
			} catch (GLib.Error e) {
				var now = new GLib.DateTime.now_local();
				stdout.printf("%s.%03d handshake %s\n",
					now.format("%H:%M:%S"), now.get_microsecond() / 1000, e.message);
				stdout.flush();
				return;
			}
			var now = new GLib.DateTime.now_local();
			stdout.printf("%s.%03d peer connected\n",
				now.format("%H:%M:%S"), now.get_microsecond() / 1000);
			stdout.flush();
			var next = new Session(conn) {
				io = tls
			};
			next.start();
			sessions.add(next);
			if (rpc == null) {
				rpc = next;
			}
		});
		return true;
	});
	GLib.Timeout.add(200, () => {
		if (rpc != null && !rpc.running) {
			loop.quit();
			return false;
		}
		return true;
	});
	service.start();
	var now = new GLib.DateTime.now_local();
	stdout.printf("%s.%03d listening 0.0.0.0:18219\n",
		now.format("%H:%M:%S"), now.get_microsecond() / 1000);
	stdout.flush();
	loop.run();
	return 0;
}
