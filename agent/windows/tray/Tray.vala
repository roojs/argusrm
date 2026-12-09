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

namespace Argus.Agent.Windows
{
	using Win32;
	/**
	 * Window and tray icon for the signed-in session.
	 *
	 * The icon path is Snappr ''TrayKeeper'': a message window,
	 * then ''Shell_NotifyIconW'' with ''NIM_ADD'', ''NIM_SETVERSION'',
	 * and ''NIM_MODIFY''. {@link proc} is the window procedure and
	 * calls {@link on_message}. There is no quit menu and no
	 * uninstall. The service starts this process at sign-in. A pin
	 * is written to the local pipe for the service.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var tray = new Argus.Agent.Windows.Tray();
	 * return tray.run();
	 * }}}
	 */
	public class Tray : GLib.Object
	{
		private static Tray app;
		private static Win32.WndProc proc_slot;
		private void* hwnd;
		private Win32.NotifyIcon nid;
		private bool added = false;
		private uint32 taskbar = 0;
		private uint32 tray_msg = WM_APP + 42;
		/**
		 * The one dialog on screen.
		 *
		 * Registration and each link notice are states of this.
		 * Opening one leaves the previous state.
		 */
		private enum Dialog {
			NONE,
			REGISTRATION,
			CONNECTING,
			CONNECTED,
			NOT_CONNECTED,
			STATUS
		}

		private Argus.Shared.RegisterWindow registration;
		private Argus.Shared.Notice status_notice;
		private Dialog dialog = Dialog.NONE;
		private bool gtk_up = false;
		private OLLMrpc.Client.SocketSession rpc;
		private Argus.Shared.Register.Status register_status = Argus.Shared.Register.Status.IDLE;
		private Argus.Shared.Register.Status last_register_status = Argus.Shared.Register.Status.IDLE;
		private bool management_balloon_suppressed;
		private bool last_management_connected;
		private int management_transitions_in_hour;
		private int64 management_hour_start;
		private int64 management_suppress_until;
		private bool connected = false;
		private bool server_newer = false;
		private bool started = false;
		private bool submitted = false;
		private int waits = 0;
		private int status_ticks = 0;
		private bool status_refreshing = false;
		private bool connecting = false;
		private bool waiting_service = false;
		private string tip_text = "";
		private void* restart_proc = null;
		private bool restarting = false;
		private bool version_retry = false;
		private bool remote_active = false;
		private bool link_attempt = false;
		private string attempt_host = "";
		private int64 attempt_until = 0;

		/**
		 * Return true when another ''argus-tray.exe'' process is running.
		 *
		 * @return true if another tray process already exists
		 */
		private bool other_copy()
		{
			var ids = new uint32[4096];
			var needed = (uint32) 0;
			if (!EnumProcesses(ids, (uint32) (ids.length * 4), out needed)) {
				return false;
			}
			var count = int.min((int) (needed / 4), ids.length);
			var self = GetCurrentProcessId();
			for (var i = 0; i < count; i++) {
				if (ids[i] == 0 || ids[i] == self) {
					continue;
				}
				var proc = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, false, ids[i]);
				if (proc == null) {
					continue;
				}
				var image = g_utf8_to_utf16(string.nfill(259, ' '));
				var size = (uint32) 260;
				if (!QueryFullProcessImageNameW(proc, 0, image, ref size)) {
					CloseHandle(proc);
					continue;
				}
				CloseHandle(proc);
				try {
					if (image.to_utf8().down().has_suffix("\\argus-tray.exe")) {
						return true;
					}
				} catch (GLib.ConvertError e) {
					continue;
				}
			}
			return false;
		}

		/**
		 * Connect to the local Windows service and query its initial status.
		 *
		 * Tries ''127.0.0.1'' ports 4142 through 4151. A port that does not
		 * finish ''AgentService.hello'' within one second is skipped.
		 * Another program can accept 4143, so a bare TCP accept is not
		 * the service.
		 */
		private async void connect_service()
		{
			if (this.connecting || this.rpc.connected) {
				return;
			}
			this.connecting = true;
			for (var port = 4142; port < 4152; port++) {
				var path = "tcp://127.0.0.1:%d".printf(port);
				this.rpc.disconnect();
				this.rpc = new OLLMrpc.Client.SocketSession("", "", path);
				this.rpc.notification.connect(this.on_notification);
				GLib.debug("tray rpc %s", path);
				var hello_ok = false;
				var hello_done = false;
				var resumed = false;
				SourceFunc resume = this.connect_service.callback;
				uint timeout_id = 0;
				this.rpc.connect.begin(new OLLMrpc.Request() {
					method = "AgentService.hello",
					args = OLLMrpc.args("is", 1, "argus-tray")
				}, null, (obj, res) => {
					try {
						hello_ok = this.rpc.connect.end(res);
					} catch (GLib.Error e) {
						hello_ok = false;
					}
					hello_done = true;
					GLib.Idle.add(() => {
						if (resumed) {
							return false;
						}
						resumed = true;
						resume();
						return false;
					});
				});
				timeout_id = GLib.Timeout.add_seconds(1, () => {
					timeout_id = 0;
					if (!hello_done) {
						this.rpc.disconnect();
					}
					GLib.Idle.add(() => {
						if (resumed) {
							return false;
						}
						resumed = true;
						resume();
						return false;
					});
					return false;
				});
				yield;
				if (timeout_id != 0) {
					GLib.Source.remove(timeout_id);
				}
				if (!hello_ok) {
					this.rpc.disconnect();
					continue;
				}
				try {
					var resp = yield this.rpc.call(new OLLMrpc.Request() {
						method = "AgentService.status"
					});
					this.apply_service_status(resp);
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					this.rpc.disconnect();
					continue;
				}
				this.connecting = false;
				if (!this.started) {
					this.started = true;
				}
				if (this.dialog == Dialog.REGISTRATION && this.waiting_service) {
					this.waiting_service = false;
				}
				this.sync_open_window();
				return;
			}
			this.connecting = false;
			this.waits++;
		}

