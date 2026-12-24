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

namespace Argus.Controller.Tab.Register
{
	/**
	 * Machines waiting for registration approval.
	 *
	 * {@link Argus.Controller.Tab.Pairing} and
	 * {@link Argus.Controller.Store.Pairing} back the list.
	 * Accept and Reject call ''Offering.accept'' and
	 * ''Offering.reject''. On a wide window Search and
	 * Select all sit under the page switcher. Auto accept,
	 * Reject, and Accept sit on the bottom row. On a narrow
	 * window Reject and Accept sit under the list, and
	 * Select all shares the Auto accept row. Auto accept on hides Reject,
	 * Accept, Search, and Select all. The X on Bulk
	 * Registration closes the desk.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Register.Pending(window);
	 * }}}
	 */
	public class Pending : Gtk.Box
	{
		private Argus.Controller.Window window;
		/**
		 * Tick list and {@link Argus.Controller.Store.Pairing}.
		 */
		public Argus.Controller.Tab.Pairing queue { get; private set; }
		/**
		 * Auto accept for this open bulk registration.
		 *
		 * The server stores the value. Hidden while bulk
		 * registration is stopped.
		 */
		public Gtk.CheckButton auto_accept;
		private Gtk.Button reject;
		private Gtk.Button accept;
		private Gtk.Widget manual;
		/**
		 * True while the tick is being set from the server.
		 *
		 * The toggled handler returns without calling
		 * ''Offering.auto_accept''.
		 */
		public bool painting_auto = false;
		private Adw.ToastOverlay toasts;

