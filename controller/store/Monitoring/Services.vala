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
		 * Load the grouped grid rows.
		 *
		 * A failed call leaves the rows already showing. A later
		 * success keeps each check that is still listed, writes the
		 * new counts and defaults onto that same row, and inserts
		 * or removes only the checks that appeared or left.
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
				this.busy = false;
				if (this.app.rpc.connected) {
					this.failed(e.message);
				}
				return;
			}
			var snapshot = new Gee.ArrayList<Argus.Shared.SQV.MonitorSummary>();
			if (response.retval.type() != GLib.Type.INVALID) {
				snapshot = (Gee.ArrayList<Argus.Shared.SQV.MonitorSummary>) response.retval.get_object();
			}
			if (this.rows.size == 0) {
				this.rows = snapshot;
				this.items_changed(0, 0, this.get_n_items());
				this.busy = false;
				return;
			}
			var by_name = new Gee.HashMap<string, Argus.Shared.SQV.MonitorSummary>();
			foreach (var row in this.rows) {
				by_name.set(row.check_name, row);
			}
			var seen = new Gee.HashSet<string>();
			foreach (var incoming in snapshot) {
				if (!by_name.has_key(incoming.check_name)) {
					continue;
				}
				seen.add(incoming.check_name);
				var row = by_name.get(incoming.check_name);
				var changed = row.machine_count != incoming.machine_count ||
					row.enabled_count != incoming.enabled_count ||
					row.service_description != incoming.service_description ||
					row.settings.id != incoming.settings.id ||
					row.settings.enabled != incoming.settings.enabled ||
					row.settings.check_interval_sec != incoming.settings.check_interval_sec;
				if (!changed) {
					row.machine_count = incoming.machine_count;
					row.enabled_count = incoming.enabled_count;
					row.service_description = incoming.service_description;
					row.settings.copy_from(incoming.settings, new string[0]);
					continue;
				}
				var index = this.rows.index_of(row);
				this.rows.set(index, incoming);
				this.items_changed((uint) index, 1, 1);
			}
			for (var i = this.rows.size - 1; i >= 0; i--) {
				if (seen.contains(this.rows.get(i).check_name)) {
					continue;
				}
				this.rows.remove_at(i);
				this.items_changed((uint) i, 1, 0);
			}
			foreach (var incoming in snapshot) {
				if (seen.contains(incoming.check_name)) {
					continue;
				}
				var place = 0;
				while (place < this.rows.size &&
					this.rows.get(place).check_name.ascii_casecmp(incoming.check_name) < 0) {
					place++;
				}
				this.rows.insert(place, incoming);
				this.items_changed((uint) place, 0, 1);
			}
			this.busy = false;
		}
	}
}
