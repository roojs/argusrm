# Try the local NRPE daemon on this machine's network address as well as loopback
**Status:** ✅

### User decisions required

- None.

### User reported

- 🔷 Currently we connect NRPE on 127.0.0.1.
- 🔷 Some of the hosts have the LXC local network whitelisted, for example 192.168.0.0/24 or similar.
- 🔷 We should attempt to connect on the local network to the local machine, as well as 127.
- 🔷 Use our net code to detect the interfaces.
- 🔷 A probe method tries connecting.
- 🔷 Once an address is confirmed, keep it.
- 🔷 The probe goes on the client, not the schedule.
- 🔷 Probe TLS as well.
- 🔷 Create a new NRPE client for each candidate.
- 🔷 Store the client that worked in a static.

### Success scenario

- `probe` builds a new client for each address and TLS mode (with `is_probe = true`) until one `_NRPE_CHECK` succeeds.
- `test_status` is an enum (`UNTESTED`, `FOUND`, `NOT_FOUND`) and `discovered` holds the winning client.
- `run` checks `if (!this.is_probe)` and calls `this.probe()`.
- When `test_status` is `FOUND`, later `probe` calls copy `host` and `plaintext` from `discovered` without dialing again.
- When `test_status` is `NOT_FOUND`, later `probe` calls throw the saved error without probing again.
- Callers (`Schedule` and `monitoring-client`) only call `run`.
- A daemon whose allow list is this machine's network, and not 127.0.0.1, returns the check result.
- The probe does not scan the rest of the subnet.

### Current behavior

- What you said
  - NRPE is dialed on 127.0.0.1.
  - Some hosts whitelist the LXC network, such as 192.168.0.0/24, instead of loopback.
  - Unclear whether a probe would run on every check, and where TLS discovery sits.
- How NRPE runs today
  - [`agent/Monitoring/Schedule.vala`](../../agent/Monitoring/Schedule.vala) builds a **new** `Client` for every due check.
  - That client always starts with `host = 127.0.0.1` and `plaintext = false`.
  - [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) `run` dials once.
  - Inside that one call, if the peer closes a TLS handshake without speaking TLS, `run` retries the same address once in plaintext.
  - That plaintext choice is a local variable for that call.
  - It is not stored on the client.
  - The next check builds another client and tries TLS again.
  - There is no address search.
  - There is no kept result between checks.
- Observable outcome
  - Hosts that only allow the LXC network do not answer on 127.0.0.1.
  - Those checks fail.
  - A plaintext daemon pays a failed TLS handshake on every check.

### Codebase observed behavior

- [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) `host` defaults to `127.0.0.1`.
  - `localhost` is dialed as that same address.
- [`agent/Monitoring/Schedule.vala`](../../agent/Monitoring/Schedule.vala) `run` creates a client and does not set `host`.

```vala
			var client = new Client();
			client.timeout_sec = (uint) service.timeout_sec;
```

- [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) `run` retries a handshake the peer closes without TLS, once, in plaintext.
  - That retry is only for the current call.
  - `this.plaintext` stays false unless the caller set it.
  - Any other error, including connection refused, is thrown.
  - A timeout is thrown.

  ```vala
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
  ```

- [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) `exchange` uses the local TLS session only when `host` is `127.0.0.1` or `localhost`.
  - That path always connects to 127.0.0.1.
  - Any other host uses GLib TLS.

  ```vala
  			if (local_tls) {
  				endpoint = new GLib.InetSocketAddress(
  					(!) new GLib.InetAddress.from_string("127.0.0.1"), this.port);
  			}
  ```

- [`agent/Monitoring/LocalTls.vala`](../../agent/Monitoring/LocalTls.vala) is that local session.
  - It offers anonymous Diffie–Hellman, then verifies a certificate as `localhost` when the daemon presents one.
- `OLLMrpc.Transport.TcpListen.ifaces` is the list of this machine's up IPv4 addresses.
  - It skips `0.0.0.0`, `127.0.0.1`, and duplicates.
  - Registration and offering already call it.
