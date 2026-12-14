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

#### `RPC-Daemon.hello` — 0.1.149

`retval` changes from `s` to `o`. Before 0.1.149 the reply is the server version string. From 0.1.149 a controller hello receives an `OLLMrpc.Daemon` carrying that version.

Agents still read the reply with `get_string`, including a build newer than 0.1.149. A controller at 0.1.148 or older does the same. `server/Daemon.vala` `hello` returns `s` when the client name is `argus-agent`, and when `OLLMrpc.Daemon.compare` at depth 3 shows the client is older than 0.1.149. A controller at 0.1.149 or newer receives the object.

`RPC-Daemon.resume` is unchanged. It always returns the object.
