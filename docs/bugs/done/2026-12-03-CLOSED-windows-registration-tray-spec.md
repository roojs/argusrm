# Windows tray registration — match spec in windows-registration.md

**Status:** ✅ (2026-12-04 — user confirmed the tray registration matches the spec.)

### User decisions required

None.

### User reported

- **Reset registration** (menu only while **Disconnected**): clears local registration and returns the machine to **Not registered — listening for server broadcast**. Confirmed.
- Bulk auto-enroll on Windows uses pin `0000` and the same `Register.try_batch` / `Offering.status` path as Linux. Confirmed.

### Target

`docs/windows-registration.md` describes the intended Windows registration and tray behaviour after install, through PIN and bulk paths, boot, link drops, balloons, and controller bulk completion states.

### Gaps — current code vs spec

#### Unregistered machine — listen first, no auto window

- The tray calls `present()` when the service reports unregistered (`Tray.vala` after `AgentService.status`), which opens a **Connecting** notice with “Trying to connect to the management server” even though there is no saved server and nothing is dialing.
- Spec: no window on startup; constant listen in the service/tray; left click opens the **listening** window only.
- On Windows the service `hold()`s without a certificate and does **not** keep `Browse` running (`Application.vala`); discovery only starts when the user opens `RegisterWindow` from the tray.
- Spec: listen continues with the window closed, negligible overhead.

#### Tray icon, hover text, and menu (unregistered)

- Initial tray tip is **Register** (`Tray.add_icon`); status tip is **Not registered** from `TrayServer.status`.
- Spec: bird tray icon unchanged; hover and grey menu line **Not registered — listening for server broadcast**; menu is **Restart Agent** only (no **Register…**, no **Reset registration** until disconnected with a saved cert).
- Menu still offers **Register…** when disconnected or unregistered (`Tray.on_icon`).

#### Listening window chrome

- `RegisterWindow` title is **Connect to management server**; body is “Looking for a management server…” with server CLI hint and **Enter IP/domain to connect to**.
- Spec: title **Argus RM Agent**; large **Disconnected**; line **(timer) Listening for server broadcast (i)** with tooltip “Turn on registration broadcast on the server”; sole button **Manual connect** (replaces address button label).

#### PIN broadcast — notification only, tray line, no auto window

- No Windows toast/notification for registration PIN; opening registration still goes through **Connecting** or immediate `RegisterWindow` from the tray.
- Spec: PIN broadcast sets tray to **Not registered — need pin registration** (hover + menu); toast **Enter the registration PIN**; window opens only from toast click or tray click; line holds until broadcast ends, then back to listening line.
- Service/tray do not distinguish PIN registration broadcast from idle browse today.

#### Bulk broadcast — auto enroll and tray line

- Windows never calls `Register.try_batch`; bulk is Linux CLI only.
- Spec: detect bulk registration broadcast; enroll with pin `0000` without opening PIN UI; toast **Bulk registration pending**; tray **Not registered — waiting for approval** until accept/reject; reject returns to listening line.
- No poll of `Offering.status` from the Windows agent after provisional enroll (Linux `try_batch` polls management port).

#### Link down on a registered machine

- Left-click status offers **Register** and **Restart** when disconnected (`Tray.on_timer`).
- Spec: no registration on link drop. For 30 seconds the dialog says **Trying to reconnect** and counts down. After that, left click **The agent is not connected**, body **Disconnected**, hint to use menu for **Reset registration**, single **Restart** button.
- Menu lacks **Reset registration** when disconnected; no RPC to clear cert and return to listening. Spec: **Reset registration** only on the menu in disconnected (registered-but-not-linked) states, not while unregistered listening.

#### Boot and silent **Connecting** in the tray

- No distinct **Connecting** hover/menu line while the management link is coming up after boot.
- Spec: registered boot matches link drop → hover says **Trying to reconnect** for 30 seconds (no window until click); click shows **Trying to reconnect** and the time left; success auto-closes; after 30 seconds the click dialog is not-connected.

#### Connect / disconnect balloons and flapping

- Balloons exist for remote control and service restart success only (`Tray.balloon`).
- Spec: balloon on **Connected to management server** and on **Disconnected**; suppress both for 24 hours after more than two up/down transitions within one hour (hover/menu still update).

#### Restart refused — copy

- UAC cancel uses heading **Could not request administrator access** and **Administrator access was not granted.**
- Spec: **Could not restart service** / **I need administrator privileges to do that.**

#### Connected / running dialogs — titles

- Notices use **Argus Remote Management Agent** + version in the header.
- Spec mixes **Argus RM Agent** on several windows; align new registration/connecting/not-connected notices with spec (version only where doc still shows it on connected legacy notice — spec section “icon after accepted” still says Remote Management Agent; registration path says Argus RM Agent).

