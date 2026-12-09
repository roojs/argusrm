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
	 * The default is TLS on 127.0.0.1 with a ten-second timeout.
	 * A daemon with TLS off closes the handshake. That exchange is
	 * tried once more without TLS. Connection refused, a timeout,
	 * and a rejected certificate are not retried.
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
		 * Hostname or address of the NRPE daemon. Defaults to 127.0.0.1.
		 *
		 * ''localhost'' dials that same address. NRPE's usual allowed
		 * hosts list does not include ::1.
		 */
		public string host { get; set; default = "127.0.0.1"; }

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
		 * TLS is the default. When the peer closes the handshake
		 * instead of speaking TLS, the same request is sent once
		 * without TLS.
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

			// One deadline covers TLS and a single plaintext retry.
			var cancellable = new GLib.Cancellable();
			var deadline = new GLib.TimeoutSource(0);
			deadline.set_ready_time(GLib.get_monotonic_time() + (int64)timeout_sec * GLib.TimeSpan.SECOND);
			deadline.set_callback(() => {
				cancellable.cancel();
				return GLib.Source.REMOVE;
			});
			deadline.attach(GLib.MainContext.ref_thread_default());
			var frame = new uint8[0];
			var plaintext = this.plaintext;
			while (true) {
				try {
					frame = yield this.exchange(request, plaintext, cancellable);
					break;
				} catch (GLib.IOError.CANCELLED e) {
					deadline.destroy();
					throw new GLib.IOError.TIMED_OUT("NRPE check timed out after %u seconds", timeout_sec);
				} catch (GLib.TlsError.NOT_TLS e) {
					if (plaintext) {
						deadline.destroy();
						throw e;
					}
					plaintext = true;
				} catch (GLib.Error e) {
					deadline.destroy();
					throw e;
				}
			}
			deadline.destroy();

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

		/**
		 * Send one request and return the reply frame.
		 *
		 * The socket is closed before this returns, including when
		 * the handshake or the read fails.
		 *
		 * @param request framed request, including the checksum
		 * @param plaintext send the bytes without TLS
		 * @param cancellable deadline for this attempt
		 * @return the reply header and payload
		 * @throws GLib.Error when the exchange fails
		 */
		private async uint8[] exchange(
			uint8[] request,
			bool plaintext,
			GLib.Cancellable cancellable
		) throws GLib.Error {
			// A parameter array does not stay alive across yield.
			var message = request[0:request.length];
			var local_tls = false;
#if LINUX
			local_tls = !plaintext && (this.host == "127.0.0.1" || this.host == "localhost");
#endif
			var socket_client = new GLib.SocketClient() {
				enable_proxy = false,
				tls = !plaintext && !local_tls,
				family = local_tls ? GLib.SocketFamily.IPV4 : GLib.SocketFamily.INVALID
			};
			// Loopback lookup can dial ::1, which NRPE rejects.
			GLib.SocketConnectable endpoint = GLib.NetworkAddress.parse(this.host, this.port);
			if (local_tls) {
				endpoint = new GLib.InetSocketAddress(
					(!) new GLib.InetAddress.from_string("127.0.0.1"), this.port);
			}
			var connection = yield socket_client.connect_async(endpoint, cancellable);
			var frame = new uint8[16];
			size_t transferred = 0;
#if LINUX
			LocalTls? tls = null;
			if (local_tls) {
				tls = new LocalTls(connection.socket);
				try {
					yield tls.transfer(message, true, cancellable);
					transferred = yield tls.transfer(frame, false, cancellable);
				} catch (GLib.Error e) {
					this.abandon(connection);
					throw e;
				}
			} else {
#endif
				try {
					yield connection.output_stream.write_all_async(message, GLib.Priority.DEFAULT,
						cancellable, out transferred);
					yield connection.input_stream.read_all_async(frame, GLib.Priority.DEFAULT,
						cancellable, out transferred);
				} catch (GLib.Error e) {
					this.abandon(connection);
					throw e;
				}
#if LINUX
			}
#endif
			if (transferred != frame.length) {
				this.abandon(connection);
				throw new GLib.IOError.PARTIAL_INPUT("Incomplete NRPE reply header");
			}
			if (frame[0] != 0 || frame[1] != 4 || frame[2] != 0 || frame[3] != 2) {
				this.abandon(connection);
				throw new GLib.IOError.INVALID_DATA("Expected an NRPE v4 reply");
			}
			if (frame[8] != 0 || frame[9] > 3 || frame[10] != 0 || frame[11] != 0) {
				this.abandon(connection);
				throw new GLib.IOError.INVALID_DATA("Invalid NRPE reply status or alignment");
			}
			var payload_length = ((uint32) frame[12] << 24) | ((uint32) frame[13] << 16) |
				((uint32) frame[14] << 8) | frame[15];
			if (payload_length < 1 || payload_length > 65536) {
				this.abandon(connection);
				throw new GLib.IOError.INVALID_DATA("Invalid NRPE reply length");
			}
			frame.resize(16 + (int) payload_length);
#if LINUX
			if (tls != null) {
				try {
					transferred = yield tls.transfer(frame[16:frame.length], false, cancellable);
				} catch (GLib.Error e) {
					this.abandon(connection);
					throw e;
				}
			} else {
#endif
				try {
					yield connection.input_stream.read_all_async(frame[16:frame.length],
						GLib.Priority.DEFAULT, cancellable, out transferred);
				} catch (GLib.Error e) {
					this.abandon(connection);
					throw e;
				}
#if LINUX
			}
#endif
			if (transferred != payload_length) {
				this.abandon(connection);
				throw new GLib.IOError.PARTIAL_INPUT("Incomplete NRPE reply payload");
			}
			try {
				yield connection.close_async(GLib.Priority.DEFAULT, cancellable);
			} catch (GLib.Error e) {
				this.abandon(connection);
				throw e;
			}
			return frame;
		}

		/**
		 * Drop an open exchange without raising a second error.
		 *
		 * @param connection the socket from this attempt
		 */
		private void abandon(GLib.SocketConnection connection)
		{
			if (connection.is_closed()) {
				return;
			}
			var closing = new GLib.Cancellable();
			closing.cancel();
			connection.close_async.begin(GLib.Priority.DEFAULT, closing);
		}
	}
}
