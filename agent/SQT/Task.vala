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
		 * Register the wire name ''Argus.Task'' for the agent subclass.
		 */
		public static new void rpc_register()
		{
			OLLMrpc.Bin.register("Argus.Task", typeof(Task));
		}

		/**
		 * Run this task from an ''agent.task.run'' notification.
		 *
		 * @param connection app socket already open
		 */
		public void run(OLLMrpc.Transport.TlsClient connection)
		{
			if (this.download_path == "") {
				new Argus.Agent.Command() {
					identifier = this.identifier,
					command = this.command,
					environment = this.environment,
					cwd = this.cwd
				}.run(connection);
				return;
			}
			var download = new Argus.Agent.Download();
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
#if WINDOWS
			if (download.path.has_suffix(".msi")) {
				new Argus.Agent.Command() {
					identifier = this.identifier,
					command = "msiexec.exe /i \"" + download.path + "\" /qn",
					environment = this.environment,
					cwd = this.cwd
				}.run(connection);
				return;
			}
#endif
			new Argus.Agent.Command() {
				identifier = this.identifier,
				command = "\"" + download.path + "\" " + this.command,
				environment = this.environment,
				cwd = this.cwd
			}.run(connection);
		}
	}
}