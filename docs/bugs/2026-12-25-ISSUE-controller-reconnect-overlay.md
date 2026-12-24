# The reconnect overlay does not cover the page, and a drop stays on attempt 1 of 3

**Status:** ⏳

### User decisions required

- 💩 Approve **Proposed fix → Phase 1** so the reconnect wait fills the page, blocks clicks, and uses a 50% mask.
- 💩 Pick the overlay sentence in **Proposed fix → Phase 2**. The draft is **The server went away. Trying to connect**.
- 💩 Say whether **Proposed fix → Phase 3** should set `allow_reconnect` back to false. The tree currently has it true, and this drop ran library redials before the controller overlay.

### User reported

- 🔷 We got into the reconnecting 1 of 3 overlay.
- 🔷 The overlay is not really overlaying. I can still click on the table behind.
- 🔷 It is quite transparent, rather than maybe 50% masking.
- 🔷 It just gets stuck at 1 of 3 and never seems to move forward.
- 🔷 Eventually it seemed to have worked.
- 🔷 This might be the server restarting in the background, so the behaviour might be ok.
- 🔷 We might want to hint that the server went away and that it is trying to connect, rather than whatever we are currently saying.

### Success scenario

- A management drop shows a wait that covers the current page.
- A click on the table behind that wait does not select a row or press a control.
- The wait masks the page at about 50%.
- The wait says the server went away and that the controller is trying to connect.
- While the first dial is in flight, or while the desktop is in the 30 second pause, the wait stays on that sentence.
- A later successful dial hides the wait and returns to the held place.
- After three failed controller dials, the Dashboard still offers **Reconnect** or **Switch company**.
- Desktop and Android use the same wait cover and the same sentence.

### Current behavior

- What you said
  - The reconnecting 1 of 3 overlay appeared.
  - The table behind it still took clicks.
  - The overlay looked transparent.
  - The text stayed at 1 of 3.
  - The link later came back.
  - The server may have been restarting.
  - The overlay should say the server went away and that it is trying to connect.
- Tool calls
  - Read `~/.cache/argusrm/controller.log`.
  - Read `controller/Window.vala`, `controller/android/Window.vala`, `controller/Session.vala`, and `controller/dialog/Bootstrap.vala`.
- Observable outcome
  - At 00:08:13 the TLS link closed.
  - Four TCP dials to `10.9.188.56:817` were refused in about 330 ms.
  - The next dial waited until 00:08:43 and succeeded.
  - After that the open page loaded rows again.

### Codebase observed behavior

- [`controller/Window.vala`](../../controller/Window.vala) builds `wait` as a centred box. The box does not fill [`hold`](../../controller/Window.vala).

```vala
			this.wait = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				visible = false
			};
			this.wait.append(this.wait_spin);
			this.wait.append(this.wait_label);
			this.hold.add_overlay(this.wait);
```

- [`controller/android/Window.vala`](../../controller/android/Window.vala) uses the same centred `wait` box.
- [`controller/resources/style.css`](../../controller/resources/style.css) has no reconnect-wait rule. The overlay paints no mask.
- Desktop [`show_link`](../../controller/Window.vala) writes **Waiting before reconnect, attempt N of 3** or **Reconnecting, attempt N of 3**.
- Android [`show_link`](../../controller/android/Window.vala) always writes **Reconnecting, attempt N of 3**.
- [`controller/Session.vala`](../../controller/Session.vala) `attempt` increments `try_n`, sets `DIALING`, then dials. A failed dial under 3 sets `WAITING` and starts `pause`. Desktop `pause` is 30. Android `pause` is 5.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) sets `allow_reconnect = true`.
- Library [`SocketSessionBase.socket_lost`](../../../OLLMchat/libocrpc/Client/SocketSessionBase.vala) redials up to three times with no pause when `allow_reconnect` is true. `connected` stays true until that run gives up. Then it calls `disconnect`.
- Controller [`Session.disconnect`](../../controller/Session.vala) starts `attempt` after that library `disconnect`.
- [`CHANGELOG.md`](../../CHANGELOG.md) 0.1.157 says library reconnect is off so the two retries do not fight. Commit `8f139ba` set `allow_reconnect` true again.

### Debugging

#### Current debug output

