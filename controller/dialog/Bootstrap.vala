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

namespace Argus.Controller.Dialog
{
	/**
	 * Startup window for saved server connections.
	 *
	 * With saved servers the page is ''Connecting'' and a timer.
	 * The first saved server is tried, then the next, until one
	 * answers and opens {@link Window}. Buttons wait until every
	 * saved server has failed. With no saved server, or when
	 * adding one, {@link Argus.Shared.RegisterWindow} is already
	 * looking for a management server. That hunt is the only
	 * window. A saved server uses the heading ''Add a connection''.
	 * No saved server uses ''Not registered''.
	 * ''Connect to Argus RM server on this machine''
	 * on Linux runs the Polkit certificate command. Pass ''add''
	 * to open that hunt for another server. Pass a saved name to
	 * open that server and replace the window on screen.
	 * The dialog presents itself when it has a page to show.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var bootstrap = new Argus.Controller.Dialog.Bootstrap(app);
	 * }}}
	 */
	public class Bootstrap : Adw.Dialog
	{
		public Application app;
		public bool opened = false;
		private Gtk.Label heading;
		private Gtk.Label body;
		private Gtk.Label seconds;
		private Gtk.Box actions;
		private Gee.ArrayList<Argus.Controller.SQT.Server> servers {
			get; set; default = new Gee.ArrayList<Argus.Controller.SQT.Server>();
		}
		private Gee.ArrayList<Argus.Controller.SQT.Server> reached {
			get; set; default = new Gee.ArrayList<Argus.Controller.SQT.Server>();
		}
		private Gee.HashMap<string, string> answered {
			get; set; default = new Gee.HashMap<string, string>();
		}
		private int next = 0;
		private int address_index = 0;
		private int generation = 0;
		private bool running = true;
		private int64 connect_mark = 0;
		private uint connect_clock_id = 0;
		private string version_failure = "";
		private string cert_failure = "";
		private uint connect_retry_id = 0;
		private bool registration_dialog_open = false;
		/**
		 * Saved server to open. Empty checks every saved server.
		 *
		 * ''add'' is not stored here. That request sets {@link adding}.
		 */
		public string prefer = "";
		/**
		 * Tab key to open after this dialog opens the window.
		 *
		 * Empty leaves the first place. A companies overview tap
		 * sets ''company-dashboard'', ''monitoring'', or
		 * ''registration''.
		 */
		public string open_after = "";
		/**
		 * Monitoring status when {@link open_after} is ''monitoring''.
		 */
		public Argus.Shared.Monitoring.CheckStatus status {
			get; set; default = Argus.Shared.Monitoring.CheckStatus.CRITICAL;
		}
		/**
		 * Saved company the current probe pass is trying.
		 *
		 * Set in {@link probe} for the row whose address is being dialed.
		 */
		private Argus.Controller.SQT.Server? attempting = null;
		/**
		 * True when Settings asked to register another server.
		 *
		 * The saved rows stay loaded so registration can append one.
		 * The probe does not run until that registration finishes.
		 */
		public bool adding = false;
		/**
		 * True after disconnect, before a server is chosen.
		 *
		 * One answering server stays on the choice page. The
		 * window does not open until that choice is clicked.
		 */
		public bool choose = false;
		/**
		 * Window this dialog returns to.
		 *
		 * Null presents on the desktop. Set before {@link check}.
		 */
		private Gtk.Widget? follow = null;
		/**
		 * True once this dialog has been presented.
		 */
		private bool on_screen = false;
		/**
		 * True after the constructor has finished {@link check}.
		 *
		 * Pages opened during that first check wait to be presented
		 * at the end of the constructor.
		 */
		private bool ready = false;

