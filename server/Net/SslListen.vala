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
	 * TLS bin listener for one socket.
	 *
	 * The app listener requires a client certificate. A
	 * {@link registration} listener accepts a handshake without one
	 * while {@link pin} or {@link accepting} is set. Commands stay
	 * on the app listener.
	 * Same product CA as {@link Download}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var ssl = new Argus.Server.Net.SslListen(app);
	 * if (ssl.listen()) {
	 *     // bound
	 * }
	 * }}}
	 */
	public class SslListen : GLib.Object
	{
		public Application app { get; private set; }

		private GLib.SocketService service {
			get; set; default = new GLib.SocketService();
		}
		private bool listening = false;

		/**
		 * App-socket connections. {@link broadcast} writes to each one.
		 */
		internal Gee.ArrayList<SslConnection> connections {
			get; set; default = new Gee.ArrayList<SslConnection>();
		}

		/**
		 * The connection a notification for one agent is written to.
		 *
		 * Keyed by {@link Argus.Shared.Agent.id}. The first running
		 * connection for that id stays until it stops.
		 */
		internal Gee.HashMap<int, SslConnection> by_id {
			get; set; default = new Gee.HashMap<int, SslConnection>();
		}

		/**
		 * Bind this address instead of {@link Application.socket}.
		 *
		 * Empty uses the app socket. The registration listener
		 * sets {@link Application.registration}.
		 */
		public string endpoint { get; set; default = ""; }

		/**
		 * True when this listener is only for registration.
		 *
		 * The handshake then asks for a certificate and continues
		 * without one while {@link pin} or {@link accepting} is
		 * set. The app listener
		 * leaves this false and always requires a certificate.
		 */
		public bool registration { get; set; default = false; }

		/**
		 * Six digits from {@link Offering.Rpc.open}. Empty unless
		 * the registration window is still in number mode.
		 */
		public string pin { get; set; default = ""; }

		/**
		 * True after the first pending registration.
		 *
		 * The issued number is cleared. The handshake still
		 * continues without a client certificate, and a flagged
		 * ''0000'' request still queues.
		 */
		public bool accepting { get; set; default = false; }

		public SslListen(Application app)
		{
			this.app = app;
		}

		/**
		 * Bind the TLS bin socket.
		 *
		 * {@link endpoint} overrides {@link Application.socket}.
		 * A missing port uses {@link Argus.SOCKET_PORT}, or
		 * {@link Argus.REGISTER_PORT} when {@link registration}
		 * is set. Returns false when that port is outside 1–65535.
		 * Bind failure logs a warning and returns false. The app
		 * listener requires a client certificate. A registration
		 * listener continues without one while {@link pin} is set
		 * or {@link accepting} is set.
		 * A bad identity flag alone is ignored, the same as
		 * ''ollmfilesd''. Socket reads and writes give up after
		 * 15 seconds without progress, so one peer that stops
		 * reading cannot freeze the process.
		 *
		 * @return true when the app socket is up
		 */
		public bool listen()
		{
			if (this.listening) {
				return true;
			}
			var socket = this.endpoint;
			if (socket == "") {
				socket = this.app.socket;
			}
			var colon = socket.last_index_of(":");
			var host = socket;
			var port = Argus.SOCKET_PORT;
			if (this.registration) {
				port = Argus.REGISTER_PORT;
			}
			if (colon > 0) {
				host = socket.substring(0, colon);
				int.try_parse(socket.substring(colon + 1), out port);
			}
			if (host == "") {
				host = "0.0.0.0";
			}
			if (port < 1 || port > 65535) {
				return false;
			}
			var parsed = new GLib.InetSocketAddress.from_string(host, (uint16) port);
			if (parsed == null) {
				return false;
			}
			var server_cert = this.app.tls.certificate;
			this.service = new GLib.SocketService();
			var effective = (GLib.SocketAddress) parsed;
			try {
				this.service.add_address(
					effective,
					GLib.SocketType.STREAM,
					GLib.SocketProtocol.TCP,
					null,
					out effective
				);
			} catch (GLib.Error e) {
				GLib.warning("failed to bind SSL listener %s:%u: %s",
					host, (uint) port, e.message);
				return false;
			}
			this.service.incoming.connect((conn) => {
				if (this.registration) {
					conn.socket.timeout = 0;
				}
				if (!this.registration) {
					conn.socket.timeout = 15; // 15s
				}
				var address = "";
				try {
					var remote = conn.get_remote_address() as GLib.InetSocketAddress;
					if (remote != null) {
						address = remote.get_address().to_string();
					}
				} catch (GLib.Error addr_error) {
					GLib.warning("%s", addr_error.message);
				}
				GLib.TlsServerConnection tls;
				try {
					tls = GLib.TlsServerConnection.@new(conn, server_cert);
				} catch (GLib.Error e) {
					GLib.warning("ssl accept failed: %s", e.message);
					return true;
				}
				if (this.app.tls.trust != null) {
					tls.database = this.app.tls.trust;
				}
				tls.authentication_mode = GLib.TlsAuthenticationMode.REQUIRED;
				if (this.registration) {
					tls.authentication_mode = GLib.TlsAuthenticationMode.REQUESTED;
				}
				tls.accept_certificate.connect((peer_cert, errors) => {
					if (this.registration) {
						var polling = this.app.offering != null &&
							this.app.offering.polling;
						return this.pin != "" || this.accepting || polling;
					}
					if (peer_cert == null) {
						return false;
					}
					return (errors & ~GLib.TlsCertificateFlags.BAD_IDENTITY) == 0;
				});
				tls.handshake_async.begin(GLib.Priority.DEFAULT, null, (obj, res) => {
					try {
						tls.handshake_async.end(res);
					} catch (GLib.Error e) {
						var probe = this.registration &&
							e.message.contains("non-properly terminated");
						if (!probe) {
							GLib.warning("ssl handshake failed: %s from %s", e.message, address);
						}
						return;
					}
					var fingerprint = "";
					var peer = tls.get_peer_certificate();
					if (peer != null) {
						fingerprint = GLib.Checksum.compute_for_data(
							GLib.ChecksumType.SHA256, peer.certificate.data);
					}
					var rpc = new SslConnection(conn, this.app) {
						io = tls,
						cert_fingerprint = fingerprint,
						allow_resume = true
					};
					rpc.set_data("argus-listen", this);
					var rows = new Gee.ArrayList<Argus.Shared.Agent>();
					var int_binds = new Gee.HashMap<string, int>();
					var text_binds = new Gee.HashMap<string, string>();
					text_binds.set("fingerprint", fingerprint);
					Argus.Shared.Agent.query(this.app.db).selectWhere(
						"WHERE fingerprint = $fingerprint AND status = 1",
						int_binds, text_binds, rows);
					var known = false;
					if (rows.size > 0 && !this.registration) {
						var row = rows.get(0);
						row.last_connected = new GLib.DateTime.now_utc().to_unix();
						Argus.Shared.Agent.query(this.app.db).updateById(row);
						rpc.user = row;
						known = true;
					}
					rpc.start();
					this.connections.add(rpc);
					if (known && !this.registration) {
						var now = new GLib.DateTime.now_utc().to_unix();
						var pending = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
						var pending_binds = new Gee.HashMap<string, int>();
						pending_binds.set("agent_id", (int) rpc.user.id);
						Argus.Shared.SQT.TaskTarget.query(this.app.db).selectWhere(
							"WHERE agent_id = $agent_id AND started = 0 " +
								"AND ended = 0 AND is_cancelled = 0 AND scheduled > 0",
							pending_binds, null, pending);
						var changed = false;
						foreach (var target in pending) {
							var tasks = new Gee.ArrayList<Argus.Shared.SQT.Task>();
							var tbinds = new Gee.HashMap<string, int>();
							tbinds.set("id", (int) target.task_id);
							Argus.Shared.SQT.Task.query(this.app.db).selectWhere(
								"WHERE id = $id AND is_template = 0 AND is_draft = 0",
								tbinds, null, tasks);
							if (tasks.size == 0 || tasks.get(0).scheduled > now) {
								continue;
							}
							target.scheduled = 0;
							Argus.Shared.SQT.TaskTarget.query(this.app.db).updateById(target);
							changed = true;
						}
						if (changed) {
							this.app.db.backupDB();
						}
						var agent_rpc = new Argus.Server.SQT.Agent.for_rpc(this.app);
						var agent_id = (int) rpc.user.id;
						if (agent_rpc.notify_connection(agent_id, true)) {
							this.app.broadcast(new OLLMrpc.Notification() {
								method = "event.agent",
								action = "connected",
								args = OLLMrpc.args("s", fingerprint)
							});
						}
						this.app.scheduler.reschedule();
						new Argus.Server.SQT.Task.for_rpc(this.app).sweep();
					}
				});
				return true;
			});
			this.service.start();
			this.listening = true;
			GLib.debug("SSL listening on %s:%u", host, (uint) port);
			return true;
		}

		/**
		 * Send one notification on every app-socket connection.
		 *
		 * @param notification bin notification
		 */
		public void broadcast(GLib.Object notification)
		{
			/* stop() removes from this.connections. A live foreach
			 * then reads past the end and aborts the process. */
			var snapshot = new Gee.ArrayList<SslConnection>();
			snapshot.add_all(this.connections);
			foreach (var connection in snapshot) {
				if (!connection.running) {
					continue;
				}
				connection.write(notification);
			}
		}

		/**
		 * Unbind the socket and stop each bin connection.
		 *
		 * No-op when {@link listen} did not bind.
		 */
		public void stop()
		{
			if (!this.listening) {
				return;
			}
			this.listening = false;
			this.service.stop();
			this.service = new GLib.SocketService();
			var snapshot = new Gee.ArrayList<SslConnection>();
			snapshot.add_all(this.connections);
			foreach (var connection in snapshot) {
				connection.stop();
			}
			this.connections.clear();
			this.by_id.clear();
		}
	}
}
