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

namespace Argus.Server.Offering
{
	/**
	 * Registration RPC on the Unix socket and controller TLS.
	 *
	 * Uses {@link Network} only for the registration listener,
	 * offering firewall, and PairPublish.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Server.Offering.Rpc.rpc_register();
	 * OLLMrpc.Request.register("Offering",
	 *     new Argus.Server.Offering.Rpc.for_rpc(app, network));
	 * }}}
	 */
	public class Rpc : GLib.Object
	{
		public Application app { get; private set; }
		public Network network { get; private set; }
		internal Argus.Shared.Net.Route route {
			get; set; default = new Argus.Shared.Net.Route();
		}

		private Gee.HashSet<string> rejected_provisional {
			get; set; default = new Gee.HashSet<string>();
		}

		private Gee.HashMap<string, Argus.Shared.AgentPending> received {
			get; set; default = new Gee.HashMap<string, Argus.Shared.AgentPending>();
		}

		private Gee.HashSet<string> rejected_request {
			get; set; default = new Gee.HashSet<string>();
		}

		/**
		 * Registration connection for each waiting pending id.
		 *
		 * ''Offering.enroll'' stores it. Accept, reject, and close
		 * write the notification on it.
		 */
		private Gee.HashMap<int, OLLMrpc.Transport.Connection> waiting {
			get; set; default = new Gee.HashMap<int, OLLMrpc.Transport.Connection>();
		}

		/**
		 * Certificate request for each pending id.
		 *
		 * ''received'' is keyed by that request. Accept and reject
		 * use this id to drop the entry.
		 */
		private Gee.HashMap<int, string> request_key {
			get; set; default = new Gee.HashMap<int, string>();
		}

		public Rpc.for_rpc(Application app, Network network)
		{
			Object();
			this.app = app;
			this.network = network;
			this.drop_unfinished();
		}

		public static void rpc_register()
		{
			OLLMrpc.Request.add_class(
				"Offering", typeof(Rpc),
				"open", "b",
				"close", "b",
				"enroll", "ssssbbss",
				"status", "",
				"ping", "",
				"has_argusrm_dns", "",
				"is_bulk_open", "",
				"auto_accept", "b",
				"is_auto_accept", "",
				"accept", "ai",
				"reject", "ai"
			);
		}

		/**
		 * Whether this server's gateway has argusrm-server.lan
		 * pointing at an address bulk registration would publish.
		 *
		 * The controller may be on another network, so the
		 * lookup stays here. The notice text stays on the
		 * controller. A miss is false, not an error.
		 *
		 * @param request controller RPC
		 */
		public void has_argusrm_dns(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var ready = false;
			foreach (var addr in this.network.broadcast_addresses()) {
				if (this.route.dns_lookup("argusrm-server.lan", addr)) {
					ready = true;
					break;
				}
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", ready)
			});
		}

