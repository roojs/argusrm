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

namespace Argus.Server.Git
{
	[CCode (cheader_filename = "git2/trace.h", has_target = false)]
	private delegate void git_trace_cb([CCode (type = "git_trace_level_t")] int level, string message);

	[CCode (cname = "git_trace_set", cheader_filename = "git2/trace.h")]
	private extern int git_trace_set(int level, git_trace_cb? cb);

	/**
	 * Credentials for {@link Ggit.Repository.clone} and fetch.
	 *
	 * Username and password become {@link Ggit.CredPlaintext}. A
	 * key file is used through ''GIT_SSH_COMMAND''. Checkout HTTP
	 * requests and responses are written to the server log. An
	 * Authorization header is hidden. A second password challenge
	 * fails as a wrong password.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var callbacks = new Argus.Server.Git.Callbacks() {
	 *     username = row.username,
	 *     password = row.password
	 * };
	 * fetch.set_remote_callbacks(callbacks);
	 * }}}
	 */
	public class Callbacks : Ggit.RemoteCallbacks
	{
		public string username { get; set; default = ""; }
		public string password { get; set; default = ""; }
		/**
		 * True after a password was sent for this checkout.
		 */
		private bool answered = false;

		public Callbacks()
		{
			Object();
			// GIT_TRACE_TRACE: status, headers, and body text.
			if (git_trace_set(6, Callbacks.trace) != 0) {
				GLib.warning("could not trace checkout");
			}
		}

		/**
		 * Write one libgit2 trace line to the server log.
		 *
		 * HTTP requests and responses are kept. An Authorization
		 * header is replaced. A body that is not text is skipped.
		 *
		 * @param level libgit2 trace level
		 * @param message trace text from libgit2
		 */
		private static void trace(int level, string message)
		{
			if (!message.has_prefix("Received:") &&
				!message.has_prefix("Sending ") &&
				!message.has_prefix("Connecting ")) {
				return;
			}
			if (!message.validate()) {
				return;
			}
			var text = message;
			var auth = text.index_of("Authorization:");
			if (auth >= 0) {
				var end = text.index_of_char('\n', auth);
				if (end < 0) {
					end = text.length;
				}
				text = text.substring(0, auth) + "Authorization: (hidden)" +
					text.substring(end);
			}
			if (text.length > 2000) {
				text = text.substring(0, 2000);
			}
			GLib.debug("%d %s", level, text);
		}

		protected override Ggit.Cred? credentials(string url, string? username_from_url, Ggit.Credtype allowed_types) throws GLib.Error 
		{
			GLib.debug("credentials for %s (%s)", url, allowed_types.to_string());
			var user = this.username;
			if (user == "" && username_from_url != null) {
				user = username_from_url;
			}
			if (this.password != "" && (allowed_types & Ggit.Credtype.USERPASS_PLAINTEXT) != 0) {
				if (this.answered) {
					throw new GLib.IOError.FAILED("wrong password");
				}
				this.answered = true;
				return new Ggit.CredPlaintext(user, this.password);
			}
			return null;
		}
	}
}
