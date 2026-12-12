# Call the root firewall server from the argusrm worker
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 The caller side is its own change, after the firewall server support.
- 🔷 `firewall_send` is asynchronous. It does not create its own main loop.
- 🔷 The argument is the request argument. The caller builds it with `OLLMrpc.args`. `firewall_send` does not switch on the method name and does not take an address list.

### Success scenario

- The worker no longer constructs `Net.NFTables`. Management and registration changes go to the firewall server.
- Startup does not open the TLS listeners until the management and registration firewall calls have succeeded.
- Opening and closing the registration desk and refreshing the management allowlist still work.
- A firewall call runs on the worker main loop. The worker does not create a main loop for it.

### Current behavior

- The worker calls `Net.NFTables.apply`, `enable`, and `disable` directly.
- Startup in `command_line()` waits on those calls before it listens.

### Codebase observed behavior

- [`server/Application.vala`](../../../server/Application.vala) `command_line()` constructs `this.firewall`, applies the allowlist, enables it, then does the same for `this.offering.firewall` before `ssl_listen`.
- [`server/Offering/Network.vala`](../../../server/Offering/Network.vala) owns the registration table. Desk `enable()` and `disable()` ignore the bool.
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala), [`server/Registration.vala`](../../../server/Registration.vala), [`server/Net/SslConnection.vala`](../../../server/Net/SslConnection.vala), and [`server/SQT/Agent.vala`](../../../server/SQT/Agent.vala) call `this.app.firewall.apply` and ignore the bool.
- [`server/tests/offering-test-application.vala`](../../../server/tests/offering-test-application.vala) is a separate `Application`. Its `firewall` property stays `Net.NFTables`.
- `OLLMrpc.Client.Session.connect` and `call` are async. `OLLMrpc.args("")` returns an empty list. `OLLMrpc.args("as", values)` packs a `string[]`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

- None.

### Proposed fix

- Add async `Application.firewall_send`. It yields the socket connect and the call on the worker main loop.
- Startup yields that method before listening. Every other call site uses `firewall_send.begin` and does not wait. Those sites already ignore the bool.
- Depends on the firewall server report being applied first. The socket and the Firewall RPCs come from that report.

#### 1. `server/Application.vala` — `firewall_send`

- Why: One method sends every firewall RPC. The caller has already built `OLLMrpc.args`. The session methods are async, so this method yields them.
- Where: Immediately before `fork()`.
- Depends on: None.

##### Add — `firewall_send`

```vala
		private bool firewall_connected = false;
		private OLLMrpc.Client.SocketSession firewall_session;

		/**
		 * Send one call to the firewall server.
		 *
		 * The caller builds ''args'' with {@link OLLMrpc.args}.
		 * Yields the connect and the call on the worker main loop.
		 *
		 * @param method firewall server RPC name
		 * @param args request arguments
		 * @return true when the firewall server accepted it
		 */
		internal async bool firewall_send(string method, Gee.ArrayList<GLib.Value?> args)
		{
			if (!this.firewall_connected) {
				var session = new OLLMrpc.Client.SocketSession("", "", "/run/argusrm/firewall.sock") {
					live_handles = false,
					call_timeout_seconds = 5
				};
				var hello_args = OLLMrpc.args("iss", 1, "argusrm-server", Argus.VERSION);
				var hello = new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = hello_args
				};
				if (!yield session.connect(hello)) {
					return false;
				}
				this.firewall_session = session;
				this.firewall_connected = true;
			}
			var request = new OLLMrpc.Request() {
				method = method,
				args = args
			};
			try {
				var response = yield this.firewall_session.call(request);
				if (response.error != null) {
					return false;
				}
				return response.retval.get_boolean();
			} catch (GLib.Error e) {
				return false;
			}
		}
```

- `connect` sends `RPC-Daemon.hello`. The firewall server answers that hello and does not compare versions.
- Inside an async method, `new` still uses key-value property assignment. The restriction is a method call in that assignment, so `OLLMrpc.args` runs before the `Request` initializer.
- Enable and disable pass `OLLMrpc.args("")`. Apply passes `OLLMrpc.args("as", values)` after the caller copies the allowlist into `string[]`.

