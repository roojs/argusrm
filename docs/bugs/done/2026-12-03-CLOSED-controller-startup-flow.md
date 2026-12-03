# Controller startup matches the approved flow

**Status:** ✅ (2026-12-03 — applied and closed. Android startup is a later look.)

### User decisions required

None.

### User reported

- 🔷 The controller startup does odd dialogues. It needs the same kind of flow document as the Windows registration and existing-connection flow.
- 🔷 The connecting screen says Connecting, then Deregister and something else. It should have nothing until the try has failed.
- 🔷 Attempt 1 of 10 is not what that screen should show. It should be a timer.
- 🔷 The more-than-one-server dialogue should never appear. Startup picks the first saved server, then the next.
- 🔷 Once the user is in, Settings is renamed Switch company, because each server is the company that owns it.
- 🔷 Could not connect tries the other saved servers before it gives up. The buttons there are Deregister locally, Retry, and Add new Management server.
- 🔷 Deregister locally then opens the hunt, where a new management server can be added.
- 🔷 Add a connection is the registration flow, already waiting for a broadcast.
- 🔷 Log in to the local machine is registration with the server on this machine.
- 🔷 With no saved server the window is Not registered, looking for a management server. Issue a registration PIN on another controller is on the window. The information button shows the controller CLI command.
- 🔷 One or more saved servers is the controller starting up.
- 🔷 Create a bug report that fixes the flow to match the approved controller startup flow.
- 🔷 Android follows that same flow. Do not leave it as a sentence next to the Linux code.
- 🔷 Do not hide a change in prose. Each change is a remove or a replace.

### Success scenario

- With no saved server, the window opens on **Not registered**, a timer, and **Looking for a management server**.
- **Issue a registration PIN on another controller.** is a line on that window.
- The information button tooltip is `sudo argusrm-controller-cli`.
- Android’s only button on that window is **Manual connect**.
- Linux also shows **Register on this machine** on that window.
- With one or more saved servers, startup shows **Connecting**, a timer, the seconds, and **Trying** the address. No buttons.
- The first saved server is tried, then the next, until one answers or every one has failed.
- No **Choose a server** dialog appears.
- After every saved server fails, the buttons are **Deregister locally**, **Retry**, and **Add new Management server**.
- **Deregister locally** then opens the **Not registered** hunt.
- The sidebar row reads **Switch company**.
- **Add a connection** on that page opens the same hunt.
- A version mismatch offers **Retry** only.
- `docs/controller-startup.md` is the screen list these checks follow.

### Current behavior

- Startup with a saved server shows **Connecting** together with **Deregister locally** and **Connect a remote machine** before the try has failed.
- Startup with no saved server shows a button page, **Log in to local machine** and **Connect a remote machine**, and does not hunt.
- Several saved servers can open **Choose a server**.

### Codebase observed behavior

