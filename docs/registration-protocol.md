# Registration protocol

The calls, fields, and signals from the moment registration opens until the certificate is saved and the management socket accepts the machine.

The interface is in [windows-registration.md](windows-registration.md) and [controller-startup.md](controller-startup.md). This file is the protocol. A bug that the program does not follow a step cites that number, such as **7.2**. It does not describe the call again.

**Current invalid behaviour** in the table is what the program does instead of that step.

| | | |
| --- | --- | --- |
| **1.1** | Command line talks to the server | |
| **1.2** | General communication with agents and controllers | |
| **1.3** | Agents download installers and other files | |
| **2.1** | Server draws a six-digit PIN | |
| **2.2** | Server starts listening on port 819 (registration port) | |
| **2.3** | Server broadcasts that registration is open | |
| **2.4** | Server arms the PIN for sixty seconds | |
| **3.1** | Server allows enrollment without a PIN | |
| **3.2** | Server starts listening on port 819 (registration port) | |
| **3.3** | Server broadcasts bulk registration | |
| **3.4** | Server arms bulk registration | |
| **3.5** | Controller sets auto accept | |
| **4.1** | Agent or controller creates its registration certificate | |
| **5.1** | No registration, so it starts looking | |
| **5.2** | User requests registration | |
| **6.1** | Agent or controller hears one server | |
| **6.2** | Agent or controller stores the server | |
| **6.3** | Agent or controller follows the broadcast | |
| **7.1** | Agent or controller sends the six digits | |
| **7.2** | Enroll sends the PIN and certificate request | |
| **7.3** | Matching PIN returns a certificate | |
| **7.4** | Client saves the certificate and connects | |
| **7.5** | Wrong PIN is refused | |
| **7.6** | Server closes the single registration | |
| **8.1** | Agent enrolls without typing a number | |
| **8.2** | First request waits in the approval queue | |
| **8.3** | Same request again stays one queue row | |
| **8.4** | Server replies the machine is already registered | |
| **8.5** | Agent connects on the management socket | |
| **8.6** | Agent registers again without its certificate | |
| **8.7** | Agent pings on the open connection | |
| **8.8** | A disconnect enrolls again | |
| **8.9** | A failed reconnect counts as rejected | |
| **8.10** | Server notifies accept or reject | |
| **8.11** | Server accepts the waiting machines | |
| **8.12** | Server drops the rejected machines | |
| **8.13** | Server stops bulk and rejects waiting machines | |
| **8.14** | Server accepts a new enroll itself | |
| **9.1** | Controller asks to register on this server | |
| **9.2** | Server issues a certificate on this machine | |
| **9.3** | Server refuses a machine already registered | |
| **10.1** | Agent or controller says hello | |
| **10.2** | Server tells controllers the agent connected | |
| **10.3** | Server activates the local controller | |
| **11.1** | Agent resets and listens again | |
| **11.2** | Agent or controller deregisters from the server | |

The server brings up three sockets when it starts, and leaves them up. The registration socket stays closed until **2.2**.

## 1. Server startup

`argusrm-server` starts. `server/Application.vala` `command_line` reads the three addresses, then binds the sockets in this order. The defaults are management **817**, package download **818**, registration **819**. A line in `/etc/argusrm/socket`, `/etc/argusrm/download`, or `/etc/argusrm/register` replaces the matching default. `--socket`, `--download`, and `--register` replace the file.

**1.1 Command line talks to the server** `argus.sock`

`argusrm-controller-cli` connects here. That is how the command line on the server opens a PIN, lists agents, and runs a command. This is the first bind, so that program can still ask for a certificate if the firewall step fails. The path is under the server data directory.

```
server/Application.vala
command_line()
listen.start()
```

`Offering.open`, `Offering.close`, `Offering.accept`, `Offering.reject`, and `Registration.certificate` run here. A controller that is already connected may send the Offering calls on the management socket. A caller that is not a controller is `controller only`.

**1.2 General communication with agents and controllers** port 817

A registered agent, or a controller on another machine, connects here. TLS. The client certificate is already saved. `RPC-Daemon.hello` is the first call. A certificate the server does not know is closed.

```
server/Application.vala
command_line()
ssl_listen.listen()
```

```
server/Net/SslListen.vala
listen()
```

**1.3 Agents download installers and other files** port 818

An agent fetches a file here, such as the osquery installer. TLS. The request is an HTTPS GET. The client certificate is required.

