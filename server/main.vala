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

namespace Argus.Server
{
	int main(string[] args)
	{
		Argus.Shared.Tls.prefer_hybrid();
		foreach (var arg in args) {
			switch (arg) {
				case "--help":
				case "-h":
				case "--give-me-a-certificate":
				case "--foreground":
					var app = new Application();
					return app.run(args);
				case "--restart":
					return new Argus.Shared.Restart().systemctl();
				default:
					break;
			}
		}
		return Application.fork(args);
	}
}
