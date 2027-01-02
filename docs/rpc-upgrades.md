# RPC upgrades

An upgraded server still talks to agents that have not been upgraded. Agents are many, and they connect and sync on their own schedule. Controllers are fewer, so they can move with the server more often. The pair that must keep working is the agent and the server: they settle on an RPC both still speak, and the server uses the older shape when that is all the agent can send.

A change to a registered call or a notification can stop that sync. Argument letters, the reply type, and a notification payload that a shipped agent already sends or reads stay valid after the server moves forward. A new call is fine when older agents never send it and the server does not require it from them. When a call has to grow, keep the old shape and use it for an agent that does not speak the new one. Both sides use the newest shape they share.

[rpc-commands.md](rpc-commands.md) is the list of calls. This file is the compatibility record: each wire change, which peer is older, and how that peer still completes the call.

## RPC change documentation

Add an entry in the same change that alters RPC a shipped agent or controller still sends or reads.

Each entry names:

- the call or notification
- the wire change (arguments, reply, or payload)
- which side still speaks the older shape
- how that older shape is still accepted

### Changes

#### `event.pair` action `open` — 0.1.169

Bulk `Offering.open` now broadcasts `event.pair` action `open` with no arguments. A controller older than **0.1.169** ignores an action it does not handle. `Offering.open` arguments and reply stay the same.

#### `MonitorService.machine` stores `enabled` — 0.1.167

The call still takes one `Argus.MonitorService`. A controller at **0.1.167** sends `enabled` `-1` to disable that machine's check, or `0` to follow the global setting. A server at **0.1.167** writes that value. A controller older than **0.1.167** sends `0` or `1` from the Enabled tick and never sends `-1`. That older save still stores description and timing. `1` is stored as follow. `0` from that older controller is also stored as follow, so it still cannot disable from this dialog. `MonitorCheck.issues` now fills `view_enabled` and `view_forced_off`. Those properties were already on `Argus.MonitorState`.

#### `MachineGeneral.detail` `connection_status` — 0.1.165

`detail.agent` now sets `connection_status` from the same live app-socket state as `Agent.list`, and `connected` follows that enum. A server older than **0.1.165** still sets only `connected`. A controller at **0.1.165** or newer maps `connected` onto `connection_status` when `connected` is true and the enum still reads offline, so the General tab Connected row is not stuck on offline. A missing hello version shows `?` on that row.

#### `RPC-Daemon.hello` / `RPC-Daemon.resume` require the client version — 0.1.165

Hello and resume compare the client version the caller sent. A missing hello version is no longer treated as `0.0.0`. Arguments stay `iss` and `isss`. A client that already sends `Argus.VERSION` is unchanged.

#### `RPC-Daemon.hello` / `RPC-Daemon.resume` unknown certificate — 0.1.165

An unknown certificate on the app socket used to close with no reply. The server now replies `certificate not registered` with `OLLMrpc.RpcErrorCode.CERT_NOT_REGISTERED`, then closes. Arguments stay the same. A client older than **0.1.165** already reads a hello error message. An agent already treats `CERT_NOT_REGISTERED` as not registered.

#### `RPC-Daemon.resume` stores the controller version — 0.1.162

An accepted resume on the management socket stores that client version on the `agent` row, the same way hello does. A blank version is left unchanged. When the stored value changes, controllers are told with `event.agent` action `version`. A controller that still sends resume keeps the same arguments and reply. `MonitorCheck.issues`, `MonitorCheck.list`, and `MonitorSummary.assets` then read that stored version for the **0.1.158** machine-field rules.

#### `Offering.enroll` already registered — 0.1.161

The already-registered refusal changes from `INVALID_REQUEST` to `Argus.Shared.RegistrationError.ALREADY_REGISTERED` (`-32004`). The message stays `This machine is already registered.` An agent older than **0.1.161** still matches that sentence. An agent at **0.1.161** or newer talking to a server older than **0.1.161** still receives `INVALID_REQUEST` and that same sentence.

#### `DebPackages.list` / `RpmPackages.list` `update_status` — 0.1.159

When `since` is zero, each row gains `update_status` (`1` when an update is waiting, `0` otherwise). `update_since` stays on the row. A controller at **0.1.159** or newer reads `update_status`. A controller older than **0.1.159** ignores the extra property. A controller at **0.1.159** or newer talking to a server older than **0.1.159** sets `update_status` from `update_since` greater than zero, because that older reply omits the property and the decoded default is `0`. Agents do not call these lists.

#### `MonitorCheck.issues` `states` — 0.1.158

Arguments change from none to `i` (`states`). Bit `1 << current_state` selects that state. `0` returns every current state, including OK. Controllers move with the server. An older controller still sending no arguments does not match this server. Agents do not call this list.

#### `MonitorSummary.assets` `current_state` — 0.1.158

Each `MonitorAsset` row gains `current_state`. A controller at **0.1.158** or newer receives it. A controller older than **0.1.158** does not. `bin_write_prop` omits `current-state` on that older path. `display_status` stays controller-only. Agents do not call this list.

#### `PackageMachine.machines` `source` — 0.1.158

Arguments change from `ss` (`name`, `kind`) to `sss` (`name`, `kind`, `source`). A Windows Status call sends `programs.source` so an `appx`, `service`, or `chocolatey` row lists the machines that have that row. Debian and RPM send an empty `source`. Controllers move with the server. An older controller still sending `ss` does not match this server.

#### `MonitorCheck.issues` / `MonitorCheck.list` / `MonitorSummary.assets` machine fields — 0.1.158

