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
	 * Wire {@link Argus.Shared.SQT.Task} on the agent: download when
	 * needed, then {@link Argus.Agent.Command.run}.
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
		 * Run this task from an ''agent.task.run'' notification.
		 *
		 * A download writes ''Download started'', ''Download ended'',
		 * or ''Already downloaded'' to this target's stdout before
		 * the installer runs.
		 *
		 * @param connection app socket already open
		 */
		public void run(OLLMrpc.Transport.TlsClient connection)
		{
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
				return;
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
				return;
			}
			new Argus.Agent.Command() {
				identifier = this.identifier,
				command = "\"" + download.path + "\" " + this.command,
				environment = this.environment,
				cwd = this.cwd
			}.run(connection, script_args);
		}
	}
}