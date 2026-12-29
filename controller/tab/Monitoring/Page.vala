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
		 * Active Issues and Monitors.
		 */
		public Adw.ViewStack stack;
		/**
		 * Active Issues page, including Output and History.
		 */
		public Issues issues;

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
			this.issues = new Issues(window);
			this.stack = new Adw.ViewStack() { hexpand = true, vexpand = true };
			this.stack.add_titled_with_icon(this.issues, "issues", "Active Issues",
				"dialog-warning-symbolic");
			this.stack.add_titled_with_icon(new Services(window), "services", "Monitors",
				"argus-monitors-symbolic");
			this.append(new Adw.ViewSwitcher() {
				stack = this.stack,
				policy = Adw.ViewSwitcherPolicy.WIDE,
				hexpand = true,
				margin_start = 12,
				margin_end = 12,
				margin_top = 6,
				margin_bottom = 4
			});
			this.append(this.stack);
		}

		/**
		 * Open Active Issues with one status selected.
		 *
		 * @param status ''WARNING'' or ''CRITICAL''
		 */
		public void show_issues(Argus.Shared.Monitoring.CheckStatus status)
		{
			this.stack.visible_child_name = "issues";
			this.issues.show_status(status);
		}
	}
}
