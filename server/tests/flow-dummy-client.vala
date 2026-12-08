/**
 * Same wait as the Windows agent.
 *
 * {@link GLib.MainLoop} is the service thread.
 * {@link Agent.browse_poll} is the 500ms timeout.
 * That callback blocks in {@link Agent.try_connection},
 * and {@link Agent.await_verdict} runs
 * {@link GLib.MainContext.iteration} on that same thread.
 */
public class Agent : GLib.Object
{
	public OLLMrpc.Transport.TlsClient? connection { get; set; default = null; }
	public int verdict { get; set; default = 0; }
	public string host { get; set; default = "192.168.88.132"; }
	public string pin { get; set; default = "0000"; }
	public string csr { get; set; default = "csr"; }
	public string device { get; set; default = "desktop"; }
	public string family { get; set; default = "windows"; }
	public bool is_controller { get; set; default = false; }
	public bool batch { get; set; default = true; }
	public string username { get; set; default = ""; }
	public string hostname { get; set; default = "DESKTOP"; }
	public int status { get; set; default = 0; }
	public int phase { get; set; default = 0; }
	public int passes { get; set; default = 0; }
	public GLib.MainLoop loop { get; set; }

	/**
	 * Ping, then read the notification for 5s.
	 *
	 * The reply is ''ok''. {@link OLLMrpc.Transport.TlsClient.call}
	 * emits a notification that arrives during that read.
	 * {@link OLLMrpc.Transport.TlsClient.watch} then reads
	 * one that arrives before the next ping. This thread
	 * runs the main context for 5s so that read stays on
	 * the thread that owns the connection.
	 *
	 * @return zero to keep waiting, otherwise an
	 *   {@link OLLMrpc.RpcErrorCode} value
	 */
	private int await_verdict()
	{
		var connection = this.connection;
		if (connection == null) {
			return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
		}
		this.passes++;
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
			var now = new GLib.DateTime.now_local();
			stdout.printf("%s.%03d ping reply %s\n",
				now.format("%H:%M:%S"), now.get_microsecond() / 1000, ping.msg);
			stdout.flush();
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
		var now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d sleep 5s\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000);
		stdout.flush();
		// 5s, the installed agent blocks this thread instead of reading.
		GLib.Thread.usleep(5 * 1000 * 1000);
		now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d slept\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000);
		stdout.flush();
		return 0;
	}

	/**
	 * Enroll, then stay on that connection until the verdict.
	 *
	 * @return zero when accepted, otherwise an
	 *   {@link OLLMrpc.RpcErrorCode} value
	 */
	public int try_connection()
	{
		this.verdict = 0;
		this.connection = new OLLMrpc.Transport.TlsClient(this.host, 18219) {
			accept_any = true,
			timeout = 1
		};
		this.connection.notification.connect((notif) => {
			var now = new GLib.DateTime.now_local();
			stdout.printf("%s.%03d notification %s\n",
				now.format("%H:%M:%S"), now.get_microsecond() / 1000, notif.method);
			stdout.flush();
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
			return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
		}
		if (response.error != null) {
			GLib.warning("%s", response.error.message);
			return response.error.code;
		}
		var now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d enroll reply %s\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000, response.msg);
		stdout.flush();
		if (response.msg != "pending") {
			return 0;
		}
		this.status = 1;
		this.phase = 1;
		while (this.verdict == 0) {
			var code = this.await_verdict();
			if (code == 0) {
				continue;
			}
			var again_host = this.connection.host;
			var again_port = this.connection.port;
			this.connection = new OLLMrpc.Transport.TlsClient(again_host, again_port) {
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
			try {
				response = this.connection.call(new OLLMrpc.Request() {
					method = "Offering.enroll",
					args = OLLMrpc.args("ssssbbss", this.pin, this.csr, this.device,
						this.family, this.is_controller, this.batch, this.username, this.hostname)
				});
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return (int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
			}
			if (response.error != null) {
				return response.error.code;
			}
			if (response.msg != "pending" && this.verdict == 0) {
				this.verdict = 1;
			}
		}
		if (this.verdict < 0) {
			return (int) OLLMrpc.RpcErrorCode.INVALID_REQUEST;
		}
		return 0;
	}

	/**
	 * One browse tick. The enroll blocks this timeout.
	 *
	 * @return true so the timeout repeats after the enroll returns
	 */
	public bool browse_poll()
	{
		switch (this.phase) {
		case 0:
			break;
		default:
			return true;
		}
		this.batch = true;
		GLib.Timeout.add(0, () => {
			if (this.status == 1) {
				var now = new GLib.DateTime.now_local();
				stdout.printf("%s.%03d state_changed\n",
					now.format("%H:%M:%S"), now.get_microsecond() / 1000);
				stdout.flush();
			}
			return false;
		});
		var code = this.try_connection();
		var now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d try_connection %d\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000, code);
		stdout.flush();
		this.phase = 2;
		this.loop.quit();
		return true;
	}
}

/**
 * Run the service main loop and the browse timeout.
 *
 * @param args optional host, otherwise 192.168.88.132
 * @return zero when the verdict is accept
 */
public int main(string[] args)
{
	var context = GLib.MainContext.@default();
	context.push_thread_default();
	OLLMrpc.rpc_register();
	var tray = new OLLMrpc.Transport.TcpListen("127.0.0.1", 18220);
	if (!tray.start()) {
		stdout.printf("tray listen failed\n");
		return 1;
	}
	new GLib.Thread<bool>("tray", () => {
		try {
			var client = new GLib.SocketClient();
			var held = client.connect_to_host("127.0.0.1", 18220);
			while (true) {
				GLib.Thread.usleep((ulong) 1000 * 1000);
				held.get_input_stream();
			}
		} catch (GLib.Error e) {
			stdout.printf("tray %s\n", e.message);
			stdout.flush();
		}
		return true;
	});
	GLib.Timeout.add_seconds(1, () => {
		var now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d tick\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000);
		stdout.flush();
		return true;
	});
	var agent = new Agent();
	if (args.length > 1) {
		agent.host = args[1];
	}
	var loop = new GLib.MainLoop();
	agent.loop = loop;
	GLib.Timeout.add(500, agent.browse_poll);
	GLib.Timeout.add_seconds(20, () => {
		var now = new GLib.DateTime.now_local();
		stdout.printf("%s.%03d still waiting verdict %d\n",
			now.format("%H:%M:%S"), now.get_microsecond() / 1000, agent.verdict);
		stdout.flush();
		loop.quit();
		return false;
	});
	loop.run();
	if (agent.verdict == 1) {
		return 0;
	}
	return 3;
}