#### 2. `server/Application.vala` — startup yields, then listens

- Why: `command_line()` cannot yield. It starts `open_services` and holds the process so the worker main loop runs that method. Listeners open only after the firewall calls succeed.
- Where: The management table construction through `hold()`.
- Depends on: §1.

##### Remove — the `firewall` property and its docblock

```vala
		/**
		 * Firewall for the app socket port. {@link command_line}
		 * builds it, applies {@link SQT.Agent.allowlist}, and enables it
		 * before that socket accepts connections.
		 */
		public Net.NFTables firewall { get; internal set; }
```

##### Remove — local tables, then listen

```vala
			this.firewall = new Net.NFTables((uint16) port);
			if (!this.firewall.apply(SQT.Agent.allowlist(this.db, this.interfaces))) {
				this.listen.stop();
				command_line.printerr("error: firewall allowlist was not applied\n");
				return 1;
			}
			if (!this.firewall.enable()) {
				this.listen.stop();
				command_line.printerr("error: firewall was not enabled\n");
				return 1;
			}
			var register_colon = this.registration.last_index_of(":");
			var register_port = Argus.REGISTER_PORT;
			if (register_colon > 0 && !int.try_parse(this.registration.substring(register_colon + 1), out register_port)) {
				this.listen.stop();
				command_line.printerr("error: registration socket port is invalid\n");
				return 1;
			}
			if (register_port < 1 || register_port > 65535) {
				this.listen.stop();
				command_line.printerr("error: registration socket port is invalid\n");
				return 1;
			}
			if (this.offering.firewall == null ||
				!this.offering.firewall.apply(
					new Gee.ArrayList<GLib.InetAddress>())) {
				this.listen.stop();
				command_line.printerr("error: registration firewall was not applied\n");
				return 1;
			}
			if (!this.offering.firewall.enable()) {
				this.listen.stop();
				command_line.printerr("error: registration firewall was not enabled\n");
				return 1;
			}
			if (!this.ssl_listen.listen()) {
				this.listen.stop();
				command_line.printerr("error: app socket did not bind\n");
				return 1;
			}
			if (!this.download_listen.listen()) {
				command_line.printerr(
					"warning: download socket did not bind; registration and management stay up\n");
			}
			this.scheduler.start();
			this.os_update.start();
			this.catalog_refresh.start();
			GLib.debug("staying up");
			this.hold();
			return 0;
```

##### Replace with — keep the port check, then start `open_services`

```vala
			var register_colon = this.registration.last_index_of(":");
			var register_port = Argus.REGISTER_PORT;
			if (register_colon > 0 && !int.try_parse(this.registration.substring(register_colon + 1), out register_port)) {
				this.listen.stop();
				command_line.printerr("error: registration socket port is invalid\n");
				return 1;
			}
			if (register_port < 1 || register_port > 65535) {
				this.listen.stop();
				command_line.printerr("error: registration socket port is invalid\n");
				return 1;
			}
			this.open_services.begin(command_line);
			this.hold();
			return 0;
```

##### Add — `open_services`, next to `firewall_send`

