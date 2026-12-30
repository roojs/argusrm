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

namespace Argus.Controller.Store
{
	/**
	 * Key-value rows for the per-machine General detail tab.
	 *
	 * A {@link GLib.ListModel} of {@link KeyValue}. {@link load} fetches
	 * ''MachineGeneral.detail'' when the server is 0.1.157 or newer,
	 * otherwise ''SystemInfo.list'', ''OsVersion.list'',
	 * ''OsReleases.list'', ''CpuInfo.list'', ''Uptime.list'', and
	 * ''Agent.list'' for one ''agent_id''. Replaces {@link items} from
	 * ''machine_general.csv''.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.MachineGeneral(app);
	 * store.load.begin(1);
	 * }}}
	 */
	public class MachineGeneral : KeyValue
	{
		public Application app;
		private Gee.ArrayList<KeyValueData> built {
			get; set; default = new Gee.ArrayList<KeyValueData>();
		}
		private int epoch = 0;
		public int loaded_agent { get; private set; default = -1; }
		public bool desktop { get; private set; default = false; }
		public string hostname { get; private set; default = ""; }

		/**
		 * True while subquery RPC calls are in flight.
		 */
		public bool busy { get; private set; default = false; }

		/**
		 * One of the subquery calls failed.
		 *
		 * @param heading short title for the notice
		 * @param message server or transport text
		 */
		public signal void failed(string heading, string message);

		/**
		 * @param app the controller process
		 */
		public MachineGeneral(Application app)
		{
			base("machine_general", true);
			this.app = app;
		}

		/**
		 * Fetch General tab slices for ''agent_id'' and replace
		 * {@link items} using ''machine_general.csv''.
		 *
		 * @param agent_id selected machine agent id
		 */
		public async void load_agent(int agent_id)
		{
			if (this.busy && agent_id == this.loaded_agent) {
				return;
			}
			this.busy = true;
			if (agent_id != this.loaded_agent) {
				this.desktop = false;
				this.hostname = "";
				this.clear();
			}
			this.loaded_agent = agent_id;
			this.epoch++;
			this.built = new Gee.ArrayList<KeyValueData>();
			if (!yield this.load_detail(agent_id)) {
				return;
			}
			this.load(this.built);
			this.busy = false;
		}

		/**
		 * ''MachineGeneral.detail'' and append {@link KeyValue} rows.
		 *
		 * @param agent_id selected machine agent id
		 * @return false when superseded or failed
		 */
		private async bool load_detail(int agent_id)
		{
			var epoch = this.epoch;
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(new OLLMrpc.Request() {
					method = "MachineGeneral.detail",
					args = OLLMrpc.args("i", agent_id)
				});
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not load MachineGeneral.detail", e.message);
					}
				}
				return false;
			}
			if (epoch != this.epoch) {
				return false;
			}
			if (response.error != null) {
				this.busy = false;
				this.failed("Could not load MachineGeneral.detail", response.error.message);
				return false;
			}
			var detail = (Argus.Shared.SQV.MachineGeneralDetail) response.retval.get_object();
			if (detail.system_info.agent_id > 0) {
				this.append_section("system_info", detail.system_info);
			}
			if (detail.agent.id > 0) {
				this.append_section("agent", detail.agent);
			}
			if (detail.os_version.agent_id > 0) {
				this.append_section("os_version", detail.os_version);
			}
			if (detail.os_releases.id > 0) {
				this.append_section("os_releases", detail.os_releases);
			}
			if (detail.uptime.agent_id > 0) {
				this.append_section("uptime", detail.uptime);
			}
			this.append_cpus(detail.cpus);
			return true;
		}

		/**
		 * Append matching {@link KeyValueData} rows from {@link cols} onto
		 * {@link built} for one stored object.
		 *
		 * @param source section key matching {@link ColumnSchema.source}
		 * @param row stored slice
		 */
		private void append_section(string source, GLib.Object row)
		{
			if (source == "os_version") {
				var version = (Argus.Shared.OSQuery.OsVersion) row;
				this.desktop = version.platform == "windows";
			}
			if (source == "system_info") {
				var info = (Argus.Shared.OSQuery.SystemInfo) row;
				this.hostname = info.hostname;
				if (this.hostname == "") {
					this.hostname = info.computer_name;
				}
			}
			if (source == "agent") {
				var agent = (Argus.Shared.Agent) row;
				if (agent.connected && !agent.connection_status.is_connected()) {
					agent.connection_status = Argus.Shared.ConnectionStatus.from_bool(
						agent.connected, false);
				}
				agent.connected = agent.connection_status.is_connected();
			}
			foreach (var col in this.cols) {
				if (!col.visible || col.source != source) {
					continue;
				}
				var entry = col.display_value(row);
				if (source == "agent" && col.name == "display-connected") {
					var live = this.app.rpc as Argus.Controller.Session;
					var version = "";
					if (live != null && live.hello != null && live.hello.version != null) {
						version = live.hello.version;
					}
					if (version == "") {
						entry.val = "?";
						entry.tooltip = "This server version does not report connection";
					}
				}
				this.built.add(entry);
			}
		}

		/**
		 * Append one expander block per processor onto {@link built}.
		 *
		 * @param rows stored ''cpu_info'' rows
		 */
		private void append_cpus(Gee.ArrayList<GLib.Object> rows)
		{
			if (rows.size == 0) {
				return;
			}
			for (var i = 0; i < rows.size; i++) {
				var row = rows.get(i);
				var title = "CPU";
				if (rows.size > 1) {
					title = @"CPU $(i + 1)";
				}
				this.built.add(new KeyValueData() {
					key = title,
					expander = true,
					expanded = true
				});
				foreach (var col in this.cols) {
					if (!col.visible || col.source != "cpu_info") {
						continue;
					}
					this.built.add(col.display_value(row));
				}
			}
		}

		/**
		 * Ask the server to start this machine's desktop stream.
		 *
		 * Phase 5's screen button calls this on touch and hold.
		 * The caller opens the desktop page only when this returns
		 * true. ''relay.ready'' is the later notice that the stream
		 * is up.
		 *
		 * @return false when the server rejects the start
		 */
		public async bool start_desktop()
		{
			if (this.loaded_agent < 1) {
				this.failed("Desktop", Argus.Rdp.State.FAIL_NO_MACHINE.to_string());
				return false;
			}
			var agent_id = this.loaded_agent;
			var heading = this.hostname;
			if (heading == "") {
				heading = "Desktop";
			}
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(new OLLMrpc.Request() {
					method = "Relay.start",
					args = OLLMrpc.args("i", agent_id)
				});
			} catch (GLib.Error e) {
				GLib.debug("%s", e.message);
				this.failed(
					heading,
					Argus.Rdp.State.RETRY_SERVER_UNREACHABLE.line(1));
				return false;
			}
			if (response.error != null) {
				var state = Argus.Rdp.State.FAIL_SERVER_REFUSED;
				var attempt = 0;
				var message = response.error.message;
				if (message == Argus.Rdp.State.RETRY_MACHINE_DOWN.to_string()) {
					state = Argus.Rdp.State.RETRY_MACHINE_DOWN;
					attempt = 1;
				} else if (message == Argus.Rdp.State.FAIL_BAD_SOCKET.to_string()) {
					state = Argus.Rdp.State.FAIL_BAD_SOCKET;
				}
				GLib.debug("%s", message);
				this.failed(heading, state.line(attempt));
				return false;
			}
			return true;
		}
	}
}
