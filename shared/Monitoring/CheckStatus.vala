/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Shared.Monitoring
{
	/**
	 * Check severity, using NRPE's integer codes for reported results.
	 *
	 * ''UNCHECKED'' is Argus-only: no result is available yet.
	 * ''CHECKING'' is a display state while an on-demand check runs.
	 */
	public enum CheckStatus
	{
		CHECKING = -2,
		UNCHECKED = -1,
		OK = 0,
		WARNING = 1,
		CRITICAL = 2,
		UNKNOWN = 3;

		/**
		 * Label for the displayed status.
		 *
		 * @return the status name, or an empty string for unchecked
		 */
		public unowned string label()
		{
			switch (this) {
				case CHECKING:
					return "Checking…";
				case OK:
					return "OK";
				case WARNING:
					return "Warning";
				case CRITICAL:
					return "Critical";
				case UNKNOWN:
					return "Unknown";
				default:
					return "";
			}
		}

		/**
		 * CSS class for a status dot in the controller.
		 *
		 * @return the class name, or an empty string to hide the dot
		 */
		public unowned string css_class()
		{
			switch (this) {
				case OK:
					return "status-ok";
				case WARNING:
				case UNKNOWN:
					return "status-warn";
				case CRITICAL:
					return "status-bad";
				default:
					return "";
			}
		}

		/**
		 * CSS class for a machine row on Edit Monitor Assets.
		 *
		 * Unknown and unchecked are black. The dot stays visible.
		 *
		 * @return the class name
		 */
		public unowned string asset_class()
		{
			switch (this) {
				case OK:
					return "status-ok";
				case WARNING:
					return "status-warn";
				case CRITICAL:
					return "status-bad";
				default:
					return "status-all";
			}
		}
	}
}
