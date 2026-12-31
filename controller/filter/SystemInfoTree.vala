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

namespace Argus.Controller.Filters
{
	/**
	 * Machines tree filter: rebuilt id sets and Router visibility in {@link match}.
	 *
	 * {@link SystemInfo} decides whether one row passes search, OS type, and status.
	 * This filter keeps a host when that row matches or a guest under it matches.
	 * A matching host still shows its live guests when the operator expands it.
	 * {@link branch_expand_ids} lists hosts that should open because a guest matched.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var tree_filter = new Argus.Controller.Filters.SystemInfoTree(
	 *     store, filter, store.live);
	 * var roots = new Gtk.FilterListModel(store.roots, tree_filter);
	 * }}}
	 */
	public class SystemInfoTree : Gtk.Filter
	{
		/**
		 * Machines store. {@link Store.SystemInfo.items} and {@link Store.SystemInfo.by_id}
		 * feed the id sets.
		 */
		public Argus.Controller.Store.SystemInfo store { get; construct; }
		/**
		 * Flat Machines filter. Search, OS type, and status live here.
		 */
		public Argus.Controller.Filters.SystemInfo grid_filter { get; construct; }
		/**
		 * Hides a row whose ''deleted_dt'' is set.
		 */
		public Gtk.CustomFilter live { get; construct; }
		/**
		 * Host agent ids to expand after a refilter, from matching guests.
		 */
		public Gee.HashSet<int> branch_expand_ids {
			get; private set; default = new Gee.HashSet<int>();
		}
		private Gee.HashSet<int> matching_ids {
			get; set; default = new Gee.HashSet<int>();
		}
		private Gee.HashSet<int> visible_ids {
			get; set; default = new Gee.HashSet<int>();
		}

		/**
		 * @param store machines list
		 * @param grid_filter search, OS type, and status
		 * @param live hides deleted rows
		 */
		public SystemInfoTree(
			Argus.Controller.Store.SystemInfo store,
			Argus.Controller.Filters.SystemInfo grid_filter,
			Gtk.CustomFilter live
		) {
			Object(
				store: store,
				grid_filter: grid_filter,
				live: live
			);
		}

		construct
		{
			this.grid_filter.notify.connect((pspec) => {
				this.rebuild_ids();
			});
			this.live.changed.connect(() => {
				this.rebuild_ids();
			});
			this.store.items_changed.connect(() => {
				this.rebuild_ids();
			});
			this.rebuild_ids();
		}

		/**
		 * Rebuild matching, visible, and expand id sets from the current list.
		 */
		private void rebuild_ids()
		{
			this.matching_ids.clear();
			this.visible_ids.clear();
			this.branch_expand_ids.clear();
			if (this.grid_filter.get_strictness() == Gtk.FilterMatch.ALL) {
				this.changed(Gtk.FilterChange.DIFFERENT);
				return;
			}
			foreach (var row in this.store.items) {
				if (!this.live.match(row)) {
					continue;
				}
				if (!this.grid_filter.match(row)) {
					continue;
				}
				var id = (int) row.agent_id;
				this.matching_ids.add(id);
				this.visible_ids.add(id);
				var parent = (int) row.parent_id;
				while (parent != 0) {
					this.visible_ids.add(parent);
					if (!this.store.by_id.has_key(parent)) {
						break;
					}
					parent = (int) this.store.by_id.get(parent).parent_id;
				}
				if (row.parent_id != 0) {
					this.branch_expand_ids.add((int) row.parent_id);
				}
			}
			this.changed(Gtk.FilterChange.DIFFERENT);
		}

		/**
		 * Whether this tree row stays on the Machines grid.
		 *
		 * @param item a ''system_info'' row
		 * @return true when the row is live and visible under the current filter
		 */
		public override bool match(GLib.Object? item)
		{
			var row = (Argus.Shared.OSQuery.SystemInfo) item;
			if (!this.live.match(item)) {
				return false;
			}
			if (this.grid_filter.get_strictness() == Gtk.FilterMatch.ALL) {
				return true;
			}
			if (this.visible_ids.contains((int) row.agent_id)) {
				return true;
			}
			var parent = (int) row.parent_id;
			while (parent != 0) {
				if (this.matching_ids.contains(parent)) {
					return true;
				}
				if (!this.store.by_id.has_key(parent)) {
					break;
				}
				parent = (int) this.store.by_id.get(parent).parent_id;
			}
			return false;
		}
	}
}
