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
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA
 * 02110-1301 USA
 */

namespace Argus.Agent.Monitoring
{
	/**
	 * Run a named check through an NRPE v4 daemon.
	 *
	 * Create a client for each query. {@link run} returns the status
	 * and stores the summary and performance data on the client.
	 * The default is TLS on localhost with a ten-second timeout.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var client = new Argus.Agent.Monitoring.Client();
	 * var status = yield client.run("check_disk");
	 * GLib.print("%d: %s\n", status, client.summary);
	 * }}}
	 */
	internal class Client : GLib.Object
	{
		/**
		 * Hostname or address of the NRPE daemon. Defaults to localhost.
		 */
		public string host { get; set; default = "localhost"; }

		/**
		 * TCP port of the NRPE daemon. Defaults to the NRPE port 5666.
		 */
		public uint16 port { get; set; default = 5666; }

		/**
		 * Send without TLS only when explicitly enabled.
		 */
		public bool plaintext { get; set; default = false; }

		/**
		 * Time limit in seconds for each exchange. Defaults to ten.
		 */
		public uint timeout_sec { get; set; default = 10; }

		/**
		 * Check output before the first pipe, set after a valid reply.
		 */
		public string summary { get; private set; default = ""; }

		/**
		 * Performance data after the first pipe, or empty if absent.
		 */
		public string perfdata { get; private set; default = ""; }

