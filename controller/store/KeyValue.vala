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
	 * Generic {@link GLib.ListModel} of {@link KeyValueData} rows backed by
	 * a column CSV.
	 *
	 * Loads ''<table>.csv'' once via {@link Base.read_columns}.
	 * {@link load} replaces {@link items} and emits ''items_changed''.
	 * {@link load_object} formats each visible column of a single
	 * {@link GLib.Object} row and passes the result to {@link load};
	 * {@link clear} empties the list. Subclasses such as
	 * {@link MachineGeneral} populate rows from RPC calls and pass them
	 * to {@link load}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.KeyValue("script");
	 * store.load_object(row);
	 * }}}
	 */
	public class KeyValue : GLib.Object, GLib.ListModel, Base
	{
		protected Gee.ArrayList<ColumnSchema> cols {
			get; set; default = new Gee.ArrayList<ColumnSchema>();
		}

		/**
		 * Current rows.
		 */
		public Gee.ArrayList<KeyValueData> items {
			get; private set; default = new Gee.ArrayList<KeyValueData>();
		}

		/**
		 * Read ''<table>.csv'' for later {@link load_object} or subclass loads.
		 *
		 * @param table file name under columns without ''.csv''
		 * @param has_indent true when column 0 is indent
		 */
		public KeyValue(string table, bool has_indent = false)
		{
			Object();
			this.cols = this.read_columns(table, has_indent);
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(KeyValueData);
		}

		/**
		 * Number of entries in this list.
		 */
		public uint get_n_items()
		{
			return (uint) this.items.size;
		}

		/**
		 * Entry at ''position''.
		 *
		 * @param position zero-based index
		 * @return the entry, or null when ''position'' is past the end
		 */
		public GLib.Object? get_item(uint position)
		{
			if (position >= (uint) this.items.size) {
				return null;
			}
			return this.items.get((int) position);
		}

		/**
		 * Replace {@link items} with ''rows'' and emit ''items_changed''.
		 *
		 * @param rows replacement key-value rows
		 */
		public void load(Gee.ArrayList<KeyValueData> rows)
		{
			var removed = (uint) this.items.size;
			this.items = rows;
			this.items_changed(0, removed, (uint) rows.size);
		}

		/**
		 * Replace {@link items} with the visible fields of ''row''.
		 *
		 * @param row selected row object
		 */
		public void load_object(GLib.Object row)
		{
			var built = new Gee.ArrayList<KeyValueData>();
			foreach (var col in this.cols) {
				if (!col.visible) {
					continue;
				}
				built.add(col.display_value(row));
			}
			this.load(built);
		}

		/**
		 * Drop every row.
		 */
		public void clear()
		{
			if (this.items.size == 0) {
				return;
			}
			this.load(new Gee.ArrayList<KeyValueData>());
		}
	}
}
