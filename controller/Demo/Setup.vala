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
	 * Desktop stand-in for the sample company.
	 */
	public class Setup : GLib.Object
	{
		/**
		 * Controller that owns this object.
		 */
		public Application app { get; private set; }

		/**
		 * @param app the controller process
		 */
		public Setup(Application app)
		{
			this.app = app;
		}

		/**
		 * No sample database on the desktop.
		 */
		public void prepare()
		{
		}

		/**
		 * Desktop has no sample company to open.
		 *
		 * @param bootstrap the startup dialog
		 * @return false so startup continues with registration
		 */
		public bool open_unconfigured(Dialog.Bootstrap bootstrap)
		{
			return false;
		}
	}
}