```vala
		private async void open_services(GLib.ApplicationCommandLine command_line)
		{
			string[] values = {};
			foreach (var address in SQT.Agent.allowlist(this.db, this.interfaces)) {
				values += address.to_string();
			}
			if (!yield this.firewall_send("Firewall.apply_management", OLLMrpc.args("as", values))) {
				this.listen.stop();
				command_line.printerr("error: firewall allowlist was not applied\n");
				Process.exit(1);
			}
			if (!yield this.firewall_send("Firewall.enable_management", OLLMrpc.args(""))) {
				this.listen.stop();
				command_line.printerr("error: firewall was not enabled\n");
				Process.exit(1);
			}
			if (!yield this.firewall_send("Firewall.apply_registration", OLLMrpc.args("as", new string[0]))) {
				this.listen.stop();
				command_line.printerr("error: registration firewall was not applied\n");
				Process.exit(1);
			}
			if (!yield this.firewall_send("Firewall.enable_registration", OLLMrpc.args(""))) {
				this.listen.stop();
				command_line.printerr("error: registration firewall was not enabled\n");
				Process.exit(1);
			}
			if (!this.ssl_listen.listen()) {
				this.listen.stop();
				command_line.printerr("error: app socket did not bind\n");
				Process.exit(1);
			}
			if (!this.download_listen.listen()) {
				command_line.printerr(
					"warning: download socket did not bind; registration and management stay up\n");
			}
			this.scheduler.start();
			this.os_update.start();
			this.catalog_refresh.start();
			GLib.debug("staying up");
		}
```

- `hold()` is in `command_line()` so the process stays up until the main loop runs `open_services`. A failed firewall call uses `Process.exit(1)` because `command_line()` has already returned 0.

#### 3. Call sites that ignore the bool

- Why: These handlers are synchronous. They call `firewall_send.begin` and continue. They do not wait and they do not create a main loop.
- Where: The lines below.
- Depends on: §1.

##### Remove — `server/Offering/Network.vala` property docblock

```vala
	 * {@link firewall} is constructed for the registration port from
	 * {@link Application.registration}. {@link firewall.apply} and
	 * {@link firewall.enable} are the caller's job at startup.
```

##### Replace with — the desk calls the firewall server

```vala
	 * Desk state calls {@link Application.firewall_send} for the
	 * registration table.
```

##### Remove — `server/Offering/Network.vala` property

```vala
		public Net.NFTables firewall { get; private set; }
```

##### Remove — local registration table

```vala
			var register_port = Argus.REGISTER_PORT;
			var colon = registration.last_index_of(":");
			if (colon > 0) {
				int.try_parse(registration.substring(colon + 1), out register_port);
			}
			if (register_port < 1 || register_port > 65535) {
				register_port = Argus.REGISTER_PORT;
			}
			this.firewall = new Net.NFTables((uint16) register_port) {
				established = true
			};
```

##### Remove — desk calls

```vala
					this.firewall.disable();
```

```vala
					this.firewall.enable();
```

##### Replace with — registration RPCs

`this.firewall.disable()` appears twice. Both become:

```vala
					this.app.firewall_send.begin("Firewall.disable_registration", OLLMrpc.args(""));
```

`this.firewall.enable()` appears three times. Each becomes:

```vala
					this.app.firewall_send.begin("Firewall.enable_registration", OLLMrpc.args(""));
```

##### Remove — `this.app.firewall.apply(` on the management allowlist

In `server/Offering/Rpc.vala`, `server/Registration.vala`, `server/Net/SslConnection.vala`, and `server/SQT/Agent.vala`. `server/SQT/Agent.vala` passes `allowlist(...)`. The others pass `SQT.Agent.allowlist(this.app.db, this.app.interfaces)`.

```vala
			this.app.firewall.apply(
```

```vala
				this.app.firewall.apply(
```

```vala
					this.app.firewall.apply(
```

##### Replace with — `firewall_send.begin`

Build `string[] values` from that allowlist, then begin the call. `server/SQT/Agent.vala` uses `allowlist(this.app.db, this.app.interfaces)` inside the `foreach`. The three indents match the old call.

```vala
			string[] values = {};
			foreach (var address in SQT.Agent.allowlist(this.app.db, this.app.interfaces)) {
				values += address.to_string();
			}
			this.app.firewall_send.begin("Firewall.apply_management", OLLMrpc.args("as", values));
```

```vala
				string[] values = {};
				foreach (var address in SQT.Agent.allowlist(this.app.db, this.app.interfaces)) {
					values += address.to_string();
				}
				this.app.firewall_send.begin("Firewall.apply_management", OLLMrpc.args("as", values));
```

