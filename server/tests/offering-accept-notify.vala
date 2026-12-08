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
 * Same wait as {@link Argus.Shared.Register.await_verdict}.
 *
 * The registration server runs on its own thread, the way the
 * management server is a different process from the agent.
 * The agent thread enrolls, receives ''pending'', and pings once.
 * The reply is ''ok''. It then calls
 * {@link OLLMrpc.Transport.TlsClient.watch} and iterates for 5s.
 * {@link Argus.Server.Offering.Rpc.accept} is sent only after
 * that watch is armed, so the notification is not delivered
 * inside {@link OLLMrpc.Transport.TlsClient.call}.
 *
 * Run: ''meson test -C build offering-accept-notify --print-errorlogs''
 */
namespace Argus.Server
{
	class OfferingAcceptNotifyTest
	{
		static int failures = 0;
		static int64 accept_at = 0;
		static bool accept_fired = false;

		static void note(bool ok, string message)
		{
			if (ok) {
				GLib.print("ok %s\n", message);
				return;
			}
			failures++;
			GLib.printerr("fail %s\n", message);
		}

		static uint16 ephemeral_port()
		{
			var probe = new GLib.SocketListener();
			GLib.SocketAddress? bound = null;
			try {
				probe.add_address(
					new GLib.InetSocketAddress(
						new GLib.InetAddress.loopback(GLib.SocketFamily.IPV4), 0),
					GLib.SocketType.STREAM,
					GLib.SocketProtocol.TCP,
					null,
					out bound);
			} catch (GLib.Error e) {
				GLib.printerr("fail ephemeral port: %s\n", e.message);
				return 0;
			}
			var port = ((GLib.InetSocketAddress) bound).get_port();
			probe.close();
			return port;
		}

		static string make_csr(string tls_dir)
		{
			GLib.DirUtils.create_with_parents(tls_dir, 0700);
			var material = new OLLMrpc.Transport.Cert() {
				dir = tls_dir,
				cert_pem = "client.pem",
				key_pem = "client-key.pem",
				cn = "offering-accept-notify",
			};
			material.ensure();
			var csr = "";
			try {
				GLib.FileUtils.get_contents(
					GLib.Path.build_filename(tls_dir, "client.csr"), out csr);
			} catch (GLib.Error e) {
				GLib.printerr("fail csr: %s\n", e.message);
				return "";
			}
			return csr;
		}

		/**
		 * Registration and controller sockets on one thread.
		 */
		private class ServerPump : GLib.Object
		{
			public OfferingRegistrationTestServer server {
				get; private set; default = new OfferingRegistrationTestServer();
			}
			public bool ready { get; private set; default = false; }
			public string detail { get; private set; default = ""; }
			private bool quit = false;
			private GLib.MainContext? ctx = null;

			public void run(
				string data_dir,
				string app_endpoint,
				string register_endpoint
			)
			{
				this.ctx = new GLib.MainContext();
				this.ctx.push_thread_default();
				if (!this.server.start(data_dir, app_endpoint, register_endpoint)) {
					this.detail = "test server start";
					this.ctx.pop_thread_default();
					this.ready = true;
					return;
				}
				if (!this.server.app.offering.update_bulk(Offering.DeskState.OPEN) ||
					!this.server.app.offering.update_bulk(Offering.DeskState.ARM)) {
					this.detail = "registration socket did not bind";
					this.server.stop();
					this.ctx.pop_thread_default();
					this.ready = true;
					return;
				}
				GLib.Timeout.add(0, () => {
					this.ready = true;
					return false;
				});
				GLib.Timeout.add(50, () => {
					if (OfferingAcceptNotifyTest.accept_fired ||
						OfferingAcceptNotifyTest.accept_at == 0 ||
						GLib.get_monotonic_time() < OfferingAcceptNotifyTest.accept_at) {
						return true;
					}
					OfferingAcceptNotifyTest.accept_fired = true;
					var handler = OLLMrpc.Request.handlers.get("Offering")
						as Offering.Rpc;
					var rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
					Argus.Shared.AgentPending.query(this.server.app.db).select("", rows);
					if (handler != null && rows.size == 1) {
						var accept_ids = new int[] { (int) rows.get(0).id };
						var request = new OLLMrpc.Request() {
							connection = new OLLMrpc.Transport.Connection()
						};
						handler.accept(request, accept_ids);
					}
					return false;
				});
				while (!this.quit) {
					this.ctx.iteration(true);
				}
				this.server.stop();
				this.ctx.pop_thread_default();
			}

