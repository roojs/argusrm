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
	 * ''programs'' rows on the open server.
	 *
	 * A {@link GLib.ListModel} of
	 * {@link Argus.Shared.OSQuery.Programs}. {@link items} is the
	 * backing list. {@link load} talks to ''Programs.list''.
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
	 * var store = new Argus.Controller.Store.Programs(app);
	 * store.load(0);
	 * }}}
	 */
	public class Programs : GLib.Object, GLib.ListModel
	{
		public Application app;
		private Gee.ArrayList<Argus.Shared.OSQuery.Programs> items_store {
			get; set; default = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
		}
		private int epoch = 0;
		private int loaded_agent = -1;

		/**
		 * Rows from the last list reply. This list is the model.
		 */
		public Gee.ArrayList<Argus.Shared.OSQuery.Programs> items {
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
		 * ''Programs.machines'' returned per-machine rows for ''name''.
		 *
		 * @param name exact ''programs.name''
		 * @param rows per-machine rows matching ''name''
		 */
		public signal void machines_loaded(
			string name,
			Gee.ArrayList<Argus.Shared.OSQuery.Programs> rows
		);

		/**
		 * @param app the controller process
		 */
		public Programs(Application app)
		{
			Object();
			this.app = app;
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.OSQuery.Programs);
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

		/**
		 * Fetch ''Programs.list'' and apply it to {@link items}.
		 *
		 * Zero asks for every agent. An ''agent_id'' greater
		 * than zero asks for that one machine. Both replies are
		 * added up by source and name. Service rows that share
		 * a service key become one row. The per-user suffix is
		 * dropped from the name that is shown. The kept name
		 * matches the controller language when both were
		 * collected. The call passes ''since'' zero, so a
		 * deleted row stays out. The first reply fills the
		 * list. A later reply replaces it.
		 *
		 * @param agent_id agent id, or zero for every agent
		 */
		public void load(int agent_id)
		{
			if (this.busy && agent_id == this.loaded_agent) {
				return;
			}
			this.busy = true;
			if (agent_id != this.loaded_agent && agent_id > 0 && this.items_store.size > 0) {
				this.items = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
			}
			this.loaded_agent = agent_id;
			this.epoch++;
			var epoch = this.epoch;
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Programs.list",
				args = OLLMrpc.args("ii", agent_id, 0)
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
						this.failed("Could not list Windows programs", e.message);
					}
					return;
				}
				if (response.error != null) {
					this.busy = false;
					this.failed("Could not list Windows programs", response.error.message);
					return;
				}
				var listed = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
				if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
					listed = (Gee.ArrayList<Argus.Shared.OSQuery.Programs>) response.retval.get_object();
				}
				var want_translated = false;
				var languages = GLib.Intl.get_language_names();
				if (languages.length > 0 && languages[0].has_prefix("zh")) {
					want_translated = true;
				}
				var folded = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
				var at = new Gee.HashMap<string, int>();
				foreach (var row in listed) {
					if (row.source != "service") {
						folded.add(row);
						continue;
					}
					var service_key = row.identifying_number;
					var comma = service_key.index_of(",");
					if (comma > 0) {
						service_key = service_key.substring(0, comma);
					}
					if (GLib.Regex.match_simple("_[0-9a-fA-F]{5,}$", service_key)) {
						service_key = service_key.substring(0, service_key.last_index_of("_"));
					}
					var shown = row.name;
					if (GLib.Regex.match_simple("_[0-9a-fA-F]{5,}$", shown)) {
						shown = shown.substring(0, shown.last_index_of("_"));
					}
					if (service_key == "") {
						service_key = shown;
					}
					if (!at.has_key(service_key)) {
						at.set(service_key, folded.size);
						folded.add(row);
						continue;
					}
					var have = folded.get(at.get(service_key));
					have.installed = have.installed + row.installed;
					have.uninstall_count = have.uninstall_count + row.uninstall_count;
					var have_name = have.name;
					if (GLib.Regex.match_simple("_[0-9a-fA-F]{5,}$", have_name)) {
						have_name = have_name.substring(0, have_name.last_index_of("_"));
					}
					var have_ascii = GLib.Regex.match_simple("^[\\x00-\\x7F]*$", have_name);
					var shown_ascii = GLib.Regex.match_simple("^[\\x00-\\x7F]*$", shown);
					var have_matches = have_name != "" && want_translated != have_ascii;
					var shown_matches = shown != "" && want_translated != shown_ascii;
					if (shown_matches && !have_matches) {
						row.installed = have.installed;
						row.uninstall_count = have.uninstall_count;
						if (row.rating == 0) {
							row.rating = have.rating;
						}
						folded.set(at.get(service_key), row);
						continue;
					}
					if (have.rating == 0) {
						have.rating = row.rating;
					}
				}
				this.items = folded;
				this.busy = false;
			});
		}

		/**
		 * Fetch ''Programs.machines'' for one program ''name'' without
		 * replacing {@link items}.
		 *
		 * @param name exact ''programs.name''
		 * @param source ''programs.source'', or empty for every source
		 */
		public void load_machines(string name, string source = "")
		{
			if (name == "") {
				return;
			}
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Programs.machines",
				args = OLLMrpc.args("ss", name, source)
			}, (obj, res) => {
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					if (this.app.rpc.connected) {
						this.failed("Could not list machines for " + name, e.message);
					}
					return;
				}
				if (response.error != null) {
					this.failed("Could not list machines for " + name, response.error.message);
					return;
				}
				var listed = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
				if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
					listed = (Gee.ArrayList<Argus.Shared.OSQuery.Programs>) response.retval.get_object();
				}
				this.machines_loaded(name, listed);
			});
		}
	}
}
