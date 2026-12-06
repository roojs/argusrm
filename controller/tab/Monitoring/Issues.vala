/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Tab.Monitoring
{
	/**
	 * Empty first tab on the Monitoring page.
	 */
	public class Issues : Gtk.Box
	{
		public Argus.Controller.Store.Monitoring.Issues store {
			get; private set; default = new Argus.Controller.Store.Monitoring.Issues();
		}
	}
}
