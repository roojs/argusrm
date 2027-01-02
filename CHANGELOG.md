# Changelog

All notable changes to Argus Remote Manager are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and release tags use [Semantic Versioning](https://semver.org/).

`CHANGELOG.md` is the source of truth for release notes and Debian/RPM
package changelogs.

## [0.1.169] - Unreleased

### Changed

- Company dashboard follows the company mockup: compact company name, dotted count pills, a short issue line, and full-width place rows with a chevron. Demo Mode shows the controller version. Place-row subtext is regular weight.
- Company dashboard name has a pencil. A tap toasts long hold to edit. A one-second hold opens the name. Demo Mode shows the new name and does not save it.
- After reconnect gives up, Dashboard shows a full-width orange Server disconnected. Reconnect button under the version line.
- Demo Mode shows Deregister and disconnect as a place-style hold row after Agents / Controllers. That hold does nothing in Demo Mode. Holding the row shows the countdown bar.

### Fixed

- On Android, opening a search bar focuses the entry and opens the soft keyboard.
- On Android, showing the management-server IP entry or the registration PIN opens the soft keyboard.
- On Android, a long hold on the company dashboard name opens the soft keyboard.
- Company dashboard toasts when the server does not have the company dashboard call.
- Holding Deregister and disconnect on the company dashboard shows the hold countdown bar.

## [0.1.168] - 2027-01-02

### Fixed

- On Android, tapping a text entry opens the soft keyboard. The controller builds against the GTK IME Pixie `4.25.2-20270101-pixie`.

## [0.1.167] - 2026-12-31

### Added

- Package management starts with machines that have a software update waiting. Show all, to the left of Select all, keeps every machine of the chosen kind. On a narrow window, search sits behind a button on that same bar.
- Debian package rows can compare two Debian versions. Epoch is compared first. The rest uses a depth cut and filename collation.

### Changed

- After reconnect gives up, Dashboard shows Reconnect at the top. The tiles and place links stay visible. While the link is up, that button is collapsed.

### Fixed

- Catalog refresh runs on a detached thread again. A Dex pool worker that ran the Soup HEAD stayed at a full CPU after the request returned.
- Saving a machine override with Enabled unticked disables that check on that machine. Active Issues then reloads in place, and the row leaves the list.
- Ticking Override global settings keeps Enabled on unless that machine already has the check disabled. Save then reopens with Override ticked when that machine row is stored.
- On Assets → Machines, the S/W and OS circles follow a later list update while the page stays open. The status cell binds the row property and paints through `sync_value`.

## [0.1.166] - 2026-12-30

### Added

- The dashboard company name ends with the server version, for example `office - 0.1.161`.
- Scripts and Distributables have an application or platform pull-down. On a narrow window, search sits behind a button and the pull-down stays on the bar beside it.
- When the window is narrow, Scripts shows application / script and description. A selected script opens a 60/40 pane with Details, View, and Run.
- On a wide window, Scripts opens a lower pane with the script body and Run.
- When the window is narrow, Distributables shows name and version. A selected row opens a 60/40 pane with details, Install, and Archive.

### Changed

- When the window is narrow, Repositories uses a shorter Name column and ellipsizes the URL.

### Removed

- The controller no longer patches Assets → Machines from `Agent.list` when the server is older than 0.1.152.

### Fixed

- On Assets → Machines, a host the operator expanded stays expanded after the list updates. A later `SystemInfo.list` reply copies onto the rows already held.
- On a narrow Agent / Controller registration list, the Kind letter is a circle: dark grey while the machine is offline, blue while it is online. This controller's row stays the green circle.
- The General tab Connected row follows `connected` when `MachineGeneral.detail` omitted `connection_status`. A server that does not report connection shows `?` instead of a red cross.
- An empty Scripts page uses a generic file icon. Distributables Archive uses the trash icon, and Install and Archive draw on Android.

## [0.1.165] - 2026-12-29

### Fixed

- On Android, Back stays in the controller. An open dialog is asked to close. An open side menu closes. Otherwise Back restores the previous place, including inner tabs. With no history left, Back goes to Dashboard. A further Back on Dashboard stays there.
- A dirty Edit Monitor still toasts that changes will be lost and that a hold is required when Back asks it to close.
- On Assets → Software, a narrow window shows Debian and RPM. A wide window shows Debian packages and RPM packages.
- The server replies `certificate not registered` when the management certificate is not in `agent`. The controller tests `connect_error.code` and reads the stored hello daemon for a version refusal.
- Hello and resume use the client version the caller sent. A missing version is no longer treated as `0.0.0`.
- The server gives `/var/lib/argusrm` and `argus.sqlite` to `argusrm` before the worker opens the database. A root `--help` or `--foreground` run no longer leaves the live file owned by root.
- On Android, Assets → Machines and Monitoring → Active Issues keep the top list at 60% of the height after a row is selected. The pane under it takes 40%.
- When the window is narrow, machine Monitors drop the Status header, keep a narrower status glyph, and ellipsize status output.
- Edit Monitor → Assets shows Status, Machine, and the enable tick on a narrow window. Enable All and Disable All appear only when that action can apply, and they fire on hold on desktop and mobile.
- A tap on an Edit Monitor Resolutions tick toggles that tick. Row selection does not take the tap.
- When the window is narrow, Active Issues has no Status header, and Refresh sits beside Edit.
- Edit Monitor Assets sits in a scrolled window so a swipe moves the machine list.
- Edit Monitor stays a bottom sheet on a small window. `can_close` stays false so a swipe on Assets scrolls the machine list. A clean header close still closes the dialog.
- When the window is narrow, Active Issues search sits behind a button to the left of the machine filter. The filter expands to fill the rest of the bar.
- When the window is narrow, the Monitors machine filter sits beside the search button and expands to fill the remaining bar.
- When the window is narrow, the Monitors Check column shrinks so the list fits. A long press on a Monitors row opens Edit Monitor.
- Edit Monitor → Assets has Resolve for the selected machine. The server returns that machine's offered scripts, or the global offers when the machine has no resolution rows.
- Demo Mode lists 27 machines on `check_disk`, 15 checks on `npb-office`, and 30 scripts, so Edit Monitor Assets and Resolutions can scroll.

## [0.1.164] - 2026-12-25

### Fixed

- A management `disconnect` keeps the resume name tables so the next `RPC-Daemon.resume` can restore them. Temporary until `libocrpc` does the same.
- After a management hello, the controller window continues at once. Boot and reconnect no longer sit on Connecting while that hop waits.

## [0.1.163] - 2026-12-25

### Changed

- The controller management session runs the TLS wait on a Dex pool. Selecting a machine on Assets, or an Active Issue, leaves the window able to redraw while that load is in flight.
- Android builds take `libdex` and `libucontext` from Pixie. The controller uses the same Dex pool on Android.

### Fixed

- After the Dex session opens a remote server, later management calls send. Hello is no longer the last `id=` on that link.
- A management drop covers the current page with a 50% mask, blocks clicks on the table behind it, and says the server went away while it tries to connect. Library reconnect stays off so that wait starts on the first drop.

## [0.1.162] - 2026-12-24

### Changed

- Monitoring → Monitors and Active Issues drop the `check_` prefix from the Check label. Search, Edit, and Resolve still use the stored name.
- On a wide desktop window, Monitoring and Edit Monitor → Assets show an LXC guest as parent, jigsaw, then container.

### Fixed

- `RPC-Daemon.resume` stores the controller version. Edit Monitor Assets then receives each machine's check state and machine facts. The dialog is wider.

## [0.1.161] - 2026-12-24

### Added

- `argusrm-agent --clear-cert` clears the management certificate and leaves `registration.pem` and `registration.cer`.

### Fixed

- `argusrm-agent --request` recognizes an already-registered enroll reply by `RegistrationError.ALREADY_REGISTERED`.
- `argusrm-agent --request` leaves the management certificate when the server says it is not registered. It tells the operator to run `--clear-cert` and register again.
- `argusrm-agent --request` says when this machine is already registered and connected. If the management certificate cannot talk to the server, it tells the operator to run `--clear-cert` and register again. If the server still has the machine registered after that, it says to delete the machine on the server, then run the command again.
- `argusrm-agent --request --server` with a domain name resolves that name to IPv4 and continues registration.
- An SSL handshake failure on the server log now includes the peer address.
- Bulk registration treats the registration request as the same machine. Two containers with the same host name can both stay registered. Accept replaces an older row only when that request matches.

## [0.1.160] - 2026-12-24

### Changed

- A fleet Debian or RPM list starts with a small update circle: red when any machine has an update waiting, blank otherwise. A narrow list then shows the package name and max version. A wide list keeps its other columns after that circle. `DebPackages.list` and `RpmPackages.list` send `update_status`. A controller talking to a server older than 0.1.159 sets that flag from `update_since`.
- A machine Debian package list starts with that same update circle. A narrow list then shows the package name and version.

### Fixed

- A long press on a machine Debian package or a machine Windows program opens Details, then Machines. Holding Remove on a Debian Machines row queues apt remove for that package. Demo Mode hello is this controller version, so that remove is not refused as an old server. The remove task keeps the package name, and that hold no longer kills the controller.
- Bulk registration on a server whose gateway has no `argusrm-server.lan` record no longer stalls `Offering.has_argusrm_dns`. The registration socket still listens. mDNS is published for bulk only when that name matches. PIN registration still publishes mDNS.

## [0.1.159] - 2026-12-23

### Changed

- Builds take `libocrpc` from OLLMchat 1.4.28. The management link reads the server version from `OLLMrpc.Client.Session.hello`. Connect no longer sends a second `RPC-Daemon.hello` to fill `greeted`.
- A drop on the controller locks the current page and retries up to three times. List loads keep the previous rows. Give-up opens the Dashboard with Reconnect or Switch company. A successful reconnect restores the held place.
- A narrow software fleet list shows the application name, and the Windows flag. Long-press opens Details, then Machines. A selected Windows category keeps its colour on that layout.
- ``PackageMachine.machines`` takes ``source`` so Windows Status lists the machines for that row, including Store apps.
- Monitoring machine labels use the same Assets name, including `parent · container` for an LXC guest. Controllers older than 0.1.158 still receive the hostname string.
- ``MonitorCheck.issues`` takes a bitwise ``states`` flag. Active Issues has independent OK, untested, Warning, and Critical dots, plus a machine picker. Monitors has its own machine picker. A wide Active Issues toolbar button is Refresh. Dashboard Warnings presses Warning and untested. Edit Monitor Assets shows that check's state icon left of the machine name.

### Fixed

- The first ``OsUpdate`` check after ``argusrm-server`` starts re-syncs ``os_releases`` from ``osinfo-query`` even when catalog rows were updated within 24 hours, so a restart after refreshing osinfo does not need a manual ``DELETE``.
- The Machines OS colour dot and the General OS status row fill from ``OsReleases.list`` when the server is older than 0.1.157.
- The controller no longer logs `Duplicate custom ID: view-name` when the Windows Software grid builds its column menu.
- Package management shows the machine tick column. A CSV row with an empty header and a database name is kept.

## [0.1.158] - 2026-12-20

### Added

- ``MachineGeneral.detail`` returns every General tab slice in one RPC call. The controller uses it when the server is 0.1.157 or newer; older servers keep the six separate list calls.
- ``Agent.list`` and ``Task.all_targets`` optionally send ``connection_status`` / ``agent_id_connection_status`` on each row. The server defers committed online/offline for 30 s and reports flapping with ``event.agent`` action ``flapping``. Registers and tasks show ``weather-windy-symbolic`` while flapping. Older servers still send ``connected`` only; controllers map that bool when the server hello is older than ``Argus.VERSION``.
- The About dialog links to the Play Store listing.

### Changed

- Fleet software lists open Status from an edit icon. The rubbish-bin column is gone. On a wide window the Installed count also opens that dialog. Search stays behind its button until pressed. Upgrade all and Remove all sit on a second row when they apply. A narrow window uses the bottom sheet.
- Per-machine Debian software opens the same Status dialog on a double-click or a long press.
- A selected Windows software category uses that category's colour with a white label.
- A narrow Windows software bar has no Versions differ checkbox.
- Marking a row System while Hide system is on leaves the row visible for about fifty seconds, then hides it.
- Switch company opens with the current company expanded. The company name is in that row and is saved as it is typed.
- The current controller's kind is a circle with the letter in the middle. Agent / Controller registration is titled Argus RM. A narrow registration list leaves Connected and Remove without headers.
- About describes Argus as a remote management suite, with shorter feature bullets.

### Fixed

- The controller no longer aborts when Tasks or Register builds a Connected column whose row property is ``ConnectionStatus``.
- After a drop, the controller session dials again. Library reconnect is off so the two retries do not fight.

## [0.1.156] - 2026-12-17

### Changed

- The Assets System Info grid is a tree. Expanding a host shows the LXC containers that run on it, like the Machines list.
- On the registration Agents page, Current and Bulk Registration share one switcher row with equal-width slots on narrow and wide windows.

## [0.1.155] - 2026-12-17

### Added

- The management link uses `Argus.Controller.Session`. `attempt` redials after a drop. `greeted` is the hello daemon for callers that need the server version.

### Changed

- The desktop and Android windows no longer poll the connection themselves. Reconnect, Offline, and the dashboard retry call `attempt` on that session.
- Narrow layouts use `is_narrow` on the window. Android portrait is narrow and landscape is wide. The desktop is always wide.
- On a narrow window the registration Agents page moves Reject and Accept to a bottom row, tucks search behind its button, and splits Auto accept and Select all on the top row. Bulk Registration replaces Pending. An X on that title closes bulk registration. Stop bulk registration is removed.
- The Monitors list, Active Issues, and the monitoring service lists update rows in place when a reload returns the same checks.

### Fixed

- Linux asset pages no longer show the Android narrow filter bar.
- A wide window keeps every turned-on grid column. Column fitting runs only when the window is narrow.

## [0.1.154] - 2026-12-17

### Added

- A script task can take arguments. An apt or dnf upgrade uses the first argument as one package name. An older agent is not sent a task that has arguments.

## [0.1.153] - Unreleased

### Added

- Windows resolves `argusrm-server.lan` on startup and enrolls with bulk registration when that address is open, without waiting for the broadcast.

## [0.1.152] - Unreleased

### Added

- The dashboard shows a red Bulk registration active square while bulk registration is open. The number is machines waiting to be approved. A narrow window wraps that square onto a third row. Stopping bulk registration hides it.
- The Machines list is a tree. Expanding a host shows the LXC containers that run on it. A container whose host is not in the list stays on the top level. Kind is an icon: LXC and a virtual machine use the addon icon, and a computer has none.
- The server keeps a dated copy of its database. Once a day it writes a year file, a month file, and a day file under backups. When the next month starts, the previous month's day folder is removed. There is no restore page.

### Changed

- The Windows Software spreadsheet writes X in a machine column when that program is installed and has no version. Services and startup items use that mark.
- The Windows Software spreadsheet, the Software list, and the machine Windows list put one row per Windows service. The per-user suffix is dropped. The name follows the controller language: Chinese on a Chinese controller, English on any other. A language that was not collected stays as the name that was.
- A narrow Software list and machine Windows list show the category flag. System, Unknown, and Bad use the same shipped icons on every platform. Keep uses the select icon.
- The Windows Software spreadsheet file name starts with the company name. An empty company name uses the name the server was registered under.
- The Windows Software spreadsheet has a Manufacturer column after Source. It lists the publishers stored for that program.

### Fixed

- A second controller asks whether bulk registration is open when its window opens, when the connection returns, and when it opens the registration page. The stop button and the dashboard square follow that answer.
- Two seconds after bulk registration stops, the other controllers hide that stop button and the dashboard square. The controller that stopped it already cleared its own screen and ignores the notice.
- The Update Upgrade dialog names each machine by its computer name. An empty computer name uses the hostname, then the local hostname, then the agent id.
- A narrow screen shows A or C in a thin Kind column, and Connected is half its previous width. A wide screen keeps Agent and Controller. The hostname column narrows so the grid stays within the screen.
- On a narrow screen, Active Issues uses a thinner status column and a slightly narrower machine column. Status output ellipsizes, and the grid stays within the screen width.
- The package machines dialog is titled Installation status and closes from the header. It no longer offers Update available or Upgrade all, because a script cannot take the package name. A narrow screen hides logged-in users and uses a narrower version column.
- The Machines filter bar button is Upgrade. It opens the same package dialog.

## [0.1.151] - Unreleased

### Added

- The Machines list saves a spreadsheet of the machines on that list. Each machine is a row. The columns follow the General page: hardware, connection, operating system, release, uptime, and the first processor.

### Fixed

- An Android update keeps the saved server and its certificates. They are stored in the app directory Android leaves out of backup, so refreshing installed files does not delete them.

## [0.1.150] - Unreleased

### Added

- Demo Mode is a company on Linux, Windows, and Android. Connecting opens the North Pier Books sample on this computer. Machine, software, script, installer, monitor, and task pages read that sample, so browsing them does not need a management server.

## [0.1.149] - Unreleased

### Fixed

- A server upgrade still answers hello with a version string to an agent, and to a controller older than 0.1.148. A controller at 0.1.148 or newer receives the daemon object. Resume is unchanged.
- The controller reloads the machine list and the task list once after a burst of agent connect and disconnect notices, instead of once per notice.

## [0.1.148] - Unreleased

### Fixed

- Narrow lists keep the columns that must stay, and one visible column uses the spare width. A machine's Monitors list leads with Status, then the check name, Edit, and Enabled.
- A dropped management connection reconnects without returning to the Dashboard. The Dashboard is shown when that reconnect gives up. The server keeps the session, so the controller can resume it.

## [0.1.147] - Unreleased

### Added

- Active Issues has a Resolve menu. It lists the scripts offered for the selected issue, and a machine's own offers replace the global ones. The chosen script runs on that machine, and Tasks opens on that run. The menu is hidden when nothing is offered.

### Changed

- The agent and the server replace themselves after their own package upgrade. The package scripts no longer stop or restart a running service. The agent waits until it has no command child left, and the server then restarts its unit on systemd and on SysV init.
- Monitoring reaches an NRPE daemon that allows this machine's network address and not `127.0.0.1`. The agent tries loopback and each local address, with TLS and then plaintext, and keeps the one that answers.
- A release tag publishes the signed Android app bundle to Google Play Closed testing, not to an Internal testing draft.

## [0.1.146] - Unreleased

### Added

- Edit Monitor edits one check for every machine and for one machine in the same dialog. Resolutions offer scripts, and one of them can be automatic. A machine can keep the global resolutions, or store its own. A row with automatic off stops the global automatic script on that machine.
- A check that becomes a problem runs that automatic script once. The task id stays on the monitor state when the check returns to OK. The next problem starts another task when that task is older than the issue.
- A release tag publishes the signed Android app bundle to Google Play internal testing.

### Changed

- The server splits into a root process for the firewall and `argusrm` for the database and RPC.

### Fixed

- The Fedora package build installs libcap, and the documentation build loads the libcap vapi.
- The Play internal release uploads the signed app bundle. Native debug symbols stay off until the Pixie packages ship them.

## [0.1.145] - Unreleased

### Added

- Office registration relay: when the initiating controller is off the server's LAN, `Offering.open` returns a rebroadcast tail (pairing UUID, port, publish address, hint). A Windows controller can relay `_rpc._tcp` on the office LAN until bulk or PIN registration ends or TLS drops.

### Changed

- `OLLMchat` `PairPublish.server_uuid` (persisted in `server-uuid`) supplies the open-reply UUID; server subnet checks use each interface's netlink prefix length.

## [0.1.144] - Unreleased

### Fixed

- Windows controller broadcast: accept PIN registration when TXT omits `is-bulk=0`, and keep browsing past bulk-only advertisements instead of stopping with **agents only**.

## [0.1.143] - Unreleased

### Fixed

- Registration enroll: `Register.certificate()` finishes a leftover `registration.csr`, and recreates the pair when `registration.cer` is not a certificate request (fixes Windows **bad csr** after an interrupted create).

## [0.1.142] - Unreleased

### Added

- A Windows controller installer. Client certificates are stored with DPAPI for the signed-in user. Remote desktop is a placeholder page.

### Fixed
- The Windows agent listening and after-reset registration window shows **Manual connect** again (`offer_box` was hidden).
- The Windows controller runs as a GUI program and no longer leaves a console window open behind the connection dialog.
- The Windows controller sets `GIO_MODULE_DIR` beside the executable so TLS registration works (same as the agent).

## [0.1.139] - Unreleased

### Fixed

- Windows bulk registration enrolls only when `argusrm-server.lan` on that machine's default gateway is the broadcast address. A typed IP address and a PIN do not use that lookup. Starting bulk registration warns when the name is missing and still opens the desk.

## [0.1.138] - 2026-12-10

### Added

- Scripts lists every file under `bin/` from `scripts/` and from each clone. The columns are Repository, Application, Script, and Description. Search matches those columns. Each row has a play button.
- A machine's detail has a Monitors tab. It lists that agent's checks, including ones that are OK or disabled. Status uses the same circles as Active Issues. The page bar has search, Enable All, and Disable All. The last column turns a check on or off for that agent. Edit is shown and does not open a dialog yet.
- After an apt or dnf update or upgrade finishes, that agent refreshes its pending package updates.

### Changed

- Update or Upgrade on the Machines page closes the dialog and opens Tasks. One machine selects that run. Several machines leave the list unselected.

### Fixed

- The controller stays open after Connecting. The company address list was freed before Settings read it.
- The Monitors tab icon draws on a machine's detail page and on the Monitoring page.

## [0.1.137] - 2026-12-09

### Added

- Selecting Windows software rows shows a footer with System, Keep, Unknown, and Bad. One row stores the category when that toggle is clicked. Several rows use Apply.

### Changed

- Add a connection, when a company is already saved, shows one window. The large line is Add a connection, and the line under it is Looking for a management server. The address button is Connect to machine by IP address. The local button is Connect to Argus RM server on this machine.
- The Companies list titles each row with the server host name. The subtitle is its addresses, and a hover shows the full list.

### Fixed

- A distributable task asks that agent for a programs snapshot when the installer ends. An open Software page and an open machine Windows programs page reload from that snapshot.
- Monitoring reaches a local NRPE daemon that was started with TLS off. A handshake the peer closes without speaking TLS is sent once more in plaintext.
- After an agent reconnects, the machines list Version cell shows the version from that hello while the list is already open.
- A Windows service with the same name as an installed program is left out of the software list and the version spreadsheet. The program stays. A service with no matching program stays.

## [0.1.136] - 2026-12-09

### Added

- The Agents list shows the release each machine reported when it connected.
- Active Issues can multi-select rows and Update to rerun those checks, with a Status spinner until each result returns.
- The Windows Software page saves a spreadsheet. Packages run down the sheet. Each Windows machine is a column. The top rows are the computer name, the logged-in user, and the operating system. Each cell is the version installed on that machine.
- A Windows installer task copies `install.log` onto the command output when that file was written during the install, so the installer's own log shows on the task screen.
- The Windows installer writes `install.log` in its install directory. Service stop, start, and file-rename lines are in that file, so an install over itself can be followed.

### Changed

- Windows agent dialogs keep a drop shadow around the square frame.
- Windows agent dialogs fill the frame. The caption is regular weight, and the close mark is a larger X without a circle behind it.
- Windows agent dialogs use a square frame. The close control is a square that turns red under the pointer.
- The Windows tray hover starts with Argus RM Agent and the release. Until the service reports, it says starting up.
- The Windows connected dialog shows the Argus logo and only a close control.
- The Windows tray's connected dialog no longer offers Restart. That action stays on the tray menu. The dialog closes with the window close control.
- Windows agent dialog titles include the release number.
- The Windows tray keeps one dialog. Connected and not connected are states of that dialog.
- The Windows registration window shows the Argus logo. The heading and the line under it are the same size, and the timer and information icons are gone.
- Argus prefers hybrid post-quantum TLS key exchange on supported GnuTLS runtimes. Existing certificates, system TLS policy, and compatibility with older peers are retained.
- The Windows installer copies the install folder aside and puts it back if the new service does not stay running.
- Android builds use the stable Pixie release list. Snapshot and unstable pins are left out.
- The Windows agent log records each step of starting a program: the session, a user or service launch, the pid, child processes, the exit code, and when the job is empty.
- The Windows tray shows Connecting and tries the management server before offering Register.
- A scheduled task is sent as `agent.task.run` with one `Argus.Task`. The agent downloads `download_path` when it is set, then runs an `.msi` with `msiexec /i /qn` or runs the downloaded file. `agent.run` stays the direct command path.

### Fixed

- Android registration reads the bulk-registration flag from the server broadcast. The release build stopped because that flag existed on Linux and Windows only.
- After a Windows upgrade the tray follows the new agent. It was attaching to another local program, so the window stayed on the opening screen while the management server already showed the machine connected.
- The Windows agent keeps one management connection. A second dial was replacing it every second, so the tray alternated between connecting and not connecting.
- After a Windows self-upgrade the tray leaves the listening screen. A saved certificate is the registered machine, and the install result is sent from the end of the install log.
- Registering a machine again in the same agent process sends the asset inventory. The previous registration had already sent it, so the next connection skipped it.
- The Assets machine list reloads when that inventory arrives.
- The Debian package catalog no longer blocks server startup. A repository checked within the last day is not fetched again.
- The server exits when it is not root, before certificates or the firewall.
- An empty monitoring schedule no longer aborts the server.
- A dropped management link says trying to reconnect for 30 seconds.
- Loading a finished task log no longer drops the controller.
- The server drops unfinished registrations when it starts and when bulk registration is stopped. A registration connection stays open until bulk registration is shut down or the PIN enrollment is finished.
- A remote install reaches the Windows agent. The download starts, and the screen does not stay on Waiting for the agent.
- After accept, the Windows agent saves the registration and opens the management connection. The tray leaves pending.
- A rejected registration tells the desktop. The hover, the notification, and the open window say registration was rejected, and the machine does not ask again while that bulk registration stays open.
- An open Windows window follows the service: waiting for approval, rejected, connected, or the no-certificate state after the controller removes the machine.
- Removing the machine on the controller deletes the certificate and returns the Windows agent to listening.
- Take control starts the desktop again when the previous Windows session is still open. A second request was ignored, so the phone stayed on "Asked the machine to open Remote Desktop."
- A Windows installer task starts. The job setting that lets a program the installer starts leave the task was rejected, so the install stopped before the installer ran.
- A long Windows install log is sent in pieces. The whole log was larger than one message, the connection dropped before the exit code, and the task was recorded as failed after the install had succeeded.
- The Windows tray follows the registration spec. A PIN broadcast notifies and opens the PIN window only from that notification or a tray click, and the tray returns to listening when the broadcast ends. Bulk approval keeps the row as pending agent completion, marks it failed if the agent never connects, and accepts a later enroll from that machine without another tick.
- A Windows installer task finishes when the installer exits. The program it starts no longer keeps the task running, so the task shows the installer's result and the install log.
- A Windows agent that was just replaced records that install as completed and puts the install log on the task.
- A task left Running after the server or the command socket is gone is closed. The server checks when the agent connects, and every fifteen seconds.
- Watching a task no longer stalls the install. The server answers the agent before it writes the output to the controller.
- A Windows install log saved as UTF-16 is copied in full onto the command output. Only the first character was arriving.
- A registered Windows machine opens the connect or running window. The listening window is only for a machine that is not registered.
- The Windows listening window no longer prints a server command. An information icon on the listening line says to turn on registration broadcast on the server.
- The Windows connecting window names the server, counts down the attempt, and becomes the connected or not-connected window when the attempt ends. Status windows are the size of their text. The large window is the PIN registration window.
- The Windows tray and the service try loopback ports 4142 through 4151, and use the first one that connects. A stuck listen on 4142 no longer leaves the tray without a service.
- The Windows tray reads the management link from the agent connection. Balloon timing uses `TimeSpan.HOUR`.
- A Windows task that uses no more CPU for a minute is stopped and marked failed, instead of repeating the same CPU line.
- A Windows installer runs as the service account, LocalSystem. It does not take the signed-in user's token.
- A Windows command launched as the signed-in user gets that user's environment, so an NSIS installer can write its temporary files.
- Stopping a remote desktop does not log the session off or dial it again. A newer client is recorded on the main loop. Tray registration does not start a second inventory run.
- A Windows distributable task returns from the notification before it uses the app socket. The main loop downloads, reports the download, and Command.run starts the installer.
- The Windows registration dialog closes when the machine is already registered. The close button dismisses it.
- The Windows agent is linked to OLLMchat v1.4.22 `libocrpc`. The tray and registration use `OLLMrpc.Client.SocketSession`.
- The Windows agent duplicates the signed-in session token at SecurityImpersonation before CreateProcessAsUser, so a silent distributable installer runs instead of aborting at once.
- Windows agent reports **Connecting to Windows Remote Desktop** as soon as signed-in desktop sharing starts after `relay.start`, so controllers are not stuck on the last server “asked” step while the share worker spins up.
- Android controller: WinPR receives the JVM from `JNI_OnLoad`, sets `HOME` and XDG dirs from the app context, and runs FreeRDP context setup on the screen worker thread so remote desktop no longer aborts or ANRs on take control.

## [0.1.72] - 2026-11-30

### Changed

- Controller bootstrap shows **Connecting** with **Attempt *n* of 10** for up to ten TCP/TLS tries (six-second probe, eight-second hello) before **Could not connect**.
- `Offering.enroll` replies with an `Argus.Shared.SQT.Server` object (certificate, CA, download path, listen addresses) instead of a string array.
- Android and Windows builds use only the newest OLLMchat `v*` tag. Any other tag, including one already unpacked in a Pixie sysroot, stops the build.

### Fixed

- When the controller loses the server, the right-hand page returns to the Dashboard and Reconnect retries immediately instead of leaving the previous page up with only an Offline title.

## [0.1.71] - 2026-11-30

### Added

- Meson test `registration-register-tls` exercises `Register.try_connection` against the offering registration stub (same TLS enroll path as the controller, without the Android UI).

### Changed

- Debian `argusrm-server` `postinst` restarts the enabled server after `apt upgrade`, matching `argusrm-agent` (systemd and SysV).
- Android controller opens `server.sqlite` and creates the `certs` directory in `activate` after GDK config dirs are ready, not in the constructor.
- `docs/rpc-commands.md` points RPC encoding and `retval` consumer rules at OLLMchat `docs/bin-rpc-protocol.md` (Argus file remains method reference only).

### Fixed

- Remote registration treats an omitted enroll `retval` as failure instead of mis-casting an empty `GValue`.

## [0.1.70] - 2026-11-29

### Changed

- Release CI resolves the newest OLLMchat `v*` tag with `git ls-remote` and `actions/checkout` instead of the GitHub Releases API, which could return HTTP 403 during parallel jobs. Optional `packaging/ollmchat.ref` or `OLLMCHAT_RELEASE` overrides that for local work only.

### Fixed

- Server `.list` RPC handlers omit `retval` when the row list is empty instead of calling `OLLMrpc.val("o", …)` on a zero-size `Gee.ArrayList`, which avoids GObject criticals (`type id '0' is invalid`) on empty replies such as `ScriptRepository.list`, `Task.all_targets`, and `Agent.list`.
- `Offering.Network.lookup_ip` accepts the ifconfig.me TLS certificate (hostname mismatch only) so opening registration no longer logs `Unacceptable TLS certificate` when the public-IPv4 lookup fails.
- Registration-port TLS probes that close before handshake complete log at debug (`registration TCP probe dropped`) instead of warning when `Register` or browse checks port 819 with plain TCP.
- Controller Debian packages list treats an omitted empty `DebPackages.list` reply (`retval` unset) as zero rows, matching other list stores.

## [0.1.69] - 2026-11-28

### Changed

- Registration dialog (`RegisterWindow` / `Register`) now shows the target management server address during connection, PIN entry (`Enter registration PIN for <host>`), and enrollment, and displays transport or reply errors instead of a generic failure message.

### Fixed

- `Offering.enroll` no longer rejects controller PIN registrations (`is_controller = true`) while the six-digit PIN window is open; only batch, pending, and polling registrations remain agents-only.

## [0.1.68] - Unreleased

### Changed

- Removed the Windows tray permission prompt (`agent.desktop` / `AgentService.allow`) so live desktop sharing attaches immediately without interrupting the signed-in user; the passive tray active indicator and Disconnect action remain.

### Fixed

- Controller remote desktop now handles FreeRDP `DesktopResize` callbacks (`gdi_resize`), scales the desktop to fit the window (`Gtk.ContentFit.CONTAIN`) with letterbox-aware pointer mapping, and uses opaque `BGRX32` (`Gdk.MemoryFormat.B8G8R8X8`).

## [0.1.67] - Unreleased

### Fixed

- Windows service startup no longer enters `GLib.Application.run()` on the main thread before `StartServiceCtrlDispatcherW`, avoiding the cross-thread default `GMainContext` acquisition failure in `Service.service_main()`.

## [0.1.66] - Unreleased

### Added

- Windows live desktop takeover via `IRDPSRAPISharingSession` (`RdpEncom.dll`) with zero user credentials, tray consent dialog/balloon, active remote-control indicator and Disconnect, Windows Home support, and unattended `TermService` fallback.
- Split Windows tray IPC and process supervision out of `Service` into `TrayServer`, and moved Windows CLI dispatch to `GLib.OptionContext` in `agent/windows/Application.vala`.

## [0.1.65] - Unreleased

### Fixed

- Agent downloads now parse HTTP `\r\n` response headers with `CR_LF` line endings, use full `write_all` writes, and close the output file explicitly so binary package downloads no longer eat the body as headers.
- Server download listener now logs incoming requests, client certificate checks, status codes, and served byte counts, and honors `--data-dir`.
- Linux agent startup runs osquery initialization off the main loop via `send_inventory()`, and an automated `download` Meson test exercises agent-to-server mTLS downloads end-to-end.

## [0.1.64] - Unreleased

### Fixed

- The agent download socket no longer uses libsoup on the osquery worker thread (which could hang after proxy resolution while openssl to the same URL succeeded). Downloads use a timed Gio TLS GET, with debug logging through `dpkg -i` / `rpm -U` / `msiexec` install success or failure.

## [0.1.63] - Unreleased

### Fixed

- Wired mouse motion, clicks, wheel scroll, keyboard input, and focus events into the controller RDP viewer.
- Enabled FreeRDP3 GFX RFX Progressive pipeline, EndPaint-driven redraws, single-copy frame publishing, and 64 KiB relay chunks in both the agent and controller.

## [0.1.62] - Unreleased

### Fixed

- Registering a fresh agent now writes `server.sqlite` to disk immediately before restarting the service, so `argusrm-agent --request` and `--pin` no longer time out waiting for the service to connect.
- Disabled Wintun virtual-adapter routing on Windows so the agent dials Remote Desktop directly on 127.0.0.1:3389, and reset the reconnect retry counter on fresh desktop cuts.
- Disabled uninitialized FreeRDP graphics pipeline, surface codecs, and UDP multi-transport in the controller viewer and waited on FreeRDP event handles instead of busy-spinning.

## [0.1.61] - Unreleased

### Fixed

- Hello uses the library compare of the first two numbers. 0.1.60 and 0.1.59 connect. A different middle number, such as 0.2, is still refused.

## [0.1.60] - Unreleased

### Fixed

- The machine reported "The machine could not send the desktop. Trying 1 of 3" when Windows closed the desktop, and then stopped. That close now starts the desktop again, up to three times.

## [0.1.59] - Unreleased

### Fixed

- Could not connect puts the address in the title. The server name and the reason are underneath.
- Opening the desktop again, after the machine had stopped sending, left the join waiting. The window then reported that FreeRDP could not open the desktop, trying 3 of 3. A later open starts the Windows connection again.
- A new desktop from the machine left the controller on "The machine is about to send the desktop." The server was still holding the join from the previous desktop. That join is released when the machine connects again.
- After the server restarted, the machine kept its old desktop connection and ignored the new request. The window then showed "Told the server this controller wants to take control" on top of the later step. A dead desktop connection is replaced, and that earlier sentence is no longer painted last.

## [0.1.58] - Unreleased

### Fixed

- The connect dialog keeps the VPN notice, with this machine's tunnel address, while it looks for a server. The PIN step names the address it found.
- A client and a server on the same middle version connect. 0.1.55 and 0.1.58 are the same API. A newer client on a different middle number, such as 0.2, is still refused.
- When that refusal happens, the window names the server and offers Retry and Select another server.
- The Windows desktop connection kept the handshake and then sent the screen bytes over the TCP header. Remote Desktop never answered, so the window stayed on "The desktop data is coming through."
- The controller kept a full copy of the desktop for every update. The picture now keeps one copy and paints that.

## [0.1.57] - Unreleased

### Fixed

- The Windows agent opens Remote Desktop through a virtual adapter. Windows sees that connection from 10.200.0.1, not from this PC. The installer places wintun.dll next to the agent.

## [0.1.56] - Unreleased

### Added

- While the connect dialog is open over a VPN, the client scans the tunnel /24 for the registration port every twenty seconds and moves to the PIN step when a server answers. Browse continues until then.

## [0.1.55] - Unreleased

### Fixed

- Registration over the VPN finishes after the number. The server was closing that port before the controller received the certificate, so the window waited and then said registration failed.

## [0.1.54] - Unreleased

### Fixed

- The Windows agent opens Remote Desktop on the machine's own network address. Windows was closing the session when it came from this PC itself.
- Debian and Fedora builds install libxlsxwriter. Debian also installs minizip and OpenSSL, which that library's pkg-config file requires. The controller uses it to write spreadsheets.

## [0.1.53] - Unreleased

### Fixed

- Before the Windows agent opens the desktop, it logs off an existing Remote Desktop session. Disconnecting left that session logged on, and Windows then closed the new one.
- When the machine cannot send the desktop, it connects again, up to three times.

## [0.1.52] - Unreleased

### Fixed

- Before the Windows agent opens the desktop, it disconnects an active Remote Desktop session. Windows was keeping that session and closing this one.

## [0.1.51] - Unreleased

### Fixed

- The Windows agent opens a second connection to the server for the desktop, instead of stopping on "The machine could not open its second connection."
- Categorize on the Software page reaches the server. The rows are System, Keep, and Bad, then a separator, then Unknown. Each row shows its mark. The Scope column starts hidden.

## [0.1.50] - Unreleased

### Fixed

- Retry on the version window stays open, shows whether the agent connected, and closes a few seconds later.

## [0.1.49] - Unreleased

### Fixed

- When this controller asks for the desktop, the Windows agent starts Remote Desktop. If that start fails, it tries again, up to three times.

## [0.1.48] - Unreleased

### Fixed

- The Windows agent no longer locks up when this controller asks it to open the desktop. It answers after it has finished receiving that request.
- When the agent and the server versions do not match, the Windows agent offers Retry, then Restart. It does not offer Register.

## [0.1.47] - Unreleased

### Added

- The Windows programs bar on a machine has a save icon on the right. It writes that machine's program list to a spreadsheet and opens the file in the registered spreadsheet application. The spreadsheet includes the file hash, the signing result, and the certificate fields.
- The Software page leads with a category mark and a listing mark. Programs and Store packages use a display. A service uses a wireless mark. Several rows can be selected. Right-click, Categorize, and choose System, Installed, Unknown, or Bad. That choice is stored as a number for the source and the name, and the category mark shows it on the next list.

### Fixed

- A matching registration number replaces a controller already saved for that login and machine name. The desktop receives the new certificate instead of being told it is already registered.

## [0.1.46] - Unreleased

### Fixed

- Closing a registration connection no longer uses the connection after it has already been freed. The close keeps its own reference until it has finished, and a second close while that is in progress is ignored. The server log names the connection id being closed.
- A refused registration now shows the server's own reason on the controller. The server log names that same reason when the number is rejected, the controller is already registered, or the certificate cannot be signed.
- The Windows programs snapshot no longer unions ``appx_packages``. That table is not in osquery, so the whole query failed and the agent posted an empty inventory. Store packages stay in the snapshot as ``source`` ``appx`` when ``programs.package_family_name`` is set.
- Windows program file hashes now follow an executable path that contains spaces, such as ``C:\Program Files\...\Uninstall.exe``.
- The Windows software list hides an MSI piece whose uninstall key sets SystemComponent. Visual Studio and the Windows SDK stay as their own entries. The hidden rows remain stored.
- The Windows software list hides a service whose signing certificate hash is one of the Windows certificates recorded in ``Programs``. Catalog-signed drivers now store that certificate. Another certificate stays visible, including Microsoft Code Signing and the hardware-compatibility publisher.
- One further Microsoft Windows certificate is left out for every source. On this machine that is Windows Setup Remediations, three Store packages, and 43 services.
- Five signing certificates are left out for every source. They cover the Windows shell packages, Print Dialog, Windows Setup Remediations, Photos, the Windows App Runtime package, and both Visual C++ 2015-2022 redistributables.
- On one machine, installed programs that share a certificate, a version, and a file hash are one row. The name joins those program names.
- Two more Microsoft Windows certificates are left out for services. One was already left out for every source. The other covers 17 services.
- A Microsoft Corporation certificate is left out for every source. On this machine it signs App Installer, Outlook, Terminal, Game Bar, Phone Link, and two Windows App Runtime packages.
- On one machine, services that share a file hash are one row. The name joins those service names.
- A Windows Store package shows the uninstall button. The command is ``Remove-AppxPackage`` for every user, using the package folder name.
- A Windows Store package is hashed from the executable named by Application in its AppxManifest.xml. Other files in the package folder are left alone. A package whose manifest names no executable is stored and left out of the list.
- Startup items stay stored and are left out of the software list.
- The one-machine software list is one row per source and name, the same grouping as the all-machines list. The reply keeps that machine's id and the highest version in the group.

## [0.1.45] - Unreleased

### Fixed

- The Windows tray asked the service for status before the management session was up, then kept **Disconnected**. The service now tells the tray when that session connects and when it drops.

## [0.1.44] - Unreleased

### Added

- Windows program rows include the PE file SHA-256 and Authenticode signer when a path resolves: status, certificate thumbprint, subject key id, publisher, issuer, and serial. The agent caches that per path and refreshes it when the file size or modification time changes. Registry publisher is unchanged. The server stores the fields on ``programs``.

### Changed

- The controller PIN command lists each network the registration broadcast is published on. ``Agent.offer`` returns those addresses after the six digits and the public IPv4 address.

## [0.1.43] - Unreleased

### Fixed

- After **log in to local machine**, the controller opens on **127.0.0.1** instead of probing every saved bridge address.
- Controller startup offers **Clear registration and log in** when local enrollment reports *already registered*; it clears saved logins, deregisters the controller row, and issues a new certificate in one flow.
- `Registration.deregister` on the Unix socket with a username removes every controller row for that user on this hostname (not only loopback `ip`), so recovery works after a controller has connected with a routable address.

- Windows in-place upgrades keep ``server.sqlite`` when the service shuts down. The installer ships **OLLMchat** ``v1.4.17`` ``libocsqlite`` (copy-over-delete promote instead of ``rename``), so registration survives NSIS upgrade.

## [0.1.42] - Unreleased

### Fixed

- Windows program inventory uses the osquery ``programs`` table only. The snapshot no longer unions the non-existent ``appx_packages`` table; MSIX rows use ``source`` ``appx`` when ``package_family_name`` is set.

## [0.1.41] - Unreleased

### Fixed

- After enrollment, the agent connects using host names only in the saved address list. ``address_list()`` had stored ``host:port`` lines; Windows ``getaddrinfo`` then failed on strings like ``192.168.88.132:817``.

## [0.1.40] - Unreleased

### Fixed

- Windows tray registration sends ``family`` ``windows``. ``Register.vala`` is built with ``G_OS_WIN32`` on the client library args, not only the server shared args.
- The Windows agent opens ``server.sqlite`` at service startup, same as the Linux agent, so enrollment and the connection loop do not run with a null client database.

## [0.1.39] - Unreleased

### Fixed

- The Windows installer stops the service once, kills tray and agent once, and renames in-use executables instead of retrying ``taskkill`` many times.
- The Windows tray status dialog matches ``Argus.Shared.Notice`` elsewhere: no duplicate Close action; Register appears when the machine is not connected.

## [0.1.38] - Unreleased

### Fixed

- The Windows installer stops the agent and tray in a loop and renames in-use executables before it replaces them, so upgrades no longer hang on a locked ``argus-tray.exe``.

## [0.1.37] - Unreleased

### Changed

- Release bump for Windows install and remote desktop testing.

## [0.1.36] - 2026-11-23

### Added

- Agents report the operating system, Debian packages, RPM packages, and Windows programs from osquery.
- The Assets page has Machines and Software. Machines is a grid of the one-row columns and has no rows. Hidden columns start off. Software is the word Software.
- The controller has a Linux desktop icon from the logo in argusrm.svg.
- Touch and hold the screen button on a Windows machine's General tab to open that desktop.
- The desktop is a page in this window, with an RDP row under Assets and a tab per machine.
- FreeRDP asks for the Windows password. Drives, the clipboard, and audio stay on the machine.
- The Windows agent turns Remote Desktop on when that edition allows it, and asks at the tray when someone is at the keyboard.
- The desktop bytes travel on a second connection. A late join starts from the first byte.
- The Windows agent reports each step while it opens the desktop.
- Meson test `registration-local-login` (root): temp server, real `argusrm-controller --give-me-a-certificate`, Bootstrap JSON, TCP probe, and TLS hello. Unit tests `registration-*` support it but are not a substitute.

### Changed

- A tag release no longer builds or publishes the controller AppImage. That build stays on its manual workflow.
- Window titles include the release version.
- Replace the Windows tray named-pipe protocol with `OLLMrpc` over loopback TCP (`127.0.0.1:4142`) using `OLLMchat` `v1.4.12`.
- The Windows agent turns Remote Desktop on without asking at the tray.
- The Windows agent sends its version when it connects, and it disconnects when the server is older.
- Pin `OLLMchat` to `v1.4.15` for Android CI (`x-android.yml`) and Windows MSYS packages (`OLLMCHAT_RELEASE` in `x-windows.yml`).
- Android builds link `ocrpc` and `ocsqlite` from Pixie only (`check-pixie-only.sh` blocks from-source native libs and non-Pixie jniLibs).
- `scripts/android/fetch-pixie-deps.sh` merges `ocrpc` and `ocsqlite` from OLLMchat `release.pins` with the pixiewood-pkgs sysroot.
- `packaging/android/stage-ollmchat-android-pins.sh` copies GTK IME and webkit Pixie pins from the pinned OLLMchat checkout before each APK build.
- Local controller registration uses the saved server row JSON shape end to end (`SQT.Server` wire, pkexec, and Bootstrap).
- Revamp registration and server connection configuration across agent, controller, and bootstrap flows.

### Fixed

- Debian packages depend on libocrpc1 and libocsqlite1, and RPM packages depend on libocrpc and libocsqlite. Shared-library detection skips both libraries because their SONAMEs have no version.
- Removing a machine from the controller no longer leaves argusrm-agent saying it is already registered. A connected agent drops its certificate when it is removed. A later run asks the server, and a rejected certificate is deleted so registration can continue.
- argusrm-agent --debug shows browse progress. argusrm-server --debug shows when a firewall port is opened or enforced, and when the allowlist changes.
- Windows discovery asks again every two seconds until the management server is advertising. The sixth PIN digit is drawn before registration starts.
- Windows discovery keeps a browse result that arrives after an earlier name whose address never comes back.
- Windows registration sends the certificate request. The variadic argument packer repeated the PIN in every string.
- The Windows service loads the GnuTLS module shipped beside the agent. Without it, registration aborts.
- The Windows installer waits until the service is gone before it creates the service again.
- Registration stores the host it connected to and the download port. The reply does not send the bind address.
- The registration window stays open until the agent is connected to the management server.
- The Windows registration window waits for the Windows service before it looks for the management server.
- The Windows installer creates the service. The previous command line was rejected, so the install removed the service and left it missing.
- The Windows installer kills the running agent and tray before it replaces the service.
- A stored registration the server does not accept is cleared, and the registration window is offered again.
- Start osquery initialization, startup sync, and package monitor on Windows immediately after pairing.
- Fix package snapshot sync instantiating abstract `Package` instead of the concrete `DebPackages`, `RpmPackages`, or `Programs` row type.
- Embed the approved Argus bird icon in Windows executables, tray icon, desktop windows, Start Menu shortcut, and NSIS installer.
- Stop the Windows tray from hanging on "Waiting for the Windows service…" after upgrades by accepting tray RPC connections before background `OSQuery` startup, enforcing single-instance tray execution, and querying service-side registration state.
- Add right-click menu, left-click status dialog, and UAC-elevated service restart to the Windows tray icon.
- Ship GLib's `gspawn-win64-helper.exe` and `gspawn-win64-helper-console.exe` in the Windows installer so `GLib.Subprocess` can launch `msiexec.exe`, `osqueryi.exe`, and remote commands.
- Query and serialize agent package snapshots (`Programs`, `DebPackages`, `RpmPackages`) using the wire-registered `GType` instead of the agent subclass type.
- Send the command line as stdin once a task process has started, so the Tasks pane shows what was run.
- End a Windows task with exit 127 when the process fails to start, instead of leaving it Running.
- Draw the Connected tick again when a machine reconnects.
- After startup sync, end tasks this agent process is not running, so a restarted machine is not left occupied by a task whose child never started.
- Run a Windows task command through GLib's command-line parser and report the process exit code. A quoted path such as the Adobe uninstaller was being escaped and then shown as exit 0.
- A silent Windows task reports `running` every five seconds while its process is alive, and the task ends when that process exits.
- A silent Windows task shows the executable name and its CPU time. A task whose agent connection closes before the command starts is marked failed.
- A Windows task starts on the signed-in desktop and stays running until every process that command started has exited. The exit code is the last of those processes.
- The Windows agent window shows the same version as the installer.
- The Windows agent is built against the RPC library that sends an integer array followed by its length, so a task reaches the machine.
- The Windows agent opens a fresh server connection after a restart, so a desktop request is understood.
- The Windows agent dials the server again as soon as the connection drops, then every two seconds until it is back.
- The Windows agent sends `RPC-Daemon.hello` on every reconnect, not only at startup.
- The tray shows a five-second countdown while it retries after a drop.
- The Windows tray no longer sticks on Connecting; each attempt is capped at eight seconds, then the five-second retry countdown runs again.
- The Windows agent dials the server off the main loop so the connect countdown ticks and times out instead of freezing.
- Initialize `opt_data_dir` before the server opens its database so the in-memory store loads agents from `/var/lib/argusrm/argus.sqlite`.
- The Android controller tears down RPC before reconnecting, retries every five seconds, shows Reconnecting…, and accepts a tap on the offline title to retry immediately.
- The desktop controller uses the same reconnect behaviour as Android.

## [0.1.2] - 2026-11-10

### Changed

- Linux commands are argusrm-server, argusrm-agent, argusrm-agent-gtk, argusrm-controller, and argusrm-controller-cli. The command-line agent package is argusrm-agent. On a desktop, argusrm-agent starts argusrm-agent-gtk and exits. Login starts that window from /etc/xdg/autostart/argusrm-agent-gtk.desktop.
- The server package includes argusrm-controller-cli. That command opens registration. On a machine without a desktop, argusrm-controller no longer opens registration.
- Registration listens on its own port. The connect window shows the command to run on the server. It can take an IP address or a domain when this machine cannot hear the broadcast. Connect checks that address every twenty seconds and asks for the PIN when registration is open.

### Added

- The agent is packaged as argusrm-agent and argusrm-agent-gtk. Servers install the command-line agent, argusrm-agent, which does not link GTK. argusrm-agent-gtk is the registration window.
- The controller lists agents and saved servers.

## [0.1.1] - 2026-11-08

### Changed

- The server no longer links GTK or libadwaita. Those libraries stay with the agent and the controller.
- The server registration reply is its own record. The controller keeps the shared registration record, and the reply on the socket is unchanged.

### Added

- The server package includes a SysV init script. Setup covers systemd and SysV init, including an LXC container that is not running systemd.
- Packages install from the RooJS repository by name.

## [0.1.0] - 2026-11-08

### Added

- Argus Remote Manager server, Linux agent, and controller, packaged as argusrm-server, argusrm-agent, and argusrm-controller.
- A managed machine enrolls with a short-lived PIN and stores a client certificate. The agent service stays stopped until that registration finishes.
- Linux agent service files for systemd and SysV init, plus Polkit policies for agent registration and a local controller certificate.
- The server downloads osquery for the agent. The agent reports system, CPU, logged-in user, and network interface identity.
- The controller can open enrollment, list agents, and run one command on one agent. Output is streamed back and stored under the Argus Remote Manager log directory.
- The server keeps a script library, cloned script repositories, and a task scheduler. A one-line controller command is a task.
- The server applies an nftables allowlist on its external port and accepts enrolled agents and controllers.
- On a desktop, the controller can sign in to the local server or enroll with a remote one, then open its window.
- A machine that cannot hear the server registers with sudo argus-agent --server ADDRESS --pin PIN. While registration is open, the controller prints that command with the server's public IPv4 address.
- Setup instructions cover starting the server, registering a desktop, a local machine, and a remote machine, and signing in the controller.
