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
	 * link kept up. {@link attempt} dials. A failed dial waits
	 * {@link pause} seconds, then dials again. {@link greeted}
	 * is the hello daemon from the last {@link connect}.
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
		 * True while {@link attempt} is in flight.
		 */
		public bool dialing { get; private set; default = false; }
		/**
		 * The link painted by the window.
		 *
		 * ''connected'' follows {@link OLLMrpc.Client.Session.connected}.
		 * ''dialing'' is true only while a retry dial is in flight.
		 */
		public signal void state(bool connected, bool dialing);
		/**
		 * Daemon from the hello that followed the last
		 * successful {@link connect}.
		 *
		 * Empty until that hello returns a daemon.
		 */
		public OLLMrpc.Daemon greeted { get; set; default = new OLLMrpc.Daemon(); }
		private uint pause_id = 0;

		/**
		 * @param endpoint host and port for the management server
		 */
		public Session(string endpoint)
		{
			base(endpoint);
			// DEBUG: remove when docs/bugs/2026-12-19-ISSUE-controller-agent-list-rpc-timeout.md is closed.
			this.notification.connect((notif) => {
				if (notif.method != "event.agent") {
					return;
				}
				if (notif.args.size >= 1 && notif.args.get(0).holds(typeof(string))) {
					GLib.debug("action=%s fingerprint=%s",
						notif.action, notif.args.get(0).get_string());
					return;
				}
				GLib.debug("action=%s", notif.action);
			});
		}

		/**
		 * A finished library redial gives up here.
		 *
		 * The first drop dials at once. {@link attempt} sets
		 * {@link dialing} before it disconnects, so that call
		 * does not dial a second time.
		 */
		public override void disconnect()
		{
			var retry = this.watching && !this.dialing;
			base.disconnect();
			if (!retry) {
				return;
			}
			this.attempt.begin();
		}

		/**
		 * Open the link and store the hello daemon.
		 *
		 * The library hello does not hand the daemon back.
		 * This asks again and keeps it on {@link greeted}.
		 * Bootstrap and both windows drop their own copies
		 * of that second ask.
		 *
		 * @param hello_request the first hello
		 * @param boot ignored on this TCP session
		 * @return true when the library hello succeeded
		 */
		public override async bool connect(
			OLLMrpc.Request hello_request,
			OLLMrpc.ClientBoot? boot = null
		) {
			var opened = yield base.connect(hello_request, boot);
			if (!opened) {
				return false;
			}
			OLLMrpc.Response response;
			try {
				response = yield this.call(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				});
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return true;
			}
			if (response.error != null) {
				return true;
			}
			if (!response.retval.holds(typeof(OLLMrpc.Daemon))) {
				return true;
			}
			this.greeted = (OLLMrpc.Daemon) response.retval.get_object();
			return true;
		}

		/**
		 * Dial the management server again.
		 *
		 * The first drop, the Reconnect button, and the Android
		 * title press all call this. A dial already in flight
		 * stays in flight. A wait already scheduled is cancelled.
		 * {@link connect} stores {@link greeted}.
		 */
		public async void attempt()
		{
			if (this.dialing || !this.watching || this.connected) {
				return;
			}
			if (this.pause_id != 0) {
				GLib.Source.remove(this.pause_id);
				this.pause_id = 0;
			}
			this.dialing = true;
			this.state(false, true);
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
			this.dialing = false;
			if (!this.watching) {
				return;
			}
			if (opened) {
				this.state(true, false);
				return;
			}
			this.state(false, false);
			this.pause_id = GLib.Timeout.add_seconds((uint) this.pause, () => {
				this.pause_id = 0;
				this.attempt.begin();
				return false;
			});
		}
	}
}
