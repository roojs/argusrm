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

namespace Argus.Agent
{
	/**
	 * Long-lived TLS session to the management server.
	 *
	 * ''docs/plans/2.6.1-management-client-link-spec.md''
	 */
	internal class Connection : GLib.Object
	{
		internal enum State
		{
			DISCONNECTED_WILL_RETRY,
			CHECKING_CONFIG,
			CONNECTING,
			CONNECTION_CHECK,
			CONNECTED,
			DISCONNECTED_DEAD
		}

		private unowned Application app;

		private uint attempt_generation = 0;
		private uint scheduler_source_id = 0;
		private OLLMrpc.Transport.TlsClient? tls_client;
		private int64 schedule_cutoff = 0;
		internal Gee.HashMap<string, Argus.Shared.SQT.MonitorService> monitor_schedule {
			get; private set; default = new Gee.HashMap<string, Argus.Shared.SQT.MonitorService>();
		}
		private OLLMrpc.Transport.TlsClient? pending_tls_client;
		internal string attempt_host { get; private set; default = ""; }
		private uint16 attempt_port = 0;

		internal State state { get; private set; default = State.DISCONNECTED_WILL_RETRY; }

		internal string failure_detail { get; private set; default = ""; }

		internal int64 reconnect_at { get; private set; }

		internal int64 connect_attempt_until { get; private set; }

		/**
		 * Monotonic time, in microseconds, until which the tray says
		 * it is trying to reconnect.
		 *
		 * Zero means the tray may say disconnected. A drop of a saved
		 * server sets this to 30 seconds ahead. It is cleared when the
		 * link returns or registration is given up.
		 */
		internal int64 reconnect_until { get; private set; }

		internal bool client_newer { get; private set; default = false; }

		/**
		 * Stop the reconnect loop (Gtk registration UI must not dial TLS).
		 */
		internal void stand_down()
		{
			this.attempt_generation++;
			this.pending_tls_client = null;
			this.tls_client = null;
			if (this.scheduler_source_id != 0) {
				GLib.Source.remove(this.scheduler_source_id);
				this.scheduler_source_id = 0;
			}
			this.reconnect_until = 0;
			this.app.status_notice = "";
		}

		public Connection(Application application)
		{
			Object();
			this.app = application;
			this.scheduler_source_id = GLib.Timeout.add_seconds(1, () => {
				if (this.reconnect_until > 0 &&
						GLib.get_monotonic_time() >= this.reconnect_until) {
					this.reconnect_until = -1;
					if (this.state != State.CONNECTED) {
						this.app.status_notice = "";
						this.app.state_changed();
					}
				}
				if (this.state == State.CONNECTED && this.client() != null) {
					return true;
				}
				if (this.state == State.DISCONNECTED_DEAD) {
					return true;
				}
				if (this.state == State.CONNECTING || this.state == State.CONNECTION_CHECK) {
					if (this.connect_attempt_until != 0 &&
						GLib.get_monotonic_time() >= this.connect_attempt_until) {
						this.attempt_generation++;
						this.pending_tls_client = null;
						this.tls_client = null;
						this.schedule_retry(false);
					}
					return true;
				}
				if (this.state != State.DISCONNECTED_WILL_RETRY) {
					return true;
				}
				if (this.reconnect_at != 0 &&
					GLib.get_monotonic_time() < this.reconnect_at) {
					return true;
				}
				this.enter_state(State.CHECKING_CONFIG);
				return true;
			});
			if (this.app.client_db == null) {
				return;
			}
			var rows = new Gee.ArrayList<Argus.Agent.SQT.Server>();
			var int_binds = new Gee.HashMap<string, int>();
			var text_binds = new Gee.HashMap<string, string>();
			try {
				Argus.Agent.SQT.Server.query(this.app.client_db).selectWhere(
					"WHERE deleted_dt = 0", int_binds, text_binds, rows);
			} catch (GLib.Error e) {
				return;
			}
			if (rows.size < 1) {
				return;
			}
			var row = rows.get(0);
			row.data_dir = this.app.data_dir;
			try {
				row.load_certificates();
			} catch (GLib.Error e) {
				return;
			}
			this.reconnect_at = GLib.get_monotonic_time();
			this.enter_state(State.DISCONNECTED_WILL_RETRY);
			this.enter_state(State.CHECKING_CONFIG);
		}

		internal unowned OLLMrpc.Transport.TlsClient? client()
		{
			if (this.state != State.CONNECTED) {
				return null;
			}
			return this.tls_client;
		}
 

		private void enter_state(State next)
		{
			this.state = next;
			switch (this.state) {
				case State.DISCONNECTED_WILL_RETRY:
					this.on_disconnected_will_retry();
					break;

				case State.CHECKING_CONFIG:
					this.on_checking_config();
					break;

				case State.CONNECTING:
					this.on_connecting();
					break;

				case State.CONNECTION_CHECK:
					this.on_connection_check();
					break;

				case State.CONNECTED:
					this.on_connected();
					break;

				case State.DISCONNECTED_DEAD:
					this.on_disconnected_dead();
					break;
			}
		}

