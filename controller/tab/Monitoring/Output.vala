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
	 * Output detail for the selected active issue.
	 *
	 * Renders {@link store} (''monitor_issue.csv'') as flat aligned
	 * key-value rows. Status output wraps so the full plugin text stays
	 * in the pane.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var output = new Argus.Controller.Tab.Monitoring.Output();
	 * output.store.load_object(issue);
	 * }}}
	 */
	public class Output : Argus.Controller.Tab.Base
	{
		/**
		 * Store backing this view.
		 */
		public Argus.Controller.Store.KeyValue store { get; private set; }

		/**
		 * Build the key-value list.
		 */
		public Output()
		{
			base("");
			this.store = new Argus.Controller.Store.KeyValue("monitor_issue");
			this.store.items_changed.connect(() => {
				this.fill_detail(this.store);
			});
			this.content.append(this.detail_scroll);
		}
	}
}
