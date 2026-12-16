# The registration bar is crowded, and Stop is its own button

**Status:** ⏳

### User decisions required

- 💩 Approve **Proposed fix** before product code. The pictures are the layout.

### User reported

- 🔷 The Android work made a mess of the agent registration page.
- 🔷 It applied the desktop changes there, and did not make the narrow changes.
- 🔷 The test is `is_narrow`, not Android.
- 🔷 Search should not be visible when the window is narrow.
- 🔷 Bulk and Auto accept should not share that bar with Reject and Accept.
- 🔷 The machine rows stay as they are.
- 🔷 Put Reject and Accept back on the bottom row when the window is narrow.
- 🔷 That bar does not have room for them.
- 🔷 On the desktop the layout is otherwise fine.
- 🔷 There is too much space above the search bar.
- 🔷 Pending becomes Bulk Registration.
- 🔷 Put an X on it.
- 🔷 That Bulk Registration button is on both the wide window and the narrow window.
- 🔷 A click on the X closes when nothing is waiting.
- 🔷 A long press closes when a registration is pending.
- 🔷 If something is pending, the colour changes from orange to red, like the dashboard.
- 🔷 The Stop registration button is deleted.
- 🔷 On a narrow window, Auto accept and Select all are one row.
- 🔷 While Auto accept is on, hide Reject, Accept, Search, and Select all.

### Success scenario

- The desktop pending controls stay where they are, except the gap above Search is gone and Stop bulk registration is gone.
- The switcher says Bulk Registration, not Pending.
- The X sits on that Bulk Registration title on a wide window and on a narrow window.
- An empty queue closes from a click on the X.
- A queue with a row does not close from a click. Holding the X closes it.
- Orange while bulk registration is open and the queue is empty.
- Red when the queue has a row.
- Those are the dashboard tile colours. The dashboard square uses the same switch.
- A narrow window does not show Search.
- On a narrow window, while Auto accept is off, Auto accept and Select all share one row.
- On a narrow window, while Auto accept is off, Reject and Accept are the bottom row.
- While Auto accept is on, Reject, Accept, Search, and Select all are hidden, on a wide window and on a narrow window.
- The queue stays visible. Auto accept stays, so it can be turned off.
- The rows stay address and name, with the tick or the status.
- A wide Android tablet keeps the wide layout. A phone uses the narrow one.

Wide, Auto accept off, nothing waiting. The X is orange. A click closes.

```
┌──────────────────────────────────────────────────────────┐
│  Current       Bulk Registration  x                      │
│                                                          │
│  [ Auto accept ]               [ Reject ]  [ Accept ]    │
│  [ Search________________________ ]  [ Select all ]      │
│                                                          │
│              No machines                                 │
└──────────────────────────────────────────────────────────┘
```

Wide, Auto accept off, a machine is waiting. The X is red. A click does not close. A hold does.

```
┌──────────────────────────────────────────────────────────┐
│  Current       Bulk Registration  x                      │
│                                                          │
│  [ Auto accept ]               [ Reject ]  [ Accept ]    │
│  [ Search________________________ ]  [ Select all ]      │
│                                                          │
│   [ ]    192.0.2.50    DESKTOP-1                         │
│   [x]    192.0.2.51    DESKTOP-2                         │
└──────────────────────────────────────────────────────────┘
```

Wide, Auto accept on. Reject, Accept, Search, and Select all are hidden. The X is red while a row is still in the queue.

```
┌──────────────────────────────────────────────────────────┐
│  Current       Bulk Registration  x                      │
│                                                          │
│  [ Auto accept ]                                         │
│                                                          │
│   pending agent     192.0.2.51    DESKTOP-2              │
│   completion                                             │
└──────────────────────────────────────────────────────────┘
```

Narrow, Auto accept off, a machine is waiting. No Search. The X is red.

```
┌────────────────────────────────┐
│ Current    Bulk Registration x │
│                                │
│ [ Auto accept ]  [ Select all ]│
│                                │
│  [ ]   192.0.2.50    DESKTOP-1 │
│  [x]   192.0.2.51    DESKTOP-2 │
│                                │
│ [ Reject ]           [ Accept ]│
└────────────────────────────────┘
```

