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
	 * Saved management servers on the controller client database.
	 *
	 * A {@link GLib.ListModel} of {@link Argus.Controller.SQT.Server}.
	 * {@link load} reads the client database, adds Demo Mode, and
	 * {@link apply} adds, removes, and replaces rows. The list is
	 * not cleared. {@link list} is the saved-company read for
	 * Settings and Bootstrap. The last fill for each name stays
	 * here so the overview list can bind a card again.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.Server(app);
	 * store.load();
	 * }}}
	 */
	public class Server : GLib.Object, GLib.ListModel
	{
		public Application app;
		private Gee.ArrayList<Argus.Controller.SQT.Server> rows {
			get; set; default = new Gee.ArrayList<Argus.Controller.SQT.Server>();
		}
		private Gee.HashMap<string, Argus.Shared.SQV.CompanyDetail> details {
			get; set; default = new Gee.HashMap<string, Argus.Shared.SQV.CompanyDetail>();
		}
		private Gee.HashSet<string> answered {
			get; set; default = new Gee.HashSet<string>();
		}
		private Gee.HashMap<string, int> stamps {
			get; set; default = new Gee.HashMap<string, int>();
		}
		/**
		 * Sum of critical counts from companies that have answered.
		 */
		public int critical { get; private set; default = 0; }
		/**
		 * Sum of warning counts from companies that have answered.
		 */
		public int warnings { get; private set; default = 0; }
		/**
		 * Sum of updates from companies that have answered.
		 */
		public int updates { get; private set; default = 0; }
		/**
		 * True after at least one company has answered.
		 */
		public bool any_filled { get; private set; default = false; }

		/**
		 * @param app controller process
		 */
		public Server(Application app)
		{
			this.app = app;
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(Argus.Controller.SQT.Server);
		}

		/**
		 * Number of saved company rows.
		 */
		public uint get_n_items()
		{
			return (uint) this.rows.size;
		}

		/**
		 * Saved company at ''position''.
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
		 * All non-deleted management-server rows, certificates loaded.
		 */
		public Gee.ArrayList<Argus.Controller.SQT.Server> list() throws GLib.Error
		{
			var incoming = new Gee.ArrayList<Argus.Controller.SQT.Server>();
			var int_binds = new Gee.HashMap<string, int>();
			var text_binds = new Gee.HashMap<string, string>();
			Argus.Controller.SQT.Server.query(this.app.client_db).selectWhere(
				"WHERE deleted_dt = 0", int_binds, text_binds, incoming);
			foreach (var row in incoming) {
				row.load_certificates();
			}
			return incoming;
		}

		/**
		 * Last fill for ''name''.
		 *
		 * An unanswered company returns an empty detail.
		 *
		 * @param name saved company name
		 * @return that company's last fill
		 */
		public Argus.Shared.SQV.CompanyDetail detail(string name)
		{
			if (!this.details.has_key(name)) {
				return new Argus.Shared.SQV.CompanyDetail();
			}
			return this.details.get(name);
		}

		/**
		 * True after ''name'' has answered.
		 *
		 * @param name saved company name
		 */
		public bool filled(string name)
		{
			return this.answered.contains(name);
		}

		/**
		 * Stamp of the last fill for ''name''.
		 *
		 * The map holds Unix seconds minus `2000000000`.
		 * This adds that offset back.
		 *
		 * @param name saved company name
		 * @return Unix seconds, or `0` when that company has not answered
		 */
		public int64 loaded_ts(string name)
		{
			if (!this.stamps.has_key(name)) {
				return 0;
			}
			return (int64) this.stamps.get(name) + 2000000000;
		}

		/**
		 * Read saved companies, add Demo Mode, and walk {@link rows}
		 * against that list.
		 *
		 * Demo Mode is added even when saved companies already exist.
		 * Emits {@link GLib.ListModel.items_changed} as rows
		 * are added, removed, and replaced.
		 */
		public void load() throws GLib.Error
		{
			var incoming = this.list();
			incoming.add(Argus.Controller.Demo.company());
			this.apply(incoming);
		}

		/**
		 * Walk this list against the latest saved companies.
		 *
		 * A gone name is removed. A new name is added. A changed
		 * row replaces that name. The list is not cleared.
		 *
		 * @param incoming latest saved companies
		 */
		public void apply(Gee.ArrayList<Argus.Controller.SQT.Server> incoming)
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
			var by_name = new Gee.HashMap<string, Argus.Controller.SQT.Server>();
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
				var index = this.rows.index_of(current);
				this.rows.set(index, row);
				this.items_changed((uint) index, 1, 1);
			}
			for (var i = this.rows.size - 1; i >= 0; i--) {
				if (seen.contains(this.rows.get(i).name)) {
					continue;
				}
				this.details.unset(this.rows.get(i).name);
				this.answered.remove(this.rows.get(i).name);
				this.stamps.unset(this.rows.get(i).name);
				this.rows.remove_at(i);
				this.items_changed((uint) i, 1, 0);
			}
			this.recount();
		}

		/**
		 * Keep the last fill for ''name'' and refresh the summary counts.
		 *
		 * @param name saved company name
		 * @param detail that company's fill
		 */
		public void apply_fill(string name, Argus.Shared.SQV.CompanyDetail detail)
		{
			this.details.set(name, detail);
			this.answered.add(name);
			this.recount();
			for (var i = 0; i < this.rows.size; i++) {
				if (this.rows.get(i).name != name) {
					continue;
				}
				this.items_changed((uint) i, 1, 1);
				return;
			}
		}

		/**
		 * Sum critical, warning, and updates from companies that have answered.
		 *
		 * Totals are counted first. The properties are written once
		 * after that, so a listener sees one update.
		 */
		public void recount()
		{
			var critical = 0;
			var warnings = 0;
			var updates = 0;
			var any_filled = false;
			foreach (var name in this.answered) {
				var detail = this.details.get(name);
				any_filled = true;
				critical += detail.critical_count;
				warnings += detail.warning_count;
				updates += detail.updates;
			}
			this.warnings = warnings;
			this.updates = updates;
			this.any_filled = any_filled;
			if (this.critical == critical) {
				this.notify_property("critical");
				return;
			}
			this.critical = critical;
		}
	}
}