		/**
		 * Store a service status reply and set the tray hover text.
		 *
		 * The reply is ''AgentService.status''. The connected bit, the
		 * registration status, and the hover sentence come from that
		 * reply. An open registration window is updated separately.
		 *
		 * @param resp reply from the Windows service
		 */
		private void apply_service_status(OLLMrpc.Response resp)
		{
			var flags = resp.retval.get_int();
			this.connected = (flags & 1) != 0;
			this.server_newer = (flags & 2) != 0;
			this.register_status = (Argus.Shared.Register.Status) ((flags >> 2) & 0x1f);
			this.link_attempt = (flags & 128) != 0;
			this.remote_active = (flags & 256) != 0;
			this.tip_text = resp.msg;
			if (this.remote_active) {
				this.set_tip("Remote control active");
			} else {
				this.set_tip(this.tip_text);
			}
			if (resp.args.size >= 2) {
				var host = resp.args.get(0).get_string();
				if (host != "") {
					this.attempt_host = host;
				}
				if (this.link_attempt) {
					var seconds = resp.args.get(1).get_int();
					this.attempt_until = GLib.get_monotonic_time() + (int64) seconds * GLib.TimeSpan.SECOND;
				}
			}
			if (!this.link_attempt) {
				this.attempt_until = 0;
			}
		}

		/**
		 * Ask the service what the registration is doing now.
		 *
		 * A missed ''agent.status'' leaves the open window on the
		 * sentence it was opened with. This reads the same status the
		 * hover uses and applies it to that window. A failed call drops
		 * the local socket so the next tick connects again.
		 */
		private async void refresh_status()
		{
			if (this.status_refreshing || !this.rpc.connected) {
				return;
			}
			this.status_refreshing = true;
			try {
				var resp = yield this.rpc.call(new OLLMrpc.Request() {
					method = "AgentService.status"
				});
				this.apply_service_status(resp);
				this.sync_open_window();
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				this.rpc.disconnect();
			}
			this.status_refreshing = false;
		}

		/**
		 * Make an open registration window match the service status.
		 *
		 * Registered closes that window. Pending, rejected, and
		 * listening rewrite the heading and the line under it. The
		 * window is not opened from here.
		 */
		private void sync_open_window()
		{
			if (this.dialog != Dialog.REGISTRATION || this.registration == null) {
				return;
			}
			if (this.register_status == Argus.Shared.Register.Status.REGISTERED &&
					!this.submitted) {
				this.registration.request_close();
				return;
			}
			if (this.register_status == Argus.Shared.Register.Status.NEED_PIN &&
					this.attempt_host != "") {
				var mark = this.attempt_host.last_index_of(":");
				var parsed = 0;
				if (mark > 0 &&
					int.try_parse(this.attempt_host.substring(mark + 1), out parsed) &&
					parsed > 0 && parsed < 65536) {
					var pin_host = this.attempt_host.substring(0, mark);
					this.registration.listening_ui = false;
					this.registration.title =
						"Connect to management server " + Argus.VERSION;
					this.registration.reg.adopt_probed_server(pin_host, (uint16) parsed);
				}
				return;
			}
			if (this.register_status != Argus.Shared.Register.Status.LISTENING &&
					this.register_status != Argus.Shared.Register.Status.BULK_PENDING &&
					this.register_status != Argus.Shared.Register.Status.REJECTED) {
				return;
			}
			var heading = "Not registered";
			if (this.register_status == Argus.Shared.Register.Status.BULK_PENDING) {
				heading = "Waiting for approval";
			}
			if (this.register_status == Argus.Shared.Register.Status.REJECTED) {
				heading = "Registration rejected";
			}
			if (this.registration.listening_ui &&
					this.registration.listen_heading == heading) {
				return;
			}
			this.registration.listen_heading = heading;
			this.registration.listening_ui = true;
			this.registration.show_add();
		}

