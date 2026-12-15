# A second controller does not know bulk registration is open
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Two controllers are connected to one server.
- 🔷 The second controller does not know that bulk registration is turned on.
- 🔷 There should be an RPC the controller can call to check whether the broadcast is on.
- 🔷 Create a bug report and deal with it.

### Success scenario

- A controller that did not open bulk registration shows **Stop bulk registration**, hides **Bulk registration**, and shows the dashboard square while the server broadcast is up.
- That controller asks when its window opens, when the management connection returns, and when the registration page is selected.
- Two seconds after bulk registration stops, a controller that still shows it open hides the stop button and the dashboard square.
- The controller that stopped it has already cleared its screen and ignores that notice.
- The controller that did not open the desk does not publish the office rebroadcast.
- `Offering.is_bulk_open` is false during a PIN window, false after bulk close, and true while bulk registration is open.

### Current behavior

- What you said
  - Two controllers share one server.
  - The second does not learn that bulk registration is already on.
  - The check should be an RPC.
- Observable product outcome
  - Only the controller that clicked **Bulk registration** sets its local flag.
  - The other window still offers **Bulk registration** and hides the stop button and the dashboard square.

### Codebase observed behavior

- [`controller/tab/Register/Agent.vala`](../../controller/tab/Register/Agent.vala) `bulk_on` starts false. The bulk button, the stop button, the pending subtab, and the dashboard square all follow that flag.
- [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) sets `bulk_on` true only after that window's own `Offering.open` succeeds.
- [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala) sets `bulk_on` false only after that window's own `Offering.close` succeeds.
- [`server/Offering/Network.vala`](../../server/Offering/Network.vala) `pending` is true and `polling` is false while the bulk broadcast is up. Stop calls `update_bulk(POLLING)`, which sets `pending` false and withdraws the broadcast.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) has no controller call that reads that state. `Offering.status` is the agent's pending / accepted / rejected reply on the registration socket.
- Opening or closing the desk does not notify other controllers. `event.pair` is sent when a machine enrolls or a PIN finishes.
- [`controller/Window.vala`](../../controller/Window.vala) `was_connected` starts true. The window is created after the management hello, so the first connection is not a rising edge inside `check_connection`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- One new controller call, `Offering.is_bulk_open`, no arguments, reply `b`.
- True when `pending` is true and `polling` is false.
- The window asks on construct, on the reconnect rising edge, and when the registration place is selected.
- A local open or stop bumps a stamp so a late reply does not put the old answer back.
- The ask does not start the office relay.
- The sample company answers false.

#### ✅ Phase 1 — server call

##### `server/Offering/Rpc.vala` — `rpc_register`

**Why:** The controller call has to be registered.

**Where:** Argument list, after `has_argusrm_dns`.

**Depends on:** none.

#### Add — `"is_bulk_open", ""` after `"has_argusrm_dns", ""`

```vala
				"has_argusrm_dns", "",
				"is_bulk_open", "",
				"accept", "ai",
```

##### `server/Offering/Rpc.vala` — `is_bulk_open` after `has_argusrm_dns`

**Why:** Any controller can read the desk the server already tracks.

**Where:** New method immediately after `has_argusrm_dns`.

**Depends on:** the register line above.

#### Add — `is_bulk_open` after the `has_argusrm_dns` method

```vala
		/**
		 * Whether the bulk registration broadcast is up.
		 *
		 * True while the desk is open for many machines.
		 * False during a PIN window, after bulk registration
		 * is stopped, and while the desk is closed. The desk
		 * does not change.
		 *
		 * @param request controller RPC
		 */
		public void is_bulk_open(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b",
					this.network.pending && !this.network.polling)
			});
		}
```

#### ✅ Phase 2 — controller asks

##### `controller/Window.vala` and `controller/android/Window.vala`

**Why:** The flag has to come from the server on a window that did not click the button.

**Where:** Stamp next to `was_connected`. `read_bulk` before `check_connection`. Call it at the end of the constructor, when `connected && !was_connected`, and when `chosen` key is `registration`.

**Depends on:** Phase 1.

#### Add — `bulk_stamp` after `was_connected` on both windows

Desktop, after `private bool was_connected = true;`:

```vala
		private bool was_connected = true;
		/**
		 * Drops a late ''Offering.is_bulk_open'' reply.
		 *
		 * Opening or stopping bulk registration increments
		 * this. A reply from an older ask is ignored.
		 */
		public int bulk_stamp { get; set; default = 0; }
```

Android, after `private bool was_connected = true;`:

```vala
		private bool was_connected = true;
		/**
		 * Drops a late ''Offering.is_bulk_open'' reply.
		 *
		 * Opening or stopping bulk registration increments
		 * this. A reply from an older ask is ignored.
		 */
		public int bulk_stamp { get; set; default = 0; }
```

#### Add — desktop class overview, after the sentence that Pending is where bulk registration is stopped

