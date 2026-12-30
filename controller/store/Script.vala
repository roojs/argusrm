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
	 * Scripts under ''bin/'' from every library.
	 *
	 * A {@link GLib.ListModel} of {@link Argus.Shared.SQT.Script}.
	 * {@link load} calls ''Script.search'' and ''ScriptRepository.list'',
	 * keeps rows whose path starts with ''bin/'', and sets
	 * {@link Argus.Shared.SQT.Script.view_repo}. A newer {@link load}
	 * drops a reply that is still waiting.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.Script(app);
	 * store.load();
	 * }}}
	 */
	public class Script : GLib.Object, GLib.ListModel
	{
		public Application app;
		private Gee.ArrayList<Argus.Shared.SQT.Script> items_store {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.Script>();
		}
		private int epoch = 0;

		/**
		 * Rows from the last list reply. This list is the model.
		 */
		public Gee.ArrayList<Argus.Shared.SQT.Script> items {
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
		 * True after a list reply with no ''bin/'' rows. False while
		 * a load is waiting, and false when rows are shown.
		 */
		public bool empty { get; private set; default = false; }

		/**
		 * True while a scripts load is in flight.
		 */
		public bool busy { get; private set; default = false; }

		/**
		 * A scripts load failed.
		 *
		 * @param heading short title for the notice
		 * @param message server or transport text
		 */
		public signal void failed(string heading, string message);

		/**
		 * @param app the controller process
		 */
		public Script(Application app)
		{
			Object();
			this.app = app;
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.SQT.Script);
		}

		/**
		 * Number of scripts in this list.
		 */
		public uint get_n_items()
		{
			return (uint) this.items.size;
		}

		/**
		 * Script at ''position''.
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
		 * Fetch every library's ''bin/'' scripts and replace {@link items}.
		 *
		 * A newer call drops the previous replies. An empty list is
		 * omitted on the wire, so an unset return is no rows.
		 * {@link Argus.Shared.SQT.Script.view_repo} is ''scripts/'' or
		 * the clone's display name.
		 */
		public void load()
		{
			this.busy = true;
			this.empty = false;
			this.epoch++;
			var epoch = this.epoch;
			var names = new Gee.HashMap<int, string>();
			names.set(0, "scripts/");
			var listed = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			var waiting = 2;
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "ScriptRepository.list"
			}, (obj, res) => {
				if (epoch != this.epoch) {
					return;
				}
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.epoch++;
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list libraries", e.message);
					}
					return;
				}
				if (response.error != null) {
					this.epoch++;
					this.busy = false;
					this.failed("Could not list libraries", response.error.message);
					return;
				}
				if (response.retval.type() != GLib.Type.INVALID &&
					!response.retval.type().is_a(typeof(Gee.ArrayList))) {
					this.epoch++;
					this.busy = false;
					this.failed("Could not list libraries", "invalid reply");
					return;
				}
				if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
					var got = (Gee.ArrayList<Argus.Shared.SQT.ScriptRepository>) response.retval.get_object();
					if (got != null) {
						foreach (var row in got) {
							names.set((int) row.id, row.display_name);
						}
					}
				}
				waiting--;
				if (waiting > 0) {
					return;
				}
				this.show(names, listed);
			});
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Script.search",
				args = OLLMrpc.args("sss", "", "", "")
			}, (obj, res) => {
				if (epoch != this.epoch) {
					return;
				}
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.epoch++;
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list scripts", e.message);
					}
					return;
				}
				if (response.error != null) {
					this.epoch++;
					this.busy = false;
					this.failed("Could not list scripts", response.error.message);
					return;
				}
				if (response.retval.type() != GLib.Type.INVALID &&
					!response.retval.type().is_a(typeof(Gee.ArrayList))) {
					this.epoch++;
					this.busy = false;
					this.failed("Could not list scripts", "invalid reply");
					return;
				}
				if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
					var got = (Gee.ArrayList<Argus.Shared.SQT.Script>) response.retval.get_object();
					if (got != null) {
						listed.add_all(got);
					}
				}
				waiting--;
				if (waiting > 0) {
					return;
				}
				this.show(names, listed);
			});
		}

		/**
		 * Keep ''bin/'' rows and label each with its repository.
		 *
		 * @param names repository id to display name, including ''scripts/''
		 * @param listed rows from ''Script.search''
		 */
		private void show(
			Gee.HashMap<int, string> names,
			Gee.ArrayList<Argus.Shared.SQT.Script> listed
		) {
			var kept = new Gee.ArrayList<Argus.Shared.SQT.Script>();
			foreach (var row in listed) {
				if (!row.path.has_prefix("bin/")) {
					continue;
				}
				int repo_id = (int) row.script_repository_id;
				if (names.has_key(repo_id)) {
					row.view_repo = names.get(repo_id);
				}
				kept.add(row);
			}
			this.empty = kept.size == 0;
			this.items = kept;
			this.busy = false;
		}

		/**
		 * Fetch one script's file body with ''Script.read''.
		 *
		 * @param id ''script.id''
		 * @return the file contents
		 */
		public async string read(int id) throws GLib.Error
		{
			var response = yield this.app.rpc.call(new OLLMrpc.Request() {
				method = "Script.read",
				args = OLLMrpc.args("i", id)
			});
			if (response.error != null) {
				throw new GLib.IOError.FAILED(response.error.message);
			}
			if (response.retval.type() == GLib.Type.INVALID) {
				return "";
			}
			if (!response.retval.type().is_a(typeof(string))) {
				throw new GLib.IOError.FAILED("invalid reply");
			}
			return response.retval.get_string();
		}
	}
}
