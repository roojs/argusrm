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
	 * General-tab SQV on the management server.
	 *
	 * Extends {@link Argus.Shared.SQV.MachineGeneral}. {@link detail}
	 * sets {@link Argus.Shared.Agent.connected} from the open app
	 * sockets after {@link Argus.Shared.SQV.MachineGeneral.load}.
	 */
	public class MachineGeneral : Argus.Shared.SQV.MachineGeneral
	{
		public Application app { get; private set; }

		public MachineGeneral.for_rpc(Application app)
		{
			Object();
			this.app = app;
		}

		public override void detail(OLLMrpc.Request request, int agent_id)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.load(agent_id);
			if (detail.agent.id > 0) {
				var tracked = this.app.connected_agents.get((int) detail.agent.id);
				if (tracked != null) {
					detail.agent.connection_status =
						tracked.connection_status.wire_status();
				} else {
					var open = this.app.ssl_listen.by_id.get((int) detail.agent.id);
					var live = open != null && open.running;
					detail.agent.connection_status =
						Argus.Shared.ConnectionStatus.from_bool(live, false);
				}
				detail.agent.connected = detail.agent.connection_status.is_connected();
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
	}
}