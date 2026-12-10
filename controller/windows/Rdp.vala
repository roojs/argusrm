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

namespace Argus.Controller.Tab
{
	/**
	 * Placeholder remote-desktop page.
	 *
	 * The Windows controller has no FreeRDP picture. Take control
	 * still calls {@link open}, {@link toast}, and {@link forget}.
	 * This page shows the latest step.
	 */
	public class Rdp : Gtk.Box
	{
		public Argus.Controller.Window window { get; construct; }
		private Gtk.Label placeholder;
		internal Gee.HashMap<int, string> screens {
			get; set; default = new Gee.HashMap<int, string>();
		}
		internal Gee.HashSet<int> armed {
			get; set; default = new Gee.HashSet<int>();
		}

		/**
		 * @param window the window this page belongs to
		 */
		public Rdp(Argus.Controller.Window window)
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0,
				hexpand: true,
				vexpand: true,
				window: window
			);
			this.placeholder = new Gtk.Label("Remote desktop is not in this build") {
				hexpand = true,
				vexpand = true
			};
			this.append(this.placeholder);
		}

		/**
		 * Show this step on the placeholder.
		 *
		 * @param agent_id ''agent.id'' of the machine
		 * @param state the step
		 * @param attempt zero the first time, then the retry count
		 */
		public void toast(int agent_id, Argus.Rdp.State state, int attempt)
		{
			if (!this.screens.has_key(agent_id) && !this.armed.contains(agent_id)) {
				return;
			}
			this.placeholder.label = state.line(attempt);
		}

		/**
		 * Remember this machine and show its name.
		 *
		 * @param agent_id ''agent.id'' of the machine
		 * @param name tab title
		 */
		public void open(int agent_id, string name)
		{
			this.armed.add(agent_id);
			this.screens.set(agent_id, name);
			this.placeholder.label = name;
		}

		/**
		 * Drop this machine from the placeholder.
		 *
		 * @param agent_id ''agent.id'' of the machine
		 */
		public void forget(int agent_id)
		{
			this.armed.remove(agent_id);
			this.screens.unset(agent_id);
			this.placeholder.label = "Remote desktop is not in this build";
		}
	}
}