Narrow, Auto accept off, nothing waiting. The X is orange. A click closes.

```
┌────────────────────────────────┐
│ Current    Bulk Registration x │
│                                │
│ [ Auto accept ]  [ Select all ]│
│                                │
│         No machines            │
└────────────────────────────────┘
```

Narrow, Auto accept on. The same controls are hidden. One row remains.

```
┌────────────────────────────────┐
│ Current    Bulk Registration x │
│                                │
│ [ Auto accept ]                │
│                                │
│  pending agent      DESKTOP-2  │
│  completion                    │
└────────────────────────────────┘
```

### Current behavior

- What you said
  - The desktop bar was applied on a narrow window as well.
  - Search does not belong on a narrow window.
  - Reject and Accept belong on the bottom row when the window is narrow.
  - The desktop arrangement is otherwise right, apart from the gap above Search.
  - Pending should read Bulk Registration, with an X, on both widths.
  - Click closes an empty queue. A hold closes when a row is waiting.
  - Orange becomes red when a row is waiting, using the dashboard colours.
  - Stop registration goes away.
  - On a narrow window, Auto accept and Select all share one row while Auto accept is off.
  - While Auto accept is on, Reject, Accept, Search, and Select all are hidden.
- Observable outcome
  - Pending is the switcher title.
  - One horizontal bar holds Stop bulk registration, Auto accept, Reject, and Accept.
  - Search is the next row, with a margin above it.
  - The dashboard bulk square is red whenever bulk registration is open.

### Codebase observed behavior

- [`controller/tab/Register/Agent.vala`](../../controller/tab/Register/Agent.vala) titles the second page Pending.
  - `needs_attention` is set when the queue has a row. That is the switcher's own dot, not the dashboard orange and red.

```93:98:controller/tab/Register/Agent.vala
			this.pages.add_titled_with_icon(
				this.pending,
				"pending",
				"Pending",
				"hourglass-symbolic"
			);
```

- [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala) packs Stop bulk registration, Auto accept, Reject, and Accept into one bar.
  - The bar's bottom margin is 12. The tick list's top margin is 16. Search sits under both.
  - Stop bulk registration calls `Offering.close`.

```90:112:controller/tab/Register/Pending.vala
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

- [`controller/tab/Pairing.vala`](../../controller/tab/Pairing.vala) always packs Search beside Select all, and the box margin on top is 16.
  - Pending and the six-digit dialog both use that list.
- [`controller/dialog/Pairing.vala`](../../controller/dialog/Pairing.vala) still puts Reject and Accept on a bottom row inside the dialog.
- [`controller/resources/style.css`](../../controller/resources/style.css) `.dashboard-tile.tile-warm` is `#f5c211`. `.dashboard-tile.tile-hot` is `#c01c28`.
- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) builds the bulk square with `tile-hot` only. It does not switch to `tile-warm` when the queue is empty.
- [`controller/widget/HoldButton.vala`](../../controller/widget/HoldButton.vala) is the existing hold. A short click emits `short_click`. A finished hold emits `confirmed`.
- [`controller/Window.vala`](../../controller/Window.vala) `is_narrow` is always false.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) `is_narrow` is true under 600 application pixels.
  - A phone is narrow. A tablet stays wide.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### Phase 1 — The registration bar

##### `controller/resources/style.css`

#### Add — before `.hold-button.holding button`

The hold rule stays later, so a hold is still red.

```css
.bulk-close.tile-warm,
.bulk-close.tile-warm button,
.bulk-close.tile-warm image,
.bulk-close.tile-warm label {
	background-color: #f5c211;
	background-image: none;
	color: #1c1c1c;
}

.bulk-close.tile-hot,
.bulk-close.tile-hot button,
.bulk-close.tile-hot image,
.bulk-close.tile-hot label {
	background-color: #c01c28;
	background-image: none;
	color: #ffffff;
}
```

##### `controller/tab/Pairing.vala`

