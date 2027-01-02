# Company dashboard is missing name edit, the disconnected reconnect bar, and the deregister row

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 There should be a pencil to the right of the company name.
- 🔷 Demo Mode is a bit weird because in theory you should not allow rename, but without that we cannot test name editing.
- 🔷 With Demo, updating the name and unfocusing will not actually save it.
- 🔷 There will be a pencil icon to the right of the name, relatively normal size.
- 🔷 Clicking on the name or the pencil will toast long hold to edit.
- 🔷 We do not need a progress bar. We just need a long hold to edit, a second or so. It is not the long hold used for delete.
- 🔷 That long hold turns the name into an editable text area.
- 🔷 Unfocusing turns it back into a label with the pencil.
- 🔷 The pencil disappears while editing.
- 🔷 The text area can be the full width except for the right-hand icon.
- 🔷 When the thing is disconnected, currently we hide everything.
- 🔷 Make a button appear underneath the subtext and above the pills.
- 🔷 Server disconnected reconnect, a button full width and in the orange colour, so it is clear that it is disconnected and you need to reconnect.
- 🔷 Demo will also show deregister and disconnect, but it does not actually do anything.
- 🔷 It is a standard long full width button at the bottom.
- 🔷 It can be just like the other rows. The only difference is that it is a long press, so we need to modify the standard row for those things.
- 🔷 It would say capitals DEREGISTER AND DISCONNECT, and underneath it says hold this.
- 🔷 There would not be a right arrow on it.
- 🔷 The text entry box needs padding left, right, top, and bottom. It is too tight.
- 🔷 Move the subtext underneath that down by about three or four pixels.
- 🔷 The deregister row needs a footer overlay like the hold button to indicate that you are holding it and it is counting down.
- 🔷 It should not be in all capitals.
- 🔷 The subtext should be hold down to disconnect from the server and deregister.
- 🔷 Add a tiny margin on those buttons between the main headline and the subtext of about four pixels.
- 🔷 The subtext on Distributables, Scripts, and the other place rows appears bold. It should be regular, the same as the subtext under the company name.
- 🔷 The deregister hold should follow the existing hold button. Do not reinvent that control.
- 🔷 The deregister row was not asked to sit at the bottom of the page. Pinning it there put the toaster on top of it.
- 🔷 The hold and press on disconnect should show a red bar counting down on the bottom of that area. It is not appearing.
- 🔷 After a live deregister, the controller should open Companies overview.
- 🔷 There is a big gap between Deregister and disconnect and the Server IP addresses at the bottom. That gap can be removed.

### Success scenario

- The company name has a pencil on its right, including in Demo Mode.
- A tap on the name or the pencil toasts `Long hold to edit`.
- A hold of about one second, with no progress bar, turns the name into an entry. The pencil hides.
- On Android, that hold also opens the soft keyboard.
- The entry uses the name-row width. The bird stays on the right.
- Unfocusing turns the entry back into the label and the pencil.
- A tap elsewhere on the dashboard, or Enter, also ends the edit.
- A live company saves the new name. Demo Mode shows the new name and does not write it.
- After give-up, the dashboard stays visible. A full-width orange `Server disconnected. Reconnect` button sits under the version line and above the pills.
- The name entry has padding on all four sides. The version line sits about four pixels lower.
- Place rows and the deregister row have about four pixels between the title and the subtitle.
- Place-row subtext is regular weight, matching the version line under the company name.
- Demo Mode shows a full-width place-style row after Agents / Controllers: `Deregister and disconnect`, subtitle `hold down to disconnect from the server and deregister`, no chevron.
- Holding that row shows the hold-button countdown bar along the bottom.
- The deregister row stays in the scrolled page. A toast does not sit on top of it.
- The dashboard click that ends a name edit does not take the deregister hold.
- A hold on the deregister row stays active long enough to show the countdown bar.
- A short tap on that row does not deregister. A completed hold on a live company still deregisters. A completed hold in Demo Mode does nothing.
- Server IP addresses sit directly under Deregister and disconnect. The extra gap between those two is gone.

