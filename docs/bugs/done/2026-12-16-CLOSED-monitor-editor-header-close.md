# The monitor editor cancels from the standard close icon

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 The monitor editor's top right is the usual close circle.
- 🔷 That close is Cancel.
- 🔷 A long press on it discards when there are unsaved edits.
- 🔷 The Cancel button on the bottom goes away.
- 🔷 The circular grey cross is the standard close icon.
- 🔷 That icon is the one to manipulate.
- 🔷 The hold has to be its own widget. Copying it into the dialog reinvents it.
- 🔷 Use our own header bar for dialogs that need this close.
- 🔷 Extend the existing header bar if that is feasible.
- 🔷 Put it at widget/HeaderBar.
- 🔷 Implement an alternative header bar modelled on the current one.
- 🔷 That class should not be large.
- 🔷 Do not hunt for the close button among children.
- 🔷 The header bar creates its widgets the way a standard header bar does.
- 🔷 Construction wires that close. It is not attached afterwards.
- 🔷 Do not want the close controls class.
- 🔷 The connect-close helper belongs in the constructor.
- 🔷 The event handler can be its own method. The rest belongs in the header bar.
- 🔷 static construct is the wrong shape.

### Success scenario

- The monitor editor's top right is the standard circular grey close.
- A short press closes the dialog when there are no unsaved edits.
- A short press with unsaved edits shows the existing toast and leaves the dialog open.
- Holding that same icon turns the circle red, and a completed hold discards and closes.
- There is no Cancel button on the bottom row.
- Save stays on the bottom row.
- The machine Close that returns to Assets stays where it is.
- Swiping the dialog away, or pressing Escape, still refuses to discard unsaved edits.

### Current behavior

- What you said
  - The monitor editor's top right should be the usual close circle, and that close is Cancel.
  - A long press discards unsaved edits.
  - The bottom Cancel goes away.
  - The circular grey cross is the standard close icon, and that is the icon to manipulate.
  - The hold has to be its own widget, not a copy inside the dialog.
  - Use our own header bar for this, extending the existing one if that is feasible, at widget/HeaderBar.
  - Implement an alternative header bar modelled on the current one. That class should not be large.
  - Do not hunt for the close button among children.
  - The header bar creates its widgets the way a standard header bar does, and construction wires that close.
  - Do not want the close controls class.
  - The connect-close helper belongs in the constructor.
  - The event handler can be its own method. The rest belongs in the header bar.
  - static construct is the wrong shape.
- Observable outcome
  - Cancel is a label on the bottom row.
  - Unsaved edits replace that label with a hold Cancel.
  - The content header does not show the standard close.

### Codebase observed behavior

- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) builds the content header with both title-button sides off.
  - Inside an `Adw.Dialog`, that side is the standard close.
  - The sidebar header hides its title buttons as well.

```387:391:controller/dialog/EditMonitor.vala
			content_bar.add_top_bar(new Adw.HeaderBar() {
				title_widget = content_title,
				show_start_title_buttons = false,
				show_end_title_buttons = false
			});
```

- The bottom row is Cancel, or a hold Cancel when the form is dirty.
  - `show_cancel` and `show_discard` toggle those two.
  - Save stays on that row.
  - A machine opened from Assets uses a separate Close, on the machine head and on the bottom, to return to Assets.
- `can_close` is false while the form is dirty.
  - `close_attempt` toasts `All changes will be lost. Press and hold to cancel.`
  - The hold Cancel calls `force_close`.
- Adwaita paints the close glyph as a circle.
  - The control is `windowcontrols > button.close`.
  - The icon is `window-close-symbolic`.
  - The grey disc is the image behind that cross.

```css
windowcontrols > button > image {
	background-color: color-mix(in srgb, currentColor 10%, transparent);
	border-radius: 100%;
	padding: 2px;
}
```

- `Adw.HeaderBar` in libadwaita 1.7 is final.
  - It extends `Gtk.Widget`, not `Gtk.HeaderBar`.
  - Vala cannot extend it.
- Its init builds a window handle, a center box, start and end boxes, a title, and a back button.
  - It does not build the close button.
- On root it appends a `Gtk.WindowControls` to the end box.
  - That class is sealed.
  - It creates `button.close` when realized, from the decoration layout.
