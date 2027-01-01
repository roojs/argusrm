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
	 * Company dashboard SQV on the management server.
	 *
	 * Extends {@link Argus.Shared.SQV.Company}. Nested issue
	 * rows take the controller hello version as {@link Argus.Shared.SQT.MonitorState.peer}.
	 */
	public class Company : Argus.Shared.SQV.Company
	{
		public Application app { get; private set; }

		/**
		 * @param app running server
		 */
		public Company.for_rpc(Application app)
		{
			Object();
			this.app = app;
		}

		/**
		 * Register the reply types and the company reads.
		 */
		public static new void rpc_register()
		{
			Argus.Shared.SQV.Company.rpc_register();
		}

		/**
		 * Company dashboard slices for this controller.
		 *
		 * @param request inbound RPC from a controller
		 */
		public override void load(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.fill();
			var heard = new OLLMrpc.Daemon() {
				version = request.connection.cert_fingerprint == "" ?
					Argus.VERSION : Argus.Shared.Agent.user(request).version
			};
			foreach (var row in detail.critical) {
				row.peer = heard;
			}
			foreach (var row in detail.warnings) {
				row.peer = heard;
			}
			detail.bulk_on = this.app.offering.pending && !this.app.offering.polling;
			detail.auto_accept = this.app.offering.auto_accept;
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}

		/**
		 * Critical and warning rows for this controller.
		 *
		 * @param request inbound RPC from a controller
		 */
		public override void issues(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.fill_issues();
			var heard = new OLLMrpc.Daemon() {
				version = request.connection.cert_fingerprint == "" ?
					Argus.VERSION : Argus.Shared.Agent.user(request).version
			};
			foreach (var row in detail.critical) {
				row.peer = heard;
			}
			foreach (var row in detail.warnings) {
				row.peer = heard;
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
	}
}