### Current behavior

- What you said
  - There should be a pencil to the right of the company name.
  - Demo Mode should still allow a name edit so the path can be tested, without saving.
  - Clicking the name or the pencil should toast long hold to edit.
  - A long hold of about a second, with no progress bar, should open the name for editing.
  - Unfocusing should restore the label and the pencil.
  - When disconnected, a full-width orange reconnect button should sit under the subtext and above the pills.
  - Demo Mode should show a place-style long-press row: DEREGISTER AND DISCONNECT, hold this, no right arrow.
  - The gap between Deregister and disconnect and Server IP addresses can be removed.
- Tool calls
  - Read [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala).
  - Read [`controller/widget/HoldButton.vala`](../../controller/widget/HoldButton.vala).
  - Read [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala).
  - Read [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) company-name save.
  - Read [`controller/android/Window.vala`](../../controller/android/Window.vala) give-up handling.
  - Read [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala).
  - Read [`docs/mockups/company daskboard.webp`](../mockups/company%20daskboard.webp).
  - Read `/tmp/argus-dashboard-mockup/emu-company-dashboard-11.png`.
- Observable outcome
  - Demo Mode company dashboard shows `Demo Mode` with the bird on the right. There is no pencil.
  - The place rows end at Agents / Controllers. There is no deregister row.
  - Demo Mode cannot drop `Session.link`, so the reconnect button is not on that screenshot.

### Codebase observed behavior

- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) builds `edit_company` and never connects a click or a hold.

```vala
			this.edit_company = new Gtk.Button.from_icon_name("document-edit-symbolic") {
				valign = Gtk.Align.CENTER,
				css_classes = { "flat" },
				cursor = pointer,
				tooltip_text = "Edit company name"
			};
```

- The same file puts `reconnect` at the top of the page, centred, as `suggested-action`.

```vala
			this.reconnect = new Gtk.Button.with_label("Reconnect") {
				halign = Gtk.Align.CENTER,
				margin_top = 24,
				margin_bottom = 12,
				visible = false,
				css_classes = { "suggested-action" }
			};
			page.append(this.reconnect);
```

- `fill` hides the pencil and the footer in Demo Mode.

```vala
			var demo = this.window.server.name == Argus.Controller.Demo.COMPANY;
			this.edit_company.visible = !demo;
			this.footer.visible = !demo;
```

- `remove_hold` is a red trash `HoldButton`. Hold time is the delete default of 2000 ms, with a progress bar.

```vala
			this.remove_hold = new Argus.Controller.Widget.HoldButton() {
				icon_name = "user-trash-symbolic",
				label = "Deregister and Disconnect company",
				hexpand = true,
				css_classes = { "company-dashboard-remove" }
			};
```

- [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala) always appends the chevron. It has no subtitle-only hold form.
- [`controller/widget/HoldButton.vala`](../../controller/widget/HoldButton.vala) shows one label beside an icon. It has no second line.
- [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) saves a live company name as `hostname` through `save(client_db)`.
- [`controller/Demo/namespace.vala`](../../controller/Demo/namespace.vala) `company` is not written to the client database.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) `connect` watches `Session.link` only after a cast to `Argus.Controller.Session`. Demo `rpc` is `Argus.Controller.Demo.Session`, so that watch returns.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) `show_link` on `DOWN` selects the dashboard and leaves the page content in place. The reconnect control is the dashboard button.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) puts `remove_hold` above `footer`. `remove_hold` has `margin_bottom` 18. `footer` has `margin_top` 24.

```vala
			this.footer = new Gtk.Box(Gtk.Orientation.VERTICAL, 8) {
				margin_top = 24,
				margin_bottom = 8,
				margin_start = 18,
				margin_end = 18,
				hexpand = true
			};
```

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ Phase 1 — Pencil, one-second hold, and name entry

- Why
  - The pencil is unwired and hidden in Demo Mode.
  - Name edit needs a short hold with no progress bar.
  - Demo Mode must show the edited name and skip `save`.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)

#### Add