```vala
	 * where bulk registration is stopped.
	 * A controller asks ''Offering.is_bulk_open'' when the window
	 * opens, when the connection returns, and when that page
	 * is selected. The reply shows or hides the same controls.
```

#### Add — `read_bulk` before `check_connection` on both windows

```vala
		/**
		 * Ask whether bulk registration is open.
		 *
		 * ''Offering.is_bulk_open'' sets
		 * {@link Tab.Register.Agent.bulk_on}. A failed call
		 * leaves that flag unchanged. A newer ask or a local
		 * open or stop drops this reply.
		 */
		private void read_bulk()
		{
			if (this.closed || !this.app.rpc.connected) {
				return;
			}
			this.bulk_stamp++;
			var asked = this.bulk_stamp;
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Offering.is_bulk_open"
			}, (obj, res) => {
				if (this.closed || asked != this.bulk_stamp) {
					return;
				}
				OLLMrpc.Response opened;
				try {
					opened = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					return;
				}
				if (this.closed || asked != this.bulk_stamp) {
					return;
				}
				if (opened.error != null) {
					GLib.warning("%s", opened.error.message);
					return;
				}
				this.register_page.bulk_on = opened.retval.get_boolean();
			});
		}
```

#### Add — call `read_bulk` at the end of each constructor, after the notification connect

Desktop, the constructor ends at the `notification.connect` block. Call after that block's closing `});`.

```vala
			this.read_bulk();
```

Same call at the end of the Android constructor.

#### Replace — desktop `tabs.chosen`, add the registration ask

#### Remove

```vala
			tabs.chosen.connect((key, title) => {
				pages.visible_child_name = key;
				this.place_title = title;
				this.content_title_label.label = "Argus RM Controller - " + title;
				content_page.title = this.content_title_label.label;
			});
```

#### Replace with

```vala
			tabs.chosen.connect((key, title) => {
				pages.visible_child_name = key;
				this.place_title = title;
				this.content_title_label.label = "Argus RM Controller - " + title;
				content_page.title = this.content_title_label.label;
				if (key == "registration") {
					this.read_bulk();
				}
			});
```

#### Replace — Android `tabs.chosen`, ask before the first-selection return

#### Remove

```vala
			tabs.chosen.connect((key, title) => {
				pages.visible_child_name = key;
				this.place_title = title;
				this.content_title_label.label = "Argus RM Controller - " + title;
				if (!ready) {
					ready = true;
					return;
				}
				split.show_sidebar = false;
			});
```

#### Replace with

```vala
			tabs.chosen.connect((key, title) => {
				pages.visible_child_name = key;
				this.place_title = title;
				this.content_title_label.label = "Argus RM Controller - " + title;
				if (key == "registration") {
					this.read_bulk();
				}
				if (!ready) {
					ready = true;
					return;
				}
				split.show_sidebar = false;
			});
```

#### Add — reconnect rising edge in both `check_connection` methods, immediately before `this.was_connected = true` inside the connected early return

```vala
				if (connected && !this.was_connected) {
					this.read_bulk();
				}
				if (connected) {
					this.was_connected = true;
				}
```

##### `controller/tab/Register/Current.vala` — successful bulk open

**Why:** The in-flight ask must not clear the flag the click just set.

**Where:** The success branch that sets `bulk_on`.

**Depends on:** `bulk_stamp`.

#### Replace

```vala
				this.window.register_page.bulk_on = true;
```

#### Replace with

```vala
				this.window.bulk_stamp++;
				this.window.register_page.bulk_on = true;
```

##### `controller/tab/Register/Pending.vala` — successful bulk stop

**Why:** Same stamp, so a late true reply does not turn the desk back on in this window.

**Where:** The success branch that clears `bulk_on`.

**Depends on:** `bulk_stamp`.

#### Replace

```vala
					this.window.register_page.bulk_on = false;
```

#### Replace with

```vala
					this.window.bulk_stamp++;
					this.window.register_page.bulk_on = false;
```

#### ✅ Phase 3 — sample company and the registration test

##### `controller/Demo/Session.vala` and `controller/Demo/Rows.vala`

**Why:** The window asks as soon as it opens. The sample company has to answer a bool.

**Where:** Next to the other Offering cases. Reply false.

**Depends on:** Phase 2.

#### Add — `Session.reply` case after `Offering.has_argusrm_dns`

```vala
				case "Offering.has_argusrm_dns":
					return rows.offering_dns();

				case "Offering.is_bulk_open":
					return rows.offering_bulk();
```

#### Add — `offering_bulk` after `offering_dns`

```vala
		/**
		 * ''Offering.is_bulk_open''.
		 *
		 * @return false. The sample company is not registering
		 */
		public OLLMrpc.Response offering_bulk()
		{
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("b", false)
			};
		}
```

##### `server/tests/offering-registration.vala`

**Why:** The bool has to match the desk.