```
server/Application.vala
command_line()
download_listen.listen()
```

```
server/Net/Download.vala
listen()
```

The registration address is stored here as `registration`. The port is not bound. **2.2** binds it.

## 2. Server opens registration (single)

The server opens one registration. `server/Offering/Rpc.vala` `open()` calls `Network.update_pin`. It listens on port 819 (registration port) before it broadcasts. The client has no certificate yet. While this registration is open, the handshake is accepted. `Offering.enroll` and `Offering.status` are the calls on this socket.

**2.1 Server draws a six-digit PIN**

```
server/Offering/Network.vala
update_pin(DeskState.OPEN)
```

```
pending = false
polling = false
accepting = false
pin = six digits
```

**2.2 Server starts listening on port 819 (registration port)**

```
update_listener(true)
listen.listen()
```

If the port does not bind, the pin is cleared and nothing is broadcast.

```
pin = ""
error = "registration socket did not bind"
```

**2.3 Server broadcasts that registration is open**

The broadcast is mDNS `_rpc._tcp`. The TXT record is the server id and the kind of registration. The address and port are the registration socket. The pin is not in the broadcast. The registration firewall is then opened, and each published address is kept for the reply.

```
pair_publish.start(addresses, 819)
firewall.disable()
open_lines = interface and address
```

```
TXT id = <uuid>
TXT is-bulk = 0
SRV port = 819
```

**2.4 Server arms the PIN for sixty seconds**

```
supervising_connection = the open request
update_pin(DeskState.ARM)
armed_pin = pin
```

Sixty seconds later, while `pin` is still `armed_pin`, the server runs **7.6**. Every 250 milliseconds, a dropped controller connection also runs **7.6**.

## 3. Server opens registration (bulk)

The server opens registration for many machines. `open()` calls `Network.update_bulk`. It listens on port 819 (registration port) before it broadcasts. There is no PIN. A controller that enrolls while this is open is refused with `This registration is for agents only.`

A controller that did not open this desk calls `Offering.is_bulk_open` on the management socket when its window opens, when that connection returns, and when it opens the registration page. A true reply shows the pending page, the stop button, and the dashboard square, then calls `Offering.is_auto_accept`. A true flag ticks Auto accept and the square says bulk registration is open with auto accept on. That controller does not publish the office rebroadcast. When bulk registration stops, `event.pair` action `closed` arrives two seconds later. A controller that still shows the desk open clears it. The controller that stopped it ignores that notice. `Offering.auto_accept` broadcasts `event.pair` action `auto` at once, with the new bool. Every controller applies it, including the one that set the flag. Closing a controller does not clear the flag.

**3.1 Server allows enrollment without a PIN**

No machines are removed. This registration has no PIN, and an agent may enroll. A request rejected during the previous bulk registration is forgotten.

```
server/Offering/Rpc.vala
open()
rejected_request cleared
```

```
server/Offering/Network.vala
update_bulk(DeskState.OPEN)
```

```
pending = true
polling = false
auto_accept = false
pin = ""
accepting = true
open_lines = {}
```

**3.2 Server starts listening on port 819 (registration port)**

```
update_listener(true)
listen.listen()
```

If the port does not bind, bulk registration is turned back off and nothing is broadcast.

```
pin = ""
accepting = false
pending = false
error = "registration socket did not bind"
```

**3.3 Server broadcasts bulk registration**

When `argusrm-server.lan` on the default gateway is an address this server would publish, the record is the same one as **2.3**, with the kind set to bulk. When that name is missing, or it points somewhere else, mDNS is not started. The registration socket stays listening. The registration firewall is then opened.

```
pair_publish.start(addresses, 819)
firewall.disable()
```

```
TXT is-bulk = 1
```

**3.4 Server arms bulk registration**

There is no sixty-second PIN. Bulk registration stays open until **8.13**.

```
supervising_connection = the open request
update_bulk(DeskState.ARM)
```

```
msg = ok
```

**3.5 Controller sets auto accept**

The tick calls `Offering.auto_accept` with true or false. The server stores `auto_accept` on the open bulk desk. Bulk registration not open is `bulk registration is not open`. Rows already waiting are not accepted.

```
Offering.auto_accept
enabled = true or false
```

```
retval = that bool
event.pair
action = auto
args = that bool
```

`Offering.is_auto_accept` replies with the same bool and does not change the desk. Opening bulk registration and stopping it set `auto_accept` false. **3.4** does not.

