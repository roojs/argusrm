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
	 * Task target runs on the open server.
	 *
	 * A {@link GLib.ListModel} of {@link Argus.Shared.SQT.TaskTarget}.
	 * {@link items} is the backing list. {@link load} calls
	 * ''Task.all_targets''. {@link run_script} resolves a library script
	 * via ''Script.search'' and submits a task via ''Task.submit''.
	 * {@link run_command} submits a plain shell command directly.
	 * {@link fetch_logs} and {@link watch} load saved output and enable
	 * live streaming for one target.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.TaskTarget(app);
	 * store.load();
	 * }}}
	 */
	public class TaskTarget : GLib.Object, GLib.ListModel
	{
		public Application app;
		private Gee.ArrayList<Argus.Shared.SQT.TaskTarget> items_store {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
		}
		private int epoch = 0;
		/**
		 * A {@link load} arrived while {@link busy} was true.
		 */
		private bool reload = false;

		/**
		 * Rows from the last list reply. This list is the model.
		 */
		public Gee.ArrayList<Argus.Shared.SQT.TaskTarget> items {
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
		 * True while ''Task.all_targets'' is in flight.
		 */
		public bool busy { get; private set; default = false; }

		/**
		 * An RPC call failed.
		 *
		 * @param heading short title for the notice
		 * @param message server or transport text
		 */
		public signal void failed(string heading, string message);

		/**
		 * ''Task.submit'' queued targets on the server.
		 *
		 * @param count number of target rows created
		 * @param target_id ''task_target.id'' when ''count'' is one,
		 * otherwise ''0''
		 */
		public signal void submitted(int count, int64 target_id);

		/**
		 * ''Task.logs'' returned saved output streams.
		 *
		 * @param target_id ''task_target.id''
		 * @param stdout_text saved stdout
		 * @param stderr_text saved stderr
		 * @param stdin_text saved stdin
		 */
		public signal void logs_loaded(
			int target_id,
			string stdout_text,
			string stderr_text,
			string stdin_text
		);

		/**
		 * @param app the controller process
		 */
		public TaskTarget(Application app)
		{
			Object();
			this.app = app;
		}

		/**
		 * Item type for {@link GLib.ListModel}.
		 */
		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.SQT.TaskTarget);
		}

		/**
		 * Number of target rows in this list.
		 */
		public uint get_n_items()
		{
			return (uint) this.items.size;
		}

		/**
		 * Target row at ''position''.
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
		 * Fetch ''Task.all_targets'' and apply it to {@link items}.
		 *
		 * A call while {@link busy} is true does not send another
		 * request. {@link finish_load} sends one more after that
		 * reply when a load was skipped.
		 */
		public void load()
		{
			if (this.busy) {
				this.reload = true;
				return;
			}
			this.busy = true;
			this.epoch++;
			var epoch = this.epoch;
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Task.all_targets"
			}, (obj, res) => {
				if (epoch != this.epoch) {
					return;
				}
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.finish_load();
					this.failed("Could not list tasks", e.message);
					return;
				}
				if (response.error != null) {
					this.finish_load();
					this.failed("Could not list tasks", response.error.message);
					return;
				}
				if (response.retval.type() == GLib.Type.INVALID ||
					!response.retval.type().is_a(typeof(Gee.ArrayList))) {
					this.items = new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
					this.finish_load();
					return;
				}
				var listed = (Gee.ArrayList<Argus.Shared.SQT.TaskTarget>) response.retval.get_object();
				var live = this.app.rpc as Argus.Controller.Session;
				var speaks = live != null &&
					live.greeted.compare(Argus.VERSION, 3) >= 0;
				foreach (var row in listed) {
					if (!speaks) {
						row.agent_id_connection_status =
							Argus.Shared.ConnectionStatus.from_bool(
								row.agent_id_connected, false);
					} else if (row.agent_id_connected &&
						!row.agent_id_connection_status.is_connected()) {
						row.agent_id_connection_status =
							Argus.Shared.ConnectionStatus.from_bool(
								row.agent_id_connected, false);
					}
					row.agent_id_connected =
						row.agent_id_connection_status.is_connected();
				}
				this.items = listed;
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
		 * Search a script by ''platform'', ''app'', and ''action'', then
		 * submit a task for ''agent_ids''.
		 *
		 * @param platform target OS family
		 * @param app target tool
		 * @param action target action
		 * @param agent_ids selected ''agent.id'' values
		 * @param args script arguments, empty when the script has none
		 */
		public void run_script(
			string platform,
			string app,
			string action,
			Gee.ArrayList<int> agent_ids,
			string[] args = {}
		) {
			if (agent_ids.size < 1) {
				return;
			}
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Script.search",
				args = OLLMrpc.args("sss", platform, app, action)
			}, (obj, res) => {
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.failed("Could not find script", e.message);
					return;
				}
				if (response.error != null) {
					this.failed("Could not find script", response.error.message);
					return;
				}
				if (response.retval.type() == GLib.Type.INVALID ||
					!response.retval.type().is_a(typeof(Gee.ArrayList))) {
					this.failed("Could not find script",
						"No script found for " + platform + " " + app + " " + action);
					return;
				}
				var scripts = (Gee.ArrayList<Argus.Shared.SQT.Script>) response.retval.get_object();
				if (scripts.size == 0) {
					this.failed("Could not find script",
						"No script found for " + platform + " " + app + " " + action);
					return;
				}
				var script = scripts.get(0);
				var now = new GLib.DateTime.now_utc().to_unix();
				var ids = agent_ids.to_array();
				var stored = "";
				if (args.length > 0) {
					stored = new GLib.Variant.strv(args).print(false);
				}
				var task = new Argus.Shared.SQT.Task() {
					name = app + " " + action,
					is_script = true,
					script_id = script.id,
					scheduled = now,
					args = stored
				};
				this.submit.begin(task, ids);
			});
		}

		/**
		 * Submit a plain shell command task for ''agent_ids''.
		 *
		 * @param name task title
		 * @param command command line to run on each agent
		 * @param agent_ids target ''agent.id'' values
		 */
		public void run_command(
			string name,
			string command,
			Gee.ArrayList<int> agent_ids
		) {
			if (command.strip() == "" || agent_ids.size < 1) {
				return;
			}
			var now = new GLib.DateTime.now_utc().to_unix();
			var ids = agent_ids.to_array();
			var task = new Argus.Shared.SQT.Task() {
				name = name,
				is_script = false,
				command = command,
				script_id = 0,
				scheduled = now
			};
			this.submit.begin(task, ids);
		}

		/**
		 * Queue a prepared task without watching its output.
		 *
		 * Existing button callers observe ''submitted'' and ''failed''.
		 * A caller awaiting the request can use the result directly.
		 *
		 * @param task task to queue
		 * @param ids nonempty array of target agent IDs
		 * @return created targets, or an empty list if none were returned
		 * @throws GLib.Error if the request fails
		 */
		public async Gee.ArrayList<Argus.Shared.SQT.TaskTarget> submit(
			Argus.Shared.SQT.Task task,
			int[] ids
		) throws GLib.Error {
			var count = ids.length;
			task.peer = new OLLMrpc.Daemon();
			var live = this.app.rpc as Argus.Controller.Session;
			if (live != null) {
				task.peer = live.greeted;
			}
			var request = new OLLMrpc.Request();
			request.method = "Task.submit";
			request.args = OLLMrpc.args("oaib", task, ids, count, false);
			OLLMrpc.Response reply;
			try {
				reply = yield this.app.rpc.call(request);
				if (reply.error != null) {
					throw new GLib.IOError.FAILED(reply.error.message);
				}
			} catch (GLib.Error e) {
				this.failed("Could not queue task", e.message);
				throw e;
			}
			if (reply.retval.type() == GLib.Type.INVALID ||
				!reply.retval.type().is_a(typeof(Gee.ArrayList))) {
				this.submitted(count, 0);
				return new Gee.ArrayList<Argus.Shared.SQT.TaskTarget>();
			}
			var targets = (Gee.ArrayList<Argus.Shared.SQT.TaskTarget>) reply.retval.get_object();
			var target_id = targets.size == 1 ? targets.get(0).id : 0;
			this.submitted(targets.size, target_id);
			return targets;
		}

		/**
		 * Fetch saved stdout, stderr, and stdin logs for one target.
		 *
		 * @param target_id ''task_target.id''
		 */
		public void fetch_logs(int target_id)
		{
			if (target_id < 1) {
				return;
			}
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Task.logs",
				args = OLLMrpc.args("i", target_id)
			}, (obj, res) => {
				OLLMrpc.Response response;
				try {
					response = this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					this.failed("Could not load logs", e.message);
					return;
				}
				if (response.error != null) {
					this.failed("Could not load logs", response.error.message);
					return;
				}
				if (response.retval.type() == GLib.Type.INVALID) {
					this.logs_loaded(target_id, "", "", "");
					return;
				}
				var parts = (string[]) response.retval;
				var stdout_text = parts.length > 0 ? parts[0] : "";
				var stderr_text = parts.length > 1 ? parts[1] : "";
				var stdin_text = parts.length > 2 ? parts[2] : "";
				this.logs_loaded(target_id, stdout_text, stderr_text, stdin_text);
			});
		}

		/**
		 * Subscribe this connection to live output for an active target.
		 *
		 * @param target_id ''task_target.id''
		 */
		public void watch(int target_id)
		{
			if (target_id < 1) {
				return;
			}
			this.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Task.watch",
				args = OLLMrpc.args("i", target_id)
			}, (obj, res) => {
				try {
					this.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					GLib.debug("%s", e.message);
				}
			});
		}
	}
}