		/**
		 * Create the check window and start {@link check}.
		 *
		 * The dialog is presented here unless the hunt window is
		 * already up. A later page presents it then.
		 *
		 * @param app the controller process
		 * @param prefer saved server name, ''add'', ''choose'', or empty
		 * @param follow window under this dialog, or null for the desktop
		 */
		public Bootstrap(Application app, string prefer = "", Gtk.Widget? follow = null)
		{
			this.app = app;
			this.prefer = prefer;
			this.follow = follow;
			if (prefer == "add") {
				this.adding = true;
				this.prefer = "";
			}
			if (prefer == "choose") {
				this.choose = true;
				this.prefer = "";
			}
			this.title = "Argus RM Controller " + Argus.VERSION;
			this.set_content_height(280);
			this.set_content_width(480);

			var content = new Gtk.Box(Gtk.Orientation.VERTICAL, 0);
			var header = new Adw.HeaderBar() {
				show_start_title_buttons = false,
				show_end_title_buttons = false
			};
			var close_button = new Gtk.Button.from_icon_name("window-close-symbolic") {
				tooltip_text = "Close",
				css_classes = {"flat"}
			};
			close_button.clicked.connect(() => {
				this.request_close();
			});
			header.pack_end(close_button);
			content.append(header);

			var body_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				margin_top = 24,
				margin_bottom = 24,
				margin_start = 24,
				margin_end = 24,
				valign = Gtk.Align.CENTER,
				vexpand = true
			};
			this.heading = new Gtk.Label("Connecting") {
				wrap = true,
				xalign = 0.5f,
				justify = Gtk.Justification.CENTER,
				css_classes = {"title-2"}
			};
			this.body = new Gtk.Label("") {
				wrap = true,
				xalign = 0.5f,
				justify = Gtk.Justification.CENTER,
				visible = false,
				css_classes = {"dim-label"}
			};
			this.actions = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				halign = Gtk.Align.CENTER,
				margin_top = 12,
				visible = false
			};
			body_box.append(this.heading);
			body_box.append(this.body);
			this.seconds = new Gtk.Label("0") {
				visible = false,
				css_classes = { "title-1" }
			};
			body_box.append(this.seconds);
			body_box.append(this.actions);
			content.append(body_box);
			this.set_child(content);
#if ANDROID
			this.can_close = false;
			this.close_attempt.connect(() => {
				this.request_close();
			});
#endif
			this.closed.connect(() => {
				this.on_screen = false;
				this.running = false;
				if (this.connect_clock_id != 0) {
					GLib.Source.remove(this.connect_clock_id);
					this.connect_clock_id = 0;
				}
				if (this.opened || this.app.running_window
					|| this.registration_dialog_open) {
					return;
				}
				this.app.quit();
			});
			this.check();
			this.ready = true;
			if (this.registration_dialog_open || this.on_screen) {
				return;
			}
			this.present(this.follow);
			this.on_screen = true;
		}

		internal void request_close()
		{
			this.can_close = true;
#if ANDROID
			this.force_close();
#else
			this.close();
#endif
		}

		/**
		 * Load saved servers from SQLite and try each address.
		 *
		 * An empty list opens the registration hunt.
		 * An unreadable store offers retry and registration.
		 */
		private void check()
		{
			this.generation++;
			var ticket = this.generation;
			this.servers.clear();
			this.reached.clear();
			this.answered.clear();
			this.next = 0;
			this.address_index = 0;
			this.attempting = null;
			if (this.connect_retry_id != 0) {
				GLib.Source.remove(this.connect_retry_id);
				this.connect_retry_id = 0;
			}
			this.version_failure = "";
			this.cert_failure = "";
			try {
				var store = new Argus.Controller.Store.Server(this.app);
				this.servers = store.list();
			} catch (GLib.Error e) {
#if ANDROID
				this.page("Could not connect", e.message,
					{ "Retry", "Add new Management server" }, { "retry", "remote" });
#else
				this.page("Could not connect", e.message,
					{ "Retry", "Register on this machine" }, { "retry", "register" });
#endif
				return;
			}
			var with_pem = new Gee.ArrayList<Argus.Controller.SQT.Server>();
			foreach (var row in this.servers) {
				if (row.has_certificate) {
					with_pem.add(row);
				}
			}
			this.servers = with_pem;
			if (this.adding) {
				this.connect_remote();
				return;
			}
			if (this.servers.size < 1 && this.app.setup.open_unconfigured(this)) {
				return;
			}
			if (this.servers.size < 1) {
				this.page("Not registered",
					"Open the sample company, or look for a management server.",
					{ "Demo Mode", "Add a connection" },
					{ "demo", "remote" });
				return;
			}
			this.show_connecting(this.connect_progress_label());
			this.probe(ticket);
		}

		/**
		 * Body text under ''Connecting'' for the current attempt.
		 */
		private string connect_progress_label(string detail = "")
		{
			return detail;
		}

		/**
		 * Stop an in-flight probe so the user can pick another action.
		 */
		private void cancel_probe()
		{
			this.generation++;
			this.opened = false;
			if (this.connect_retry_id != 0) {
				GLib.Source.remove(this.connect_retry_id);
				this.connect_retry_id = 0;
			}
		}

		/**
		 * Update the connecting page without cancelling a pending retry.
		 *
		 * @param body dim text under the heading
		 */
		private void show_connecting(string body)
		{
			if (this.ready && !this.on_screen) {
				this.present(this.follow);
				this.on_screen = true;
			}
			this.heading.label = "Connecting";
			this.body.label = body;
			this.body.visible = body != "";
			var child = this.actions.get_first_child();
			while (child != null) {
				var next = child.get_next_sibling();
				this.actions.remove(child);
				child = next;
			}
			this.actions.visible = false;
			this.seconds.visible = true;
			this.connect_mark = GLib.get_monotonic_time();
			this.seconds.label = "0";
			if (this.connect_clock_id == 0) {
				this.connect_clock_id = GLib.Timeout.add_seconds(1, () => {
					var elapsed = (GLib.get_monotonic_time() - this.connect_mark) /
						1000000;
					this.seconds.label = elapsed.to_string();
					return true;
				});
			}
		}

		/**
		 * One TCP probe failed; advance the attempt or show ''Could not connect''.
		 *
		 * @param ticket {@link check} generation that started this attempt
		 */
		private void connect_try_failed(int ticket)
		{
			if (ticket != this.generation || !this.running || this.opened) {
				return;
			}
			this.probe(ticket);
		}

		/**
		 * No saved address answered.
		 */
		private void connect_give_up()
		{
			var body = "None of the saved management servers answered.";
			if (this.attempting != null &&
				(this.prefer != "" || this.servers.size == 1)) {
				body = this.attempting.title + " did not answer on port " +
					this.attempting.port.to_string() + ".";
			}
			if (this.cert_failure != "") {
				body = this.cert_failure;
			}
			if (this.attempting != null) {
				this.page("Could not connect", body,
					{ "Demo Mode", "Remove saved company", "Retry", "Add new Management server" },
					{ "demo", "local", "retry", "remote" });
				return;
			}
			this.page("Could not connect", body,
				{ "Demo Mode", "Retry", "Add new Management server" },
				{ "demo", "retry", "remote" });
		}

		/**
		 * Try the next saved address, then show the result.
		 *
		 * @param ticket {@link check} generation that started this attempt
		 */
		private void probe(int ticket)
		{
			if (ticket != this.generation || !this.running) {
				return;
			}
			while (this.next < this.servers.size) {
				var row = this.servers.get(this.next);
				if (this.prefer != "" && row.name != this.prefer) {
					this.next++;
					this.address_index = 0;
					continue;
				}
				if (!row.has_certificate) {
					this.next++;
					this.address_index = 0;
					continue;
				}
				this.attempting = row;
				var hosts = row.address_list();
				if (row.last_host != "") {
					var last = row.last_host;
					hosts = new Gee.ArrayList<string>();
					hosts.add_all(row.address_list());
					hosts.sort((a, b) => {
						if (a == last && b != last) {
							return -1;
						}
						if (b == last && a != last) {
							return 1;
						}
						return 0;
					});
				}
				if (this.address_index >= hosts.size) {
					this.next++;
					this.address_index = 0;
					continue;
				}
				var client = new GLib.SocketClient();
				client.set_timeout(3);
				var endpoint = hosts[this.address_index];
				this.address_index++;
				var connect_host = endpoint;
				var mark = endpoint.last_index_of(":");
				if (mark > 0) {
					connect_host = endpoint.substring(0, mark);
				}
				this.show_connecting(this.connect_progress_label(
					"Trying " + connect_host + "…"));
				client.connect_to_host_async.begin(
					connect_host, (uint16) row.port, null, (obj, res) => {
					if (ticket != this.generation || !this.running) {
						return;
					}
					GLib.SocketConnection conn;
					try {
						conn = client.connect_to_host_async.end(res);
					} catch (GLib.Error e) {
						this.connect_try_failed(ticket);
						return;
					}
					try {
						conn.close();
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
					this.answered.set(row.name, connect_host);
					this.use(row);
				});
				return;
			}
			if (this.version_failure != "") {
				this.page("Could not connect", this.version_failure,
					{ "Retry" }, { "retry" });
				return;
			}
			this.connect_give_up();
		}

		/**
		 * Replace the heading, body, and action buttons.
		 *
		 * @param heading large centred title
		 * @param body dim text under the heading, or empty
		 * @param labels button captions, in order
		 * @param responses ids matching {@link labels}
		 */
		private void page(string heading, string body, string[] labels, string[] responses)
		{
			if (this.ready && !this.on_screen) {
				this.present(this.follow);
				this.on_screen = true;
			}
			if (this.connect_retry_id != 0) {
				GLib.Source.remove(this.connect_retry_id);
				this.connect_retry_id = 0;
			}
			this.heading.label = heading;
			this.seconds.visible = false;
			if (this.connect_clock_id != 0) {
				GLib.Source.remove(this.connect_clock_id);
				this.connect_clock_id = 0;
			}
			this.body.label = body;
			this.body.visible = body != "";
			var child = this.actions.get_first_child();
			while (child != null) {
				var next = child.get_next_sibling();
				this.actions.remove(child);
				child = next;
			}
			this.actions.visible = labels.length > 0;
			this.actions.orientation = labels.length > 2 ?
				Gtk.Orientation.VERTICAL : Gtk.Orientation.HORIZONTAL;
			for (var i = 0; i < labels.length; i++) {
				this.add_button(responses[i], labels[i], i == labels.length - 1);
			}
		}

		/**
		 * Add one action button. The last one is suggested.
		 *
		 * @param response ''retry'', ''register'', ''remote'', ''recover'',
		 *   ''another'', or a server name
		 * @param label button text
		 * @param suggested true for the primary button
		 */
		private void add_button(string response, string label, bool suggested)
		{
			var button = new Gtk.Button.with_label(label);
			if (suggested) {
				button.add_css_class("suggested-action");
			}
			button.clicked.connect(() => {
				if (this.heading.label == "Connecting" &&
					(response == "local" || response == "remote")) {
					this.cancel_probe();
				}
				switch (response) {
					case "retry":
						this.check();
						return;
					case "register":
						this.exe_root("--give-me-a-certificate", "controller",
							"Registering server", "");
						return;
					case "remote":
						this.connect_remote();
						return;
					case "demo":
						this.app.setup.open_demo(this);
						return;
					case "local":
						this.deregister_local();
						return;
					case "recover":
						this.exe_root("--local-reregister", "",
							"Re-registering", "");
						return;
					default:
						break;
				}
				foreach (var connection in this.reached) {
					if (connection.name != response) {
						continue;
					}
					this.use(connection);
					return;
				}
			});
			this.actions.append(button);
		}

		/**
		 * Run one privileged command and read its JSON.
		 *
		 * ''option'' is ''--give-me-a-certificate'' (via
		 * {@link Argus.SERVER_EXECUTABLE}) or
		 * ''--deregister'' on the controller. Standard output is
		 * {@link Argus.Shared.SQT.Server}. A certificate
		 * is stored by {@link finish_registration}. A deregister
		 * with an empty error returns to the local-or-remote page.
		 * ''--local-reregister'' does both in one root process.
		 * ''prior_error'' is shown when the command itself succeeds.
		 * A missing pkexec, or an unreadable ''/proc/self/exe'',
		 * stops with no further action.
		 *
		 * @param option root command option
		 * @param value username passed to that option
		 * @param waiting heading shown while the command runs
		 * @param prior_error earlier failure, or empty
		 */
		private void exe_root(string option, string value, string waiting, string prior_error)
		{
			this.cancel_probe();
#if LINUX
			var failed = "Could not register";
			if (option == "--deregister") {
				failed = "Could not deregister";
			} else if (option == "--local-reregister") {
				failed = "Could not register";
			}
			var executable = "";
			if (option == "--give-me-a-certificate") {
				executable = Argus.SERVER_EXECUTABLE;
			} else if (option == "--local-reregister") {
				executable = Argus.CONTROLLER_EXECUTABLE;
			} else {
				try {
					executable = GLib.FileUtils.read_link("/proc/self/exe");
				} catch (GLib.FileError e) {
					executable = "";
				}
				if (executable == ""
					|| !GLib.FileUtils.test(executable, GLib.FileTest.IS_EXECUTABLE)) {
					executable = Argus.CONTROLLER_EXECUTABLE;
				}
			}
			if (!GLib.FileUtils.test(executable, GLib.FileTest.IS_EXECUTABLE)) {
				var missing = option == "--give-me-a-certificate" ?
					"argusrm-server" : "argusrm-controller";
				this.page("Could not resolve " + missing,
					missing + " is missing.", {}, {});
				return;
			}
			this.page(waiting, "", {}, {});
			string[] argv = {};
			var as_root = Posix.geteuid() == 0;
			var pkexec = as_root ? "" :
				GLib.Environment.find_program_in_path("pkexec");
			if (!as_root && pkexec == null) {
				this.page("Could not request administrator access",
					"pkexec was not found.", {}, {});
				return;
			}
			if (!as_root) {
				argv += pkexec;
			}
			argv += executable;
			if (option == "--give-me-a-certificate") {
				argv += "--give-me-a-certificate";
				argv += value;
			} else if (option == "--local-reregister") {
				argv += "--local-reregister";
			} else {
				argv += option;
				argv += value;
			}
			GLib.Subprocess proc;
			try {
				proc = new GLib.Subprocess.newv(argv,
					GLib.SubprocessFlags.STDOUT_PIPE | GLib.SubprocessFlags.STDERR_PIPE);
			} catch (GLib.Error e) {
				this.page("Could not request administrator access", e.message,
					{ "Retry", "Register on this machine" }, { "retry", "register" });
				return;
			}
			proc.communicate_utf8_async.begin(null, null, (obj, res) => {
				if (!this.running) {
					return;
				}
				string? stdout_text = null;
				string? stderr_text = null;
				try {
					proc.communicate_utf8_async.end(res, out stdout_text, out stderr_text);
				} catch (GLib.Error e) {
					this.page("Could not request administrator access", e.message,
						{ "Retry", "Register on this machine" }, { "retry", "register" });
					return;
				}
				var output = stdout_text != null ? stdout_text.strip() : "";
				var error_output = stderr_text != null ? stderr_text.strip() : "";
				if (output == "") {
					var message = error_output;
					if (message == "") {
						message = "Administrator access was not granted.";
					}
					this.page(failed, message,
						{ "Retry", "Register on this machine" }, { "retry", "register" });
					return;
				}
				var data = new Argus.Shared.SQT.Server() {
					error = "The command failed."
				};
				try {
					var parsed = Json.gobject_from_data(typeof(Argus.Shared.SQT.Server), output)
						as Argus.Shared.SQT.Server;
					if (parsed != null) {
						data = parsed;
					}
				} catch (GLib.Error e) {
					data.error = error_output != "" ? error_output : e.message;
				}
				if (option == "--deregister") {
					if (data.error != "") {
						this.page(failed, data.error,
							{ "Retry", "Register on this machine" }, { "retry", "register" });
						return;
					}
					if (prior_error != "") {
						this.page(failed, prior_error,
							{ "Retry", "Register on this machine" }, { "retry", "register" });
						return;
					}
					this.connect_remote();
					return;
				}
				if (data.error != "" || data.name == "" || data.port < 1
					|| data.addresses == "" || !data.has_certificate) {
					var message = data.error;
					if (message == "") {
						message = "The server did not return a connection.";
					}
					if (message == "This machine is already registered.") {
						this.page(
							failed,
							message + "\n\nUse re-register to deregister on this " +
								"server and issue a new certificate here.",
							{ "Re-register this machine" },
							{ "recover" });
						return;
					}
					this.page(failed, message,
						{ "Retry", "Register on this machine" }, { "retry", "register" });
					return;
				}
				var reg = new Argus.Shared.Register() {
					client_db = this.app.client_db,
					server_row = data
				};
				var row = new Argus.Controller.SQT.Server() {
					name = data.name
				};
				this.finish_registration(reg, row, true);
			});
#else
			this.page("Could not request administrator access",
				"Local registration is Linux only.", {}, {});
#endif
		}

		/**
		 * Save one registration, then probe its addresses.
		 *
		 * @param reg enroll outcome with {@link Argus.Shared.Register.server_row}
		 * @param row controller row to persist (often name only before {@link Argus.Shared.Register.save})
		 * @param enroll_local true after pkexec ''--give-me-a-certificate''
		 */
		private void finish_registration(
			Argus.Shared.Register reg,
			Argus.Controller.SQT.Server row,
			bool enroll_local = false)
		{
#if LINUX || WINDOWS
			var ca_pem = "";
			if (reg.server_row != null && reg.server_row.pem_ca_certificate != "") {
				ca_pem = reg.server_row.pem_ca_certificate;
			} else if (row.pem_ca_certificate != "") {
				ca_pem = row.pem_ca_certificate;
			}
			if (ca_pem != "") {
			try {
				var ca_cert = new GLib.TlsCertificate.from_pem(ca_pem, ca_pem.length);
				var fingerprint = GLib.Checksum.compute_for_data(
					GLib.ChecksumType.SHA256, ca_cert.certificate.data);
				var store = new Argus.Controller.Store.Server(this.app);
				foreach (var existing in store.list()) {
					if (existing.name != row.name || existing.pem_ca_certificate == "") {
						continue;
					}
					var old_ca = new GLib.TlsCertificate.from_pem(
						existing.pem_ca_certificate, existing.pem_ca_certificate.length);
					var old_fp = GLib.Checksum.compute_for_data(
						GLib.ChecksumType.SHA256, old_ca.certificate.data);
					if (old_fp != fingerprint) {
						this.page("Could not register",
							"The saved server certificate does not match.",
							{ "Retry", "Register on this machine" }, { "retry", "register" });
						return;
					}
					break;
				}
			} catch (GLib.Error e) {
				this.page("Could not register", e.message,
					{ "Retry", "Register on this machine" }, { "retry", "register" });
				return;
			}
			}
#endif
			reg.client_db = this.app.client_db;
			if (!reg.save(row)) {
#if ANDROID
				this.page("Could not register",
					"The registration could not be saved.",
					{ "Retry", "Add new Management server" }, { "retry", "remote" });
#else
				this.page("Could not register",
					"The registration could not be saved.",
					{ "Retry", "Register on this machine" }, { "retry", "register" });
#endif
				return;
			}
			var replaced = false;
			for (var i = 0; i < this.servers.size; i++) {
				if (this.servers.get(i).name != row.name) {
					continue;
				}
				this.servers.set(i, row);
				replaced = true;
				break;
			}
			if (!replaced) {
				this.servers.add(row);
			}
			this.page("Server registered", row.name, {}, {});
			this.prefer = row.name;
			if (enroll_local) {
				this.answered.set(row.name, "127.0.0.1");
				GLib.Idle.add(() => {
					if (this.running && !this.opened) {
						this.use(row);
					}
					return false;
				});
				return;
			}
			GLib.Timeout.add_seconds(2, () => {
				if (!this.running || this.opened) {
					return false;
				}
				var dial_host = reg.host;
				var dial_mark = dial_host.last_index_of(":");
				if (dial_mark > 0) {
					dial_host = dial_host.substring(0, dial_mark);
				}
				if (dial_host != "") {
					row.last_host = dial_host;
					try {
						row.save(this.app.client_db);
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
				}
				this.reached.clear();
				this.answered.clear();
				this.next = 0;
				this.address_index = 0;
				this.generation++;
				if (dial_host != "") {
					this.answered.set(row.name, dial_host);
					this.use(row);
				} else {
					this.probe(this.generation);
				}
				return false;
			});
		}

		/**
		 * Remove one saved company, or deregister on this Linux machine.
		 *
		 * When {@link attempting} is set, only that company is removed locally.
		 * With no row, Linux runs ''--deregister'' for this user without
		 * dropping other saved companies.
		 */
		private void deregister_local()
		{
			this.generation++;
			if (this.attempting != null) {
				var remove_row = this.attempting;
				var local_error = "";
				try {
					remove_row.remove(this.app.client_db);
					this.app.client_db.backup_real();
				} catch (GLib.Error e) {
					local_error = e.message;
				}
				if (local_error != "") {
					this.page("Could not remove", local_error,
						{ "Retry", "Add new Management server" },
						{ "retry", "remote" });
					return;
				}
				if (this.follow != null) {
					var back = this.follow as Argus.Controller.Window;
					if (back != null) {
						back.settings_page.drop_company(remove_row.name);
					}
					this.request_close();
					return;
				}
				this.prefer = "";
				this.attempting = null;
				this.check();
				return;
			}
#if ANDROID
			this.connect_remote();
#else
			this.exe_root("--deregister", GLib.Environment.get_user_name(),
				"Deregistering", "");
#endif
		}

		/**
		 * Browse for a server and register this controller there.
		 *
		 * A saved server sets the large line to ''Add a connection''.
		 * Closing the dialog without a certificate returns to the
		 * local-or-remote page when no main window is open.
		 */
		private void connect_remote()
		{
#if ANDROID
			var data_dir = this.app.config_dir;
#else
			var data_dir = GLib.Path.build_filename(
				GLib.Environment.get_user_data_dir(), "argusrm");
#endif
#if ANDROID
			var hostname = new Argus.Shared.Browse().label;
			if (hostname == "") {
				hostname = GLib.Environment.get_host_name();
			}
#else
			var hostname = GLib.Environment.get_host_name();
#endif
			var window = new Argus.Shared.RegisterWindow() {
				data_dir = data_dir,
				client_db = this.app.client_db,
				is_controller = true,
				username = GLib.Environment.get_user_name(),
				hostname = hostname
			};
			this.registration_dialog_open = true;
			this.can_close = false;
			if (this.on_screen) {
				this.visible = false;
				this.on_screen = false;
			}
			var handed_off = false;
			window.register_local.connect(() => {
				handed_off = true;
				this.exe_root("--give-me-a-certificate", "controller",
					"Registering server", "");
				window.request_close();
			});
			var done = false;
			window.certificate_received.connect(() => {
				done = true;
				var reg = window.registration;
				if (reg == null || reg.server_row == null || !reg.server_row.has_certificate) {
					this.registration_dialog_open = false;
					return;
				}
				reg.client_db = this.app.client_db;
				var row = new Argus.Controller.SQT.Server() {
					name = window.registration_name,
				};
				window.request_close();
				this.finish_registration(reg, row);
			});
			window.dialog_closed.connect(() => {
				this.registration_dialog_open = false;
				if (handed_off || done || this.opened || !this.running) {
					return;
				}
				if (this.app.running_window) {
					this.request_close();
					return;
				}
				if (this.servers.size > 0) {
					this.connect_give_up();
					return;
				}
				this.request_close();
				if (this.running) {
					this.app.quit();
				}
			});
			if (this.servers.size > 0) {
				window.listen_heading = "Add a connection";
			}
			window.present(this.follow);
			window.show_add();
		}

		/**
		 * Open the main window for one answering server.
		 *
		 * @param connection the server to use
		 */
		private void use(Argus.Controller.SQT.Server server)
		{
			if (this.opened) {
				return;
			}
			this.generation++;
			this.opened = true;
			this.cert_failure = "";
			var host = this.answered.get(server.name);
			if (host == null || host == "") {
				this.opened = false;
				this.connect_give_up();
				return;
			}
			GLib.TlsCertificate certificate;
			GLib.TlsDatabase trust;
			try {
				certificate = server.tls_certificate();
#if ANDROID
				var dir = this.app.config_dir;
#else
				var dir = GLib.Environment.get_user_runtime_dir();
#endif
				if (GLib.DirUtils.create_with_parents(dir, 0700) != 0) {
					throw new GLib.FileError.FAILED(
						"Could not create the runtime directory");
				}
				var ca_path = GLib.Path.build_filename(dir, "argusrm-ca.pem");
				GLib.FileUtils.set_contents(ca_path, server.pem_ca_certificate);
				GLib.FileUtils.chmod(ca_path, 0600);
				trust = GLib.TlsFileDatabase.@new(ca_path);
			} catch (GLib.Error e) {
				this.opened = false;
#if ANDROID
				this.page("Could not connect", e.message,
					{ "Retry", "Add new Management server" }, { "retry", "remote" });
#else
				this.page("Could not connect", e.message,
					{ "Retry", "Register on this machine" }, { "retry", "register" });
#endif
				return;
			}
			this.show_connecting(this.connect_progress_label(
				"Opening " + host + "…"));
			var rpc = new Argus.Controller.Session(
				"tcp://" + host + ":" + server.port.to_string()) {
				live_handles = true,
				call_timeout_seconds = 5,
				force_localhost_tls = true,
				allow_resume = true,
				allow_reconnect = false
			};
			rpc.debug = false;
			rpc.configure_tls.connect((tls) => {
				tls.certificate = certificate;
				tls.database = trust;
				var base_stream = tls.base_io_stream as GLib.SocketConnection;
				if (base_stream != null && rpc.call_timeout_seconds > 0) {
					base_stream.socket.timeout = rpc.call_timeout_seconds;
				}
			});
			rpc.connect.begin(new OLLMrpc.Request() {
				method = "RPC-Daemon.hello",
				args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
			}, null, (obj, res) => {
				if (!this.running) {
					return;
				}
				var opened = rpc.connect.end(res);
				if (opened && server.last_host != host) {
					server.last_host = host;
					try {
						server.save(this.app.client_db);
					} catch (GLib.Error save_err) {
						GLib.warning("%s", save_err.message);
					}
				}
				if (!opened) {
					this.opened = false;
					GLib.warning("management hello failed %s:%u %s",
						host, (uint) server.port, rpc.connect_error.message);
					if (rpc.connect_error.code == (int) OLLMrpc.RpcErrorCode.INVALID_PARAMS ||
						(rpc.hello.session_uuid != "" &&
						rpc.hello.compare(Argus.VERSION, 2) < 0)) {
						var detail = rpc.connect_error.message;
						if (server.name != "" && server.name != host) {
							detail = server.name + "\n" + rpc.connect_error.message;
						}
						this.version_failure = detail;
					}
					if (rpc.connect_error.code ==
						(int) OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED) {
						this.cert_failure = rpc.connect_error.message;
					}
					this.next++;
					this.address_index = 0;
					this.probe(this.generation);
					return;
				}
				var app = this.app;
				var replace = app.running_window;
				if (replace) {
					var old = app.rpc as Argus.Controller.Session;
					if (old != null) {
						old.watching = false;
					}
					app.rpc.disconnect();
				}
				/* The agent page connects notifications while the window is built. */
				app.rpc = rpc;
#if ANDROID
				app.running_window = true;
				app.window.open(server, host);
				if (this.open_after != "") {
					app.window.tabs.select_key(this.open_after);
					if (this.open_after == "monitoring") {
						app.window.monitoring_page.show_issues(this.status);
					}
					if (this.open_after == "registration") {
						app.window.tabs.select_registration();
						app.window.register_page.focus_pending();
					}
					this.open_after = "";
				}
				this.request_close();
#else
				var previous = app.window;
				if (replace) {
					previous.leaving = true;
				}
				var window = new Window(app, server, host);
				app.running_window = true;
				app.window = window;
				window.present();
				if (this.open_after != "") {
					window.tabs.select_key(this.open_after);
					if (this.open_after == "monitoring") {
						window.monitoring_page.show_issues(this.status);
					}
					if (this.open_after == "registration") {
						window.tabs.select_registration();
						window.register_page.focus_pending();
					}
					this.open_after = "";
				}
				this.request_close();
				if (replace) {
					previous.close();
				}
#endif
			});
		}
	}
}