## 4. Agent or controller starts up

**4.1 Agent or controller creates its registration certificate**

The agent or the controller starts. When `registration.pem` and `registration.cer` are both absent, it creates that pair. After that the pair stays. Reset does not delete it. **7.2** sends the same request. A registration that stops is still the same machine.

```
registration.pem
registration.cer
```

## 5. Agent or controller initiates registration

This is the agent, or a controller that is registering.

**5.1 No registration, so it starts looking**

The agent or a new controller has no saved server, so it looks on its own.

```
agent/windows/TrayServer.vala
phase = BROWSING
status = LISTENING
```

```
agent/Application.vala
browse.start()
```

```
controller/dialog/Bootstrap.vala
servers.size < 1
connect_remote()
```

**5.2 User requests registration**

The user asks from the interface. The agent or the controller starts the same search.

```
shared/RegisterWindow.vala
show_add()
```

```
shared/Register.vala
start_browse()
phase = BROWSING
```

A controller that already has a server asks again when the user adds another.

```
controller/dialog/Bootstrap.vala
adding = true
connect_remote()
```

## 6. Agent or controller receives the broadcast

**6.1 Agent or controller hears one server**

The agent or that controller hears one server, or keeps waiting.

```
Browse.poll() = "<uuid>\n<host>:819"
```

An empty line is still waiting. `none` is a failed browse.

**6.2 Agent or controller stores the server**

The agent or the controller stores that line. It follows the broadcast, **6.3**.

```
shared/Register.vala
server_id = uuid
hostport = host:819
```

A typed address skips the broadcast. The agent or the controller probes port 819 (registration port) until it answers, then follows the same broadcast.

```
phase = PROBING
```

**6.3 Agent or controller follows the broadcast**

The broadcast says which registration is open. A pin continues at **7**. Bulk continues at **8**. A controller that is registering follows a pin. Bulk is the agent.

```
is-bulk = 0
phase = AWAITING_PIN
continues at 7
```

```
is-bulk = 1
continues at 8
```

## 7. Agent or controller sends the six digits (single)

**7.1 Agent or controller sends the six digits**

The agent or the controller sends the digits.

```
submit_pin(pin)
phase = ENROLLING
```

Success:

```
phase = SUCCEEDED
detail = "Registration succeeded"
enrolled()
certificate_received()
```

**7.2 Enroll sends the PIN and certificate request**

Enroll goes to the registration socket. There is no client certificate on that call.

```
Offering.enroll
pin
csr                 registration.cer
requester           host name
family              windows | android | debian | rpm
is_controller
batch               false
username            controller login, or empty
hostname            controller machine, or empty
```

`family` is `windows`, `android`, `debian`, or `rpm`. `debian` or `rpm` comes from `/etc/os-release`, and otherwise from `dpkg` or `rpm` on `PATH`.

**7.3 Matching PIN returns a certificate**

A matching pin inserts an `agent` row with `status = 1`, clears the pin, stops the broadcast, and rebuilds the app firewall.

```
msg = ok
event.pair
action = done
pin = ""
accepting = false
agent.status = 1
pair_publish.stop()
```

The reply object is `Argus.Shared.SQT.Server`.

```
pem_client_certificate
pem_ca_certificate
download_path
addresses           host:817, one per line
```

The private key stays on the client. The client fills the rest.

```
pem_private_key = registration.pem
download = "<enroll host>:818"
server_row = that object
pending = false
```

A controller with the same username and hostname replaces the previous row. The old management socket is sent `agent.removed` and closed. The server log says `replaced registration` with the login and the machine name.

**7.4 Client saves the certificate and connects**

The agent or the controller writes the row, then opens the management socket, **10.1**. The Linux controller stores the certificate in libsecret. The Windows controller stores it with DPAPI. The agent stores it in files.

```
save(server row)
phase = SUCCEEDED
status = REGISTERED
```

```
controller/linux/Server.vala
Secret.password_storev_sync()
controller/windows/Server.vala
argus_controller_credential_store()
service = argusrm
name = server name
schema = org.roojs.ArgusController
```

```
agent/SQT/Server.vala
store_certificates()
client-key.pem
client.pem
ollmrpc-ca.pem
```

A controller without libsecret writes `credentials/<name>.json`.

**7.5 Wrong PIN is refused**

A pin that does not match.

```
error = "number rejected"
event.pair
action = rejected
```

```
detail = "number rejected"
phase = FAILED
error_occurred(detail)
```