```vala
		/**
		 * Company name while it is being edited.
		 *
		 * Hidden until a one-second hold on the name or the pencil.
		 * Unfocus restores {@link company_name} and {@link edit_company}.
		 */
		public Gtk.Entry company_entry;
		private bool editing = false;
```

#### Replace with

```vala
			this.company_name = new Gtk.Label("") {
				halign = Gtk.Align.START,
				hexpand = true,
				xalign = 0,
				can_target = true,
				css_classes = { "company-dashboard-name" }
			};
			this.edit_company = new Gtk.Button.from_icon_name("document-edit-symbolic") {
				valign = Gtk.Align.CENTER,
				css_classes = { "flat" },
				cursor = pointer,
				tooltip_text = "Edit company name"
			};
			this.company_entry = new Gtk.Entry() {
				hexpand = true,
				visible = false,
				css_classes = { "company-dashboard-name" }
			};
```

#### Add

```vala
			name_row.append(this.company_entry);
			var name_held = false;
			var name_click = new Gtk.GestureClick();
			name_click.released.connect(() => {
				if (name_held || this.editing) {
					name_held = false;
					return;
				}
				this.toasts.add_toast(new Adw.Toast("Long hold to edit"));
			});
			this.company_name.add_controller(name_click);
			this.edit_company.clicked.connect(() => {
				if (this.editing) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("Long hold to edit"));
			});
			var name_hold = new Gtk.GestureLongPress() {
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			name_hold.set_delay_factor(2.0);
			name_hold.pressed.connect(() => {
				name_held = true;
				this.editing = true;
				this.company_entry.text = this.company_name.label;
				this.company_name.visible = false;
				this.edit_company.visible = false;
				this.company_entry.visible = true;
				this.company_entry.grab_focus();
			});
			name_row.add_controller(name_hold);
			var name_focus = new Gtk.EventControllerFocus();
			name_focus.leave.connect(() => {
				if (!this.editing) {
					return;
				}
				var text = this.company_entry.text.strip();
				if (text != "") {
					this.window.server.hostname = text;
					this.company_name.label = text;
				}
				if (text != "" &&
					this.window.server.name != Argus.Controller.Demo.COMPANY) {
					try {
						this.window.server.save(this.window.app.client_db);
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
				}
				if (text == "") {
					this.company_name.label = this.window.server.title;
				}
				this.company_entry.visible = false;
				this.company_name.visible = this.company_name.label != "";
				this.edit_company.visible = true;
				this.editing = false;
			});
			this.company_entry.add_controller(name_focus);
			this.company_entry.activate.connect(() => {
				this.company_name.grab_focus();
			});
```

#### Replace with

```vala
			if (!this.editing) {
				this.company_name.label = this.window.server.title;
				this.company_name.visible = this.window.server.title != "";
				this.edit_company.visible = true;
			}
```

#### ✔️ Phase 2 — Orange reconnect bar under the version line

- Why
  - Give-up currently offers a small centred Reconnect at the top.
  - The disconnected control belongs under the version line and above the pills, full width and orange.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)

#### Replace with

```vala
			this.reconnect = new Gtk.Button.with_label("Server disconnected. Reconnect") {
				hexpand = true,
				margin_top = 12,
				margin_start = 16,
				margin_end = 16,
				visible = false,
				css_classes = { "company-dashboard-reconnect" }
			};
```

#### Remove

```vala
			page.append(this.reconnect);
```

#### Add

```vala
			page.append(company_row);
			page.append(this.reconnect);
```

#### Replace with

```vala
					this.reconnect.label = "Server disconnected. Reconnect";
```

- [`controller/resources/style.css`](../../controller/resources/style.css)

#### Add

```css
button.company-dashboard-reconnect {
	background-color: #ff7800;
	background-image: none;
	color: #ffffff;
	border: none;
	box-shadow: none;
	border-radius: 8px;
	padding: 10px 16px;
	font-weight: 700;
}

button.company-dashboard-reconnect:hover {
	background-color: #e56d00;
	color: #ffffff;
}
```

