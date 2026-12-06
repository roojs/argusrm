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
	 * List model of the server's monitor summaries.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var services = new Argus.Controller.Store.Monitoring.Services(app);
	 * services.load.begin();
	 * }}}
	 */
	public class Services : GLib.Object, GLib.ListModel
	{
		private Application app;
		private Gee.ArrayList<Argus.Shared.SQV.MonitorSummary> rows {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQV.MonitorSummary>();
		}

		public bool busy { get; private set; default = false; }

		/**
		 * The list call failed.
		 *
		 * @param message server or transport message
		 */
		public signal void failed(string message);

		/**
		 * @param app controller process with an open server connection
		 */
		public Services(Application app)
		{
			this.app = app;
		}

		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.SQV.MonitorSummary);
		}

		public uint get_n_items()
		{
			return (uint) this.rows.size;
		}

		public GLib.Object? get_item(uint position)
		{
			if (position >= (uint) this.rows.size) {
				return null;
			}
			return this.rows.get((int) position);
		}

		/**
		 * Load the grouped grid rows without clearing them on failure.
		 */
		public async void load()
		{
			if (this.busy) {
				return;
			}
			var request = new OLLMrpc.Request() {
				method = "MonitorSummary.list"
			};
			this.busy = true;
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(request);
			} catch (GLib.Error e) {
				this.failed(e.message);
				this.busy = false;
				return;
			}
			var removed = this.get_n_items();
			this.rows.clear();
			if (response.retval.type() == GLib.Type.INVALID) {
				this.items_changed(0, removed, 0);
				this.busy = false;
				return;
			}
			this.rows = (Gee.ArrayList<Argus.Shared.SQV.MonitorSummary>) response.retval.get_object();
			this.items_changed(0, removed, this.get_n_items());
			this.busy = false;
		}
	}
}
