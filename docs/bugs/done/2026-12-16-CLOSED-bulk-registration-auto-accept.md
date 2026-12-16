# Bulk registration can accept new agents on its own

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Auto accept on bulk registration, so it can be left adding agents overnight. Staff install the software overnight and it registers automatically.
- 🔷 Once bulk registration is enabled, the bulk registration tab is showing, and a tick box there turns on Auto accept.
- 🔷 That tick was described as on the header of that page, or wherever the other bulk button is. It was not clear whether that button is at the bottom.
- 🔷 The dashboard says bulk registration is open, with auto accept on in brackets, or similar.
- 🔷 Auto accept stays on the top of that page.
- 🔷 Reject and Accept move from the footer to the top right.
- 🔷 Other controllers that are watching are told when that value changes, in the same way they are told that bulk registration is on or off.
- 🔷 The server does the acceptance. The controller only sets a flag on the server.
- 🔷 Setting that flag from the tick is an asynchronous helper method.

### Success scenario

- Bulk registration still opens the Pending page. Agent and Controller stay inactive. Stop bulk registration is still the way back.
- An Auto accept tick is on the top of that page, on the same row as Stop bulk registration. It starts unticked.
- Reject and Accept are on the top right of that same row. Nothing under the list accepts or rejects.
- With the tick on, the server accepts a machine that enrolls. No controller presses Accept for it, and no controller calls `Offering.accept` for it. It becomes a registered agent and is told to connect.
- That machine shows on the pending list as pending agent completion, then leaves the list when it connects, the same as a manual Accept.
- The dashboard square stays visible. Its label is `Bulk registration open (auto accept on)`.
- With the tick off, the square stays `Bulk registration active`, and a new machine waits to be ticked and accepted.
- Turning the tick off does not remove machines already accepted.
- Stop bulk registration clears the tick and stops accepting. The next bulk registration starts unticked.
- A controller that is already open updates the tick and the dashboard label as soon as the flag changes.
- A controller that opens, reconnects, or selects the registration page asks for the flag at the same moments it asks whether bulk registration is open.
- Closing the controller does not stop bulk registration and does not turn Auto accept off.
- The window title bar is still the title only.

### Current behavior

- What you said
  - Bulk registration can be left open, but each machine waits until someone presses Accept.
  - Overnight installs should register on their own once Auto accept is ticked.
  - Auto accept stays on the top. Reject and Accept move from the footer to the top right.
  - Other controllers are told when the flag changes, the same way they are told bulk registration is on or off.
  - The server accepts. The controller sets the flag.
  - The dashboard should say that auto accept is on.
- Observable outcome
  - Accept and Reject are at the bottom of the pending list. Stop bulk registration is at the top of that page.
  - The dashboard square says `Bulk registration active` and a count of rows on the pending list.
  - There is no Auto accept tick.

### Codebase observed behavior

- [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) `on_bulk_registration_clicked` calls `Offering.open` with pending true, then sets `bulk_on`.
- [`controller/tab/Register/Agent.vala`](../../controller/tab/Register/Agent.vala) shows the Pending page when `bulk_on` becomes true, and shows Stop bulk registration on that page.

```115:129:controller/tab/Register/Agent.vala
			this.notify["bulk-on"].connect(() => {
				this.current.bulk_registration.visible = !this.bulk_on;
				this.current.agent_registration.sensitive = !this.bulk_on;
				this.current.controller_registration.sensitive = !this.bulk_on;
				this.pending.stop_bulk.visible = this.bulk_on;
				if (!this.bulk_on) {
					var count = this.pending.queue.store.get_n_items();
					this.pending_stack_page.visible = count > 0;
					if (count < 1 && this.pages.visible_child_name == "pending") {
						this.pages.visible_child_name = "current";
					}
					return;
				}
				this.pending_stack_page.visible = true;
				this.pages.visible_child_name = "pending";
			});
```

- [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala) puts Stop bulk registration above the list. Accept and Reject are appended to the list widget, under the rows. Accept calls `Offering.accept` for the ticked ids.