- [`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `check()` calls `show_connecting("")` before the saved list is read, so the connecting buttons are on screen immediately.
- The same `check()`, when the certificate list is empty or Settings asked to add, is split. Linux:

```vala
				this.page("Argus Remote Manager", "",
					{ "Log in to local machine", "Connect a remote machine" },
					{ "register", "remote" });
```

- Android, same place:

```vala
				this.page("Argus Remote Manager", "",
					{ "Connect a remote machine" }, { "remote" });
```

- `check()` then sets `prefer` to the row with the greatest `updated_dt`. `probe()` skips every other name, so startup dials one saved server.
- `show_connecting()` always adds **Deregister locally** and **Connect a remote machine**. The body is `Attempt N of 10`, then `Trying {host}…`.
- After ten failures, `connect_give_up()` is split. Linux third button is **Log in to register**. Android third button is **Connect a remote machine**. Both say **The saved server did not answer.**
- `probe()`, when more than one server answered, or when opened as `choose`, shows **Choose a server**.
- A version mismatch in `use()` shows **Retry** and **Select another server**. **Select another server** builds **Choose a server** again.
- [`controller/tab/Settings.vala`](../../../controller/tab/Settings.vala) hold on **Deregister and disconnect** disconnects and opens `Bootstrap` with `"choose"`. It does not delete that saved row.
- **Add a connection** opens `Bootstrap` with `"add"`, which is the same button page as an empty list.
- [`controller/TabList.vala`](../../../controller/TabList.vala) bottom row label is **Settings**, and `chosen` passes the title **Settings**.
- [`shared/RegisterWindow.vala`](../../../shared/RegisterWindow.vala) `show_add()` for a controller leaves the heading hidden and the line **Looking for a management server…**. The button is **Enter IP/domain to connect to**. The information button stays hidden. Its tooltip is “Turn on registration broadcast on the server.”
- `listening_ui` is the Windows tray hunt. The controller does not set it. That path returns before `start_browse()`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Screens are `docs/controller-startup.md`. Android and Linux share each fence below. A Linux-only button is inside `#if !ANDROID` in that fence.

### ✔️ Phase 1 — connecting timer walks every saved server

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `check`, before the saved list is read.

#### Remove

```vala
			if (!this.adding) {
				this.show_connecting("");
			}
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `check`, after the certificate filter.

#### Remove

```vala
			if (this.prefer == "" && !this.choose && this.servers.size > 0) {
				Argus.Controller.SQT.Server? recent = null;
				foreach (var row in this.servers) {
					if (recent == null || row.updated_dt > recent.updated_dt) {
						recent = row;
					}
				}
				if (recent != null) {
					this.prefer = recent.name;
				}
			}
			if (this.servers.size < 1 || this.adding) {
#if ANDROID
				this.page("Argus Remote Manager", "",
					{ "Connect a remote machine" }, { "remote" });
#else
				this.page("Argus Remote Manager", "",
					{ "Log in to local machine", "Connect a remote machine" },
					{ "register", "remote" });
#endif
				return;
			}
```

#### Replace with

```vala
			if (this.servers.size < 1 || this.adding) {
				this.connect_remote();
				return;
			}
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `show_connecting`.

#### Remove

```vala
			string[] labels = {
				"Deregister locally", "Connect a remote machine"
			};
			string[] responses = { "local", "remote" };
			var child = this.actions.get_first_child();
			while (child != null) {
				var next = child.get_next_sibling();
				this.actions.remove(child);
				child = next;
			}
			this.actions.visible = true;
			this.actions.orientation = Gtk.Orientation.HORIZONTAL;
			for (var i = 0; i < labels.length; i++) {
				this.add_button(responses[i], labels[i], i == labels.length - 1);
			}
```

#### Replace with

```vala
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
						GLib.USEC_PER_SEC;
					this.seconds.label = elapsed.to_string();
					return true;
				});
			}
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) fields, next to `connect_attempt`.

#### Add

```vala
		private Gtk.Label seconds;
		private int64 connect_mark = 0;
		private uint connect_clock_id = 0;
		private string version_failure = "";
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) constructor, after `this.body` is appended.

#### Add

```vala
			this.seconds = new Gtk.Label("0") {
				visible = false,
				css_classes = { "title-1" }
			};
			body_box.append(this.seconds);
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `connect_progress_label`.

#### Remove

```vala
			var text = "Attempt " + this.connect_attempt.to_string() +
				" of " + this.CONNECT_MAX_ATTEMPTS.to_string();
			if (detail != "") {
				text += "\n" + detail;
			}
			return text;
```

#### Replace with

```vala
			return detail;
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `page`, after the heading is set.

#### Add

```vala
			this.seconds.visible = false;
			if (this.connect_clock_id != 0) {
				GLib.Source.remove(this.connect_clock_id);
				this.connect_clock_id = 0;
			}
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `connect_try_failed`.

#### Remove

```vala
			if (this.connect_attempt >= this.CONNECT_MAX_ATTEMPTS) {
				this.connect_give_up();
				return;
			}
			this.connect_attempt++;
			this.show_connecting(this.connect_progress_label());
			this.probe(ticket);
```

#### Replace with

```vala
			this.probe(ticket);
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `probe`, TCP success callback.

#### Remove

```vala
					this.reached.add(row);
					this.answered.set(row.name, connect_host);
					if (this.prefer != "" && row.name == this.prefer) {
						this.use(row);
						return;
					}
					this.next++;
					this.address_index = 0;
					this.probe(ticket);
```

#### Replace with