			public void stop()
			{
				this.quit = true;
				if (this.ctx != null) {
					this.ctx.wakeup();
				}
			}
		}

		/**
		 * Result of the agent wait.
		 *
		 * The connection thread iterates the default main context
		 * for the watch. {@link GLib.Timeout.add} arms that read
		 * on the default context, so no other thread may be
		 * inside {@link GLib.MainContext.iteration} then.
		 */
		private class WaitResult : GLib.Object
		{
			public bool ping_done { get; set; default = false; }
			public bool context_free { get; set; default = false; }
			public bool done { get; set; default = false; }
			public bool seen_in_watch { get; set; default = false; }
			public bool seen_on_later_ping { get; set; default = false; }
			public bool accept_done { get; set; default = false; }
			public bool accept_ok { get; set; default = false; }
			public string detail { get; set; default = ""; }
			public string accept_detail { get; set; default = ""; }
		}

		/**
		 * Enroll, ping, then watch for 5s.
		 *
		 * {@link Argus.Server.Offering.Rpc.accept} is armed from
		 * this same iteration, after {@link OLLMrpc.Transport.TlsClient.watch}.
		 * The server thread can write the notification while this
		 * thread is blocked in the read.
		 */
		static void wait_for_accept(
			uint16 reg_port,
			string csr,
			OLLMrpc.Client.SocketSession client,
			SQ.Database db,
			WaitResult result
		)
		{
			var connection = new OLLMrpc.Transport.TlsClient(
				"127.0.0.1", reg_port) {
				accept_any = true,
				timeout = 1
			};
			var phase = 0;
			var pending_id = 0;
			connection.notification.connect((notif) => {
				if (notif.method != "Offering.accept") {
					return;
				}
				if (phase == 1) {
					result.seen_in_watch = true;
				}
				if (phase == 2) {
					result.seen_on_later_ping = true;
				}
			});
			try {
				var enrolled = connection.call(new OLLMrpc.Request() {
					method = "Offering.enroll",
					args = OLLMrpc.args(
						"ssssbbss",
						"0000", csr, "waiting-agent", "debian",
						false, true, "", "")
				});
				if (enrolled.error != null || enrolled.msg != "pending") {
					result.detail = enrolled.error != null ?
						enrolled.error.message : enrolled.msg;
					result.done = true;
					return;
				}
				var rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
				Argus.Shared.AgentPending.query(db).select("", rows);
				if (rows.size != 1) {
					result.detail = "pending rows " + rows.size.to_string();
					result.done = true;
					return;
				}
				pending_id = (int) rows.get(0).id;
				var ping = connection.call(new OLLMrpc.Request() {
					method = "Offering.ping"
				});
				if (ping.error != null || ping.msg != "ok") {
					result.detail = ping.error != null ?
						ping.error.message : ping.msg;
					result.done = true;
					return;
				}
			} catch (GLib.Error e) {
				result.detail = e.message;
				result.done = true;
				return;
			}
			result.ping_done = true;
			while (!result.context_free) {
				GLib.Thread.usleep(5 * 1000);
			}
			connection.watch();
			phase = 1;
			// 5.1s after this ping, matching the desktop: Accept arrived
			// just after the 5s watch, then the client sent another ping.
			OfferingAcceptNotifyTest.accept_at =
				GLib.get_monotonic_time() + 5100 * 1000;
			var until = GLib.get_monotonic_time() + 5 * 1000 * 1000;
			while (GLib.get_monotonic_time() < until) {
				// This thread owns the connection. watch() reads Offering.accept.
				while (GLib.MainContext.@default().iteration(false)) {
				}
				GLib.Thread.usleep(20 * 1000);
			}
			var wait_accept = GLib.get_monotonic_time() + 2 * 1000 * 1000;
			while (!OfferingAcceptNotifyTest.accept_fired &&
				GLib.get_monotonic_time() < wait_accept) {
				// Watch has ended. The notification can arrive before the next ping.
				GLib.Thread.usleep(20 * 1000);
			}
			result.accept_done = OfferingAcceptNotifyTest.accept_fired;
			result.accept_ok = OfferingAcceptNotifyTest.accept_fired;
			if (!result.seen_in_watch) {
				phase = 2;
				try {
					connection.call(new OLLMrpc.Request() {
						method = "Offering.ping"
					});
				} catch (GLib.Error e) {
					result.detail = e.message;
				}
			}
			result.done = true;
		}