		private void on_disconnected_will_retry()
		{
			this.pending_tls_client = null;
			this.tls_client = null;
			Application.connection_down = true;
			if (this.reconnect_at == 0) {
				this.reconnect_at = GLib.get_monotonic_time();
			}
			this.connect_attempt_until = 0;
			this.failure_detail = "";
			var now = GLib.get_monotonic_time();
			if (this.reconnect_until == 0) {
				this.reconnect_until = now + (int64) 30 * 1000 * 1000;
			}
			if (this.reconnect_until > now) {
				this.app.status_notice = "Trying to reconnect";
			}
			this.app.state_changed();
		}

		private void on_checking_config()
		{
			Argus.Agent.SQT.Server row;
			try {
				if (this.app.client_db == null) {
					throw new GLib.IOError.FAILED("client database is not open");
				}
				var rows = new Gee.ArrayList<Argus.Agent.SQT.Server>();
				var int_binds = new Gee.HashMap<string, int>();
				var text_binds = new Gee.HashMap<string, string>();
				Argus.Agent.SQT.Server.query(this.app.client_db).selectWhere(
					"WHERE deleted_dt = 0", int_binds, text_binds, rows);
				if (rows.size < 1) {
					this.enter_dead("", false);
					return;
				}
				row = rows.get(0);
				row.data_dir = this.app.data_dir;
				row.load_certificates();
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				this.schedule_retry(false);
				return;
			}
			if (!row.has_certificate) {
				this.enter_dead("No certificate for the management server.", false);
				return;
			}
			GLib.InetSocketAddress endpoint;
			try {
				endpoint = row.socket(0);
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				this.schedule_retry(false);
				return;
			}
			this.attempt_host = endpoint.get_address().to_string();
			this.attempt_port = endpoint.get_port();
			this.enter_state(State.CONNECTING);
		}