- `Gtk.HeaderBar` is not final.
  - Its css name is already `headerbar`.
  - Its init builds that handle and those boxes.
  - `show_title_buttons` and `pack_end` are how a caller adds the end side.
- The theme paints the circular grey cross only for `windowcontrols > button > image`.
  - A button packed with `pack_end` is not that node.
- [`controller/meson.build`](../../controller/meson.build) lists [`controller/widget/HoldButton.vala`](../../controller/widget/HoldButton.vala) and [`controller/widget/CategoryBar.vala`](../../controller/widget/CategoryBar.vala).
  - [`docs/meson.build`](../../docs/meson.build) lists the same two.
- [`controller/widget/HoldButton.vala`](../../controller/widget/HoldButton.vala) already holds for 2000 ms, then emits `confirmed`.
  - A short release emits `short_click`.
  - The holding state turns the control red, `#c01c28`.
- [`controller/resources/style.css`](../../controller/resources/style.css) styles `.hold-button.holding`, which is that same red.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- `Adw.HeaderBar` is final, so this extends `Gtk.HeaderBar`.
- [`controller/widget/HeaderBar.vala`](../../controller/widget/HeaderBar.vala) does not rename a box, and it has no separate controls class.
- Title buttons stay off. The constructor packs the close button at the end.
- The hold is wired in that constructor. `on_event` is the press handler.
- Nothing walks children.
- The circular grey cross is styled in `style.css`. The theme only paints that disc inside `windowcontrols`.
- The hold is a feature of this widget. The dialog does not grow a second copy of it.
- `hold` makes a short press emit `short_click` and a finished hold emit `confirmed`.
- While `hold` is false, the standard close still closes the dialog.
- The monitor editor uses this widget as its content header.
- `hold` follows `form_dirty`.
- `short_click` shows the existing toast. `confirmed` calls `force_close`.
- The bottom Cancel and the bottom hold Cancel go away.
- The sidebar header stays an `Adw.HeaderBar` with no close button.
- The machine Close buttons stay.
- Escape and a swipe still hit `close_attempt` and do not discard.

#### ✔️ 1. `controller/widget/HeaderBar.vala` — dialog header bar

**Why:** `Gtk.HeaderBar` is already a header bar. The constructor packs the close button and wires the hold. `on_event` is the press.

**Where:** New file.

**Depends on:** none.

#### Add

New file. Extends `Gtk.HeaderBar`, packs the close button, and wires the hold in the constructor.

