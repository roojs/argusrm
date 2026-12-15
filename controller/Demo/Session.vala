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
	 * Local session for the sample company. No socket is opened.
	 */
	public class Session : OLLMrpc.Client.SocketSession
	{
		/**
		 * Demo database. Set by {@link Setup}.
		 */
		public SQ.Database database { get; private set; }

		/**
		 * @param database the demo database
		 */
		public Session(SQ.Database database)
		{
			base("", "", "");
			this.database = database;
		}

		/**
		 * Mark the session connected.
		 * The hello request is not sent.
		 *
		 * @param hello_request ignored
		 * @param boot ignored
		 * @return true
		 */
		public override async bool connect(
			OLLMrpc.Request hello_request,
			OLLMrpc.ClientBoot? boot = null
		) {
			this.connected = true;
			return true;
		}

		/**
		 * Answer a sample call. A method with no local data returns an empty ok.
		 *
		 * @param request the controller call
		 * @return the local reply
		 */
		public override async OLLMrpc.Response call(
			OLLMrpc.Request request
		) throws GLib.Error {
			GLib.Idle.add(() => {
				this.call.callback();
				return GLib.Source.REMOVE;
			});
			yield;
			if (!this.connected) {
				throw new OLLMrpc.RpcErrorCode.NOT_CONNECTED(
					"The demo is disconnected.");
			}
			var rows = new Rows(this.database);
			switch (request.method) {
				case "Agent.list":
					return rows.agents(request);

				case "SystemInfo.list":
					return rows.system_info(request);

				case "DebPackages.list":
					return rows.deb_packages(request);

				case "Programs.list":
					return rows.programs(request);

				case "MonitorCheck.issues":
					return rows.issues();

				case "MonitorCheck.list":
					return rows.checks(request);

				case "MonitorCheck.enable":
					return rows.enable(request);

				case "Task.list":
					return rows.tasks();

				case "Task.all_targets":
					return rows.targets();

				case "Distributable.list":
					return rows.distributables();

				case "Distributable.archive":
					return rows.archive_distributable(request);

				case "ScriptRepository.list":
					return rows.repositories();

				case "ScriptRepository.clone":
					return rows.clone_repository(request);

				case "ScriptRepository.pull":
					return rows.pull_repository(request);

				case "ScriptRepository.remove":
					return rows.remove_repository(request);

				case "Script.search":
					return rows.scripts(request);

				case "Script.resolutions":
					return rows.resolutions(request);

				case "Users.list":
					return rows.users(request);

				case "Groups.list":
					return rows.groups(request);

				case "Mounts.list":
					return rows.mounts(request);

				case "InterfaceAddresses.list":
					return rows.addresses(request);

				case "RpmPackages.list":
					return rows.rpm_packages(request);

				case "Programs.machines":
					return rows.program_machines(request);

				case "MonitorSummary.list":
					return rows.monitor_summary();

				case "OsVersion.list":
					return rows.os_version(request);

				case "OsReleases.list":
					return rows.os_releases(request);

				case "Uptime.list":
					return rows.uptime(request);

				case "CpuInfo.list":
					return rows.cpu_info(request);

				case "Distributable.begin":
					return rows.begin_distributable(request);

				case "Distributable.chunk":
					return rows.chunk_distributable(request);

				case "Distributable.complete":
					return rows.complete_distributable(request);

				case "Distributable.cancel":
					return rows.cancel_distributable(request);

				case "PackageMachine.machines":
					return rows.package_machines(request);

				case "DistributeMachine.machines":
					return rows.distribute_machines(request);

				case "AptDepends.removed":
					return rows.apt_depends(request);

				case "ProgramMatrix.matrix":
					return rows.program_matrix();

				case "MachineSheet.sheet":
					return rows.machine_sheet();

				case "ProgramClass.classify":
					return rows.classify(request);

				case "MonitorSummary.assets":
					return rows.monitor_assets(request);

				case "MonitorService.save":
					return rows.save_service(request);

				case "MonitorService.machine":
					return rows.save_machine_service(request);

				case "MonitorResolution.save":
					return rows.save_resolutions(request);

				case "MonitorCheck.check":
					var reply = rows.recheck(request);
					var states = rows.rechecked;
					if (states.size > 0) {
						GLib.Timeout.add_seconds(2, () => {
							foreach (var state in states) {
								this.notification(new OLLMrpc.Notification() {
									method = "controller.monitor_checked",
									args = OLLMrpc.args("o", state)
								});
							}
							return GLib.Source.REMOVE;
						});
					}
					return reply;

				case "Task.submit":
					return rows.submit_task(request);

				case "Task.create":
					return rows.create_task(request);

				case "Task.target":
					return rows.target_task(request);

				case "Task.approve":
					return rows.approve_task(request);

				case "Task.logs":
					return rows.task_logs(request);

				case "Task.watch":
					return rows.watch_task(request);

				case "Agent.remove":
					return rows.remove_agent(request);

				case "Offering.has_argusrm_dns":
					return rows.offering_dns();

				case "Offering.is_bulk_open":
					return rows.offering_bulk();

				case "Offering.open":
					return rows.offering_open();

				case "Offering.accept":
					return rows.none();

				case "Offering.reject":
					return rows.none();

				case "Offering.close":
					return rows.none();

				case "Relay.start":
					return rows.relay();

				case "Relay.join":
					return rows.relay();

				case "Relay.view":
					return rows.relay();

				case "Relay.write":
					return rows.relay();

				case "Relay.stop":
					return rows.relay();

				default:
					return rows.none();
			}
		}

		/**
		 * Drop the local connected flag.
		 */
		public override void disconnect()
		{
			this.connected = false;
		}
	}
}