```67:71:controller/tab/Register/Pending.vala
			this.queue.append(new Gtk.CenterBox() {
				hexpand = true,
				start_widget = reject,
				end_widget = accept
			});
```
- A new `event.pair` action `pending` adds an unticked row. `Offering.accept` is what promotes that row. This page does not hear a later notice that the server already accepted it.
- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) builds the square with a fixed label `Bulk registration active` and [`controller/Window.vala`](../../controller/Window.vala) shows that square while `bulk_on` is true. The number is the pending list size.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `enroll` queues pin `0000` while bulk registration is open, inserts `agent_pending`, and `enroll_success` replies `pending` and broadcasts `event.pair` action `pending`.
- `accept` promotes each pending id with `accept_single` and writes `Offering.accept` on that registration connection. The registration window stays open.
- [`server/Offering/Network.vala`](../../server/Offering/Network.vala) `update_bulk` leaves bulk registration open until `Offering.close`. The PIN desk closes when its controller disconnects. The bulk desk does not.
- `Offering.is_bulk_open` replies one bool. [`controller/Window.vala`](../../controller/Window.vala) `check_bulk_open` stores that in `bulk_on` when the window opens, when the connection returns, and when the registration page is selected.
- Bulk registration turning on has no broadcast. Other controllers learn it from that ask. Turning it off broadcasts `event.pair` action `closed` two seconds later. The controller that stopped it has already cleared its screen and ignores that notice.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Auto accept is a flag on the server for this open bulk registration. The controller sets that flag. The server accepts the enroll. No controller walks the new rows calling `Offering.accept`.
- The flag starts off each time bulk registration opens. Stop bulk registration clears it. A controller disconnect does not.
- The top of the Pending page is one row. Stop bulk registration, then the Auto accept tick. Reject and Accept sit at the right end of that row. The bar under the list goes away. The window title is unchanged.
- Setting the flag calls `Offering.auto_accept`. The server broadcasts the new value on `event.pair`, the same notice path as bulk registration stopping. A controller also asks `Offering.is_auto_accept` at the same moments it asks `Offering.is_bulk_open`.
- A machine that enrolls while the flag is on is accepted on the server with the same path as `Offering.accept`. Controllers hear `event.pair` action `completing` and show pending agent completion. They do not also hear `pending` for that enroll.
- Rows already waiting when the tick is turned on are left for Accept and Reject.
- The dashboard label is `Bulk registration open (auto accept on)` while the flag is on, and `Bulk registration active` while it is off. The count stays the pending list size.
- `Offering.open` and `Offering.is_bulk_open` keep their current arguments and replies.

#### ✔️ Phase 1 — server flag

**Why:** Overnight installs have to be accepted when nobody is pressing Accept, including after the controller that opened the desk disconnects.

**Where:** [`server/Offering/Network.vala`](../../server/Offering/Network.vala), [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala).

**Depends on:** none.

- `Network` gains `auto_accept`, default false.
- `update_bulk` `OPEN`, `POLLING`, and `CLOSED` set it false. `ARM` does not.
- `Offering.auto_accept` takes `b`. A caller that is not a controller is `controller only`. Bulk registration not open is `bulk registration is not open`. The reply `retval` is `b`, the flag now.
- That call then broadcasts `event.pair` action `auto` with that bool, with no delay. Every controller applies it, including the one that set the flag. This is the same notice channel as action `closed`. `closed` still waits two seconds and is still ignored by the controller that stopped the desk. Action `auto` does not use that delay.
- `Offering.is_auto_accept` takes no arguments. The reply `retval` is `b`. The desk does not change. A caller that is not a controller is `controller only`. Controllers ask it in `check_bulk_open`, beside `Offering.is_bulk_open`: window open, connection back, registration page selected.
- Both names are registered next to `is_bulk_open` in `rpc_register`.
- Rows already waiting are not accepted here. Phase 2 accepts only a new enroll.

Edits are **Remove** / **Replace with** / **Add** from the tree. Check the surrounding lines before applying.

##### `server/Offering/Network.vala` — the flag

###### Add

After `polling`.

```vala
		/**
		 * The server accepts a new bulk enroll by itself.
		 *
		 * ''Offering.auto_accept'' sets it. Opening or
		 * stopping bulk registration clears it. A dropped
		 * controller leaves the value alone.
		 */
		public bool auto_accept { get; set; default = false; }
```

##### `server/Offering/Network.vala` — `update_bulk`

###### Remove

```vala
				case DeskState.OPEN:
					this.pending = true;
					this.polling = false;
					this.accepting = false;
```

###### Replace with

```vala
				case DeskState.OPEN:
					this.pending = true;
					this.polling = false;
					this.auto_accept = false;
					this.accepting = false;
```

###### Remove

```vala
				case DeskState.POLLING:
					this.accepting = false;
					this.pending = false;
					this.polling = true;
```

###### Replace with

```vala
				case DeskState.POLLING:
					this.accepting = false;
					this.pending = false;
					this.polling = true;
					this.auto_accept = false;
```

###### Remove

```vala
				case DeskState.CLOSED:
					this.pin = "";
					this.accepting = false;
					this.pending = false;
					this.polling = false;
```

###### Replace with

```vala
				case DeskState.CLOSED:
					this.pin = "";
					this.accepting = false;
					this.pending = false;
					this.polling = false;
					this.auto_accept = false;
```

##### `server/Offering/Rpc.vala` — register the calls

###### Remove

```vala
				"is_bulk_open", "",
				"accept", "ai",
```

###### Replace with

```vala
				"is_bulk_open", "",
				"auto_accept", "b",
				"is_auto_accept", "",
				"accept", "ai",
```

##### `server/Offering/Rpc.vala` — the two calls

###### Add

Insert after `is_bulk_open`, before `rebroadcast_info`.

