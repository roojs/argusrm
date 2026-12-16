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
	 * {@link Gtk.HeaderBar} is final, so this parents one.
	 * Title buttons stay off. The constructor packs the close
	 * button and wires the hold. {@link hold} makes a short
	 * press emit {@link short_click} and a finished hold emit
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
	public class HeaderBar : Gtk.Widget
	{
		private Gtk.HeaderBar bar;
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

		/**
		 * Title shown in the center of the bar.
		 */
		public Gtk.Widget title_widget {
			get {
				return this.bar.title_widget;
			}
			set {
				this.bar.title_widget = value;
			}
		}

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
			Object(
				hexpand: true,
				layout_manager: new Gtk.BinLayout()
			);
			this.bar = new Gtk.HeaderBar() {
				show_title_buttons = false,
				hexpand = true,
				vexpand = true
			};
			this.bar.set_parent(this);
			this.close = new Gtk.Button.from_icon_name("window-close-symbolic") {
				action_name = "window.close",
				can_focus = false,
				css_classes = { "close" }
			};
			this.bind_property("tip", this.close, "tooltip-text", GLib.BindingFlags.SYNC_CREATE);
			this.bar.pack_end(this.close);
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

		/**
		 * Drop the header bar before this widget is destroyed.
		 */
		public override void dispose()
		{
			if (this.bar == null) {
				base.dispose();
				return;
			}
			this.bar.unparent();
			this.bar = null;
			base.dispose();
		}
	}
}