#### ✔️ Phase 3 — Place-style deregister hold row, including Demo Mode

- Why
  - The current control is a red trash hold, hidden in Demo Mode.
  - The row should match the place rows, with a second line and no chevron.
  - Demo Mode shows the row. A completed hold there does nothing.
- [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala)

#### Replace with

```vala
		/**
		 * Build the place link.
		 *
		 * @param title place name
		 * @param subtitle sentence under the name
		 * @param chevron true to show the right arrow
		 */
		public DashboardButton(string title, string subtitle, bool chevron = true)
		{
			var pointer = new Gdk.Cursor.from_name("pointer", null);
			var text = new Gtk.Box(Gtk.Orientation.VERTICAL, 1) {
				hexpand = true,
				valign = Gtk.Align.CENTER
			};
			text.append(new Gtk.Label(title) {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "company-dashboard-place" },
				cursor = pointer
			});
			text.append(new Gtk.Label(subtitle) {
				halign = Gtk.Align.START,
				xalign = 0,
				ellipsize = Pango.EllipsizeMode.END,
				css_classes = { "company-dashboard-sub" },
				cursor = pointer
			});
			var box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				hexpand = true
			};
			box.append(text);
			if (chevron) {
				box.append(new Gtk.Image.from_icon_name("argus-chevron-symbolic") {
					pixel_size = 13,
					valign = Gtk.Align.CENTER,
					css_classes = { "company-dashboard-chevron" },
					cursor = pointer
				});
			}
			this.child = box;
			this.hexpand = true;
			this.css_classes = { "company-dashboard-card" };
			this.cursor = pointer;
		}
```

- [`controller/widget/HoldButton.vala`](../../controller/widget/HoldButton.vala)

#### Add

```vala
		/**
		 * Second line under {@link label}. Empty hides that line.
		 *
		 * A place-style hold row sets this to the hold hint.
		 */
		public string subtitle { get; set; default = ""; }
```

#### Replace with

```vala
			var image = new Gtk.Image() {
				icon_name = this.icon_name,
				visible = this.icon_name != ""
			};
			var text = new Gtk.Label(this.label) {
				visible = this.label != ""
			};
			var sub = new Gtk.Label(this.subtitle) {
				halign = Gtk.Align.START,
				xalign = 0,
				visible = this.subtitle != "",
				css_classes = { "company-dashboard-sub" }
			};
			var labels = new Gtk.Box(Gtk.Orientation.VERTICAL, 1) {
				hexpand = true,
				valign = Gtk.Align.CENTER
			};
			labels.append(text);
			labels.append(sub);
			var content = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				hexpand = true
			};
			content.append(image);
			content.append(labels);
			this.button = new Gtk.Button() {
				child = content,
				focus_on_click = false,
				hexpand = true,
				css_classes = { "flat" }
			};
			this.bind_property("icon-name", image, "icon-name", GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("label", text, "label", GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("subtitle", sub, "label", GLib.BindingFlags.SYNC_CREATE);
			this.notify["label"].connect(() => {
				text.visible = this.label != "";
			});
			this.notify["icon-name"].connect(() => {
				image.visible = this.icon_name != "";
			});
			this.notify["subtitle"].connect(() => {
				sub.visible = this.subtitle != "";
				if (this.subtitle == "") {
					content.halign = Gtk.Align.CENTER;
					text.halign = Gtk.Align.CENTER;
					return;
				}
				content.halign = Gtk.Align.FILL;
				text.halign = Gtk.Align.START;
				text.xalign = 0;
				text.add_css_class("company-dashboard-place");
				this.button.add_css_class("company-dashboard-card");
			});
```

- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)

#### Replace with

```vala
			this.remove_hold = new Argus.Controller.Widget.HoldButton() {
				icon_name = "",
				label = "DEREGISTER AND DISCONNECT",
				subtitle = "hold this",
				hexpand = true,
				css_classes = { "company-dashboard-remove" }
			};
			this.remove_hold.short_click.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Hold this"));
			});
			this.remove_hold.confirmed.connect(() => {
				if (this.window.server.name == Argus.Controller.Demo.COMPANY) {
					return;
				}
				this.window.activate_action("win.deregister", null);
			});
```