```vala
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

namespace Argus.Controller.Widget
{
	/**
	 * Dialog header bar whose close can require a hold.
	 *
	 * Extends {@link Gtk.HeaderBar}. {@link Adw.HeaderBar} is
	 * final, so it cannot be extended. Title buttons stay off.
	 * The constructor packs the close button and wires the
	 * hold. {@link hold} makes a short press emit
	 * {@link short_click} and a finished hold emit
	 * {@link confirmed}. Otherwise that button closes the
	 * dialog as usual.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var header = new Argus.Controller.Widget.HeaderBar();
	 * header.title_widget = title;
	 * header.tip = "Cancel";
	 * header.hold = form_dirty;
	 * header.short_click.connect(() => {
	 *     toasts.add_toast(new Adw.Toast("Press and hold to cancel."));
	 * });
	 * header.confirmed.connect(() => {
	 *     dialog.force_close();
	 * });
	 * toolbar.add_top_bar(header);
	 * }}}
	 */
	public class HeaderBar : Gtk.HeaderBar
	{
		private Gtk.Button close;
		private Adw.TimedAnimation animation;

		/**
		 * When true, the close asks for a hold.
		 *
		 * A short press emits {@link short_click}. A finished
		 * hold emits {@link confirmed}. When false, the standard
		 * close button closes the dialog.
		 */
		public bool hold { get; set; default = false; }

		/**
		 * Tooltip on the close button.
		 */
		public string tip { get; set; default = "Close"; }

		private bool holding = false;
		private bool finished = false;
		private int64 started = 0;

		/**
		 * Emitted when the close is released before the hold ends.
		 */
		public signal void short_click();

		/**
		 * Emitted after the close is held for two seconds.
		 */
		public signal void confirmed();

		/**
		 * Pack the close button and wire the hold.
		 */
		public HeaderBar()
		{
			Object();
			this.show_title_buttons = false;
			this.close = new Gtk.Button.from_icon_name("window-close-symbolic") {
				action_name = "window.close",
				can_focus = false,
				css_classes = { "close" }
			};
			this.bind_property("tip", this.close, "tooltip-text", GLib.BindingFlags.SYNC_CREATE);
			this.pack_end(this.close);
			var countdown = new Adw.CallbackAnimationTarget((value) => {
				return;
			});
			this.animation = new Adw.TimedAnimation(this.close, 1, 0, 2000, countdown) {
				easing = Adw.Easing.LINEAR,
				follow_enable_animations_setting = false
			};
			this.animation.done.connect(() => {
				if (!this.holding) {
					return;
				}
				if (GLib.get_monotonic_time() - this.started < (int64) this.animation.duration * 900) {
					this.holding = false;
					this.close.remove_css_class("holding");
					this.animation.reset();
					return;
				}
				this.holding = false;
				this.finished = true;
				this.close.remove_css_class("holding");
				this.animation.reset();
				this.confirmed();
			});
			var events = new Gtk.EventControllerLegacy() {
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			events.event.connect(this.on_event);
			this.close.add_controller(events);
			this.close.unmap.connect(() => {
				if (!this.holding && !this.finished) {
					return;
				}
				this.holding = false;
				this.finished = false;
				this.close.remove_css_class("holding");
				this.animation.reset();
			});
		}

		/**
		 * Press, release, and cancel on the close button.
		 *
		 * A clean press returns false so the button runs
		 * window.close. A dirty press is taken here.
		 */
		private bool on_event(Gdk.Event event)
		{
			if (!this.hold && !this.holding) {
				return false;
			}
			var start = false;
			var stop = false;
			var cancelled = false;
			switch (event.get_event_type()) {
			case Gdk.EventType.BUTTON_PRESS:
				if (event.triggers_context_menu() ||
					((Gdk.ButtonEvent) event).get_button() != Gdk.BUTTON_PRIMARY) {
					return false;
				}
				start = true;
				break;

			case Gdk.EventType.TOUCH_BEGIN:
				start = true;
				break;

			case Gdk.EventType.BUTTON_RELEASE:
				if (((Gdk.ButtonEvent) event).get_button() != Gdk.BUTTON_PRIMARY) {
					return false;
				}
				stop = true;
				break;

			case Gdk.EventType.TOUCH_END:
				stop = true;
				break;

			case Gdk.EventType.TOUCH_CANCEL:
				stop = true;
				cancelled = true;
				break;

			default:
				break;
			}
			if (!start && !stop) {
				return false;
			}
			if (start) {
				if (this.holding) {
					return true;
				}
				this.finished = false;
				this.holding = true;
				this.started = GLib.get_monotonic_time();
				this.close.add_css_class("holding");
				this.animation.play();
				return true;
			}
			if (this.finished) {
				this.finished = false;
				return true;
			}
			if (!this.holding) {
				return true;
			}
			this.holding = false;
			this.close.remove_css_class("holding");
			this.animation.reset();
			if (!cancelled) {
				this.short_click();
			}
			return true;
		}
	}
}
```

#### ✔️ 2. `controller/meson.build` — compile the widget

**Why:** The controller binary has to include the new file.

**Where:** `sources`, after `widget/HoldButton.vala`.

**Depends on:** §1.

#### Add

After `widget/HoldButton.vala`. Adds the header bar to the controller build.

```meson
	'widget/HeaderBar.vala',
```

#### ✔️ 3. `docs/meson.build` — document the widget

**Why:** The valadoc list matches the controller sources.

**Where:** The controller file list, after `../controller/widget/HoldButton.vala`.

**Depends on:** §1.

#### Add

After `../controller/widget/HoldButton.vala`. Adds the header bar to the docs build.

```meson
  '../controller/widget/HeaderBar.vala',
```

#### ✔️ 4. `controller/dialog/EditMonitor.vala` — class overview

**Why:** The header close becomes Cancel. The overview still describes the machine Close as the way back to Assets.

**Where:** Class docblock, the sentence that ends with Assets.

**Depends on:** §1.

#### Remove

```vala
	 * this dialog. Close there returns to Assets. Resolutions is
	 * the shared script list, and a machine open adds that
	 * machine's own list under its name. One script can be automatic.
```

#### Replace with