#### Controller bulk **Pending** after Accept

- **Accept** removes rows from the pending list immediately (`Offering.accept` + `Pending.decide`); no **pending agent completion** or **failed** column; rows can be ticked again on new enrolls only as new rows.
- Spec: after Accept, tick becomes a status column (**pending agent completion**); row not tickable again; **failed** if agent never completes; re-enroll from same machine while bulk open auto-accepts and returns status to **pending agent completion**.

#### Controller **Add agent** dialog (reference only for Windows)

- Pairing dialog header is still **Register** + version; progress bar not “N seconds left” label.
- Spec shows large PIN, timer, **47 seconds left** — optional controller polish; Windows work does not depend on it but doc should stay accurate when controller is updated.

### Proposed fix

Edits are **Remove** / **Replace with** / **Add** from the tree (`docs/guide-to-writing-plans.md`). Phases **1–4** below are the approval unit; land **§6+** after Phase **1** is in tree if you split implementation.

### ✔️ Phase 1 — unregistered listen + tray baseline

### 0. `shared/Register.vala` — `Register.Status` (tray process, not tip strings)

**Where:** on `Register`, after `enum Phase`.

`LISTENING` is not the default: until browse is running, status stays **`IDLE`**. Service sets **`LISTENING`** when unregistered browse poll starts (§7). **`REGISTERED`** replaces the separate cert-derived `registered` flag in tray RPC (`agent.status` **`bsi`**: connected, tip, status).

#### Add

```vala
		public enum Status {
			IDLE,
			LISTENING,
			NEED_PIN,
			BULK_PENDING,
			REGISTERED,
		}

		public Status status { get; set; default = Status.IDLE; }
```

### 1. `agent/Application.vala` — Windows service without certificate

**Where:** `command_line`, `#else` branch after `client.pem` test (~587–590).

#### Remove

```vala
			if (!GLib.FileUtils.test(cert, GLib.FileTest.EXISTS)) {
				this.hold();
				return 0;
			}
```

#### Replace with

```vala
			if (!GLib.FileUtils.test(cert, GLib.FileTest.EXISTS)) {
				this.browse.start();
				this.state_changed();
				GLib.Timeout.add(200, () => {
					this.browse.poll();
					return true;
				});
				this.hold();
				return 0;
			}
```

### 2. `agent/windows/tray/Tray.vala` — `connect_service` must not open UI

**Where:** `connect_service`, after failed hello and after successful status.

#### Remove

```vala
				if (!this.started && this.waits >= 10) {
					this.started = true;
					this.present();
				}
```

#### Remove

```vala
			if (!this.started) {
				this.started = true;
				if (!this.registered) {
					this.present();
				}
			}
```

#### Replace with

```vala
			if (!this.started) {
				this.started = true;
			}
```

### 3. `agent/windows/tray/Tray.vala` — `agent.status` must not open UI

**Where:** `run()`, `this.rpc.notification.connect`, `agent.status` handler.

#### Remove

```vala
				if (!this.started) {
					this.started = true;
					if (!this.registered) {
						this.present();
					}
				}
```

#### Remove

```vala
				if (notif.method != "agent.status" || notif.args.size < 3) {
					return;
				}
				this.registered = notif.args.get(0).get_boolean();
				this.connected = notif.args.get(1).get_boolean();
				this.tip_text = notif.args.get(2).get_string();
```

#### Replace with

```vala
				if (notif.method != "agent.status" || notif.args.size < 3) {
					return;
				}
				this.connected = notif.args.get(0).get_boolean();
				this.tip_text = notif.args.get(1).get_string();
				this.register_status = (Argus.Shared.Register.Status) notif.args.get(2).get_int();
```

#### Add — fields (with other tray fields)

```vala
		private Argus.Shared.Register.Status register_status = Argus.Shared.Register.Status.IDLE;
		private Argus.Shared.Register.Status last_register_status = Argus.Shared.Register.Status.IDLE;
```

### 3b. `agent/windows/tray/Tray.vala` — `connect_service` uses `bsi` status reply

**Where:** `connect_service`, `AgentService.status` `retval` parse.

#### Remove

```vala
				var info = (string[]) resp.retval;
				if (info.length >= 3) {
					this.registered = info[0] == "1";
					this.connected = info[1] == "1";
					this.tip_text = info[2];
					this.set_tip(this.tip_text);
				}
```

#### Replace with

```vala
				var info = (string[]) resp.retval;
				if (info.length >= 3) {
					this.connected = info[0] == "1";
					this.tip_text = info[1];
					this.register_status = (Argus.Shared.Register.Status) int.parse(info[2]);
					this.set_tip(this.tip_text);
				}
```

### 3c. `agent/windows/tray/Tray.vala` — drop `registered` bool

