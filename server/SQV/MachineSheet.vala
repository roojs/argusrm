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

namespace Argus.Server.SQV
{
	/**
	 * Wide machine rows for the Machines spreadsheet.
	 *
	 * Extends {@link Argus.Shared.SQV.MachineSheet}. {@link sheet}
	 * marks {@link Argus.Shared.SQV.MachineSheet.connected} from the
	 * open app sockets. The query stays on the shared type.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.MachineSheet.rpc_register();
	 * Argus.Shared.SQV.MachineSheet.init_db(app.db);
	 * OLLMrpc.Request.register("MachineSheet",
	 *     new Argus.Server.SQV.MachineSheet.for_rpc(app));
	 * }}}
	 */
	public class MachineSheet : Argus.Shared.SQV.MachineSheet
	{
		/**
		 * Server that owns the open app sockets.
		 */
		public Application app { get; private set; }

		/**
		 * Handler singleton.
		 *
		 * @param app the running server
		 */
		public MachineSheet.for_rpc(Application app)
		{
			Object();
			this.app = app;
		}

		/**
		 * Every stored machine, with the live connection flag.
		 *
		 * A controller calls this. {@link Argus.Shared.SQV.MachineSheet.connected}
		 * is true while that machine's app socket is open. A caller
		 * that is not a controller is refused.
		 *
		 * @param request inbound RPC from a controller
		 */
		public override void sheet(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var rows = this.load();
			foreach (var row in rows) {
				var open = this.app.ssl_listen.by_id.get((int) row.agent_id);
				row.connected = open != null && open.running;
			}
			var response = new OLLMrpc.Response() {
				msg = "ok"
			};
			if (rows.size > 0) {
				response.retval = OLLMrpc.val("o", rows);
			}
			request.reply(response);
		}
	}
}
