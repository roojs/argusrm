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

/**
 * Command-line controller hello on a private Unix socket.
 *
 * The peer answers ''RPC-Daemon.hello'' the way
 * {@link Argus.Server.Daemon.hello} does: an object for a controller
 * at 0.1.148 or newer, a version string for an agent or an older
 * controller. The current controller uses the same call as
 * ''argusrm-controller-cli'': ''live_handles'' and client name
 * ''argus-controller''. After that connect, ''rpc.hello.version''
 * is the server version. An agent or an older controller still
 * reads the string reply with a raw hello, the same way the
 * agent does. No root and no running server.
 *
 * Run: ''meson test -C build controller-cli-hello --print-errorlogs''
 */
public class ControllerCliHello : GLib.Object
{
	public static void rpc_register()
	{
		OLLMrpc.rpc_register();
		OLLMrpc.Daemon.rpc_register();
		OLLMrpc.Request.add_class(
			"RPC-Daemon", typeof(ControllerCliHello),
			"hello", "iss"
		);
	}

	/**
	 * Same reply shape as {@link Argus.Server.Daemon.hello}.
	 */
	public void hello(OLLMrpc.Request request, int protocol, string client, string? version = null)
	{
		var theirs = (version == null || version == "") ? "0.0.0" : version;
		var mine = new OLLMrpc.Daemon() {
			version = Argus.VERSION
		};
		var notice = "ok";
		var order = mine.compare(theirs, 2);
		if (order < 0) {
			request.reply(new OLLMrpc.Response() {
				error = new OLLMrpc.Error.INVALID_PARAMS(
					"The server is " + mine.version + ". This client is " + theirs + ".")
			});
			return;
		}
		if (order > 0) {
			notice = "This client is " + theirs + ". The server is " + mine.version + ".";
		}
		var retval = OLLMrpc.val("o", mine);
		var first_object = new OLLMrpc.Daemon() {
			version = "0.1.148"
		};
		if (client == "argus-agent" || first_object.compare(theirs, 3) > 0) {
			retval = OLLMrpc.val("s", mine.version);
		}
		request.reply(new OLLMrpc.Response() {
			msg = notice,
			retval = retval
		});
	}
}

async bool connect_as(string socket_path, string client_name, string version) throws GLib.Error
{
	var rpc = new OLLMrpc.Client.SocketSession("", "", socket_path) {
		live_handles = true
	};
	var opened = yield rpc.connect(new OLLMrpc.Request() {
		method = "RPC-Daemon.hello",
		args = OLLMrpc.args("iss", 1, client_name, version)
	});
	if (!opened) {
		var reason = rpc.connect_error != "" ? rpc.connect_error : "hello did not open";
		rpc.disconnect();
		throw new GLib.IOError.FAILED(client_name + " " + version + ": " + reason);
	}
	if (rpc.hello.version != Argus.VERSION) {
		rpc.disconnect();
		throw new GLib.IOError.FAILED(client_name + " hello version " + rpc.hello.version);
	}
	rpc.disconnect();
	return true;
}

async int run()
{
	var dir = "";
	try {
		dir = GLib.DirUtils.make_tmp("argus-cli-hello-XXXXXX");
	} catch (GLib.Error e) {
		GLib.printerr("fail temp dir: %s\n", e.message);
		return 1;
	}
	var sock = GLib.Path.build_filename(dir, "argus.sock");
	ControllerCliHello.rpc_register();
	OLLMrpc.Request.register("RPC-Daemon", new ControllerCliHello());
	var listen = new OLLMrpc.Transport.SocketListen(sock) {
		live_handles = true
	};
	if (!listen.start()) {
		GLib.printerr("fail socket did not bind at %s\n", sock);
		return 1;
	}
	var code = 0;
	try {
		yield connect_as(sock, "argus-controller", Argus.VERSION);
		GLib.print("ok controller hello\n");
		var agent_error = "";
		var agent_done = false;
		new GLib.Thread<int>("agent-hello", () => {
			try {
				var agent_client = new GLib.SocketClient();
				var agent_conn = agent_client.connect(new GLib.UnixSocketAddress(sock));
				var agent_bin = new OLLMrpc.Bin.Stream(
					new GLib.DataInputStream(agent_conn.get_input_stream()),
					new GLib.DataOutputStream(agent_conn.get_output_stream()),
					false);
				var agent_hello = new OLLMrpc.Request() {
					id = 1,
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-agent", Argus.VERSION)
				};
				agent_bin.write(agent_hello);
				agent_bin.out_stream.flush();
				var agent_reply = (OLLMrpc.Response) agent_bin.parse();
				if (agent_reply.error != null) {
					agent_error = "argus-agent " + Argus.VERSION + ": " + agent_reply.error.message;
				}
				if (agent_error == "" && (!agent_reply.retval.holds(typeof(string)) ||
					agent_reply.retval.get_string() != Argus.VERSION)) {
					agent_error = "argus-agent hello was not the server version string";
				}
			} catch (GLib.Error e) {
				agent_error = "argus-agent hello: " + e.message;
			}
			agent_done = true;
			return 0;
		});
		while (!agent_done) {
			GLib.MainContext.default().iteration(true);
		}
		if (agent_error != "") {
			throw new GLib.IOError.FAILED(agent_error);
		}
		GLib.print("ok agent hello\n");
		var older_error = "";
		var older_done = false;
		new GLib.Thread<int>("older-hello", () => {
			try {
				var older_client = new GLib.SocketClient();
				var older_conn = older_client.connect(new GLib.UnixSocketAddress(sock));
				var older_bin = new OLLMrpc.Bin.Stream(
					new GLib.DataInputStream(older_conn.get_input_stream()),
					new GLib.DataOutputStream(older_conn.get_output_stream()),
					false);
				var older_hello = new OLLMrpc.Request() {
					id = 1,
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", "0.1.147")
				};
				older_bin.write(older_hello);
				older_bin.out_stream.flush();
				var older_reply = (OLLMrpc.Response) older_bin.parse();
				if (older_reply.error != null) {
					older_error = "argus-controller 0.1.147: " + older_reply.error.message;
				}
				if (older_error == "" && (!older_reply.retval.holds(typeof(string)) ||
					older_reply.retval.get_string() != Argus.VERSION)) {
					older_error = "older controller hello was not the server version string";
				}
			} catch (GLib.Error e) {
				older_error = "older controller hello: " + e.message;
			}
			older_done = true;
			return 0;
		});
		while (!older_done) {
			GLib.MainContext.default().iteration(true);
		}
		if (older_error != "") {
			throw new GLib.IOError.FAILED(older_error);
		}
		GLib.print("ok older controller hello\n");
	} catch (GLib.Error e) {
		GLib.printerr("fail %s\n", e.message);
		code = 1;
	}
	listen.stop();
	return code;
}

int main(string[] args)
{
	var loop = new GLib.MainLoop();
	var code = 1;
	run.begin((obj, res) => {
		code = run.end(res);
		loop.quit();
	});
	loop.run();
	return code;
}
