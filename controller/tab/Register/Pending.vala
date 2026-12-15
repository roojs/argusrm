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
	 * ''Offering.reject''. Stop bulk registration is shown
	 * here while provisional registration is open.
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
		 * Ends provisional registration.
		 *
		 * Shown on this tab only while bulk registration is open.
		 */
		public Gtk.Button stop_bulk;
		private Adw.ToastOverlay toasts;

		/**
		 * Build the tick list and action bar.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Pending(Argus.Controller.Window window)
		{
			Object(orientation: Gtk.Orientation.VERTICAL, spacing: 0);
			this.window = window;
			this.hexpand = true;
			this.vexpand = true;
			this.queue = new Argus.Controller.Tab.Pairing();
			var reject = new Gtk.Button.with_label("Reject");
			var accept = new Gtk.Button.with_label("Accept") {
				css_classes = { "suggested-action" }
			};
			this.queue.append(new Gtk.CenterBox() {
				hexpand = true,
				start_widget = reject,
				end_widget = accept
			});
			reject.clicked.connect(() => {
				this.decide(false);
			});
			accept.clicked.connect(() => {
				this.decide(true);
			});
			this.stop_bulk = new Gtk.Button.with_label("Stop bulk registration") {
				visible = false,
				halign = Gtk.Align.START,
				margin_top = 12,
				margin_start = 12,
				margin_end = 12,
				css_classes = { "destructive-action" }
			};
			this.stop_bulk.clicked.connect(() => {
				var rpc = this.window.app.rpc;
				if (rpc == null || !rpc.connected) {
					this.toasts.add_toast(new Adw.Toast(
						"The server connection is not open."));
					return;
				}
				rpc.call.begin(new OLLMrpc.Request() {
					method = "Offering.close",
					args = OLLMrpc.args("b", true)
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
					this.window.registration_relay.stop();
					this.queue.store.completion.clear();
					this.queue.clear();
					this.window.bulk_stamp++;
					this.window.register_page.bulk_on = false;
				});
			});
			this.toasts = new Adw.ToastOverlay() {
				hexpand = true,
				vexpand = true,
				child = this.queue
			};
			this.append(this.stop_bulk);
			this.append(this.toasts);
			this.window.app.rpc.notification.connect((notification) => {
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
				if (notification.action != "pending") {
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
				this.queue.add_machine(id, ip, name);
				if (notification.args.size > 3 && this.queue.store.items.size > 0) {
					this.queue.store.items.get(this.queue.store.items.size - 1).fingerprint =
							notification.args.get(3).get_string();
				}
				if (notification.args.size > 4 && this.queue.store.items.size > 0) {
					this.queue.store.items.get(this.queue.store.items.size - 1).again = 
							notification.args.get(4).get_boolean();
				}
			});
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
	}
}