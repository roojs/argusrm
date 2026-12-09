# Argus Remote Manager

<div align="center">
  <img src="https://raw.githubusercontent.com/roojs/argusrm/master/argusrm.svg" alt="Argus Remote Manager" width="200">
</div>

> **Pre-release.** You can use it. It is not finished.

Your survival toolkit for desktops and servers in an AI-driven world: simple, and easy to set up.

- Monitor them for security issues
- Upgrade them in bulk
- Run a task across many machines at once

## Where it stands

- **Enrollment** — in use on Linux and Windows. A machine on the network hears the server. A short PIN window, or bulk registration left open until you stop it, issues a certificate after the controller accepts the machine. The Windows tray covers listening, waiting, rejected, and connected. The Android controller enrolls too.
- **Assets** — the furthest page. One picture of machines, Debian packages, RPM packages, and Windows programs. Open a machine, uninstall, and save a Windows software spreadsheet.
- **Distributables and tasks** — in use. Upload an installer, send it to machines, and watch the run and its log. The Windows agent can upgrade itself. That path is recent.
- **Repositories** — clone, pull, and remove a script checkout. The Scripts place in the sidebar is still an empty page.
- **Monitoring** — Linux agents run the Nagios NRPE checks already on the box and report problems. Active Issues and Monitors are on the controller, including a recheck of the rows you select. Alerts to a person, history, and graphs are not built. It does not replace Nagios yet.
- **Remote desktop** — take control of a Windows machine from the desktop controller or from Android. Usable, and still being tightened.
- **Dashboard** — the logo, and Reconnect when the server connection drops. There is no estate summary.
- **Not started** — noticing a new program, executable, or socket. Public-server firewall work.

## Platform support

- **Agent** — installed on each machine you manage. Windows and Linux (Android and Mac under consideration).
- **Controller** — the desktop interface for managing everything. Linux and Android (Windows and Mac under consideration).
- **Server** — the central relay and data storage. Linux (Windows and Mac under consideration).

## How it works

The server accepts a management connection only from a client that already has a certificate, unless registration is open.

Open registration from the controller, and leave bulk registration running while you add machines. Or, on the server, run `sudo argusrm-controller-cli`. That prints a six-digit PIN and opens registration for 60 seconds.

Machines on the same network hear a broadcast.

- On Windows the tray listens after install. A PIN broadcast asks for the digits. Bulk registration enrolls on its own and waits until the controller accepts or rejects that machine.
- On Linux the registration window asks for the PIN. A machine that cannot hear the broadcast uses `sudo argusrm-agent --server ADDRESS --pin PIN`. On the server host itself, the agent takes a certificate from the local server and does not use the PIN.

After accept, the server creates a certificate and sends it to the agent. The agent stores it and keeps the management connection. Removing the machine on the controller deletes that certificate, and the agent goes back to listening.

The Linux agent service runs as root, and the Windows service runs as `LocalSystem`, because management includes installing software and running commands. The registration window runs as the signed-in desktop user.

Once connected, the agent reports the machine and its software. On Linux it also runs the scheduled NRPE checks. The controller is where you look at that, send an installer, and take a Windows desktop.

The step-by-step for a package install is [Setup](docs/setup.md). The Windows tray and registration windows are [Windows registration](docs/windows-registration.md).

## Screenshots

Controller and agent screenshots will go here.

## Project documentation

- [API reference](https://roojs.github.io/argusrm/argus/index.htm)
- [Aims](docs/plans/1.0-aims.md)
- [Implementation](docs/plans/1.1-implementation.md)
- [Installing packages](docs/install-packages.md)
- [Building](docs/build.md)
- [Setup](docs/setup.md)
- [Packaging and releases](docs/packaging.md)

## Artificial intelligence usage

This project was developed with the assistance of artificial intelligence.

- Architecture and design direction are human-led
- AI’s main role was writing implementation for review
- Most of the coding was performed by AI
- Changes were reviewed, revised, and approved before landing
- Application code is treated as author-approved

Limited exceptions apply mainly to build scaffolding.
