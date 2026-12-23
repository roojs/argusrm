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
	 * ''system_info'' rows on the open server.
	 *
	 * A {@link GLib.ListModel} of
	 * {@link Argus.Shared.OSQuery.SystemInfo}. {@link items} is the
	 * backing list. Rows are not copied into a
	 * {@link GLib.ListStore}. {@link load} talks to ''SystemInfo.list''.
	 * A newer {@link load} drops a reply that is still waiting.
	 * An empty list is omitted on the wire, so an unset return
	 * is no rows.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.SystemInfo(app);
	 * store.load();
	 * }}}
	 */
	public class SystemInfo : GLib.Object, GLib.ListModel
	{
		public Application app;
		private Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo> items_store {
			get; set; default = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
		}
		private int epoch = 0;

		/**
		 * Rows from the last list reply. This list is the model.
		 */
		public Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo> items {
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
		 * True while ''SystemInfo.list'' is in flight.
		 */
		public bool busy { get; private set; default = false; }

		/**
		 * Rows keyed by agent id.
		 *
		 * The key is ''(int) agent_id''. Filled when {@link load} sets {@link items}.
		 */
		public Gee.HashMap<int, Argus.Shared.OSQuery.SystemInfo> by_id {
			get; private set;
			default = new Gee.HashMap<int, Argus.Shared.OSQuery.SystemInfo>();
		}

		/**
		 * Containers keyed by the parent agent id.
		 *
		 * The key is ''(int) parent_id''. The list is already the child rows.
		 * Expand returns that list. Filled when {@link load} sets {@link items}.
		 */
		public Gee.HashMap<int, GLib.ListStore> children {
			get; private set;
			default = new Gee.HashMap<int, GLib.ListStore>();
		}

		/**
		 * Top-level rows for the tree.
		 *
		 * A row whose parent is in {@link by_id} is left out.
		 * Filled when {@link load} sets {@link items}.
		 */
		public GLib.ListStore roots {
			get; private set;
			default = new GLib.ListStore(typeof(Argus.Shared.OSQuery.SystemInfo));
		}

		/**
		 * Where each id was appended.
		 *
		 * ''0'' is {@link roots}. Any other value is that
		 * parent's list in {@link children}. A hidden row
		 * keeps its old entry.
		 */
		private Gee.HashMap<int, int> place {
			get; set;
			default = new Gee.HashMap<int, int>();
		}

		/**
		 * Hides a row whose ''deleted_dt'' is set.
		 *
		 * The tree watches this. {@link load} calls
		 * {@link Gtk.Filter.changed} after the flags are written.
		 */
		public Gtk.CustomFilter live {
			get; private set;
		}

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
		public SystemInfo(Application app)
		{
			Object();
			this.app = app;
			this.live = new Gtk.CustomFilter((item) => {
				var row = (Argus.Shared.OSQuery.SystemInfo) item;
				return row.deleted_dt == 0;
			});
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.OSQuery.SystemInfo);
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
		 * Fetch ''SystemInfo.list'' and apply it to {@link items}.
		 *
		 * The call asks for the joined ''os_version'' columns
		 * and the distinct logged-in users.
		 * The reply replaces the flat list.
		 * Containers are filed first, then new hosts, so a host's
		 * arrow is known on the first insert.
		 * An id the reply left out stays in its list with
		 * ''deleted_dt'' set. The tree hides that row.
		 * A newer call drops a reply that is still waiting.
		 * An empty list is omitted on the wire, so an unset return
		 * is no rows.
		 */
		public async void load()
		{
			this.busy = true;
			this.epoch++;
			var epoch = this.epoch;
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(new OLLMrpc.Request() {
					method = "SystemInfo.list",
					args = OLLMrpc.args("ib", 0, true)
				});
			} catch (GLib.Error e) {
				if (epoch != this.epoch) {
					return;
				}
				this.busy = false;
				this.failed("Could not list machines", e.message);
				return;
			}
			if (epoch != this.epoch) {
				return;
			}
			if (response.error != null) {
				this.busy = false;
				this.failed("Could not list machines", response.error.message);
				return;
			}
			var listed = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
			if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
				listed = (Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>) response.retval.get_object();
			}
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null && live.greeted.compare("0.1.157", 3) < 0) {
				if (!yield this.delete_me_when_no_server_older_than_0_1_157(listed, epoch)) {
					return;
				}
				if (epoch != this.epoch) {
					return;
				}
			}
			if (live != null && live.greeted.compare("0.1.152", 3) < 0) {
				this.delete_me_when_no_server_older_than_0_1_152.begin(
					listed, epoch);
				return;
			}
			var seen = new Gee.HashMap<int, bool>();
			var guests = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
			var fresh = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
			var now = (int) new GLib.DateTime.now_utc().to_unix();
			foreach (var row in listed) {
				if (row.agent_id == 0) {
					continue;
				}
				GLib.debug("agent=%d platform=%s operating_system=%s name=%s major=%s minor=%s os_status=%d os_latest=%s",
					(int) row.agent_id, row.platform, row.operating_system,
					row.name, row.major, row.minor, row.os_status,
					row.os_latest);
				var id = (int) row.agent_id;
				seen.set(id, true);
				if (row.parent_id != 0) {
					guests.add(row);
					continue;
				}
				if (!this.by_id.has_key(id) || this.place.get(id) != 0) {
					if (this.by_id.has_key(id)) {
						this.by_id.get(id).deleted_dt = now;
					}
					fresh.add(row);
					continue;
				}
				this.by_id.get(id).copy_from(row, {});
			}
			foreach (var row in guests) {
				var id = (int) row.agent_id;
				var parent = (int) row.parent_id;
				if (!seen.has_key(parent)) {
					parent = 0;
				}
				if (this.by_id.has_key(id) && this.place.get(id) == parent) {
					this.by_id.get(id).copy_from(row, {});
					continue;
				}
				if (this.by_id.has_key(id)) {
					this.by_id.get(id).deleted_dt = now;
				}
				this.by_id.set(id, row);
				this.place.set(id, parent);
				if (parent == 0) {
					this.roots.append(row);
					continue;
				}
				if (!this.children.has_key(parent)) {
					this.children.set(parent,
						new GLib.ListStore(typeof(Argus.Shared.OSQuery.SystemInfo)));
				}
				((GLib.ListStore) this.children.get(parent)).append(row);
			}
			foreach (var row in fresh) {
				var id = (int) row.agent_id;
				this.by_id.set(id, row);
				this.place.set(id, 0);
				this.roots.append(row);
			}
			foreach (var id in this.by_id.keys) {
				if (seen.has_key(id)) {
					continue;
				}
				this.by_id.get(id).deleted_dt = now;
			}
			this.live.changed(Gtk.FilterChange.DIFFERENT);
			this.items = listed;
			this.busy = false;
		}

		/*
		 * DELETE ME when no deployed server is older than 0.1.157.
		 *
		 * Servers older than 0.1.157 can leave os_status at -1, and the
		 * Machines OS dot is hidden. This asks OsReleases.list for each
		 * such row and sets os_status from that release. Orange uses the
		 * newest matched release on the same platform in this list,
		 * because OsReleases.list does not return the platform catalog.
		 */
		private async bool delete_me_when_no_server_older_than_0_1_157(
			Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo> listed,
			int epoch
		) {
			var matched = new Gee.HashMap<int, Argus.Shared.OsReleases>();
			foreach (var row in listed) {
				if (row.agent_id < 1 || row.os_status != -1) {
					continue;
				}
				GLib.debug("agent=%d platform=%s operating_system=%s name=%s major=%s minor=%s os_status=%d",
					(int) row.agent_id, row.platform, row.operating_system,
					row.name, row.major, row.minor, row.os_status);
				OLLMrpc.Response response;
				try {
					response = yield this.app.rpc.call(new OLLMrpc.Request() {
						method = "OsReleases.list",
						args = OLLMrpc.args("i", (int) row.agent_id)
					});
				} catch (GLib.Error e) {
					if (epoch != this.epoch) {
						return false;
					}
					this.busy = false;
					this.failed("Could not list machines", e.message);
					return false;
				}
				if (epoch != this.epoch) {
					return false;
				}
				if (response.error != null) {
					this.busy = false;
					this.failed("Could not list machines", response.error.message);
					return false;
				}
				if (!response.retval.type().is_a(typeof(Gee.ArrayList))) {
					continue;
				}
				var releases = (Gee.ArrayList<Argus.Shared.OsReleases>) response.retval.get_object();
				if (releases.size < 1) {
					GLib.debug("release row agent=%d empty",
						(int) row.agent_id);
					continue;
				}
				GLib.debug("release row agent=%d version=%s",
					(int) row.agent_id, releases.get(0).version);
				matched.set((int) row.agent_id, releases.get(0));
			}
			var today_fmt = new GLib.DateTime.now_utc().format("%Y-%m-%d");
			var today = today_fmt != null ? today_fmt : "";
			var latest_released = new Gee.HashMap<string, string>();
			var latest_version = new Gee.HashMap<string, string>();
			foreach (var id in matched.keys) {
				var release = matched.get(id);
				if (!latest_released.has_key(release.platform) ||
					release.released > latest_released.get(release.platform)) {
					latest_released.set(release.platform, release.released);
					latest_version.set(release.platform, release.version);
				}
			}
			foreach (var row in listed) {
				var id = (int) row.agent_id;
				if (!matched.has_key(id)) {
					continue;
				}
				var release = matched.get(id);
				row.os_eol = release.eol;
				row.os_updated = release.updated;
				row.os_status = 1;
				if (latest_version.has_key(release.platform)) {
					row.os_latest = latest_version.get(release.platform);
				}
				if (release.eol != "" && today != "" && release.eol < today) {
					row.os_status = 0;
					continue;
				}
				if (latest_released.has_key(release.platform) &&
					latest_released.get(release.platform) > release.released) {
					row.os_status = 2;
				}
			}
			return true;
		}

		/*
		 * DELETE ME when no deployed server is older than 0.1.152.
		 *
		 * Those servers do not send parent_id, kind, or host on
		 * SystemInfo.list. This calls Agent.list, patches rows, then
		 * commits the tree the same way load() does for current servers.
		 * Remove this whole method and the load() branch that calls it.
		 */
		private async void delete_me_when_no_server_older_than_0_1_152(
			Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo> listed,
			int epoch
		) {
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(new OLLMrpc.Request() {
					method = "Agent.list",
					args = OLLMrpc.args("i", 0)
				});
			} catch (GLib.Error e) {
				if (epoch != this.epoch) {
					return;
				}
				this.busy = false;
				this.failed("Could not list machines", e.message);
				return;
			}
			if (epoch != this.epoch) {
				return;
			}
			if (response.error != null) {
				this.busy = false;
				this.failed("Could not list machines", response.error.message);
				return;
			}
			var agents = new Gee.ArrayList<Argus.Shared.Agent>();
			if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
				agents = (Gee.ArrayList<Argus.Shared.Agent>) response.retval.get_object();
			}
			var by_agent = new Gee.HashMap<int, Argus.Shared.Agent>();
			foreach (var agent in agents) {
				by_agent.set((int) agent.id, agent);
			}
			var by_id = new Gee.HashMap<int, Argus.Shared.OSQuery.SystemInfo>();
			foreach (var row in listed) {
				if (row.agent_id != 0) {
					by_id.set((int) row.agent_id, row);
				}
			}
			foreach (var row in listed) {
				var id = (int) row.agent_id;
				if (!by_agent.has_key(id)) {
					continue;
				}
				var agent = by_agent.get(id);
				row.parent_id = agent.parent_id;
				if (row.parent_id != 0) {
					row.kind = "LXC";
				} else if (row.kind == "") {
					var vendor = row.hardware_vendor.casefold();
					var model = row.hardware_model.casefold();
					if (vendor == "qemu" || vendor == "bochs" || vendor == "innotek" ||
						vendor == "oracle" || vendor == "vmware" || vendor == "xen" ||
						model == "qemu" || model == "bochs" || model == "innotek" ||
						model == "oracle" || model == "vmware" || model == "xen" ||
						model == "virtual machine") {
						row.kind = "virtual machine";
					}
				}
				var parent_id = (int) row.parent_id;
				if (parent_id != 0 && by_id.has_key(parent_id)) {
					var parent = by_id.get(parent_id);
					row.host = parent.computer_name != "" ? parent.computer_name :
						parent.hostname;
				}
			}
			var seen = new Gee.HashMap<int, bool>();
			var guests = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
			var fresh = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
			var now = (int) new GLib.DateTime.now_utc().to_unix();
			foreach (var row in listed) {
				if (row.agent_id == 0) {
					continue;
				}
				var id = (int) row.agent_id;
				seen.set(id, true);
				if (row.parent_id != 0) {
					guests.add(row);
					continue;
				}
				if (!this.by_id.has_key(id) || this.place.get(id) != 0) {
					if (this.by_id.has_key(id)) {
						this.by_id.get(id).deleted_dt = now;
					}
					fresh.add(row);
					continue;
				}
				this.by_id.get(id).copy_from(row, {});
			}
			foreach (var row in guests) {
				var id = (int) row.agent_id;
				var parent = (int) row.parent_id;
				if (!seen.has_key(parent)) {
					parent = 0;
				}
				if (this.by_id.has_key(id) && this.place.get(id) == parent) {
					this.by_id.get(id).copy_from(row, {});
					continue;
				}
				if (this.by_id.has_key(id)) {
					this.by_id.get(id).deleted_dt = now;
				}
				this.by_id.set(id, row);
				this.place.set(id, parent);
				if (parent == 0) {
					this.roots.append(row);
					continue;
				}
				if (!this.children.has_key(parent)) {
					this.children.set(parent,
						new GLib.ListStore(typeof(Argus.Shared.OSQuery.SystemInfo)));
				}
				((GLib.ListStore) this.children.get(parent)).append(row);
			}
			foreach (var row in fresh) {
				var id = (int) row.agent_id;
				this.by_id.set(id, row);
				this.place.set(id, 0);
				this.roots.append(row);
			}
			foreach (var id in this.by_id.keys) {
				if (seen.has_key(id)) {
					continue;
				}
				this.by_id.get(id).deleted_dt = now;
			}
			this.live.changed(Gtk.FilterChange.DIFFERENT);
			this.items = listed;
			this.busy = false;
		}
	}
}