- [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) has no `probe` method.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### Phase 1 — `probe` tries a new client per candidate, gated inside `run`

- Why: the allow list checks the source address. Loopback has source 127.0.0.1. This machine's own network address has that address as the source. TLS versus plaintext is also a one-time discovery. Calling `probe` from `run` means callers do not need nested `begin` callbacks or extra setup.
- Where: [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) and [`tests/meson.build`](../../tests/meson.build).
- Depends on: none.
- One new client per address and mode until `_NRPE_CHECK` succeeds.
- That client is the static. `run` gates on `found` and `probing`, so `probe` runs once and later `run` calls reuse the stored `host` and `plaintext`.

### 1. `agent/Monitoring/Client.vala` — `probe` gated inside `run`

**Why:** Each candidate is its own client with its own host and plaintext. The one that works is the process-wide client. Gating `probe` at the start of `run` keeps every caller on a single `run` call.

**Where:** Static client and `is_probe` flag next to `perfdata`. Instance `probe` before `run`. Gate at the start of `run`. The TLS fallback loop moves out of `run` into `probe`.

**Depends on:** none.

#### Add — `ProbeStatus`, `test_status`, `discovered`, and `is_probe` after `perfdata`

```vala
		/**
		 * Result of {@link probe} for this process.
		 */
		internal enum ProbeStatus
		{
			UNTESTED,
			FOUND,
			NOT_FOUND
		}

		/**
		 * Current probe state for this process.
		 */
		private static ProbeStatus test_status = ProbeStatus.UNTESTED;

		/**
		 * Client kept by {@link probe}.
		 */
		private static Client discovered { get; set; default = new Client(); }

		/**
		 * True for candidate clients created inside {@link probe}, so
		 * their {@link run} call does not probe again.
		 */
		private bool is_probe = false;
```

#### Add — `probe` before `run`

```vala
		/**
		 * Find a local address and TLS mode the daemon accepts.
		 *
		 * Builds a new {@link Client} for 127.0.0.1 and each address
		 * from {@link OLLMrpc.Transport.TcpListen.ifaces}, trying TLS
		 * then plaintext. Stores the first that answers
		 * ''_NRPE_CHECK'' in {@link discovered} and sets
		 * {@link test_status} to {@link ProbeStatus.FOUND}. When none
		 * answers, sets {@link ProbeStatus.NOT_FOUND} so later calls
		 * do not probe again. A failure on one candidate, including a
		 * timeout, tries the next.
		 *
		 * @throws GLib.Error when no address accepts the probe
		 */
		internal async void probe() throws GLib.Error
		{
			switch (Client.test_status) {
				case ProbeStatus.FOUND:
					this.host = Client.discovered.host;
					this.plaintext = Client.discovered.plaintext;
					return;
				case ProbeStatus.NOT_FOUND:
					throw new GLib.IOError.FAILED("NRPE did not accept a local address");
				case ProbeStatus.UNTESTED:
					break;
			}
			string[] candidates = {};
			candidates += "127.0.0.1";
			foreach (var ip in OLLMrpc.Transport.TcpListen.ifaces()) {
				candidates += ip;
			}
			var addresses = candidates[0:candidates.length];
			var reported = false;
			GLib.Error failure = new GLib.IOError.FAILED("NRPE did not accept a local address");
			foreach (var address in addresses) {
				var tls = new Client() {
					host = address,
					port = this.port,
					timeout_sec = this.timeout_sec,
					plaintext = false,
					is_probe = true
				};
				try {
					yield tls.run("_NRPE_CHECK");
					Client.discovered = tls;
					Client.test_status = ProbeStatus.FOUND;
					this.host = tls.host;
					this.plaintext = tls.plaintext;
					return;
				} catch (GLib.TlsError.NOT_TLS e) {
				} catch (GLib.Error e) {
					if (!reported) {
						failure = e;
						reported = true;
					}
					continue;
				}
				var plain = new Client() {
					host = address,
					port = this.port,
					timeout_sec = this.timeout_sec,
					plaintext = true,
					is_probe = true
				};
				try {
					yield plain.run("_NRPE_CHECK");
					Client.discovered = plain;
					Client.test_status = ProbeStatus.FOUND;
					this.host = plain.host;
					this.plaintext = plain.plaintext;
					return;
				} catch (GLib.Error e) {
					if (!reported) {
						failure = e;
						reported = true;
					}
				}
			}
			Client.test_status = ProbeStatus.NOT_FOUND;
			throw failure;
		}
```