- `~/.cache/argusrm/controller.log`, controller still running after the 00:08 drop.
  - ```
00:08:13.177935: G_LOG_LEVEL_CRITICAL : file ../libocrpc/Transport/ReplyInputStream.vala: line 49: unexpected error: TLS connection closed unexpectedly (g-tls-error-quark, 6)
00:08:13.178678: G_LOG_LEVEL_DEBUG : g_socket_client_connect_async: starting new g_socket_client_connect_async()
00:08:13.284638: G_LOG_LEVEL_DEBUG : GSocketClient: Connection failed: Could not connect to 10.9.188.56: Connection refused
00:08:13.285343: G_LOG_LEVEL_DEBUG : g_socket_client_connect_async: starting new g_socket_client_connect_async()
00:08:13.394207: G_LOG_LEVEL_DEBUG : GSocketClient: Connection failed: Could not connect to 10.9.188.56: Connection refused
00:08:13.400074: G_LOG_LEVEL_DEBUG : g_socket_client_connect_async: starting new g_socket_client_connect_async()
00:08:13.508053: G_LOG_LEVEL_DEBUG : GSocketClient: Connection failed: Could not connect to 10.9.188.56: Connection refused
00:08:13.508254: G_LOG_LEVEL_DEBUG : TlsSession.vala:201: disconnect socket_path=tcp://10.9.188.56:817 pending=0
00:08:13.510541: G_LOG_LEVEL_DEBUG : g_socket_client_connect_async: starting new g_socket_client_connect_async()
00:08:13.709930: G_LOG_LEVEL_DEBUG : GSocketClient: Connection failed: Could not connect to 10.9.188.56: Connection refused
00:08:43.696676: G_LOG_LEVEL_DEBUG : g_socket_client_connect_async: starting new g_socket_client_connect_async()
00:08:43.801408: G_LOG_LEVEL_DEBUG : GSocketClient: TCP connection successful
00:08:44.338688: G_LOG_LEVEL_DEBUG : Session.vala:305: connect ok hello id=49
```
  - Three library dials fail, then `disconnect`, then one controller dial fails, then the 30 second desktop pause, then hello succeeds.

#### Debug code added (remove when complete)

None.

### Proposed fix

### Phase 1 — fill the wait, block clicks, mask at 50%

**Why:** `wait` is centred, so the overlay only covers the spinner and the label. The table behind it still receives clicks. There is no mask.

**Where:** [`controller/Window.vala`](../../controller/Window.vala) constructor, [`controller/android/Window.vala`](../../controller/android/Window.vala) `open`, [`controller/resources/style.css`](../../controller/resources/style.css).

**Depends on:** none.

#### 1. `controller/Window.vala` — constructor wait box

##### Remove

```vala
			this.wait_spin = new Adw.Spinner() {
				width_request = 48,
				height_request = 48,
				halign = Gtk.Align.CENTER
			};
			this.wait_label = new Gtk.Label("") {
				halign = Gtk.Align.CENTER
			};
			this.wait = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				visible = false
			};
			this.wait.append(this.wait_spin);
			this.wait.append(this.wait_label);
			this.hold.add_overlay(this.wait);
```

##### Replace with

```vala
			this.wait_spin = new Adw.Spinner() {
				width_request = 48,
				height_request = 48,
				halign = Gtk.Align.CENTER
			};
			this.wait_label = new Gtk.Label("") {
				halign = Gtk.Align.CENTER
			};
			var wait_body = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				hexpand = true,
				vexpand = true
			};
			wait_body.append(this.wait_spin);
			wait_body.append(this.wait_label);
			this.wait = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true,
				visible = false,
				css_classes = { "reconnect-wait" }
			};
			this.wait.append(wait_body);
			this.hold.add_overlay(this.wait);
```

#### 2. `controller/android/Window.vala` — `open` wait box

##### Remove

```vala
			this.wait_spin = new Adw.Spinner() {
				width_request = 48,
				height_request = 48,
				halign = Gtk.Align.CENTER
			};
			this.wait_label = new Gtk.Label("") {
				halign = Gtk.Align.CENTER
			};
			this.wait = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				visible = false
			};
			this.wait.append(this.wait_spin);
			this.wait.append(this.wait_label);
			this.hold.add_overlay(this.wait);
```

##### Replace with