```vala
	 * this dialog. Close there returns to Assets. The header
	 * close cancels the dialog. A long press discards unsaved
	 * edits. Resolutions is the shared script list, and a
	 * machine open adds that machine's own list under its
	 * name. One script can be automatic.
```

#### ✔️ 5. `controller/dialog/EditMonitor.vala` — keep the header bar

**Why:** `update_dirty` sets `hold` on the content header. The bottom Cancel widgets go away.

**Where:** Fields beside `error`.

**Depends on:** §1.

#### Remove

```vala
		private Gtk.Label error;
		private Gtk.Button cancel;
		private Argus.Controller.Widget.HoldButton hold;
		private Adw.ToastOverlay toasts;
```

#### Replace with

```vala
		private Gtk.Label error;
		private Adw.ToastOverlay toasts;
		private Argus.Controller.Widget.HeaderBar content_header;
```

#### ✔️ 6. `controller/dialog/EditMonitor.vala` — drop the bottom Cancel flags

**Why:** Nothing on the bottom row is Cancel once the header button takes that job.

**Where:** Properties `show_cancel` and `show_discard`.

**Depends on:** §5.

#### Remove

```vala
		/**
		 * Plain Cancel, shown when the dialog is clean and not on a
		 * machine picked from Assets.
		 */
		internal bool show_cancel { get; set; default = true; }

		/**
		 * Hold Cancel, shown when that same dialog has unsaved edits.
		 */
		internal bool show_discard { get; set; default = false; }

		/**
		 * Save and Close, shown for a machine picked from Assets.
		 */
```

#### Replace with

```vala
		/**
		 * Save and Close, shown for a machine picked from Assets.
		 */
```

#### ✔️ 7. `controller/dialog/EditMonitor.vala` — content header

**Why:** The dialog uses our header bar. The title still changes with the page. The sidebar header is untouched.

**Where:** Constructor, the content `Adw.HeaderBar` passed to `add_top_bar`.

**Depends on:** §5.

#### Remove

```vala
			content_bar.add_top_bar(new Adw.HeaderBar() {
				title_widget = content_title,
				show_start_title_buttons = false,
				show_end_title_buttons = false
			});
```

#### Replace with

```vala
			this.content_header = new Argus.Controller.Widget.HeaderBar();
			this.content_header.title_widget = content_title;
			this.content_header.tip = "Cancel";
			content_bar.add_top_bar(this.content_header);
```

#### ✔️ 8. `controller/dialog/EditMonitor.vala` — bottom row keeps Save

**Why:** Cancel leaves the bottom row. Save, Save and Close, and the machine Close stay.

**Where:** Constructor, the buttons built just before `var buttons`.

**Depends on:** §5 and §6.

#### Remove

```vala
			body.append(this.error);
			this.cancel = new Gtk.Button.with_label("Cancel");
			this.hold = new Argus.Controller.Widget.HoldButton() {
				label = "Cancel",
				icon_name = "process-stop-symbolic",
				visible = false
			};
			this.bottom_back = new Gtk.Button.with_label("Close") {
```

#### Replace with

```vala
			body.append(this.error);
			this.bottom_back = new Gtk.Button.with_label("Close") {
```

#### Remove

```vala
			buttons.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			buttons.append(this.cancel);
			buttons.append(this.hold);
			buttons.append(this.save_button);
```

#### Replace with

```vala
			buttons.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			buttons.append(this.save_button);
```

#### ✔️ 9. `controller/dialog/EditMonitor.vala` — bindings and Cancel signals

**Why:** The header bar emits the hold. `close_attempt` stays for Escape and for a swipe. Those connects sit after `toasts` exists.

**Where:** Constructor, the `show-cancel` binding through `hold.confirmed`.

**Depends on:** §7 and §8.

#### Remove

```vala
			this.bind_property("show-machine-hold", this.bottom_back_hold, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("show-cancel", this.cancel, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("show-discard", this.hold, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("show-save-close", this.save_close, "visible", GLib.BindingFlags.SYNC_CREATE);
```

#### Replace with

```vala
			this.bind_property("show-machine-hold", this.bottom_back_hold, "visible", GLib.BindingFlags.SYNC_CREATE);
			this.bind_property("show-save-close", this.save_close, "visible", GLib.BindingFlags.SYNC_CREATE);
```

#### Remove