#### Replace with

```vala
			this.footer.append(this.addresses_heading);
			this.footer.append(this.addresses_label);
			this.body.append(this.places);
			this.body.append(this.footer);
			this.body.append(this.remove_hold);
```

#### Replace with

```vala
			this.footer.visible = this.window.server.addresses_subtitle != "";
```

- [`controller/resources/style.css`](../../controller/resources/style.css)

#### Replace with

```css
.company-dashboard-remove.hold-button,
.company-dashboard-remove.hold-button button {
	background-color: #ffffff;
	background-image: none;
	color: #111111;
}

.company-dashboard.is-narrow .company-dashboard-remove.hold-button button.company-dashboard-card {
	border: none;
	border-bottom: 1px solid #ececee;
	border-radius: 0;
	padding: 14px 20px;
	min-height: 0;
	background-color: #ffffff;
}
```

#### ✔️ Phase 5 — Android keyboard after the name hold

- Why
  - Long hold focuses the entry with `grab_focus()`.
  - Pixie GTK leaves the keyboard down after `grab_focus()`. A tap calls `gtk_text_activate_osk`.
  - [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) already calls that after `grab_focus()` on Android.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)

#### Add

```vala
#if ANDROID
[CCode (cheader_filename = "gtk/gtk.h")]
extern void gtk_text_activate_osk(Gtk.Text self, Gdk.Event? event);
#endif
```

#### Replace with

```vala
				this.company_entry.grab_focus();
#if ANDROID
				var name_text = (Gtk.Text) this.company_entry.get_delegate();
				gtk_text_activate_osk(name_text, null);
#endif
```

#### ✔️ Phase 6 — Pencil sits on the name, deregister row sits with the place rows

- Why
  - The name label `hexpand` pushes the pencil against the bird.
  - `margin_top` on the deregister row leaves a gap under Agents / Controllers.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)

#### Replace with

```vala
			this.company_name = new Gtk.Label("") {
				halign = Gtk.Align.START,
				xalign = 0,
				can_target = true,
				focusable = true,
				css_classes = { "company-dashboard-name" }
			};
```

#### Replace with

```vala
				margin_top = 0,
```

#### ✔️ Phase 7 — Tap elsewhere ends the name edit

- Why
  - Emulator: after the hold, the entry stayed open when the bird or the version line was tapped.
  - Those widgets are not focusable, so `EventControllerFocus.leave` did not fire.
  - Navigating to Distributables did fire leave, and the label returned as `Lab Demo`.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)

#### Add

```vala
			this.focusable = true;
			var page_click = new Gtk.GestureClick();
			page_click.released.connect((n, x, y) => {
				if (!this.editing) {
					return;
				}
				var picked = this.pick(x, y, Gtk.PickFlags.DEFAULT);
				if (picked == this.company_entry) {
					return;
				}
				if (picked != null &&
					picked.get_ancestor(typeof(Gtk.Entry)) == this.company_entry) {
					return;
				}
				this.grab_focus();
			});
			this.add_controller(page_click);
```

#### Replace with

```vala
			this.company_entry.activate.connect(() => {
				this.grab_focus();
			});
```

#### ✔️ Phase 4 — Changelog

- [`CHANGELOG.md`](../../CHANGELOG.md) under `0.1.168` Changed.

#### Add

```markdown
- Company dashboard name has a pencil. A tap toasts long hold to edit. A one-second hold opens the name. Demo Mode shows the new name and does not save it.
- After reconnect gives up, Dashboard shows a full-width orange Server disconnected. Reconnect button under the version line.
- Demo Mode shows DEREGISTER AND DISCONNECT as a place-style hold row. That hold does nothing in Demo Mode.
- On Android, a long hold on the company dashboard name opens the soft keyboard.
```

#### Phase 8 — Entry padding, row spacing, and deregister hold bar