**7.6 Server closes the single registration**

The sixty-second arm, a dropped controller, or `Offering.close` with `pending = false` all end here.

```
server/Offering/Network.vala
update_pin(DeskState.CLOSED)
```

```
DeskState = CLOSED
pin = ""
accepting = false
pending = false
polling = false
armed_pin = ""
open_lines = {}
pair_publish.stop()
firewall.enable()
listen.stop()
```

## 8. Agent enrolls (bulk)

**8.1 Agent enrolls without typing a number**

The agent enrolls without a typed number, as soon as it hears the broadcast, or through `try_batch`. It sends the certificate request from **4.1**.

```
Offering.enroll
pin = "0000"
batch = true
is_controller = false
```

`0000` without the batch flag is `number rejected`. The agent is not registering until **8.2**.

**8.2 First request waits in the approval queue**

The first request for that certificate is queued. The issued pin is cleared, so a typed pin after this is `number rejected`.

```
agent_pending inserted
received[csr] = that row
pin = ""
accepting = true
pending = true
msg = pending
```

The registration connection stays open. The agent is registering from this reply, and it pings on that connection.

```
phase = ENROLLING
status = BULK_PENDING
connection stays open
Offering.ping
```

```
event.pair
action = pending
args = pending id, peer address, machine name, fingerprint
```

**8.3 Same request again stays one queue row**

The same certificate request, while that row is still queued. The server replies that it is still pending. It does not insert another row, and it does not tell controllers `pending` again.

```
msg = pending
```

**8.4 Server replies the machine is already registered**

That registration request is already an agent with `status = 1`. Registration was completed and accepted. The server replies that the machine is already registered. It does not enroll it again. A different request with the same host name is a different machine.

```
error = "This machine is already registered."
```

**8.5 Agent connects on the management socket**

The agent still has its accepted certificate, and it is not connected. It leaves the registration socket and connects on the management socket, **10.1**.

```
not connected
continues at 10.1
```

**8.6 Agent registers again without its certificate**

The agent has lost its signed certificate. Reset clears that saved certificate and listens again, **11.1**. It does not delete `registration.pem` or `registration.cer`. The next enroll sends the same request, **8.1**. The server still has the old row for that request. The controller shows a re-registration, highlighted in red. The admin decides. Accept deletes the old registration and replaces it.

```
reset → 11.1
enroll again → 8.1
re-registration
highlighted
accept
delete old registration
replace
```

**8.7 Agent pings on the open connection**

After **8.2**, the agent calls `Offering.ping` on the registration connection that received `pending`. That connection stays open until the server notifies **8.10**, or the connection drops.

```
Offering.ping
```

**8.8 A disconnect enrolls again**

A dropped registration connection reconnects and sends **8.1** again. The agent is not registering until the reply. The server sees that certificate request still queued and replies that it is still pending, **8.3**. The connection stays open and the agent pings again, **8.7**.

```
Offering.enroll
pin = "0000"
batch = true
msg = pending
```

**8.9 A failed reconnect counts as rejected**

The agent or the controller tries to connect again and cannot. It treats that as a rejected PIN, or a rejected registration.

An agent that is listening goes back to waiting.

```
phase = BROWSING
status = LISTENING
```

The registration dialog ends.

```
detail = "Registration failed"
phase = FAILED
error_occurred(detail)
```

**8.10 Server notifies accept or reject**

On that open connection, the server notifies the agent when the waiting machine is accepted or rejected. The notification uses the same name as the call. It waits two seconds, so the machine can finish that reply, before **8.11** or **8.12** drops the pending row.

```
Offering.accept | Offering.reject
```

`accepted` saves the row and opens the management socket, **10.1**. `rejected` leaves the row unsaved. The agent says the server rejected this machine, and that the user can ask the server to restart registration if this machine should be let in. The registration dialog shows the same text. The agent does not enroll again while this bulk registration stays open. The next enroll is after that registration is stopped and opened again.

```
accepted
phase = SUCCEEDED
status = REGISTERED
```

```
rejected
phase = FAILED
detail = "The server rejected this machine. Ask the server to restart registration if it should be let in."
```

**8.11 Server accepts the waiting machines**

After the two seconds in **8.10**, accept turns the ticked pending rows into agents.

```
Offering.accept
ids = ticked agent_pending.id values
```

Each id becomes an `agent` row with `status = 1`. The pending row is deleted. The app firewall is rebuilt. The broadcast stays up.

