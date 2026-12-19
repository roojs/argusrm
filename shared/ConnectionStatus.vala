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

namespace Argus.Shared
{
	/**
	 * Committed app-socket state on list rows.
	 *
	 * ''Agent.list'' and ''Task.all_targets'' set this on the server.
	 */
	public enum ConnectionStatus
	{
		OFFLINE,
		ONLINE,
		FLAPPING,
		PENDING_OFFLINE,
		PENDING_ONLINE,
		ANNOUNCED_FLAPPING,
		FLAPPING_OFFLINE,
		FLAPPING_ONLINE;

		/**
		 * True while grids should treat the machine as connected.
		 *
		 * ''OFFLINE''/''ONLINE'' are 0/1. Pending-offline and flapping-online
		 * still read as online (last stable side before flap).
		 */
		public bool is_connected()
		{
			return (int) this == 1 ||
				this == PENDING_OFFLINE ||
				this == FLAPPING_ONLINE;
		}

		/**
		 * True while the windy icon and flapping copy apply.
		 */
		public bool is_flapping()
		{
			return this == FLAPPING ||
				this == FLAPPING_OFFLINE ||
				this == FLAPPING_ONLINE ||
				this == ANNOUNCED_FLAPPING;
		}

		/**
		 * True during the 30 s defer before commit or flap.
		 */
		public bool is_pending()
		{
			return this == PENDING_OFFLINE || this == PENDING_ONLINE;
		}

		/**
		 * True when committed ''OFFLINE'' or ''ONLINE'' (not pending or flapping).
		 */
		public bool is_stable()
		{
			return this == OFFLINE || this == ONLINE;
		}

		/**
		 * Live socket → ''OFFLINE''/''ONLINE'' or ''PENDING_*'' only.
		 *
		 * @param live socket is up
		 * @param is_pending when true, returns pending pair; else stable pair
		 */
		public static ConnectionStatus from_bool(bool live, bool is_pending)
		{
			if (is_pending) {
				return live ? PENDING_ONLINE : PENDING_OFFLINE;
			}
			return live ? ONLINE : OFFLINE;
		}

		/**
		 * Pending → matching flapping subtype (call before overwriting status).
		 */
		public ConnectionStatus to_flapping()
		{
			return this == PENDING_OFFLINE ? FLAPPING_ONLINE : FLAPPING_OFFLINE;
		}

		/**
		 * Value sent on ''Agent.list'' / ''Task.all_targets'' wires.
		 */
		public ConnectionStatus wire_status()
		{
			switch (this) {
				case PENDING_OFFLINE:
					return ONLINE;
				case PENDING_ONLINE:
					return OFFLINE;
				case ANNOUNCED_FLAPPING:
					return FLAPPING;
				default:
					return this;
			}
		}

		/**
		 * Short text when status should override the task state column.
		 */
		public unowned string label()
		{
			switch (this) {
				case FLAPPING:
				case FLAPPING_OFFLINE:
				case FLAPPING_ONLINE:
				case ANNOUNCED_FLAPPING:
					return "Flapping";
				case OFFLINE:
				case PENDING_ONLINE:
					return "Offline";
				default:
					return "";
			}
		}

		/**
		 * Gtk icon for the register/tasks ''tick-connected'' column.
		 *
		 * Empty hides the cell. Pending states keep the last stable icon.
		 */
		public unowned string icon_name()
		{
			switch (this) {
				case ONLINE:
				case PENDING_OFFLINE:
					return "object-select-symbolic";
				case FLAPPING:
				case FLAPPING_OFFLINE:
				case FLAPPING_ONLINE:
				case ANNOUNCED_FLAPPING:
					return "weather-windy-symbolic";
				default:
					return "";
			}
		}
	}
}