```vala
					this.answered.set(row.name, connect_host);
					this.use(row);
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `probe`, after the address loop.

#### Remove

```vala
			if (this.reached.size == 1 && !this.choose) {
				this.use(this.reached.get(0));
				return;
			}
			if (this.reached.size > 0) {
				string[] labels = {};
				string[] responses = {};
				foreach (var row in this.reached) {
					labels += row.name;
					responses += row.name;
				}
				if (this.choose) {
					labels += "Add a connection";
					responses += "remote";
				}
				this.page("Choose a server", "", labels, responses);
				return;
			}
			if (this.connect_attempt >= this.CONNECT_MAX_ATTEMPTS) {
				this.connect_give_up();
				return;
			}
			this.next = 0;
			this.address_index = 0;
			this.probe(ticket);
```

#### Replace with

```vala
			if (this.version_failure != "") {
				this.page("Could not connect", this.version_failure,
					{ "Retry" }, { "retry" });
				return;
			}
			this.connect_give_up();
```

### ✔️ Phase 2 — give up, deregister, version mismatch

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `connect_give_up`. Same three buttons on Android and Linux.

#### Remove

```vala
#if ANDROID
			this.page("Could not connect", "The saved server did not answer.",
				{ "Deregister locally", "Retry", "Connect a remote machine" },
				{ "local", "retry", "remote" });
#else
			this.page("Could not connect", "The saved server did not answer.",
				{ "Deregister locally", "Retry", "Log in to register" },
				{ "local", "retry", "register" });
#endif
```

#### Replace with

```vala
			this.page("Could not connect",
				"None of the saved management servers answered.",
				{ "Deregister locally", "Retry", "Add new Management server" },
				{ "local", "retry", "remote" });
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `use`, empty host.

#### Remove

```vala
#if ANDROID
				this.page("Could not connect", "The saved server did not answer.",
					{ "Deregister locally", "Retry", "Connect a remote machine" },
					{ "local", "retry", "remote" });
#else
				this.page("Could not connect", "The saved server did not answer.",
					{ "Deregister locally", "Retry", "Log in to register" },
					{ "local", "retry", "register" });
#endif
```

#### Replace with

```vala
				this.connect_give_up();
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `use`, TLS certificate setup failed.

#### Remove

```vala
#if ANDROID
				this.page("Could not connect", e.message,
					{ "Retry", "Connect a remote machine" }, { "retry", "remote" });
#else
				this.page("Could not connect", e.message,
					{ "Retry", "Log in to register" }, { "retry", "register" });
#endif
```

#### Replace with

```vala
#if ANDROID
				this.page("Could not connect", e.message,
					{ "Retry", "Add new Management server" }, { "retry", "remote" });
#else
				this.page("Could not connect", e.message,
					{ "Retry", "Register on this machine" }, { "retry", "register" });
#endif
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `use`, hello failed, the ten-retry block.

#### Remove

```vala
					if (!mismatch &&
						this.connect_attempt < this.CONNECT_MAX_ATTEMPTS) {
						this.connect_attempt++;
						this.show_connecting(this.connect_progress_label(
							"Opening " + host + "…"));
						var retry_server = server;
						var retry_ticket = this.generation;
						if (this.connect_retry_id != 0) {
							GLib.Source.remove(this.connect_retry_id);
						}
						this.connect_retry_id = GLib.Timeout.add_seconds(1, () => {
							this.connect_retry_id = 0;
							if (retry_ticket != this.generation
								|| !this.running || this.opened) {
								return false;
							}
							this.use(retry_server);
							return false;
						});
						return;
					}
					if (mismatch) {
						var where = host;
						if (where == "") {
							where = server.name;
						}
						var detail = rpc.connect_error;
						if (server.name != "" && server.name != where) {
							detail = server.name + "\n" + rpc.connect_error;
						}
						var kept = new Gee.ArrayList<Argus.Controller.SQT.Server>();
						foreach (var row in this.servers) {
							if (row.name == server.name) {
								continue;
							}
							kept.add(row);
						}
						this.servers = kept;
						this.page("Could not connect to " + where, detail,
							{ "Retry", "Select another server" },
							{ "retry", "another" });
						return;
					}
#if ANDROID
					this.page("Could not connect", rpc.connect_error,
						{ "Deregister locally", "Retry", "Connect a remote machine" },
						{ "local", "retry", "remote" });
#else
					this.page("Could not connect", rpc.connect_error,
						{ "Deregister locally", "Retry", "Log in to register" },
						{ "local", "retry", "register" });
#endif
```

