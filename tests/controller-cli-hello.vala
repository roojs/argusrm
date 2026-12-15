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
 * controller. The client uses the same call as
 * ''argusrm-controller-cli'': ''live_handles'' and client name
 * ''argus-controller''. No root and no running server.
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
		yield connect_as(sock, "argus-agent", Argus.VERSION);
		GLib.print("ok agent hello\n");
		yield connect_as(sock, "argus-controller", "0.1.147");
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
