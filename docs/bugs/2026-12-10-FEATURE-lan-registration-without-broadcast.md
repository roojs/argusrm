# Windows bulk-enrolls as soon as argusrm-server.lan resolves
**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 We added this check on the client to double-check the LAN if available.
- 🔷 If that is available, fast-forward it. Then we do not need to listen for the broadcast. We just need to check whether it is open, a bit like the VPN stuff.
- 🔷 This means a bug report first, because it is quite a change.
- 🔷 Windows does not need to hunt for the machine. It can try to connect, then sleep for a while.
- 🔷 The DNS address in the proposal looks like it should already be in the codebase. Do not reinvent that method.
- 🔷 This is only to speed up Windows registration. As soon as the agent starts, or as soon as it is installed, go straight into bulk registration and save the wait for the broadcast.
- 🔷 Do not change the broadcast. Do not change registration. Attempt to register when the IP address is found.
- 🔷 The code is too big for this. At boot, if this machine is not registered, look up the name and fire the existing registration.
- 🔷 A repeat timer is only there to see that it is not registered already. Keep the rest thin.
- 🔷 If the LAN name does not resolve, do not start the timer.
- 🔷 One minute is the first gap, not twenty seconds. After five tries, try every five minutes. Do not reschedule the timer. Return early.

### Success scenario

- Broadcast listening is unchanged. A PIN broadcast still opens the PIN window. A bulk broadcast still enrolls only when `argusrm-server.lan` on the default gateway matches that broadcast address.
- At startup, if this machine is not registered, the service resolves `argusrm-server.lan` and, when that returns an address, enrolls with `0000`.
- The one-minute timer starts only when that lookup returns an address. The first five calls try. After that, four calls return before the lookup, so the later tries are five minutes apart. The timer period stays one minute. Registered stops it.
- A miss does not start the timer. The tray stays on **Not registered — listening for server broadcast**.
- A typed IP address and a PIN still register with no name lookup.
- Linux and Android connect windows are unchanged.
- No new registration call.

### Current behavior

- What you said
  - The Windows client already checks the LAN name after it hears a broadcast.
  - If the name is available, skip waiting for that broadcast and try the registration port.
  - The earlier drafts added a new address method, a new registration call, a second TCP probe, and a hold flag. That is not the change.
  - Boot does one name lookup and fires the existing enroll. The timer checks whether this machine is already registered.
- Outcome
  - No product change in this step.

### Codebase observed behavior

- [`agent/windows/TrayServer.vala`](../../agent/windows/TrayServer.vala) `browse_poll` runs every 500 ms. A non-bulk broadcast with no `client.pem` sets `NEED_PIN`. A bulk broadcast calls `lan_matches`, then `try_connection(host, port, "0000")`.
- `lan_matches` calls `Route.dns_lookup("argusrm-server.lan", host)`. The host comes from the broadcast. False leaves the tray on `LISTENING`.
- [`shared/linux/Net/Route.vala`](../../shared/linux/Net/Route.vala) `dns_lookup` asks the default gateway for an A record and returns whether one answer equals the address argument. It does not return the address. [`shared/windows/Net/Route.vala`](../../shared/windows/Net/Route.vala) is the same query. [`shared/android/Net/Route.vala`](../../shared/android/Net/Route.vala) returns false.
- [`shared/linux/Net/Route.vala`](../../shared/linux/Net/Route.vala) `can_route_to` already resolves a name with `GLib.Resolver.get_default().lookup_by_name` and takes the first `GLib.InetAddress`.
- [`shared/Register.vala`](../../shared/Register.vala) `try_connection` sends `Offering.enroll`. Pin `0000` with `batch` true queues only while bulk is open. Any other pin while a PIN is set, including `0000` when bulk is not open, replies `number rejected`. `try_batch` retries a closed port every ten seconds for about three minutes and prints to the terminal. The Windows service does not call it.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `is_bulk_open` answers the same bulk-versus-PIN bit, and only for a controller on the management socket.
- [`server/Application.vala`](../../server/Application.vala) keeps the registration socket closed until `Offering.open`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- One lookup. `GLib.Resolver.lookup_by_name("argusrm-server.lan")`, the same call `Route.can_route_to` already makes.
- If it returns an address, `try_connection` with `0000` and `batch` true, then the same save and attach the tray `register` method already does. The one-minute timer starts.
- After five tries, calls 6, 7, 8, and 9 return true before the lookup. Call 10 tries again. The timer stays at one minute. It is not removed or given a new period.
- If the lookup throws or returns no address, it returns false and the timer is not started.
- If this machine is already registered, the timer stops.
- Browse, tray text, and registration calls stay as they are.
- Applying this bumps the first `CHANGELOG.md` version and the same version in `meson.build`, then builds the Windows installer.