		/**
		 * Apply a status or desktop notification from the service.
		 *
		 * ''agent.desktop_active'' updates the remote-control tip.
		 * ''agent.status'' updates the hover text, balloons, and any
		 * window already open.
		 *
		 * @param notif notification broadcast by the Windows service
		 */
		private void on_notification(OLLMrpc.Notification notif)
		{
			if (notif.method == "agent.desktop_active" && notif.args.size >= 1) {
				this.remote_active = notif.args.get(0).get_boolean();
				if (this.remote_active) {
					this.set_tip("Remote control active");
					this.balloon("Remote control active",
						"An administrator is controlling your desktop. Right-click the Argus icon to disconnect.");
					return;
				}
				if (this.connected) {
					this.set_tip("Connected to management server");
					return;
				}
				if (this.register_status == Argus.Shared.Register.Status.REGISTERED) {
					this.set_tip("Disconnected");
					return;
				}
				if (this.tip_text != "") {
					this.set_tip(this.tip_text);
				}
				return;
			}
			if (notif.method != "agent.status" || notif.args.size < 2) {
				return;
			}
			var flags = notif.args.get(0).get_int();
			this.connected = (flags & 1) != 0;
			this.server_newer = (flags & 2) != 0;
			this.register_status = (Argus.Shared.Register.Status) ((flags >> 2) & 0x1f);
			this.link_attempt = (flags & 128) != 0;
			this.remote_active = (flags & 256) != 0;
			this.tip_text = notif.args.get(1).get_string();
			if (notif.args.size >= 4) {
				var host = notif.args.get(2).get_string();
				if (host != "") {
					this.attempt_host = host;
				}
				if (this.link_attempt) {
					var seconds = notif.args.get(3).get_int();
					this.attempt_until = GLib.get_monotonic_time() + (int64) seconds * GLib.TimeSpan.SECOND;
				}
			}
			if (!this.link_attempt) {
				this.attempt_until = 0;
			}
			if (this.remote_active) {
				this.set_tip("Remote control active");
			} else {
				this.set_tip(this.tip_text);
			}
			if (this.register_status != Argus.Shared.Register.Status.REGISTERED &&
					this.register_status != this.last_register_status) {
				switch (this.register_status) {
					case Argus.Shared.Register.Status.NEED_PIN:
						this.balloon("Argus RM Agent " + Argus.VERSION, "Enter the registration PIN.");
						break;

					case Argus.Shared.Register.Status.BULK_PENDING:
						this.balloon("Argus RM Agent " + Argus.VERSION, "Bulk registration pending");
						break;

					case Argus.Shared.Register.Status.REJECTED:
						this.balloon("Argus RM Agent " + Argus.VERSION, "Registration rejected");
						break;

					case Argus.Shared.Register.Status.LISTENING:
						if (this.dialog != Dialog.NONE &&
								this.dialog != Dialog.REGISTRATION) {
							this.status_notice.close();
							this.present(true);
						}
						break;

					default:
						break;
				}
				this.last_register_status = this.register_status;
			}
			if (this.register_status == Argus.Shared.Register.Status.REGISTERED &&
					this.last_management_connected != this.connected) {
				var now = GLib.get_monotonic_time();
				if (this.management_hour_start == 0 ||
						now - this.management_hour_start > GLib.TimeSpan.HOUR) {
					this.management_hour_start = now;
					this.management_transitions_in_hour = 0;
				}
				this.management_transitions_in_hour++;
				if (this.management_transitions_in_hour > 2) {
					this.management_suppress_until = now + 24 * GLib.TimeSpan.HOUR;
				}
				this.management_balloon_suppressed = now < this.management_suppress_until;
				if (!this.management_balloon_suppressed) {
					if (this.connected) {
						this.balloon("Argus RM Agent " + Argus.VERSION, "Connected to management server");
					} else if (!this.link_attempt) {
						this.balloon("Argus RM Agent " + Argus.VERSION, "Disconnected");
					}
				}
				this.last_management_connected = this.connected;
			}
			if (!this.started) {
				this.started = true;
			}
			this.sync_open_window();
			if (this.version_retry &&
					this.dialog != Dialog.NONE &&
					this.dialog != Dialog.REGISTRATION &&
					this.register_status == Argus.Shared.Register.Status.REGISTERED) {
				this.version_retry = false;
				this.status_notice.heading_label.label = "The agent is not connected.";
				this.status_notice.body_label.label = "Disconnected";
				if (this.server_newer) {
					this.status_notice.heading_label.label = "The versions still differ.";
					if (this.tip_text != "") {
						this.status_notice.body_label.label = this.tip_text;
					}
				}
				if (this.connected) {
					this.status_notice.heading_label.label = "The agent is connected.";
					this.status_notice.body_label.label =
						"Connected to the management server.";
					this.status_notice.logo.visible = true;
				}
				this.status_notice.body_label.visible = true;
				this.status_notice.actions.visible = false;
				var retry_notice = this.status_notice;
				GLib.Timeout.add_seconds(4, () => {
					if (this.dialog == Dialog.CONNECTED && this.status_notice == retry_notice) {
						retry_notice.close();
					}
					return false;
				});
				return;
			}
			if (this.status_notice == null) {
				return;
			}
			if (this.dialog != Dialog.CONNECTING &&
					this.dialog != Dialog.CONNECTED &&
					this.dialog != Dialog.NOT_CONNECTED &&
					this.dialog != Dialog.STATUS) {
				return;
			}
			var was = this.dialog;
			if (this.link_attempt || this.restarting) {
				this.dialog = Dialog.CONNECTING;
			} else if (this.connected &&
					this.register_status == Argus.Shared.Register.Status.REGISTERED) {
				if (was != Dialog.STATUS) {
					this.dialog = Dialog.CONNECTED;
				}
			} else if (this.register_status == Argus.Shared.Register.Status.REGISTERED) {
				this.dialog = Dialog.NOT_CONNECTED;
			} else {
				return;
			}
			var left = 8;
			if (this.attempt_until != 0) {
				var remain = this.attempt_until - GLib.get_monotonic_time();
				left = (int) ((remain + 999999) / 1000000);
				if (left < 0) {
					left = 0;
				}
				if (left > 30) {
					left = 30;
				}
			}
			var unit = left == 1 ? "second" : "seconds";
			var host_line = "";
			if (this.attempt_host != "") {
				host_line = "Trying to connect to " + this.attempt_host + "\n\n";
			}
			switch (this.dialog) {
				case Dialog.CONNECTING:
					this.status_notice.heading_label.label = "Connecting";
					this.status_notice.body_label.label =
						host_line + "Trying for " + left.to_string() + " " + unit;
					this.status_notice.body_label.visible = true;
					this.status_notice.actions.visible = false;
					return;

				case Dialog.CONNECTED:
					this.status_notice.title = "Argus RM Agent " + Argus.VERSION;
					this.status_notice.heading_label.label = "The agent is connected.";
					this.status_notice.body_label.label =
						"Connected to the management server.";
					this.status_notice.logo.visible = true;
					this.status_notice.body_label.visible = true;
					this.status_notice.actions.visible = false;
					if (was == Dialog.CONNECTED) {
						return;
					}
					var connected_notice = this.status_notice;
					GLib.Timeout.add_seconds(4, () => {
						if (this.dialog == Dialog.CONNECTED &&
								this.status_notice == connected_notice) {
							connected_notice.close();
						}
						return false;
					});
					return;

				case Dialog.STATUS:
					if (this.tip_text != "") {
						this.status_notice.body_label.label = this.tip_text;
						this.status_notice.body_label.visible = true;
					}
					return;

				case Dialog.NOT_CONNECTED:
					this.status_notice.title = "Argus RM Agent " + Argus.VERSION;
					this.status_notice.heading_label.label = "The agent is not connected";
					this.status_notice.body_label.label =
						"Disconnected\n\nUse the menu to reset registration if you need to.";
					if (this.tip_text != "" &&
							this.tip_text != "Disconnected" &&
							this.tip_text != "Connecting") {
						this.status_notice.body_label.label = this.tip_text;
					}
					if (this.server_newer) {
						this.status_notice.title =
							"Argus Remote Management Agent " + Argus.VERSION;
						this.status_notice.heading_label.label =
							"Argus agent is not connected";
						this.status_notice.body_label.label = this.tip_text;
					}
					this.status_notice.body_label.visible = true;
					this.status_notice.actions.visible = true;
					if (this.status_notice.actions.get_first_child() == null) {
						this.status_notice.add_response("restart", "Restart");
					}
					return;

				default:
					return;
			}
		}

		/**
		 * Function pointer the message window calls.
		 *
		 * It has no instance argument, so it calls {@link on_message}
		 * on the tray {@link run} registered.
		 *
		 * @param hwnd window the message was sent to
		 * @param msg window message
		 * @param wparam message parameter
		 * @param lparam message parameter
		 * @return the result from {@link on_message}
		 */
		private static int64 proc(void* hwnd, uint32 msg, uint64 wparam, int64 lparam)
		{
			return Tray.app.on_message(hwnd, msg, wparam, lparam);
		}

