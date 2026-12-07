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
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

[CCode (cheader_filename = "gnutls/gnutls.h")]
private extern unowned string gnutls_get_system_config_file();
[CCode (cheader_filename = "gnutls/gnutls.h")]
private extern uint gnutls_group_get_id(string name);

namespace Argus.Shared
{
	/**
	 * Configure TLS defaults for native Argus processes using GnuTLS.
	 *
	 * Call {@link prefer_hybrid} before starting the application.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.Tls.prefer_hybrid();
	 * }}}
	 */
	public class Tls
	{
		/**
		 * Prefer hybrid key exchange on the GIO GnuTLS backend when available.
		 *
		 * Call before GIO initializes TLS or starts worker threads.
		 */
		public static void prefer_hybrid()
		{
			// Respect explicit GIO and distribution/administrator policies.
			if (GLib.Environment.get_variable("G_TLS_GNUTLS_PRIORITY") != null ||
				GLib.FileUtils.test(gnutls_get_system_config_file(), GLib.FileTest.EXISTS)) {
				return;
			}

			// Earlier versions could advertise the group but fail with liboqs.
			if (GnuTLS.check_version("3.8.10") == null ||
				gnutls_group_get_id("X25519-MLKEM768") == 0) {
				return;
			}
			// GnuTLS omits unavailable groups during negotiation.
			var policy = "NORMAL:%COMPAT:-GROUP-ALL:+GROUP-X25519-MLKEM768:+GROUP-ALL";
			GnuTLS.ErrorCode error;
			GnuTLS.Priority.create(policy, out error);
			if (error == GnuTLS.ErrorCode.SUCCESS) {
				GLib.Environment.set_variable("G_TLS_GNUTLS_PRIORITY", policy, false);
			}
		}
	}
}