#### Add — probe gate at the start of `run`, after the `timeout_sec == 0` check

```vala
			if (!this.is_probe) {
				yield this.probe();
			}
```

#### Remove

In `run`, the TLS-to-plaintext fallback. The client from `probe` already has the mode that worked.

```vala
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
```

#### Replace with

```vala
			var frame = new uint8[0];
			try {
				frame = yield this.exchange(request, this.plaintext, cancellable);
			} catch (GLib.IOError.CANCELLED e) {
				deadline.destroy();
				throw new GLib.IOError.TIMED_OUT("NRPE check timed out after %u seconds", timeout_sec);
			} catch (GLib.Error e) {
				deadline.destroy();
				throw e;
			}
			deadline.destroy();
```

### 2. `agent/Monitoring/Client.vala` — `exchange` dials `host`

**Why:** This client is always the local NRPE daemon. Local TLS must dial `{@link host}`, not hard-code 127.0.0.1. There is no separate loopback path.

**Where:** The `local_tls` setup at the start of `exchange`.

**Depends on:** Section 1.

#### Remove

```vala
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
```

#### Replace with

```vala
			var local_tls = !plaintext;
			var socket_client = new GLib.SocketClient() {
				enable_proxy = false,
				tls = !plaintext && !local_tls,
				family = local_tls ? GLib.SocketFamily.IPV4 : GLib.SocketFamily.INVALID
			};
			GLib.SocketConnectable endpoint = GLib.NetworkAddress.parse(this.host, this.port);
			if (local_tls) {
				endpoint = new GLib.InetSocketAddress(
					(!) new GLib.InetAddress.from_string(this.host), this.port);
			}
```

The existing `#if LINUX` around `LocalTls` stays. That is the type that is not in the Windows build. Do not wrap the `local_tls = !plaintext` assignment.

### 3. `tests/meson.build` — the client tool can see `ifaces`

**Why:** `probe` calls `OLLMrpc.Transport.TcpListen.ifaces`. The standalone client tool compiles `Client.vala` without that package. Neither `Schedule.vala` nor `tests/monitoring-client.vala` needs any changes because `run` gates `probe` itself.

**Where:** `argus-monitoring-client` `vala_args` in [`tests/meson.build`](../../tests/meson.build).

**Depends on:** Section 1.

#### Remove

```meson
		vala_args: ['--pkg', 'gio-2.0', '-D', 'LINUX'],
```

#### Replace with

```meson
		vala_args: ocrpc_vala_args + ['--pkg', 'gio-2.0', '-D', 'LINUX'],
```

### LLM

- ℹ️ Today: new client every check; always 127.0.0.1; TLS→plaintext only inside that one `run`; nothing remembered.
- ℹ️ Proposed: static `Client.local`; `probe` tries a new client per candidate and keeps the one that works.
- ℹ️ `local_tls = !plaintext` is not Linux-gated. Only `LocalTls` references stay under `#if LINUX` for the shared Windows compile of this file.
- 🚫 Do not leave TLS discovery as a side effect inside `run`. That belongs in `probe`.
- 🚫 Do not add another interface walk. The list is `OLLMrpc.Transport.TcpListen.ifaces`.
- 🚫 `probe` is not on the schedule.
- ℹ️ [`server/Net/Interfaces.vala`](../../server/Net/Interfaces.vala) is the server process. The agent does not construct it.
- ℹ️ `agent/Monitoring/Client.vala`
- ℹ️ `agent/Monitoring/LocalTls.vala`
- ℹ️ `agent/Monitoring/Schedule.vala`
- ℹ️ `docs/plans/8.1-nagios-nrpe-protocol.md`
- ℹ️ `docs/bug-fix-process.md`
