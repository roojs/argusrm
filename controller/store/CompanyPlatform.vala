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
	 * Platform rows for the open company.
	 *
	 * A {@link GLib.ListModel} of
	 * {@link Argus.Shared.SQV.CompanyPlatform}. {@link apply}
	 * adds, removes, and replaces rows. The list is not cleared.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var platforms = new Argus.Controller.Store.CompanyPlatform();
	 * platforms.apply(detail.platforms);
	 * }}}
	 */
	public class CompanyPlatform : GLib.Object, GLib.ListModel
	{
		private Gee.ArrayList<Argus.Shared.SQV.CompanyPlatform> rows {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQV.CompanyPlatform>();
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.SQV.CompanyPlatform);
		}

		/**
		 * Number of platform rows.
		 */
		public uint get_n_items()
		{
			return (uint) this.rows.size;
		}

		/**
		 * Platform at ''position''.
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
		 * Walk this list against the latest platform rows.
		 *
		 * A gone name is removed. A new name is added. A changed
		 * count replaces that row. The list is not cleared.
		 *
		 * @param incoming latest platform rows
		 */
		public void apply(Gee.ArrayList<Argus.Shared.SQV.CompanyPlatform> incoming)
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
			var by_name = new Gee.HashMap<string, Argus.Shared.SQV.CompanyPlatform>();
			foreach (var row in this.rows) {
				by_name.set(row.name, row);
			}
			var seen = new Gee.HashSet<string>();
			foreach (var row in incoming) {
				seen.add(row.name);
				if (!by_name.has_key(row.name)) {
					this.rows.add(row);
					this.items_changed((uint) (this.rows.size - 1), 0, 1);
					continue;
				}
				var current = by_name.get(row.name);
				if (current.count == row.count) {
					continue;
				}
				var index = this.rows.index_of(current);
				this.rows.set(index, row);
				this.items_changed((uint) index, 1, 1);
			}
			for (var i = this.rows.size - 1; i >= 0; i--) {
				if (seen.contains(this.rows.get(i).name)) {
					continue;
				}
				this.rows.remove_at(i);
				this.items_changed((uint) i, 1, 0);
			}
		}

		/**
		 * Asset count and platform counts as one line.
		 *
		 * The asset count is the sum of the platform row counts.
		 * An empty platform list returns ''0 Assets''.
		 *
		 * @return for example ''32 Assets (20 Debian, 12 Windows)''
		 */
		public string summary()
		{
			var assets = 0;
			string[] parts = {};
			foreach (var row in this.rows) {
				assets += row.count;
				parts += row.count.to_string() + " " + row.name;
			}
			var text = assets.to_string() + " Assets";
			if (parts.length < 1) {
				return text;
			}
			return text + " (" + string.joinv(", ", parts) + ")";
		}
	}
}