		/**
		 * Build the tick list and action bar.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Pending(Argus.Controller.Window window)
		{
			Object(orientation: Gtk.Orientation.VERTICAL, spacing: 3);
			this.window = window;
			this.hexpand = true;
			this.vexpand = true;
			this.reject = new Gtk.Button.with_label("Reject");
			this.accept = new Gtk.Button.with_label("Accept") {
				css_classes = { "suggested-action" }
			};
			this.reject.clicked.connect(() => {
				this.decide(false);
			});
			this.accept.clicked.connect(() => {
				this.decide(true);
			});
			this.auto_accept = new Gtk.CheckButton.with_label("Auto accept") {
				visible = false
			};
			this.toasts = new Adw.ToastOverlay() {
				hexpand = true,
				vexpand = true
			};
			if (window.is_narrow) {
				this.queue = new Argus.Controller.Tab.Pairing(this.window);
				this.queue.margin_top = 0;
				this.toasts.child = this.queue;
				var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
					margin_top = 12,
					margin_start = 12,
					margin_end = 12
				};
				bar.append(this.auto_accept);
				bar.append(this.queue.select_all);
				var bottom = new Gtk.CenterBox() {
					hexpand = true,
					start_widget = this.reject,
					end_widget = this.accept
				};
				this.manual = bottom;
				this.queue.append(bottom);
				this.queue.tools.visible = false;
				this.append(bar);
				this.append(this.toasts);
			} else {
				this.queue = new Argus.Controller.Tab.Pairing(this.window, false);
				this.toasts.child = this.queue;
				var search_row = this.queue.tools;
				search_row.margin_start = 12;
				search_row.margin_end = 12;
				var bottom = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
					margin_start = 12,
					margin_end = 12,
					margin_top = 12,
					margin_bottom = 12,
					css_classes = { "registration-footer" }
				};
				bottom.append(this.auto_accept);
				var decide = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
					halign = Gtk.Align.END,
					hexpand = true
				};
				decide.append(this.reject);
				decide.append(this.accept);
				this.manual = decide;
				bottom.append(decide);
				this.append(search_row);
				this.append(this.toasts);
				this.append(bottom);
			}
			this.auto_accept.toggled.connect(() => {
				if (this.painting_auto) {
					return;
				}
				this.on_auto_accept.begin(this.auto_accept.active);
			});
			this.auto_accept.notify.connect((pspec) => {
				if (pspec.name != "visible" && pspec.name != "active") {
					return;
				}
				var show = !this.auto_accept.visible || !this.auto_accept.active;
				this.reject.visible = show;
				this.accept.visible = show;
				this.manual.visible = show;
				this.queue.search.visible = show && !this.window.is_narrow;
				this.queue.select_all.visible = show;
				this.queue.tools.visible = show && !this.window.is_narrow;
			});
			this.window.app.rpc.notification.connect(this.on_pair_notification);
		}

		/**
		 * Apply one pair or agent notification to the pending queue.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_pair_notification(OLLMrpc.Notification notification)
		{
			var live = this.window.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_pair_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			if (notification.method == "event.pair" &&
				notification.action == "closed") {
				if (!this.window.register_page.bulk_on) {
					return;
				}
				this.window.registration_relay.stop();
				this.window.bulk_stamp++;
				this.queue.store.completion.clear();
				this.queue.clear();
				this.window.register_page.bulk_on = false;
				return;
			}
			if (notification.method == "event.agent" &&
				notification.action == "connected" &&
				notification.args.size >= 1) {
				var fp = notification.args.get(0).get_string();
				var row_at = 0;
				while (row_at < this.queue.store.items.size) {
					if (this.queue.store.items.get(row_at).fingerprint != fp) {
						row_at++;
						continue;
					}
					var pending_id = (int) this.queue.store.items.get(row_at).id;
					this.queue.store.completion.unset(pending_id);
					this.queue.store.drop(pending_id);
				}
				return;
			}
			if (notification.method != "event.pair") {
				return;
			}
			if ((notification.action == "stalled" ||
				notification.action == "resumed") &&
				notification.args.size >= 1) {
				var fp = notification.args.get(0).get_string();
				var status = "failed";
				if (notification.action == "resumed") {
					status = "pending agent completion";
				}
				for (var row_at = 0; row_at < this.queue.store.items.size; row_at++) {
					if (this.queue.store.items.get(row_at).fingerprint != fp) {
						continue;
					}
					var pending_id = (int) this.queue.store.items.get(row_at).id;
					this.queue.store.completion.set(pending_id, status);
					this.queue.store.picked.unset(pending_id);
					this.queue.store.items_changed((uint) row_at, 1, 1);
				}
				return;
			}
			if (notification.action == "auto") {
				if (notification.args.size < 1) {
					return;
				}
				this.show_auto(notification.args.get(0).get_boolean());
				return;
			}
			if (notification.action != "pending" &&
				notification.action != "completing") {
				return;
			}
			if (notification.args.size < 2) {
				return;
			}
			var id = (int64) notification.args.get(0).get_int();
			var ip = notification.args.get(1).get_string();
			var name = "";
			if (notification.args.size > 2) {
				name = notification.args.get(2).get_string();
			}
			if (notification.action == "completing") {
				this.queue.store.completion.set((int) id,
					"pending agent completion");
			}
			this.queue.add_machine(id, ip, name);
			if (notification.args.size > 3 && this.queue.store.items.size > 0) {
				this.queue.store.items.get(this.queue.store.items.size - 1).fingerprint =
						notification.args.get(3).get_string();
			}
			if (notification.args.size > 4 && this.queue.store.items.size > 0) {
				this.queue.store.items.get(this.queue.store.items.size - 1).again = 
						notification.args.get(4).get_boolean();
			}
		}

		/**
		 * Accept or reject the ticked rows.
		 *
		 * @param accept true for ''Offering.accept''
		 */
		private void decide(bool accept)
		{
			if (this.queue.store.picked.size < 1) {
				return;
			}
			var rpc = this.window.app.rpc;
			if (rpc == null || !rpc.connected) {
				return;
			}
			var ids = this.queue.store.picked.keys.to_array();
			var method = accept ? "Offering.accept" : "Offering.reject";
			rpc.call.begin(new OLLMrpc.Request() {
				method = method,
				args = OLLMrpc.args("ai", ids, ids.length)
			}, (obj, res) => {
				OLLMrpc.Response response;
				try {
					response = rpc.call.end(res);
				} catch (GLib.Error e) {
					this.toasts.add_toast(new Adw.Toast(e.message));
					return;
				}
				if (response.error != null) {
					this.toasts.add_toast(new Adw.Toast(response.error.message));
					return;
				}
				for (var i = 0; i < ids.length; i++) {
					if (!accept) {
						this.queue.store.drop((int64) ids[i]);
						continue;
					}
					var pending_id = (int) ids[i];
					var ip = "";
					var name = "";
					var fingerprint = "";
					var again = false;
					for (var row_at = 0; row_at < this.queue.store.items.size; row_at++) {
						var row = this.queue.store.items.get(row_at);
						if ((int) row.id != pending_id) {
							continue;
						}
						ip = row.ip;
						name = row.hostname;
						fingerprint = row.fingerprint;
						again = row.again;
						break;
					}
					this.queue.store.completion.set(pending_id,
						"pending agent completion");
					this.queue.store.drop((int64) pending_id);
					this.queue.add_machine((int64) pending_id, ip, name);
					var last = this.queue.store.items.size - 1;
					if (last < 0) {
						continue;
					}
					this.queue.store.items.get(last).fingerprint = fingerprint;
					this.queue.store.items.get(last).again = again;
				}
			});
		}