**Where:** Before the PIN open, after the PIN is up, after bulk open, and after bulk close.

**Depends on:** Phase 1.

#### Add — before `string pin = ""`

```vala
			var closed_desk = yield client.call(new OLLMrpc.Request() {
				method = "Offering.is_bulk_open"
			});
			note(closed_desk.error == null &&
				closed_desk.retval.get_boolean() == false,
				"is_bulk_open is false while the desk is closed");
```

#### Add — after `note(pin.length == 6, "Offering.open returns six-digit pin");`

```vala
			var pin_desk = yield client.call(new OLLMrpc.Request() {
				method = "Offering.is_bulk_open"
			});
			note(pin_desk.error == null &&
				pin_desk.retval.get_boolean() == false,
				"is_bulk_open is false while the pin window is open");
```

#### Add — after `note(server.app.offering.polling == false, "bulk open not polling yet");`

```vala
			var bulk_desk = yield client.call(new OLLMrpc.Request() {
				method = "Offering.is_bulk_open"
			});
			note(bulk_desk.error == null &&
				bulk_desk.retval.get_boolean() == true,
				"is_bulk_open is true while bulk registration is open");
```

#### Add — after `note(server.app.offering.polling, "bulk close enters polling");`

```vala
			var stopped = yield client.call(new OLLMrpc.Request() {
				method = "Offering.is_bulk_open"
			});
			note(stopped.error == null &&
				stopped.retval.get_boolean() == false,
				"is_bulk_open is false after bulk close");
```

#### ✅ Phase 4 — docs

##### `docs/rpc-commands.md` — new section after `Offering.has_argusrm_dns`

**Why:** A new `Request.add_class` method is listed in the same change.

**Where:** After the `Offering.has_argusrm_dns` section, before `Offering.close`.

**Depends on:** Phase 1.

#### Add — section before `### Offering.close`

```markdown
### `Offering.is_bulk_open`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `b`: true while bulk registration is open (`pending` and not `polling`). False during a PIN window, after bulk registration is stopped, and while the desk is closed. The desk is unchanged.
- A caller that is not a controller is `controller only`.
- The method is `server/Offering/Rpc.vala`. The controller calls it from `controller/Window.vala` when the window opens, when the management connection returns, and when the registration page is selected.

```

##### `docs/registration-protocol.md` — section 3 intro

**Why:** The protocol should say how the other controller learns the desk is open.

**Where:** The paragraph under `## 3. Server opens registration (bulk)`.

**Depends on:** Phase 1.

#### Add — after the sentence that a controller enroll is refused

```markdown
A controller that did not open this desk calls `Offering.is_bulk_open` on the management socket when its window opens, when that connection returns, and when it opens the registration page. A true reply shows the pending page, the stop button, and the dashboard square. That controller does not publish the office rebroadcast.
```

##### `CHANGELOG.md` — `[0.1.152]` Fixed

**Why:** The visible change belongs on the unreleased version.

**Where:** Fixed list.

**Depends on:** none.

#### Add — bullet under Fixed

```markdown
- A second controller asks whether bulk registration is open when its window opens, when the connection returns, and when it opens the registration page. The stop button and the dashboard square follow that answer.
```

### LLM

- ℹ️ Root cause: `bulk_on` is window-local. The server state is `Network.pending && !polling`. Nothing pushed that state, and nothing queried it.
- 🚫 No `Offering.is_bulk`. That name is reserved in `docs/bugs/2026-12-10-FEATURE-lan-registration-without-broadcast.md` for an unknown certificate on the registration socket. This call is controller-only on the management socket.
- 🚫 No `docs/rpc-upgrades.md` entry. This is a new call. Older controllers never send it, and the server does not require it. Agents do not speak it.
- 🚫 The ask does not call `registration_relay.start_relay`. Only the controller that opened the desk publishes.
- ✔️ `Offering.close` with `pending` true broadcasts `event.pair` action `closed` two seconds later, and skips it when bulk registration has been opened again. The controller ignores that notice when `bulk_on` is already false.
- ℹ️ A controller already showing the registration page still does not hear another controller open the desk until it selects that page again, reconnects, or opens the window again.
- ℹ️ Pending rows that arrived before this controller connected are still absent. There is no list call. This fix does not add one.
- ℹ️ `was_connected` starts true, so the constructor ask is the first one. The rising edge covers reconnect only.
- ✔️ `Window.check_bulk_open` asks `Offering.is_bulk_open`. The constructor, the registration place, and the reconnect edge call it.
- ✔️ The call is `Offering.is_bulk_open`. It only reads the desk.
- ✅ 2026-12-15: user confirmed the whole fix.
- ℹ️ Vala for `server/argus-offering-registration` compiled. Ninja then stopped on the controller target. The first error is `unable to open build/controller/argusrm-controller.p/Demo/namespace.c for writing`. That file is owned by root. The test binary was not run.
