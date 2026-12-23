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
	 * Registered machines on the open server.
	 *
	 * A {@link GLib.ListModel} of {@link Argus.Shared.Agent}.
	 * {@link items} is the backing list. Rows are not copied into
	 * a {@link GLib.ListStore}. {@link load} talks to ''Agent.list''.
	 * A {@link load} while one is already in flight does not
	 * send another request. One more {@link load} runs after
	 * that reply when a load was skipped.
	 * The call sets {@link busy} until its reply. The page that
	 * made the call masks while {@link busy} is true, so the wait
	 * is visible.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.Agent(app);
	 * store.load();
	 * }}}
	 */
	public class Agent : GLib.Object, GLib.ListModel
	{
		public Application app;
		private Gee.ArrayList<Argus.Shared.Agent> items_store {
			get; set; default = new Gee.ArrayList<Argus.Shared.Agent>();
		}
		private int epoch = 0;
		/**
		 * A {@link load} arrived while {@link busy} was true.
		 */
		private bool reload = false;

		/**
		 * Rows from the last list reply. This list is the model.
		 */
		public Gee.ArrayList<Argus.Shared.Agent> items {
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
		 * True before the first list reply and after a reply with
		 * no rows. False when rows are shown.
		 */
		public bool empty { get; private set; default = true; }

		/**
		 * True while the list call is in flight.
		 *
		 * The page that started the call masks until this is false.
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
		 * ''Agent.remove'' succeeded.
		 */
		public signal void removed();

		/**
		 * @param app the controller process
		 */
		public Agent(Application app)
		{
			Object();
			this.app = app;
			var live = app.rpc as Argus.Controller.Session;
			if (live == null) {
				return;
			}
			live.notify["link"].connect(() => {
				if (live.link == Argus.Controller.Session.Link.UP || !this.busy) {
					return;
				}
				this.epoch++;
				this.finish_load();
			});
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.Agent);
		}

		/**
		 * Number of machines in this list.
		 */
		public uint get_n_items()
		{
			return (uint) this.items.size;
		}

		/**
		 * Machine at ''position''.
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

		/**
		 * Fetch ''Agent.list'' and apply it to {@link items}.
		 *
		 * The first reply fills the list. A later reply copies
		 * status, last connected, and connected onto the object
		 * already in the grid. A changed version replaces that
		 * object so the cell paints the new string. A new id is
		 * appended, and an id that is gone is dropped. The grid
		 * is not cleared. A call while {@link busy} is true
		 * does not send another request. {@link finish_load}
		 * sends one more after that reply when a load was skipped.
		 * An empty list is omitted on the wire, so an unset return
		 * is no rows.
		 */
		public void load()
		{
			if (this.busy) {
				this.reload = true;
				return;
			}
			if (this.app.rpc == null || !this.app.rpc.connected) {
				return;
			}
			this.busy = true;
			this.epoch++;
			var epoch = this.epoch;
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Agent.list",
				args = OLLMrpc.args("i", 0)
			}, (obj, res) => {
				if (epoch != this.epoch) {
					return;
				}
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.finish_load();
					if (this.app.rpc.connected) {
						this.failed("Could not list machines", e.message);
					}
					return;
				}
				if (response.error != null) {
					this.finish_load();
					this.failed("Could not list machines", response.error.message);
					return;
				}
				Gee.ArrayList<Argus.Shared.Agent> listed;
				if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
					listed = (Gee.ArrayList<Argus.Shared.Agent>) response.retval.get_object();
				} else if (response.retval.type() == GLib.Type.INVALID) {
					listed = new Gee.ArrayList<Argus.Shared.Agent>();
				} else {
					this.finish_load();
					this.failed("Could not list machines", "invalid reply");
					return;
				}
				if (listed == null) {
					listed = new Gee.ArrayList<Argus.Shared.Agent>();
				}
				var live = this.app.rpc as Argus.Controller.Session;
				var speaks = live != null && live.hello.compare("0.1.158", 3) >= 0;
				foreach (var row in listed) {
					if (!speaks || (row.connected && !row.connection_status.is_connected())) {
						row.connection_status = Argus.Shared.ConnectionStatus.from_bool(row.connected, false);
					}
					row.connected = row.connection_status.is_connected();
				}
				this.empty = listed.size == 0;
				if (this.items_store.size == 0) {
					this.items = listed;
					this.finish_load();
					return;
				}
				var by_id = new Gee.HashMap<string, Argus.Shared.Agent>();
				foreach (var row in this.items_store) {
					by_id.set(row.id.to_string(), row);
				}
				var seen = new Gee.HashMap<string, bool>();
				foreach (var row in listed) {
					var key = row.id.to_string();
					seen.set(key, true);
					if (!by_id.has_key(key)) {
						this.items_store.add(row);
						this.items_changed((uint) (this.items_store.size - 1), 0, 1);
						continue;
					}
					var current = by_id.get(key);
					if (current.version != row.version) {
						var index = this.items_store.index_of(current);
						this.items_store.set(index, row);
						this.items_changed((uint) index, 1, 1);
						continue;
					}
					current.status = row.status;
					current.last_connected = row.last_connected;
					current.connection_status = row.connection_status;
					current.connected = row.connected;
				}
				for (var i = this.items_store.size - 1; i >= 0; i--) {
					if (seen.has_key(this.items_store.get(i).id.to_string())) {
						continue;
					}
					this.items_store.remove_at(i);
					this.items_changed((uint) i, 1, 0);
				}
				this.finish_load();
			});
		}

		/**
		 * End this list call.
		 *
		 * {@link busy} is cleared. When {@link reload} is set,
		 * one more {@link load} starts.
		 */
		private void finish_load()
		{
			this.busy = false;
			if (!this.reload) {
				return;
			}
			this.reload = false;
			this.load();
		}

		/**
		 * Delete one machine.
		 *
		 * The caller reloads {@link items} when it has finished
		 * the machines it is removing.
		 *
		 * @param id ''agent.id''
		 */
		public void remove(int id)
		{
			if (this.busy) {
				return;
			}
			this.busy = true;
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Agent.remove",
				args = OLLMrpc.args("i", id)
			}, (obj, res) => {
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not remove", e.message);
					}
					return;
				}
				if (response.error != null) {
					this.busy = false;
					this.failed("Could not remove", response.error.message);
					return;
				}
				this.busy = false;
				this.removed();
			});
		}
	}
}
