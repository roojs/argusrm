/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Agent.SQT
{
	/**
	 * Windows {@link Argus.Shared.SQT.Task}.
	 *
	 * The wire name is ''Argus.Task''. {@link run} returns to the
	 * notification. The main loop then downloads when
	 * ''download_path'' is set, sends that line on the app socket,
	 * and calls {@link Argus.Agent.Command.run}.
	 */
	public class Task : Argus.Shared.SQT.Task
	{
		/**
		 * Register the wire name ''Argus.Task'' for this subclass.
		 *
		 * {@link Argus.Shared.SQT.rpc_register} already mapped that
		 * name to the shared row. Drop that entry, then map the name
		 * to this class so a received task is this class.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.alias_to_gtype.unset("Argus.Task");
			OLLMrpc.Bin.register("Argus.Task", typeof(Task));
		}

		/**
		 * Download when needed, then start the installer.
		 *
		 * Returns before it uses the app socket. The notification
		 * still holds that socket. The main loop writes
		 * ''Download started'', ''Download ended'', or
		 * ''Already downloaded'', then calls
		 * {@link Argus.Agent.Command.run} as LocalSystem. An ''.msi''
		 * is ''msiexec /i /qn''. Anything else runs as the downloaded
		 * file plus {@link command}. No download starts
		 * {@link command} as given.
		 *
		 * @param connection app socket already open
		 */
		public void run(OLLMrpc.Transport.TlsClient connection)
		{
			GLib.Idle.add(() => {
				var script_args = new string[] {};
				if (this.args != "") {
					try {
						script_args = GLib.Variant.parse(
							new GLib.VariantType("as"), this.args).get_strv();
					} catch (GLib.Error e) {
						script_args = {};
					}
				}
				if (this.download_path == "") {
					new Argus.Agent.Command() {
						identifier = this.identifier,
						command = this.command,
						environment = this.environment,
						cwd = this.cwd
					}.run(connection, script_args);
					return false;
				}
				var download = new Argus.Agent.Download();
				download.progress.connect((line) => {
					Argus.Agent.Command.send_lock.lock();
					try {
						connection.call(new OLLMrpc.Request() {
							method = "Command.stdout",
							args = OLLMrpc.args("is", this.identifier, line)
						});
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
					Argus.Agent.Command.send_lock.unlock();
				});
				if (download.fetch(this.download_path) != 0) {
					Argus.Agent.Command.send_lock.lock();
					try {
						connection.call(new OLLMrpc.Request() {
							method = "Command.stderr",
							args = OLLMrpc.args("is", this.identifier,
								"could not download the installer\n")
						});
						connection.call(new OLLMrpc.Request() {
							method = "Command.ended",
							args = OLLMrpc.args("ii", this.identifier, 127)
						});
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
					}
					Argus.Agent.Command.send_lock.unlock();
					return false;
				}
				var installer = "\"" + download.path + "\" " + this.command;
				if (download.path.has_suffix(".msi")) {
					installer = "msiexec.exe /i \"" + download.path + "\" /qn";
				}
				new Argus.Agent.Command() {
					identifier = this.identifier,
					command = installer,
					environment = this.environment,
					cwd = this.cwd,
					service = true
				}.run(connection, script_args);
				return false;
			});
		}
	}
}