		/**
		 * Show the tray icon and wait for window messages.
		 *
		 * Returns when the message loop receives ''WM_QUIT''.
		 *
		 * @return 0 when the loop ends. 1 when the icon could not
		 *   be created.
		 */
		public int run()
		{
			if (this.other_copy()) {
				return 0;
			}
			Tray.app = this;
			Tray.proc_slot = Tray.proc;
			if (!this.install()) {
				return 1;
			}
			OLLMrpc.rpc_register();
			this.rpc = new OLLMrpc.Client.SocketSession("", "", "tcp://127.0.0.1:0");
			GLib.Timeout.add(500, () => {
				if (!this.rpc.connected && !this.connecting) {
					this.connect_service.begin();
				}
				this.status_ticks++;
				if (this.rpc.connected && !this.connecting && !this.status_refreshing &&
						this.status_ticks % 2 == 0) {
					this.refresh_status.begin();
				}
				return true;
			});
			this.connect_service.begin();
			var hs = new void*[1];
			while (true) {
				while (GLib.MainContext.@default().iteration(false)) {
				}
				if (this.dialog != Dialog.NONE) {
					GLib.MainContext.@default().iteration(true);
					continue;
				}
				var wr = MsgWaitForMultipleObjects(0, hs, false, 100, QS_ALLINPUT);
				if (wr == WAIT_OBJECT_0 && !this.pump()) {
					break;
				}
				if (wr == WAIT_OBJECT_0 || wr == WAIT_TIMEOUT) {
					continue;
				}
				OutputDebugStringW(g_utf8_to_utf16(
					"argus-tray: %s (%u)\n".printf("MsgWait", GetLastError())));
				Sleep(200);
			}
			if (this.added) {
				Shell_NotifyIconW(NIM_DELETE, &this.nid);
				this.added = false;
			}
			return 0;
		}

		/**
		 * Drain the window queue.
		 *
		 * Same loop as Snappr ''TrayKeeper.pump''.
		 *
		 * @return false when the queue delivered ''WM_QUIT''
		 */
		private bool pump()
		{
			while (true) {
				var msg = Msg();
				if (!PeekMessageW(out msg, null, 0, 0, PM_REMOVE)) {
					return true;
				}
				if (msg.message == WM_QUIT) {
					return false;
				}
				TranslateMessage(&msg);
				DispatchMessageW(&msg);
			}
		}

		/**
		 * Create the message window and add the icon.
		 *
		 * Same sequence as Snappr ''TrayKeeper.install''.
		 *
		 * @return false when the window class or the window failed
		 */
		private bool install()
		{
			this.taskbar = RegisterWindowMessageW(g_utf8_to_utf16("TaskbarCreated"));
			var wc = WndClass() {
				proc = Tray.proc_slot,
				instance = GetModuleHandleW(null),
				class_name = g_utf8_to_utf16("ArgusAgentTray"),
			};
			if (RegisterClassW(&wc) == 0 && GetLastError() != ERROR_CLASS_ALREADY_EXISTS) {
				OutputDebugStringW(g_utf8_to_utf16(
					"argus-tray: %s (%u)\n".printf("RegisterClass", GetLastError())));
				return false;
			}
			this.hwnd = CreateWindowExW(
				WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
				g_utf8_to_utf16("ArgusAgentTray"), g_utf8_to_utf16(""),
				WS_POPUP, 0, 0, 0, 0, null, null, wc.instance, null);
			if (this.hwnd == null) {
				OutputDebugStringW(g_utf8_to_utf16(
					"argus-tray: %s (%u)\n".printf("CreateWindow", GetLastError())));
				return false;
			}
			return this.add_icon();
		}

		/**
		 * Window procedure for the tray.
		 *
		 * The taskbar id is assigned at runtime, so it is tested
		 * before the switch. Each other message goes to one helper.
		 *
		 * @param hwnd window the message was sent to
		 * @param msg window message
		 * @param wparam message parameter
		 * @param lparam message parameter
		 * @return 0 when this tray handled the message, otherwise
		 *   the default window procedure
		 */
		private int64 on_message(void* hwnd, uint32 msg, uint64 wparam, int64 lparam)
		{
			if (msg == this.taskbar && this.taskbar != 0) {
				this.on_taskbar();
				return 0;
			}
			switch (msg) {
				case WM_APP + 42:
					return this.on_icon(hwnd, lparam);

				case WM_TIMER:
					return this.on_timer(hwnd, wparam, lparam);

				case WM_COMMAND:
					return this.on_command(hwnd, wparam, lparam);

				case WM_DESTROY:
					if (this.added) {
						Shell_NotifyIconW(NIM_DELETE, &this.nid);
						this.added = false;
					}
					return 0;

				default:
					return DefWindowProcW(hwnd, msg, wparam, lparam);
			}
		}

		/**
		 * Put the icon back after Explorer restarts.
		 */
		private void on_taskbar()
		{
			this.added = false;
			this.add_icon();
			if (this.remote_active) {
				this.set_tip("Remote control active");
			}
		}

		/**
		 * Handle a click on the tray icon.
		 *
		 * A left click opens status. A right click opens the menu.
		 *
		 * @param hwnd window the message was sent to
		 * @param lparam notification code in the low word
		 * @return 0
		 */
		private int64 on_icon(void* hwnd, int64 lparam)
		{
			switch ((uint32) (lparam & 0xffff)) {
				case NIN_BALLOONUSERCLICK:
					if (this.register_status != Argus.Shared.Register.Status.NEED_PIN) {
						return 0;
					}
					this.present(true);
					return 0;

				case NIN_SELECT:
				case NIN_KEYSELECT:
				case WM_LBUTTONUP:
					SetTimer(hwnd, 1, 150, null);
					return 0;

				case WM_RBUTTONUP:
				case WM_CONTEXTMENU:
					var pt = POINT();
					GetCursorPos(out pt);
					var menu = CreatePopupMenu();
					AppendMenuW(menu, MF_STRING | MF_GRAYED, 0,
						g_utf8_to_utf16("Argus RM Agent " + Argus.VERSION));
					var status = this.tip_text;
					if (this.remote_active) {
						status = "Remote control active";
					}
					if (this.restarting) {
						status = "Restarting agent…";
					}
					if (status != "") {
						AppendMenuW(menu, MF_STRING | MF_GRAYED, 0, g_utf8_to_utf16(status));
					}
					AppendMenuW(menu, MF_SEPARATOR, 0, null);
					if (this.remote_active) {
						AppendMenuW(menu, MF_STRING, 1003, g_utf8_to_utf16("Disconnect remote control"));
					}
					var restart_flags = this.restarting ? MF_STRING | MF_GRAYED : MF_STRING;
					AppendMenuW(menu, restart_flags, 1001, g_utf8_to_utf16("Restart Agent"));
					if ((this.register_status == Argus.Shared.Register.Status.REGISTERED &&
							!this.connected && !this.remote_active) ||
						this.register_status == Argus.Shared.Register.Status.BULK_PENDING) {
						AppendMenuW(menu, MF_STRING, 1004, g_utf8_to_utf16("Reset registration"));
					}
					SetForegroundWindow(this.hwnd);
					TrackPopupMenu(menu, TPM_RIGHTBUTTON, pt.x, pt.y, 0, this.hwnd, null);
					PostMessageW(this.hwnd, WM_NULL, 0, 0);
					DestroyMenu(menu);
					return 0;

				default:
					return 0;
			}
		}