`MonitorState` gains factual machine properties: `view_computer_name`, `view_parent_id`, `view_host`, `view_hostname`, `view_requester`. `MonitorAsset` gains `agent_id` and the same factual fields.

`MonitorState` and `MonitorAsset` gain `peer` (not on the wire). Before a list reply or `controller.monitor_checked`, the server sets `peer.version` from the TLS controller hello or resume. A Unix-socket controller is on the same machine as the server, so that path uses `Argus.VERSION`. `bin_write_prop` uses `peer.compare("0.1.158", 3)` to omit properties the peer does not know — same pattern as `Task.args`.

A controller at **0.1.158** or newer receives the factual machine properties. Legacy `view-machine` / `machine` strings are omitted on that path; the row type derives `view_name` and `view_machine` for the UI.

A controller older than **0.1.158** still receives only the legacy strings. `bin_write_prop` omits the five new factual machine properties so decode does not fail.

A new controller on an older server still decodes the legacy strings. Factual fields stay empty and `view_machine` uses the legacy value.

`controller.monitor_checked` uses the same rules for the `MonitorState` payload.

Agents do not call these lists.

#### `SystemInfo.list` `name` — 0.1.159

With `join` true, each row gains `name`, the joined `os_version.name`. `operating_system` is unchanged. Older controllers ignore the extra property. Agents do not call this list.

#### `Agent.list` / `Task.all_targets` `connection_status` — 0.1.158

List rows gain optional `connection_status` and `agent_id_connection_status` (`Argus.Shared.ConnectionStatus` on the wire as `int`). A server older than 0.1.158 omits those properties. A controller at 0.1.158 or newer uses `Session.hello.compare("0.1.158", 3)` and `ConnectionStatus.from_bool(connected, false)` when the server hello is older than 0.1.158, so the default decoded enum is not trusted. `connected` / `agent_id_connected` stay on the wire for older controllers. `event.agent` gains action `flapping`. Agents do not call these lists.

#### `MachineGeneral.detail` — 0.1.157

A new controller call. Arguments `i` (`agent_id`). Reply `retval` `o`: `Argus.MachineGeneralDetail` with `system_info`, `agent`, `os_version`, `os_releases`, `uptime`, and `cpus` (every `cpu_info` row for that host). `Agent.connected` is set from the open app sockets on the server. A server older than 0.1.157 has no handler and is no longer supported by `MachineGeneral` (the six-list-call fallback was dropped). Agents do not call this.
Later servers join `os_status`, `os_eol`, and `os_latest` onto `detail.os_version` for the General tab OS status row. `OsVersion.list` is unchanged. Older controllers ignore extra `OsVersion` properties on the detail reply.

#### `agent.task.run` `args` — 0.1.154

`Argus.Task` gains `args` `s`, a variant string array. An agent at 0.1.154 or newer is sent `args`, including when it is empty. An older agent is not sent the property, and still runs a task that has no arguments. A task that has arguments does not run on that older agent: that target ends failed and its stderr file is `agent is out of date`. The other targets on the task still run. Controllers move with the server. An older controller omits the property, and the column stays empty. A controller keeps the server response from a hello it sends when the connection opens, and does not send a one-package upgrade when that version is older than 0.1.154.

#### `Offering.auto_accept` / `Offering.is_auto_accept` — 0.1.153

Two new controller calls. `Offering.open` and `Offering.is_bulk_open` keep their arguments and replies. An older controller never calls the new methods.

`event.pair` gains action `auto` (`b`, the flag) and action `completing` (the same `isssb` arguments as `pending`). An older controller ignores an action it does not handle. A new enroll while auto accept is off still uses action `pending`.

#### `OSQuery.sync` `InterfaceAddresses` — 0.1.152

The agent posts `mac`, `gateway_mac`, and `lxc` on each `interface_addresses` row. A missing property stays at its default, so an agent older than 0.1.152 still syncs. The new server leaves `gateway_mac` empty, and `fix_parent` does not store a parent from that snapshot. A virtual-machine kind still comes from DMI already stored.

A server older than 0.1.152 does not know those properties. Bin decode throws `unknown bin property` and the interface snapshot fails. Hello still accepts the agent, because 0.1.152 and an older 0.1 server share the first two numbers. The agent reads the server version from that hello. When it is older than 0.1.152 at patch depth, the interface post stays `SELECT *` and the three columns are not on the wire.

`SystemInfo.list` and `Agent.list` gain `kind`, `host`, and `parent_id` for the controller. Controllers move with the server. Agents do not call those lists.

#### `ProgramMatrix.matrix` — 0.1.152

Each row gains `identifying_number`. For a service it is the service control manager key. For anything else it is empty. `name` stays the stored display name. A controller at 0.1.152 joins service rows on that key and picks the label from the controller language. A controller older than 0.1.152 does not know the property and cannot decode the reply. That controller has to be upgraded with the server.

#### `RPC-Daemon.hello` — 0.1.148

`retval` changes from `s` to `o`. Before 0.1.148 the reply is the server version string. From 0.1.148 a controller hello receives an `OLLMrpc.Daemon` carrying that version.

Agents still read the reply with `get_string`, including a build at 0.1.148 or newer. A controller older than 0.1.148 does the same. `server/Daemon.vala` `hello` returns `s` when the client name is `argus-agent`, and when `OLLMrpc.Daemon.compare` at depth 3 shows the client is older than 0.1.148. A controller at 0.1.148 or newer receives the object.

`RPC-Daemon.resume` is unchanged. It always returns the object.
