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

namespace Argus.Server.SQT
{
	/**
	 * One live process, and the watch for a machine.
	 *
	 * The row is the process. {@link watch} and {@link report} are
	 * the calls on that same type. {@link watching} and
	 * {@link started} stay on the handler and are not written on
	 * the wire. Nothing is stored in the database.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Server.SQT.Process.rpc_register();
	 * OLLMrpc.Request.register("Process",
	 *     new Argus.Server.SQT.Process.for_rpc(app));
	 * }}}
	 */
	public class Process : GLib.Object, OLLMrpc.Bin.Serializable
	{
		/**
		 * Process id. With {@link start_time}, the live key.
		 */
		public int pid { get; set; default = 0; }

		/**
		 * Start, seconds since the epoch.
		 */
		public int start_time { get; set; default = 0; }

		/**
		 * Short process name.
		 */
		public string name { get; set; default = ""; }

		/**
		 * Executable path.
		 */
		public string path { get; set; default = ""; }

		/**
		 * Parent process id.
		 */
		public int parent { get; set; default = 0; }

		/**
		 * User id.
		 */
		public int uid { get; set; default = 0; }

		/**
		 * Process state.
		 */
		public string state { get; set; default = ""; }

		/**
		 * Resident memory, bytes.
		 */
		public int64 resident_size { get; set; default = 0; }

		/**
		 * Virtual size, bytes.
		 */
		public int64 total_size { get; set; default = 0; }

		/**
		 * Cumulative user CPU time, milliseconds.
		 */
		public int64 user_time { get; set; default = 0; }

		/**
		 * Cumulative kernel CPU time, milliseconds.
		 */
		public int64 system_time { get; set; default = 0; }

		/**
		 * Server that owns the agent sockets.
		 */
		public Application app { get; private set; }

		/**
		 * Last signal time, unix seconds, per controller id,
		 * for each watched agent.
		 */
		public Gee.HashMap<int, Gee.HashMap<int, int>> watching {
			get; set; default = new Gee.HashMap<int, Gee.HashMap<int, int>>();
		}

		/**
		 * Agents already told to start.
		 */
		public Gee.HashMap<int, bool> started {
			get; set; default = new Gee.HashMap<int, bool>();
		}

		/**
		 * Empty row for the decoder.
		 */
		public Process()
		{
			Object();
		}

		/**
		 * Handler singleton.
		 *
		 * @param app the running server
		 */
		public Process.for_rpc(Application app)
		{
			Object();
			this.app = app;
		}

		/**
		 * Leave the handler state off the wire.
		 *
		 * @param ctx active bin session
		 * @param prop property metadata
		 */
		public override void bin_write_prop(
			OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			switch (prop.name) {
				case "app":
				case "watching":
				case "started":
					return;

				default:
					break;
			}
			this.bin_default_write_prop(ctx, prop);
		}

		/**
		 * Register the row and ''Process.watch'' / ''Process.report''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register("Process", typeof(Process));
			OLLMrpc.Request.add_class(
				"Process", typeof(Process),
				"watch", "ib",
				"report", "");
		}

		/**
		 * Record that a controller is looking at one machine.
		 *
		 * A repeat with enable true refreshes that controller's
		 * time. Enable false drops it. A time older than two
		 * minutes is dropped. The first fresh watcher is sent
		 * ''agent.osquery_watch'' start. A caller that is not a
		 * controller is refused.
		 *
		 * @param request inbound RPC from a controller
		 * @param agent_id machine being watched
		 * @param enable true while the view is open
		 */
		public void watch(OLLMrpc.Request request, int agent_id, bool enable)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var now = (int) (GLib.get_real_time() / 1000000);
			var caller = (Argus.Server.Net.SslConnection) request.connection;
			var controller_id = (int) caller.user.id;
			if (!this.watching.has_key(agent_id)) {
				this.watching.set(agent_id, new Gee.HashMap<int, int>());
			}
			var seen = this.watching.get(agent_id);
			if (!enable) {
				seen.unset(controller_id);
			}
			if (enable) {
				seen.set(controller_id, now);
			}
			var fresh = 0;
			var stale = new Gee.ArrayList<int>();
			foreach (var entry in seen.entries) {
				if (now - entry.value > 120) {
					stale.add(entry.key);
					continue;
				}
				fresh++;
			}
			foreach (var id in stale) {
				seen.unset(id);
			}
			if (fresh > 0 && !this.started.has_key(agent_id)) {
				var open = this.app.ssl_listen.by_id.get(agent_id);
				if (open != null) {
					open.write(new OLLMrpc.Notification() {
						method = "agent.osquery_watch",
						action = "start"
					});
					this.started.set(agent_id, true);
				}
			}
			if (fresh == 0) {
				this.started.unset(agent_id);
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok"
			});
		}

		/**
		 * Tell the calling agent whether anyone is still looking.
		 *
		 * The reply message is ''keep'' or ''stop''. A controller
		 * is refused. An agent id below one is refused.
		 *
		 * @param request inbound RPC from an agent
		 */
		public void report(OLLMrpc.Request request)
		{
			var connection = (Argus.Server.Net.SslConnection) request.connection;
			if (connection.user.is_controller || connection.user.id < 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_REQUEST("agent only")
				});
				return;
			}
			var agent_id = (int) connection.user.id;
			var now = (int) (GLib.get_real_time() / 1000000);
			var keep = false;
			if (this.watching.has_key(agent_id)) {
				foreach (var when in this.watching.get(agent_id).values) {
					if (now - when > 120) {
						continue;
					}
					keep = true;
					break;
				}
			}
			if (!keep) {
				this.started.unset(agent_id);
			}
			var response = new OLLMrpc.Response();
			response.msg = "stop";
			if (keep) {
				response.msg = "keep";
			}
			request.reply(response);
		}
	}
}
