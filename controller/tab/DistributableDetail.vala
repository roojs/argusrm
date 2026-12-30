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

namespace Argus.Controller.Tab
{
	/**
	 * Narrow detail pane for the selected distributable.
	 *
	 * Renders {@link store} (''distributable.csv'') using the
	 * ''.vertical-list'' layout with Install and Archive buttons above it.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var detail = new Argus.Controller.Tab.DistributableDetail(toasts);
	 * detail.store.load_object(row);
	 * }}}
	 */
	public class DistributableDetail : Argus.Controller.Tab.Base
	{
		/**
		 * Store backing this view.
		 */
		public Argus.Controller.Store.KeyValue store { get; private set; }
		/**
		 * Install action button, disabled when the selected row has no file.
		 */
		public Gtk.Button install_button { get; private set; }
		private Argus.Controller.Widget.HoldButton archive_button;

		/**
		 * Emitted when Install is clicked.
		 */
		public signal void install();

		/**
		 * Emitted after Archive is held.
		 */
		public signal void archive();

		/**
		 * Build the action bar and scrolled key-value list.
		 *
		 * @param toasts where short-click hold reminders appear
		 */
		public DistributableDetail(Adw.ToastOverlay toasts)
		{
			base("");
			this.store = new Argus.Controller.Store.KeyValue("distributable");
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			this.install_button = new Gtk.Button() {
				child = new Adw.ButtonContent() {
					icon_name = "system-software-install-symbolic",
					label = "Install"
				},
				tooltip_text = "Install",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			this.install_button.clicked.connect(() => {
				this.install();
			});
			this.archive_button = new Argus.Controller.Widget.HoldButton() {
				icon_name = "user-trash-symbolic",
				label = "Archive",
				tooltip_text = "Archive",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			this.archive_button.short_click.connect(() => {
				toasts.add_toast(new Adw.Toast("Click and hold to archive"));
			});
			this.archive_button.confirmed.connect(() => {
				this.archive();
			});
			this.store.items_changed.connect(() => {
				this.fill_detail(this.store);
				this.archive_button.reset();
			});
			bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			bar.append(this.install_button);
			bar.append(this.archive_button);
			this.content.append(bar);
			this.content.append(this.detail_scroll);
		}
	}
}
