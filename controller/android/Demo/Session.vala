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
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA
 * 02110-1301  USA
 */

namespace Argus.Controller.Demo
{
	/**
	 * Local session for the sample company. No socket is opened.
	 */
	public class Session : OLLMrpc.Client.SocketSession
	{
		/**
		 * Disconnected until {@link connect}.
		 */
		public Session()
		{
			base("", "", "");
		}

		/**
		 * Mark the session connected.
		 * The hello request is not sent.
		 *
		 * @param hello_request ignored
		 * @param boot ignored
		 * @return true
		 */
		public override async bool connect(
			OLLMrpc.Request hello_request,
			OLLMrpc.ClientBoot? boot = null
		) {
			this.connected = true;
			return true;
		}

		/**
		 * No sample call is implemented yet.
		 *
		 * @param request the controller call
		 * @return nothing; unavailable methods throw
		 */
		public override async OLLMrpc.Response call(
			OLLMrpc.Request request
		) throws GLib.Error {
			GLib.Idle.add(() => {
				this.call.callback();
				return GLib.Source.REMOVE;
			});
			yield;
			if (!this.connected) {
				throw new OLLMrpc.RpcErrorCode.NOT_CONNECTED(
					"The demo is disconnected.");
			}
			throw new OLLMrpc.RpcErrorCode.METHOD_NOT_FOUND(
				"No demo handler for " + request.method);
		}

		/**
		 * Drop the local connected flag.
		 */
		public override void disconnect()
		{
			this.connected = false;
		}
	}
}
