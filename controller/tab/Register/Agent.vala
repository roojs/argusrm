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

namespace Argus.Controller.Tab.Register
{
	/**
	 * Agent / Controller registration page.
	 *
	 * {@link Current} lists registered agents and controllers.
	 * Its bar is Agent and Controller, right aligned.
	 * Start bulk registration is the other half of the
	 * switcher until the desk is open. {@link Pending} is the
	 * queue. The X on Bulk Registration closes the desk.
	 * The page stays hidden until the queue has a row or
	 * bulk registration is open, and it is selected when
	 * bulk registration starts or a new row arrives.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Register.Agent(window);
	 * pages.add_named(page, "registration");
	 * }}}
	 */
	public class Agent : Gtk.Box
	{
		/**
		 * Controller window this page belongs to.
		 */
		public Argus.Controller.Window window;
		/**
		 * Registered machines.
		 */
		public Current current { get; private set; }
		/**
		 * Waiting for accept or reject.
		 */
		public Pending pending { get; private set; }
		/**
		 * Current and Bulk Registration pages.
		 */
		public Adw.ViewStack pages;
		private Adw.ViewStackPage pending_stack_page;
		private Gtk.ToggleButton current_tab;
		private Gtk.ToggleButton bulk_tab;
		/**
		 * Bulk Registration title and close as one control.
		 */
		private Gtk.Box bulk_segment;
		private Argus.Controller.Widget.HoldButton bulk_close;
		private bool painting_tab = false;
		private uint queue_size = 0;
		/**
		 * True while provisional agent registration is open.
		 *
		 * Start bulk registration hides. The X on
		 * Bulk Registration closes the desk.
		 */
		public bool bulk_on { get; set; default = false; }

		/**
		 * The pending queue went from empty to non-empty.
		 */
		public signal void pending_opened();

