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
	 * Monitoring page with {@link Issues} and {@link Services} tabs.
	 *
	 * == Example ==
	 *
	 * {{{
	 * pages.add_named(new Argus.Controller.Tab.Monitoring.Page(window),
	 *     "monitoring");
	 * }}}
	 */
	public class Page : Gtk.Box
	{
		/**
		 * Put the tab switcher above the page content.
		 *
		 * @param window desktop controller window
		 */
		public Page(Argus.Controller.Window window)
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0
			);
			var pages = new Adw.ViewStack() { hexpand = true, vexpand = true };
			pages.add_titled_with_icon(new Issues(window), "issues", "Active Issues",
				"dialog-warning-symbolic");
			pages.add_titled_with_icon(new Services(window), "services", "Monitors",
				"utilities-system-monitor-symbolic");
			this.append(new Adw.ViewSwitcher() {
				stack = pages,
				policy = Adw.ViewSwitcherPolicy.WIDE,
				hexpand = true,
				margin_start = 12,
				margin_end = 12,
				margin_top = 6,
				margin_bottom = 4
			});
			this.append(pages);
		}
	}
}