		/**
		 * Handle a timer on the tray window.
		 *
		 * Timer 1 opens registration or the status dialog.
		 *
		 * @param hwnd window the message was sent to
		 * @param wparam timer id
		 * @param lparam message parameter
		 * @return 0 when the timer was handled, otherwise the
		 *   default window procedure
		 */
		private int64 on_timer(void* hwnd, uint64 wparam, int64 lparam)
		{
			switch (wparam) {
				case 1:
					KillTimer(hwnd, 1);
					switch (this.register_status) {
						case Argus.Shared.Register.Status.LISTENING:
						case Argus.Shared.Register.Status.NEED_PIN:
						case Argus.Shared.Register.Status.BULK_PENDING:
						case Argus.Shared.Register.Status.REJECTED:
							if (this.connected) {
								break;
							}
							this.present(true);
							return 0;

						default:
							break;
					}
					if (this.register_status != Argus.Shared.Register.Status.REGISTERED &&
							!this.connected) {
						return 0;
					}
					if (!this.gtk_up) {
						Adw.init();
						this.gtk_up = true;
						var screen = (!) Gdk.Display.get_default();
						Gtk.IconTheme.get_for_display(screen).add_resource_path(
							"/argusrm/icons");
						var windows_style = new Gtk.CssProvider();
						windows_style.load_from_resource("/argusrm/windows.css");
						Gtk.StyleContext.add_provider_for_display(
							screen, windows_style,
							Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
					}
					if (this.link_attempt || this.restarting) {
						if (this.dialog != Dialog.NONE && this.dialog != Dialog.REGISTRATION) {
							this.dialog = Dialog.CONNECTING;
							this.status_notice.present(null);
							return 0;
						}
						if (this.dialog == Dialog.REGISTRATION && this.registration != null) {
							this.registration.request_close();
						}
						var left = 8;
						if (this.attempt_until != 0) {
							var remain = this.attempt_until - GLib.get_monotonic_time();
							left = (int) ((remain + 999999) / 1000000);
							if (left < 0) {
								left = 0;
							}
							if (left > 30) {
								left = 30;
							}
						}
						var unit = "seconds";
						if (left == 1) {
							unit = "second";
						}
						var host_line = "";
						if (this.attempt_host != "") {
							host_line = "Trying to connect to " + this.attempt_host + "\n\n";
						}
						this.status_notice = new Argus.Shared.Notice(
							"Connecting",
							host_line + "Trying for " + left.to_string() + " " + unit);
						this.status_notice.title = "Argus RM Agent " + Argus.VERSION;
						this.dialog = Dialog.CONNECTING;
						this.status_notice.responded.connect((response) => {
							if (response == "restart") {
								PostMessageW(this.hwnd, WM_COMMAND, 1001, 0);
							}
							if (response != "retry" || !this.rpc.connected) {
								return;
							}
							this.version_retry = true;
							this.status_notice.heading_label.label = "Trying the server again.";
							try {
								this.rpc.call_sync(new OLLMrpc.Request() {
									method = "AgentService.retry"
								});
							} catch (GLib.Error e) {
								this.version_retry = false;
								this.status_notice.heading_label.label = "Could not try the server again.";
								this.status_notice.body_label.label = e.message;
								this.status_notice.body_label.visible = true;
								this.status_notice.actions.visible = false;
								var notice = this.status_notice;
								GLib.Timeout.add_seconds(4, () => {
									if (this.status_notice == notice &&
											this.dialog != Dialog.REGISTRATION) {
										notice.close();
									}
									return false;
								});
							}
						});
						var opened = this.status_notice;
						this.status_notice.closed.connect(() => {
							if (this.status_notice != opened) {
								return;
							}
							if (this.dialog != Dialog.REGISTRATION) {
								this.dialog = Dialog.NONE;
							}
						});
						var notice = this.status_notice;
						GLib.Timeout.add_seconds(1, () => {
							if (this.dialog != Dialog.CONNECTING ||
									this.version_retry ||
									this.status_notice != notice) {
								return false;
							}
							var tick = 8;
							if (this.attempt_until != 0) {
								var remain = this.attempt_until - GLib.get_monotonic_time();
								tick = (int) ((remain + 999999) / 1000000);
								if (tick < 0) {
									tick = 0;
								}
								if (tick > 30) {
									tick = 30;
								}
							}
							var tick_unit = "seconds";
							if (tick == 1) {
								tick_unit = "second";
							}
							var tick_host = "";
							if (this.attempt_host != "") {
								tick_host = "Trying to connect to " + this.attempt_host + "\n\n";
							}
							notice.body_label.label =
								tick_host + "Trying for " + tick.to_string() + " " + tick_unit;
							notice.body_label.visible = true;
							return true;
						});
						this.status_notice.present(null);
						return 0;
					}
					var version_mismatch = this.register_status ==
						Argus.Shared.Register.Status.REGISTERED &&
						!this.connected && this.server_newer;
					if (this.dialog != Dialog.NONE && this.dialog != Dialog.REGISTRATION) {
						this.status_notice.present(null);
						return 0;
					}
					if (this.dialog == Dialog.REGISTRATION && this.registration != null) {
						this.registration.request_close();
					}
					if (this.register_status == Argus.Shared.Register.Status.REGISTERED &&
							!this.connected && !version_mismatch && !this.restarting) {
						this.status_notice = new Argus.Shared.Notice("The agent is not connected",
							"Disconnected\n\nUse the menu to reset registration if you need to.");
						this.status_notice.title = "Argus RM Agent " + Argus.VERSION;
						this.status_notice.add_response("restart", "Restart");
						this.dialog = Dialog.NOT_CONNECTED;
						var opened = this.status_notice;
						this.status_notice.closed.connect(() => {
							if (this.status_notice != opened) {
								return;
							}
							if (this.dialog != Dialog.REGISTRATION) {
								this.dialog = Dialog.NONE;
							}
						});
						this.status_notice.present(null);
						return 0;
					}
					var heading = this.restarting ? "Argus agent is restarting" : "Argus agent is running";
					var detail = this.tip_text != "" ? this.tip_text : "Not connected to the management server.";
					if (this.register_status == Argus.Shared.Register.Status.REGISTERED &&
							!this.connected) {
						heading = "Argus agent is not connected";
					}
					var offer_register = 
						(this.register_status != Argus.Shared.Register.Status.REGISTERED || !this.connected) &&
						!version_mismatch;

					this.status_notice = new Argus.Shared.Notice(heading, detail);
					this.status_notice.title =
						"Argus Remote Management Agent " + Argus.VERSION;
					if (this.connected) {
						this.status_notice.logo.visible = true;
					}
					if (this.remote_active) {
						this.status_notice.add_response("disconnect", "Disconnect remote control");
					}
					if (version_mismatch && !this.restarting) {
						this.status_notice.add_response("restart", "Restart");
					}
					if (version_mismatch) {
						this.status_notice.add_response("retry", "Retry", false);
					}
					if (offer_register) {
						this.status_notice.add_response("register", "Register");
					}
					if (this.status_notice.actions.get_first_child() == null) {
						this.status_notice.actions.visible = false;
					}
					this.status_notice.responded.connect((response) => {
						if (response == "disconnect") {
							PostMessageW(this.hwnd, WM_COMMAND, 1003, 0);
						}
						if (response == "restart") {
							PostMessageW(this.hwnd, WM_COMMAND, 1001, 0);
						}
						if (response == "retry" && this.rpc.connected) {
							this.version_retry = true;
							this.status_notice.heading_label.label = "Trying the server again.";
							try {
								this.rpc.call_sync(new OLLMrpc.Request() {
									method = "AgentService.retry"
								});
							} catch (GLib.Error e) {
								this.version_retry = false;
								this.status_notice.heading_label.label =
									"Could not try the server again.";
								this.status_notice.body_label.label = e.message;
								this.status_notice.body_label.visible = true;
								this.status_notice.actions.visible = false;
								var notice = this.status_notice;
								GLib.Timeout.add_seconds(4, () => {
									if (this.status_notice == notice &&
											this.dialog != Dialog.REGISTRATION) {
										notice.close();
									}
									return false;
								});
							}
						}
						if (response == "register") {
							this.status_notice.close();
							this.present(true);
						}
					});
					this.dialog = Dialog.STATUS;
					if (this.register_status == Argus.Shared.Register.Status.REGISTERED &&
							!this.connected) {
						this.dialog = Dialog.NOT_CONNECTED;
					}
					var opened = this.status_notice;
					this.status_notice.closed.connect(() => {
						if (this.status_notice != opened) {
							return;
						}
						if (this.dialog != Dialog.REGISTRATION) {
							this.dialog = Dialog.NONE;
						}
						this.version_retry = false;
					});
					this.status_notice.present(null);
					return 0;

				default:
					return DefWindowProcW(hwnd, WM_TIMER, wparam, lparam);
			}
		}

		/**
		 * Handle a menu command.
		 *
		 * 1001 restarts the service elevated. 1002 opens
		 * registration.
		 *
		 * @param hwnd window the message was sent to
		 * @param wparam command id in the low word
		 * @param lparam message parameter
		 * @return 0 when the command was handled, otherwise the
		 *   default window procedure
		 */
		private int64 on_command(void* hwnd, uint64 wparam, int64 lparam)
		{
			switch ((uint32) (wparam & 0xffff)) {
				case 1001:
					if (this.restarting) {
						return 0;
					}
					var exe_buf = g_utf8_to_utf16(string.nfill(259, ' '));
					if (GetModuleFileNameW(null, exe_buf, 260) == 0) {
						return 0;
					}
					var exe_path = "";
					try {
						exe_path = exe_buf.to_utf8();
					} catch (GLib.ConvertError e) {
						return 0;
					}
					var slash = exe_path.last_index_of("\\");
					var dir_w = g_utf8_to_utf16(slash > 0 ? exe_path.substring(0, slash) : "");
					var verb_w = g_utf8_to_utf16("runas");
					var params_w = g_utf8_to_utf16("--restart");
					var sei = Win32.SHELLEXECUTEINFOW() {
						cbSize = (uint32) sizeof(Win32.SHELLEXECUTEINFOW),
						fMask = SEE_MASK_NOCLOSEPROCESS | SEE_MASK_FLAG_NO_UI,
						hwnd = this.hwnd,
						lpVerb = verb_w,
						lpFile = exe_buf,
						lpParameters = params_w,
						nShow = SW_SHOWNORMAL,
					};
					if (slash > 0) {
						sei.lpDirectory = dir_w;
					}
					if (!ShellExecuteExW(ref sei)) {
						var err = GetLastError();
						var title = "Could not restart the Argus agent service";
						var detail = "Error %u.".printf(err);
						if (err == ERROR_CANCELLED) {
							title = "Could not restart service";
							detail = "I need administrator privileges to do that.";
						}
						if (!this.gtk_up) {
							Adw.init();
							this.gtk_up = true;
							var screen = (!) Gdk.Display.get_default();
							Gtk.IconTheme.get_for_display(screen).add_resource_path(
								"/argusrm/icons");
							var windows_style = new Gtk.CssProvider();
							windows_style.load_from_resource("/argusrm/windows.css");
							Gtk.StyleContext.add_provider_for_display(
								screen, windows_style,
								Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
						}
						if (this.dialog == Dialog.NONE) {
							this.status_notice = new Argus.Shared.Notice(title, detail);
							this.status_notice.title = "Argus RM Agent " + Argus.VERSION;
							this.status_notice.add_response("ok", "OK");
							this.dialog = Dialog.STATUS;
							var opened = this.status_notice;
							this.status_notice.closed.connect(() => {
								if (this.status_notice == opened &&
										this.dialog != Dialog.REGISTRATION) {
									this.dialog = Dialog.NONE;
								}
							});
							this.status_notice.present(null);
						}
						return 0;
					}
					this.restarting = true;
					this.set_tip("Restarting agent…");
					if (sei.hProcess == null) {
						this.restarting = false;
						return 0;
					}
					this.restart_proc = sei.hProcess;
					GLib.Timeout.add(200, () => {
						if (this.restart_proc == null) {
							return false;
						}
						if (WaitForSingleObject(this.restart_proc, 0) != WAIT_OBJECT_0) {
							return true;
						}
						var code = (uint32) 1;
						GetExitCodeProcess(this.restart_proc, (void*) (&code));
						CloseHandle(this.restart_proc);
						this.restart_proc = null;
						this.restarting = false;
						if (code == 0) {
							this.set_tip("Starting up");
							this.balloon(
								"Argus RM Agent " + Argus.VERSION,
								"The agent service has been restarted.");
							return false;
						}
						if (this.connected) {
							this.set_tip("Connected to management server");
						} else if (this.register_status == Argus.Shared.Register.Status.REGISTERED) {
							this.set_tip("Disconnected");
						} else if (this.tip_text != "") {
							this.set_tip(this.tip_text);
						}
						if (!this.gtk_up) {
							Adw.init();
							this.gtk_up = true;
							var screen = (!) Gdk.Display.get_default();
							Gtk.IconTheme.get_for_display(screen).add_resource_path(
								"/argusrm/icons");
							var windows_style = new Gtk.CssProvider();
							windows_style.load_from_resource("/argusrm/windows.css");
							Gtk.StyleContext.add_provider_for_display(
								screen, windows_style,
								Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
						}
						if (this.dialog != Dialog.NONE) {
							return false;
						}
						var detail = "Restart exited with code %u.".printf(code);
						switch (code) {
							case 5:
								detail = "Administrator access was not granted.";
								break;

							case 1060:
								detail = "The Argus agent service is not installed.";
								break;

							default:
								break;
						}
						this.status_notice = new Argus.Shared.Notice(
							"Could not restart the Argus agent service", detail);
						this.status_notice.title =
							"Argus Remote Management Agent " + Argus.VERSION;
						this.status_notice.add_response("ok", "OK");
						this.dialog = Dialog.STATUS;
						var opened = this.status_notice;
						this.status_notice.closed.connect(() => {
							if (this.status_notice == opened &&
									this.dialog != Dialog.REGISTRATION) {
								this.dialog = Dialog.NONE;
							}
						});
						this.status_notice.present(null);
						return false;
					});
					return 0;

				case 1002:
					this.present(true);
					return 0;

				case 1003:
					this.remote_active = false;
					if (this.connected) {
						this.set_tip("Connected to management server");
					} else if (this.register_status == Argus.Shared.Register.Status.REGISTERED) {
						this.set_tip("Disconnected");
					} else if (this.tip_text != "") {
						this.set_tip(this.tip_text);
					}
					if (!this.rpc.connected) {
						return 0;
					}
					try {
						this.rpc.call_sync(new OLLMrpc.Request() {
							method = "AgentService.disconnect"
						});
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
					return 0;

				case 1004:
					if (!this.rpc.connected) {
						return 0;
					}
					try {
						this.rpc.call_sync(new OLLMrpc.Request() {
							method = "AgentService.reset_registration"
						});
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
					return 0;

				default:
					return DefWindowProcW(hwnd, WM_COMMAND, wparam, lparam);
			}
		}

		/**
		 * Load the notification icon.
		 *
		 * Same fallback as Snappr ''TrayKeeper.load_icon'': the
		 * module resource, then resource 1, then the system icon.
		 *
		 * @return the icon handle from those calls
		 */
		private void* load_icon()
		{
			var icon = LoadImageW(
				GetModuleHandleW(null), g_utf8_to_utf16("IDI_APP_ICON"),
				IMAGE_ICON, 0, 0, LR_DEFAULTSIZE);
			if (icon != null) {
				return icon;
			}
			icon = LoadIconW(GetModuleHandleW(null), (void*) (intptr) 1);
			if (icon != null) {
				return icon;
			}
			return LoadIconW(null, (void*) (intptr) 32512);
		}

		/**
		 * Add the notification icon for this window.
		 *
		 * Same ''NIM_ADD'', ''NIM_SETVERSION'', and ''NIM_MODIFY''
		 * sequence as Snappr ''TrayKeeper.add_icon''.
		 *
		 * @return false when ''NIM_ADD'' fails
		 */
		private bool add_icon()
		{
			if (this.hwnd == null) {
				return false;
			}
			this.nid = Win32.NotifyIcon() {
				cb_size = (uint32) sizeof(Win32.NotifyIcon),
				hwnd = this.hwnd,
				id = 1,
				flags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_SHOWTIP,
				callback = this.tray_msg,
				icon = this.load_icon(),
			};
			copy_wide(&this.nid.tip[0],
				g_utf8_to_utf16("Argus RM Agent " + Argus.VERSION + "\nStarting up"), 127);
			this.nid.tip[127] = 0;
			if (!Shell_NotifyIconW(NIM_ADD, &this.nid)) {
				OutputDebugStringW(g_utf8_to_utf16(
					"argus-tray: %s (%u)\n".printf("NIM_ADD", GetLastError())));
				return false;
			}
			this.nid.version = NOTIFYICON_VERSION_4;
			Shell_NotifyIconW(NIM_SETVERSION, &this.nid);
			this.nid.flags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_SHOWTIP;
			Shell_NotifyIconW(NIM_MODIFY, &this.nid);
			this.added = true;
			return true;
		}

		/**
		 * Set the tray tip.
		 *
		 * Same ''NIM_MODIFY'' as Snappr ''TrayKeeper.set_tip''.
		 * The first line is ''Argus RM Agent'' and the release. The
		 * status sentence follows it.
		 *
		 * @param text status sentence, after the release line
		 */
		private void set_tip(string text)
		{
			if (!this.added) {
				return;
			}
			var shown = "Argus RM Agent " + Argus.VERSION;
			if (text != "") {
				shown = shown + "\n" + text;
			}
			try {
				copy_wide(&this.nid.tip[0], "".to_utf16(), 127);
			} catch (GLib.ConvertError e) {
				return;
			}
			this.nid.tip[127] = 0;
			this.nid.flags = NIF_TIP | NIF_SHOWTIP;
			Shell_NotifyIconW(NIM_MODIFY, &this.nid);
			try {
				copy_wide(&this.nid.tip[0], shown.to_utf16(), 127);
			} catch (GLib.ConvertError e) {
				return;
			}
			this.nid.tip[127] = 0;
			this.nid.flags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_SHOWTIP;
			Shell_NotifyIconW(NIM_MODIFY, &this.nid);
		}

		/**
		 * Show a tray balloon.
		 *
		 * Same ''NIF_INFO'' modify as Snappr ''TrayKeeper.balloon''.
		 *
		 * @param title balloon title
		 * @param body balloon text
		 */
		private void balloon(string title, string body)
		{
			if (!this.added) {
				return;
			}
			var tip = Win32.NotifyIcon() {
				cb_size = (uint32) sizeof(Win32.NotifyIcon),
				hwnd = this.hwnd,
				id = 1,
				flags = NIF_INFO,
				info_flags = NIIF_INFO,
			};
			try {
				copy_wide(&tip.info_title[0], title.to_utf16(), 63);
				tip.info_title[63] = 0;
				copy_wide(&tip.info[0], body.to_utf16(), 255);
			} catch (GLib.ConvertError e) {
				return;
			}
			tip.info[255] = 0;
			Shell_NotifyIconW(NIM_MODIFY, &tip);
			if (this.tip_text != "") {
				this.set_tip(this.tip_text);
			}
		}

		/**
		 * Present the registration window.
		 *
		 * A registered machine uses the left-click timer for the
		 * connecting and status windows. This opens the listening or
		 * PIN window. The six digits are written to the service.
		 *
		 * @param open_registration true opens registration even when
		 *   the machine is already registered
		 */
		private void present(bool open_registration = false)
		{
			if (!this.gtk_up) {
				Adw.init();
				this.gtk_up = true;
				var screen = (!) Gdk.Display.get_default();
				Gtk.IconTheme.get_for_display(screen).add_resource_path("/argusrm/icons");
				var windows_style = new Gtk.CssProvider();
				windows_style.load_from_resource("/argusrm/windows.css");
				Gtk.StyleContext.add_provider_for_display(
					screen, windows_style,
					Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
			}
			if (this.register_status == Argus.Shared.Register.Status.REGISTERED &&
					!open_registration) {
				return;
			}
			if (this.dialog != Dialog.NONE &&
					this.dialog != Dialog.REGISTRATION &&
					this.status_notice != null) {
				this.status_notice.close();
			}
			if (this.dialog != Dialog.REGISTRATION) {
				this.registration = new Argus.Shared.RegisterWindow();
				this.registration.use_pipe = true;
				this.registration.listen_heading = "Not registered";
				if (this.register_status == Argus.Shared.Register.Status.BULK_PENDING) {
					this.registration.listen_heading = "Waiting for approval";
				}
				if (this.register_status == Argus.Shared.Register.Status.REJECTED) {
					this.registration.listen_heading = "Registration rejected";
				}
				this.registration.listening_ui =
					this.register_status == Argus.Shared.Register.Status.LISTENING ||
					this.register_status == Argus.Shared.Register.Status.BULK_PENDING ||
					this.register_status == Argus.Shared.Register.Status.REJECTED;
				this.registration.title = "Argus RM Agent " + Argus.VERSION;
				this.registration.send_pin.connect((pin, hostport) => {
					this.submitted = true;
					if (!this.rpc.connected) {
						this.registration.pipe_code =
							(int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
						return;
					}
					try {
						var resp = this.rpc.call_sync(new OLLMrpc.Request() {
							method = "AgentService.register",
							args = OLLMrpc.args("ss", pin, hostport)
						});
						if (resp.error != null) {
							this.registration.pipe_code = resp.error.code;
							return;
						}
						var code = resp.retval.get_int();
						if (code == 0) {
							this.register_status = Argus.Shared.Register.Status.REGISTERED;
						}
						this.registration.pipe_code = code;
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
						this.registration.pipe_code =
							(int) OLLMrpc.RpcErrorCode.INTERNAL_ERROR;
					}
				});
				this.dialog = Dialog.REGISTRATION;
				var window = this.registration;
				this.registration.closed.connect(() => {
					if (this.registration == window &&
							this.dialog == Dialog.REGISTRATION) {
						this.dialog = Dialog.NONE;
					}
				});
				this.waiting_service = true;
				this.registration.show_add();
				if (this.rpc.connected) {
					this.waiting_service = false;
					this.registration.show_add();
				}
			}
			if (this.register_status == Argus.Shared.Register.Status.NEED_PIN &&
				this.attempt_host != "") {
				var mark = this.attempt_host.last_index_of(":");
				var parsed = 0;
				if (mark > 0 &&
					int.try_parse(this.attempt_host.substring(mark + 1), out parsed) &&
					parsed > 0 && parsed < 65536) {
					var pin_host = this.attempt_host.substring(0, mark);
					this.registration.listening_ui = false;
					this.registration.title =
						"Connect to management server " + Argus.VERSION;
					this.registration.reg.adopt_probed_server(pin_host, (uint16) parsed);
				}
			}
			if (this.register_status == Argus.Shared.Register.Status.LISTENING &&
				this.registration.reg.phase == Argus.Shared.Register.Phase.AWAITING_PIN) {
				this.registration.listening_ui = true;
				this.registration.show_add();
			}
			if (this.register_status == Argus.Shared.Register.Status.BULK_PENDING) {
				this.registration.listen_heading = "Waiting for approval";
				this.registration.listening_ui = true;
				this.registration.show_add();
			}
			if (this.register_status == Argus.Shared.Register.Status.REJECTED) {
				this.registration.listen_heading = "Registration rejected";
				this.registration.listening_ui = true;
				this.registration.show_add();
			}
			this.registration.present(null);
		}
	}
}