```vala
		/**
		 * Turn auto accept on or off for this bulk registration.
		 *
		 * The flag stays on the server. Every controller hears
		 * ''event.pair'' action ''auto'' with the new value.
		 * Machines already waiting are not accepted here.
		 *
		 * @param request controller RPC
		 * @param enabled true to accept enrolls that arrive after this
		 */
		public void auto_accept(OLLMrpc.Request request, bool enabled)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			if (!this.network.pending || this.network.polling) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST(
						"bulk registration is not open")
				});
				return;
			}
			this.network.auto_accept = enabled;
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.network.auto_accept)
			});
			this.app.broadcast(new OLLMrpc.Notification() {
				method = "event.pair",
				action = "auto",
				args = OLLMrpc.args("b", enabled)
			});
		}

		/**
		 * Report whether auto accept is on.
		 *
		 * The desk does not change. A controller asks this
		 * beside ''Offering.is_bulk_open''.
		 *
		 * @param request controller RPC
		 */
		public void is_auto_accept(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			request.reply(new OLLMrpc.Response() {
				retval = OLLMrpc.val("b", this.network.auto_accept)
			});
		}
```

#### ✔️ Phase 2 — enroll accepts when the flag is on

**Why:** The agent already waits on the registration connection for `Offering.accept`. The server can send that itself.

