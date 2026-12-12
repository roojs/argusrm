/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Store.Monitoring
{
	/**
	 * Key-value rows for one active issue.
	 *
	 * A {@link GLib.ListModel} of {@link Argus.Controller.Store.KeyValue}.
	 * {@link show} replaces {@link items} from ''monitor_issue.csv''.
	 * That file is separate from the issues grid. It lists the
	 * fields for one issue, with no indent column.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.Monitoring.IssueGeneral();
	 * store.show(issue);
	 * }}}
	 */
	public class IssueGeneral : GLib.Object, GLib.ListModel, Base
	{
		private Gee.ArrayList<KeyValue> items_store {
			get; set; default = new Gee.ArrayList<KeyValue>();
		}
		private Gee.ArrayList<ColumnSchema> cols {
			get; set; default = new Gee.ArrayList<ColumnSchema>();
		}

		/**
		 * Rows from the last {@link show}. This list is the model.
		 */
		public Gee.ArrayList<KeyValue> items {
			get {
				return this.items_store;
			}
			private set {
				if (this.items_store == value) {
					return;
				}
				var removed = (uint) this.items_store.size;
				this.items_store = value;
				this.items_changed(0, removed, (uint) value.size);
			}
		}

		/**
		 * Read ''monitor_issue.csv'' for later {@link show} calls.
		 */
		public IssueGeneral()
		{
			Object();
			this.cols = this.read_columns("monitor_issue");
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(KeyValue);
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
		 * Replace {@link items} with the visible fields of ''row''.
		 *
		 * @param row selected active issue
		 */
		public void show(Argus.Shared.SQT.MonitorState row)
		{
			var built = new Gee.ArrayList<KeyValue>();
			foreach (var col in this.cols) {
				if (!col.visible) {
					continue;
				}
				built.add(col.display_value(row));
			}
			this.items = built;
		}

		/**
		 * Drop every row. Used when the grid selection is not one issue.
		 */
		public void clear()
		{
			if (this.items.size == 0) {
				return;
			}
			this.items = new Gee.ArrayList<KeyValue>();
		}
	}
}