#### ✔️ Phase 1 — lookup at boot, then the existing enroll

- Why: an unregistered Windows agent already has the name. It should enroll from that address instead of waiting for a broadcast.
- Where: `agent/windows/TrayServer.vala`, then one sentence in `docs/windows-registration.md`.
- Depends on: none.

##### `agent/windows/TrayServer.vala`

###### Add — field next to `lan_warned`

```vala
		private uint lan_timer = 0;
		private int lan_tries = 0;
```

###### Add — `lan_attempt` after `lan_matches`

Registered returns false and the timer stops. No address returns false and the timer is not started. After five tries, four calls return before the lookup. An address fires `0000`.

```vala
		/**
		 * Look up ''argusrm-server.lan'' and enroll.
		 *
		 * Stops when this machine is registered.
		 * No address means no timer. The timer stays
		 * at one minute. After five tries, four calls
		 * return before the lookup.
		 *
		 * @return false when registered or the name misses
		 */
		private bool lan_attempt()
		{
			if (this.registration.status == Argus.Shared.Register.Status.REGISTERED) {
				this.lan_timer = 0;
				return false;
			}
			this.lan_tries++;
			if (this.lan_tries > 5 && this.lan_tries % 5 != 0) {
				return true;
			}
			if (this.registration.status != Argus.Shared.Register.Status.LISTENING &&
				this.registration.status != Argus.Shared.Register.Status.IDLE) {
				return true;
			}
			var host = "";
			try {
				var resolved = GLib.Resolver.get_default().lookup_by_name(
					"argusrm-server.lan");
				if (resolved.length() > 0) {
					host = resolved.nth_data(0).to_string();
				}
			} catch (GLib.Error e) {
				this.lan_timer = 0;
				return false;
			}
			if (host == "") {
				this.lan_timer = 0;
				return false;
			}
			this.registration.batch = true;
			var code = this.registration.try_connection(
				host, (uint16) Argus.REGISTER_PORT, "0000");
			if (code != 0) {
				return true;
			}
			var row = new Argus.Agent.SQT.Server() {
				data_dir = this.application.data_dir,
			};
			if (!this.registration.save(row)) {
				return true;
			}
			if (this.browse_poll_id != 0) {
				GLib.Source.remove(this.browse_poll_id);
				this.browse_poll_id = 0;
			}
			this.lan_timer = 0;
			this.registration.phase = Argus.Shared.Register.Phase.SUCCEEDED;
			this.registration.status = Argus.Shared.Register.Status.REGISTERED;
			this.application.state_changed();
			this.application.attach_connection();
			return false;
		}
```

###### Remove — the unknown-machine branch in `start`

```vala
			if (!known) {
				this.browse_poll_id = GLib.Timeout.add(500, this.browse_poll);
				this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
				this.registration.status = Argus.Shared.Register.Status.LISTENING;
				this.application.state_changed();
			} else {
```

###### Replace with — browse stays, and the name is tried immediately