		static bool pump_until(
			GLib.MainContext ctx,
			owned GLib.SourceFunc ready
		)
		{
			var until = GLib.get_monotonic_time() + 5 * 1000 * 1000;
			while (!ready() && GLib.get_monotonic_time() < until) {
				while (ctx.iteration(false)) {
				}
				GLib.Thread.usleep(5 * 1000);
			}
			return ready();
		}

		static int run()
		{
			var data_dir = GLib.DirUtils.make_tmp("argus-accept-notify-XXXXXX");
			var app_port = ephemeral_port();
			var reg_port = ephemeral_port();
			if (app_port < 1 || reg_port < 1 || app_port == reg_port) {
				GLib.printerr("fail could not allocate ports\n");
				return 1;
			}
			var pump = new ServerPump();
			var server_thread = new GLib.Thread<void>("offering-server", () => {
				pump.run(
					data_dir,
					"127.0.0.1:" + app_port.to_string(),
					"127.0.0.1:" + reg_port.to_string());
			});
			var ctx = GLib.MainContext.default();
			note(pump_until(ctx, () => {
				return pump.ready;
			}) && pump.detail == "", "registration server up");
			if (!pump.ready || pump.detail != "") {
				if (pump.detail != "") {
					GLib.printerr("server detail: %s\n", pump.detail);
				}
				pump.stop();
				server_thread.join();
				return 1;
			}
			var client = new OLLMrpc.Client.SocketSession(
				"", "", pump.server.unix_socket_path) {
				live_handles = true,
				call_timeout_seconds = 30
			};
			var hello = false;
			var hello_done = false;
			client.connect.begin(new OLLMrpc.Request() {
				method = "RPC-Daemon.hello",
				args = OLLMrpc.args("iss", 1, "accept-notify", Argus.VERSION)
			}, null, (obj, res) => {
				try {
					hello = client.connect.end(res);
				} catch (GLib.Error e) {
					GLib.printerr("hello: %s\n", e.message);
				}
				hello_done = true;
			});
			pump_until(ctx, () => {
				return hello_done;
			});
			note(hello, "controller unix connected");
			if (!hello) {
				pump.stop();
				server_thread.join();
				return 1;
			}
			OLLMrpc.Response? opened = null;
			client.call.begin(new OLLMrpc.Request() {
				method = "Offering.open",
				args = OLLMrpc.args("b", true)
			}, (obj, res) => {
				try {
					opened = client.call.end(res);
				} catch (GLib.Error e) {
					GLib.printerr("open: %s\n", e.message);
				}
			});
			pump_until(ctx, () => {
				return opened != null;
			});
			note(opened != null && opened.error == null && opened.msg == "ok",
				"bulk open");
			var csr = make_csr(GLib.Path.build_filename(data_dir, "agent-tls"));
			note(csr.index_of("REQUEST") >= 0, "CSR");
			var agent = new WaitResult();
			var agent_thread = new GLib.Thread<void>("waiting-agent", () => {
				wait_for_accept(
					reg_port, csr, client, pump.server.app.db, agent);
			});
			var ping_ready = pump_until(ctx, () => {
				return agent.ping_done || agent.done;
			});
			note(ping_ready && agent.ping_done, "ping reply ok");
			agent.context_free = true;
			var wait_done = GLib.get_monotonic_time() + 12 * 1000 * 1000;
			while (!agent.done &&
				GLib.get_monotonic_time() < wait_done) {
				// The connection thread now owns the default context.
				GLib.Thread.usleep(20 * 1000);
			}
			if (!agent.done) {
				note(false, "watch wait did not finish");
				pump.stop();
				return 1;
			}
			agent_thread.join();
			if (agent.detail != "") {
				GLib.printerr("agent detail: %s\n", agent.detail);
			}
			if (agent.accept_detail != "") {
				GLib.printerr("accept detail: %s\n", agent.accept_detail);
			}
			note(agent.detail == "", "enroll stayed pending");
			note(agent.accept_done, "Offering.accept after the 5s watch");
			note(agent.seen_in_watch || agent.seen_on_later_ping,
				"client leaves the pending ping loop after accept");
			if (!agent.seen_in_watch && agent.seen_on_later_ping) {
				GLib.printerr("watch missed Offering.accept; the next ping saw it\n");
			}
			if (!agent.seen_in_watch && !agent.seen_on_later_ping) {
				GLib.printerr("watch missed Offering.accept and the next ping missed it too\n");
			}
			pump.stop();
			server_thread.join();
			return failures == 0 ? 0 : 1;
		}

		static int main()
		{
			return run();
		}
	}
}
