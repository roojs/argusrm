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

/**
 * Windows-only controller helpers.
 *
 * {@link set_gio_module_dir} points GIO at the bundled TLS modules beside
 * the executable before registration TLS runs.
 */
namespace Argus.Controller.Windows
{
	internal class NamespaceDoc {}

	/**
	 * Point GIO at ''gio\\modules'' beside the installed executable.
	 *
	 * Without this, GIO loads ''GDummyTlsBackend'' and registration TLS
	 * fails with ''TLS support is not available''.
	 */
	internal void set_gio_module_dir()
	{
		var exe = Win32.g_utf8_to_utf16(string.nfill(259, ' '));
		if (Win32.GetModuleFileNameW(null, exe, 260) == 0) {
			return;
		}
		try {
			var path = exe.to_utf8();
			var slash = path.last_index_of("\\");
			if (slash > 0) {
				GLib.Environment.set_variable(
					"GIO_MODULE_DIR",
					path.substring(0, slash) + "\\gio\\modules",
					true);
			}
		} catch (GLib.ConvertError e) {
			GLib.warning("%s", e.message);
		}
	}
}