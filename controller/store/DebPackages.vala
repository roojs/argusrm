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
	 * ''deb_packages'' rows on the open server.
	 *
	 * A {@link GLib.ListModel} of
	 * {@link Argus.Shared.OSQuery.DebPackages}. {@link items} is the
	 * backing list. {@link load} talks to ''DebPackages.list''.
	 * That call already adds the rows up by name. The call sets
	 * {@link busy} until its reply. The first reply fills the
	 * list. A later reply keeps a row whose name is unchanged,
	 * inserts a new name, and drops a name that is gone. A newer
	 * {@link load} drops a reply that is still waiting. An empty
	 * list is omitted on the wire, so an unset return is no rows.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.DebPackages(app);
	 * store.load(0);
	 * }}}
	 */
	public class DebPackages : GLib.Object, GLib.ListModel
	{
		public Application app;
		private Gee.ArrayList<Argus.Shared.OSQuery.DebPackages> items_store {
			get; set; default = new Gee.ArrayList<Argus.Shared.OSQuery.DebPackages>();
		}
		private int epoch = 0;
		private int loaded_agent = -1;
		private int list_since = 0;

		/**
		 * Rows from the last list reply. This list is the model.
		 */
		public Gee.ArrayList<Argus.Shared.OSQuery.DebPackages> items {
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
		 * True while the list call is in flight.
		 */
		public bool busy { get; private set; default = false; }

		/**
		 * The list call failed.
		 *
		 * @param heading short title for the notice
		 * @param message server or transport text
		 */
		public signal void failed(string heading, string message);

		/**
		 * @param app the controller process
		 */
		public DebPackages(Application app)
		{
			Object();
			this.app = app;
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.OSQuery.DebPackages);
		}

		/**
		 * Number of rows in this list.
		 */
		public uint get_n_items()
		{
			return (uint) this.items.size;
		}

		/**
		 * Row at ''position''.
		 *
		 * @param position zero-based index
		 * @return the row, or null when ''position'' is past the end
		 */
		public GLib.Object? get_item(uint position)
		{
			if (position >= (uint) this.items.size) {
				return null;
			}
			return this.items.get((int) position);
		}

		private void apply_delta(Gee.ArrayList<Argus.Shared.OSQuery.DebPackages> delta)
		{
			var at = new Gee.HashMap<string, int>();
			for (var i = 0; i < this.items_store.size; i++) {
				at.set(this.items_store.get(i).name, i);
			}
			var drop = new Gee.ArrayList<int>();
			foreach (var row in delta) {
				if (row.deleted_dt <= 0) {
					continue;
				}
				if (!at.has_key(row.name)) {
					continue;
				}
				drop.add(at.get(row.name));
				at.unset(row.name);
			}
			drop.sort((a, b) => {
				if (a == b) {
					return 0;
				}
				if (a > b) {
					return -1;
				}
				return 1;
			});
			foreach (var index in drop) {
				this.items_store.remove_at(index);
				this.items_changed((uint) index, 1, 0);
			}
			at.clear();
			for (var i = 0; i < this.items_store.size; i++) {
				at.set(this.items_store.get(i).name, i);
			}
			foreach (var row in delta) {
				if (row.deleted_dt > 0) {
					continue;
				}
				if (!at.has_key(row.name)) {
					this.items_store.add(row);
					this.items_changed((uint) (this.items_store.size - 1), 0, 1);
					at.set(row.name, this.items_store.size - 1);
					continue;
				}
				var index = at.get(row.name);
				this.items_store.set(index, row);
				this.items_changed((uint) index, 1, 1);
			}
		}

		/**
		 * Fetch ''DebPackages.list'' and apply it to {@link items}.
		 *
		 * Zero asks for every agent, added up by name. An
		 * ''agent_id'' greater than zero asks for that agent's
		 * stored rows. The first reply fills the list.
		 * When ''refresh'' is true and ''agent_id'' is greater than
		 * zero, a later call passes the stored ''list_since'' and
		 * merges the delta.
		 *
		 * @param agent_id agent id, or zero for every agent
		 * @param refresh true after ''db_changed'' for this view
		 */
		public void load(int agent_id, bool refresh = false)
		{
			if (this.busy && agent_id == this.loaded_agent) {
				return;
			}
			if (!refresh && agent_id == this.loaded_agent && this.items_store.size > 0) {
				return;
			}
			this.busy = true;
			if (agent_id != this.loaded_agent && agent_id > 0 && this.items_store.size > 0) {
				this.items = new Gee.ArrayList<Argus.Shared.OSQuery.DebPackages>();
				this.list_since = 0;
			}
			this.loaded_agent = agent_id;
			var refresh_start = (int) new GLib.DateTime.now_utc().to_unix();
			var query_since = 0;
			if (refresh && agent_id > 0 && this.items_store.size > 0 && this.list_since > 0) {
				query_since = this.list_since;
			}
			this.epoch++;
			var epoch = this.epoch;
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "DebPackages.list",
				args = OLLMrpc.args("ii", agent_id, query_since)
			}, (obj, res) => {
				if (epoch != this.epoch) {
					return;
				}
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list Debian packages", e.message);
					}
					return;
				}
				if (response.error != null) {
					this.busy = false;
					this.failed("Could not list Debian packages", response.error.message);
					return;
				}
				var listed = new Gee.ArrayList<Argus.Shared.OSQuery.DebPackages>();
				if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
					listed = (Gee.ArrayList<Argus.Shared.OSQuery.DebPackages>) response.retval.get_object();
				} else if (response.retval.type() == GLib.Type.INVALID) {
					listed = new Gee.ArrayList<Argus.Shared.OSQuery.DebPackages>();
				} else {
					this.busy = false;
					this.failed("Could not list Debian packages", "invalid reply");
					return;
				}
				this.delete_me_when_no_server_older_than_0_1_159(listed);
				if (query_since > 0) {
					this.apply_delta(listed);
				} else {
					this.items = listed;
				}
				this.list_since = refresh_start;
				this.busy = false;
			});
		}

		/*
		 * DELETE ME when no deployed server is older than 0.1.159.
		 *
		 * An older ''DebPackages.list'' omits ''update_status''.
		 * This sets that flag from ''update_since''.
		 *
		 * @param listed rows from the list reply
		 */
		private void delete_me_when_no_server_older_than_0_1_159(
			Gee.ArrayList<Argus.Shared.OSQuery.DebPackages> listed
		) {
			if (this.app.rpc.hello.compare("0.1.159", 3) >= 0) {
				return;
			}
			foreach (var row in listed) {
				row.update_status = 0;
				if (row.update_since > 0) {
					row.update_status = 1;
				}
			}
		}
	}
}