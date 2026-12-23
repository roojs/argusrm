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
 * 02110-1301 USA
 */

namespace Argus.Agent.Monitoring
{
	/**
	 * Run one downloaded check at a time through the local NRPE client.
	 *
	 * The schedule keeps running while disconnected. Pending results
	 * go to the server through {@link send} when the link is available.
	 *
	 * == Example ==
	 *
	 * {{{
	 * schedule.pull();
	 * }}}
	 */
	internal class Schedule : GLib.Object
	{
		/**
		 * Downloaded services, ordered by next check time in {@link run}.
		 */
		private Gee.ArrayList<Argus.Shared.SQT.MonitorService> services {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorService>();
		}

		/**
		 * Latest unsent result for each check ID.
		 */
		private Gee.HashMap<int, Argus.Shared.SQT.MonitorState> pending_reports {
			get; set; default = new Gee.HashMap<int, Argus.Shared.SQT.MonitorState>();
		}

		private Gee.HashSet<int> requested {
			get; set; default = new Gee.HashSet<int>();
		}

		private unowned Connection connection;
		private int64 cutoff = 0;
		private uint wake_id = 0;
		private bool running = false;
		private int64 report_seq = 0;

		/**
		 * Create the schedule and give it access to the agent's RPC.
		 *
		 * @param connection the connection that owns this schedule
		 */
		internal Schedule(Connection connection)
		{
			this.connection = connection;
		}

		/**
		 * Fetch and apply schedule changes on the current connection.
		 */
		internal void pull()
		{
			var opened = this.connection.client();
			if (opened == null) {
				return;
			}
			var request = new OLLMrpc.Request() {
				method = "MonitorCheck.schedule",
				args = OLLMrpc.args("x", this.cutoff)
			};
			var response = (OLLMrpc.Response?) null;
			try {
				response = opened.call(request);
			} catch (GLib.Error e) {
				GLib.warning("Could not pull the monitoring schedule: %s", e.message);
				return;
			}
			if (response.error != null) {
				GLib.warning("Monitoring schedule was not returned: %s", response.error.message);
				return;
			}
			this.cutoff = response.args.get(0).get_int64();
			if (response.retval.type() == GLib.Type.INVALID) {
				return;
			}
			var reschedule = false;
			foreach (var row in (Gee.ArrayList<Argus.Shared.SQT.MonitorService>) response.retval.get_object()) {
				var index = 0;
				while (index < this.services.size && this.services.get(index).check_name != row.check_name) {
					index++;
				}
				if (row.enabled == 0) {
					if (index < this.services.size) {
						this.requested.remove((int) this.services.get(index).check_id);
						this.services.remove_at(index);
						reschedule = true;
					}
					continue;
				}
				if (index == this.services.size) {
					row.due_at = GLib.get_monotonic_time();
					this.services.add(row);
					reschedule = true;
					continue;
				}
				var service = this.services.get(index);
				if (service.check_id != row.check_id) {
					this.requested.remove((int) service.check_id);
					row.due_at = GLib.get_monotonic_time();
					this.services.set(index, row);
					reschedule = true;
					continue;
				}
				var previous_interval = service.check_interval_sec;
				var interval = row.check_interval_sec;
				if (service.current_state != service.hard_state) {
					previous_interval = service.retry_interval_sec;
					interval = row.retry_interval_sec;
				}
				service.copy_from(row, {});
				if (service.finished_at == 0 || interval == previous_interval) {
					continue;
				}
				service.due_at = service.finished_at + int64.min(interval,
					(int64.MAX - service.finished_at) / GLib.TimeSpan.SECOND) * GLib.TimeSpan.SECOND;
				reschedule = true;
			}
			if (!reschedule) {
				return;
			}
			if (this.wake_id != 0) {
				GLib.Source.remove(this.wake_id);
				this.wake_id = 0;
			}
			this.run.begin();
		}

		/**
		 * Queue one enabled check ahead of its scheduled time.
		 *
		 * The run that takes this request scans the local NRPE
		 * addresses again.
		 *
		 * @param id check ID for this machine from the server
		 */
		internal void check(int id)
		{
			foreach (var service in this.services) {
				if ((int) service.check_id != id) {
					continue;
				}
				this.requested.add(id);
				break;
			}
			if (!this.requested.contains(id)) {
				return;
			}
			if (this.wake_id != 0) {
				GLib.Source.remove(this.wake_id);
				this.wake_id = 0;
			}
			this.run.begin();
		}

		/**
		 * Stop checks and discard state for the old registration.
		 */
		internal void stop()
		{
			if (this.wake_id != 0) {
				GLib.Source.remove(this.wake_id);
				this.wake_id = 0;
			}
			this.services.clear();
			this.pending_reports.clear();
			this.requested.clear();
			this.cutoff = 0;
		}

