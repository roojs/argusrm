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
	 * Per-machine Debian package grid in {@link Detail}.
	 *
	 * {@link Argus.Controller.Tab.Base.column_menu} reads
	 * ''deb_packages_machine.csv''. {@link Argus.Controller.Store.DebPackages}
	 * loads ''DebPackages.list'' for the selected ''agent_id''.
	 * {@link Argus.Controller.Filters.DebPackages} is the bar above
	 * the grid: search on the left, Filters on the right, then
	 * Update. Upgrade is shown when a package on this machine has
	 * an update waiting.
	 * A double-click, or a long press, opens
	 * {@link Argus.Controller.Dialog.PackageMachines} for that name.
	 * An empty
	 * grid shows a spinner over it while that call is in flight.
	 * {@link refreshing} is true when rows are already shown
	 * and a later call is in flight.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var tab = new Argus.Controller.Tab.Asset.Machine.DebPackages(window);
	 * tab.load(1);
	 * }}}
	 */
	public class DebPackages : Argus.Controller.Tab.Base
	{
		private Argus.Controller.Store.DebPackages store;
		private Argus.Controller.Store.TaskTarget tasks;
		private Argus.Controller.Filters.DebPackages filter;
		private bool refresh = false;

		/**
		 * Build the per-machine Debian package grid.
		 *
		 * @param window the window this page belongs to
		 */
		public DebPackages(Argus.Controller.Window window)
		{
			base("deb_packages_machine", "name");
			this.window = window;
			this.core_columns = { "update-status", "name", "version" };
			this.store = new Argus.Controller.Store.DebPackages(window.app);
			this.tasks = new Argus.Controller.Store.TaskTarget(window.app);
			this.filter = new Argus.Controller.Filters.DebPackages();
			var rows = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.column_grid(rows);
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.tasks.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.tasks.submitted.connect((count) => {
				var label = count == 1 ?
					"Task created and running — view it in the Tasks tab" :
					count.to_string() + " tasks created and running — view them in the Tasks tab";
				this.toasts.add_toast(new Adw.Toast(label));
			});
			window.app.db_changed.connect((table, changed_id) => {
				if (table != "DebPackages" && table != "PackageUpdates") {
					return;
				}
				if (changed_id > 0 && this.agent_id > 0 && changed_id != this.agent_id) {
					return;
				}
				if (this.agent_id < 1) {
					this.refresh = true;
					return;
				}
				if (this.get_mapped()) {
					this.store.load(this.agent_id, true);
					return;
				}
				this.refresh = true;
			});
			var update = new Gtk.Button.with_label("Update");
			var upgrade = new Gtk.Button.with_label("Upgrade") {
				visible = false
			};
			this.store.items_changed.connect((position, removed, added) => {
				var any = false;
				foreach (var row in this.store.items) {
					if (row.update_since > 0) {
						any = true;
						break;
					}
				}
				upgrade.visible = any;
			});
			update.clicked.connect(() => {
				if (this.agent_id < 1) {
					return;
				}
				var ids = new Gee.ArrayList<int>();
				ids.add((int) this.agent_id);
				this.tasks.run_script("linux", "apt", "update", ids);
			});
			upgrade.clicked.connect(() => {
				if (this.agent_id < 1) {
					return;
				}
				var ids = new Gee.ArrayList<int>();
				ids.add((int) this.agent_id);
				this.tasks.run_script("linux", "apt", "upgrade", ids);
			});
			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			if (window.is_narrow) {
				bar.spacing = 6;
				var search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search"
				};
				var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
					css_classes = { "machines-filter" },
					hexpand = true,
					visible = false
				};
				search_bar.append(search);
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
				bar.append(search_toggle);
				bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
					hexpand = true
				});
				bar.append(this.filter.menu());
				bar.append(update);
				bar.append(upgrade);
				this.content.append(bar);
				this.content.append(search_bar);
			} else {
				bar.append(search);
				bar.append(this.filter.menu());
				bar.append(update);
				bar.append(upgrade);
				this.content.append(bar);
			}
			var machines = new Argus.Controller.Dialog.PackageMachines(window, "deb");
			var click = new Gtk.GestureClick() {
				button = Gdk.BUTTON_PRIMARY
			};
			click.pressed.connect((n_press, x, y) => {
				if (n_press < 2) {
					return;
				}
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					return;
				}
				machines.open(window, row_item.item);
			});
			var hold = new Gtk.GestureLongPress() {
				touch_only = true,
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			hold.pressed.connect((x, y) => {
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					return;
				}
				hold.set_state(Gtk.EventSequenceState.CLAIMED);
				machines.open(window, row_item.item);
			});
			this.grid.add_controller(click);
			this.grid.add_controller(hold);
			this.content.append(this.overlay);
		}

		public override void load(int agent_id, bool force = false)
		{
			if (!force && !this.dirty) {
				return;
			}
			this.dirty = false;
			this.agent_id = agent_id;
			var do_refresh = this.refresh;
			this.refresh = false;
			this.store.load(agent_id, do_refresh);
		}
	}
}