**Where:** [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `enroll` and `enroll_success`. [`server/tests/offering-registration.vala`](../../server/tests/offering-registration.vala).

**Depends on:** Phase 1.

- A repeat of a certificate already queued still calls `enroll_success` with `announce_done` false. It does not accept again and it does not broadcast again.
- A new queued enroll, with `auto_accept` false, still broadcasts `event.pair` action `pending`.
- A new queued enroll, with `auto_accept` true, still replies `pending` to the agent. The broadcast action is `completing`, with the same `isssb` arguments. Then this method runs `accept_single` and writes `Offering.accept` on that connection, the same two steps `accept` uses.
- No new method. The ''again'' flag stays the calculation already in `enroll_success`.

##### `server/Offering/Rpc.vala` — `enroll_success` broadcast

###### Remove

```vala
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.pair",
					action = "pending",
					args = OLLMrpc.args("isssb", (int) pending_row.id,
						pending_row.ip, name, pending_row.fingerprint, again)
				});
```

###### Replace with

```vala
				this.app.broadcast(new OLLMrpc.Notification() {
					method = "event.pair",
					action = this.network.auto_accept ? "completing" : "pending",
					args = OLLMrpc.args("isssb", (int) pending_row.id,
						pending_row.ip, name, pending_row.fingerprint, again)
				});
```

##### `server/Offering/Rpc.vala` — new queued enroll

###### Remove

```vala
				this.waiting.set((int) pending_row.id, request.connection);
				this.enroll_success(
					request, signed, family, pending_row, null);
				return;
```

###### Replace with

```vala
				this.waiting.set((int) pending_row.id, request.connection);
				this.enroll_success(
					request, signed, family, pending_row, null);
				if (!net.auto_accept) {
					return;
				}
				var live = this.waiting.get((int) pending_row.id);
				this.accept_single(pending_row);
				if (live != null && live.running) {
					live.write(new OLLMrpc.Notification() {
						method = "Offering.accept"
					});
				}
				return;
```

`net` is the local already set at the top of `enroll`. The repeat path above this block is unchanged.

##### `server/tests/offering-registration.vala` — two more requests

###### Remove

```vala
			var csr_bulk_a = make_csr(tls_dir, "bulk-a");
			var csr_bulk_b = make_csr(tls_dir, "bulk-b");
```

###### Replace with

```vala
			var csr_bulk_a = make_csr(tls_dir, "bulk-a");
			var csr_bulk_b = make_csr(tls_dir, "bulk-b");
			var csr_bulk_c = make_csr(tls_dir, "bulk-c");
			var csr_bulk_d = make_csr(tls_dir, "bulk-d");
```

##### `server/tests/offering-registration.vala` — flag while the desk is closed

###### Remove

```vala
			note(closed_desk.error == null &&
				closed_desk.retval.get_boolean() == false,
				"is_bulk_open is false while the desk is closed");
```

###### Replace with

```vala
			note(closed_desk.error == null &&
				closed_desk.retval.get_boolean() == false,
				"is_bulk_open is false while the desk is closed");
			var auto_closed = yield client.call(new OLLMrpc.Request() {
				method = "Offering.is_auto_accept"
			});
			note(auto_closed.error == null &&
				auto_closed.retval.get_boolean() == false,
				"is_auto_accept is false while the desk is closed");
			var auto_refused = yield client.call(new OLLMrpc.Request() {
				method = "Offering.auto_accept",
				args = OLLMrpc.args("b", true)
			});
			note(auto_refused.error != null &&
				auto_refused.error.message == "bulk registration is not open",
				"auto_accept refused while the desk is closed");
```

##### `server/tests/offering-registration.vala` — off queues, on promotes

This block runs after the second bulk open, while that desk is still open, and before the pin window replaces it.

###### Remove

```vala
			note(ctrl_bulk != null && ctrl_bulk.error != null &&
				ctrl_bulk.error.message == "This registration is for agents only.",
				"controller rejected during bulk open");

			var ctrl_pin = yield open_pin(client, false);
```

###### Replace with

```vala
			note(ctrl_bulk != null && ctrl_bulk.error != null &&
				ctrl_bulk.error.message == "This registration is for agents only.",
				"controller rejected during bulk open");

			var auto_notice = new Gee.ArrayList<string>();
			client.notification.connect((notification) => {
				if (notification.method != "event.pair" ||
					notification.action != "auto") {
					return;
				}
				if (notification.args.size < 1) {
					return;
				}
				var flag = "0";
				if (notification.args.get(0).get_boolean()) {
					flag = "1";
				}
				auto_notice.add(flag);
			});
			var still_off = yield client.call(new OLLMrpc.Request() {
				method = "Offering.is_auto_accept"
			});
			note(still_off.error == null &&
				still_off.retval.get_boolean() == false,
				"is_auto_accept is false when bulk opens");
			var manual = enroll_tls(reg_port, "0000", csr_bulk_c,
				"manual-agent", true, false, "debian", "", "manual-desk");
			note(manual != null && manual.error == null &&
				manual.msg == "pending",
				"auto accept off still replies pending");
			var manual_pending = pending_rows(server.app.db);
			var found_manual = false;
			foreach (var row in manual_pending) {
				if (row.hostname != "manual-desk") {
					continue;
				}
				found_manual = true;
			}
			note(found_manual, "auto accept off leaves a pending row");
			var turned_on = yield client.call(new OLLMrpc.Request() {
				method = "Offering.auto_accept",
				args = OLLMrpc.args("b", true)
			});
			note(turned_on.error == null &&
				turned_on.retval.get_boolean() == true,
				"auto_accept turns the flag on");
			note(server.app.offering.auto_accept,
				"server keeps auto_accept");
			note(auto_notice.size == 1 && auto_notice.get(0) == "1",
				"event.pair auto reports on");
			note(manual_pending.size == pending_rows(server.app.db).size,
				"turning the flag on leaves waiting rows");
			agents.clear();
			Argus.Shared.Agent.query(server.app.db).select("", agents);
			var before_auto = agents.size;
			var automatic = enroll_tls(reg_port, "0000", csr_bulk_d,
				"auto-agent", true, false, "debian", "", "auto-desk");
			note(automatic != null && automatic.error == null &&
				automatic.msg == "pending",
				"auto accept on still replies pending");
			var found_auto_pending = false;
			foreach (var row in pending_rows(server.app.db)) {
				if (row.hostname != "auto-desk") {
					continue;
				}
				found_auto_pending = true;
			}
			note(!found_auto_pending, "auto accept on does not leave a pending row");
			agents.clear();
			Argus.Shared.Agent.query(server.app.db).select("", agents);
			var found_auto = false;
			foreach (var row in agents) {
				if (row.hostname == "auto-desk" && row.status == 1) {
					found_auto = true;
				}
			}
			note(found_auto && agents.size == before_auto + 1,
				"auto accept promotes without Offering.accept");
			var turned_off = yield client.call(new OLLMrpc.Request() {
				method = "Offering.auto_accept",
				args = OLLMrpc.args("b", false)
			});
			note(turned_off.error == null &&
				turned_off.retval.get_boolean() == false,
				"auto_accept turns the flag off");
			note(auto_notice.size == 2 && auto_notice.get(1) == "0",
				"event.pair auto reports off");

			var ctrl_pin = yield open_pin(client, false);
```

#### ✔️ Phase 3 — tick on the Pending page

**Why:** The person opening the desk turns Auto accept on after the Pending page is showing.

**Where:** [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala), [`controller/tab/Register/Agent.vala`](../../controller/tab/Register/Agent.vala), [`controller/Window.vala`](../../controller/Window.vala).

**Depends on:** Phase 1. The row status in Phase 2 is what this page renders.

- One horizontal box replaces the lone Stop button at the top of Pending. Stop bulk registration, then `Gtk.CheckButton` `Auto accept`, then a gap, then Reject, then Accept. Accept keeps `suggested-action`.
- The `Gtk.CenterBox` under the list is removed. Reject and Accept are no longer children of the queue.
- Stop and the tick are hidden whenever bulk registration is stopped. Reject and Accept stay on the page, because a waiting row can still be decided by hand.
- 🔷 Ticking calls `on_auto_accept`. That method yields `Offering.auto_accept`. The tick does not stick until that reply is the new value. A failed call toasts the error and leaves the tick as it was.
- `show_auto` copies a bool onto the tick and the dashboard caption. It does not call the server. `on_auto_accept`, `event.pair` action `auto`, `Offering.is_auto_accept`, and hiding the tick all use it.
- `painting_auto` is set inside `show_auto`, so that copy does not start `on_auto_accept` again.
- `event.pair` action `completing` adds the row as pending agent completion, unticked, using the same fields as `pending`. Completion is stored before `add_machine`, so the row binds as status text.
- `check_bulk_open` also calls `Offering.is_auto_accept` after a true bulk reply, and stores that on the tick.
- Stop bulk registration still calls `Offering.close`. The server clears the flag there. Hiding the tick calls `show_auto(false)`.

Edits are **Remove** / **Replace with** / **Add** from the tree. Check the surrounding lines before applying.

##### `controller/tab/Register/Pending.vala` — fields

###### Remove

```vala
	 * Accept and Reject call ''Offering.accept'' and
	 * ''Offering.reject''. Stop bulk registration is shown
	 * here while provisional registration is open.
```

###### Replace with

```vala
	 * Accept and Reject call ''Offering.accept'' and
	 * ''Offering.reject''. They sit on the top row with
	 * Stop bulk registration and the Auto accept tick.
	 * Stop and the tick show while provisional registration
	 * is open.
```

###### Add

After `stop_bulk`.

```vala
		/**
		 * Auto accept for this open bulk registration.
		 *
		 * Shown beside {@link stop_bulk}. The server
		 * stores the value. Hidden while bulk registration
		 * is stopped.
		 */
		public Gtk.CheckButton auto_accept;
		/**
		 * True while the tick is being set from the server.
		 *
		 * The toggled handler returns without calling
		 * ''Offering.auto_accept''.
		 */
		public bool painting_auto = false;
```

##### `controller/tab/Register/Pending.vala` — top row

###### Remove

```vala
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
```

###### Replace with

```vala
			this.queue = new Argus.Controller.Tab.Pairing();
			var reject = new Gtk.Button.with_label("Reject");
			var accept = new Gtk.Button.with_label("Accept") {
				css_classes = { "suggested-action" }
			};
			reject.clicked.connect(() => {
				this.decide(false);
			});
			accept.clicked.connect(() => {
				this.decide(true);
			});
			this.stop_bulk = new Gtk.Button.with_label("Stop bulk registration") {
				visible = false,
				halign = Gtk.Align.START,
				css_classes = { "destructive-action" }
			};
			this.auto_accept = new Gtk.CheckButton.with_label("Auto accept") {
				visible = false
			};
			var decide_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				halign = Gtk.Align.END,
				hexpand = true
			};
			decide_row.append(reject);
			decide_row.append(accept);
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 12,
				margin_start = 12,
				margin_end = 12,
				margin_bottom = 12
			};
			bar.append(this.stop_bulk);
			bar.append(this.auto_accept);
			bar.append(decide_row);
```

##### `controller/tab/Register/Pending.vala` — tick calls the server

###### Remove

```vala
			this.append(this.stop_bulk);
			this.append(this.toasts);
```

###### Replace with

```vala
			this.auto_accept.toggled.connect(() => {
				if (this.painting_auto) {
					return;
				}
				this.on_auto_accept.begin(this.auto_accept.active);
			});
			this.append(bar);
			this.append(this.toasts);
```

`bar` is the box from the previous hunk. `this.toasts` is already assigned above this connect.

##### `controller/tab/Register/Pending.vala` — `on_auto_accept` and `show_auto`

###### Add

After `decide`.

```vala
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
```

##### `controller/tab/Register/Pending.vala` — notices

###### Remove

```vala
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
```

###### Replace with

```vala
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
```

The fingerprint and `again` lines under that `add_machine` stay.

##### `controller/tab/Register/Agent.vala` — show and clear the tick

###### Remove

```vala
				this.pending.stop_bulk.visible = this.bulk_on;
				if (!this.bulk_on) {
```

###### Replace with

```vala
				this.pending.stop_bulk.visible = this.bulk_on;
				this.pending.auto_accept.visible = this.bulk_on;
				if (!this.bulk_on) {
					this.pending.show_auto(false);
```

##### `controller/Window.vala` — read the flag with the desk

###### Remove

```vala
		 * {@link Tab.Register.Agent.bulk_on} follows that reply. A failed
		 * call leaves the flag unchanged. A newer ask, or a local open or
		 * stop, drops a late reply.
```

###### Replace with

```vala
		 * {@link Tab.Register.Agent.bulk_on} follows that reply. A true
		 * reply then asks ''Offering.is_auto_accept'' and copies that
		 * onto the tick. A failed call leaves the flag unchanged. A
		 * newer ask, or a local open or stop, drops a late reply.
```

The same three lines are also in `controller/android/Window.vala`. Change only `controller/Window.vala`.

###### Remove

```vala
				this.register_page.bulk_on = opened.retval.get_boolean();
			});
		}

		/**
		 * Show whether the server connection is open, and open it
		 * again after it drops.
		 *
		 * This runs once a second and sets the sidebar title.
```

###### Replace with

```vala
				var open_desk = opened.retval.get_boolean();
				this.register_page.bulk_on = open_desk;
				if (!open_desk) {
					return;
				}
				this.app.rpc.call.begin(new OLLMrpc.Request() {
					method = "Offering.is_auto_accept"
				}, (obj2, res2) => {
					if (this.closed || asked != this.bulk_stamp) {
						return;
					}
					OLLMrpc.Response flag;
					try {
						flag = this.app.rpc.call.end(res2);
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
						return;
					}
					if (this.closed || asked != this.bulk_stamp) {
						return;
					}
					if (flag.error != null) {
						GLib.warning("%s", flag.error.message);
						return;
					}
					this.register_page.pending.show_auto(
						flag.retval.get_boolean());
				});
			});
		}

		/**
		 * Show whether the server connection is open, and open it
		 * again after it drops.
		 *
		 * This runs once a second and sets the sidebar title.
```

`asked` is the stamp already taken at the start of `check_bulk_open`. The inner callback reuses it. The same assignment also exists in `controller/android/Window.vala`. That copy stays. The sidebar-title sentence above is only on the desktop window, so this hunk matches that file.

#### ✔️ Phase 4 — dashboard label

**Why:** The square has to say that this open desk will accept on its own.

**Where:** [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala), [`controller/Window.vala`](../../controller/Window.vala).

**Depends on:** Phase 3.

- The square label is a field, `bulk_label`, not a fixed string.
- Auto accept on sets `Bulk registration open (auto accept on)`.
- Auto accept off, while bulk registration is open, sets `Bulk registration active`.
- The label already wraps. The tile stays 148 by 148.
- The number is still the pending list size.
- `show_auto` in Phase 3 writes that label from the tick, from `event.pair` action `auto`, and from `Offering.is_auto_accept`. This phase is the field that method uses, and the reset when bulk registration opens or stops.

Edits are **Remove** / **Replace with** / **Add** from the tree. Check the surrounding lines before applying.

##### `controller/tab/Dashboard.vala` — label field

###### Add

After `bulk_count`.

```vala
		/**
		 * Caption on the bulk registration square.
		 *
		 * ''Bulk registration active'' while the desk is
		 * open and auto accept is off. ''Bulk registration
		 * open (auto accept on)'' while the flag is on.
		 */
		public Gtk.Label bulk_label;
```

###### Remove

```vala
			bulk_box.append(new Gtk.Label("Bulk registration active") {
				halign = Gtk.Align.CENTER,
				justify = Gtk.Justification.CENTER,
				wrap = true,
				max_width_chars = 14,
				cursor = pointer
			});
```

###### Replace with

```vala
			this.bulk_label = new Gtk.Label("Bulk registration active") {
				halign = Gtk.Align.CENTER,
				justify = Gtk.Justification.CENTER,
				wrap = true,
				max_width_chars = 14,
				cursor = pointer
			};
			bulk_box.append(this.bulk_label);
```

##### `controller/Window.vala` — reset the caption with the desk

###### Remove

```vala
			this.register_page.notify["bulk-on"].connect(() => {
				this.dashboard.bulk_child.visible = this.register_page.bulk_on;
				this.dashboard.bulk_count.label =
					this.register_page.pending.queue.store.get_n_items().to_string();
			});
```

###### Replace with

```vala
			this.register_page.notify["bulk-on"].connect(() => {
				this.dashboard.bulk_child.visible = this.register_page.bulk_on;
				this.dashboard.bulk_count.label =
					this.register_page.pending.queue.store.get_n_items().to_string();
				this.dashboard.bulk_label.label = "Bulk registration active";
			});
```

A later `Offering.is_auto_accept` reply, or `event.pair` action `auto`, replaces that caption when the flag is on. Stopping bulk registration hides the square and puts the short caption back.

#### ✔️ Phase 5 — docs

**Why:** The desk, the broadcast, and the new calls are part of the registration contract.

**Where:** [`docs/windows-registration.md`](../windows-registration.md) section 6, [`docs/registration-protocol.md`](../registration-protocol.md), [`docs/rpc-commands.md`](../rpc-commands.md), [`docs/rpc-upgrades.md`](../rpc-upgrades.md).

**Depends on:** Phases 1 and 2.

- ✔️ `docs/rpc-commands.md` and `docs/rpc-upgrades.md` already name `Offering.auto_accept`, `Offering.is_auto_accept`, and `event.pair` actions `auto` and `completing`. They went in with Phase 1. Do not add them again.
- Section 6 of `docs/windows-registration.md` shows the top row, the dashboard sentence, and that a new enroll while the tick is on is accepted by the server.
- `docs/registration-protocol.md` gains **3.5** and **8.14**. The flag survives a controller disconnect until Stop bulk registration. Opening and stopping clear it.

Edits are **Remove** / **Replace with** / **Add** from the tree. Check the surrounding lines before applying.

##### `docs/windows-registration.md` — section 6

###### Remove

```markdown
**Bulk registration** on the controller is the broadcast the Windows tray joins by itself. The machine does not type a PIN. It waits on this list until someone presses **Accept** or **Reject**.
```

###### Replace with

```markdown
**Bulk registration** on the controller is the broadcast the Windows tray joins by itself. The machine does not type a PIN. It waits on this list until someone presses **Accept** or **Reject**, unless **Auto accept** is ticked. The server then accepts a new enroll itself.
```

###### Remove

```markdown
│  [ Stop bulk registration ]                              │
│                                                          │
│  ┌──────────────────────────────┐  [ Select all ]       │
│  │ Search                       │                        │
│  └──────────────────────────────┘                        │
│                                                          │
│              No machines                                 │
│                                                          │
│  [ Reject ]                              [ Accept ]      │
```

###### Replace with

```markdown
│  [ Stop bulk registration ]  [ ] Auto accept             │
│                          [ Reject ]  [ Accept ]          │
│                                                          │
│  ┌──────────────────────────────┐  [ Select all ]       │
│  │ Search                       │                        │
│  └──────────────────────────────┘                        │
│                                                          │
│              No machines                                 │
```

###### Remove

```markdown
A machine that enrolls in this mode appears as a row: its address, and its name when it sent one. The row starts unticked. **Select all** ticks every row the search is showing, and the button becomes **Select none** once they are all ticked. A row that arrives after that stays unticked.
```

###### Replace with

```markdown
**Auto accept** starts unticked. Ticking it calls `Offering.auto_accept`. The server stores that flag and tells every controller with `event.pair` action `auto`. A controller that opens, reconnects, or selects this page also asks `Offering.is_auto_accept`, at the same moments it asks whether bulk registration is open. Closing the controller leaves the flag on. **Stop bulk registration** clears it. The next open starts unticked.

While the tick is on, the dashboard square says **Bulk registration open (auto accept on)**. While it is off, the square stays **Bulk registration active**.

A machine that enrolls while the tick is off appears as a row: its address, and its name when it sent one. The row starts unticked. **Select all** ticks every row the search is showing, and the button becomes **Select none** once they are all ticked. A row that arrives after that stays unticked. Rows already waiting when the tick is turned on stay until **Accept** or **Reject**.

A machine that enrolls while the tick is on does not wait for **Accept**. The server accepts it. The row shows **pending agent completion** and cannot be ticked.
```

###### Remove

```markdown
│  [ Stop bulk registration ]                              │
│                                                          │
│  ┌──────────────────────────────┐  [ Select all ]       │
│  │ Search                       │                        │
│  └──────────────────────────────┘                        │
│                                                          │
│   [ ]   192.0.2.50    DESKTOP-1                          │
│   [x]   192.0.2.51    DESKTOP-2                          │
│                                                          │
│  [ Reject ]                              [ Accept ]      │
```

###### Replace with

```markdown
│  [ Stop bulk registration ]  [ ] Auto accept             │
│                          [ Reject ]  [ Accept ]          │
│                                                          │
│  ┌──────────────────────────────┐  [ Select all ]       │
│  │ Search                       │                        │
│  └──────────────────────────────┘                        │
│                                                          │
│   [ ]   192.0.2.50    DESKTOP-1                          │
│   [x]   192.0.2.51    DESKTOP-2                          │
```

###### Remove

```markdown
│  pending agent      192.0.2.51    DESKTOP-2              │
│  completion                                              │
│                                                          │
│   [ ]               192.0.2.50    DESKTOP-1              │
│                                                          │
│  [ Reject ]                              [ Accept ]      │
```

###### Replace with

```markdown
│  [ Stop bulk registration ]  [x] Auto accept             │
│                          [ Reject ]  [ Accept ]          │
│                                                          │
│  pending agent      192.0.2.51    DESKTOP-2              │
│  completion                                              │
│                                                          │
│   [ ]               192.0.2.50    DESKTOP-1              │
```

##### `docs/registration-protocol.md` — contents

###### Remove

```markdown
| **3.4** | Server arms bulk registration | |
```

###### Replace with

```markdown
| **3.4** | Server arms bulk registration | |
| **3.5** | Controller sets auto accept | |
```

###### Remove

```markdown
| **8.13** | Server stops bulk and rejects waiting machines | |
```

###### Replace with

```markdown
| **8.13** | Server stops bulk and rejects waiting machines | |
| **8.14** | Server accepts a new enroll itself | |
```

##### `docs/registration-protocol.md` — **3.1** and the other controllers

###### Remove

```markdown
A controller that did not open this desk calls `Offering.is_bulk_open` on the management socket when its window opens, when that connection returns, and when it opens the registration page. A true reply shows the pending page, the stop button, and the dashboard square. That controller does not publish the office rebroadcast. When bulk registration stops, `event.pair` action `closed` arrives two seconds later. A controller that still shows the desk open clears it. The controller that stopped it ignores that notice.
```

###### Replace with

```markdown
A controller that did not open this desk calls `Offering.is_bulk_open` on the management socket when its window opens, when that connection returns, and when it opens the registration page. A true reply shows the pending page, the stop button, and the dashboard square, then calls `Offering.is_auto_accept`. A true flag ticks Auto accept and the square says bulk registration is open with auto accept on. That controller does not publish the office rebroadcast. When bulk registration stops, `event.pair` action `closed` arrives two seconds later. A controller that still shows the desk open clears it. The controller that stopped it ignores that notice. `Offering.auto_accept` broadcasts `event.pair` action `auto` at once, with the new bool. Every controller applies it, including the one that set the flag. Closing a controller does not clear the flag.
```

###### Remove

```markdown
pending = true
polling = false
pin = ""
accepting = true
open_lines = {}
```

###### Replace with

```markdown
pending = true
polling = false
auto_accept = false
pin = ""
accepting = true
open_lines = {}
```

##### `docs/registration-protocol.md` — **3.5**

###### Add

After the `msg = ok` block that ends **3.4**, before `## 4. Agent or controller starts up`.

````markdown
**3.5 Controller sets auto accept**

The tick calls `Offering.auto_accept` with true or false. The server stores `auto_accept` on the open bulk desk. Bulk registration not open is `bulk registration is not open`. Rows already waiting are not accepted.

```
Offering.auto_accept
enabled = true or false
```

```
retval = that bool
event.pair
action = auto
args = that bool
```

`Offering.is_auto_accept` replies with the same bool and does not change the desk. Opening bulk registration and stopping it set `auto_accept` false. **3.4** does not.
````

##### `docs/registration-protocol.md` — **8.13** and **8.14**

###### Remove

```markdown
DeskState = POLLING
polling = true
pending = false
accepting = false
pair_publish.stop()
```

###### Replace with

```markdown
DeskState = POLLING
polling = true
pending = false
auto_accept = false
accepting = false
pair_publish.stop()
```

###### Add

After that block, before `## 9. Controller registers on this server (via local socket)`.

````markdown
**8.14 Server accepts a new enroll itself**

This is **8.2** while `auto_accept` is true. The agent still gets `msg` `pending`. Controllers do not hear `event.pair` action `pending`. They hear `completing`, with the same arguments. The server then promotes that one row the way **8.11** does, and writes `Offering.accept` on the open registration connection. A repeat of a certificate already queued is still **8.3**. It is not accepted again.

```
event.pair
action = completing
args = pending id, peer address, machine name, fingerprint, again
Offering.accept
```

```
event.agent
action = accepted
```
````

### LLM

- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/guide-to-writing-bug-reports.md`
- ℹ️ `controller/tab/Register/Pending.vala`
- ℹ️ `controller/tab/Register/Agent.vala`
- ℹ️ `controller/tab/Register/Current.vala`
- ℹ️ `controller/tab/Dashboard.vala`
- ℹ️ `controller/Window.vala`
- ℹ️ `server/Offering/Rpc.vala`
- ℹ️ `server/Offering/Network.vala`
- ℹ️ `server/tests/offering-registration.vala`
- ℹ️ `docs/windows-registration.md`
- ℹ️ `docs/registration-protocol.md`
- ℹ️ `docs/rpc-commands.md`
- ℹ️ `docs/rpc-upgrades.md`
- 🚫 The window title bar does not get the tick. Page actions stay on the Pending page.
- 🚫 Android is unchanged. It already follows `Offering.is_bulk_open` and has no Auto accept label.
- 🚫 Do not change `Offering.open` or `Offering.is_bulk_open` argument or reply shapes.
- 🚫 Do not remember Auto accept after Stop bulk registration. The next open starts unticked.
- 🔷 2026-12-16: the tick stays on the top. Reject and Accept move to the top right. The server flag is what accepts. Other controllers hear flag changes the way they hear bulk on and off.
- 🔷 2026-12-16: the tick sets the flag through `Pending.on_auto_accept`, an async yield of `Offering.auto_accept`. `show_auto` is the one copy onto the tick and the dashboard caption.
- ✔️ 2026-12-16: Phase 1 and Phase 2 are in the tree. `docs/rpc-commands.md` and `docs/rpc-upgrades.md` went with the new calls.
- ✔️ 2026-12-16: Phases 3, 4, and 5 are in the tree. Approving them confirmed the dashboard sentence and that rows already waiting are not swept.
- ℹ️ `Window.dashboard` is public so `Pending.show_auto` can set `bulk_label`. The field was private.
- ⏳ `meson test -C build offering-registration --print-errorlogs` did not finish. Ninja stopped with `Error writing to deps log: Permission denied` while compiling `server/argus-offering-registration.p/meson-generated_Net_Address.c.o`. Vala compile of `server/Offering/Rpc.vala` had already succeeded. The test is unverified.
- ⏳ `ninja -C build controller/argusrm-controller` stopped at the first step: `Error writing to deps log: Permission denied` while generating `controller/argus-controller-resources_c`. The controller compile is unverified.
- ✅ 2026-12-16: The user closed this report.
