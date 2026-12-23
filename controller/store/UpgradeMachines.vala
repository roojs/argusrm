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

namespace Argus.Controller.Store
{
	/**
	 * Machine list for {@link Argus.Controller.Tab.UpgradeMachines}.
	 *
	 * A {@link GLib.ListModel} of
	 * {@link Argus.Shared.OSQuery.SystemInfo}. {@link items} is the
	 * backing list. {@link picked} is the ticked rows, keyed by
	 * {@link Argus.Shared.OSQuery.SystemInfo.agent_id}. A tick on the
	 * grid puts the row in that map. Clearing the tick takes it out.
	 * {@link fill} takes the Machines rows and clears the map.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.UpgradeMachines();
	 * store.fill(machines);
	 * }}}
	 */
	public class UpgradeMachines : GLib.Object, GLib.ListModel
	{
		private Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo> items_store {
			get; set; default = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
		}

		/**
		 * Rows from the last {@link fill}. This list is the model.
		 */
		public Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo> items {
			get {
				return this.items_store;
			}
		}

		/**
		 * Ticked rows, keyed by ''agent_id''.
		 *
		 * A tick puts the row in this map. Clearing the tick takes it out.
		 * {@link fill} empties the map.
		 */
		public Gee.HashMap<int, Argus.Shared.OSQuery.SystemInfo> picked {
			get; private set; default = new Gee.HashMap<int, Argus.Shared.OSQuery.SystemInfo>();
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.OSQuery.SystemInfo);
		}

		/**
		 * Number of machines in this list.
		 */
		public uint get_n_items()
		{
			return (uint) this.items_store.size;
		}

		/**
		 * Machine at ''position''.
		 *
		 * @param position zero-based index
		 * @return the row, or null when ''position'' is past the end
		 */
		public GLib.Object? get_item(uint position)
		{
			if (position >= (uint) this.items_store.size) {
				return null;
			}
			return this.items_store.get((int) position);
		}

		/**
		 * Replace every row from the Machines list.
		 *
		 * Each row starts unticked.
		 *
		 * @param machines rows already loaded on the Machines list
		 */
		public void fill(Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo> machines)
		{
			var removed = (uint) this.items_store.size;
			this.picked.clear();
			this.items_store.clear();
			foreach (var machine in machines) {
				machine.picked = false;
				this.items_store.add(machine);
			}
			this.notify_property("picked");
			this.items_changed(0, removed, (uint) this.items_store.size);
		}
	}
}
