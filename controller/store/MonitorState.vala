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
	 * Issue rows for one dashboard list.
	 *
	 * A {@link GLib.ListModel} of
	 * {@link Argus.Shared.SQT.MonitorState}. The window keeps
	 * one list for critical rows and one for warning rows.
	 * {@link apply} adds, removes, and replaces rows. The list
	 * is not cleared.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var critical = new Argus.Controller.Store.MonitorState();
	 * critical.apply(detail.critical);
	 * }}}
	 */
	public class MonitorState : GLib.Object, GLib.ListModel
	{
		private Gee.ArrayList<Argus.Shared.SQT.MonitorState> rows {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.SQT.MonitorState);
		}

		/**
		 * Number of issue rows.
		 */
		public uint get_n_items()
		{
			return (uint) this.rows.size;
		}

		/**
		 * Issue at ''position''.
		 *
		 * @param position zero-based index
		 * @return the row, or null when ''position'' is past the end
		 */
		public GLib.Object? get_item(uint position)
		{
			if (position >= (uint) this.rows.size) {
				return null;
			}
			return this.rows.get((int) position);
		}

		/**
		 * Walk this list against the latest issue rows.
		 *
		 * A gone {@link Argus.Shared.SQT.MonitorState.check_id} is
		 * removed. A new check is added. A changed line replaces
		 * that row. The list is not cleared.
		 *
		 * @param incoming latest rows for this list
		 */
		public void apply(Gee.ArrayList<Argus.Shared.SQT.MonitorState> incoming)
		{
			if (this.rows.size == 0) {
				foreach (var row in incoming) {
					this.rows.add(row);
				}
				if (this.rows.size > 0) {
					this.items_changed(0, 0, (uint) this.rows.size);
				}
				return;
			}
			var by_id = new Gee.HashMap<int, Argus.Shared.SQT.MonitorState>();
			foreach (var row in this.rows) {
				by_id.set((int) row.check_id, row);
			}
			var seen = new Gee.HashSet<int>();
			foreach (var row in incoming) {
				int id = (int) row.check_id;
				seen.add(id);
				if (!by_id.has_key(id)) {
					this.rows.add(row);
					this.items_changed((uint) (this.rows.size - 1), 0, 1);
					continue;
				}
				var current = by_id.get(id);
				var text_changed = current.view_machine != row.view_machine ||
					current.view_check_label != row.view_check_label ||
					current.view_status_output != row.view_status_output ||
					current.issue_since_ts != row.issue_since_ts;
				if (text_changed) {
					var index = this.rows.index_of(current);
					this.rows.set(index, row);
					this.items_changed((uint) index, 1, 1);
					continue;
				}
				current.copy_from(row, {});
			}
			for (var i = this.rows.size - 1; i >= 0; i--) {
				if (seen.contains((int) this.rows.get(i).check_id)) {
					continue;
				}
				this.rows.remove_at(i);
				this.items_changed((uint) i, 1, 0);
			}
		}
	}
}
