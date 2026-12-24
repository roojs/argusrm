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

namespace Argus.Controller
{
	/**
	 * Management-server session for one controller window.
	 *
	 * Startup still constructs this with the same TLS flags as
	 * today. The window sets {@link watching} while it wants the
	 * link kept up. {@link attempt} dials up to three times.
	 * A failed dial waits {@link pause} seconds, then dials
	 * again. {@link link} is the reconnect state the window
	 * paints. {@link OLLMrpc.Client.Session.hello} is the hello
	 * daemon from the last {@link connect}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var session = new Argus.Controller.Session("tcp://10.0.0.8:9090");
	 * session.pause = 30;
	 * session.watching = true;
	 * session.attempt.begin();
	 * }}}
	 */
	public class Session : OLLMrpc.Client.TlsSession
	{
		/**
		 * Controller view of the management link.
		 *
		 * ''UP'' follows library {@link OLLMrpc.Client.Session.connected}.
		 * ''DIALING'' is one {@link Session.attempt} in flight.
		 * ''WAITING'' is the pause between those attempts.
		 * ''DOWN'' is give-up after three failed dials.
		 */
		public enum Link {
			UP,
			DIALING,
			WAITING,
			DOWN
		}

		/**
		 * True while the open window wants this session kept up.
		 *
		 * Set this false before {@link disconnect} when the
		 * window is leaving this server.
		 */
		public bool watching { get; set; default = false; }
		/**
		 * Seconds to wait after a failed dial.
		 *
		 * The desktop sets 30. Android sets 5.
		 */
		public int pause { get; set; default = 30; }
		/**
		 * Link painted by the window.
		 *
		 * Starts ''UP'' after a successful open. {@link attempt}
		 * moves it through ''DIALING'' and ''WAITING'', then
		 * ''DOWN'' after three failed dials.
		 */
		public Link link { get; private set; default = Link.UP; }
		/**
		 * Attempt number in the current run.
		 *
		 * Zero while {@link link} is ''UP''. {@link attempt}
		 * increments it. One run stops after three failed dials.
		 */
		public int try_n { get; private set; default = 0; }
		private uint pause_id = 0;
		/**
		 * Pool that runs the TLS send and blocking reply parse.
		 *
		 * The window thread starts ''send_head''. The wait itself runs here.
		 */
		private Dex.ThreadPoolScheduler pool;
		/**
		 * Serializes pool callbacks so two pool threads cannot parse the same socket.
		 */
		private GLib.Mutex rpc_mutex;

		/**
		 * @param endpoint host and port for the management server
		 */
		public Session(string endpoint)
		{
			base(endpoint);
			Dex.init();
			this.pool = new Dex.ThreadPoolScheduler();
			this.rpc_mutex = GLib.Mutex();
			// DEBUG: remove when docs/bugs/2026-12-19-ISSUE-controller-agent-list-rpc-timeout.md is closed.
			this.notification.connect(this.on_agent_notification);
		}

		/**
		 * Log one ''event.agent'' notification.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notif server notification
		 */
		private void on_agent_notification(OLLMrpc.Notification notif)
		{
			if (!GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_agent_notification(notif);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notif.method != "event.agent") {
				return;
			}
			if (notif.args.size >= 1 && notif.args.get(0).holds(typeof(string))) {
				GLib.debug("action=%s fingerprint=%s",
					notif.action, notif.args.get(0).get_string());
				return;
			}
			GLib.debug("action=%s", notif.action);
		}

		/**
		 * A finished library redial gives up here.
		 *
		 * The first drop dials at once. {@link attempt} sets
		 * {@link link} to ''DIALING'' before it disconnects, so
		 * that call does not dial a second time.
		 */
		public override void disconnect()
		{
			if (!this.pool.get_main_context().is_owner() &&
				GLib.MainContext.default().is_owner()) {
				this.pool.get_main_context().invoke(() => {
					this.disconnect();
					return false;
				});
				return;
			}
			var retry = this.watching && this.link != Link.DIALING &&
				this.link != Link.DOWN;
			base.disconnect();
			if (!retry) {
				return;
			}
			if (!GLib.MainContext.default().is_owner()) {
				GLib.MainContext.default().invoke(() => {
					this.attempt.begin();
					return false;
				});
				return;
			}
			this.attempt.begin();
		}

