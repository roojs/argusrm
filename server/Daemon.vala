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
	 * Local handshake for the controller.
	 *
	 * ''RPC-Daemon.hello'' is the first call on the Unix socket
	 * and on the app socket, the same hello ''ollmfilesd'' answers.
	 * The client sends its full version. {@link OLLMrpc.Daemon.compare}
	 * at depth 2 decides. 0.1.60 and 0.1.59 are the same API. A newer
	 * client on those two numbers is refused. An older client is warned.
	 * The reply carries this server's full version.
	 *
	 * == Example ==
	 *
	 * {{{
	 * OLLMrpc.Request.register("RPC-Daemon", new Argus.Server.Daemon());
	 * }}}
	 */
	public class Daemon : OLLMrpc.Daemon
	{
		/**
		 * Register ''RPC-Daemon.hello''.
		 */
		public static new void rpc_register()
		{
			OLLMrpc.Daemon.rpc_register();
			OLLMrpc.Bin.register_alias("Daemon", typeof(Daemon));
			OLLMrpc.Request.add_class(
				"RPC-Daemon", typeof(Daemon),
				"hello", "iss",
				"resume", "isss"
			);
		}

		/**
		 * Answer the first call from a controller or an agent.
		 *
		 * The client version is compared with {@link Argus.VERSION}
		 * by {@link OLLMrpc.Daemon.compare} at depth 2. The last
		 * number can differ. A missing version is an older client.
		 * A newer client on those two numbers is refused. An older
		 * client is warned and still accepted. An accepted hello
		 * on the app socket stores that version on the agent row.
		 *
		 * @param request inbound RPC
		 * @param protocol client protocol number
		 * @param client client name
		 * @param version client {@link Argus.VERSION}, or null from an older client
		 */
		public void hello(OLLMrpc.Request request, int protocol, string client, string? version = null)
		{
			var theirs = (version == null || version == "") ? "0.0.0" : version;
			GLib.debug("hello %s %d %s", client, protocol, theirs);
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
				GLib.warning("%s", notice);
			}
			var ssl = request.connection as Argus.Server.Net.SslConnection;
			if (ssl != null && ssl.user.id > 0 && version != null && version != "" &&
				ssl.user.version != version) {
				ssl.user.version = version;
				Argus.Shared.Agent.query(ssl.app.db).updateById(ssl.user);
				ssl.app.broadcast(new OLLMrpc.Notification() {
					method = "event.agent",
					action = "version"
				});
			}
			var retval = OLLMrpc.val("o", mine);
			// 0.1.148 is the first hello that returns an object.
			// compare at depth 3 includes the patch, so an older
			// client still reads a version string. Agents do too:
			// they call get_string, even on a newer build.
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

		/**
		 * Alternative to hello when the client set allow_resume.
		 *
		 * An empty session_uuid allocates a new UUID. A UUID this
		 * server still holds reuses that name table after this reply.
		 *
		 * @param request the inbound call
		 * @param protocol client protocol number
		 * @param client client name
		 * @param version client version
		 * @param session_uuid UUID from the previous resume, or empty
		 */
		public void resume(
			OLLMrpc.Request request,
			int protocol,
			string client,
			string version,
			string session_uuid
		) {
			var theirs = version == "" ? "0.0.0" : version;
			GLib.debug("resume %s %d %s", client, protocol, theirs);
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
				GLib.warning("%s", notice);
			}
			var ssl = request.connection as Argus.Server.Net.SslConnection;
			if (ssl != null && ssl.user.id > 0 && version != "" &&
				ssl.user.version != version) {
				ssl.user.version = version;
				Argus.Shared.Agent.query(ssl.app.db).updateById(ssl.user);
				ssl.app.broadcast(new OLLMrpc.Notification() {
					method = "event.agent",
					action = "version"
				});
			}
			var parked = (OLLMrpc.Bin.Stream) null;
			var bins = OLLMrpc.Transport.Connection.resume_bins;
			if (request.connection.allow_resume && session_uuid != ""
				&& bins != null && bins.has_key(session_uuid)) {
				var seen = OLLMrpc.Transport.Connection.resume_seen.get(session_uuid);
				var now = (int) (GLib.get_monotonic_time() / 1000000);
				if (now - seen <= 1800) {
					parked = bins.get(session_uuid);
				}
				bins.unset(session_uuid);
				OLLMrpc.Transport.Connection.resume_seen.unset(session_uuid);
			}
			var uuid = GLib.Uuid.string_random();
			if (parked != null) {
				uuid = session_uuid;
			}
			if (request.connection.allow_resume) {
				request.connection.session_uuid = uuid;
			}
			mine.session_uuid = uuid;
			request.reply(new OLLMrpc.Response() {
				msg = notice,
				retval = OLLMrpc.val("o", mine)
			});
			if (parked == null) {
				return;
			}
			parked.in_stream = request.connection.bin.in_stream;
			parked.out_stream = request.connection.bin.out_stream;
			parked.connection = request.connection;
			parked.live_handles = request.connection.live_handles;
			request.connection.bin = parked;
		}
	}
}