		private void on_connecting()
		{
			if (this.reconnect_until > GLib.get_monotonic_time()) {
				this.app.status_notice = "Trying to reconnect";
			} else if (this.app.status_notice == "Connecting" ||
					this.app.status_notice == "Trying to reconnect") {
				this.app.status_notice = "";
			}
			this.app.state_changed();
			this.connect_attempt_until = GLib.get_monotonic_time() + (int64) 8 * 1000 * 1000;
			this.attempt_generation++;
			var generation = this.attempt_generation;
			var host = this.attempt_host;
			var port = this.attempt_port;
			var dir = this.app.data_dir;
			new GLib.Thread<int>("mgmt-connect", () => {
				var tls_files = new OLLMrpc.Transport.Cert() {
					dir = dir,
					cert_pem = "client.pem",
					key_pem = "client-key.pem",
					cn = "argus-agent",
				};
				tls_files.ensure();
				var socket = new OLLMrpc.Transport.TlsClient(host, port) {
					accept_any = true,
					tls_certificate = tls_files.certificate,
					timeout = 3
				};
				OLLMrpc.Transport.TlsClient? dialled = null;
				try {
					socket.open();
					dialled = socket;
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
				GLib.Idle.add(() => {
					if (generation != this.attempt_generation) {
						return false;
					}
					if (this.state != State.CONNECTING) {
						return false;
					}
					if (dialled == null) {
						this.schedule_retry(false);
						return false;
					}
					this.pending_tls_client = dialled;
					this.enter_state(State.CONNECTION_CHECK);
					return false;
				});
				return 0;
			});
		}

		private void on_connection_check()
		{
			var opened = this.pending_tls_client;
			if (opened == null) {
				this.schedule_retry(false);
				return;
			}
			var generation = this.attempt_generation;
			var newer = false;
			new GLib.Thread<int>("mgmt-hello", () => {
				bool accepted = false;
				bool retry = true;
				bool registration_rejected = false;
				string notice = "";
				OLLMrpc.Response? response = null;
				try {
					response = opened.call(new OLLMrpc.Request() {
						method = "RPC-Daemon.hello",
						args = OLLMrpc.args("iss", 1, "argus-agent", Argus.VERSION)
					});
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
				if (response != null &&
					response.error != null &&
					response.error.code == (int) OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED) {
					registration_rejected = true;
					retry = false;
					notice = "Not registered with the management server.";
				} else if (response != null && response.error != null) {
					retry = false;
					notice = response.error.message;
				} else if (response != null) {
					var daemon = new OLLMrpc.Daemon();
					daemon.version = response.retval.get_string();
					var order = daemon.compare(Argus.VERSION, 2);
					if (order < 0) {
						newer = true;
						retry = false;
						notice = "The server is " + daemon.version +
							". This client is " + Argus.VERSION + ".";
					} else {
						if (order > 0) {
							GLib.warning("This client is %s. The server is %s.",
								Argus.VERSION, daemon.version);
						}
						accepted = true;
						retry = false;
					}
				}
				GLib.Idle.add(() => {
					if (generation != this.attempt_generation) {
						return false;
					}
					if (this.state != State.CONNECTION_CHECK) {
						return false;
					}
					if (newer) {
						this.client_newer = true;
					}
					this.connect_attempt_until = 0;
					if (registration_rejected) {
						this.pending_tls_client = null;
						this.enter_dead(notice, true);
						return false;
					}
					if (accepted) {
						this.enter_connected(opened, true);
						return false;
					}
					this.pending_tls_client = null;
					if (notice != "") {
						this.failure_detail = notice;
					}
					if (retry) {
						this.schedule_retry(false);
					} else {
						this.enter_dead(notice != "" ? notice : this.failure_detail, false);
					}
					return false;
				});
				return 0;
			});
		}

		private void on_connected()
		{
			this.client_newer = false;
			Application.connection_down = false;
			this.app.status_notice = "";
			this.failure_detail = "";
			this.reconnect_at = 0;
			this.connect_attempt_until = 0;
			this.reconnect_until = 0;
			this.app.state_changed();
		}

		private void on_disconnected_dead()
		{
			this.pending_tls_client = null;
			this.tls_client = null;
			Application.connection_down = true;
			this.reconnect_at = 0;
			this.connect_attempt_until = 0;
			this.app.status_notice = this.failure_detail;
			this.app.state_changed();
		}

		private void enter_connected(OLLMrpc.Transport.TlsClient opened, bool watch)
		{
			this.client_newer = false;
			this.pending_tls_client = null;
			this.tls_client = opened;
			if (watch) {
				opened.closed.connect(() => {
					this.tls_client = null;
					this.schedule_retry(true);
				});
				opened.notification.connect(this.app.notification);
				opened.watch();
				GLib.debug("watching the server connection");
#if !LINUX
				this.app.send_inventory();
#endif
			}
			this.enter_state(State.CONNECTED);
#if LINUX
			var audit = new Monitoring.Audit();
			if (audit.scan() && audit.checks.length > 0) {
				try {
					var response = opened.call(new OLLMrpc.Request() {
						method = "MonitorCheck.sync",
						args = OLLMrpc.args("as", audit.checks)
					});
					if (response.error != null) {
						GLib.warning("Monitoring audit was not saved: %s", response.error.message);
					}
				} catch (GLib.Error e) {
					GLib.warning("Could not send monitoring audit: %s", e.message);
				}
			}
#endif
			this.pull_schedule();
		}

		/**
		 * Fetch and apply schedule changes on the current connection.
		 */
		internal void pull_schedule()
		{
			var opened = this.client();
			if (opened == null) {
				return;
			}
			var response = (OLLMrpc.Response?) null;
			try {
				response = opened.call(new OLLMrpc.Request() {
					method = "MonitorCheck.schedule",
					args = OLLMrpc.args("x", this.schedule_cutoff)
				});
			} catch (GLib.Error e) {
				GLib.warning("Could not pull the monitoring schedule: %s", e.message);
				return;
			}
			if (response.error != null) {
				GLib.warning("Monitoring schedule was not returned: %s", response.error.message);
				return;
			}
			if (response.retval.type() != GLib.Type.INVALID) {
				foreach (var row in (Gee.ArrayList<Argus.Shared.SQT.MonitorService>)
						response.retval.get_object()) {
					if (row.enabled == 0) {
						this.monitor_schedule.unset(row.check_name);
						continue;
					}
					this.monitor_schedule.set(row.check_name, row);
				}
			}
			this.schedule_cutoff = response.args.get(0).get_int64();
		}

		internal void schedule_retry(bool immediate)
		{
			this.client_newer = false;
			this.pending_tls_client = null;
			this.tls_client = null;
			if (immediate) {
				this.reconnect_at = GLib.get_monotonic_time();
			} else {
				this.reconnect_at = GLib.get_monotonic_time() + (int64) 5 * 1000 * 1000;
			}
			this.connect_attempt_until = 0;
			this.enter_state(State.DISCONNECTED_WILL_RETRY);
		}

		private void enter_dead(string detail, bool wipe_registration)
		{
			if (wipe_registration && this.app.client_db != null) {
				try {
					var rows = new Gee.ArrayList<Argus.Agent.SQT.Server>();
					var int_binds = new Gee.HashMap<string, int>();
					var text_binds = new Gee.HashMap<string, string>();
					Argus.Agent.SQT.Server.query(this.app.client_db).selectWhere(
						"WHERE deleted_dt = 0", int_binds, text_binds, rows);
					if (rows.size > 0) {
						var row = rows.get(0);
						row.data_dir = this.app.data_dir;
						row.load_certificates();
						row.remove(this.app.client_db);
					}
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
				GLib.debug("registration cleared");
			}
			this.failure_detail = detail;
			this.reconnect_until = 0;
			this.enter_state(State.DISCONNECTED_DEAD);
		}
	}
}