```vala
			if (known) {
				this.registration.status = Argus.Shared.Register.Status.REGISTERED;
				this.application.state_changed();
				return;
			}
			this.browse_poll_id = GLib.Timeout.add(500, this.browse_poll);
			this.registration.phase = Argus.Shared.Register.Phase.BROWSING;
			this.registration.status = Argus.Shared.Register.Status.LISTENING;
			this.application.state_changed();
			if (!this.lan_attempt()) {
				return;
			}
			this.lan_timer = GLib.Timeout.add_seconds(60, this.lan_attempt);
```

###### Remove — browse start at the end of `reset_registration`

```vala
			if (this.browse_poll_id == 0) {
				this.browse_poll_id = GLib.Timeout.add(500, this.browse_poll);
			}
```

###### Replace with — browse stays, and the name is tried again

```vala
			if (this.browse_poll_id == 0) {
				this.browse_poll_id = GLib.Timeout.add(500, this.browse_poll);
			}
			if (this.lan_timer != 0) {
				GLib.Source.remove(this.lan_timer);
				this.lan_timer = 0;
			}
			this.lan_tries = 0;
			if (this.lan_attempt()) {
				this.lan_timer = GLib.Timeout.add_seconds(60, this.lan_attempt);
			}
```

###### Remove — browse stop in `stop`

```vala
			if (this.browse_poll_id != 0) {
				GLib.Source.remove(this.browse_poll_id);
				this.browse_poll_id = 0;
			}
```

###### Replace with — browse stop and the LAN timer

```vala
			if (this.browse_poll_id != 0) {
				GLib.Source.remove(this.browse_poll_id);
				this.browse_poll_id = 0;
			}
			if (this.lan_timer != 0) {
				GLib.Source.remove(this.lan_timer);
				this.lan_timer = 0;
			}
```

##### `docs/windows-registration.md`

###### Add — at the end of the paragraph under **2.6 A bulk broadcast**

```markdown
At startup, if this machine is not registered, the service resolves `argusrm-server.lan` and enrolls with `0000` when that name returns an address. That lookup starts a one-minute timer. The first five calls try. Later calls return early until five minutes have passed. A miss does not start the timer. The broadcast check in this section still runs.
```

##### Version and installer

- Bump the first version in `CHANGELOG.md` and the same version in `meson.build`.
- Changelog bullet: Windows resolves `argusrm-server.lan` on startup and enrolls with bulk registration when that address is open, without waiting for the broadcast.
- Reconfigure, rebuild, and run `scripts/ci/snappr-win-build-installer.sh`. The installer is copied into this repo's `dist-windows/`.

### LLM

- 🚫 No `Route.dns_address`, no second gateway query, no TCP probe before enroll, no `lan_hold`, no new RPC.
- ℹ️ The address is `GLib.Resolver.lookup_by_name`, already used by `Route.can_route_to`. The enroll is `try_connection` with `0000`, then `save` and `attach_connection`, the same tail as `TrayServer.register`.
- ℹ️ The timer is `Timeout.add_seconds(60)` and is never given a new period. `lan_tries` counts calls after the registered check. Values 6, 7, 8, and 9 return true before the lookup. 10 tries again. The same pattern repeats.
- ℹ️ The timer is armed only when `lan_attempt` returns true. A lookup miss returns false, so `start` and `reset_registration` do not call `Timeout.add_seconds`. `reset_registration` sets `lan_tries` back to 0 before that call. A later miss clears `lan_timer` and returns false, which removes a timer that was already running.
- 🚫 Do not edit `browse_poll`. Do not change Linux or Android.
- ✔️ Phase 1 is applied in `agent/windows/TrayServer.vala`. Version is `0.1.153`.
- ℹ️ `rsync` to `snappr-win:/tmp/argusrm/` failed before the installer script: `ssh: Could not resolve hostname snappr-win: Temporary failure in name resolution`. The installer was not built.
- ℹ️ `docs/windows-registration.md`
- ℹ️ `agent/windows/TrayServer.vala`
- ℹ️ `shared/Register.vala`