```vala
			this.wait_spin = new Adw.Spinner() {
				width_request = 48,
				height_request = 48,
				halign = Gtk.Align.CENTER
			};
			this.wait_label = new Gtk.Label("") {
				halign = Gtk.Align.CENTER
			};
			var wait_body = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				hexpand = true,
				vexpand = true
			};
			wait_body.append(this.wait_spin);
			wait_body.append(this.wait_label);
			this.wait = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true,
				visible = false,
				css_classes = { "reconnect-wait" }
			};
			this.wait.append(wait_body);
			this.hold.add_overlay(this.wait);
```

#### 3. `controller/resources/style.css` — reconnect mask

##### Add — after the `.offline-title` rule

```css
.reconnect-wait {
	background-color: alpha(#000000, 0.5);
}

.reconnect-wait label {
	color: #ffffff;
}
```

### Phase 2 — say the server went away

**Why:** The current sentence is an attempt counter. This drop sat on attempt 1 through a refused dial and the 30 second pause, then succeeded. The user asked for a hint that the server went away and that the controller is trying to connect.

**Where:** desktop [`show_link`](../../controller/Window.vala) `DIALING` / `WAITING`, Android [`show_link`](../../controller/android/Window.vala) the same cases.

**Depends on:** none.

#### 4. `controller/Window.vala` — `show_link` wait text

##### Remove

```vala
					if (this.session.link == Argus.Controller.Session.Link.WAITING) {
						this.wait_label.label = "Waiting before reconnect, attempt " +
							this.session.try_n.to_string() + " of 3";
					} else {
						this.wait_label.label = "Reconnecting, attempt " +
							this.session.try_n.to_string() + " of 3";
					}
```

##### Replace with

```vala
					this.wait_label.label = "The server went away. Trying to connect";
```

#### 5. `controller/android/Window.vala` — `show_link` wait text

##### Remove

```vala
					this.wait_label.label = "Reconnecting, attempt " +
						this.session.try_n.to_string() + " of 3";
```

##### Replace with

```vala
					this.wait_label.label = "The server went away. Trying to connect";
```

### Phase 3 — leave library reconnect off

**Why:** This drop ran three library dials while `link` was still `UP`, then controller `attempt` started at 1. That is the fight CHANGELOG 0.1.157 turned off. The overlay cannot appear until the library run gives up.

**Where:** [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) session construct.

**Depends on:** none.

#### 6. `controller/dialog/Bootstrap.vala` — `allow_reconnect`

##### Remove

```vala
				allow_reconnect = true
```

##### Replace with

```vala
				allow_reconnect = false
```

**Verify:** `ninja -C build controller/argusrm-controller`. Do not start the controller from this session. After a rebuild, a drop should cover the page, refuse table clicks, and show the Phase 2 sentence until hello succeeds or the Dashboard offers **Reconnect**.

### LLM

- ℹ️ Overlay click-through is the centred `wait` box. GTK overlay children only take events in their allocation.
- ℹ️ Desktop pause is 30 seconds. After the refused controller dial at 00:08:13, the next dial is 00:08:43. That matches **stuck at 1 of 3** and **eventually it worked**.
- ℹ️ The first three refused dials happen before `TlsSession.disconnect`. That is library `socket_lost` with `allow_reconnect` true. Controller `link` stays `UP` until that run calls `disconnect`.
- ℹ️ `8f139ba` set `allow_reconnect = true` on 2026-12-23. `6044fa7` had set it false on 2026-12-18. CHANGELOG 0.1.157 still says library reconnect is off.
- ℹ️ 00:03:05 `disconnect` then 00:07:21 `RPC-Daemon.resume` with `id=1` is a later window open, not this overlay stall.
- ℹ️ `~/.cache/argusrm/server.log` is an old 11:43 capture. It does not cover this drop.
- ℹ️ Do not start the controller. Ask for debug logs if a new run is needed.
- 💩 Phase 2 drops **attempt N of 3**. The earlier lockdown asked for that counter. The user now asked for the server-went-away hint instead.
- 🚫 Do not add a helper method for the wait box. Inline the fill in each window constructor.
- ⏳ After approval, apply only the approved phases, then `ninja -C build controller/argusrm-controller`.
- Paths: `docs/bug-fix-process.md`, `controller/Window.vala`, `controller/android/Window.vala`, `controller/Session.vala`, `controller/dialog/Bootstrap.vala`, `controller/resources/style.css`.
