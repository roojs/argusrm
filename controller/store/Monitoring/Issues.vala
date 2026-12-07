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
	 * List model of current issues returned by the server.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var issues = new Issues(app);
	 * issues.load.begin();
	 * }}}
	 */
	public class Issues : GLib.Object, GLib.ListModel
	{
		private Application app;
		private Gee.ArrayList<Argus.Shared.SQT.MonitorState> rows {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
		}

		public bool busy { get; private set; default = false; }

		/**
		 * The list call failed.
		 *
		 * @param message server or transport message
		 */
		public signal void failed(string message);

		/**
		 * Create the model for the controller's server connection.
		 *
		 * @param app controller process
		 */
		public Issues(Application app)
		{
			this.app = app;
		}

		public GLib.Type get_item_type()
		{
			return typeof(Argus.Shared.SQT.MonitorState);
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
		 * Replace the issue list after a successful refresh.
		 *
		 * @param quiet suppress a toast for a background refresh
		 */
		public async void load(bool quiet = false)
		{
			if (this.busy) {
				return;
			}
			this.busy = true;
			// Avoid object initializers in async Vala methods.
			var request = new OLLMrpc.Request();
			request.method = "MonitorCheck.issues";
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(request);
			} catch (GLib.Error e) {
				this.busy = false;
				if (!quiet) {
					this.failed(e.message);
				}
				return;
			}
			var removed = this.get_n_items();
			this.rows.clear();
			if (response.retval.type() != GLib.Type.INVALID) {
				this.rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
			}
			this.items_changed(0, removed, this.get_n_items());
			this.busy = false;
		}
	}
}
