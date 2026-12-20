/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Filters
{
	/**
	 * Machine-name search for {@link Tab.Monitoring.EditAssets}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var filter = new EditAssets() { search = "office" };
	 * var rows = new Gtk.FilterListModel(store, filter);
	 * }}}
	 */
	public class EditAssets : Gtk.Filter
	{
		public string search { get; set; default = ""; }

		construct
		{
			this.notify["search"].connect(() => {
				this.changed(Gtk.FilterChange.DIFFERENT);
			});
		}

		/**
		 * Match a machine name without regard to case.
		 *
		 * @param item a {@link Argus.Shared.SQV.MonitorAsset} row
		 * @return true for empty search or a matching machine name
		 */
		public override bool match(GLib.Object? item)
		{
			var query = this.search.strip().down();
			if (query == "") {
				return true;
			}
			var row = (Argus.Shared.SQV.MonitorAsset) item;
			return row.view_machine.down().contains(query);
		}
	}
}