		/**
		 * Build Current and Pending under one switcher.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Agent(Argus.Controller.Window window)
		{
			Object(orientation: Gtk.Orientation.VERTICAL, spacing: 0);
			this.window = window;
			this.hexpand = true;
			this.vexpand = true;
			this.pages = new Adw.ViewStack() {
				hexpand = true,
				vexpand = true
			};
			this.current = new Current(window);
			this.pending = new Pending(window);
			this.pages.add_titled_with_icon(
				this.current,
				"current",
				"Current",
				"computer-symbolic"
			);
			this.pages.add_titled_with_icon(
				this.pending,
				"pending",
				"Bulk Registration",
				"hourglass-symbolic"
			);
			this.pending_stack_page = this.pages.get_page(this.pending);
			this.pending_stack_page.visible = false;
			this.current_tab = new Gtk.ToggleButton.with_label("Current") {
				active = true,
				hexpand = true,
				halign = Gtk.Align.FILL
			};
			this.current_tab.add_css_class("registration-tab");
			this.bulk_tab = new Gtk.ToggleButton.with_label("Bulk Registration") {
				hexpand = true,
				halign = Gtk.Align.FILL
			};
			this.bulk_tab.add_css_class("bulk-tab");
			this.bulk_close = new Argus.Controller.Widget.HoldButton() {
				icon_name = "window-close-symbolic"
			};
			this.bulk_close.add_css_class("bulk-close-part");
			this.bulk_segment = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				visible = false,
				hexpand = true,
				halign = Gtk.Align.FILL
			};
			this.bulk_segment.add_css_class("bulk-segment");
			this.bulk_segment.add_css_class("tile-warm");
			this.bulk_segment.append(this.bulk_tab);
			this.bulk_segment.append(this.bulk_close);
			this.current.bulk_registration.hexpand = true;
			this.current.bulk_registration.halign = Gtk.Align.FILL;
			this.current.bulk_registration.add_css_class("bulk-start");
			var bulk_slot = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true,
				homogeneous = true
			};
			bulk_slot.append(this.current.bulk_registration);
			bulk_slot.append(this.bulk_segment);
			var current_slot = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true,
				homogeneous = true
			};
			current_slot.append(this.current_tab);
			var switcher = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true,
				margin_start = 12,
				margin_end = 12,
				margin_top = 6,
				margin_bottom = 4,
				css_classes = { "registration-switcher" }
			};
			switcher.append(current_slot);
			switcher.append(bulk_slot);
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
				if (this.painting_tab) {
					return;
				}
				if (!this.bulk_tab.active) {
					if (this.bulk_on &&
						this.pages.visible_child_name == "pending") {
						this.painting_tab = true;
						this.bulk_tab.active = true;
						this.painting_tab = false;
					}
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
				this.pending.stop.begin(false);
			});
			this.bulk_close.confirmed.connect(() => {
				this.pending.stop.begin(true);
			});
			this.sync_pending(false);
			this.pending.queue.store.items_changed.connect(() => {
				this.sync_pending(true);
			});
			this.append(switcher);
			this.append(this.pages);
			this.notify["bulk-on"].connect(() => {
				this.current.agent_registration.sensitive = !this.bulk_on;
				this.current.controller_registration.sensitive = !this.bulk_on;
				this.pending.auto_accept.visible = this.bulk_on;
				var waiting = this.pending.queue.store.get_n_items();
				this.current.bulk_registration.visible = !this.bulk_on && waiting < 1;
				this.paint_bulk_segment(waiting);
				if (this.bulk_on) {
					this.pending_stack_page.visible = true;
					this.bulk_segment.visible = true;
					if (waiting < 1) {
						this.pending.queue.show_waiting(false);
					}
					return;
				}
				this.pending.show_auto(false);
				this.pending_stack_page.visible = waiting > 0;
				this.bulk_segment.visible = waiting > 0;
				if (waiting < 1 && this.pages.visible_child_name == "pending") {
					this.pages.visible_child_name = "current";
				}
			});
		}

		/**
		 * Orange while the queue is empty. Red when a row is waiting.
		 *
		 * @param waiting rows on the bulk desk
		 */
		private void paint_bulk_segment(uint waiting)
		{
			this.bulk_segment.remove_css_class("tile-hot");
			this.bulk_segment.add_css_class("tile-warm");
			if (waiting > 0) {
				this.bulk_segment.remove_css_class("tile-warm");
				this.bulk_segment.add_css_class("tile-hot");
			}
		}

		/**
		 * Show the Pending subtab.
		 *
		 * An empty queue stays on Current unless bulk
		 * registration is still open.
		 */
		public void focus_pending()
		{
			if (this.pending.queue.store.get_n_items() < 1 && !this.bulk_on) {
				return;
			}
			this.pages.visible_child_name = "pending";
		}

		/**
		 * Show the Current subtab.
		 */
		public void focus_current()
		{
			this.pages.visible_child_name = "current";
		}

		/**
		 * Hide or show the Pending subtab and select it when new rows arrive.
		 *
		 * @param select_pending true after a queue change, not on first build
		 */
		private void sync_pending(bool select_pending)
		{
			var count = this.pending.queue.store.get_n_items();
			if (count == this.queue_size) {
				return;
			}
			var was = this.queue_size;
			this.queue_size = count;
			var on_pending = this.pages.visible_child_name == "pending";
			this.pending_stack_page.visible = count > 0 || this.bulk_on;
			this.bulk_segment.visible = count > 0 || this.bulk_on;
			this.current.bulk_registration.visible = count < 1 && !this.bulk_on;
			this.paint_bulk_segment(count);
			if (count < 1 && on_pending && !this.bulk_on) {
				this.pages.visible_child_name = "current";
			}
			if (count < 1) {
				return;
			}
			if (was < 1) {
				this.pending_opened();
			}
			if (select_pending || was < 1) {
				this.pages.visible_child_name = "pending";
			}
		}
	}
}