```vala
					string[] values = {};
					foreach (var address in SQT.Agent.allowlist(this.app.db, this.app.interfaces)) {
						values += address.to_string();
					}
					this.app.firewall_send.begin("Firewall.apply_management", OLLMrpc.args("as", values));
```

These are already one line. `server/Offering/Rpc.vala` has one. `server/Registration.vala` has four, at the same three indents. Use the same loop and `begin` at that indent.

##### Remove — `server/Offering/Rpc.vala` registration enable

```vala
			net.firewall.enable();
```

##### Replace with

```vala
			this.app.firewall_send.begin("Firewall.enable_registration", OLLMrpc.args(""));
```

##### Add — `server/tests/offering-test-application.vala`

The stub keeps `Net.NFTables firewall`. There is no firewall server in that binary. Management apply reads the packed `as` list. Management enable calls the table. Registration calls return false.

```vala
		internal async bool firewall_send(string method, Gee.ArrayList<GLib.Value?> args)
		{
			if (method == "Firewall.apply_management") {
				string[] values = (string[]) args.get(0).get_boxed();
				var addresses = new Gee.ArrayList<GLib.InetAddress>();
				foreach (var value in values) {
					var address = new GLib.InetAddress.from_string(value);
					if (address == null) {
						return false;
					}
					addresses.add(address);
				}
				return this.firewall.apply(addresses);
			}
			if (method == "Firewall.enable_management") {
				return this.firewall.enable();
			}
			return false;
		}
```

#### 4. In-process tests that assign `Application.firewall`

- Why: The real `Application` no longer has a `firewall` property. The test functions are not async, so they use `begin`.
- Where: The assignment and the two calls under it, in each test.
- Depends on: §1.

##### Remove — `server/tests/registration-certificate.vala` and `server/tests/registration-local-login.vala`

```vala
			app.firewall = new Net.NFTables(test_port);
			app.firewall.apply(SQT.Agent.allowlist(app.db, app.interfaces));
			app.firewall.enable();
```

##### Replace with — management RPCs

```vala
			string[] values = {};
			foreach (var address in SQT.Agent.allowlist(app.db, app.interfaces)) {
				values += address.to_string();
			}
			app.firewall_send.begin("Firewall.apply_management", OLLMrpc.args("as", values));
			app.firewall_send.begin("Firewall.enable_management", OLLMrpc.args(""));
```

Do not run either test until `opt_data_dir` survives `new Application()`.

### LLM

- ℹ️ Applied 2026-12-12. `ninja -C build server/argusrm-server server/argus-offering-registration` succeeded. The firewall server support is `docs/bugs/done/2026-12-12-CLOSED-server-firewall-broker.md`.
- ℹ️ Restart on 2026-12-12 exited before the worker. Journal line: `error: user argusrm does not exist`. systemd `Restart=on-failure` kept scheduling it. The account and directory ownership are `docs/bugs/done/2026-12-12-CLOSED-server-system-user.md`.
- ✅ Confirmed 2026-12-12. Service active since 15:07, `NRestarts=0`. Parent root pid 3343811, child `argusrm` pid 3343812. Hello and both apply and enable calls replied. Management allowlist 11 on port 817. Registration allowlist 0 on port 819. TLS on 817 and download on 818. Controller hello `argus-controller` 0.1.145, then repository, agent, monitor, and task calls. No critical after that start.
- ℹ️ `firewall_send` yields `SocketSession.connect` and `call`. It does not construct a `GLib.MainLoop`. An async method may use key-value property assignment on `new`. It may not call a method inside that assignment.
- ℹ️ `Gee.ArrayList<GLib.Value?>` is the return type of `OLLMrpc.args`. The element type is nullable because that API says so.
- ℹ️ Handlers that ignored the bool use `firewall_send.begin` and reply without waiting. Startup is the path that yields, inside `open_services`, before the TLS listeners open.
- 🚫 Do not run `registration-certificate` or `registration-local-login` as part of applying this. They still clear `opt_data_dir` inside `new Application()` and then bind `/var/lib/argusrm`.