#### Remove

```vala
		private Gtk.SearchEntry search;
		private Gtk.Button select_all;
```

#### Replace with

```vala
		public Gtk.SearchEntry search;
		public Gtk.Button select_all;
		public Gtk.Box tools;
```

#### Remove

```vala
		/**
		 * Empty list with the search bar.
		 */
		public Pairing()
```

#### Replace with

```vala
		/**
		 * Empty list with the search bar.
		 *
		 * @param narrow true when Search stays off the bar
		 */
		public Pairing(bool narrow = false)
```

#### Remove

```vala
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12);
			bar.append(this.search);
			bar.append(this.select_all);
			this.append(bar);
```

#### Replace with

```vala
			this.tools = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				hexpand = true
			};
			if (narrow) {
				this.select_all.hexpand = true;
			} else {
				this.tools.append(this.search);
			}
			this.tools.append(this.select_all);
			this.append(this.tools);
```

##### `controller/dialog/Pairing.vala`

#### Remove

```vala
			this.queue = new Argus.Controller.Tab.Pairing();
```

#### Replace with

```vala
			this.queue = new Argus.Controller.Tab.Pairing(window.is_narrow);
```

##### `controller/tab/Register/Pending.vala`

#### Remove

```vala
	 * Accept and Reject call ''Offering.accept'' and
	 * ''Offering.reject''. They sit on the top row with
	 * Stop bulk registration and the Auto accept tick.
	 * Stop and the tick show while provisional registration
	 * is open.
```

#### Replace with

```vala
	 * Accept and Reject call ''Offering.accept'' and
	 * ''Offering.reject''. On a wide window they sit on
	 * the top row with Auto accept. On a narrow window
	 * they sit under the list, and Select all shares the
	 * Auto accept row. Auto accept on hides Reject,
	 * Accept, Search, and Select all. The X on Bulk
	 * Registration closes the desk.
```

#### Remove

```vala
		/**
		 * Ends provisional registration.
		 *
		 * Shown on this tab only while bulk registration is open.
		 */
		public Gtk.Button stop_bulk;
		/**
		 * Auto accept for this open bulk registration.
		 *
		 * Shown beside {@link stop_bulk}. The server
		 * stores the value. Hidden while bulk registration
		 * is stopped.
		 */
		public Gtk.CheckButton auto_accept;
```

#### Replace with

```vala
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
```

#### Remove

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
			this.auto_accept.toggled.connect(() => {
				if (this.painting_auto) {
					return;
				}
				this.on_auto_accept.begin(this.auto_accept.active);
			});
			this.append(bar);
			this.append(this.toasts);
```

#### Replace with

```vala
			this.queue = new Argus.Controller.Tab.Pairing(window.is_narrow);
			this.queue.margin_top = 0;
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
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 12,
				margin_start = 12,
				margin_end = 12
			};
			bar.append(this.auto_accept);
			if (window.is_narrow) {
				bar.append(this.queue.select_all);
				var bottom = new Gtk.CenterBox() {
					hexpand = true,
					start_widget = this.reject,
					end_widget = this.accept
				};
				this.manual = bottom;
				this.queue.append(bottom);
				this.queue.tools.visible = false;
			} else {
				var decide = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
					halign = Gtk.Align.END,
					hexpand = true
				};
				decide.append(this.reject);
				decide.append(this.accept);
				this.manual = decide;
				bar.append(decide);
			}
			this.toasts = new Adw.ToastOverlay() {
				hexpand = true,
				vexpand = true,
				child = this.queue
			};
			this.auto_accept.toggled.connect(() => {
				if (this.painting_auto) {
					return;
				}
				this.apply_bar();
				this.on_auto_accept.begin(this.auto_accept.active);
			});
			this.append(bar);
			this.append(this.toasts);
			this.apply_bar();
```

#### Remove

```vala
			this.window.dashboard.bulk_label.label =
				"Bulk registration active";
			if (on) {
				this.window.dashboard.bulk_label.label =
					"Bulk registration open (auto accept on)";
			}
		}