**Where:** tray fields. Use `register_status == Argus.Shared.Register.Status.REGISTERED` (or `!=`) instead of `this.registered` everywhere in this file.

#### Remove

```vala
		private bool registered = false;
```

### 4. `agent/windows/tray/Tray.vala` — initial tray tip

**Where:** `add_icon`, `NIM_ADD` tip text.

#### Remove

```vala
			copy_wide(&this.nid.tip[0], g_utf8_to_utf16("Register"), 127);
```

#### Replace with

```vala
			copy_wide(&this.nid.tip[0], g_utf8_to_utf16("Not registered — listening for server broadcast"), 127);
```

### 5. `agent/windows/tray/Tray.vala` — drop **Register…** from context menu

**Where:** `on_icon`, `WM_RBUTTONUP`, before `TrackPopupMenu`.

#### Remove

```vala
					if ((!this.registered || !this.connected) && !version_mismatch) {
						AppendMenuW(menu, MF_STRING, 1002, g_utf8_to_utf16("Register…"));
					}
```

### ✔️ Phase 2 — broadcast enroll and tray tips

### 6. `agent/Application.vala` — drop service poll (lives on `TrayServer`)

**Where:** same `#else` no-cert block as §1 — after §1 lands, apply this **Replace** so browse is not polled twice.

#### Remove

```vala
			if (!GLib.FileUtils.test(cert, GLib.FileTest.EXISTS)) {
				this.browse.start();
				this.state_changed();
				GLib.Timeout.add(200, () => {
					this.browse.poll();
					return true;
				});
				this.hold();
				return 0;
			}
```

#### Replace with

```vala
			if (!GLib.FileUtils.test(cert, GLib.FileTest.EXISTS)) {
				this.browse.start();
				this.state_changed();
				this.hold();
				return 0;
			}
```

### 7. `agent/windows/TrayServer.vala` — one `Register`, browse poll, tips from `phase` / `pending`

**Where:** fields after `ticks`; start of `start()` after `this.service = service`; `add_class`; `state_changed` lambda; new `browse_poll`; `status()`; `register()`; `reset_registration`.

#### Add — fields

```vala
		internal Argus.Shared.Register registration;
		private uint browse_poll_id;
		private bool browse_enroll_busy;
```

#### Add — start of `start()`, after `this.service = service;`

```vala
			this.registration = new Argus.Shared.Register() {
				data_dir = this.application.data_dir,
				client_db = this.application.client_db,
				host_name = GLib.Environment.get_host_name(),
			};
```

#### Remove

```vala
			OLLMrpc.Request.add_class(
				"AgentService", typeof(TrayServer),
				"hello", "is",
				"status", "",
				"retry", "",
				"register", "ss",
				"disconnect", ""
			);
```

#### Replace with

```vala
			OLLMrpc.Request.add_class(
				"AgentService", typeof(TrayServer),
				"hello", "is",
				"status", "",
				"retry", "",
				"register", "ss",
				"disconnect", "",
				"reset_registration", ""
			);
```

#### Add — end of `start()`, after `this.tick_id = GLib.Timeout.add_seconds(1, this.tick);`

```vala
			var dir = GLib.Path.build_filename(GLib.Environment.get_user_data_dir(), "argus");
			var cert = GLib.Path.build_filename(dir, "client.pem");
			if (!GLib.FileUtils.test(cert, GLib.FileTest.EXISTS)) {
				this.browse_poll_id = GLib.Timeout.add(200, this.browse_poll);
				this.registration.status = Argus.Shared.Register.Status.LISTENING;
				this.application.state_changed();
			} else {
				this.registration.status = Argus.Shared.Register.Status.REGISTERED;
			}
```

Browse hit → enroll: `browse.poll()` on the main loop; `try_connection` / `try_batch` on **one** worker thread (`browse_enroll_thread`) like Linux CLI. Tray **process** uses **`Register.status`** on `TrayServer.registration`; display strings come from **`tray_tip`** only. Registered link drop still uses `status_notice` (`Connecting` / version text).

#### Add — `tray_tip`

```vala
		private string tray_tip(bool linked)
		{
			var reg = this.registration;
			if (reg == null) {
				return "Not registered";
			}
			if (reg.status == Argus.Shared.Register.Status.REGISTERED) {
				if (linked) {
					return "Connected to management server";
				}
				return this.application.status_notice != "" ?
					this.application.status_notice : "Disconnected";
			}
			if (reg.status == Argus.Shared.Register.Status.IDLE) {
				return "Not registered";
			}
			switch (reg.status) {
				case Argus.Shared.Register.Status.LISTENING:
					return "Not registered — listening for server broadcast";
				case Argus.Shared.Register.Status.NEED_PIN:
					return "Not registered — need pin registration";
				case Argus.Shared.Register.Status.BULK_PENDING:
					return "Not registered — waiting for approval";
				default:
					return "Not registered";
			}
		}
```