```
msg = ok
event.agent
action = accepted
```

Thirty minutes later the server sends:

```
event.pair
action = stalled
args = fingerprint
```

An empty id list is `nothing selected`.

**8.12 Server drops the rejected machines**

After the two seconds in **8.10**, reject deletes the ticked pending rows. The certificate request is remembered until the next **3.1**.

```
Offering.reject
ids = ticked agent_pending.id values
```

```
msg = ok
```

A later enroll with that same request:

```
error = "rejected"
```

The open connection is notified, **8.10**.

```
Offering.reject
```

**8.13 Server stops bulk and rejects waiting machines**

Bulk registration stays open until this close. Stop bulk withdraws the broadcast and leaves the registration socket up. Every pending machine is notified `Offering.reject` on its open connection, **8.10**. Two seconds later, while bulk registration is still stopped, every controller hears `event.pair` action `closed`. The controller that stopped it has already cleared its screen and ignores that notice.

```
Offering.close
pending = true
Offering.reject
```

```
DeskState = POLLING
polling = true
pending = false
auto_accept = false
accepting = false
pair_publish.stop()
```

**8.14 Server accepts a new enroll itself**

This is **8.2** while `auto_accept` is true. The agent still gets `msg` `pending`. Controllers do not hear `event.pair` action `pending`. They hear `completing`, with the same arguments. The server then promotes that one row the way **8.11** does, and writes `Offering.accept` on the open registration connection. A repeat of a certificate already queued is still **8.3**. It is not accepted again.

```
event.pair
action = completing
args = pending id, peer address, machine name, fingerprint, again
Offering.accept
```

```
event.agent
action = accepted
```

## 9. Controller registers on this server (via local socket)

The controller registers on the same machine as the server. There is no broadcast and no pin.

**9.1 Controller asks to register on this server**

The controller asks for it.

```
register_local()
```

**9.2 Server issues a certificate on this machine**

Root calls **1.1**. A controller passes the login name. An agent on this host passes an empty string.

```
Registration.certificate
username = login     controller
username = ""        agent on this host
```

```
msg = ok
pem_private_key
pem_client_certificate
pem_ca_certificate
port = 817
addresses = 127.0.0.1, then the other listen addresses
controller status = 0
agent status = 1
```

The app firewall is rebuilt for an agent. The agent or the controller then continues at **10.1**.

**9.3 Server refuses a machine already registered**

An active row for that same role and host.

```
error = "This machine is already registered."
```

A caller that is not root is `root is required`.

## 10. Agent or controller opens the management socket

**10.1 Agent or controller says hello**

The first call on the management socket uses the saved certificate.

```
RPC-Daemon.hello
protocol = 1
name = argus-agent | argus-controller
version = Argus.VERSION
```

The reply value is the server version. `msg` is `ok` when the first two version numbers match. A client newer on those two numbers is refused. A client older on those two numbers is accepted, and `msg` is the warning sentence.

**10.2 Server tells controllers the agent connected**

An agent row is already `status = 1` before this hello. The handshake records `last_connected` and tells controllers.

```
event.agent
action = connected
args = fingerprint
agent.status = 1
last_connected = now
```

The matching pending row leaves the bulk list.

**10.3 Server activates the local controller**

A controller row from **9.2** is `status = 0` until this hello. That first connection does not send **10.2**. The next connection, once `status` is already `1`, does.

```
status = 1
last_connected = now
```

## 11. Agent or controller takes the registration off

**11.1 Agent resets and listens again**

Reset clears the signed certificate on this machine and listens again. It does not delete `registration.pem` or `registration.cer`. It does not call the server.

```
AgentService.reset_registration
```

```
status = LISTENING
phase = BROWSING
```

A reset during **8.2** leaves the phase failed:

```
status = LISTENING
phase = FAILED
```

**11.2 Agent or controller deregisters from the server**

The agent or the controller asks the server to drop the row, then deletes the local save.

```
Registration.deregister
fingerprint
```

On the management socket the string is that connection’s certificate fingerprint. On **1.1**, root may pass that fingerprint, the username, or the literal `agent` for the managed agent on this host.

```
msg = ok
remove_row_deleted()
```

The server not answering:

```
remove_server_unreachable(message)
```

A refusal after the server answered:

```
remove_failed(message)
```

`Agent.remove` on a machine sends `agent.removed` on that machine’s management socket, with no arguments. The agent deletes its stored certificate, and the server closes the socket.