```

#### Replace with

```vala
			this.window.dashboard.bulk_label.label =
				"Bulk registration active";
			if (on) {
				this.window.dashboard.bulk_label.label =
					"Bulk registration open (auto accept on)";
			}
			this.apply_bar();
		}
```

#### Add — `stop` and `apply_bar` after `show_auto`

```vala
		/**
		 * Close bulk registration.
		 *
		 * A waiting row ignores a click. Holding closes.
		 * An empty queue closes on a click. The call is
		 * ''Offering.close''.
		 *
		 * @param held true when the X was held
		 */
		public void stop(bool held)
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
		}

		/**
		 * Show or hide Reject, Accept, Search, and Select all.
		 *
		 * Hidden while Auto accept is ticked and bulk
		 * registration is open. Search stays off a narrow
		 * window. The queue stays.
		 */
		public void apply_bar()
		{
			var show = !this.auto_accept.visible || !this.auto_accept.active;
			this.reject.visible = show;
			this.accept.visible = show;
			this.manual.visible = show;
			this.queue.search.visible = show && !this.window.is_narrow;
			this.queue.select_all.visible = show;
			this.queue.tools.visible = show && !this.window.is_narrow;
		}
```

##### `controller/tab/Register/Agent.vala`

#### Remove

```vala
		 * The Bulk registration button hides, and the Pending
		 * tab is shown so it can be stopped.
```

#### Replace with

```vala
		 * The Bulk registration button hides. The X on
		 * Bulk Registration closes the desk.
```

#### Remove

```vala
	 * Bulk registration is for agents. {@link Pending} is the
	 * provisional queue and the place that stops bulk
	 * registration. The {@link Adw.ViewSwitcher} switches
	 * between them. Pending stays hidden until the queue has
	 * a row or bulk registration is open, and it is selected
	 * when bulk registration starts or a new row arrives.
```

#### Replace with

```vala
	 * Bulk registration is for agents. {@link Pending} is the
	 * queue. The switcher titles are Current and Bulk
	 * Registration. The X on that title closes the desk.
	 * The page stays hidden until the queue has a row or
	 * bulk registration is open, and it is selected when
	 * bulk registration starts or a new row arrives.
```

#### Add — fields after `pending_stack_page`

```vala
		private Gtk.ToggleButton current_tab;
		private Gtk.ToggleButton bulk_tab;
		private Gtk.Box bulk_row;
		private Argus.Controller.Widget.HoldButton bulk_close;
		private bool painting_tab = false;
