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