		/**
		 * Ask the server to set auto accept.
		 *
		 * Yields ''Offering.auto_accept''. A failure toasts
		 * and puts the tick back. The reply is copied onto
		 * the tick and the dashboard caption.
		 *
		 * @param want true to accept enrolls that arrive after this
		 */
		private async void on_auto_accept(bool want)
		{
			var rpc = this.window.app.rpc;
			if (rpc == null || !rpc.connected) {
				this.toasts.add_toast(new Adw.Toast(
					"The server connection is not open."));
				this.show_auto(!want);
				return;
			}
			var ask = new OLLMrpc.Request();
			ask.method = "Offering.auto_accept";
			ask.args = OLLMrpc.args("b", want);
			OLLMrpc.Response response;
			try {
				response = yield rpc.call(ask);
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast(e.message));
				this.show_auto(!want);
				return;
			}
			if (response.error != null) {
				this.toasts.add_toast(new Adw.Toast(response.error.message));
				this.show_auto(!want);
				return;
			}
			this.show_auto(response.retval.get_boolean());
		}

		/**
		 * Copy auto accept onto the tick and the dashboard.
		 *
		 * Does not call the server. {@link on_auto_accept},
		 * ''event.pair'' action ''auto'', and
		 * ''Offering.is_auto_accept'' use this.
		 *
		 * @param on true when the server flag is on
		 */
		public void show_auto(bool on)
		{
			this.painting_auto = true;
			this.auto_accept.active = on;
			this.painting_auto = false;
			this.window.dashboard.bulk_label.label =
				"Bulk registration active";
			if (on) {
				this.window.dashboard.bulk_label.label =
					"Bulk registration open (auto accept on)";
			}
		}

		/**
		 * Close bulk registration.
		 *
		 * A waiting row ignores a click. Holding closes.
		 * An empty queue closes on a click. Yields
		 * ''Offering.close''.
		 *
		 * @param held true when the X was held
		 */
		public async void stop(bool held)
		{
			if (this.queue.store.get_n_items() > 0 && !held) {
				this.toasts.add_toast(new Adw.Toast(
					"Press and hold to stop bulk registration."));
				return;
			}
			var rpc = this.window.app.rpc;
			if (rpc == null || !rpc.connected) {
				this.toasts.add_toast(new Adw.Toast(
					"The server connection is not open."));
				return;
			}
			var ask = new OLLMrpc.Request();
			ask.method = "Offering.close";
			ask.args = OLLMrpc.args("b", true);
			OLLMrpc.Response response;
			try {
				response = yield rpc.call(ask);
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast(e.message));
				return;
			}
			if (response.error != null) {
				this.toasts.add_toast(new Adw.Toast(response.error.message));
				return;
			}
			this.window.registration_relay.stop();
			this.queue.store.completion.clear();
			this.queue.clear();
			this.window.bulk_stamp++;
			this.window.register_page.bulk_on = false;
		}
	}
}