- Why
  - The name entry CSS sets `padding: 0`.
  - Place-row title and subtitle use 1 px box spacing.
  - Dashboard remove CSS keeps the hold row white, including while `holding`, and the hold bar is white.
- [`controller/resources/style.css`](../../controller/resources/style.css)

#### Replace with

```css
entry.company-dashboard-name {
	padding: 6px 10px;
	min-height: 0;
}

label.company-dashboard-meta {
	font-size: 12px;
	font-weight: 400;
	color: #898d93;
	margin-top: 4px;
}

label.company-dashboard-sub {
	color: #8a8c93;
	font-size: 12px;
	font-weight: 400;
}

.company-dashboard-remove.hold-button.holding,
.company-dashboard-remove.hold-button.holding button,
.company-dashboard.is-narrow .company-dashboard-remove.hold-button.holding button.company-dashboard-card {
	background-color: #c01c28;
	background-image: none;
	color: #ffffff;
}

.company-dashboard-remove.hold-button.holding label {
	color: #ffffff;
}
```

- [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala)

#### Replace with

```vala
			var text = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
```

- [`controller/widget/HoldButton.vala`](../../controller/widget/HoldButton.vala)

#### Replace with

```vala
			var labels = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
```

- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)
  - Emulator hold on the deregister row never turned red. `Gtk.GestureClick` is exclusive by default and claims the press, so `HoldButton` never starts.
  - The page click that ends a name edit sets `exclusive = false`.

#### Replace with

```vala
			var page_click = new Gtk.GestureClick() {
				exclusive = false
			};
```

#### Replace with

```vala
				label = "Deregister and disconnect",
				subtitle = "hold down to disconnect from the server and deregister",
```

#### Replace with

```vala
				this.toasts.add_toast(new Adw.Toast("Hold down to disconnect from the server and deregister"));
```

#### Phase 9 — Keep the deregister row in the page

- Why
  - Pinning `remove_hold` under the scrolled window put the toast overlay on top of that row.
  - The row belongs after Agents / Controllers, in the same scrolled page.
  - Hold feedback stays the existing `HoldButton` countdown. Do not add a second hold path.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)

#### Replace with

```vala
			this.toasts = new Adw.ToastOverlay() {
				child = scroll,
				hexpand = true,
				vexpand = true
			};
```

#### Replace with

```vala
			this.body.append(this.places);
			this.body.append(this.remove_hold);
			this.body.append(this.footer);
			page.append(this.body);
```

### LLM

