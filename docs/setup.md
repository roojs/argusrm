# Setup

Install the packages first. [Installing packages](install-packages.md) covers that. A source install is [Building](build.md). This page is what you do after the programs are on the machines.

The **server** coordinates. The **agent** runs on each managed machine, receives a certificate, and then connects to the server. The **controller** runs on a desktop, where it signs in and manages that server. On the server, `argusrm-controller-cli` opens registration.

For network connections using GIO’s GnuTLS backend, Argus prefers the
hybrid TLS 1.3 key exchange `X25519MLKEM768` when available. Both ends
need support to negotiate it. Argus enables this preference with GnuTLS
3.8.10 or later when its build supports ML-KEM. Older peers can still
connect using conventional TLS, and existing certificates stay in use.
An explicit GIO or system GnuTLS policy takes precedence. The Android
controller uses the defaults of its bundled OpenSSL backend.

## 1. Start the server

A package install enables and starts the server. After a source install, do that yourself.

On systemd:

```sh
sudo systemctl enable --now argusrm-server.service
systemctl status argusrm-server.service
```

On SysV init, including an LXC container that is not running systemd:

```sh
sudo update-rc.d argusrm-server defaults
sudo service argusrm-server start
service argusrm-server status
```

## 2. Open registration

On the server:

```sh
sudo argusrm-controller-cli
```

It prints:

```
Connecting to the local Argus Remote Manager server...
Registration PIN: 123456
Registration is open for 60 seconds. Press Ctrl+C to close it early.
On a remote terminal you can use:
sudo argusrm-agent --server 203.0.113.10 --pin 123456
```

On this server, `argusrm-controller-cli` is the command-line controller shipped with the server package. It uses `/var/lib/argusrm/argus.sock` and does not enroll itself. The address in that command is the server's public IPv4 address. Public registration uses IPv4 only. IPv6 is not supported.

## 3. Register a managed machine

### 3.1 Register a desktop

On the same network, where the machine can hear the server, run:

```sh
argusrm-agent
```

Polkit requests administrator access, then the registration window asks for the PIN.

### 3.2 Register on the server host

When the managed machine is the server host, registration does not use the PIN from step 2. It uses a certificate from the running server.

On that host, as root:

```sh
sudo argusrm-server --give-me-a-certificate agent
```

The command prints one JSON object on standard output (the agent server row).

With a desktop, run `argusrm-agent` and choose **Connect locally** when the registration window offers it. Polkit may run the same certificate command, save the JSON, enable the agent service, and connect.

Without a desktop, run the certificate command above, then complete registration the same way the graphical agent does after **Connect locally**: store that server row and start the agent service (`argusrm-agent.service` on systemd, or `/etc/init.d/argusrm-agent` on SysV init).

### 3.3 Register a remote server

When the machine cannot hear the server, run the command printed in step 2, as root:

```sh
sudo argusrm-agent --server 203.0.113.10 --pin 123456
```

It prints:

```
Registration succeeded. The Argus Remote Manager agent is running and connected.
```

`--server` is that IPv4 address, or a domain that resolves to it. `--pin` is the six digits from the server. Registration enables and starts the agent service. On systemd that is `argusrm-agent.service`. On SysV init it is `/etc/init.d/argusrm-agent`. The agent stores its certificate and then connects to the server.

Logs are in `/var/log/argusrm/server.log` for the worker, `/var/log/argusrm/server-root.log` for the root firewall process, and `/var/log/argusrm/agent.log`.

## 4. Set up the controller on the desktop

On the desktop:

```sh
argusrm-controller
```

The window offers "Log in to local machine" and "Connect a remote machine".

On the machine running the server, choose "Log in to local machine". Polkit requests administrator access. The controller stores a certificate for the signed-in user and opens its window. That login does not use the PIN.

On another desktop that can hear the server, choose "Connect a remote machine". Open registration again, as in step 2. The window finds the server and asks for that PIN. The controller stores its certificate and opens its window.

The window then shows that it is connected to the Argus Remote Manager server.