#### Add — `browse_line_address` (parse helper)

```vala
		private bool browse_line_address(
			string line, out string host, out uint16 port)
		{
			host = "";
			port = 0;
			if (line == "" || line == "none") {
				return false;
			}
			var split = line.index_of("\n");
			if (split < 1) {
				return false;
			}
			var hostport = line.substring(split + 1);
			var colon = hostport.last_index_of(":");
			if (colon < 1) {
				return false;
			}
			host = hostport.substring(0, colon);
			var port_int = 0;
			if (!int.try_parse(hostport.substring(colon + 1), out port_int) ||
				port_int < 1 || port_int > 65535) {
				return false;
			}
			port = (uint16) port_int;
			return true;
		}
```

#### Add — `browse_poll` and `browse_enroll_thread` (worker body)

```vala
		private bool browse_poll()
		{
			if (this.browse_enroll_busy) {
				return true;
			}
			var host = "";
			uint16 port = 0;
			if (!this.browse_line_address(
					this.application.browse.poll(), out host, out port)) {
				return true;
			}
			this.browse_enroll_busy = true;
			var tray = this;
			new GLib.Thread<int>("win-browse-enroll", () => {
				tray.browse_enroll_thread(host, port);
				return 0;
			});
			return true;
		}

		private void browse_enroll_thread(string host, uint16 port)
		{
			var reg = this.registration;
			var app = this.application;
			reg.batch = true;
			var code = reg.try_connection(host, port, "0000");
			var batch_code = -1;
			var pending_path = code == 0 && reg.pending;
			if (pending_path) {
				GLib.Idle.add(() => {
					reg.status = Argus.Shared.Register.Status.BULK_PENDING;
					app.state_changed();
					return false;
				});
				batch_code = reg.try_batch(host, port);
			}
			GLib.Idle.add(() => {
				this.browse_enroll_busy = false;
				if (reg.detail == "number rejected") {
					reg.adopt_probed_server(host, port);
					reg.status = Argus.Shared.Register.Status.NEED_PIN;
					app.state_changed();
					return false;
				}
				if (code != 0) {
					return false;
				}
				if (pending_path && batch_code != 0) {
					reg.status = Argus.Shared.Register.Status.LISTENING;
					app.state_changed();
					return false;
				}
				var row = new Argus.Agent.SQT.Server() {
					data_dir = app.data_dir,
				};
				if (!reg.save(row)) {
					return false;
				}
				if (this.browse_poll_id != 0) {
					GLib.Source.remove(this.browse_poll_id);
					this.browse_poll_id = 0;
				}
				reg.status = Argus.Shared.Register.Status.REGISTERED;
				app.attach_connection();
				return false;
			});
		}
```

**Where:** `state_changed` lambda — drop cert-derived `registered` local; use `registration.status` and `tray_tip(linked)` (cert sync: when PEMs exist, `registration.status == REGISTERED` — §7 `start()` `else` branch).

#### Remove

```vala
				var tip = "Not registered";
				if (!registered && this.application.status_notice != "") {
					tip = this.application.status_notice;
				}
				if (registered && linked) {
					tip = "Connected to management server";
				}
				if (registered && !linked) {
					tip = this.application.status_notice != "" ? this.application.status_notice : "Disconnected";
				}
```

#### Replace with

```vala
				var tip = this.tray_tip(linked);
```

**Where:** `state_changed` lambda — delete cert-derived `registered` local (`ollmrpc-ca.pem` / `client.pem` tests); `Register.Status.REGISTERED` replaces it.

#### Remove

```vala
				var registered =
					GLib.FileUtils.test(GLib.Path.build_filename(dir, "ollmrpc-ca.pem"), GLib.FileTest.EXISTS) &&
					GLib.FileUtils.test(GLib.Path.build_filename(dir, "client.pem"), GLib.FileTest.EXISTS);
```

**Where:** `state_changed` lambda — `agent.status` broadcast (`bbs` → `bsi`).

#### Remove

```vala
				this.local_listen.broadcast(new OLLMrpc.Notification() {
					method = "agent.status",
					args = OLLMrpc.args("bbs", registered, linked, tip)
				});
```

#### Replace with

```vala
				this.local_listen.broadcast(new OLLMrpc.Notification() {
					method = "agent.status",
					args = OLLMrpc.args("bsi", linked, tip,
						(int) this.registration.status)
				});
```

**Where:** `status()` — same tip block as `state_changed`.

#### Remove