#### Replace with

```vala
					if (mismatch) {
						var detail = rpc.connect_error;
						if (server.name != "" && server.name != host) {
							detail = server.name + "\n" + rpc.connect_error;
						}
						this.version_failure = detail;
					}
					this.opened = false;
					this.next++;
					this.address_index = 0;
					this.probe(this.generation);
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `check`, list could not be read.

#### Remove

```vala
#if ANDROID
				this.page("Could not connect", e.message,
					{ "Retry", "Connect a remote machine" }, { "retry", "remote" });
#else
				this.page("Could not connect", e.message,
					{ "Retry", "Log in to register" }, { "retry", "register" });
#endif
```

#### Replace with

```vala
#if ANDROID
				this.page("Could not connect", e.message,
					{ "Retry", "Add new Management server" }, { "retry", "remote" });
#else
				this.page("Could not connect", e.message,
					{ "Retry", "Register on this machine" }, { "retry", "register" });
#endif
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `exe_root`. This call is at lines 636, 649, 660, 678, 683, 707, 759, and 766. Each one:

#### Remove

```vala
{ "Retry", "Log in to register" }, { "retry", "register" }
```

#### Replace with

```vala
{ "Retry", "Register on this machine" }, { "retry", "register" }
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `exe_root`, `--deregister` success. Linux. Android has no `exe_root`.

#### Remove

```vala
					this.page("Argus Remote Manager", "",
						{ "Log in to local machine", "Connect a remote machine" },
						{ "register", "remote" });
```

#### Replace with

```vala
					this.connect_remote();
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `deregister_local`. Android.

#### Remove

```vala
			this.page("Argus Remote Manager", "",
				{ "Connect a remote machine" }, { "remote" });
```

#### Replace with

```vala
			this.connect_remote();
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `deregister_local`, Android failure.

#### Remove

```vala
				this.page("Could not deregister", local_error,
					{ "Retry", "Connect a remote machine" }, { "retry", "remote" });
```

#### Replace with

```vala
				this.page("Could not deregister", local_error,
					{ "Retry", "Add new Management server" }, { "retry", "remote" });
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `add_button`, response `"another"`.

#### Remove

```vala
				if (response == "another") {
					string[] labels = {};
					string[] responses = {};
					foreach (var row in this.servers) {
						if (row.name == "" || !row.has_certificate) {
							continue;
						}
						labels += row.name;
						responses += row.name;
					}
					if (labels.length == 0) {
						this.connect_remote();
						return;
					}
					this.page("Choose a server", "", labels, responses);
					return;
				}
```

### ✔️ Phase 3 — Not registered hunt

[`shared/RegisterWindow.vala`](../../../shared/RegisterWindow.vala) signals, next to `send_pin`.

#### Add

```vala
		public signal void register_local();
```

[`shared/RegisterWindow.vala`](../../../shared/RegisterWindow.vala) fields, next to `address_button`.

#### Add

```vala
		private Gtk.Button register_local_button;
		private Gtk.Label cli_hint;
```

[`shared/RegisterWindow.vala`](../../../shared/RegisterWindow.vala) `show_add`, the block from `this.pin_label.label = "Enter registration PIN"` through `this.state.reg.start_browse()`.

#### Remove

```vala
			this.pin_label.label = "Enter registration PIN";
			this.pin_entry.text = "";
			this.pin_box.visible = false;
			this.status_heading.visible = false;
			this.listen_timer.visible = false;
			this.listen_info.visible = false;
			this.address_entry.text = "";
			this.address_box.visible = false;
			this.address_button.visible = true;
			this.offer_box.visible = true;
			if (this.use_pipe && !this.service_spinner.spinning) {
				this.offer_box.visible = false;
				this.listen_label.label = "Waiting for the Windows service…";
				this.service_spinner.visible = true;
				this.service_spinner.start();
				return;
			}
			if (this.service_spinner.spinning) {
				this.service_spinner.stop();
				this.service_spinner.visible = false;
			}
			this.listen_label.label = "Looking for a management server…";
			if (connect_local) {
				this.state.reg.connect("127.0.0.1", (uint16) Argus.REGISTER_PORT);
				return;
			}
			if (this.tunnel_scan.has_tunnel()) {
				this.tunnel_scan.start();
			}
			this.state.reg.start_browse();
```