```

#### Remove

```vala
			this.pending_stack_page = this.pages.get_page(this.pending);
			this.pending_stack_page.visible = false;
			this.sync_pending(false);
			this.pending.queue.store.items_changed.connect(() => {
				this.sync_pending(true);
			});
			this.append(new Adw.ViewSwitcher() {
				stack = this.pages,
				policy = Adw.ViewSwitcherPolicy.WIDE,
				hexpand = true,
				margin_start = 12,
				margin_end = 12,
				margin_top = 6,
				margin_bottom = 4
			});
			this.append(this.pages);
			this.notify["bulk-on"].connect(() => {
				this.current.bulk_registration.visible = !this.bulk_on;
				this.current.agent_registration.sensitive = !this.bulk_on;
				this.current.controller_registration.sensitive = !this.bulk_on;
				this.pending.stop_bulk.visible = this.bulk_on;
				this.pending.auto_accept.visible = this.bulk_on;
				if (!this.bulk_on) {
					this.pending.show_auto(false);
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

#### Replace with

```vala
			this.pending_stack_page = this.pages.get_page(this.pending);
			this.pending_stack_page.visible = false;
			this.current_tab = new Gtk.ToggleButton.with_label("Current") {
				active = true
			};
			this.bulk_tab = new Gtk.ToggleButton.with_label("Bulk Registration");
			this.bulk_close = new Argus.Controller.Widget.HoldButton() {
				icon_name = "window-close-symbolic",
				visible = false
			};
			this.bulk_close.add_css_class("bulk-close");
			this.bulk_close.add_css_class("tile-warm");
			this.bulk_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				visible = false
			};
			this.bulk_row.append(this.bulk_tab);
			this.bulk_row.append(this.bulk_close);
			var switcher = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_start = 12,
				margin_end = 12,
				margin_top = 6,
				margin_bottom = 4
			};
			switcher.append(this.current_tab);
			switcher.append(this.bulk_row);
			this.current_tab.toggled.connect(() => {
				if (this.painting_tab || !this.current_tab.active) {
					return;
				}
				this.painting_tab = true;
				this.bulk_tab.active = false;
				this.painting_tab = false;
				this.pages.visible_child_name = "current";
			});
			this.bulk_tab.toggled.connect(() => {
				if (this.painting_tab || !this.bulk_tab.active) {
					return;
				}
				this.painting_tab = true;
				this.current_tab.active = false;
				this.painting_tab = false;
				this.pages.visible_child_name = "pending";
			});
			this.pages.notify["visible-child-name"].connect(() => {
				var on_pending = this.pages.visible_child_name == "pending";
				this.painting_tab = true;
				this.current_tab.active = !on_pending;
				this.bulk_tab.active = on_pending;
				this.painting_tab = false;
			});
			this.bulk_close.short_click.connect(() => {
				this.pending.stop(false);
			});
			this.bulk_close.confirmed.connect(() => {
				this.pending.stop(true);
			});
			this.sync_pending(false);
			this.pending.queue.store.items_changed.connect(() => {
				this.sync_pending(true);
			});
			this.append(switcher);
			this.append(this.pages);
			this.notify["bulk-on"].connect(() => {
				this.current.bulk_registration.visible = !this.bulk_on;
				this.current.agent_registration.sensitive = !this.bulk_on;
				this.current.controller_registration.sensitive = !this.bulk_on;
				this.bulk_close.visible = this.bulk_on;
				this.pending.auto_accept.visible = this.bulk_on;
				this.paint_close();
				if (!this.bulk_on) {
					this.pending.show_auto(false);
					var count = this.pending.queue.store.get_n_items();
					this.pending_stack_page.visible = count > 0;
					this.bulk_row.visible = count > 0;
					if (count < 1 && this.pages.visible_child_name == "pending") {
						this.pages.visible_child_name = "current";
					}
					return;
				}
				this.pending_stack_page.visible = true;
				this.bulk_row.visible = true;
				this.pages.visible_child_name = "pending";
				this.pending.apply_bar();
			});
```

The titled page name stays Pending in `add_titled_with_icon`. The visible title is the toggle.

#### Remove

```vala
			this.pages.add_titled_with_icon(
				this.pending,
				"pending",
				"Pending",
				"hourglass-symbolic"
			);
```

#### Replace with

```vala
			this.pages.add_titled_with_icon(
				this.pending,
				"pending",
				"Bulk Registration",
				"hourglass-symbolic"
			);
```

#### Remove

```vala
			this.pending_stack_page.visible = count > 0 || this.bulk_on;
			this.pending_stack_page.needs_attention = count > 0;
```

#### Replace with

```vala
			this.pending_stack_page.visible = count > 0 || this.bulk_on;
			this.bulk_row.visible = count > 0 || this.bulk_on;
			this.paint_close();
```

#### Add — `paint_close` after `sync_pending`

```vala
		/**
		 * Colour the X from the queue size.
		 *
		 * Orange while the queue is empty. Red when it has a row.
		 */
		private void paint_close()
		{
			this.bulk_close.remove_css_class("tile-warm");
			this.bulk_close.remove_css_class("tile-hot");
			if (this.pending.queue.store.get_n_items() > 0) {
				this.bulk_close.add_css_class("tile-hot");
				return;
			}
			this.bulk_close.add_css_class("tile-warm");
		}
```

##### `controller/tab/Dashboard.vala`

#### Remove

```vala
	 * other places. While bulk registration is open, a red
	 * square sits first and names how many machines are waiting
```

#### Replace with

```vala
	 * other places. While bulk registration is open, a square
	 * sits first and names how many machines are waiting
```

#### Add — field after `bulk_child`

```vala
		public Gtk.Button bulk_tile;
```

#### Remove

```vala
			var bulk = new Gtk.Button() {
				child = bulk_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-hot" },
				cursor = pointer
			};
			bulk.clicked.connect(() => {
				this.window.tabs.select_key("registration");
				this.window.register_page.focus_pending();
			});
			flow.append(bulk);
```

#### Replace with

```vala
			this.bulk_tile = new Gtk.Button() {
				child = bulk_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-warm" },
				cursor = pointer
			};
			this.bulk_tile.clicked.connect(() => {
				this.window.tabs.select_key("registration");
				this.window.register_page.focus_pending();
			});
			flow.append(this.bulk_tile);
```

#### Add — `paint_bulk` after the constructor

```vala
		/**
		 * Colour the bulk square from the waiting count.
		 *
		 * Orange when the label is 0. Red otherwise.
		 */
		public void paint_bulk()
		{
			this.bulk_tile.css_classes = { "dashboard-tile", "tile-warm" };
			if (this.bulk_count.label != "0") {
				this.bulk_tile.css_classes = { "dashboard-tile", "tile-hot" };
			}
		}
```

##### `controller/Window.vala`

#### Remove

```vala
			this.register_page.notify["bulk-on"].connect(() => {
				this.dashboard.bulk_child.visible = this.register_page.bulk_on;
				this.dashboard.bulk_count.label =
					this.register_page.pending.queue.store.get_n_items().to_string();
				this.dashboard.bulk_label.label = "Bulk registration active";
			});
			this.register_page.pending.queue.store.items_changed.connect(() => {
				this.dashboard.bulk_count.label =
					this.register_page.pending.queue.store.get_n_items().to_string();
			});
```

#### Replace with

```vala
			this.register_page.notify["bulk-on"].connect(() => {
				this.dashboard.bulk_child.visible = this.register_page.bulk_on;
				this.dashboard.bulk_count.label =
					this.register_page.pending.queue.store.get_n_items().to_string();
				this.dashboard.bulk_label.label = "Bulk registration active";
				this.dashboard.paint_bulk();
			});
			this.register_page.pending.queue.store.items_changed.connect(() => {
				this.dashboard.bulk_count.label =
					this.register_page.pending.queue.store.get_n_items().to_string();
				this.dashboard.paint_bulk();
			});
```

##### `controller/android/Window.vala`

#### Add — after `pending_opened` is connected

The desktop window already copies the queue size. This window does not.

```vala
			this.register_page.notify["bulk-on"].connect(() => {
				this.dashboard.bulk_child.visible = this.register_page.bulk_on;
				this.dashboard.bulk_count.label =
					this.register_page.pending.queue.store.get_n_items().to_string();
				this.dashboard.bulk_label.label = "Bulk registration active";
				this.dashboard.paint_bulk();
			});
			this.register_page.pending.queue.store.items_changed.connect(() => {
				this.dashboard.bulk_count.label =
					this.register_page.pending.queue.store.get_n_items().to_string();
				this.dashboard.paint_bulk();
			});
```

### LLM

- ℹ️ Stop bulk registration is the labelled button in [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala). The user deleted that control. Close moves to the X.
- ℹ️ `Adw.ViewStackPage.title` is a string, so the X is a hold button drawn on that title row rather than a character inside the title property.
- ℹ️ Orange is `#f5c211` (`tile-warm`). Red is `#c01c28` (`tile-hot`). The dashboard square is `tile-hot` for the whole open desk today.
- ℹ️ A row still in pending agent completion counts as waiting. The hold follows the queue size.
- ℹ️ The gap above Search is the bar `margin_bottom` of 12 plus the tick list `margin_top` of 16.
- ℹ️ On a narrow window, Select all is packed into the Auto accept bar while that tick is off. It does not get a row of its own.
- ℹ️ Auto accept on hides Reject, Accept, Search, and Select all. It does not hide the queue or the X. The six-digit dialog has no Auto accept tick, so its buttons stay.
- 🚫 Do not apply either phase until the pictures are approved.