```vala
			var tip = "Not registered";
			if (!registered && this.application.status_notice != "") {
				tip = this.application.status_notice;
			}
			if (registered && linked) {
				tip = "Connected to management server";
			}
			if (registered && !linked) {
				tip = this.application.status_notice != "" ? this.application.status_notice : "Disconnected";
			}
```

#### Replace with

```vala
			var tip = this.tray_tip(linked);
```

**Where:** `status()` — delete the same cert-derived `registered` local as `state_changed`.

#### Remove

```vala
			var registered =
				GLib.FileUtils.test(GLib.Path.build_filename(dir, "ollmrpc-ca.pem"), GLib.FileTest.EXISTS) &&
				GLib.FileUtils.test(GLib.Path.build_filename(dir, "client.pem"), GLib.FileTest.EXISTS);
```

**Where:** `status()` — `string[] reply` (`bbs` shape → `bsi`).

#### Remove

```vala
			string[] reply = {
				registered ? "1" : "0",
				linked ? "1" : "0",
				tip
			};
```

#### Replace with

```vala
			string[] reply = {
				linked ? "1" : "0",
				tip,
				((int) this.registration.status).to_string()
			};
```

#### Add — `docs/rpc-commands.md` `agent.status`

#### Replace — notification args (`bbs` → `bsi`)

```markdown
- 💩 Arguments `bsi`: `connected`, `tip`, `register_status` int (`Argus.Shared.Register.Status`: `0` idle, `1` listening, `2` need pin, `3` bulk pending, `4` registered).
```

(Register merges with existing `agent.status` section; **Remove** the old `bbs` bullet.)

**Where:** `register()` RPC — after successful `this.registration.save(row)`.

#### Add

```vala
			this.registration.status = Argus.Shared.Register.Status.REGISTERED;
```

**Where:** `agent/windows/tray/Tray.vala` — `send_pin` success (`code == 0`).

#### Remove

```vala
						this.registered = true;
```

#### Replace with

```vala
						this.register_status =
							Argus.Shared.Register.Status.REGISTERED;
```

**Where:** `register()` — reuse `this.registration` instead of a per-call `new Register()`.

#### Remove

```vala
			var registration = new Argus.Shared.Register() {
				data_dir = this.application.data_dir,
				client_db = this.application.client_db,
				host_name = GLib.Environment.get_host_name(),
			};
			var code = registration.try_connection(host, (uint16) port, pin.strip());
```

#### Replace with

```vala
			var code = this.registration.try_connection(host, (uint16) port, pin.strip());
```

#### Remove

```vala
			var row = new Argus.Agent.SQT.Server() {
				data_dir = registration.data_dir != "" ? registration.data_dir : this.application.data_dir,
			};
			if (!registration.save(row)) {
```

#### Replace with

```vala
			var row = new Argus.Agent.SQT.Server() {
				data_dir = this.registration.data_dir != "" ?
					this.registration.data_dir : this.application.data_dir,
			};
			if (!this.registration.save(row)) {
```

#### Add — `reset_registration` handler (before `disconnect`)

```vala
		public void reset_registration(OLLMrpc.Request request)
		{
			this.application.connection?.stand_down();
			if (this.application.client_db != null) {
				try {
					var rows = new Gee.ArrayList<Argus.Agent.SQT.Server>();
					var int_binds = new Gee.HashMap<string, int>();
					var text_binds = new Gee.HashMap<string, string>();
					Argus.Agent.SQT.Server.query(this.application.client_db).selectWhere(
						"WHERE deleted_dt = 0", int_binds, text_binds, rows);
					if (rows.size > 0) {
						var row = rows.get(0);
						row.data_dir = this.application.data_dir;
						row.load_certificates();
						row.remove(this.application.client_db);
						this.application.client_db.backup_real();
					}
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
				}
			}
			if (this.browse_poll_id == 0) {
				this.browse_poll_id = GLib.Timeout.add(200, this.browse_poll);
				this.registration.status = Argus.Shared.Register.Status.LISTENING;
			}
			this.application.state_changed();
			request.reply(new OLLMrpc.Response() { msg = "ok" });
		}
```

#### Add — `docs/rpc-commands.md` entry under `AgentService`

```markdown
- **reset_registration** — ``AgentService``, no args, reply ``msg: ok``. Clears saved registration and resumes browse listen.
```

### 8. `agent/windows/tray/Tray.vala` — PIN/bulk toasts on status change

**Where:** `run()`, after `set_tip` in `agent.status` handler (not `tip_text` strings).

#### Add — after `set_tip` when `!this.remote_active` (`last_register_status` in §3)

```vala
				if (this.register_status != Argus.Shared.Register.Status.REGISTERED &&
						this.register_status != this.last_register_status) {
					switch (this.register_status) {
						case Argus.Shared.Register.Status.NEED_PIN:
							this.balloon(
								"Argus RM Agent", "Enter the registration PIN.");
							break;
						case Argus.Shared.Register.Status.BULK_PENDING:
							this.balloon(
								"Argus RM Agent", "Bulk registration pending");
							break;
						default:
							break;
					}
					this.last_register_status = this.register_status;
				}
```