		/**
		 * Send one management call.
		 *
		 * A throw while the link is down sets {@link link} so
		 * notify can put the window in reconnect mode. The throw
		 * still reaches the store.
		 *
		 * The window thread starts this. The library wait runs on {@link pool}.
		 *
		 * @param request the controller call
		 * @return the server reply
		 */
		public override async OLLMrpc.Response call(
			OLLMrpc.Request request
		) throws GLib.Error {
			var on_pool = GLib.MainContext.get_thread_default() == this.pool.get_main_context();
			if (on_pool) {
				try {
					return yield base.call(request);
				} catch (GLib.Error e) {
					if (!this.connected) {
						if (this.link == Link.UP) {
							this.link = Link.WAITING;
						}
					}
					throw e;
				}
			}
			var done = new Gee.Promise<bool>();
			var reply = new OLLMrpc.Response();
			GLib.Error? fail = null;
			this.pool.push(() => {
				this.rpc_mutex.lock();
				this.pool.get_main_context().push_thread_default();
				var finished = false;
				this.call.begin(request, (obj, res) => {
					try {
						reply = this.call.end(res);
					} catch (GLib.Error e) {
						fail = e;
					}
					finished = true;
				});
				while (!finished) {
					this.pool.get_main_context().iteration(true);
				}
				this.pool.get_main_context().pop_thread_default();
				this.rpc_mutex.unlock();
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					done.set_value(true);
					return false;
				});
				hop.attach(GLib.MainContext.default());
			});
			yield done.future.wait_async();
			if (fail != null) {
				throw fail;
			}
			return reply;
		}

		/**
		 * Open the management TLS session.
		 *
		 * The window thread starts this. The hello wait runs on {@link pool}.
		 *
		 * @param hello_request first call after the socket opens
		 * @param boot optional local daemon boot, unused for the management TCP session
		 * @return true when hello succeeds
		 */
		public override async bool connect(
			OLLMrpc.Request hello_request,
			OLLMrpc.ClientBoot? boot = null
		) {
			var on_pool = GLib.MainContext.get_thread_default() == this.pool.get_main_context();
			if (on_pool) {
				return yield base.connect(hello_request, boot);
			}
			var done = new Gee.Promise<bool>();
			var opened = false;
			this.pool.push(() => {
				this.rpc_mutex.lock();
				this.pool.get_main_context().push_thread_default();
				var finished = false;
				this.connect.begin(hello_request, boot, (obj, res) => {
					opened = this.connect.end(res);
					finished = true;
				});
				while (!finished) {
					this.pool.get_main_context().iteration(true);
				}
				this.pool.get_main_context().pop_thread_default();
				this.rpc_mutex.unlock();
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					done.set_value(opened);
					return false;
				});
				hop.attach(GLib.MainContext.default());
			});
			try {
				return yield done.future.wait_async();
			} catch (GLib.Error e) {
				this.connect_error = e.message;
				return false;
			}
		}

		/**
		 * Send the next queued management request.
		 *
		 * The TLS wait runs on {@link pool}.
		 * The window thread returns to the main loop until the reply promise completes.
		 */
		protected override async void send_head()
		{
			var on_pool = GLib.MainContext.get_thread_default() == this.pool.get_main_context();
			GLib.debug("on_pool=%s pending=%u sending=%s",
				on_pool.to_string(), this.pending.size, this.sending.to_string());
			if (on_pool) {
				yield base.send_head();
				GLib.debug("pool send_head returned pending=%u", this.pending.size);
				return;
			}
			this.pool.push(() => {
				GLib.debug("pool wait start pending=%u", this.pending.size);
				this.rpc_mutex.lock();
				this.pool.get_main_context().push_thread_default();
				var finished = false;
				this.send_head.begin((obj, res) => {
					this.send_head.end(res);
					finished = true;
				});
				while (!finished) {
					this.pool.get_main_context().iteration(true);
				}
				this.pool.get_main_context().pop_thread_default();
				this.rpc_mutex.unlock();
				GLib.debug("pool wait finished pending=%u", this.pending.size);
			});
		}

		/**
		 * Dial the management server again.
		 *
		 * The first drop, the Reconnect button, and the Android
		 * title press all call this. A dial already in flight
		 * stays in flight. A wait already scheduled is cancelled.
		 * {@link connect} stores {@link OLLMrpc.Client.Session.hello}.
		 */
		public async void attempt()
		{
			if (this.link == Link.DIALING || !this.watching || this.connected) {
				return;
			}
			if (this.pause_id != 0) {
				GLib.Source.remove(this.pause_id);
				this.pause_id = 0;
			}
			if (this.link == Link.DOWN) {
				this.try_n = 0;
			}
			this.try_n++;
			this.link = Link.DIALING;
			this.disconnect();
			var opened = false;
			try {
				opened = yield this.connect(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				});
			} catch (GLib.Error e) {
#if ANDROID
				GLib.warning("management reconnect failed %s %s",
					this.socket_path,
					this.connect_error != "" ? this.connect_error : e.message);
#else
				GLib.debug("%s", e.message);
#endif
			}
			if (!this.watching) {
				return;
			}
			if (opened) {
				this.try_n = 0;
				this.link = Link.UP;
				return;
			}
			if (this.try_n >= 3) {
				this.link = Link.DOWN;
				return;
			}
			this.link = Link.WAITING;
			this.pause_id = GLib.Timeout.add_seconds((uint) this.pause, () => {
				this.pause_id = 0;
				this.attempt.begin();
				return false;
			});
		}
	}
}