- ℹ️ Coding standards read for this change: docblocks, string-interpolation, temporary-variables, brace-placement, underscore-prefix, this-prefix, reducing-nesting, glib-namespace-prefix, try-catch-scope, switch-case, property-initialization, gobject-construct-blocks, avoiding-nullable-types, defensive-code-null-checks, line-length-breaking, debug-warning-statements, signal-handlers-construct, method-names-new-methods, agent-compliance-gate. Also `docs/code-documentation.md`.
- ℹ️ No new methods. Handlers stay inline in the constructor.
- ℹ️ GTK `GestureLongPress` default is 500 ms. `set_delay_factor(2.0)` is the one-second name hold. Delete hold stays `HoldButton` at 2000 ms with the progress bar.
- ℹ️ Demo `company()` is not in the client database. Saving that row would write a sample company. Demo sets `hostname` in memory only.
- ℹ️ Demo `rpc` is not `Argus.Controller.Session`, so the reconnect bar cannot be opened from Demo Mode. Verify that bar on a live company after give-up.
- ℹ️ `DashboardButton` gains a `chevron` argument so the standard row can omit the arrow. The deregister control stays a `HoldButton` because the action is a long press. `HoldButton.subtitle` paints the second line.
- ✔️ Desktop `ninja -C build controller/argusrm-controller` succeeded. Existing Vala/C warnings only.
- ✔️ Android Pixie APK installed on `emulator-5554`. `lastUpdateTime` 2027-01-02 08:35:01.
- ✔️ Demo Mode screenshot `/tmp/argus-dashboard-mockup/emu-company-dashboard-14.png`: pencil beside `Demo Mode`, deregister row with `hold this` and no chevron.
- ✔️ Tap on the name toasted `Long hold to edit`. One-second hold opened the entry, hid the pencil, and opened the keyboard (`mInputShown=true`).
- ✔️ Typed `Lab Demo`, tapped the version line, label and pencil returned. Restart restored `Demo Mode`.
- ✔️ Short tap on deregister toasted `Hold this`. A completed hold stayed on the dashboard.
- ⏳ Reconnect bar is in the tree. Demo Mode cannot drop `Session.link`. Needs a live company give-up to see the orange bar.
- ✔️ Desktop `ninja -C build` succeeded after putting the deregister row back in the scrolled page.
- ✔️ Android Pixie APK installed on `emulator-5554`. `lastUpdateTime` 2027-01-02 09:00:57.
- ✔️ `/tmp/argus-dashboard-mockup/emu-company-dashboard-20.png`: `Deregister and disconnect` sits after Agents / Controllers, in the page.
- ✔️ `/tmp/argus-dashboard-mockup/emu-company-dashboard-20-toast.png`: tap toast sits at the bottom of the screen. It does not cover the deregister row.
- ⏳ Mid-hold screenshot `/tmp/argus-dashboard-mockup/emu-company-dashboard-20-holding.png` still shows the row white. The countdown bar did not appear.
- 🚫 Do not start the desktop controller UI.
- ✔️ 2027-01-02 09:16: a short tap on deregister still toasts. Hold starts. Mid-hold `/tmp/argus-dashboard-mockup/emu-hold-150ms.png` stays white, with no countdown bar.
- ✔️ Settings Disconnect hold still turns red with the white countdown bar. That `HoldButton` does not set `css_classes`.
- ✔️ [`controller/tab/Register/Agent.vala`](../../controller/tab/Register/Agent.vala) keeps `hold-button` by calling `add_css_class` after construction.
- 💩 Dashboard `css_classes = { "company-dashboard-remove" }` replaces `hold-button`. Holding styles never match. The white countdown bar sits on the white row.

#### ✔️ Phase 10 — Keep `hold-button` on the deregister row

- Why
  - `HoldButton` adds `hold-button` in its constructor.
  - Setting `css_classes` on that widget replaces the class list.
  - Holding then cannot turn the row red, and the white countdown bar is invisible on white.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)

#### Replace with

```vala
			this.remove_hold = new Argus.Controller.Widget.HoldButton() {
				icon_name = "",
				label = "Deregister and disconnect",
				subtitle = "hold down to disconnect from the server and deregister",
				hexpand = true,
				margin_top = 0,
				margin_bottom = 18,
				margin_start = window.is_narrow ? 0 : 16,
				margin_end = window.is_narrow ? 0 : 16
			};
			this.remove_hold.add_css_class("company-dashboard-remove");
```

- ✔️ Desktop `ninja -C build` succeeded after Phase 10.
- ✔️ Android Pixie APK installed on `emulator-5554`. `lastUpdateTime` 2027-01-02 09:35:08.
- ✔️ Mid-hold `/tmp/argus-dashboard-mockup/emu-company-dashboard-22-holding.png`: the deregister row is red, with the countdown bar along the bottom.
- ℹ️ After a live deregister, open Companies overview. That landing is a separate report.
- ℹ️ `remove_hold` still has `margin_bottom` 18. `footer` still has `margin_top` 24. Those two margins sit between Deregister and disconnect and Server IP addresses.

#### Phase 11 — Drop the gap above Server IP addresses

- Why
  - Footer `margin_top` 24 was the space under the place rows when the addresses sat above the deregister row.
  - The deregister row now sits above the addresses, and it already has `margin_bottom` 18.
  - Together those margins leave a large empty band.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)

#### Remove

```vala
				margin_bottom = 18,
```

#### Replace with

```vala
				margin_bottom = 0,
```

#### Remove

```vala
				margin_top = 24,
```

#### Replace with

```vala
				margin_top = 0,
```