### ✔️ Phase 3 — window chrome, link drop, reset menu, balloons, connecting line

### 9. `shared/RegisterWindow.vala` — `listening_ui`

#### Add — property after `use_pipe`

```vala
		public bool listening_ui { get; set; default = false; }
```

**Where:** `show_add()`, after `this.wire_register_state();` (~530).

#### Add

```vala
			if (this.use_pipe && this.listening_ui) {
				this.title = "Argus RM Agent";
				this.offer_box.visible = false;
				this.listen_label.label = "Listening for server broadcast";
				this.listen_label.add_css_class("title-2");
				this.address_button.label = "Manual connect";
				this.address_button.visible = true;
				this.pin_box.visible = false;
				this.address_box.visible = false;
				this.service_spinner.visible = false;
				return;
			}
```

### 10. `agent/windows/tray/Tray.vala` — flat `present()` (registration vs connecting)

**Where:** `present()` — rename `allow_reregister` → `open_registration`; two top-level branches, no `allow_reregister = true` fall-through.

#### Remove

```vala
		private void present(bool allow_reregister = false)
		{
			if (this.registered && !allow_reregister) {
				return;
			}
			if (!this.gtk_up) {
				Adw.init();
				this.gtk_up = true;
			}
			if (!allow_reregister) {
				if (this.window_up) {
					return;
				}
				var detail = "Trying to connect to the management server.";
				if (this.tip_text != "" && this.tip_text != "Not registered") {
					detail = this.tip_text;
				}
				if (this.notice_up) {
					if (this.status_notice.heading_label.label == "Connecting") {
						this.status_notice.body_label.label = detail;
						this.status_notice.body_label.visible = true;
					}
					this.status_notice.present(null);
					return;
				}
				this.status_notice = new Argus.Shared.Notice("Connecting", detail);
				this.status_notice.title =
					"Argus Remote Management Agent " + Argus.VERSION;
				this.status_notice.add_response("register", "Register");
				this.status_notice.responded.connect((response) => {
					if (response != "register") {
						return;
					}
					this.present(true);
				});
				this.notice_up = true;
				this.status_notice.closed.connect(() => {
					this.notice_up = false;
				});
				this.status_notice.present(null);
				return;
			}
			if (this.window_up) {
				this.registration.present(null);
				return;
			}
			this.registration = new Argus.Shared.RegisterWindow();
			this.registration.use_pipe = true;
```

#### Replace with

```vala
		private void present(bool open_registration = false)
		{
			if (!this.gtk_up) {
				Adw.init();
				this.gtk_up = true;
			}
			if (this.register_status !=
					Argus.Shared.Register.Status.REGISTERED ||
					open_registration) {
				if (this.window_up) {
					this.registration.present(null);
					return;
				}
				this.registration = new Argus.Shared.RegisterWindow();
				this.registration.use_pipe = true;
				this.registration.listening_ui =
					this.register_status == Argus.Shared.Register.Status.LISTENING;
				this.registration.title = "Argus RM Agent";
```

#### Add — immediately after the existing `this.registration.present(null);` at the end of the registration branch (keep `send_pin`, `show_add`, and the rest of the window setup between **Replace with** and this **Add**)

```vala
				return;
			}
			if (this.window_up) {
				return;
			}
			var detail = "Trying to connect to the management server.";
			if (this.tip_text != "" && this.tip_text != "Not registered") {
				detail = this.tip_text;
			}
			if (this.notice_up) {
				if (this.status_notice.heading_label.label == "Connecting") {
					this.status_notice.body_label.label = detail;
					this.status_notice.body_label.visible = true;
				}
				this.status_notice.present(null);
				return;
			}
			this.status_notice = new Argus.Shared.Notice("Connecting", detail);
			this.status_notice.title =
				"Argus Remote Management Agent " + Argus.VERSION;
			this.status_notice.add_response("register", "Register");
			this.status_notice.responded.connect((response) => {
				if (response != "register") {
					return;
				}
				this.present(true);
			});
			this.notice_up = true;
			this.status_notice.closed.connect(() => {
				this.notice_up = false;
			});
			this.status_notice.present(null);
```

**Where:** callers — `present(true)` unchanged (opens registration explicitly); registered machines never hit the old no-op `registered && !open_registration` return.

### 11. `agent/windows/tray/Tray.vala` — left click unregistered

**Where:** `on_timer`, case 1.

#### Remove

```vala
					if (this.register_status !=
							Argus.Shared.Register.Status.REGISTERED) {
						this.present();
						return 0;
					}
```