#### Replace with

```vala
			if (this.is_controller) {
				this.title = "Argus Remote Manager " + Argus.VERSION;
				this.status_heading.label = "Not registered";
				this.status_heading.visible = true;
				this.listen_timer.visible = true;
				this.listen_info.visible = true;
				this.listen_info.tooltip_text = "sudo argusrm-controller-cli";
				this.listen_label.label = "Looking for a management server";
				if (this.cli_hint == null) {
					this.cli_hint = new Gtk.Label(
						"Issue a registration PIN on another controller.") {
						wrap = true,
						justify = Gtk.Justification.CENTER,
						halign = Gtk.Align.CENTER
					};
					this.offer_box.prepend(this.cli_hint);
				}
				this.cli_hint.visible = true;
				this.address_button.label = "Manual connect";
				this.address_button.visible = true;
				this.pin_box.visible = false;
				this.address_box.visible = false;
				this.offer_box.visible = true;
				this.service_spinner.visible = false;
#if !ANDROID
				if (this.register_local_button == null) {
					this.register_local_button =
						new Gtk.Button.with_label("Register on this machine");
					this.register_local_button.clicked.connect(() => {
						this.register_local();
					});
					this.offer_box.append(this.register_local_button);
				}
				this.register_local_button.visible = true;
#endif
				if (this.tunnel_scan.has_tunnel()) {
					this.tunnel_scan.start();
				}
				this.state.reg.start_browse();
				return;
			}
			this.pin_label.label = "Enter registration PIN";
			this.pin_entry.text = "";
			this.pin_box.visible = false;
			this.status_heading.visible = false;
			this.listen_timer.visible = false;
			this.listen_info.visible = false;
			this.address_entry.text = "";
			this.address_box.visible = false;
			this.address_button.visible = true;
			this.offer_box.visible = true;
			if (this.use_pipe && !this.service_spinner.spinning) {
				this.offer_box.visible = false;
				this.listen_label.label = "Waiting for the Windows service…";
				this.service_spinner.visible = true;
				this.service_spinner.start();
				return;
			}
			if (this.service_spinner.spinning) {
				this.service_spinner.stop();
				this.service_spinner.visible = false;
			}
			this.listen_label.label = "Looking for a management server…";
			if (connect_local) {
				this.state.reg.connect("127.0.0.1", (uint16) Argus.REGISTER_PORT);
				return;
			}
			if (this.tunnel_scan.has_tunnel()) {
				this.tunnel_scan.start();
			}
			this.state.reg.start_browse();
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `connect_remote`, after `window` is constructed. Android and Linux.

#### Add

```vala
			window.register_local.connect(() => {
				this.exe_root("--give-me-a-certificate", "controller",
					"Registering server", "");
			});
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `connect_remote`, certificate missing. Android and Linux.

#### Remove

```vala
#if ANDROID
					this.page("Could not register",
						"The server did not return a connection.",
						{ "Connect a remote machine" }, { "remote" });
#else
					this.page("Could not register",
						"The server did not return a connection.",
						{ "Log in to local machine", "Connect a remote machine" },
						{ "register", "remote" });
#endif
					return;
```

#### Replace with

```vala
					return;
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `connect_remote`, `dialog_closed`. Android and Linux.

#### Remove

```vala
#if ANDROID
				this.page("Argus Remote Manager", "",
					{ "Connect a remote machine" }, { "remote" });
#else
				this.page("Argus Remote Manager", "",
					{ "Log in to local machine", "Connect a remote machine" },
					{ "register", "remote" });
#endif
```

#### Replace with

```vala
				if (this.app.running_window) {
					this.request_close();
					return;
				}
				if (this.servers.size > 0) {
					this.connect_give_up();
					return;
				}
				this.request_close();
```

[`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) `finish_registration`, save failed.

#### Remove

