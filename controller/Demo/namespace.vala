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

/**
 * Offline sample company.
 *
 * {@link Setup} loads the sample database.
 * {@link company} is the Companies row titled Demo Mode.
 * {@link Session} answers controller calls locally.
 * Android compiles its own {@link Setup}. Session and {@link Rows}
 * are the same on Linux, Windows, and Android.
 *
 * == Example ==
 *
 * {{{
 * app.setup = new Argus.Controller.Demo.Setup(app);
 * app.setup.prepare();
 * }}}
 */
namespace Argus.Controller.Demo
{
	/**
	 * Saved-row name for the sample company.
	 *
	 * The Companies list shows {@link Argus.Shared.SQT.Server.hostname}.
	 */
	public const string COMPANY = "demo-mode";

	/**
	 * Sample company row. It is not written to the client database.
	 *
	 * @return a server whose title is Demo Mode
	 */
	public Argus.Controller.SQT.Server company()
	{
		return new Argus.Controller.SQT.Server() {
			name = COMPANY,
			hostname = "Demo Mode"
		};
	}

	internal class NamespaceDoc {}
}
