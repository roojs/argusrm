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

namespace Argus.Controller.Tab.Asset.Machine
{
	/**
	 * Per-machine General detail tab in {@link Detail}.
	 *
	 * Renders {@link Argus.Controller.Store.MachineGeneral}
	 * ({@link GLib.ListModel} of {@link Argus.Controller.Store.KeyValue})
	 * as collapsible {@link Gtk.Expander} sections with flat aligned
	 * key-value rows.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var tab = new Argus.Controller.Tab.Asset.Machine.General(window);
	 * tab.load(1, true);
	 * }}}
	 */
	public class General : Argus.Controller.Tab.Base
	{
		/**
		 * Store backing this view.
		 */
		public Argus.Controller.Store.MachineGeneral store { get; private set; }

		/**
		 * Build the per-machine General vertical key-value view.
		 *
		 * @param window the window this page belongs to
		 */
		public General(Argus.Controller.Window window)
		{
			base("", "");
			this.window = window;
			this.store = new Argus.Controller.Store.MachineGeneral(window.app);
			this.store.items_changed.connect(() => {
				this.fill_detail(this.store);
			});
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			var spinner = new Adw.Spinner() {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				width_request = 48,
				height_request = 48,
				visible = false,
				css_classes = { "package-wait" }
			};
			var overlay = new Gtk.Overlay() {
				child = this.detail_scroll,
				hexpand = true,
				vexpand = true
			};
			overlay.add_overlay(spinner);
			this.store.notify["busy"].connect(() => {
				spinner.visible = this.store.busy && this.store.get_n_items() == 0;
				this.refreshing = this.store.busy && this.store.get_n_items() > 0;
			});
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true,
				visible = false
			};
			var screen = new Argus.Controller.Widget.HoldButton() {
				icon_name = "video-display-symbolic",
				label = "Take control",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER,
				hexpand = false,
				vexpand = false
			};
			bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			screen.confirmed.connect(() => {
				var agent_id = this.store.loaded_agent;
				var name = this.store.hostname;
				if (agent_id < 1) {
					this.store.failed(
						"Desktop",
						Argus.Rdp.State.FAIL_NO_MACHINE.to_string());
					return;
				}
				this.window.rdp.armed.add(agent_id);
				this.window.rdp.toast(agent_id, Argus.Rdp.State.REQUEST_TAKE_CONTROL, 0);
				this.window.rdp.toast(agent_id, Argus.Rdp.State.SUCCESS_TAKE_CONTROL, 0);
				this.window.rdp.toast(agent_id, Argus.Rdp.State.REQUEST_START_DESKTOP, 0);
				this.store.start_desktop.begin((obj, res) => {
					if (!this.store.start_desktop.end(res)) {
						this.window.rdp.forget(agent_id);
						return;
					}
					this.window.rdp.open(agent_id, name);
					this.window.tabs.show_rdp();
				});
			});
			bar.append(screen);
			this.store.notify["desktop"].connect(() => {
				bar.visible = this.store.desktop;
			});
			this.content.append(bar);
			this.content.append(overlay);
		}

		public override void load(int agent_id, bool force = false)
		{
			if (!force && !this.dirty) {
				return;
			}
			this.dirty = false;
			this.agent_id = agent_id;
			this.store.load_agent.begin(agent_id);
		}
	}
}