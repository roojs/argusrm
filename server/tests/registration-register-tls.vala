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
 */

/**
 * {@link Argus.Shared.Register.try_connection} against
 * {@link OfferingRegistrationTestServer} on the registration TLS port.
 *
 * Same enroll wire as the Android controller, but runs the shared
 * Register consumer instead of raw {@link OLLMrpc.Transport.TlsClient}.
 *
 * Run: ''meson test -C build registration-register-tls --print-errorlogs''
 */
namespace Argus.Server
{
	class RegistrationRegisterTlsTest
	{
		static int failures = 0;

		static void note(bool ok, string message)
		{
			if (ok) {
				GLib.print("ok %s\n", message);
				return;
			}
			failures++;
			GLib.printerr("fail %s\n", message);
		}

		static uint16 ephemeral_port()
		{
			var probe = new GLib.SocketListener();
			GLib.SocketAddress? bound = null;
			try {
				probe.add_address(
					new GLib.InetSocketAddress(
						new GLib.InetAddress.loopback(GLib.SocketFamily.IPV4), 0),
					GLib.SocketType.STREAM,
					GLib.SocketProtocol.TCP,
					null,
					out bound);
			} catch (GLib.Error e) {
				GLib.printerr("fail ephemeral port: %s\n", e.message);
				return 0;
			}
			var port = ((GLib.InetSocketAddress) bound).get_port();
			probe.close();
			return port;
		}

		private class RegisterEnrollJob : GLib.Object
		{
			public bool done { get; private set; default = false; }
			public int code { get; private set; default = -1; }
			public Argus.Shared.Register registration { get; private set; }
			public uint16 reg_port { get; private set; }
			public string pin { get; private set; }

			public RegisterEnrollJob.for_run(
				Argus.Shared.Register registration,
				uint16 reg_port,
				string pin
			)
			{
				Object();
				this.registration = registration;
				this.reg_port = reg_port;
				this.pin = pin;
			}

			public void run()
			{
				this.code = this.registration.try_connection(
					"127.0.0.1", this.reg_port, this.pin, "emulator-probe");
				this.done = true;
			}
		}

		private class RegistrationTlsJob : GLib.Object
		{
			public bool done { get; private set; default = false; }
			public OLLMrpc.Response? response { get; private set; }
			public GLib.Error? error { get; private set; }

			public void run(uint16 reg_port, OLLMrpc.Request request)
			{
				try {
					var connection = new OLLMrpc.Transport.TlsClient(
						"127.0.0.1", reg_port) {
						accept_any = true
					};
					this.response = connection.call(request);
				} catch (GLib.Error e) {
					this.error = e;
				}
				this.done = true;
			}
		}

		static OLLMrpc.Response? registration_tls_call(
			uint16 reg_port,
			OLLMrpc.Request request
		) throws GLib.Error
		{
			var job = new RegistrationTlsJob();
			var thread = new GLib.Thread<void>("reg-tls", () => {
				job.run(reg_port, request);
			});
			var ctx = GLib.MainContext.default();
			while (!job.done) {
				while (ctx.iteration(false)) {
				}
				GLib.Thread.usleep(20000);
			}
			thread.join();
			if (job.error != null) {
				throw job.error;
			}
			return job.response;
		}

		static async bool connect_unix(
			OLLMrpc.Client.SocketSession client) throws GLib.Error
		{
			return yield client.connect(new OLLMrpc.Request() {
				method = "RPC-Daemon.hello",
				args = OLLMrpc.args("iss", 1, "register-tls-test", Argus.VERSION)
			});
		}

		static async string open_pin(OLLMrpc.Client.SocketSession client) throws GLib.Error
		{
			var response = yield client.call(new OLLMrpc.Request() {
				method = "Offering.open",
				args = OLLMrpc.args("b", false)
			});
			if (response.error != null) {
				throw new GLib.IOError.FAILED(response.error.message);
			}
			var packed = (string[]) response.retval;
			if (packed.length < 1 || packed[0].length != 6) {
				throw new GLib.IOError.FAILED("open did not return a pin");
			}
			return packed[0];
		}

		static bool registration_tls_handshake(uint16 reg_port)
		{
			try {
				var response = registration_tls_call(reg_port,
					new OLLMrpc.Request() {
						method = "Offering.status"
					});
				return response != null;
			} catch (GLib.Error e) {
				return false;
			}
		}

		static async int run() throws GLib.Error
		{
			var data_dir = "";
			try {
				data_dir = GLib.DirUtils.make_tmp("argus-register-tls-XXXXXX");
			} catch (GLib.Error e) {
				GLib.printerr("fail temp data dir: %s\n", e.message);
				return 1;
			}
			var app_port = ephemeral_port();
			var reg_port = ephemeral_port();
			if (app_port < 1 || reg_port < 1 || app_port == reg_port) {
				GLib.printerr("fail could not allocate ports\n");
				return 1;
			}
			var server = new OfferingRegistrationTestServer();
			if (!server.start(
				data_dir,
				"127.0.0.1:" + app_port.to_string(),
				"127.0.0.1:" + reg_port.to_string())) {
				GLib.printerr("fail test server start\n");
				return 1;
			}
			var client = new OLLMrpc.Client.SocketSession("", "", server.unix_socket_path) {
				live_handles = true,
				call_timeout_seconds = 30
			};
			if (!yield connect_unix(client)) {
				GLib.printerr("fail unix hello: %s\n", client.connect_error.message);
				server.stop();
				return 1;
			}
			note(true, "controller unix connected");
			note(!registration_tls_handshake(reg_port),
				"registration TLS down before open");

			string pin = "";
			try {
				pin = yield open_pin(client);
			} catch (GLib.Error e) {
				note(false, "Offering.open pin (" + e.message + ")");
				server.stop();
				return 1;
			}
			note(pin.length == 6, "Offering.open returns six-digit pin");

			var pump = GLib.MainContext.default();

			var cert_dir = GLib.Path.build_filename(data_dir, "controller-certs");
			GLib.DirUtils.create_with_parents(cert_dir, 0700);
			var reg = new Argus.Shared.Register() {
				data_dir = cert_dir,
				is_controller = true,
				username = "u0_a1",
				hostname = "phone"
			};
			reg.host_name = "emulator-probe";
			var enroll_job = new RegisterEnrollJob.for_run(reg, reg_port, pin);
			var enroll_thread = new GLib.Thread<void>("register-enroll", () => {
				enroll_job.run();
			});
			while (!enroll_job.done) {
				while (pump.iteration(false)) {
				}
				GLib.Thread.usleep(20000);
			}
			enroll_thread.join();
			var code = enroll_job.code;
			var detail = reg.detail;
			note(detail.index_of("root parse") < 0,
				"Register detail has no root parse (" + detail + ")");
			note(code == 0, "Register.try_connection succeeds");
			note(reg.server_row != null && reg.server_row.has_certificate,
				"Register.server_row has certificate");
			if (reg.server_row != null) {
				note(reg.server_row.pem_client_certificate != "",
					"Register.server_row client PEM");
			}

			server.stop();
			return failures == 0 ? 0 : 1;
		}

		static int main()
		{
			int code = 0;
			var loop = new GLib.MainLoop();
			run.begin((obj, res) => {
				try {
					code = run.end(res);
				} catch (GLib.Error e) {
					GLib.printerr("fail: %s\n", e.message);
					code = 1;
				}
				loop.quit();
			});
			loop.run();
			return code;
		}
	}
}