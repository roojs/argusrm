# RPC commands

Reference for the calls the agent sends, and the library calls those depend on.

A registered call, or a notification the server sends, belongs in this file. Add it in the same change that adds the call. A change that a shipped agent or controller still has to speak is also recorded in [rpc-upgrades.md](rpc-upgrades.md).

A call name is `Class.method`. The letters in `OLLMrpc.args` are the argument types.

- `s` string
- `o` object
- `ay` bytes
- `as` string array
- `b` bool, `i` int, `x` int64, `t` uint64

The full letter list is `OLLMrpc.args` in `libocrpc/namespace.vala`.

How to pack and read `Request.args` / `Response.retval` (empty object lists, `string[]` in Vala, live handles) is in OLLMchat [`docs/bin-rpc-protocol.md`](https://github.com/roojs/OLLMchat/blob/master/docs/bin-rpc-protocol.md). This file is Argus **method** reference only (names, sockets, reply shape).

---

## Direction

- A normal call is the client calling a method on the server. The server replies.
- Remote command execution is the other way. The server sends a client notification to the connected agent. See [2.0 Phase 4](plans/done/2.0-DONE-agent.md).

---

## Firewall server

Private root helper. Not a management or registration call.

Socket: `/run/argusrm/firewall.sock`, mode `0600`, owner `argusrm`. The firewall server checks `SO_PEERCRED` and accepts only uid `argusrm`.

The firewall server reads the management port from `/etc/argusrm/socket` and the registration port from `/etc/argusrm/register`. Missing files use `Argus.SOCKET_PORT` and `Argus.REGISTER_PORT`. The RPC arguments do not carry a port.

- `Firewall.apply_management` arguments `as`: address strings. Reply `retval` `b`. Registered as `S` so the handler receives the array length.
- `Firewall.enable_management` arguments: none. Reply `retval` `b`.
- `Firewall.apply_registration` arguments `as`: address strings. Reply `retval` `b`. Registered as `S` so the handler receives the array length.
- `Firewall.enable_registration` arguments: none. Reply `retval` `b`.
- `Firewall.disable_registration` arguments: none. Reply `retval` `b`.
- `RPC-Daemon.hello` arguments `iss`: protocol, client name, version. Reply `retval` `o` is `OLLMrpc.Daemon` with `version` `Argus.VERSION`. This is the socket handshake only.

There is no management disable call. An address that is not an IP string is `invalid address`. Any other uid is `firewall socket owner only`.

The firewall server implements them in `server/Net/FirewallServer.vala` by calling `Net.NFTables`. Existing worker call sites stay on `Net.NFTables`.

---

## Calls the agent sends

The server handler for `OSQuery.sync` is `server/OSQuery.vala`. The download socket is not an RPC call. See [Downloads](#downloads).

### `Offering.enroll`

- Socket: the registration socket. The client certificate does not exist yet. The app socket stays on its certificate check.
- Direction: agent calls the server.
- Arguments `ssssbbss`: the pin, certificate request PEM, requester, OS family, controller flag, batch flag, username, and hostname.
  - The batch flag with pin `0000`, while the registration window is open, appends `agent_pending` and replies `msg` `pending`. The reply object is the same as a finished registration. The first of those clears the issued number and broadcasts `event.pair` with action `pending`. The registration socket stays open. A later enroll with the same certificate request replies `pending` again, sends the certificate already stored on that row, and does not insert another row or broadcast `pending` again. A different request still queues, including when the host name matches another machine. An accepted row with that same request is `This machine is already registered.` with `Argus.Shared.RegistrationError.ALREADY_REGISTERED`. `Offering.reject` remembers that request until the next `Offering.open` with `pending` true. A repeat enroll until then is `rejected` and does not insert a row. `Offering.accept` drops the remembered request. The server restart drops it too. A typed pin after the first queued enroll is `number rejected`. The app firewall is not changed. `0000` without the flag is `number rejected`.
  - Windows sends `windows`. Android sends `android`.
  - Linux reads `/etc/os-release` before the call, through `GLib.Environment.get_os_info` for `ID` and `ID_LIKE`. Debian and Ubuntu send `debian`. Fedora, RHEL, CentOS, and SUSE send `rpm`.
  - When that file does not decide, `dpkg` on `PATH` sends `debian` and `rpm` on `PATH` sends `rpm`.
- Reply `retval`: one `Argus.Shared.SQT.Server` object. Both sides register that type before the call.
  - `pem_client_certificate` is the client certificate PEM.
  - `pem_ca_certificate` is the CA PEM.
  - `download_path` is the download URL path, including the extension. The server chooses it from the OS family.
  - `addresses` is the app-socket listen list, one `host:port` per line. `port` is that app-socket port, not the registration port the client dialed.
  - `name` is this server's host name. The client keeps that as the companies-list title. The saved connection key stays the address that accepted the registration.
  - The private key is not in the reply. The client already has it and stores it on the row.
  - The download address is not in the reply. The agent writes `download` as the host it connected to and `Argus.DOWNLOAD_PORT`.
- A matching pin replaces an active controller row for that username and hostname. The old row is removed, a live connection for it is closed, and the new certificate is saved. The server log says `replaced registration` with the login and machine name.
- The method is `server/Offering/Rpc.vala`. The agent calls it from `shared/Register.vala`.
- A matching pin broadcasts `event.pair` with action `done` and disconnects that registration client. The registration socket stays up. A rejected pin broadcasts `event.pair` with action `rejected`. The first queued `0000` for a certificate request broadcasts `event.pair` with action `pending`. A repeat of that request does not. The queued connection is not closed for silence. It closes when bulk registration is shut down, or when that row is rejected.

### `Offering.open`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `b`: `pending` false opens the six-digit PIN window; `pending` true opens the bulk provisional window.
- Opens the registration socket. PIN open publishes that port. Bulk open publishes that port only when `argusrm-server.lan` on the default gateway is an address this server would publish. The app socket stays as it is.
- Reply `retval` `as` when `pending` is false: index 0 is the six digits. Index 1 is the public IPv4 address, or empty when that lookup fails. Middle indices, if any, are `interface address` lines from the server broadcast, same as today. The last four strings are always the office-rebroadcast tail: pairing UUID, registration port as decimal text, IPv4 to advertise in the office, then `1` or `0` for whether the initiator should publish that record on its LAN.
- Reply `retval` `as` when `pending` is true: the four-string tail only, in the same order, plus `msg` `ok`.
- Bulk open then broadcasts `event.pair` action `open`. No arguments. No delay.
- The PIN lasts sixty seconds, until `Offering.enroll` accepts it, until `Offering.close`, or until this connection closes.
- A caller that is not a controller is `controller only`.
- The registration socket failing to bind is `registration socket did not bind`.
- The method is `server/Offering/Rpc.vala`. The controller calls it from `controller/dialog/Pairing.vala` and `controller/cli/Pin.vala`.

### `Offering.has_argusrm_dns`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- The server asks its default IPv4 gateway whether `argusrm-server.lan` is an address this server would publish.
- Reply `retval` `b`: true when one published address is that name, false when it is not. A miss is not an error. The registration desk is unchanged.
- **Bulk registration** calls it from `controller/tab/Register/Current.vala`, then calls `Offering.open` either way. A false reply is a warning that blind registration will not be accepted. Bulk `Offering.open` looks up the same name and skips mDNS when it is missing. PIN open does not call this and still publishes mDNS.
- A caller that is not a controller is `controller only`.
- The method is `server/Offering/Rpc.vala`.

### `Offering.is_bulk_open`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `b`: true while bulk registration is open (`pending` and not `polling`). False during a PIN window, after bulk registration is stopped, and while the desk is closed. The desk is unchanged.
- A caller that is not a controller is `controller only`.
- The method is `server/Offering/Rpc.vala`. The controller calls it from `controller/Window.vala` when the window opens, when the management connection returns, and when the registration page is selected.

### `Offering.auto_accept`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `b`: true turns auto accept on, false turns it off.
- Only while bulk registration is open (`pending` and not `polling`). Otherwise `bulk registration is not open`. The desk stays open. Rows already waiting are not accepted.
- Reply `retval` `b`: the flag after the call.
- Then every controller hears `event.pair` action `auto` with that same bool. There is no delay. The controller that set the flag applies the notice too.
- A caller that is not a controller is `controller only`.
- The method is `server/Offering/Rpc.vala`.

### `Offering.is_auto_accept`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `b`: true while auto accept is on. The desk is unchanged.
- A caller that is not a controller is `controller only`.
- The method is `server/Offering/Rpc.vala`.

### `Offering.close`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `b`: `pending` false closes the PIN window and disconnects the registration clients. `pending` true writes `Offering.reject` on every open registration connection, disconnects those clients, withdraws the broadcast, and leaves the registration socket up. Those pending rows are deleted two seconds later. The same two seconds later, while bulk registration is still stopped, every controller hears `event.pair` action `closed`. Agent rows that were accepted and have never connected are deleted immediately, and the app firewall is rebuilt.
- A caller that is not a controller is `controller only`.
- The method is `server/Offering/Rpc.vala`. The pairing dialog calls it when the header X closes the PIN window (`pending` false).

### `Offering.status`

- Socket: the registration socket with the provisional client certificate from `Offering.enroll`.
- Direction: agent calls the server.
- Arguments: none.
- Reply `msg`: `pending` while the fingerprint is in `agent_pending`; `accepted` after `Offering.accept` promoted the row to `agent` with `status = 1`; `rejected` after `Offering.reject` removed that pending row (client wipes local cert).
- No client certificate: `provisional certificate required`. Unknown fingerprint: `unknown registration`.
- The method is `server/Offering/Rpc.vala`.

### `Offering.ping`

- Socket: the registration connection that received `pending`.
- Direction: agent calls the server.
- Arguments: none.
- Reply `msg`: `ok`.
- The same connection stays open. Accept and reject write `Offering.accept` or `Offering.reject` on it.
- The method is `server/Offering/Rpc.vala`.

### `AgentService.hello` / `AgentService.status` / `AgentService.register`

- Socket: loopback TCP on `127.0.0.1`, ports 4142 through 4151. The service binds the first free port. The tray tries those ports in order. (`OLLMrpc.Transport.TcpListen` inside the Windows service.)
- Direction: `argus-tray.exe` calls `argus-agent.exe`.
- `AgentService.hello` `is`: protocol version, client name. Reply `msg`: `ok`.
- `AgentService.status`: no arguments. Reply `retval` `i`: status flags (`bit 0` connected, `bit 1` server newer than this agent (`Connection.client_newer`), `bits 2–6` `Argus.Shared.Register.Status`, `bit 7` the tray should say it is trying to reconnect, `bit 8` a remote desktop read is still running). Bit 7 stays set for 30 seconds after a saved server link drops. Bit 8 is clear when no desktop tunnel is open, and the tray hides **Disconnect remote control**. Reply `msg`: tray tip (same string as `tray_tip`). Reply `args` `si`: the attempt host, then seconds left in that 30 seconds (both empty / `0` when bit 7 is clear).
- `AgentService.retry`: no arguments. Reply `msg`: `ok`. Tries the management server again and leaves the registration as it is.
- `AgentService.register` `ss`: six-digit PIN, `host:port` (or empty to use browse). Reply `retval` `i`: `0` on success or `OLLMrpc.RpcErrorCode`.
- `AgentService.disconnect`: no arguments. Ends an active remote control session immediately at the signed-in user's request, stops the sharing helper, reports `FAIL_USER_DISCONNECTED`, and broadcasts `agent.desktop_active` `(false)`. Reply `msg`: `ok`.
- `AgentService.reset_registration`: no args, reply `msg`: `ok`. Clears saved registration and resumes browse listen.
- Notification `agent.desktop_active` `b`: `active` flag. Sent when remote control starts (`true`) and ends (`false`). While active, the tray updates its tooltip and adds a `Disconnect remote control` action.
- The handlers are in `agent/windows/TrayServer.vala`, called from `agent/windows/tray/Tray.vala`.

### `Registration.certificate`

- Socket: the Unix socket.
- Direction: privileged local enroll (`argusrm-server --give-me-a-certificate …`), root client to running daemon.
- Arguments `s`: controller OS login name, or **empty** for a managed agent on this host.
- Unix peer uid `0` required.
- Refuses an active row for the same role and host (controller: username + hostname; agent: hostname).
- Reply `retval` `o`: `Argus.Shared.SQT.Server` (PEM fields, `addresses`, optional `download` / `download_path` for agents).
- Controller row: `status = 0` until first TLS hello. Agent row: `status = 1`.
- [`server/Registration.vala`](../../server/Registration.vala).

### `Registration.deregister`

- Socket: the Unix socket, or the app socket.
- Direction: controller calls the server.
- Arguments `s`: a SHA256 fingerprint, or a username on the Unix socket.
- On the app socket the string must be that connection's certificate fingerprint. The matching controller row is deleted. A missing row is still success.
- On the Unix socket the peer uid must be `0`. The literal `agent` deletes active managed-agent rows (`is_controller = 0`, `status = 1`) for this host's hostname (Gtk **Remove on server** after local data was cleared). Sixty four lowercase hex digits delete that fingerprint. Any other string is a username and deletes every controller row for that username on this server's hostname (pending or active, any `ip`).
- An empty string is `fingerprint is required`. A Unix caller that is not root is `root is required`. A TLS fingerprint that is not the peer certificate is `fingerprint is required`.
- The method is `server/Registration.vala`.

### `RPC-Daemon.hello`

- Socket: the Unix socket, or the app socket.
- Direction: a controller or an agent calls the server. This is the first call on that socket.
- Arguments `iss`: the protocol number, the client name, and the client version (`Argus.VERSION`). The controller sends `1`, `argus-controller`, and its version. The agent sends `1`, `argus-agent`, and its version.
- Compared with `OLLMrpc.Daemon.compare` at depth 2. The last number is not compared. `0.1.60` and `0.1.59` are the same API. A different middle number, such as `0.2`, is a different API.
- A client newer on the first two numbers is refused. The error says both full versions.
- A client older on the first two numbers is accepted. `msg` is the warning sentence. The server also logs that warning.
- Reply `msg`: `ok` when the first two numbers match, otherwise the warning sentence.
- Reply `retval` depends on the caller. `argus-agent`, and any other client older than `0.1.148`, receives `s`, the server version. Those callers read it with `get_string`. A controller hello at `0.1.148` or newer receives `o`, an `OLLMrpc.Daemon`. `RPC-Daemon.resume` always returns that object. The client refuses when the server's first two numbers are older than its own, with the same sentence. An older client still connects and logs the warning.
- An accepted hello on the app socket stores that client version on the `agent` row. When the stored value changes, controllers are told with `event.agent` action `version`.
- An unknown certificate on the app socket is `certificate not registered` with `OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED`. The server then closes that socket.
- The method is `server/Daemon.vala`.

### `RPC-Daemon.resume`

- Socket: the management socket. Sent instead of `RPC-Daemon.hello` when the client set `allow_resume`. This includes the first connection, where the session UUID is empty.
- Direction: a controller or an agent calls the server. The first call on that socket.
- Arguments `isss`: the protocol number, the client name, the client version, and the session UUID from the previous resume, or empty.
- An empty UUID allocates a new one. A UUID this server still holds reuses its wire-name table, so the reconnect does not rebuild it.
- An accepted resume on the management socket stores that client version on the `agent` row, the same way hello does. When the stored value changes, controllers are told with `event.agent` action `version`.
- Reply `msg`: `ok`, or the version warning sentence.
- Reply `retval` `o`: an `OLLMrpc.Daemon` carrying the server version and the session UUID to send next time.
- An unknown certificate on the app socket is `certificate not registered` with `OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED`. The server then closes that socket.
- The method is `server/Daemon.vala`.

### `Agent.list`

- Socket: the Unix socket.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`, or `0` for every registered row (Agents grid).
- Reply `retval` `o`: an array of `Argus.Shared.Agent` rows. When `agent_id` is less than one, every row. When `agent_id` is greater than zero, zero or one row for that id. Unknown id returns an empty array.
- `status` is `1` when the machine is registered, and `0` while a controller registration is still pending.
- `created` is the unix time the row was registered.
- `last_connected` is the unix time of the latest app-socket session. `0` means it has never connected.
- `version` is the release from the last app-socket hello. Empty until that machine sends one.
- `parent_id` is the agent id of the machine this guest runs on. `0` means this row is not a guest, or the parent interface has not been stored yet. The server writes it when interface rows arrive. It is not sent by the agent.
- `connected` is true while that machine should read as online on the row. It is not a database column. New servers set it from `connection_status`.
- `connection_status` is an `Argus.Shared.ConnectionStatus` enum (`int`): committed link state (`OFFLINE`, `ONLINE`, `FLAPPING`, `FLAPPING_OFFLINE`, `FLAPPING_ONLINE`). Servers older than **0.1.158** omit it; controllers map `connected` when the server hello is older than **0.1.158**.
- The method is `server/SQT/Agent.vala`. `Store.MachineGeneral` calls `Agent.list` with the selected machine id for the **General** tab **Connection** expander when the server is older than 0.1.157.
- The command line prints `id` and `requester`.

### `Agent.remove`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent.id`.
- Deletes that row, writes `agent.removed` on its app socket, closes that socket, and refreshes the address allowlist.
- Broadcasts `event.agent` with action `removed`. No arguments.
- An unknown id is `unknown machine`. A caller that is not a controller is `controller only`.
- The method is `server/SQT/Agent.vala`.

### `Offering.reject`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `ai`: the ticked `agent_pending.id` values.
- Writes `Offering.reject` on each ticked row's open registration connection, disconnects that client, and replies `ok`. Those rows are deleted two seconds later. The certificate request is remembered until the next bulk open. The registration window stays open. The app firewall is not changed.
- An empty list is `nothing selected`. A caller that is not a controller is `controller only`.
- The method is `server/Offering/Rpc.vala`. The pairing dialog calls it from **Reject**.

### `Offering.accept`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `ai`: the ticked `agent_pending.id` values.
- Each ticked row becomes an `agent` row with `status` `1`, that fingerprint, and that address. The pending row is deleted. The app firewall is rebuilt from the allowlist. `Offering.accept` is then written on that row's open registration connection. The reply is `ok`. The registration window stays open.
- Broadcasts `event.agent` with action `accepted`.
- An empty list is `nothing selected`. A caller that is not a controller is `controller only`.
- The method is `server/Offering/Rpc.vala`. The pairing dialog calls it from **Accept**.

### `MonitorCheck.sync`

- Socket: agents send this on the app socket. The client certificate selects `agent.id`. The server accepts only active, non-controller agents.
- Direction: agent calls the server.
- Arguments `as`: the full list of available check names. The agent sends no ID, configuration files, or commands.
  - An empty name is rejected.
- Adds new names, restores returning names, and marks missing names deleted. Unchanged rows are not rewritten. An empty list marks all checks for that agent deleted.
- The Linux agent sends its audit when it connects, including at startup. It sends nothing if the scan fails or finds no checks.
- Reply `msg`: `ok` after applying the list. The updates are not wrapped in a transaction. Repeating the full list can repair a partially applied audit.
- The method is `server/SQT/MonitorCheck.vala`. The agent calls it from `agent/Connection.vala`.

### `MonitorCheck.schedule`

- Socket: the app socket. The client certificate selects `agent.id`. The server accepts only active, non-controller agents.
- Direction: agent calls the server.
- Argument `x`: `0` for the full enabled schedule, or the server cutoff from the last successful reply. A refresh includes changes in the cutoff second.
- Reply `msg`: `ok`. Reply `args` `x`: the new cutoff in Unix seconds, even when there are no rows.
- Reply `retval` `o`: an array of `Argus.MonitorService` rows, omitted when empty. Rows contain the machine's `check_id`, `check_name`, and effective timing settings. In a refresh, `enabled = 0` removes a check from the schedule.
- The handler is `server/SQT/MonitorCheck.vala`. The agent calls it from `agent/Monitoring/Schedule.vala` on connect and after [`agent.monitor_refresh`](#agentmonitor_refresh).

### `MonitorCheck.report`

- Socket: the app socket. The client certificate selects the agent. The server accepts only active, non-controller agents.
- Direction: agent calls the server.
- Argument `o`: one `Argus.MonitorState` with the check ID, latest status, and report sequence.
- Reply `msg`: `ok` after storing the result or acknowledging a duplicate or obsolete check.
- The issue start is the first reported non-OK result in the current problem. Confirmation and severity changes do not reset it. A reported OK clears it.
- The handler is `server/SQT/MonitorCheck.vala`. The agent sends pending results from `agent/Monitoring/Schedule.vala`.

### `MonitorCheck.issues`

- Socket: Unix socket or controller TLS connection. Agents cannot call it.
- Direction: controller calls the server.
- Arguments `i`: bitwise `states`. Bit `1 << current_state` selects that state. OK is `1`, Warning is `2`, Critical is `4`, Unknown is `8`. `0` returns every current state, including OK.
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorState` rows, omitted when no enabled check matches `states`.
  - The displayed severity comes from `current_state`. `hard_state` remains the separately confirmed status and does not gate the list.
  - The rows include the issue start, last report time, and plugin output. The list fills `view_check_name` and `view_service_description` from the related tables. Timestamps are Unix seconds.
  - Controllers at **0.1.158** or newer receive factual machine fields (`view_computer_name`, `view_parent_id`, `view_host`, `view_hostname`, `view_requester`) and derive `view_name` and `view_machine` on the row. Older controllers still receive `view_machine` as a single string (hostname, otherwise requester, otherwise the agent id).
  - `view_interval`, `view_timeout`, `view_retry`, and `view_attempts` are the global timing. `view_global_enabled` is true when that global row is enabled.
  - `view_overriding` is true when this machine stores its own description or timing. A disable that still has the column defaults is not an override. The stored values are `view_override_description`, `view_override_interval`, `view_override_timeout`, `view_override_retry`, and `view_override_attempts`.
  - `view_enabled` is true when the global default is on and this machine has no disable. `view_forced_off` is true when this machine has a saved disable.

### `MonitorCheck.check`

- Socket: controller Unix socket or authenticated controller app TLS socket.
- Direction: controller to server. Arguments `ai`: the check IDs from `MonitorCheck.issues`.
- Reply `msg`: `ok`. `retval` `ai`: accepted check IDs, omitted if none were sent. A missing ID had no live agent connection.

### `MonitorCheck.list`

- Socket: Unix socket or controller TLS connection. Agents cannot call it.
- Direction: controller calls the server.
- Argument `i`: `agent.id`. An id below 1 is `agent id is required`.
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorState` rows, omitted when that agent has no current checks.
  - One row per non-deleted check on that agent. OK, unchecked, and disabled checks are included.
  - `view_check_name` is the check name. Controllers at **0.1.158** or newer receive factual machine fields (`view_computer_name`, `view_parent_id`, `view_host`, `view_hostname`, `view_requester`) and derive `view_name` and `view_machine` on the row. Older controllers still receive `view_machine` as a single string (hostname, otherwise requester, otherwise the agent id).
  - `view_service_description` is the global description, or empty when that check has no saved defaults.
  - `view_interval`, `view_timeout`, `view_retry`, and `view_attempts` are the global timing. A check with no saved defaults uses 300, 10, 60, and 3.
  - `view_overriding` is true when this machine stores its own description or timing. A disable that still has the column defaults is not an override. The stored values are `view_override_description`, `view_override_interval`, `view_override_timeout`, `view_override_retry`, and `view_override_attempts`.
  - `current_state` is the latest report, or `-1` when the agent has not reported. Timestamps are Unix seconds. A missing timestamp is zero.
  - `view_enabled` is true only when the global default is on and this agent has no disable.
  - `view_global_enabled` is true when the global default is on.
  - `view_forced_off` is true when this agent has a saved disable.

### `MonitorCheck.enable`

- Socket: Unix socket or controller TLS connection. Agents cannot call it.
- Direction: controller calls the server.
- Arguments `aii`: check ids, then `enabled`. `0` removes each agent's disable so the check follows its global setting. `-1` stores a disable. Any other value is `Invalid monitor enabled settings.` and writes nothing.
- An unknown, deleted, or repeated id is `The agent check list has changed or contains invalid choices.` and writes nothing.
- The handler loads those checks in one query and their override rows in one query, then hashes the overrides by check id.
- An empty id list replies `ok` and writes nothing.
- Reply `msg`: `ok`. Global defaults, intervals, and descriptions are not modified.
- After a change, sends [`agent.monitor_refresh`](#agentmonitor_refresh) to each affected connected agent. A call that changes nothing sends no notification.

### `MonitorSummary.list`

- Socket: Unix socket or controller TLS connection. Agents cannot call it.
- Arguments: none.
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorSummary` rows, omitted when empty.
  - Each row gives the check name, distinct machine count, and enabled machine count. Get machine names from `MonitorSummary.assets`.
  - `service_description` is the saved global description, or empty before defaults are saved.
  - `settings` is an `Argus.MonitorService` object. An ID of `0` means no global defaults have been saved and the check starts disabled.

### `MonitorService.save`

- Socket: Unix socket or controller TLS connection. Agents cannot call it.
- Arguments `oo`: the global `Argus.MonitorService` settings and an array of changed `Argus.MonitorAsset` rows. Send an empty array to change only the global defaults.
  - The server finds the global row by `check_name` and applies the description, `enabled` (`0` or `1`), and timing settings. It ignores client-supplied IDs and audit fields.
  - For asset rows, only `check_id` and `enabled` are used. Send `-1` to save a disable or `0` to remove the override and follow the global setting.
- Reply `msg`: `ok` after saving the defaults and machine changes. Invalid settings or stale check IDs return an error before writing.
- After a change, sends [`agent.monitor_refresh`](#agentmonitor_refresh) to connected agents. Machine-only changes notify only the affected machines.

### `MonitorService.machine`

- Socket: Unix socket or controller TLS connection. Agents cannot call it.
- Argument `o`: one `Argus.MonitorService` for a machine. `check_id` is that machine's `monitor_check.id`. `check_name` is empty.
- A `check_interval_sec` below 1 clears the description and timing override. A disable row stays, with the column defaults. No row replies `ok` and writes nothing.
- Any other interval stores the description and timing. `enabled` `-1` disables the check on that machine. `0` or `1` lets it follow the global setting.
- A missing check is `The machine check list has changed or contains invalid choices.` Invalid timing is `Use positive timing values and a timeout of at most 4294967295 seconds.` An `enabled` outside `-1` to `1` is `Invalid monitor enabled settings.`
- Reply `msg`: `ok`. After a write, sends [`agent.monitor_refresh`](#agentmonitor_refresh) to that agent. The schedule uses this row's description and timing when it is not a plain disable.

### `MonitorResolution.save`

- Socket: Unix socket or controller TLS connection. Agents cannot call it.
- Arguments `sio`: `check_name`, then `monitor_check.id`, then the offered `Argus.MonitorResolution` rows.
- `check_id` `0` replaces the global rows for that name. A positive `check_id` replaces that machine's rows and stores an empty `check_name`.
- Each entry is one offered script: `script_id` and `is_automatic`. A script left out of the list is a deleted row. An empty list clears that check.
- At most one entry has `is_automatic` set. A second one is `Only one resolution can run automatically.`
- `check_id` below 1 with an empty name is `check name is required`. A missing machine check is `The machine check list has changed or contains invalid choices.` An unknown or repeated script is `The script list has changed or contains invalid choices.`
- Reply `msg`: `ok`.

### `MonitorSummary.assets`

- Socket: Unix socket or controller TLS connection. Agents cannot call it.
- Argument `s`: exact check name.
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorAsset` rows, empty when no machine offers the check. Controllers at **0.1.158** or newer receive `check_id`, `agent_id`, factual `view_*` machine fields, `enabled`, `current_state`, and the override columns; `view_name` and `view_machine` are derived on the row. Older controllers still receive `check_id`, `machine` (hostname fallback), `enabled`, and the override columns.
  - `current_state` is that machine’s latest result for this check. `-1` means unchecked.
  - `enabled`: `0` follows the global setting and `-1` disables the check on that machine.
  - `overriding` is true when that machine stores a description or timing that is not a plain disable.
  - `override_description`, `override_interval`, `override_timeout`, `override_retry`, and `override_attempts` are that stored row. They are empty and zero when `overriding` is false.

### `OSQuery.sync`

- Socket: the app socket. The client certificate is already on that connection. That certificate selects `agent.id`. The snapshot is stored against it.
- Direction: agent calls the server.
- Arguments `so`: the table name, then the array of row objects. One call per table.
- Tables: `system_info`, `cpu_info`, `logged_in_users`, `interface_addresses`, and `os_version`, then one package class, plus `package_updates` on Linux (`APT` / `DNF`) from `PackageMonitor.send_pending`. On APT, `Apt.History.send` posts `apt_explicit_install` from `Execute.send_startup` and again from `PackageMonitor.apt` after a dpkg change.
- The package class follows `os_version.package_manager`. APT sends `DebPackages`. DNF sends `RpmPackages`. WIN sends `Programs`. Any other value sends no package class.
- On Windows, before `Programs` sync the agent runs `ExeEnrichment` (`locate`, `enrich`, `attach`) and fills PE fields on each row when a path resolves: `file_sha256`, `signing_result`, `signer_cert_sha256`, `signer_subject_key_id`, `signer_publisher`, `signer_issuer`, `signer_serial`. An appx package whose manifest names no executable is stored with `signing_result` `NoExecutable`. Registry `publisher` is unchanged. Enrichment is cached per path in agent `win_file_identity` (`client_db`).
- A row left out of a standard table snapshot gets `deleted_dt`. For `PackageUpdates`, existing names keep their `since` time, new names are inserted, and names left out are deleted.
- `AptExplicitInstall` is not a snapshot. The batch is only names whose apt history `Start-Date` is after the agent watermark. The server inserts a new `(agent_id, name)` and keeps the first `installed_dt`. A name left out of the batch stays. An empty batch is not posted.
- The machine tables are posted even when the array is empty. After the first package send, an empty package query is not posted. An empty `PackageUpdates` list is posted when `UpdatesAvailable.check` succeeds with no updates.
- The row objects are `Argus.Shared.OSQuery`. The property name is the column name.
- Wire aliases: `SystemInfo`, `CpuInfo`, `LoggedInUsers`, `Users`, `Groups`, `UserGroups`, `InterfaceAddresses`, `OsVersion`, `DebPackages`, `RpmPackages`, `Programs`, `PackageUpdates`, `AptSources`, `AptExplicitInstall`.
- Reply `msg`: `ok`. An unknown name, a name that is not a row class, or a row the apply rejects is an error.
- `Execute.send_startup` posts the machine tables, then `Execute.send_packages`. A later package change posts `Execute.send_packages` again. `Initialize` installs `osqueryi` and does not query.

### `SystemInfo.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `ib`: `agent_id` and `join`. When `agent_id` is greater than zero, only that host is returned. `join` true includes that host's `os_version` and the distinct logged-in users on the row; false is `system_info` only.
- Reply `retval` `o`: an array of `SystemInfo` rows. One row per host that has sent `system_info` (and whose `agent_id` is still in `agent` when `agent_id` is zero).
- `os_version` and `logged_in_users` in that reply are included only when their `agent_id` is in `agent`.
- Startup deletes `system_info` rows whose `agent_id` is not in `agent`.
- With `join` true, the row also carries `logged-in-users`, `name` (`os_version.name`), `operating_system` (`name` and `version` combined), `major`, `minor`, `patch`, `build`, `platform`, `platform_like`, `codename`, `arch`, `os_updated`, `os_status`, `os_eol`, `os_latest`, `pkgs_updated`, `pkgs_status`, `pkgs_updates`, and `reboot_required`.
- `os_updated`, `os_status`, `os_eol`, and `os_latest` come from `os_releases`. `os_status` uses the NRPE severity codes: `0` up to date, `1` newer release available, `2` end of life, `-1` unchecked or unmatched.
- `pkgs_updated`, `pkgs_status`, and `pkgs_updates` come from `os_version` and `package_updates`. `pkgs_status` is `0` up to date, `2` updates waiting, or `-1` unchecked or unsupported.
- `logged-in-users` is `GROUP_CONCAT(DISTINCT logged_in_users.user)` excluding `login`, `reboot`, and `runlevel` (case-insensitive). A host with no `os_version` row, or no session, stays in the list and those fields are empty.
- `logged-in-users` is not a column of `system_info`. The list reads rows already stored. It does not ask the agent.
- With `join` true, the row also carries `kind` and `host`. They are not columns of `system_info`.
- `kind` is `LXC`, `virtual machine`, or empty. Empty is a computer. The Machines grid draws an icon for `LXC` and `virtual machine` and leaves a computer blank.
- `host` is the computer name of the parent machine. It is empty when `parent_id` is 0. The Machines grid has no Host column.
- `parent_id` is `agent.parent_id`. `0` means this row is not a guest, or the parent is not stored. It is not a column of `system_info`.
- `major`, `minor`, and `patch` are text here, so a missing row stays blank. They are not columns of `system_info`.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/SystemInfo.vala`. `Store.SystemInfo` calls `SystemInfo.list(0, true)` and `Store.MachineGeneral` calls `SystemInfo.list(agent_id, true)` when the server is older than 0.1.157. [5.8](plans/done/5.8-DONE-assets-page.md).

### `MachineGeneral.detail`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`.
- Reply `retval` `o`: one `Argus.MachineGeneralDetail` object. It carries the same slices as the six General tab list calls: `SystemInfo` (no join), `Argus.Agent` (with `connected` and `connection_status` set on the server), `OsVersion`, `OsReleases`, `Uptime`, and every `CpuInfo` row for that host ordered by `device_id`. An `agent_id` less than one returns empty defaults.
- `detail.os_version` also carries joined `os_status`, `os_eol`, and `os_latest` (same rules as `SystemInfo.list` with `join` true). `OsVersion.list` does not.
- A caller that is not a controller is `controller only`. Servers before 0.1.157 do not register this call.
- The method is `shared/SQV/MachineGeneral.vala`. The server handler is `server/SQV/MachineGeneral.vala`, which sets `connected` and `connection_status`. `Store.MachineGeneral` calls it when the hello version is 0.1.157 or newer; otherwise it keeps the separate list calls. A server older than 0.1.165 sets only `connected`; the controller maps that bool onto `connection_status`.

### `Company.load`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `o`: one `Argus.CompanyDetail` object. It carries the registered non-controller asset count, the updates-waiting count, the critical and warning counts, nested `Argus.CompanyPlatform` rows, nested critical `Argus.MonitorState` rows, nested warning `Argus.MonitorState` rows, `bulk_on`, `auto_accept`, and `waiting`. Warning rows include Warning and Unknown. `bulk_on` is true while bulk registration is open. `waiting` is the `agent_pending` count.
- Nested issue rows use the same order and machine fields as `MonitorCheck.issues`.
- A caller that is not a controller is `controller only`. Older controllers never send this call.
- The query is `Company.fill` in `shared/SQV/Company.vala`. The RPC handler is `load`. The server handler is `server/SQV/Company.vala`. `CompanyDashboard` calls `Company.load` for the first fill. Demo mode reads `fill`.

### `Company.assets`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `o`: one `Argus.CompanyDetail` object. It carries the registered non-controller asset count and nested `Argus.CompanyPlatform` rows. Each platform row is the OS name and the machine count.
- A caller that is not a controller is `controller only`. Older controllers never send this call.
- The query is `Company.fill_assets` in `shared/SQV/Company.vala`. The RPC handler is `assets`. The server handler is `server/SQV/Company.vala`. `CompanyDashboard` calls `Company.assets` when assets are dirty after the first fill. Demo mode reads `fill_assets`.

### `Company.updates`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `i`: how many machines have updates waiting.
- A caller that is not a controller is `controller only`. Older controllers never send this call.
- The query is `Company.fill_updates` in `shared/SQV/Company.vala`. The RPC handler is `updates`. The server handler is `server/SQV/Company.vala`. `CompanyDashboard` calls `Company.updates` when updates are dirty after the first fill. Demo mode reads `fill_updates`.

### `Company.issues`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `o`: one `Argus.CompanyDetail` object. It carries the critical and warning counts, nested critical `Argus.MonitorState` rows, and nested warning `Argus.MonitorState` rows. Warning rows include Warning and Unknown.
- Nested issue rows use the same order and machine fields as `MonitorCheck.issues`.
- A caller that is not a controller is `controller only`. Older controllers never send this call.
- The query is `Company.fill_issues` in `shared/SQV/Company.vala`. The RPC handler is `issues`. The server handler is `server/SQV/Company.vala`. `CompanyDashboard` calls `Company.issues` when issues are dirty after the first fill. Demo mode reads `fill_issues`.

### `MachineSheet.sheet`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `o`: an array of `MachineSheet` rows. One row per host that has sent `system_info` and whose `agent_id` is still in `agent`. The columns are the General page: `system_info`, the agent connection, `os_version`, the matching `os_releases` row, `uptime`, and the first `cpu_info` row ordered by `device_id`. `cpu_count` is how many processors that host has. Later processors stay on the General tab.
- `connected` is true while that machine's app socket is open. It is not a column. `last_connected` is the unix time on `agent`.
- `logged_in_users` is the same distinct sessions as `SystemInfo.list`.
- `os_major`, `os_minor`, and `os_patch` are text, so a missing `os_version` stays blank. `release_major` and `release_minor` are text for the same reason.
- `pkgs_status` is the General tab code: `1` up to date, `0` updates waiting, `-1` unchecked. `os_status` is the Machines list code: `1` up to date, `2` update available, `0` end of life, `-1` unchecked or unmatched. `os_latest` is the newest released version for that platform.
- A caller that is not a controller is `controller only`. Older controllers do not call this.
- The method is `shared/SQV/MachineSheet.vala`. The server handler is `server/SQV/MachineSheet.vala`, which sets `connected`. The Machines list uses it to write the spreadsheet. Demo mode reads the same query.

### `OsVersion.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`.
- Reply `retval` `o`: an array of `OsVersion` rows (`deleted_dt = 0`) for that `agent_id`. An `agent_id` less than one returns an empty array.
- `pkgs_status` uses the same codes as `SystemInfo.list`: `0` up to date, `2` updates waiting, `-1` unchecked or unsupported.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/OsVersion.vala`. `Store.MachineGeneral` calls it when the server is older than 0.1.157.

### `OsReleases.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`.
- Reply `retval` `o`: an array containing zero or one `OsReleases` row matching that host's `os_version` (`platform`, `major`, `minor`, with `os_version.deleted_dt = 0`). An `agent_id` less than one returns an empty array.
- A caller that is not a controller is `controller only`.
- The method is `shared/OsReleases.vala`. `Store.MachineGeneral` and `Store.SystemInfo` call it when the server is older than 0.1.157.

### `CpuInfo.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`.
- Reply `retval` `o`: an array of `CpuInfo` rows (`deleted_dt = 0`) for that `agent_id` when `agent_id` is in `agent`, ordered by `device_id`. An `agent_id` less than one returns an empty array.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/CpuInfo.vala`. `Store.MachineGeneral` calls it for the per-machine **General** tab (one key-value block per processor) when the server is older than 0.1.157.

### `Uptime.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`.
- Reply `retval` `o`: an array of `Uptime` rows (`deleted_dt = 0`) for that `agent_id` when `agent_id` is in `agent`. An `agent_id` less than one returns an empty array. Osquery returns one row per host.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/Uptime.vala`. `Store.MachineGeneral` calls it for the per-machine **General** tab **Uptime** expander when the server is older than 0.1.157.

### `Mounts.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`.
- Reply `retval` `o`: an array of `Mounts` rows (`deleted_dt = 0`) for that `agent_id` when `agent_id` is in `agent`, ordered by `path`. An `agent_id` less than one returns an empty array.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/Mounts.vala`. `Store.Mounts` calls it for the per-machine **Storage** tab.

### `LoggedInUsers.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`.
- Reply `retval` `o`: an array of `LoggedInUsers` rows (`deleted_dt = 0`) for that `agent_id` when `agent_id` is in `agent`, ordered by `time DESC, user`. An `agent_id` less than one returns an empty array.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/LoggedInUsers.vala`. Used by `SystemInfo.list` and `Users.list` joins; no dedicated controller tab after the Users change.

### `Users.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`.
- Reply `retval` `o`: an array of `Users` rows (`deleted_dt = 0`) for that `agent_id` when `agent_id` is in `agent`, ordered by `uid, username`. Stored columns are the osquery `users` fields plus audit timestamps. Joined (not stored): `gid_groupname` (primary `groups.groupname`), `logged_in_users_time` (`MAX` of live `logged_in_users.time` for that username), `groups_groupnames` (`GROUP_CONCAT` of member `groups.groupname` via live `user_groups`). An `agent_id` less than one returns an empty array.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/Users.vala`. `Store.Users` calls it. The columns are `columns/users.csv`.

### `Groups.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`.
- Reply `retval` `o`: an array of `Groups` rows (`deleted_dt = 0`) for that `agent_id` when `agent_id` is in `agent`, ordered by `gid, groupname`. Stored columns are the osquery `groups` fields plus audit timestamps. Derived (not stored): `member_count` (`COUNT(DISTINCT user_groups.uid)` for live memberships of live users); `users_uid_ge_1000_member_count` (same join, counting only members with `uid >= 1000` and `uid != 65534`). An `agent_id` less than one returns an empty array.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/Groups.vala`. `Store.Groups` calls it. The columns are `columns/groups.csv`.

### `InterfaceAddresses.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `i`: `agent_id`.
- Reply `retval` `o`: an array of `InterfaceAddresses` rows (`deleted_dt = 0`) for that `agent_id` when `agent_id` is in `agent`, ordered by `interface, address`. An `agent_id` less than one returns an empty array.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/InterfaceAddresses.vala`. `Store.InterfaceAddresses` calls it.
- Each row also carries `mac`, `gateway_mac`, and `lxc`. An older agent omits them and they stay empty. `mac` is `interface_details.mac`. `gateway_mac` is the container's Ethernet default-gateway ARP MAC. `lxc` is 1 when `/dev/.lxc-boot-id` exists.

### `DebPackages.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `ii`: `agent_id`, `since`. `agent_id` zero is every agent, one row per package name. Greater than zero is that agent's stored rows, and the added-up columns are not filled. `since` zero leaves out a row whose `deleted_dt` is set. A later `since` returns every stored row whose `added_dt`, `updated_dt`, or `deleted_dt` is after that time, including a deleted row. That reply is not the added-up list.
- Reply `retval` `o`: an array of `DebPackages` rows. A host whose `agent_id` is not in `agent` is left out.
- When `since` is zero, the reply fills `update_since` from `package_updates` (`0` when no update is waiting), `update_status` (`1` when that update is waiting, `0` otherwise), and `explicit` and `leaf`. When `agent_id` is greater than zero it also fills `installed_dt` from `apt_explicit_install` (`0` when that name was not an explicit install). When `agent_id` and `since` are zero, the reply also fills `arch`, `section`, `priority`, `source`, `maintainer`, `min_version`, `max_version`, `max_size`, and `installed`. Those are not stored columns. `min_version` and `max_version` are the minimum and maximum of `version`, a hyphen, and `revision`. An empty revision leaves the trailing hyphen.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/DebPackages.vala`. `Store.DebPackages` calls it. The columns are `columns/deb_packages.csv`. [5.9](plans/done/5.9-DONE-assets-software.md).

### `RpmPackages.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `ii`: `agent_id`, `since`. `agent_id` zero is every agent, one row per package name. Greater than zero is that agent's stored rows, and the added-up columns are not filled. `since` zero leaves out a row whose `deleted_dt` is set. A later `since` returns every stored row whose `added_dt`, `updated_dt`, or `deleted_dt` is after that time, including a deleted row. That reply is not the added-up list.
- Reply `retval` `o`: an array of `RpmPackages` rows. A host whose `agent_id` is not in `agent` is left out.
- When `since` is zero, the reply fills `update_since` from `package_updates` (`0` when no update is waiting) and `update_status` (`1` when that update is waiting, `0` otherwise). When `agent_id` and `since` are zero, the reply also fills `arch`, `package_group`, `source`, `vendor`, `min_version`, `max_version`, `max_size`, and `installed`. Those are not stored columns. `min_version` and `max_version` are the minimum and maximum of `epoch`, a colon, `version`, a hyphen, and `release`.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/RpmPackages.vala`. `Store.RpmPackages` calls it. The columns are `columns/rpm_packages.csv`. [5.9](plans/done/5.9-DONE-assets-software.md).

### `Programs.list`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `ii`: `agent_id`, `since`. `since` zero is the current list, one row per `source` and `name`. `agent_id` zero is every agent. Greater than zero is that one machine. Programs that share a certificate, a version, and a file hash are one row, and `name` joins those names. Services that share a file hash are one row, and `name` joins those names. The reply includes that `agent_id`, `version` (the highest version in the group), and `file_sha256`, `signing_result`, `signer_cert_sha256`, `signer_subject_key_id`, `signer_publisher`, `signer_issuer`, and `signer_serial`. A group with more than one distinct value joins them. `since` zero leaves out a row whose `deleted_dt` is set. A service is left out of that current list when a live `source` `programs` row has the same name, ignoring ASCII case. The every-agent list matches any agent. One machine matches that agent. A service with no matching program stays. A later `since` returns every stored row whose `added_dt`, `updated_dt`, or `deleted_dt` is after that time, including a deleted row. That reply is not the added-up list.
- Reply `retval` `o`: an array of `Programs` rows. On the every-agent list, a host whose `agent_id` is not in `agent` is left out.
- When `since` is zero, the reply fills `source`, `publisher`, `language`, `identifying_number`, `install_date`, `install_location`, `install_source`, `uninstall_string`, `architecture`, `scope`, `user_account`, `extra`, `min_version`, `max_version`, `installed`, and `uninstall_count`. Rows are grouped by `source` and `name`. The added columns are not stored. `uninstall_count` is how many of those machines have an uninstall string, or an Appx install location. On one machine that count is `0` or `1`, and the reply also fills `file_sha256`, `signing_result`, `signer_cert_sha256`, `signer_subject_key_id`, `signer_publisher`, `signer_issuer`, and `signer_serial`. Both current lists also fill `rating` from `program_class`. That is a `Rating` number: `1` system, `2` installed, `3` unknown, `4` bad. A row with no category is `0`.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/Programs.vala`. `Store.Programs` calls it. The columns are `columns/programs.csv`. [5.9](plans/done/5.9-DONE-assets-software.md).

### `Programs.refresh`

- Socket: the connected agent's app socket. Direction: server to agent.
- Arguments: none. Reply: none.
- Sent from `Task.finish` when the ended target belongs to a task whose `dist_version_id` is greater than zero. The agent runs `Programs.send`. That posts `OSQuery.sync` for class `Programs`. The Linux stand-in returns without a query.

### `PackageUpdates.refresh`

- Socket: the connected agent's app socket. Direction: server to agent.
- Arguments: none. Reply: none.
- Sent from `Task.finish` when the ended target's script `app` is `apt` or `dnf` and its `action` is `update` or `upgrade`. The Linux agent runs `PackageMonitor.send_pending`. That posts `OSQuery.sync` for class `PackageUpdates`. The Windows agent ignores the note.

### `Programs.machines`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `ss`: exact `programs.name`, then `programs.source`. An empty `source` matches every source.
- Reply `retval` `o`: an array of live `Programs` rows (`deleted_dt = 0`) for that `name` and `source` whose `agent_id` is in `agent`, ordered by `agent_id`, with `uninstall_count` set to `1` when `uninstall_string` is non-empty.
- A caller that is not a controller is `controller only`.
- The method is `shared/OSQuery/Programs.vala`.

### `ProgramMatrix.matrix`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `o`: an array of `ProgramMatrix` rows. One row per `agent_id`, `source`, and stored display name. `version` is the highest version on that machine. `machine` is `system_info.computer_name`, or the agent hostname, requester, or id. `logged_in_users` is the distinct live sessions, excluding `login`, `reboot`, and `runlevel`. `operating_system` is the joined `os_version` name and version. `publisher` is filled. `rating` comes from `program_class` (`0` when that pair has no category). The same rows `Programs.list` leaves out stay out. A service on a machine that also has a `programs` row of the same name stays out. `identifying_number` is the service key. A per-user key ends with an underscore and a hex id. The spreadsheet joins rows that share that key, drops the suffix, and shows the display name that matches the controller language. A Chinese controller shows the Chinese name. Any other controller shows the ASCII name. When that language was not collected, the spreadsheet shows the name it has. A host whose `agent_id` is not in `agent` is left out. A Windows machine with no remaining package is one row with an empty `source` and `name`. Ordered by `source`, `name`, then `agent_id`, with those empty machine rows after the packages.
- A caller that is not a controller is `controller only`.
- The method is `shared/SQV/ProgramMatrix.vala`. The Windows Software page uses it to write the version spreadsheet.

### `ProgramClass.classify`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `iS`: the `ProgramClass.Rating` number, then one key per selected software-tab row. `1` is system, `2` is installed, `3` is unknown, `4` is bad. Each key is `source`, a newline, and `name`. That pair is the row on the Software page. The number is stored in `program_class`, not on `programs`.
- Reply: empty success. A caller that is not a controller is `controller only`. Another category is `Unknown category`. A key with no source is `The row has no source and name`.
- The method is `shared/OSQuery/ProgramClass.vala`. The Windows lists call it from the category footer.

### `PackageMachine.machines`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `sss`: exact package name, `kind`, and `source`. `kind` is `deb`, `rpm`, or `programs`. `source` is `programs.source` for a Windows row, or empty for Debian and RPM.
- Reply `retval` `o`: an array of `PackageMachine` rows. One row per agent still in `agent` that has a live row of that name. A Windows call with a non-empty `source` keeps that `programs.source`. The machine name is `system_info.computer_name`, or the agent hostname, requester, or id. `logged_in_users` is the distinct live sessions excluding `login`, `reboot`, and `runlevel` (case-insensitive). Debian `version` is version and revision. RPM `version` is epoch, version, and release. Windows `version` is `programs.version`. `update_since` is the earliest `package_updates.since` for that name on that agent, or zero when none is waiting. `uninstall_string` is the Windows uninstall command, or empty. Ordered by the machine name.
- A caller that is not a controller is `controller only`. An unknown `kind` is `unknown package list`.
- The method is `server/SQV/PackageMachine.vala`. `Store.PackageMachines` calls it. The Software dialog is `controller/dialog/PackageMachines.vala`.

### `AptDepends.removed`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `s`: exact `apt_pkg.name`.
- Reply `retval` `o`: an array of `AptDepends` rows. Each name is a package that depends on that name, or that depends on one of those, through Depends and Pre-Depends. The named package is not a row. An unknown name is an empty array. The same edge in more than one `apt_url` is one row. The column view sorts the names.
- A caller that is not a controller is `controller only`.
- The method is `server/SQV/AptDepends.vala`. `Store.AptDepends` calls it. Holding Remove on the Debian Software grid opens `controller/dialog/AptDepends.vala`.

### `Process.watch`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `ib`: `agent_id`, then enable. True refreshes that controller's watch time. False drops that controller.
- Reply `msg` `ok`. Nothing is written to the database.
- A signal older than two minutes is forgotten. The first fresh watcher sends `agent.osquery_watch` with action `start` to that agent, when the agent's app socket is open.
- A caller that is not a controller is `controller only`.
- The method is `server/SQT/Process.vala`. The Processes tab calls it when that tab exists.

### `Process.report`

- Socket: the app socket.
- Direction: agent calls the server.
- Arguments: none.
- Reply `msg` `keep` while a controller signal for this agent is fresher than two minutes. Otherwise `msg` `stop`.
- A controller, or an agent id below one, is `agent only`.
- The method is `server/SQT/Process.vala`. The agent calls it once a minute after `agent.osquery_watch` start.

---

## Downloads

Not an RPC call. The download socket only accepts an HTTP GET.

- The agent fetches with a standard HTTP GET over TLS. The client certificate authenticates it. The server allows or refuses that certificate.
- The URL is `https://` plus the registration host, `Argus.DOWNLOAD_PORT`, and the URL path from registration. The saved basename is that path's last segment.
- `Download.get` is not this fetch. `OLLMrpc.Transport.HttpClient` posts an RPC body. It is not this GET.

---

## Notifications

The server sends these. There is no reply. A broadcast goes to every connection. A client notification goes to one connection. Both are one `OLLMrpc.Notification`, and nothing on it says which delivery was used. The call that writes it does.

`agent/Application.vala` listens after the TLS connection opens. `agent.task.run` runs an `Argus.Task`. `agent.run` runs an `Argus.Command`. `agent.send` follows up on one. `agent.removed` deletes the stored certificate. Any other method returns.

### `Argus.Command`

The object on `agent.run`. The wire name is `Argus.Command`. Linux and Windows each register that alias. The build compiles one of them.

- `identifier` `i`, `command` `s`, `environment` `as`, `cwd` `s`.
- Each environment entry is `NAME=value`. An empty `cwd` or an empty `environment` inherits the agent process.
- Linux runs `sh -c`. Windows runs `cmd.exe /c`. Android does not spawn. It sends `Command.stdout` with an empty chunk.

### `event.pair`

Broadcast. `Offering.enroll` sends it. No reply.

- Arguments `isssb` for action `done`, `rejected`, or `pending`: the `agent_pending` id, the peer address, the machine name, the certificate fingerprint, and true when this request replaces an accepted agent with the same registration request.
- `done` means the pin was accepted. `rejected` means the pin was refused. `pending` means a flagged `0000` was queued.
- An already stored registration request is not enrolled again. The enroll reply is `This machine is already registered.`
- Action `stalled` means the accepted agent did not connect. Argument `s`: the fingerprint.
- Action `closed` means bulk registration stopped. No arguments. `Offering.close` with `pending` true sends it two seconds later, and only while that desk is still stopped. The controller that stopped it has already cleared its own screen and ignores this notice.
- Action `open` means bulk registration opened. No arguments. `Offering.open` with `pending` true sends it.
- Action `auto`: `Offering.auto_accept` changed the flag. Argument `b`: the flag now. No delay.
- Action `completing`: a new enroll while auto accept is on. Same `isssb` arguments as `pending`. The server has accepted that row. It does not also send `pending` for that enroll.
- The pairing dialog and `argusrm-controller --pin` listen for it. The agent page reloads on `done`.

### `event.agent`

Broadcast on the app socket. No reply.

- Action `connected`: a known certificate joined. Argument `s`: that certificate fingerprint.
- Action `disconnected`: that socket stopped. No arguments.
- Action `flapping`: the app socket toggled again during the 30 s defer window. No arguments.
- Action `accepted`: `Offering.accept` made a pending certificate permanent. No arguments.
- Action `removed`: `Agent.remove` deleted that machine. No arguments.
- The agent page reloads on this notification.

### `event.task`

Broadcast when a task is queued, started, or ended. No reply.

- Action: `queued`, `started`, or `ended`.

### `event.osquery`

Broadcast after every successful `OSQuery.sync`. No reply.

- Arguments `i`: `agent_id` of the connection that posted the sync.
- Action: the sync class name (`DebPackages`, `SystemInfo`, and the other table names).
- The controller relays this as `Application.db_changed`. Listeners filter on `action`.

### `agent.removed`

Client notification on the machine `Agent.remove` is deleting. No reply.

- Arguments: none.
- The agent deletes its stored `client.pem`. The server then closes that socket.

### `agent.task.run`

Client notification. `server/SQT/Task.run` sends it. No reply.

- Arguments `o`: one `Argus.Task`.
- The task carries `command`, `args`, `dist_version_id`, and the dispatch fields `download_path` `s`, `identifier` `i`, `environment` `as`, and `cwd` `s`. `args` is a variant string array. It is sent when the agent hello version is 0.1.154 or newer. The other four fields are not SQLite columns.

### `agent.run`

Client notification for a direct command. Tests and older callers use it. The task scheduler does not. No reply.

- Arguments `o`: one `Argus.Command`.

### `agent.osquery_watch`

Client notification on the agent a controller has started watching. No reply.

- Action: `start`. Arguments: none.
- The agent calls `Process.report` once a minute. `keep` continues. `stop`, or a lost socket, ends the tick. There is no stop notification.

### `agent.monitor_refresh`

Client notification on the connected agent's app socket. No reply.

- Arguments: none.
- Sent after `MonitorService.save` changes defaults or a machine override. The agent queues a [`MonitorCheck.schedule`](#monitorcheckschedule) pull using its last cutoff.

### `agent.monitor_check`

Client notification on the owning agent's app socket. No reply.

- Arguments `i`: one accepted check id.
- `Task.finish` sends the same notification when that task's `post_exec_check` matches a live check on the machine that just finished.

### `agent.send`

Client notification. A follow-up on a running command. No reply.

- Arguments `is`: the command `identifier`, then the text.
- `Command.send` writes that text to the command's stdin. Android logs it and does not write.
- `Notification.id` is a different int. It is not this identifier.

### `agent.status`

Broadcast from `AgentService` on the loopback TCP port the service bound (4142 through 4151) to connected `argus-tray.exe` clients. No reply.

- Arguments `issi`: status flags, tip, attempt host, seconds left.
- The flags use the same bits as `AgentService.status`. Bit 7 is the 30 second reconnect window. Bit 8 is a live remote desktop read. The host is empty and the seconds are `0` when bit 7 is clear.

## Server, after those calls

The agent does not send these. The handler is `server/Command.vala`.

Each `Command.stdout` chunk is appended to a file, and each `Command.stderr` chunk to the stderr file. `Command.stdin` appends the command line after the child has spawned. `Command.send` appends its text to the stdin file. `Task.run` stores the files under `localstatedir/log/argusrm/commands/yyyy/mm/dd/` from the day the command starts. The default directory is `/var/log/argusrm`. The file is `{agent.id}-{identifier}` plus `.stdin`, `.stdout`, or `.stderr`. An identifier less than `1` is refused.

### `controller.stdin`

Notification on the controller connection that is watching the run, when that connection is still up. No reply.

- Arguments `is`: identifier, then the command line.
- Sent after `Command.stdin`. An unwatched target does not send one.

### `controller.stdout`

Notification on the controller connection that initialized the run, when that connection is still up. No reply.

- Arguments `is`: identifier, then that stdout chunk.
- Sent after each `Command.stdout`.

### `controller.stderr`

Notification on the controller connection that initialized the run, when that connection is still up. No reply.

- Arguments `is`: identifier, then that stderr chunk.
- Sent after each `Command.stderr`.

### `controller.ended`

Notification on the controller connection that initialized the run, when that connection is still up. No reply.

- Arguments `i`: identifier.
- Sent after `Command.ended`. The server has stored the exit code on the task target.

### `controller.monitor_checked`

Notification on the controller socket that submitted `MonitorCheck.check`. No reply.

- Arguments `o`: the saved `Argus.MonitorState`, including its `check_id` and issue display fields. Controllers at **0.1.158** or newer receive the same factual machine fields as `MonitorCheck.issues`. Older controllers still receive `view_machine` as a single string.
- Sent after `MonitorCheck.report` stores a result for a check id that `MonitorCheck.check` accepted.

## Calls the agent sends for a run

The agent sends these on the app socket while a command is running. Each one is a call, and the server replies.

### `Command.stdin`

- Socket: the app socket. The agent calls the server after the child has been spawned.
- Arguments `is`: identifier, then the command line. The text has a trailing newline. A failed spawn does not send it.
- Reply: the server appends that line to the stdin log.

### `Command.stdout`

- Socket: the app socket. The agent calls the server as stdout arrives.
- Arguments `is`: identifier, then that stdout chunk. The command is not resent.
- Reply: the server appends the chunk to the stdout log.

### `Command.stderr`

- Socket: the app socket. The agent calls the server as stderr arrives.
- Arguments `is`: identifier, then that stderr chunk. The command is not resent.
- Reply: the server appends the chunk to the stderr log.

### `Command.ended`

- Socket: the app socket. The agent calls the server when the child is dead.
- Arguments `ii`: identifier, then the exit code.
- Reply: the server stores that code on the task target and writes `controller.ended`.

## Remote desktop

Socket: the app socket, and a second connection to that same port. There is no other listen.

### `Relay.join`

- Socket: the second connection.
- Arguments `s`: `agent` or `view`.
- Reply: empty success. The server stores that connection for the role.
- The first connection does not call this. Desktop bytes do not travel on this call.

### `Relay.write`

- Socket: the stream connection.
- Arguments `ay`: one desktop chunk.
- Reply: empty success, then notification `relay.data` on the other stream connection with that `ay`.
- Not sent on the first connection.

### `relay.data`

Notification on the other stream connection. No reply.

- Arguments `ay`: the chunk from `Relay.write`.

### `Relay.start`

- Socket: the app socket. The first connection. A controller calls the server.
- Arguments `i`: `agent.id`.
- Reply: empty success. The server writes notification `relay.start` on that agent's app connection. That notification has no arguments and is not the desktop.
- A disconnected agent is `The machine is not connected.` A request that is not on the machine socket is `The desktop request did not arrive on the server's machine socket.` A caller that is not a controller is `controller only`.
- When that agent has already joined, the reply is followed by `relay.ticket` (when a Remote Assistance ticket is active) and `relay.ready` on this controller connection.

### `relay.start`

Notification on the agent's app connection. No reply.

- Arguments: none.
- When a user is signed in, the Windows agent requests consent via `argus-tray` and starts `IRDPSRAPISharingSession`. When nobody is signed in, it enables TermService on supported editions and opens the second connection.

### `Relay.stop`

- Socket: the app socket. The first connection. A controller calls the server when closing an RDP tab.
- Arguments `i`: `agent.id`.
- Reply: empty success. The server clears the seat and writes notification `relay.stop` on that agent's app connection.
- A caller that is not a controller is `controller only`.

### `relay.stop`

Notification on the agent's app connection. No reply.

- Arguments: none.
- The Windows agent retires its tunnel, stops any active desktop-sharing helper, and broadcasts `agent.desktop_active` `(false)` to `argus-tray`.

### `Relay.ticket`

- Socket: the app socket. The agent's first connection. The Windows agent calls the server before opening its second connection.
- Arguments `ss`: RACS2 connection string XML, then the one-time invitation password. Both are empty for unattended TermService.
- Reply: empty success. A caller that is not that agent is `The desktop ticket did not arrive on the agent's socket.`

### `relay.ticket`

Notification on the controller connection that called `Relay.start`, sent immediately before `relay.ready` when taking over a signed-in desktop. No reply.

- Arguments `iss`: `agent.id`, RACS2 connection string XML, one-time invitation password.

### `relay.ready`

Notification on the controller connection that called `Relay.start`. No reply.

- Arguments `i`: `agent.id`.
- The stream has started. This is not the desktop bytes.

### `Relay.report`

- Socket: the app socket. The agent's first connection. The agent calls the server. The server also forwards a step it already knows without this call.
- Arguments `ii`: `Argus.Rdp.State`, then the attempt. Attempt `0` is the first time. Attempt `1` is "Trying 1 of 3".
- Reply: empty success. A caller that is not that agent is `The desktop report did not arrive on the agent's socket.`
- The server writes `relay.status` on the controller connection that called `Relay.start`. That write is that one socket.

### `relay.status`

Notification on the controller connection that called `Relay.start`. Other controllers and the agent do not receive it. No reply.

- Arguments `iii`: `agent.id`, `Argus.Rdp.State`, attempt.
- The controller shows `Argus.Rdp.State.line`. The wire value is the enum, not that sentence.
- The server log line is `relay.status` plus `Argus.Rdp.State.to_string`.

### `Relay.view`

- Socket: the controller's second connection to the same port.
- Arguments `i`: `agent.id`.
- Reply: empty success, then both sides are forwarded.
- A view that arrives after a byte has already been forwarded gets no reply until `Relay.fresh`. The server writes `relay.cut` on that agent's app connection.

### `relay.cut`

Notification on the agent's app connection. No reply.

- Arguments: none.
- The agent closes its connection to Windows, opens a new one, and calls `Relay.fresh`.

### `Relay.fresh`

- Socket: the agent stream connection.
- Arguments: none.
- Reply: empty success. The held `Relay.view` is answered. Forwarding starts at the next byte, which is the first byte of the new Windows connection.
- The server does not read Remote Desktop messages to find this cut.

## Tasks

Controller calls, except `Task.agent_boot`. A caller that is not a controller is `controller only`.

`ai` in `OLLMrpc.args` is the array, then its length. `Task.submit` is `OLLMrpc.args("oaib", task, ids, ids.length, false)`. `Task.target` is `OLLMrpc.args("iai", task_id, agents, agents.length)`. The method still receives `int[]`.

### `ScriptRepository.clone`

- Arguments `o`: one `Argus.ScriptRepository` with the URL, optional alias, and credentials.
- Reply `o`: the stored row. The checkout runs first. The row is written only after that succeeds.

### `ScriptRepository.pull`

- Arguments `i`: repository id.
- Reply: the clone is updated.

### `ScriptRepository.remove`

- Arguments `i`: repository id.
- Reply: the clone and its row are removed.

### `ScriptRepository.list`

- Arguments: none.
- Reply `o`: the clone rows. `scripts/` is not in this list. An empty list has no `retval`.

### `Script.create`

- Arguments `ss`: a path below `scripts/`, then the file body.
- Reply `o`: the stored `script` row.
- An absolute path, an empty path, or a path that already exists is `invalid path` or `already exists`.

### `Script.update`

- Arguments `is`: `script.id`, then the new body.
- Reply `o`: the updated `script` row.
- A row that is not a local `scripts/` file is `unknown local script`.

### `Script.read`

- Arguments `i`: `script.id`.
- Reply `s`: the file body.

### `Script.list`

- Arguments `i`: repository id, or `0` for `scripts/`.
- Reply `o`: the script rows in that repository. An empty list has no `retval`.

### `Script.search`

- Arguments `sss`: `platform`, `app`, `action`. An empty string matches any value.
- Reply `o`: the live script rows. Repository `0` comes first. An empty list has no `retval`.

### `Script.resolutions`

- Arguments `si`: `check_name`, then `monitor_check.id`.
- `check_id` `0` uses the global `monitor_resolution` rows for that name. A positive `check_id` uses that machine's rows.
- Reply `o`: the live `script` rows as `Argus.Script`.
- `resolution_is_selected` is true when a live resolution row offers that script. `resolution_is_automatic` is that row's flag, or false when the script is not offered. Both are join fields on `Argus.Script`, not stored columns of `script`.
- `check_id` below 1 with an empty name is `check name is required`.

### `Script.offered`

- Arguments `si`: `check_name`, then `monitor_check.id`.
- A positive `check_id` uses that machine's `monitor_resolution` rows. When that machine has no live resolution rows, the call uses the global rows for `check_name`. `check_id` `0` uses those global rows.
- Reply `o`: the live `script` rows that those resolution rows offer, as `Argus.Script`. An empty list has no `retval`.
- An empty `check_name` is `check name is required`.

### `Script.enable`

- Arguments `ii`: `script.id`, then `agent.id`.
- Reply `o`: the `script_perm` row.
- An unknown script or agent is `unknown script or agent`.

### `Script.disable`

- Arguments `ii`: `script.id`, then `agent.id`.
- Reply `msg`: `ok`.

### `Script.agents`

- Arguments `i`: `script.id`.
- Reply `o`: the `script_perm` rows for that script. An empty list has no `retval`.

### `Distributable.list`

- Arguments: none.
- Reply `o`: live `distributable` rows, one per product, with `version`, `size`, `version_id`, and `filename` from the latest live `distributable_version`.
- A row with `deleted_dt` set is absent. Osquery in the package store is not a row.

### `Distributable.archive`

- Arguments `i`: `distributable.id`.
- Reply: that row's `deleted_dt` and `updated_dt` are set. The file stays in the package store.

### `Distributable.begin`

- Arguments `sx`: file name, then size in bytes.
- Reply `i`: an upload id. The unix time plus a sequence, so two uploads in the same second differ.
- The bytes are not in this call. The server remembers the name, the size, and the calling agent (`0` on the Unix socket) and opens `packages/distributables/incoming/{id}`.

### `Distributable.chunk`

- Arguments `ixay`: upload id, offset, bytes.
- Reply: the chunk is stored. The offset must be the number of bytes already stored. A chunk is at most 1 MiB.

### `Distributable.complete`

- Arguments `i`: upload id.
- Reply `o`: the `distributable`, with `version`, `size`, and `version_id`.
- The stored length must equal the size from `begin`. The server reads the NSIS installer. The product name and version come from the PE version resource. When that resource has no name, a deflate-compressed script still supplies `DisplayName` and `DisplayVersion`. LZMA scripts are not read.
- The file moves to `packages/distributables/{sha256}.exe`. A live row with the same platform and name gets another version. The same bytes on that row return the version already stored. A file that is not NSIS, or that has no product name and version, is deleted and the reply is an error.

### `Distributable.cancel`

- Arguments `i`: upload id.
- Reply: the partial file is deleted.

### `DistributeMachine.machines`

- Arguments `ss`: `programs.name`, then `os_version.platform`.
- Reply `o`: an array of `Argus.DistributeMachine`. One row per registered agent (`status` 1) whose latest live `os_version.platform` matches.
- `machine` is `system_info.computer_name`, or the agent hostname, requester, or id.
- `existing` is the latest live `programs.version` for that name, or empty.
- `logged_in_users` is the distinct live sessions on that agent, excluding `login`, `reboot`, and `runlevel`. Empty when there are none.

### `Task.create`

- Arguments `o`: one `Argus.Task`.
- Reply `o`: the stored task. It is a draft. The inbound id and completion time are discarded. A template with a schedule at or after zero is stored with schedule `-1`.
- An unusable script or an empty command with no installer is `invalid task`. An unknown `script_id` is `unknown script`.

### `Task.update`

- Arguments `o`: one `Argus.Task`. The row id selects the task.
- Reply `o`: the updated task. Completion and approval are kept.
- An unknown id is `unknown task`. An approved task is `task is approved`.

### `Task.list`

- Arguments: none.
- Reply `o`: the tasks and templates. An empty list has no `retval`.

### `Task.target`

- Arguments `iai`: `task.id`, then the agent ids and their length.
- Reply `o`: the targets added to that draft.
- An unknown task is `unknown task`. An approved task is `task is approved`.

### `Task.approve`

- Arguments `ib`: `task.id`, then true to approve or false to return it to draft.
- Reply `msg`: `ok`.
- An unknown task is `unknown task`. A schedule that has already passed is `task schedule has passed`. A task with no targets is `task has no targets`.

### `Task.watch`

- Arguments `i`: `task_target.id`.
- Reply `o`: that target, with this connection recorded as the watcher.
- An unknown target is `unknown target`.

### `Task.submit`

- Arguments `oaib`: the task, the agent ids and their length, then true to watch those targets.
- Reply `o`: the created targets.
- `dist_version_id` `0` means the task has no installer file. A non-zero value must be a live `distributable_version.id`. That id is not stored on `task_target`. An unknown version is `unknown distributable version`.
- `post_exec_check` is a monitor `check_name`. Empty means the task does not recheck a monitor. When a target finishes, the server looks up that machine's live `monitor_check` for the name and sends [`agent.monitor_check`](#agentmonitor_check).
- `args` is a variant string array stored on the task. Empty means the script has no arguments. The agent passes them after the script. An update or upgrade script reads the first as the package name.
- When `args` is set and a target agent's hello version is older than 0.1.154, that target ends failed. Its stderr file is `agent is out of date`. The task is still stored, and the other targets run.

### `Task.duplicate`

- Arguments `i`: source `task.id`.
- Reply `o`: the new draft. The task fields and the target selection are copied. Target execution state is cleared.
- An unknown task is `unknown task`.

### `Task.targets`

- Arguments `i`: `task.id`.
- Reply `o`: that task's targets. An empty list has no `retval`.

### `Task.all_targets`

- Arguments: none.
- Reply `o`: joined targets. A target whose task or agent row is gone is left out. Removing a machine drops that machine's runs from the list.
- Each `Argus.Shared.SQT.TaskTarget` row may include `agent_id_connection_status` (`int` enum, same values as `Agent.list` `connection_status`) and `agent_id_connected` derived for older clients.

### `Task.logs`

- Arguments `i`: `task_target.id`.
- Reply `as`: stdout, stderr, then stdin.
- A saved log longer than 32000 bytes is cut to its end.
- An unknown target is `unknown target`.

### `Task.agent_boot`

- Socket: the app socket. The agent calls the server at the end of `Execute.send_startup`. This process has no child yet.
- Arguments: none registered. The request may carry one string, the Argus `install.log`, when this process was just replaced and that log shows the service is running.
- Reply `msg`: `ok`. A controller caller is refused.
- The server ends this agent's targets with `started` greater than `0`, `ended` `0`, and `is_cancelled` `0`. With that log, the stored exit code is `0` and the log is stdout. Without it, the stored exit code is `127` and stderr is `agent started and this task was not running`. `event.task` `ended` is broadcast. That command is not dispatched again.