		/**
		 * Whether the bulk registration broadcast is up.
		 *
		 * True while the desk is open for many machines.
		 * False during a PIN window, after bulk registration
		 * is stopped, and while the desk is closed. The desk
		 * does not change.
		 *
		 * @param request controller RPC
		 */
		public void is_bulk_open(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.network.pending && !this.network.polling)
			});
		}

		/**
		 * Turn auto accept on or off for this bulk registration.
		 *
		 * The flag stays on the server. Every controller hears
		 * ''event.pair'' action ''auto'' with the new value.
		 * Machines already waiting are not accepted here.
		 *
		 * @param request controller RPC
		 * @param enabled true to accept enrolls that arrive after this
		 */
		public void auto_accept(OLLMrpc.Request request, bool enabled)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (!this.network.pending || this.network.polling) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST(
						"bulk registration is not open")
				});
				return;
			}
			this.network.auto_accept = enabled;
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.network.auto_accept)
			});
			this.app.broadcast(new OLLMrpc.Notification() {
				method = "event.pair",
				action = "auto",
				args = OLLMrpc.args("b", enabled)
			});
		}

		/**
		 * Report whether auto accept is on.
		 *
		 * The desk does not change. A controller asks this
		 * beside ''Offering.is_bulk_open''.
		 *
		 * @param request controller RPC
		 */
		public void is_auto_accept(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.network.auto_accept)
			});
		}

		/**
		 * Pipe-separated {@link open} ''retval as'' (bulk, or PIN plus prefix).
		 *
		 * Ends with rebroadcast tail ''server_uuid|port|publish|rebroadcast''.
		 * ''rebroadcast'' is ''1'' only when UUID and publish address exist
		 * and the controller peer is IPv4-off-subnet per
		 * {@link Argus.Server.Net.Address.ipv4_prefix}.
		 *
		 * @param net registration desk
		 * @param request initiating controller
		 * @param pin_prefix PIN fields before the tail; "" for bulk
		 * @return pipe-separated reply; split on ''|'' for ''OLLMrpc.val''
		 */
		private string rebroadcast_info(
			Network net,
			OLLMrpc.Request request,
			string pin_prefix)
		{
			var addrs = net.broadcast_addresses();
			var packed = pin_prefix;
			if (pin_prefix != "") {
				packed += "|";
			}
			packed += net.pair_publish.server_uuid + "|" +
				Argus.REGISTER_PORT.to_string() + "|" +
				(addrs.length > 0 ? addrs[0] : "");
			if (net.pair_publish.server_uuid == "" ||
				addrs.length < 1 || addrs[0] == "") {
				return packed + "|0";
			}
			var peer = "";
			if (request.connection != null &&
				request.connection.stream != null) {
				try {
					var remote = request.connection.stream
						.get_remote_address() as GLib.InetSocketAddress;
					if (remote != null) {
						peer = remote.get_address().to_string();
					}
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
			}
			GLib.InetAddress peer_addr;
			try {
				peer_addr = new GLib.InetAddress.from_string(peer);
			} catch (GLib.Error e) {
				return packed + "|0";
			}
			if (peer_addr.get_family() != GLib.SocketFamily.IPV4 ||
				peer_addr.to_bytes().length < 4) {
				return packed + "|0";
			}
			unowned uint8[] peer_b = peer_addr.to_bytes();
			uint32 peer_host = (uint32) (peer_b[0] << 24 | peer_b[1] << 16 |
				peer_b[2] << 8 | peer_b[3]);
			foreach (var row in this.app.interfaces.addresses) {
				if (row.address.get_family() != GLib.SocketFamily.IPV4 ||
					row.ipv4_prefix < 1) {
					continue;
				}
				var local_b = row.address.to_bytes();
				if (local_b.length < 4) {
					continue;
				}
				uint32 local_host = (uint32) (local_b[0] << 24 | local_b[1] << 16 |
					local_b[2] << 8 | local_b[3]);
				uint32 mask = row.ipv4_prefix == 32 ? 0xffffffffu :
					(~(uint32) 0) << (32 - row.ipv4_prefix);
				if ((local_host & mask) == (peer_host & mask)) {
					return packed + "|0";
				}
			}
			return packed + "|1";
		}

		/**
		 * Open the registration desk.
		 *
		 * ''pending'' false opens the six-digit PIN window.
		 * ''pending'' true opens bulk registration. Bulk
		 * publishes mDNS only when ''argusrm-server.lan''
		 * on the default gateway is an address this server
		 * would publish. The registration socket still
		 * listens when that name is missing.
		 *
		 * @param request controller RPC
		 * @param pending true for bulk registration
		 */
		public void open(OLLMrpc.Request request, bool pending)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var net = this.network;
			if (pending) {
				this.rejected_request.clear();
				if (!net.update_bulk(DeskState.OPEN)) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INTERNAL_ERROR(
							"registration socket did not bind")
					});
					return;
				}
				var ready = false;
				var addrs = net.broadcast_addresses();
				foreach (var addr in addrs) {
					if (this.route.dns_lookup("argusrm-server.lan", addr)) {
						ready = true;
						break;
					}
				}
				if (ready) {
					GLib.debug("publishing %s port %d", string.joinv(" ", addrs), Argus.REGISTER_PORT);
					net.pair_publish.txt.set("is-bulk", "1");
					net.pair_publish.start(addrs, (uint16) Argus.REGISTER_PORT);
				}
				net.supervising_connection = request.connection;
				net.update_bulk(DeskState.ARM);
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("as",
						this.rebroadcast_info(net, request, "").split("|")),
					msg = "ok"
				});
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.pair",
					action = "open"
				});
				return;
			}
			if (!net.update_pin(DeskState.OPEN)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INTERNAL_ERROR(
						"registration socket did not bind")
				});
				return;
			}
			net.supervising_connection = request.connection;
			net.update_pin(DeskState.ARM);
			net.lookup_ip.begin(null, (obj, res) => {
				var ipv4 = "";
				try {
					ipv4 = net.lookup_ip.end(res);
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
				var pin_prefix = net.pin + "|" + ipv4;
				if (net.open_lines.length > 0) {
					pin_prefix += "|" + string.joinv("|", net.open_lines);
				}
				request.reply(new OLLMrpc.Response() {
					retval = OLLMrpc.val("as",
						this.rebroadcast_info(net, request, pin_prefix).split("|")),
					msg = "ok"
				});
			});
		}

		/**
		 * Close the registration desk.
		 *
		 * ''pending'' false closes the PIN window.
		 * ''pending'' true rejects every waiting machine,
		 * withdraws the broadcast, and leaves the
		 * registration socket up. Two seconds later,
		 * while bulk registration is still stopped,
		 * every controller hears ''event.pair'' action
		 * ''closed''.
		 *
		 * @param request controller RPC
		 * @param pending true for bulk registration
		 */
		public void close(OLLMrpc.Request request, bool pending)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var net = this.network;
			net.supervising_connection = null;
			if (!pending) {
				net.update_pin(DeskState.CLOSED);
				request.reply(new OLLMrpc.Response() {
					msg = "ok"
				});
				return;
			}
			var pending_rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
			Argus.Shared.AgentPending.query(this.app.db).select("", pending_rows);
			foreach (var row in pending_rows) {
				this.reject_single(row);
			}
			this.drop_unfinished();
			string[] values = {};
			foreach (var address in SQT.Agent.allowlist(this.app.db, this.app.interfaces)) {
				values += address.to_string();
			}
			this.app.firewall_send.begin("Firewall.apply_management", OLLMrpc.args("as", values));
			this.waiting.clear();
			net.update_bulk(DeskState.POLLING);
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
			GLib.Timeout.add_seconds(2, () => {
				if (net.pending && !net.polling) {
					return false;
				}
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.pair",
					action = "closed"
				});
				return false;
			});
		}

		/**
		 * Report whether a provisional registration is
		 * still waiting.
		 *
		 * The reply message is ''pending'', ''accepted'',
		 * or ''rejected''. The caller is the registration
		 * socket that enrolled.
		 *
		 * @param request agent RPC
		 */
		public void status(OLLMrpc.Request request)
		{
			var rpc = request.connection as Net.SslConnection;
			if (rpc == null) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("socket registration only")
				});
				return;
			}
			if (rpc.cert_fingerprint == "") {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("provisional certificate required")
				});
				return;
			}
			if (this.rejected_provisional.contains(rpc.cert_fingerprint)) {
				request.reply(new OLLMrpc.Response() {
					msg = "rejected"
				});
				return;
			}
			var pending = new Gee.ArrayList<Argus.Shared.AgentPending>();
			var int_binds = new Gee.HashMap<string, int>();
			var text_binds = new Gee.HashMap<string, string>();
			text_binds.set("fingerprint", rpc.cert_fingerprint);
			Argus.Shared.AgentPending.query(this.app.db).selectWhere(
				"WHERE fingerprint = $fingerprint",
				int_binds, text_binds, pending);
			if (pending.size > 0) {
				request.reply(new OLLMrpc.Response() {
					msg = "pending"
				});
				return;
			}
			var agents = new Gee.ArrayList<Argus.Shared.Agent>();
			Argus.Shared.Agent.query(this.app.db).selectWhere(
				"WHERE fingerprint = $fingerprint AND status = 1",
				int_binds, text_binds, agents);
			if (agents.size > 0) {
				request.reply(new OLLMrpc.Response() {
					msg = "accepted"
				});
				return;
			}
			request.reply(new OLLMrpc.Response() {
				error = new OLLMrpc.Error.INVALID_REQUEST("unknown registration")
			});
		}

		/**
		 * Keep the registration connection that is waiting.
		 *
		 * The agent calls this on the same connection that
		 * received ''pending''. The reply is ''ok''. Accept
		 * and reject are notifications on that connection.
		 * This reply does not carry them.
		 *
		 * @param request the ping call
		 */
		public void ping(OLLMrpc.Request request)
		{
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}

		/**
		 * Enroll a machine on the registration socket.
		 *
		 * A matching PIN signs the certificate request and
		 * returns the client bundle. Pin ''0000'' with
		 * ''batch'' true queues the machine while bulk
		 * registration is open.
		 *
		 * @param request agent RPC
		 * @param pin six-digit PIN, or ''0000'' for bulk
		 * @param csr certificate request PEM
		 * @param requester who asked to enroll
		 * @param family OS family sent by the agent
		 * @param is_controller true for a controller row
		 * @param batch true for bulk registration
		 * @param username login name
		 * @param hostname machine name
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
			var rpc = request.connection as Net.SslConnection;
			if (rpc == null) {
				GLib.warning("socket registration only");
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("socket registration only")
				});
				return;
			}
			var net = this.network;
			if (is_controller &&
				(batch || net.pending || net.polling)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("This registration is for agents only.")
				});
				return;
			}
			var queued = batch && pin == "0000" && !is_controller && net.pending && !net.polling;
			if (!queued && (pin != net.pin || net.pin == "")) {
				if (net.pin == "") {
					GLib.warning("number rejected because registration is closed");
				}
				if (net.pin != "") {
					GLib.warning("number rejected");
				}
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("number rejected")
				});
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.pair",
					action = "rejected"
				});
				return;
			}
			var replaced = new Gee.ArrayList<Argus.Shared.Agent>();
			if (is_controller && username != "" && hostname != "") {
				var found_binds = new Gee.HashMap<string, int>();
				var found_text = new Gee.HashMap<string, string>();
				found_binds.set("status", 1);
				found_binds.set("is_controller", 1);
				found_text.set("username", username);
				found_text.set("hostname", hostname);
				try {
					Argus.Shared.Agent.query(this.app.db).selectWhere(
						"WHERE status = $status AND is_controller = $is_controller " +
							"AND username = $username AND hostname = $hostname",
						found_binds, found_text, replaced);
				} catch (GLib.Error e) {
					GLib.warning("could not read registration: %s", e.message);
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INTERNAL_ERROR(
							"could not read registration")
					});
					return;
				}
			}
			var signed = new Certificate(this.app, csr);
			if (signed.bad_csr) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("bad csr")
				});
				return;
			}
			if (signed.crt_pem == "") {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INTERNAL_ERROR("could not sign")
				});
				return;
			}
			var peer = "";
			if (rpc.stream == null) {
				GLib.warning("registration has no peer address");
			} else {
				try {
					var remote = rpc.stream.get_remote_address() as GLib.InetSocketAddress;
					if (remote == null) {
						GLib.warning("registration has no peer address");
					} else {
						peer = remote.get_address().to_string();
					}
				} catch (GLib.Error e) {
					GLib.warning("could not read registration address: %s", e.message);
				}
			}
			if (queued) {
				var prior = new Gee.ArrayList<Argus.Shared.Agent>();
				var prior_int = new Gee.HashMap<string, int>();
				var prior_text = new Gee.HashMap<string, string>();
				prior_int.set("status", 1);
				prior_text.set("fingerprint", signed.fingerprint);
				try {
					Argus.Shared.Agent.query(this.app.db).selectWhere(
						"WHERE fingerprint = $fingerprint AND status = $status",
						prior_int, prior_text, prior);
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INTERNAL_ERROR(
							"could not read registration")
					});
					return;
				}
				if (prior.size > 0) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error(
							(int) Argus.Shared.RegistrationError.ALREADY_REGISTERED,
							"This machine is already registered.")
					});
					return;
				}
				if (signed.request_hash != "") {
					var same_request = new Gee.ArrayList<Argus.Shared.Agent>();
					var request_int = new Gee.HashMap<string, int>();
					var request_text = new Gee.HashMap<string, string>();
					request_int.set("status", 1);
					request_text.set("request_hash", signed.request_hash);
					try {
						Argus.Shared.Agent.query(this.app.db).selectWhere(
							"WHERE request_hash = $request_hash AND status = $status",
							request_int, request_text, same_request);
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
						request.reply(new OLLMrpc.Response() {
							error = new OLLMrpc.Error.INTERNAL_ERROR(
								"could not read registration")
						});
						return;
					}
					if (same_request.size > 0) {
						request.reply(new OLLMrpc.Response() {
							error = new OLLMrpc.Error(
								(int) Argus.Shared.RegistrationError.ALREADY_REGISTERED,
								"This machine is already registered.")
						});
						return;
					}
				}
				if (this.rejected_request.contains(csr)) {
					request.reply(new OLLMrpc.Response() {
						error = new OLLMrpc.Error.INVALID_REQUEST("rejected")
					});
					return;
				}
				if (this.received.has_key(csr)) {
					var queued_row = this.received.get(csr);
					this.waiting.set((int) queued_row.id, request.connection);
					this.enroll_success(
						request, signed, family, queued_row, null, false);
					return;
				}
				var pending_row = new Argus.Shared.AgentPending() {
					fingerprint = signed.fingerprint,
					ip = peer,
					created = new GLib.DateTime.now_utc().to_unix(),
					requester = requester,
					hostname = hostname,
					request_hash = signed.request_hash,
					certificate = signed.crt_pem
				};
				pending_row.id = Argus.Shared.AgentPending.query(this.app.db)
					.insert(pending_row);
				this.received.set(csr, pending_row);
				this.app.db.backupDB();
				net.pin = "";
				net.accepting = true;
				this.request_key.set((int) pending_row.id, csr);
				this.waiting.set((int) pending_row.id, request.connection);
				this.enroll_success(
					request, signed, family, pending_row, null);
				if (!net.auto_accept) {
					return;
				}
				var live = this.waiting.get((int) pending_row.id);
				this.accept_single(pending_row);
				if (live != null && live.running) {
					live.write(new OLLMrpc.Notification() {
						method = "Offering.accept"
					});
				}
				return;
			}
			foreach (var old in replaced) {
				var live = this.app.ssl_listen.by_id.get((int) old.id);
				if (live != null) {
					live.write(new OLLMrpc.Notification() {
						method = "agent.removed"
					});
					live.stop();
				}
				Argus.Shared.Agent.query(this.app.db).deleteId((int) old.id);
			}
			if (replaced.size > 0) {
				GLib.warning("replaced registration %s %s", username, hostname);
			}
			var agent_row = new Argus.Shared.Agent() {
				fingerprint = signed.fingerprint,
				status = 1,
				ip = peer,
				created = new GLib.DateTime.now_utc().to_unix(),
				requester = requester,
				username = username,
				hostname = hostname,
				request_hash = signed.request_hash,
				is_controller = is_controller
			};
			Argus.Shared.Agent.query(this.app.db).insert(agent_row);
			this.app.db.backupDB();
			net.pin = "";
			net.accepting = false;
			net.pair_publish.stop();
			this.app.firewall_send.begin("Firewall.enable_registration", OLLMrpc.args(""));
			string[] values = {};
			foreach (var address in SQT.Agent.allowlist(this.app.db, this.app.interfaces)) {
				values += address.to_string();
			}
			this.app.firewall_send.begin("Firewall.apply_management", OLLMrpc.args("as", values));
			this.app.download_listen.listen();
			this.enroll_success(request, signed, family, null, agent_row);
			request.connection.stop();
		}

		/**
		 * Reply to a successful enroll and tell controllers.
		 *
		 * @param request the enroll call
		 * @param signed certificate that was just signed
		 * @param family agent OS family
		 * @param pending_row bulk queue row, or null when the machine is live
		 * @param agent_row live agent row, or null for a bulk queue
		 * @param announce_done false skips ''event.pair'' action ''done''
		 */
		private void enroll_success(
			OLLMrpc.Request request,
			Certificate signed,
			string family,
			Argus.Shared.AgentPending? pending_row,
			Argus.Shared.Agent? agent_row,
			bool announce_done = true
		)
		{
			var is_controller = agent_row != null && agent_row.is_controller;
			var path = "";
			if (!is_controller && family == "debian") {
				path = "/osquery/osquery.deb";
			}
			if (!is_controller && family == "rpm") {
				path = "/osquery/osquery.rpm";
			}
			if (!is_controller && family == "windows") {
				path = "/osquery/osquery.msi";
			}
			var mgmt_host = this.app.socket;
			var port_text = Argus.SOCKET_PORT.to_string();
			var colon = this.app.socket.last_index_of(":");
			if (colon > 0) {
				mgmt_host = this.app.socket.substring(0, colon);
				port_text = this.app.socket.substring(colon + 1);
			}
			if (mgmt_host == "") {
				mgmt_host = "0.0.0.0";
			}
			if (port_text == "") {
				port_text = Argus.SOCKET_PORT.to_string();
			}
			var addresses = new Gee.ArrayList<string>();
			if (mgmt_host == "0.0.0.0") {
				foreach (var ip in OLLMrpc.Transport.TcpListen.ifaces()) {
					var address = ip + ":" + port_text;
					addresses.add(address);
				}
			}
			if (mgmt_host != "" && mgmt_host != "0.0.0.0") {
				var address = mgmt_host + ":" + port_text;
				addresses.add(address);
			}
			var reply_msg = "ok";
			var client_pem = signed.crt_pem;
			if (pending_row != null) {
				reply_msg = "pending";
			}
			if (pending_row != null && !announce_done) {
				client_pem = pending_row.certificate;
			}
			var row = new Argus.Shared.SQT.Server() {
				name = GLib.Environment.get_host_name(),
				port = int.parse(port_text),
				addresses = string.joinv("\n", addresses.to_array()),
				download_path = path,
				pem_client_certificate = client_pem,
				pem_ca_certificate = signed.ca_pem
			};
			request.reply(new OLLMrpc.Response() {
				id = request.id,
				retval = OLLMrpc.val("o", row),
				msg = reply_msg
			});
			if (pending_row != null) {
				if (!announce_done) {
					return;
				}
				var name = pending_row.hostname;
				if (name == "") {
					name = pending_row.requester;
				}
				var again = false;
				if (pending_row.request_hash != "") {
					var old_rows = new Gee.ArrayList<Argus.Shared.Agent>();
					var old_int = new Gee.HashMap<string, int>();
					var old_text = new Gee.HashMap<string, string>();
					old_int.set("status", 1);
					old_text.set("request_hash", pending_row.request_hash);
					old_text.set("fingerprint", pending_row.fingerprint);
					try {
						Argus.Shared.Agent.query(this.app.db).selectWhere(
							"WHERE request_hash = $request_hash AND status = $status AND fingerprint != $fingerprint",
							old_int, old_text, old_rows);
						again = old_rows.size > 0;
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
				}
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.pair",
					action = this.network.auto_accept ? "completing" : "pending",
					args = OLLMrpc.args("isssb", (int) pending_row.id,
						pending_row.ip, name, pending_row.fingerprint, again)
				});
				return;
			}
			if (!announce_done) {
				return;
			}
			this.app.broadcast(new OLLMrpc.Notification() {
				method = "event.pair",
				action = "done"
			});
		}

		/**
		 * Drop registrations that have not finished.
		 *
		 * Clears every ''agent_pending'' row. Deletes agent rows
		 * that were accepted and have never connected. Controllers
		 * stay. A machine that has connected stays.
		 */
		private void drop_unfinished()
		{
			var pending_binds = new Gee.HashMap<string, int>();
			pending_binds.set("id", 0);
			Argus.Shared.AgentPending.query(this.app.db).deleteWhere(
				"WHERE id > $id", pending_binds, null);
			var open_binds = new Gee.HashMap<string, int>();
			open_binds.set("status", 1);
			open_binds.set("connected", 0);
			open_binds.set("controller", 0);
			Argus.Shared.Agent.query(this.app.db).deleteWhere(
				"WHERE status = $status AND last_connected = $connected AND is_controller = $controller",
				open_binds, null);
		}

		/**
		 * Reject one pending row.
		 *
		 * Writes ''Offering.reject'' on its open connection and
		 * disconnects that client. Two seconds later the row is
		 * dropped. An empty
		 * fingerprint returns after that drop. A fingerprint is
		 * remembered until the next bulk open.
		 *
		 * @param row the pending machine
		 */
		private void reject_single(Argus.Shared.AgentPending row)
		{
			var live = this.waiting.get((int) row.id);
			if (live != null && live.running) {
				live.write(new OLLMrpc.Notification() {
					method = "Offering.reject"
				});
				live.stop();
			}
			GLib.Timeout.add_seconds(2, () => {
				Argus.Shared.AgentPending.query(this.app.db).deleteId(row.id);
				if (this.request_key.has_key((int) row.id)) {
					var csr = this.request_key.get((int) row.id);
					this.rejected_request.add(csr);
					this.received.unset(csr);
					this.request_key.unset((int) row.id);
				}
				this.app.db.backupDB();
				if (row.fingerprint == "") {
					return false;
				}
				this.rejected_provisional.add(row.fingerprint);
				return false;
			});
		}

		/**
		 * Refuse the selected waiting machines.
		 *
		 * Each id is an ''agent_pending'' row. The open
		 * registration connection is told and disconnected.
		 *
		 * @param request controller RPC
		 * @param ids pending row ids
		 */
		public void reject(OLLMrpc.Request request, int[] ids)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (ids.length < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("nothing selected")
				});
				return;
			}
			var pending_rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
			Argus.Shared.AgentPending.query(this.app.db).select("", pending_rows);
			var pending_by_id = new Gee.HashMap<int, Argus.Shared.AgentPending>();
			foreach (var pending_row in pending_rows) {
				pending_by_id.set((int) pending_row.id, pending_row);
			}
			foreach (var id in ids) {
				if (!pending_by_id.has_key(id)) {
					continue;
				}
				this.reject_single(pending_by_id.get(id));
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}

		/**
		 * Turn one pending row into an agent.
		 *
		 * Deletes an older accepted row with the same registration request.
		 * Drops this pending row. An empty fingerprint returns
		 * after that. A fingerprint arms the stalled timer.
		 *
		 * @param row the pending machine
		 */
		private void accept_single(Argus.Shared.AgentPending row)
		{
			if (row.request_hash != "") {
				var old_rows = new Gee.ArrayList<Argus.Shared.Agent>();
				var old_int = new Gee.HashMap<string, int>();
				var old_text = new Gee.HashMap<string, string>();
				old_int.set("status", 1);
				old_text.set("request_hash", row.request_hash);
				old_text.set("fingerprint", row.fingerprint);
				Argus.Shared.Agent.query(this.app.db).selectWhere(
					"WHERE request_hash = $request_hash AND status = $status AND fingerprint != $fingerprint",
					old_int, old_text, old_rows);
				foreach (var old in old_rows) {
					var old_live = this.app.ssl_listen.by_id.get((int) old.id);
					if (old_live != null) {
						old_live.write(new OLLMrpc.Notification() {
							method = "agent.removed"
						});
						old_live.stop();
					}
					Argus.Shared.Agent.query(this.app.db).deleteId((int) old.id);
				}
			}
			var existing = new Gee.ArrayList<Argus.Shared.Agent>();
			var have_int = new Gee.HashMap<string, int>();
			var have_text = new Gee.HashMap<string, string>();
			have_text.set("fingerprint", row.fingerprint);
			Argus.Shared.Agent.query(this.app.db).selectWhere(
				"WHERE fingerprint = $fingerprint",
				have_int, have_text, existing);
			if (existing.size < 1) {
				Argus.Shared.Agent.query(this.app.db).insert(new Argus.Shared.Agent() {
					fingerprint = row.fingerprint,
					status = 1,
					ip = row.ip,
					created = new GLib.DateTime.now_utc().to_unix(),
					requester = row.requester,
					hostname = row.hostname,
					request_hash = row.request_hash
				});
			}
			Argus.Shared.AgentPending.query(this.app.db).deleteId(row.id);
			if (this.request_key.has_key((int) row.id)) {
				var csr = this.request_key.get((int) row.id);
				this.received.unset(csr);
				this.request_key.unset((int) row.id);
			}
			this.app.db.backupDB();
			string[] values = {};
			foreach (var address in SQT.Agent.allowlist(this.app.db, this.app.interfaces)) {
				values += address.to_string();
			}
			this.app.firewall_send.begin("Firewall.apply_management", OLLMrpc.args("as", values));
			this.app.broadcast(new OLLMrpc.Notification() {
				method = "event.agent",
				action = "accepted"
			});
			if (row.fingerprint == "") {
				return;
			}
			var stalled_fingerprint = row.fingerprint;
			GLib.Timeout.add_seconds(30 * 60, () => {
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.pair",
					action = "stalled",
					args = OLLMrpc.args("s", stalled_fingerprint)
				});
				return false;
			});
		}

		/**
		 * Accept the selected waiting machines.
		 *
		 * Each id becomes an agent row. The open
		 * registration connection is told.
		 *
		 * @param request controller RPC
		 * @param ids pending row ids
		 */
		public void accept(OLLMrpc.Request request, int[] ids)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (ids.length < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("nothing selected")
				});
				return;
			}
			var pending_rows = new Gee.ArrayList<Argus.Shared.AgentPending>();
			Argus.Shared.AgentPending.query(this.app.db).select("", pending_rows);
			var pending_by_id = new Gee.HashMap<int, Argus.Shared.AgentPending>();
			foreach (var pending_row in pending_rows) {
				pending_by_id.set((int) pending_row.id, pending_row);
			}
			foreach (var id in ids) {
				if (!pending_by_id.has_key(id)) {
					continue;
				}
				var row = pending_by_id.get(id);
				var live = this.waiting.get(id);
				this.accept_single(row);
				if (live != null && live.running) {
					live.write(new OLLMrpc.Notification() {
						method = "Offering.accept"
					});
				}
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}

	}
}