```vala
			this.cancel.clicked.connect(() => {
				this.close();
			});
			this.hold.short_click.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("All changes will be lost. Press and hold to cancel."));
			});
			this.hold.confirmed.connect(() => {
				this.force_close();
			});
			this.close_attempt.connect(() => {
```

#### Replace with

```vala
			this.content_header.short_click.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast("All changes will be lost. Press and hold to cancel."));
			});
			this.content_header.confirmed.connect(() => {
				if (!this.toasts.sensitive) {
					return;
				}
				this.force_close();
			});
			this.close_attempt.connect(() => {
```

#### ✔️ 10. `controller/dialog/EditMonitor.vala` — `update_dirty`

**Why:** The header bar reads `hold`. The removed flags have nothing left to show.

**Where:** `update_dirty`, the Cancel flag assignments.

**Depends on:** §5 and §6.

#### Remove

```vala
			this.show_machine_close = this.machine_picked && !machine_pending;
			this.show_machine_hold = this.machine_picked && machine_pending;
			this.show_cancel = !this.machine_picked && !this.form_dirty;
			this.show_discard = !this.machine_picked && this.form_dirty;
			this.show_save_close = this.machine_picked;
			this.can_close = !this.form_dirty;
```

#### Replace with

```vala
			this.show_machine_close = this.machine_picked && !machine_pending;
			this.show_machine_hold = this.machine_picked && machine_pending;
			this.show_save_close = this.machine_picked;
			this.can_close = !this.form_dirty;
			this.content_header.hold = this.form_dirty;
```

#### ✔️ 11. `controller/resources/style.css` — the circle turns red while held

**Why:** The theme paints the grey disc only on `windowcontrols > button > image`. This button is packed into the header, so these rules paint that same disc, and turn it red while held.

**Where:** End of the stylesheet.

**Depends on:** §1.

#### Add

At the end of the file. Paints the packed close like the theme disc, and turns that disc red during the hold.

```css
headerbar button.close {
	min-width: 24px;
	padding: 5px;
	box-shadow: none;
	background: none;
}

headerbar button.close > image {
	background-color: color-mix(in srgb, currentColor 10%, transparent);
	border-radius: 100%;
	padding: 2px;
}

headerbar button.close:hover > image {
	background-color: color-mix(in srgb, currentColor 15%, transparent);
}

headerbar button.close:active > image {
	background-color: color-mix(in srgb, currentColor 30%, transparent);
}

headerbar button.close.holding {
	color: #ffffff;
}

headerbar button.close.holding > image {
	background-color: #c01c28;
	transition: background-color 2s linear;
}
```

### LLM

- ℹ️ Split out of `docs/bugs/2026-12-16-ISSUE-android-review-easy-wins.md` phase 8.
- ℹ️ The first proposal copied the hold into `EditMonitor.arm_close`. Withdrawn.
- ℹ️ The second proposal wrapped `Adw.HeaderBar`. Withdrawn.
- ℹ️ The third proposal used `Gtk.WindowControls` and searched its children for the close button. Withdrawn.
- ℹ️ The fourth proposal added `CloseControls`, `static construct`, and `connect_close`. Withdrawn. `static construct` is the wrong shape, and the controls class only existed to rename a box.
- ℹ️ `HeaderBar` extends `Gtk.HeaderBar`. `Adw.HeaderBar` is final and is not a `Gtk.HeaderBar`. Title buttons stay off. The constructor packs the close button. `on_event` is the press.
- ℹ️ `Adw.HeaderBar` does not build the close button. On root it adds a sealed `Gtk.WindowControls`, and that widget creates the button. This class does not copy that tree.
- ℹ️ The grey disc in the theme is `windowcontrols > button > image`. The packed button is not that node, so `style.css` paints the same disc.
- ℹ️ The sidebar header stays a plain `Adw.HeaderBar` with title buttons off, so a wide dialog does not grow a second close.
- ℹ️ A clean press returns false from the capture controller, so the button's own click still closes.
- ℹ️ A dirty press consumes the event and emits `short_click`. Escape and swipe still use `close_attempt` and do not discard.
- ℹ️ The machine Close and its hold stay. Those return to Assets. They are not Cancel.
- ✔️ Applied. The user approved the Proposed fix.
- ✅ 2026-12-16: The user closed this report.
- 🚫 Do not copy `HeaderBar.vala` into the programs-grid offtest lib. That tree copies HoldButton because the grid test uses it.
