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
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA
 * 02110-1301  USA
 */

namespace Argus.Controller.Demo
{
	/**
	 * Sample company for an Android controller
	 * with no saved server.
	 */
	public class Setup : GLib.Object
	{
		/**
		 * Controller that owns this object.
		 */
		public Application app { get; private set; }
		/**
		 * Sample database, or null before {@link prepare}.
		 */
		public SQ.Database database { get; private set; }
		/**
		 * Tab key to open after Demo Mode opens the window.
		 *
		 * Empty leaves the first place.
		 */
		public string open_after = "";
		/**
		 * Monitoring status when {@link open_after} is ''monitoring''.
		 */
		public Argus.Shared.Monitoring.CheckStatus status {
			get; set; default = Argus.Shared.Monitoring.CheckStatus.CRITICAL;
		}

		/**
		 * @param app the controller process
		 */
		public Setup(Application app)
		{
			this.app = app;
		}

		/**
		 * Replace ''demo.sqlite'' and load the sample company.
		 */
		public void prepare()
		{
			var path = GLib.Path.build_filename(this.app.config_dir, "demo.sqlite");
			if (GLib.FileUtils.test(path, GLib.FileTest.EXISTS)) {
				GLib.FileUtils.unlink(path);
			}
			this.database = new SQ.Database(path, true);
			Argus.Shared.Agent.init_db(this.database);
			Argus.Shared.AgentPending.init_db(this.database);
			Argus.Shared.OsReleases.init_db(this.database);
			Argus.Shared.OSQuery.init_db(this.database);
			Argus.Shared.SQT.init_db(this.database);
			Argus.Shared.OSQuery.AptSources.init_db(this.database);
			Argus.Shared.SQV.ProgramMatrix.init_db(this.database);
			try {
				var sql = (string) GLib.resources_lookup_data(
					"/argusrm/demo-company.sql",
					GLib.ResourceLookupFlags.NONE).get_data();
				string errmsg;
				if (Sqlite.OK != this.database.db.exec(sql, null, out errmsg)) {
					GLib.warning("demo company: %s", this.database.db.errmsg());
				}
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
			}
		}

		/**
		 * Open Demo Mode when no company is saved.
		 *
		 * @param bootstrap the startup dialog
		 * @return true after the demo window is requested
		 */
		public bool open_unconfigured(Dialog.Bootstrap bootstrap)
		{
			this.open_demo(bootstrap);
			return true;
		}

		/**
		 * Open {@link company} on a local session.
		 *
		 * The Android window is reused. ''bootstrap'' is closed
		 * after the window is showing the sample company.
		 *
		 * @param bootstrap startup dialog to close, or null
		 */
		public void open_demo(Dialog.Bootstrap? bootstrap = null)
		{
			this.prepare();
			var server = company();
			var session = new Session(this.database);
			var hello = new OLLMrpc.Request() {
				method = "RPC-Daemon.hello"
			};
			session.connect.begin(hello, null, (obj, res) => {
				session.connect.end(res);
				if (this.app.running_window && this.app.rpc != null) {
					var old = this.app.rpc as Argus.Controller.Session;
					if (old != null) {
						old.watching = false;
					}
					this.app.rpc.disconnect();
				}
				this.app.rpc = session;
				this.app.running_window = true;
				this.app.window.open(server, "");
				if (this.open_after != "") {
					this.app.window.tabs.select_key(this.open_after);
					if (this.open_after == "monitoring") {
						this.app.window.monitoring_page.show_issues(this.status);
					}
					if (this.open_after == "registration") {
						this.app.window.tabs.select_registration();
						this.app.window.register_page.focus_pending();
					}
					this.open_after = "";
				}
				if (bootstrap != null) {
					bootstrap.request_close();
				}
			});
		}
	}
}