#### Replace with

```vala
					if (this.register_status !=
							Argus.Shared.Register.Status.REGISTERED) {
						this.present(true);
						return 0;
					}
```

### 12. `agent/windows/tray/Tray.vala` — registered disconnected notice

**Where:** `on_timer`, case 1, after `Adw.init()` / `gtk_up` block, before `if (this.notice_up)`.

#### Add

```vala
					var version_mismatch =
						this.register_status ==
						Argus.Shared.Register.Status.REGISTERED &&
						!this.connected &&
						this.tip_text.has_prefix("The server is ") &&
						this.tip_text.contains(". This client is ");
					if (this.register_status ==
							Argus.Shared.Register.Status.REGISTERED &&
							!this.connected &&
							!version_mismatch && !this.restarting) {
						this.status_notice = new Argus.Shared.Notice(
							"The agent is not connected",
							"Disconnected\n\nUse the menu to reset registration if you need to.");
						this.status_notice.title = "Argus RM Agent";
						this.status_notice.add_response("restart", "Restart");
						this.notice_up = true;
						this.status_notice.closed.connect(() => {
							this.notice_up = false;
						});
						this.status_notice.present(null);
						return 0;
					}
```

#### Remove

```vala
					var version_mismatch =
						this.register_status ==
						Argus.Shared.Register.Status.REGISTERED &&
						!this.connected &&
						this.tip_text.has_prefix("The server is ") &&
						this.tip_text.contains(". This client is ");
```

**Where:** same `case 1` block — delete this second declaration; `version_mismatch` now comes from the §12 **Add** block above `if (this.notice_up)`.

### 13. `agent/windows/tray/Tray.vala` — **Reset registration** menu + command

**Where:** `on_icon` menu build; `on_command` (or `WM_COMMAND` handler).

#### Add — after **Restart Agent** item when registered-but-disconnected

```vala
					if (this.register_status ==
							Argus.Shared.Register.Status.REGISTERED &&
							!this.connected && !this.remote_active) {
						AppendMenuW(menu, MF_STRING, 1004,
							g_utf8_to_utf16("Reset registration"));
					}
```

#### Add — `case 1004:`

```vala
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
```

### 14. `agent/windows/tray/Tray.vala` — UAC cancel copy

**Where:** `on_command` case 1001, `err == ERROR_CANCELLED`.

#### Remove

```vala
						if (err == ERROR_CANCELLED) {
							title = "Could not request administrator access";
							detail = "Administrator access was not granted.";
						}
```

#### Replace with

```vala
						if (err == ERROR_CANCELLED) {
							title = "Could not restart service";
							detail = "I need administrator privileges to do that.";
						}
```

**Where:** same case, notice shown when `!this.notice_up`.

#### Remove

```vala
							this.status_notice.title =
								"Argus Remote Management Agent " + Argus.VERSION;
```

#### Replace with

```vala
							this.status_notice.title = "Argus RM Agent";
```

### 15. `agent/Connection.vala` — **Connecting** tray line

**Where:** `on_connecting()`, first line of body.

#### Add

```vala
			this.app.status_notice = "Connecting";
			this.app.state_changed();
```

**Where:** `on_connected()`, after `connection_down = false`.

#### Add

```vala
			this.app.status_notice = "";
			this.app.state_changed();
```

### 16. `agent/windows/tray/Tray.vala` — link balloons + flap guard

**Where:** fields; `agent.status` handler after `this.connected` assignment.

#### Add — fields

```vala
		private bool management_balloon_suppressed;
		private bool last_management_connected;
		private int management_transitions_in_hour;
		private int64 management_hour_start;
		private int64 management_suppress_until;
```

#### Add — after `this.connected = ...` in `agent.status` handler

```vala
				if (this.register_status ==
						Argus.Shared.Register.Status.REGISTERED &&
						this.last_management_connected != this.connected) {
					var now = GLib.get_monotonic_time();
					if (this.management_hour_start == 0 ||
							now - this.management_hour_start > GLib.USEC_PER_HOUR) {
						this.management_hour_start = now;
						this.management_transitions_in_hour = 0;
					}
					this.management_transitions_in_hour++;
					if (this.management_transitions_in_hour > 2) {
						this.management_suppress_until =
							now + 24 * GLib.USEC_PER_HOUR;
					}
					this.management_balloon_suppressed =
						now < this.management_suppress_until;
					if (!this.management_balloon_suppressed) {
						if (this.connected) {
							this.balloon(
								"Argus RM Agent",
								"Connected to management server");
						} else {
							this.balloon("Argus RM Agent", "Disconnected");
						}
					}
					this.last_management_connected = this.connected;
				}
```

### ✔️ Phase 4 — controller bulk **Pending** completion

