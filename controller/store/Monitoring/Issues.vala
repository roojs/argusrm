/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Store.Monitoring
{
	/**
	 * Empty model until Active Problems is implemented.
	 */
	public class Issues : GLib.Object
	{
		public GLib.ListStore rows { get; private set; default = new GLib.ListStore(typeof(Argus.Shared.SQT.MonitorState)); }
	}
}