		/**
		 * Send a probe or check name and store the reply text.
		 *
		 * @param check_name configured check name or ''_NRPE_CHECK''
		 * @return the daemon's status: 0 OK, 1 Warning, 2 Critical, 3 Unknown
		 * @throws GLib.Error if the request or exchange fails
		 */
		internal async int run(string check_name) throws GLib.Error
		{
			this.summary = "";
			this.perfdata = "";
			if (check_name == "" || check_name.contains("!") || !check_name.validate()) {
				throw new GLib.IOError.INVALID_ARGUMENT("Expected a single UTF-8 NRPE check name");
			}
			if (check_name.length >= 65536) {
				throw new GLib.IOError.INVALID_ARGUMENT("NRPE check name is too long");
			}
			// Keep the timeout for this run even if the client is reconfigured.
			var timeout_sec = this.timeout_sec;
			if (timeout_sec == 0) {
				throw new GLib.IOError.INVALID_ARGUMENT("NRPE check timeout must be greater than zero");
			}

			// NRPE's fixed header and integers use big-endian byte order.
			var length = check_name.length + 1;
			var request = new uint8[16 + length];
			request[1] = 4;
			request[3] = 1;
			request[12] = (uint8)(length >> 24);
			request[13] = (uint8)(length >> 16);
			request[14] = (uint8)(length >> 8);
			request[15] = (uint8)length;
			GLib.Memory.copy(&request[16], check_name.data, length - 1);

			// The zeroed checksum field and the payload NUL are included.
			var crc = 0xffffffffU;
			foreach (var byte in request) {
				crc ^= byte;
				for (var bit = 0; bit < 8; bit++) {
					crc = (crc >> 1) ^ ((crc & 1) == 0 ? 0U : 0xedb88320U);
				}
			}
			crc ^= 0xffffffffU;
			request[4] = (uint8)(crc >> 24);
			request[5] = (uint8)(crc >> 16);
			request[6] = (uint8)(crc >> 8);
			request[7] = (uint8)crc;

			// avoid async vala ctor bug
			var socket_client = new GLib.SocketClient();
			socket_client.enable_proxy = false;
			var local_tls = false;
#if LINUX
			local_tls = !this.plaintext && this.host == "localhost";
#endif
			socket_client.tls = !this.plaintext && !local_tls;
			var connection = (GLib.SocketConnection?)null;
			var frame = new uint8[16];
			var cancellable = new GLib.Cancellable();
			var deadline = new GLib.TimeoutSource(0);
			// One deadline covers every I/O step, including TLS.
			deadline.set_ready_time(GLib.get_monotonic_time() + (int64)timeout_sec * GLib.TimeSpan.SECOND);
			deadline.set_callback(() => {
				cancellable.cancel();
				return GLib.Source.REMOVE;
			});
			deadline.attach(GLib.MainContext.ref_thread_default());
			try {
				var endpoint = local_tls ? new GLib.NetworkAddress.loopback(this.port) :
					GLib.NetworkAddress.parse(this.host, this.port);
				connection = yield socket_client.connect_async(endpoint, cancellable);
				var transferred = (size_t)0;
#if LINUX
				var tls = local_tls ? new LocalTls(connection.socket) : null;
				if (tls != null) {
					yield tls.transfer(request, true, cancellable);
					transferred = yield tls.transfer(frame, false, cancellable);
				} else
#endif
				{
					yield connection.output_stream.write_all_async(request, GLib.Priority.DEFAULT,
						cancellable, out transferred);
					yield connection.input_stream.read_all_async(frame, GLib.Priority.DEFAULT,
						cancellable, out transferred);
				}
				if (transferred != frame.length) {
					throw new GLib.IOError.PARTIAL_INPUT("Incomplete NRPE reply header");
				}
				if (frame[0] != 0 || frame[1] != 4 || frame[2] != 0 || frame[3] != 2) {
					throw new GLib.IOError.INVALID_DATA("Expected an NRPE v4 reply");
				}
				if (frame[8] != 0 || frame[9] > 3 || frame[10] != 0 || frame[11] != 0) {
					throw new GLib.IOError.INVALID_DATA("Invalid NRPE reply status or alignment");
				}
				var payload_length = ((uint32)frame[12] << 24) | ((uint32)frame[13] << 16) |
					((uint32)frame[14] << 8) | frame[15];
				if (payload_length < 1 || payload_length > 65536) {
					throw new GLib.IOError.INVALID_DATA("Invalid NRPE reply length");
				}
				frame.resize(16 + (int)payload_length);
#if LINUX
				if (tls != null) {
					transferred = yield tls.transfer(frame[16:frame.length], false, cancellable);
				} else
#endif
				{
					yield connection.input_stream.read_all_async(frame[16:frame.length], GLib.Priority.DEFAULT,
						cancellable, out transferred);
				}
				if (transferred != payload_length) {
					throw new GLib.IOError.PARTIAL_INPUT("Incomplete NRPE reply payload");
				}
				yield connection.close_async(GLib.Priority.DEFAULT, cancellable);
			} catch (GLib.IOError.CANCELLED e) {
				throw new GLib.IOError.TIMED_OUT("NRPE check timed out after %u seconds", timeout_sec);
			} finally {
				deadline.destroy();
				if (connection != null && !connection.is_closed()) {
					// Close a failed exchange without replacing its error.
					cancellable.cancel();
					connection.close_async.begin(GLib.Priority.DEFAULT, cancellable);
				}
			}

			var received_crc = ((uint32)frame[4] << 24) | ((uint32)frame[5] << 16) |
				((uint32)frame[6] << 8) | frame[7];
			GLib.Memory.set(&frame[4], 0, 4);
			crc = 0xffffffffU;
			foreach (var byte in frame) {
				crc ^= byte;
				for (var bit = 0; bit < 8; bit++) {
					crc = (crc >> 1) ^ ((crc & 1) == 0 ? 0U : 0xedb88320U);
				}
			}
			if ((crc ^ 0xffffffffU) != received_crc) {
				throw new GLib.IOError.INVALID_DATA("NRPE reply checksum does not match");
			}

			// Find the first NUL in the bounded wire buffer before using
			// the bytes as a string.
			var end = 16;
			while (end < frame.length && frame[end] != 0) {
				end++;
			}
			if (end == frame.length) {
				throw new GLib.IOError.INVALID_DATA("NRPE reply has no NUL terminator");
			}
			while (end > 16 && (frame[end - 1] == '\r' || frame[end - 1] == '\n')) {
				end--;
			}
			var summary = ((string)(&frame[16])).substring(0, end - 16);
			var separator = summary.index_of("|");
			if (separator >= 0) {
				this.perfdata = summary.substring(separator + 1);
				summary = summary.substring(0, separator);
			}
			this.summary = summary;
			return frame[9];
		}
	}
}
