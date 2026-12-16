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

namespace Argus.Controller
{
	/**
	 * Android controller application.
	 *
	 * Same public surface as desktop {@link Application} so shared
	 * tabs and dialogs compile unchanged. Waits for Android
	 * {@link GLib.Application.activate} from ''ToplevelActivity'',
	 * configures the Adwaita icon theme and CSS, presents {@link Window},
	 * and opens {@link Dialog.Bootstrap}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var app = new Argus.Controller.Application();
	 * return app.run(args);
	 * }}}
	 */
	public class Application : Adw.Application
	{
		public static string agent = "";
		public static string command = "";
		public OLLMrpc.Client.SocketSession rpc { get; set; }
		/**
		 * Server response from the last hello.
		 */
		public OLLMrpc.Daemon server_response { get; set; default = new OLLMrpc.Daemon(); }

		/**
		 * Local ''server.sqlite'' for this process.
		 */
		public SQ.Database client_db { get; private set; }
		/**
		 * Sample company. The desktop object does not open one.
		 */
		public Demo.Setup setup { get; private set; }
		public string config_dir { get; private set; }

		/**
		 * Server data for a table changed (relay from ''event.osquery'').
		 *
		 * @param table server class name (notification action)
		 * @param agent_id host that posted the change
		 */
		public signal void db_changed(string table, int agent_id);
		/**
		 * Script rows for a library were replaced.
		 *
		 * Clone, pull, and remove emit this after the server
		 * reply. The Scripts page reloads.
		 */
		public signal void scripts_changed();

		/**
		 * Main window opened after a connection answers.
		 */
		public Window window { get; set; }
		/**
		 * True while {@link Window} is on screen.
		 */
		public bool running_window = false;

		private static bool debug_on;
		private static bool debug_critical_enabled;
		private static GLib.FileStream? debug_log_file;
		private static bool debug_log_in_progress;

		private static void debug_log(string? domain, GLib.LogLevelFlags level, string message)
		{
			if (debug_log_in_progress) {
				return;
			}
			var timestamp = (new GLib.DateTime.now_local()).format("%H:%M:%S.%f");
			var shown_domain = domain == null ? "" : domain;
			var show = debug_on || (level & GLib.LogLevelFlags.LEVEL_CRITICAL) != 0;
			if (show) {
				GLib.stderr.printf(timestamp + ": " + level.to_string() + " : " +
					shown_domain + " : " + message + "\n");
			}
			if ((level & GLib.LogLevelFlags.LEVEL_CRITICAL) != 0 && debug_critical_enabled) {
				GLib.error("Critical warning: [%s] %s", shown_domain, message);
			}
			debug_log_in_progress = true;
			if (debug_log_file == null) {
				/* XDG_DATA_HOME is external files/share. Native mkdir does not
				 * create a new directory there. XDG_DATA_DIRS is internal
				 * files/share; the platform cache dir is its grandparent's cache/. */
				var internal_share = GLib.Environment.get_system_data_dirs()[0];
				var internal_files = GLib.Path.get_dirname(internal_share);
				var log_dir = GLib.Path.build_filename(
					GLib.Path.get_dirname(internal_files), "cache", "argusrm");
				var log_file_path = GLib.Path.build_filename(log_dir, "controller.log");
				if (GLib.DirUtils.create_with_parents(log_dir, 0700) != 0) {
					GLib.printerr("ERROR: FAILED TO CREATE DEBUG LOG DIR: %s (%d)\n",
						log_dir, GLib.errno);
				}
				debug_log_file = GLib.FileStream.open(log_file_path, "w");
				if (debug_log_file == null) {
					GLib.printerr("ERROR: FAILED TO OPEN DEBUG LOG FILE: %s (%d)\n",
						log_file_path, GLib.errno);
					debug_log_in_progress = false;
					return;
				}
			}
			debug_log_file.puts(timestamp + ": " + level.to_string() + " : " + message + "\n");
			debug_log_file.flush();
			debug_log_in_progress = false;
		}

		/**
		 * Create the Android controller application and wire activate.
		 */
		public Application()
		{
			Object(
				application_id: "org.roojs.ArgusController",
				flags: GLib.ApplicationFlags.DEFAULT_FLAGS
			);
			/* no_backup/ sits beside files/. The asset refresh deletes
			 * files/ and Android backup skips no_backup/. Native mkdir
			 * does not create directories on the external files tree. */
			var internal_share = GLib.Environment.get_system_data_dirs()[0];
			var internal_files = GLib.Path.get_dirname(internal_share);
			var package_data = GLib.Path.get_dirname(internal_files);
			this.config_dir = GLib.Path.build_filename(
				package_data, "no_backup", "argusrm");
			GLib.Log.set_default_handler((dom, lvl, msg) => {
				Application.debug_log(dom, lvl, msg);
			});
			GLib.message("controller starting");
			this.shutdown.connect(() => {
				if (this.client_db != null) {
					this.client_db.backup_real();
				}
			});
			this.activate.connect(() => {
				this.setup = new Demo.Setup(this);
				if (GLib.DirUtils.create_with_parents(this.config_dir, 0700) != 0) {
					GLib.warning("Could not create the configuration directory");
				} else {
					var certs = GLib.Path.build_filename(this.config_dir, "certs");
					if (GLib.DirUtils.create_with_parents(certs, 0700) != 0) {
						GLib.warning("Could not create the certificate directory");
					}
					var path = GLib.Path.build_filename(this.config_dir, "server.sqlite");
					this.client_db = new SQ.Database(path, true);
					Argus.Shared.SQT.Server.init_db(this.client_db);
					this.setup.prepare();
				}
				OLLMrpc.rpc_register();
				OLLMrpc.Daemon.rpc_register();
				Argus.Shared.Agent.rpc_register();
				Argus.Shared.OSQuery.rpc_register();
				Argus.Shared.OsReleases.rpc_register();
				Argus.Shared.SQT.rpc_register();
				Argus.Shared.SQV.rpc_register();
				Argus.Controller.Command.rpc_register();
				GLib.debug("controller activate config_dir=%s", this.config_dir);
				Gtk.Settings.get_default().gtk_icon_theme_name = "Adwaita";
				var screen = Gdk.Display.get_default();
				if (screen != null) {
					var css = new Gtk.CssProvider();
					css.load_from_resource("/argusrm/style.css");
					Gtk.StyleContext.add_provider_for_display(
						screen, css, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
					Gtk.IconTheme.get_for_display(screen).add_resource_path("/argusrm/icons");
				}
				Gtk.Window.set_default_icon_name("org.roojs.ArgusController");
				new Argus.Shared.Register() {
					data_dir = this.config_dir,
				}.certificate();
				this.window = new Window(this);
				this.window.present();
				new Dialog.Bootstrap(this, "", this.window);
			});
		}
	}
}