### 17. `controller/store/Pairing.vala` — completion status per row

#### Add

```vala
		public Gee.HashMap<int64, string> completion =
			new Gee.HashMap<int64, string>();
```

### 18. `controller/tab/Register/Pending.vala` — keep row after Accept

**Where:** `decide()`, async callback after successful `Offering.accept`.

#### Remove

```vala
				for (var i = 0; i < ids.length; i++) {
					this.queue.store.drop((int64) ids[i]);
				}
```

#### Replace with

```vala
				for (var i = 0; i < ids.length; i++) {
					var id = (int64) ids[i];
					this.queue.store.completion[id] = "pending agent completion";
					this.queue.store.picked.unset(id);
				}
```

### 19. `controller/tab/Pairing.vala` — status column instead of checkbox for completed rows

**Where:** `checks.bind.connect` on the pending list.

#### Remove

```vala
			checks.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.AgentPending) item.item;
				var check = (Gtk.CheckButton) item.child;
				check.set_data("argus-column-binding", row.bind_property(
					"picked", check, "active",
					GLib.BindingFlags.BIDIRECTIONAL | GLib.BindingFlags.SYNC_CREATE));
			});
```

#### Replace with

```vala
			checks.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.AgentPending) item.item;
				if (this.store.completion.has_key(row.id)) {
					if (item.child == null || !(item.child is Gtk.Label)) {
						item.child = new Gtk.Label(this.store.completion[row.id]) {
							halign = Gtk.Align.CENTER,
							wrap = true,
							wrap_mode = Pango.WrapMode.WORD_CHAR,
						};
					} else {
						((Gtk.Label) item.child).label =
							this.store.completion[row.id];
					}
					return;
				}
				if (item.child == null || !(item.child is Gtk.CheckButton)) {
					item.child = new Gtk.CheckButton() {
						halign = Gtk.Align.CENTER,
						valign = Gtk.Align.CENTER,
					};
				}
				var check = (Gtk.CheckButton) item.child;
				var existing = check.get_data<GLib.Binding>("argus-column-binding");
				if (existing != null) {
					existing.unbind();
				}
				check.set_data("argus-column-binding", row.bind_property(
					"picked", check, "active",
					GLib.BindingFlags.BIDIRECTIONAL | GLib.BindingFlags.SYNC_CREATE));
			});
```

### Debugging

#### Current debug output

None dedicated to registration tray state.

#### Debug code added (remove when complete)

None.

### Proposed fix (summary)

- **✅ Closed:** Phases **1–4** (§0–§19) are in the tree. User confirmed 2026-12-04 that Windows tray registration already matches the spec.
- **✔️ Close-up:** PIN notification click opens the six-digit window (`NIN_BALLOONUSERCLICK`). The listening window keeps **Listening for server broadcast** (tray tip is not copied onto that line). A browse record with TTL 0 clears the hit and the tray returns to **Not registered — listening for server broadcast**. Bulk left click does not open registration. **Reject** drops ticked rows. **Accept** shows **pending agent completion**. `event.pair` `stalled` sets **failed**. A later `0000` from an already accepted fingerprint is enrolled without a new tick (`event.pair` `resumed`). `event.agent` `connected` carries the fingerprint and that row leaves the list.
- **Order landed:** §1–§5, §6–§16, §17–§19 (controller Pending) together with Windows tray work.
- **Post-apply RPC:** `agent.status` / `AgentService.status` use packed flags `i` + tip (`is` / `retval` `i` + `msg`); see `docs/rpc-commands.md` (fences in §7 / §3b still show older `bsi` / `as` in places — wire matches rpc doc).

### LLM

- ✅ **Closed** — user confirmed 2026-12-04 that tray registration matches `docs/windows-registration.md`. Phases 1–4 were already in the tree.
- ℹ️ Target spec: `docs/windows-registration.md`
- ℹ️ Linux browse precedent: `Application.vala` ~514–561.
- 🚫 No prose-only “replace X with Y” without matching fences in this log.
- ℹ️ Phase 2–4 fences: §6–§19 (TrayServer browse enroll, reset, UI, controller Pending).
- ℹ️ `Register.Status.REGISTERED` replaces cert-derived `registered` in service + tray; RPC `agent.status` is `bsi` (no `registered` bool).
- ℹ️ Tray has no `registered` field; §3c **Remove** only.
- ℹ️ Tray UI/toasts/`listening_ui` use `register_status`, not `tip_text` string compares.
- ℹ️ §7: `browse_enroll_thread` worker, `tray_tip`, `browse_line_address`.
- ℹ️ §10: flat `present(open_registration)` — unregistered → registration window; registered → Connecting notice only.
- 🚫 Withdrawn mega-draft (`start_listen`, `bbbis`, etc.).
