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
	 * Registered agents and controllers.
	 *
	 * A {@link Gtk.ColumnView} over
	 * {@link Argus.Controller.Store.Agent}.
	 * Agent and Controller open the six-digit window.
	 * Start bulk registration sits on the page switcher.
	 * A wide window keeps search on the button row. A narrow
	 * window puts search behind a button on that row. That
	 * button shows the search line and focuses it.
	 * The remove column uses click and hold. Other machines
	 * remove at once. This controller asks first.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Register.Current(window);
	 * }}}
	 */
	public class Current : Argus.Controller.Tab.Base
	{
		public Argus.Controller.Window window;
		private Argus.Controller.Store.Agent store;
		private Gtk.Stack body;
		/**
		 * Opens the six-digit window for one agent.
		 */
		public Gtk.Button agent_registration;
		/**
		 * Opens the six-digit window for one controller.
		 */
		public Gtk.Button controller_registration;
		/**
		 * Starts provisional registration for agents.
		 *
		 * Shown on the page switcher while that registration
		 * is stopped and the queue is empty.
		 */
		public Gtk.Button bulk_registration;

		/**
		 * Build the list and the registration buttons.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Current(Argus.Controller.Window window)
		{
			base("agent", "display-name");
			this.core_columns = { "display-name", "display-kind", "connected", "remove" };
			this.window = window;
			this.store = new Argus.Controller.Store.Agent(window.app);
			var removing_label = new Gtk.Label("Removing") {
				visible = false
			};
			var remove_queue = new Gee.ArrayList<int>();
			this.agent_registration = new Gtk.Button() {
				child = new Adw.ButtonContent() {
					icon_name = "list-add-symbolic",
					label = "Agent"
				},
				tooltip_text = "Register one agent"
			};
			this.controller_registration = new Gtk.Button() {
				child = new Adw.ButtonContent() {
					icon_name = "list-add-symbolic",
					label = "Controller"
				},
				tooltip_text = "Register one controller"
			};
			this.bulk_registration = new Gtk.Button.with_label("Start bulk registration") {
				tooltip_text = "Register agents without a PIN"
			};
			this.agent_registration.clicked.connect(() => {
				if (this.store.busy) {
					return;
				}
				this.activate_action("win.register", null);
			});
			this.controller_registration.clicked.connect(() => {
				if (this.store.busy) {
					return;
				}
				this.activate_action("win.register", null);
			});
			this.bulk_registration.clicked.connect(() => {
				this.on_bulk_registration_clicked.begin();
			});
			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search",
				hexpand = true
			};
			var filter = new Gtk.CustomFilter((item) => {
				var text = search.text.down().strip();
				if (text == "") {
					return true;
				}
				var row = (Argus.Shared.Agent) item;
				if (row.display_name.down().contains(text)) {
					return true;
				}
				if (row.ip.down().contains(text)) {
					return true;
				}
				return row.username.down().contains(text);
			});
			search.search_changed.connect(() => {
				filter.changed(Gtk.FilterChange.DIFFERENT);
			});
			this.column_grid(new Gtk.FilterListModel(this.store, filter), true);
			if (window.server.pem_client_certificate != "") {
				try {
					var cert = new GLib.TlsCertificate.from_pem(
						window.server.pem_client_certificate,
						window.server.pem_client_certificate.length);
					var mine = GLib.Checksum.compute_for_data(
						GLib.ChecksumType.SHA256, cert.certificate.data);
					this.grid.set_data("argus-controller-fingerprint", mine);
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
			}
			this.remove_confirmed.connect((obj) => {
				var row = obj as Argus.Shared.Agent;
				if (row == null || this.store.busy || removing_label.visible) {
					return;
				}
				var mine = this.grid.get_data<string>(
					"argus-controller-fingerprint");
				var self_remove = mine != null && mine != "" &&
					row.fingerprint == mine;
				if (!self_remove) {
					remove_queue.clear();
					remove_queue.add((int) row.id);
					removing_label.visible = true;
					this.store.remove(remove_queue.get(0));
					return;
				}
				var name = row.display_name;
				var confirm = new Adw.AlertDialog(
					"Remove " + name,
					name + "\nThis removes this controller from the server.");
				confirm.add_response("cancel", "Cancel");
				confirm.add_response("remove", "Remove");
				confirm.set_response_appearance(
					"remove", Adw.ResponseAppearance.DESTRUCTIVE);
				confirm.set_default_response("cancel");
				confirm.set_close_response("cancel");
				confirm.response.connect((response) => {
					if (response != "remove") {
						return;
					}
					remove_queue.clear();
					remove_queue.add((int) row.id);
					removing_label.visible = true;
					this.store.remove(remove_queue.get(0));
				});
				confirm.present(this);
			});
			var empty = new Adw.StatusPage() {
				title = "No machines",
				description = "Register a machine to see it here.",
				icon_name = "computer-symbolic",
				vexpand = true
			};
			this.body = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.NONE
			};
			this.body.add_named(this.overlay, "list");
			this.body.add_named(empty, "empty");
			this.body.visible_child_name = "empty";
			var toolbar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 12,
				margin_bottom = 12,
				margin_start = 12,
				margin_end = 12
			};
			toolbar.append(removing_label);
			if (window.is_narrow) {
				toolbar.spacing = 6;
				var search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search"
				};
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					margin_start = 12,
					margin_end = 12,
					margin_bottom = 12,
					hexpand = true,
					visible = false
				};
				search_bar.append(search);
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
				toolbar.append(search_toggle);
				toolbar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					hexpand = true
				});
				toolbar.append(this.agent_registration);
				toolbar.append(this.controller_registration);
				this.content.append(toolbar);
				this.content.append(search_bar);
			} else {
				toolbar.append(search);
				toolbar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					hexpand = true
				});
				toolbar.append(this.agent_registration);
				toolbar.append(this.controller_registration);
				this.content.append(toolbar);
			}
			this.content.append(this.body);
			this.store.notify["empty"].connect(() => {
				if (this.store.empty) {
					this.body.visible_child_name = "empty";
					return;
				}
				this.body.visible_child_name = "list";
			});
			this.store.failed.connect((heading, message) => {
				remove_queue.clear();
				removing_label.visible = false;
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.store.removed.connect(() => {
				if (remove_queue.size < 1) {
					return;
				}
				remove_queue.remove_at(0);
				if (remove_queue.size > 0) {
					this.store.remove(remove_queue.get(0));
					return;
				}
				removing_label.visible = false;
				this.toasts.add_toast(new Adw.Toast("Removed"));
				this.store.load();
			});
			this.window.app.rpc.notification.connect(this.on_agent_notification);
			this.map.connect(() => {
				if (this.store.busy) {
					return;
				}
				if (!this.dirty && this.store.items.size > 0) {
					return;
				}
				this.dirty = false;
				this.store.load();
			});
		}

		/**
		 * Reload current agents after ''event.agent'' or pair done.
		 *
		 * A pool delivery is relayed onto the window thread first.
		 *
		 * @param notification server notification
		 */
		private void on_agent_notification(OLLMrpc.Notification notification)
		{
			var live = this.window.app.rpc as Argus.Controller.Session;
			if (live != null && !GLib.MainContext.default().is_owner()) {
				var hop = new GLib.IdleSource();
				hop.set_callback(() => {
					this.on_agent_notification(notification);
					return false;
				});
				hop.attach(GLib.MainContext.default());
				return;
			}
			var refresh = notification.method == "event.agent";
			if (notification.method == "event.pair" && notification.action == "done") {
				refresh = true;
			}
			if (!refresh) {
				return;
			}
			if (!this.get_mapped()) {
				this.dirty = true;
				return;
			}
			if (this.store.busy) {
				this.dirty = true;
				return;
			}
			this.dirty = false;
			this.store.load();
		}

		/**
		 * Bulk registration was clicked.
		 *
		 * Yields ''Offering.has_argusrm_dns'', warns when
		 * that answer is no, then yields ''Offering.open''.
		 * A no does not stop registration starting.
		 */
		private async void on_bulk_registration_clicked()
		{
			var rpc = this.window.app.rpc;
			if (rpc == null || !rpc.connected) {
				this.toasts.add_toast(new Adw.Toast(
					"The server connection is not open."));
				return;
			}
			this.bulk_registration.sensitive = false;
			this.agent_registration.sensitive = false;
			this.controller_registration.sensitive = false;
			var ask = new OLLMrpc.Request();
			ask.method = "Offering.has_argusrm_dns";
			OLLMrpc.Response ready;
			try {
				ready = yield rpc.call(ask);
			} catch (GLib.Error e) {
				this.bulk_registration.sensitive = true;
				this.agent_registration.sensitive = true;
				this.controller_registration.sensitive = true;
				this.toasts.add_toast(new Adw.Toast(
					"The server connection dropped."));
				return;
			}
			if (!ready.retval.get_boolean()) {
				var missing = new Argus.Shared.Notice(
					"Blind registration will not be accepted",
					"Blind bulk registration will not work " +
					"unless argusrm-server.lan is set up on the " +
					"gateway and points at this machine.");
				missing.add_response("ok", "OK");
				missing.present(this.window);
			}
			var open = new OLLMrpc.Request();
			open.method = "Offering.open";
			open.args = OLLMrpc.args("b", true);
			OLLMrpc.Response opened;
			try {
				opened = yield rpc.call(open);
			} catch (GLib.Error e) {
				this.bulk_registration.sensitive = true;
				this.agent_registration.sensitive = true;
				this.controller_registration.sensitive = true;
				this.toasts.add_toast(new Adw.Toast(
					"The server connection dropped."));
				return;
			}
			if (opened.error == null) {
				this.window.registration_relay.start_relay(
					(string[]) opened.retval, true);
				this.bulk_registration.sensitive = true;
				this.agent_registration.sensitive = true;
				this.controller_registration.sensitive = true;
				this.window.bulk_stamp++;
				this.window.register_page.bulk_on = true;
				this.window.register_page.focus_pending();
				return;
			}
			this.bulk_registration.sensitive = true;
			this.agent_registration.sensitive = true;
			this.controller_registration.sensitive = true;
			var message =
				"This connection cannot open bulk registration.";
			if (opened.error.message ==
				"registration socket did not bind") {
				message = "The registration port on this " +
					"machine did not open.";
			}
			this.toasts.add_toast(new Adw.Toast(message));
		}
	}
}