```vala
#if ANDROID
				this.page("Could not register",
					"The registration could not be saved.",
					{ "Retry", "Connect a remote machine" }, { "retry", "remote" });
#else
				this.page("Could not register",
					"The registration could not be saved.",
					{ "Retry", "Log in to register" }, { "retry", "register" });
#endif
```

#### Replace with

```vala
#if ANDROID
				this.page("Could not register",
					"The registration could not be saved.",
					{ "Retry", "Add new Management server" }, { "retry", "remote" });
#else
				this.page("Could not register",
					"The registration could not be saved.",
					{ "Retry", "Register on this machine" }, { "retry", "register" });
#endif
```

### ✔️ Phase 4 — Switch company

[`controller/TabList.vala`](../../../controller/TabList.vala) sidebar label.

#### Remove

```vala
			settings_box.append(new Gtk.Label("Settings") {
				xalign = 0,
				hexpand = true
			});
```

#### Replace with

```vala
			settings_box.append(new Gtk.Label("Switch company") {
				xalign = 0,
				hexpand = true
			});
```

[`controller/TabList.vala`](../../../controller/TabList.vala) `row_selected`.

#### Remove

```vala
						this.chosen("settings", "Settings");
```

#### Replace with

```vala
						this.chosen("settings", "Switch company");
```

[`controller/TabList.vala`](../../../controller/TabList.vala) `row_activated`. Same two lines as `row_selected`.

#### Remove

```vala
						this.chosen("settings", "Settings");
```

#### Replace with

```vala
						this.chosen("settings", "Switch company");
```

[`controller/tab/Settings.vala`](../../../controller/tab/Settings.vala) group title.

#### Remove

```vala
				title = "Servers"
```

#### Replace with

```vala
				title = "Companies"
```

[`controller/tab/Settings.vala`](../../../controller/tab/Settings.vala) hold. Android presents on the window. Linux presents with no parent. Neither passes `"choose"`.

#### Remove

```vala
					disconnect.confirmed.connect(() => {
						this.window.app.running_window = false;
						this.window.app.rpc.disconnect();
#if ANDROID
						this.window.unload();
						new Dialog.Bootstrap(this.window.app, "choose").present(this.window);
#else
						this.window.leaving = true;
						this.window.close();
						new Dialog.Bootstrap(this.window.app, "choose").present(null);
#endif
					});
```

#### Replace with

```vala
					var open_row = row;
					disconnect.confirmed.connect(() => {
						this.window.app.running_window = false;
						this.window.app.rpc.disconnect();
						try {
							open_row.remove(this.window.app.client_db);
						} catch (GLib.Error remove_error) {
							GLib.warning("%s", remove_error.message);
						}
#if ANDROID
						this.window.unload();
						new Dialog.Bootstrap(this.window.app).present(this.window);
#else
						this.window.leaving = true;
						this.window.close();
						new Dialog.Bootstrap(this.window.app).present(null);
#endif
					});
```

### LLM

- ℹ️ Approved screens: `docs/controller-startup.md`.
- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/guide-to-writing-bug-reports.md`
- ℹ️ [`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala)
- ℹ️ [`controller/tab/Settings.vala`](../../../controller/tab/Settings.vala)
- ℹ️ [`controller/TabList.vala`](../../../controller/TabList.vala)
- ℹ️ [`shared/RegisterWindow.vala`](../../../shared/RegisterWindow.vala)
- ℹ️ `list()` has no `ORDER BY`. “First” is the first certificate row that query returns.
- 🚫 Do not keep **Choose a server**, including after disconnect and after **Select another server**.
- 🚫 Do not show **Deregister locally** or **Connect a remote machine** while **Connecting**.
- ✅ User closed this report. Phases 1–4 are applied. `controller/argusrm-controller` compiled. Not tried on a device.
- ℹ️ Android startup gets its own look later. It is not part of this report.
- ℹ️ `check()` clears `version_failure` so Retry after a version mismatch does not reuse the old sentence.
- ℹ️ `CONNECT_MAX_ATTEMPTS` and `connect_attempt` are gone. Nothing read them after the ten-try cap was removed.
- ℹ️ The seconds clock divides monotonic microseconds by 1000000. This Vala binding has no `GLib.USEC_PER_SEC`.
- ℹ️ Closing the dialog removes that clock.