		/**
		 * Take the next check from the queue, or wait until it is due.
		 */
		private async void run()
		{
			if (this.running || this.services.size == 0) {
				return;
			}
			this.services.sort((a, b) => {
				var a_requested = this.requested.contains((int) a.check_id);
				var b_requested = this.requested.contains((int) b.check_id);
				if (a_requested != b_requested) {
					return a_requested ? -1 : 1;
				}
				if (a.due_at < b.due_at) {
					return -1;
				}
				return a.due_at == b.due_at ? 0 : 1;
			});
			var service = this.services.get(0);
			if (!this.requested.contains((int) service.check_id) && service.due_at > GLib.get_monotonic_time()) {
				var wake = new GLib.TimeoutSource(0);
				wake.set_ready_time(service.due_at);
				wake.set_callback(() => {
					this.wake_id = 0;
					this.run.begin();
					return GLib.Source.REMOVE;
				});
				this.wake_id = wake.attach(null);
				return;
			}
			var requested = this.requested.remove((int) service.check_id);
			this.running = true;
			// avoid async vala ctor bug
			var client = new Client();
			client.timeout_sec = (uint) service.timeout_sec;
			client.rescan = requested;
			var status = Argus.Shared.Monitoring.CheckStatus.UNKNOWN;
			var failure = "";
			var started_at = GLib.get_monotonic_time();
			try {
				status = (Argus.Shared.Monitoring.CheckStatus) (yield client.run(service.check_name));
			} catch (GLib.Error e) {
				failure = e.message;
			}
			if (!this.services.contains(service)) {
				this.running = false;
				this.run.begin();
				return;
			}
			var attempt = (int64) 1;
			if ((int) status == service.current_state && (int) status != service.hard_state) {
				attempt = service.attempt + 1;
			}
			var state_changed = (int) status != service.current_state;
			var previous_hard_state = service.hard_state;
			service.current_state = (int) status;
			service.attempt = attempt;
			if (status == Argus.Shared.Monitoring.CheckStatus.OK || attempt >= service.max_check_attempts) {
				service.hard_state = (int) status;
			}
			service.summary = failure != "" ? failure : client.summary;
			service.perfdata = client.perfdata;
			service.finished_at = GLib.get_monotonic_time();
			var interval = service.current_state != service.hard_state ?
				service.retry_interval_sec : service.check_interval_sec;
			service.due_at = service.finished_at + int64.min(interval,
				(int64.MAX - service.finished_at) / GLib.TimeSpan.SECOND) * GLib.TimeSpan.SECOND;
			if (state_changed || previous_hard_state != service.hard_state || requested) {
				this.result_changed(service, (service.finished_at - started_at) / GLib.TimeSpan.MILLISECOND);
			}
			this.running = false;
			this.run.begin();
		}

		/**
		 * Queue a changed or manually requested result and try to send it.
		 *
		 * @param service the service whose check finished
		 * @param elapsed_ms how long the check took in milliseconds
		 */
		private void result_changed(Argus.Shared.SQT.MonitorService service, int64 elapsed_ms)
		{
			var observed = GLib.get_real_time();
			this.report_seq = int64.max(observed, this.report_seq + 1);
			var report = new Argus.Shared.SQT.MonitorState() {
				check_id = service.check_id,
				current_state = service.current_state,
				hard_state = service.hard_state,
				attempt = service.attempt,
				last_report_seq = this.report_seq,
				observed_ts = observed / GLib.TimeSpan.SECOND,
				execution_time_ms = elapsed_ms,
				plugin_output = service.summary.make_valid(),
				last_perfdata = service.perfdata.make_valid()
			};
			this.pending_reports.set((int) report.check_id, report);
			this.send();
		}

		/**
		 * Attempt each queued result once when connected.
		 */
		internal void send()
		{
			var opened = this.connection.client();
			if (opened == null) {
				return;
			}
			foreach (var key in this.pending_reports.keys.to_array()) {
				var report = this.pending_reports.get(key);
				var log_id = (int) report.check_id;
				this.pending_reports.unset(key);
				var request = new OLLMrpc.Request() {
					method = "MonitorCheck.report",
					args = OLLMrpc.args("o", report)
				};
				try {
					var response = opened.call(request);
					if (response.error != null) {
						GLib.warning("Monitoring result for check %d was rejected: %s",
							log_id, response.error.message);
					} else if (response.msg != "ok") {
						GLib.warning("Unexpected monitoring reply for check %d: %s",
							log_id, response.msg);
					}
				} catch (GLib.Error e) {
					GLib.warning("Could not send monitoring result for check %d: %s", log_id, e.message);
					return;
				}
			}
		}
	}
}
