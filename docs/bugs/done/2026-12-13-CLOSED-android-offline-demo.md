# Android controller needs an offline demo for first-time users and Google Play review
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Most people installing from the Android Store are unlikely to have a server set up. They will only get a prompt to connect, which is not useful for trying the app or reviewing it.
- 🔷 Provide a dummy scenario where the RPC calls are handled locally against a test database, without running a second process.
- 🔷 Evaluate what would have to change in the API or RPC library to call something locally instead of relaying it to a server.
- 🔷 Try the Phase 1 synthetic probe under `tests/` only. Build and test it without changing the main app.
- 🔷 Phase 2 is a SQL file under resources, imported into the in-memory demo database on load. Propose the inserts in this report first.
- 🔷 An install with no saved company boots straight into the demo. There is no Try demo button.
- 🔷 Switching to a live server is Companies, then Connect or Add a connection.
- 🔷 The dashboard shows the connected company name at the top, as the first text besides the icon. The demo says Demo company, and underneath tells the user to use Companies to connect to a real Argus RM server. A live connection shows that server's name.
- 🔷 The demo database is separate from the saved-company database and is initialized on Android startup.
- 🔷 Keep the demo code together so the pages do not grow platform checks. A stub lives at the top, and the Android file has the real work.
- 🔷 The dashboard company name and hint have no text until fill. Fill runs on load and when switching companies.
- 🔷 That demo code imports the sample database and calls the schema init used for the shared tables.
- 🔷 Use a Demo namespace with Setup and Session.
- 🔷 The company hint belongs on the company. That object knows whether it is the demo company. Fill is given the company.
- 🔷 A negative company id means the demo company. Do not add a demo flag.

### Success scenario

- A fresh Android install with no saved company opens the normal controller on the demo company. It does not wait for discovery and it does not show a Try demo choice.
- The dashboard icon stays. Above it, the first text is **Demo company**. Under that line: use Companies, below or on the menu, to connect to a real Argus RM server.
- Companies lists saved servers. Connect and Add a connection are the way onto a live server. After that connection opens, the dashboard names that company and hides the demo hint.
- The demo database is a separate file from the saved companies. It is loaded on Android startup. A saved company that fails to connect stays on the existing failure path.
- Saved companies and credentials are unchanged by opening the demo.

### Current behavior

- What you said
  - A Play Store install without a server has no useful way to try the controller.
- Outcome from source inspection
  - Without a usable saved connection, Android opens registration. There is no local sample company option.
  - This is a missing first-run feature, not a failure of normal registration. No device run or Google Play rejection was observed.

### Codebase observed behavior

- [`controller/android/Application.vala`](../../../controller/android/Application.vala) creates the existing `server.sqlite` for saved connections and opens `Dialog.Bootstrap`. Its `rpc` property is typed as `OLLMrpc.Client.SocketSession`.
- [`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) filters out records without certificates, then starts registration when none remain. Its live path creates `TlsSession`, sends `RPC-Daemon.hello`, and assigns `app.rpc` before calling `Window.open`.
- [`controller/tab/Dashboard.vala`](../../../controller/tab/Dashboard.vala) shows the centred icon and a Reconnect button. It does not name the open company.
- [`controller/tab/Settings.vala`](../../../controller/tab/Settings.vala) is the Companies list. The open row offers deregister. Another row offers Connect. The last row is Add a connection. The sidebar label for that page is Switch company.
- [`shared/RegisterWindow.vala`](../../../shared/RegisterWindow.vala) starts discovery on the registration page and supports entering a server address. The same-machine registration button is excluded on Android.
- [`controller/android/Window.vala`](../../../controller/android/Window.vala) builds the normal pages in `open` and polls the session's `connected` state. It forwards `event.osquery` notifications to the stores.
- [`controller/store/Agent.vala`](../../../controller/store/Agent.vala), [`controller/store/Monitoring/Issues.vala`](../../../controller/store/Monitoring/Issues.vala), and [`controller/tab/Tasks.vala`](../../../controller/tab/Tasks.vala) already use `app.rpc` for calls or notifications. They do not need a separate demo UI or fake data injected into each store.
- [`controller/Rdp/Viewer.vala`](../../../controller/Rdp/Viewer.vala) also opens a local listener for the real RDP viewer. Replacing `app.rpc` alone does not turn every network action into a simulation.
- [`controller/meson.build`](../../../controller/meson.build) compiles `android/Server.vala` on Android and `linux/Server.vala` otherwise. Same class name, one file. [`meson.build`](../../../meson.build) builds `server/` only on Linux, so the Android controller cannot link those handlers. [`packaging/android/fetch-pixie-deps.sh`](../../../packaging/android/fetch-pixie-deps.sh) takes Android `ocrpc` and `ocsqlite` from the OLLMchat release packages.
- [`server/SQT/Agent.vala`](../../../server/SQT/Agent.vala) reads agent rows but derives connection status from live sockets. [`server/SQT/Task.vala`](../../../server/SQT/Task.vala) also touches scheduler and agent state. These handlers cannot be reused wholesale by pointing them at another database.
- [`shared/OSQuery/SystemInfo.vala`](../../../shared/OSQuery/SystemInfo.vala) uses a transport-based caller check and a class-level database even though it lives under `shared/`. [`shared/Agent.vala`](../../../shared/Agent.vala) `user` reads `request.connection` before any query. A demo request with no connection cannot call those list methods or `Request.dispatch`.
- [`server/tests/monitoring-issues.vala`](../../../server/tests/monitoring-issues.vala) already demonstrates in-process `Request.dispatch()` with a fake connection and test database. It still constructs the server `Application` and registers server handlers, so it is precedent for a harness, not a drop-in Android backend.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ Phase 1 — Prove the existing RPC session can dispatch locally

- Implement an Argus-owned `DemoSession` subclass of `OLLMrpc.Client.SocketSession`, with local overrides of `call`, `connect`, and `disconnect`. Leave the `app.rpc` type and live TLS path unchanged.
  - OLLMchat [v1.4.25](https://github.com/roojs/OLLMchat/releases/tag/v1.4.25) exposes virtual async `call`, protected `connected` state, and inherited lifecycle methods on Android. No fork, socket listener, subprocess, or change to the wire protocol is indicated.
  - Use the same `Request`/`Response` objects and async `.begin`/`.end` contract. Do not call the parent socket implementations in demo mode.
  - Match response types, empty results and thrown errors at the call boundary. Where stores expect refreshes, emit the existing notification shapes after committing the local change.
  - Prefer a per-session dispatch map for the subset of supported methods. `Request.dispatch()` itself needs a `Transport.Connection`, and `Request.reply()` writes through it. Reuse database queries where practical, not production caller checks or the process-wide handler registry.
  - A controller-wide abstraction is the fallback if the packaged API lacks the required override. It would touch more call sites because some consumers, including registration, still accept `SocketSession`.

##### Standalone Android probe

- [`tests/android-demo-session-probe.vala`](../../../tests/android-demo-session-probe.vala) holds the subclass and calls it through a `SocketSession` reference, the same type as `app.rpc`.
- It checks local connect, an asynchronous typed reply with the matching ID, the error from an unsupported request, and the error after disconnect. It needs no server, credentials, demo database, or installed controller.
- [`tests/meson.build`](../../../tests/meson.build) exposes the probe as a non-default, non-installed Android executable.
- Use the **Prepare and configure Pixiewood** steps in the [Android CI workflow](../../../.github/workflows/x-android.yml) if the local build is not configured or does not yet know the probe target. Those steps use the project's Android build helper with `PIXIEWOOD_PHASE=setup` and `PIXIEWOOD_PHASE=configure`.
- From the configured tree, build only the probe with `scripts/android/meson-for-pixiewood.sh compile -C .pixiewood/bin-aarch64 tests/argus-android-demo-session-probe`. The wrapper selects the same Meson and environment as the standard Android build.
- [`packaging/android/build-apk.sh`](../../../packaging/android/build-apk.sh) is the existing entry point when an actual APK is needed. It is not needed for this standalone probe.
- The standalone arm64 probe ran on the connected Android phone with the matching Pixie libraries. It printed `PASS: local RPC reply, unsupported method, and disconnect` and exited zero.

#### ✔️ Phase 2 — Import the sample company from a resource SQL file

- The sample company is **North Pier Books**, a shop with three machines. The rows use fixed ids and fixed UTC times so every join stays the same on each load.
- `controller/resources/demo-company.sql` is inserts only. It is compiled into the controller resource `/argusrm/demo-company.sql`.
- The seed is inserts only. Phase 3 loads it. The schema helpers are `Agent.init_db`, `OsReleases.init_db`, `OSQuery.init_db`, `SQT.init_db`, and `AptSources.init_db`. Those helpers create the tables, including the `apt_sources_catalog` view `DebPackages.list` joins. The seed does not fill the apt catalog, so each deb package is a leaf.
- `connected` is not a column. Demo `Agent.list` and `Task.all_targets` report ids 1 and 2 connected, and id 3 disconnected.
- Machines:
  - `npb-till` (1), Windows 11, connected. Programs inventory. Disk OK. One failed task.
  - `npb-office` (2), Debian 12, connected. Deb packages are current. Swap is forced off. That is the enable edit.
  - `npb-stock` (3), Debian 12, last seen 12 Dec. Disk critical, load warning, two packages waiting. One completed task.
- The enable edit is `monitor_check` id 5, `check_swap` on `npb-office`. The global swap row is on. The machine row `monitor_service` id 4 has `check_id` 5 and `enabled` -1, so the check is forced off and stays out of Active Issues. `MonitorCheck.enable` with `0` deletes that override. Reloading the machine's checks shows swap on and unchecked. Active Issues stays the two stock rows.
- Task run ids and log directories are empty, so a history row does not point at a real log folder.
- Answering those calls is Phase 4. Shell commands, package installs, Git fetches, enrollment, and remote desktop stay unavailable. An unhandled demo request is an error, never a real socket and never a fake success.

##### `controller/resources/demo-company.sql`

#### Add — new file of sample-company inserts

New file `controller/resources/demo-company.sql`. The demo session executes it after the schema helpers. Inserts only.

```sql
-- North Pier Books. Inserts only, after Agent, OsReleases, OSQuery,
-- SQT, and AptSources init_db. Ids are fixed.
-- 1795162500  2026-11-20 08:15 UTC  registered
-- 1796115600  2026-12-01 09:00 UTC  stock export
-- 1797085320  2026-12-12 14:22 UTC  stock disk issue, till task
-- 1797187200  2026-12-13 18:40 UTC  office price-list task
-- 1797234900  2026-12-14 07:55 UTC  last report from the connected machines

INSERT INTO agent (
	id, fingerprint, status, ip, created, requester, username, hostname,
	is_controller, last_connected, version
) VALUES
	(1, 'aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11aa11',
		1, '192.0.2.11', 1795162500, 'alex', 'alex', 'npb-till',
		0, 1797234900, '0.1.148'),
	(2, 'bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22bb22',
		1, '192.0.2.12', 1795162500, 'sam', 'sam', 'npb-office',
		0, 1797234900, '0.1.148'),
	(3, 'cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33cc33',
		1, '192.0.2.13', 1795162500, 'stock', 'stock', 'npb-stock',
		0, 1797085320, '0.1.148');

INSERT INTO os_releases (
	id, short_id, distro, platform, family, name, version,
	major, minor, codename, released, eol, is_lts, updated
) VALUES
	(1, 'debian-12', 'debian', 'debian', 'debian', 'Debian 12', '12',
		12, 0, 'bookworm', '2023-06-10', '2028-06-30', 1, 1797234900),
	(2, 'windows-11', 'windows', 'windows', 'windows', 'Windows 11', '24H2',
		10, 0, '24H2', '2024-10-01', '2029-10-14', 0, 1797234900);

INSERT INTO system_info (
	id, agent_id, hostname, uuid, cpu_type, cpu_brand,
	cpu_physical_cores, cpu_logical_cores, physical_memory,
	hardware_vendor, hardware_model, computer_name, local_hostname,
	added_dt, updated_dt
) VALUES
	(1, 1, 'npb-till', 'till-uuid-1', 'x86_64', 'Intel N100',
		4, 4, 8589934592,
		'Dell', 'OptiPlex Micro', 'npb-till', 'npb-till',
		1795162500, 1797234900),
	(2, 2, 'npb-office', 'office-uuid-2', 'x86_64', 'Intel Core i5-1240P',
		4, 8, 17179869184,
		'Lenovo', 'ThinkPad', 'npb-office', 'npb-office',
		1795162500, 1797234900),
	(3, 3, 'npb-stock', 'stock-uuid-3', 'x86_64', 'AMD Ryzen 5 5600G',
		6, 12, 34359738368,
		'Beelink', 'SER5', 'npb-stock', 'npb-stock',
		1795162500, 1797085320);

INSERT INTO os_version (
	id, agent_id, name, version, major, minor, patch, build,
	platform, platform_like, codename, arch,
	pkgs_updated, pkgs_status, reboot_required, added_dt, updated_dt
) VALUES
	(1, 1, 'Microsoft Windows 11 Pro', '24H2', 10, 0, 0, '26200',
		'windows', 'windows', '24H2', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(2, 2, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797234900, 1, 0, 1795162500, 1797234900),
	(3, 3, 'Debian GNU/Linux', '12', 12, 0, 0, '',
		'debian', 'debian', 'bookworm', 'x86_64',
		1797085320, 0, 0, 1795162500, 1797085320);

INSERT INTO cpu_info (
	id, agent_id, model, manufacturer, number_of_cores, logical_processors,
	current_clock_speed, max_clock_speed, socket_designation
) VALUES
	(1, 1, 'Intel N100', 'Intel', 4, 4, 800, 3400, 'CPU0'),
	(2, 2, 'Intel Core i5-1240P', 'Intel', 4, 8, 1200, 4400, 'CPU0'),
	(3, 3, 'AMD Ryzen 5 5600G', 'AMD', 6, 12, 1400, 4400, 'CPU0');

INSERT INTO uptime (
	id, agent_id, days, hours, minutes, seconds, total_seconds
) VALUES
	(1, 1, 2, 3, 10, 0, 183000),
	(2, 2, 14, 2, 0, 0, 1216800),
	(3, 3, 40, 6, 20, 0, 3482400);

INSERT INTO logged_in_users (
	id, agent_id, type, user, tty, host, time, pid
) VALUES
	(1, 1, 'user', 'alex', 'console', '', 1797234900, 1400),
	(2, 2, 'user', 'sam', 'seat0', '', 1797231000, 2104);

INSERT INTO interface_addresses (
	id, agent_id, interface, address, mask, type
) VALUES
	(1, 1, 'Ethernet', '192.0.2.11', '255.255.255.0', 'ipv4'),
	(2, 2, 'wlp0s20f3', '192.0.2.12', '255.255.255.0', 'ipv4'),
	(3, 3, 'enp1s0', '192.0.2.13', '255.255.255.0', 'ipv4');

INSERT INTO mounts (
	id, agent_id, device, path, type, blocks, blocks_free, blocks_available, blocks_size
) VALUES
	(1, 1, 'C:', 'C:', 'NTFS', 200000000, 124000000, 124000000, 4096),
	(2, 2, '/dev/nvme0n1p2', '/', 'ext4', 100000000, 59000000, 54000000, 4096),
	(3, 3, '/dev/sda2', '/', 'ext4', 50000000, 30000000, 28000000, 4096),
	(4, 3, '/dev/sdb1', '/srv', 'ext4', 50000000, 3000000, 2000000, 4096);

INSERT INTO programs (
	id, agent_id, source, name, version, publisher, architecture, system_component
) VALUES
	(1, 1, 'programs', 'North Pier Till', '3.4.1', 'North Pier Books', 'x64', '0'),
	(2, 1, 'programs', 'LibreOffice', '24.8.2', 'The Document Foundation', 'x64', '0'),
	(3, 1, 'programs', 'Microsoft Edge', '131.0.2903.86', 'Microsoft Corporation', 'x64', '0');

INSERT INTO deb_packages (
	id, agent_id, name, version, arch, size, status, section, priority
) VALUES
	(1, 2, 'bash', '5.2.15-2+b7', 'amd64', 1760000, 'install ok installed', 'shells', 'required'),
	(2, 2, 'coreutils', '9.1-1', 'amd64', 3200000, 'install ok installed', 'utils', 'required'),
	(3, 2, 'openssh-server', '1:9.2p1-2+deb12u7', 'amd64', 600000, 'install ok installed', 'net', 'optional'),
	(4, 2, 'firefox-esr', '128.5.0esr-1~deb12u1', 'amd64', 72000000, 'install ok installed', 'web', 'optional'),
	(5, 3, 'bash', '5.2.15-2+b2', 'amd64', 1760000, 'install ok installed', 'shells', 'required'),
	(6, 3, 'nginx', '1.22.1-9', 'amd64', 900000, 'install ok installed', 'httpd', 'optional'),
	(7, 3, 'openssl', '3.0.11-1~deb12u2', 'amd64', 1400000, 'install ok installed', 'utils', 'important');

INSERT INTO package_updates (
	id, agent_id, name, since
) VALUES
	(1, 3, 'nginx', 1797085320),
	(2, 3, 'openssl', 1797085320);

INSERT INTO monitor_service (
	id, check_id, check_name, service_description, enabled
) VALUES
	(1, 0, 'check_disk', 'Disk space', 1),
	(2, 0, 'check_load', 'Load average', 1),
	(3, 0, 'check_swap', 'Swap', 1),
	(4, 5, '', '', -1);

INSERT INTO monitor_check (
	id, agent_id, check_name
) VALUES
	(1, 1, 'check_disk'),
	(2, 1, 'check_load'),
	(3, 2, 'check_disk'),
	(4, 2, 'check_load'),
	(5, 2, 'check_swap'),
	(6, 3, 'check_disk'),
	(7, 3, 'check_load');

INSERT INTO monitor_state (
	id, agent_id, service_id, current_state, hard_state,
	observed_ts, received_ts, last_state_change_ts, last_hard_change_ts,
	issue_since_ts, plugin_output
) VALUES
	(1, 1, 1, 0, 0,
		1797234900, 1797234900, 1795162500, 1795162500,
		0, 'DISK OK - C: 38% used'),
	(2, 2, 1, 0, 0,
		1797234900, 1797234900, 1795162500, 1795162500,
		0, 'DISK OK - / 41% used'),
	(3, 2, 2, 0, 0,
		1797234900, 1797234900, 1795162500, 1795162500,
		0, 'OK - load average: 0.21, 0.18, 0.12'),
	(4, 3, 1, 2, 2,
		1797085320, 1797085320, 1797085320, 1797085320,
		1797085320, 'DISK CRITICAL - /srv 94% used'),
	(5, 3, 2, 1, 1,
		1797234900, 1797234900, 1797234900, 1797234900,
		1797234900, 'WARNING - load average: 4.21, 3.10, 2.05');

INSERT INTO task (
	id, name, command, is_draft, is_template, scheduled, completed
) VALUES
	(1, 'Reprint the price list', 'echo price-list', 0, 0, 1797187200, 1797187260),
	(2, 'Clear the till cache', 'echo till-cache', 0, 0, 1797085320, 1797085380),
	(3, 'Export the stock count', 'echo stock-count', 0, 0, 1796115600, 1796115900);

INSERT INTO task_target (
	id, task_id, agent_id, scheduled, started, ended, success
) VALUES
	(1, 1, 2, 1797187200, 1797187200, 1797187260, 0),
	(2, 2, 1, 1797085320, 1797085320, 1797085380, 1),
	(3, 3, 3, 1796115600, 1796115600, 1796115900, 0);
```

##### `controller/resources/argusrm.gresource.xml`

#### Add — compile the seed into `/argusrm/demo-company.sql`

In the `/argusrm` gresource, after `<file>style.css</file>`.

```xml
    <file>demo-company.sql</file>
```

#### ✔️ Phase 3 — Boot an unconfigured Android install into the demo

- There is no Try demo button and no Exit demo action.
- On every Android start, after `server.sqlite` is opened, replace `demo.sqlite` in the same config directory and load it. That file is not the saved-company database. Replacing it each start puts the seed back, so the enable edit lasts until the next launch and a page reload in the same launch still shows it.
- Schema helpers, then the resource SQL: `Agent.init_db`, `OsReleases.init_db`, `OSQuery.init_db`, `SQT.init_db`, `AptSources.init_db`, then `/argusrm/demo-company.sql`. A failed exec is a warning with the database error. It does not open registration instead.
- When the saved-company list has no certificate, Android opens the demo window and does not start discovery. Desktop still opens registration. Add a connection still opens registration. A saved company that fails to connect stays on the existing failure path.
- The demo company is an unsaved `Server` with hostname **Demo company** and `id` `-1`. A stored company id is greater than zero, and a company that has not been saved yet stays at zero. `hint` is set only when `id` is below zero. The row is not inserted into `server.sqlite`. `save` updates only `id` greater than zero, and `remove` returns when `id` is below one, so this object is not written or deleted. Companies does not list it, because its name is empty. Connect and Add a connection stay the way onto a live server. After that live session opens, the dashboard uses that company's name.
- The window header stays the title only. The company name and the hint are created empty. `Window.open` calls `dashboard.fill` with the open company, and the hostname notify calls it again. The company supplies its title and its hint. A saved company has an empty hint.
- Demo code lives in namespace `Argus.Controller.Demo`. `Setup` imports the database and calls the schema init. `Session` is the local RPC session. Desktop compiles the stubs in `controller/Demo/`. Android compiles `controller/android/Demo/` instead, same class names, same pattern as `Server.vala`. Call sites do not grow `#if`.
- `Setup.prepare` replaces `demo.sqlite`, then calls `Agent.init_db`, `AgentPending.init_db`, `OsReleases.init_db`, `OSQuery.init_db`, `SQT.init_db`, `AptSources.init_db`, and `ProgramMatrix.init_db`, then executes `/argusrm/demo-company.sql`. Those are the schema calls the server makes. It does not register server handlers and it does not call `Script.import_defaults`.
- Until Phase 4 fills `Session.call`, a demo request returns unavailable. The window still opens.
- Verify a fresh Android data directory in airplane mode: the dashboard reads Demo company, Companies offers Add a connection, and no discovery socket is opened. Then connect to a real test server and confirm the dashboard names that company and the demo file is untouched. A failed probe of a saved company does not open the demo.
- In [Play Console's app access instructions](https://support.google.com/googleplay/android-developer/answer/9859455?hl=en#sign-in-details), say the app opens on Demo company and that Companies is how to reach a real server. This is a review path, not a guarantee of acceptance.

##### `controller/Demo/namespace.vala`

#### Add — Demo namespace

New file, compiled on every controller build. Same copyright header as `controller/tab/Dashboard.vala`.

```vala
/**
 * Offline sample company.
 *
 * {@link Setup} loads the sample database.
 * The open company carries the dashboard hint.
 * {@link Session} answers controller calls locally.
 * Android compiles its own copies of those two classes.
 *
 * == Example ==
 *
 * {{{
 * app.setup = new Argus.Controller.Demo.Setup(app);
 * app.setup.prepare();
 * }}}
 */
namespace Argus.Controller.Demo
{
	internal class NamespaceDoc {}
}
```

##### `controller/Demo/Setup.vala`

#### Add — stub Setup

New file, compiled when the host is not Android. `open_unconfigured` does nothing. The company row decides the hint.

```vala
namespace Argus.Controller.Demo
{
	/**
	 * Desktop stand-in for the sample company.
	 */
	public class Setup : GLib.Object
	{
		/**
		 * Controller that owns this object.
		 */
		public Application app { get; private set; }

		/**
		 * @param app the controller process
		 */
		public Setup(Application app)
		{
			this.app = app;
		}

		/**
		 * No sample database on the desktop.
		 */
		public void prepare()
		{
		}

		/**
		 * Desktop has no sample company to open.
		 *
		 * @param bootstrap the startup dialog
		 * @return false so startup continues with registration
		 */
		public bool open_unconfigured(Dialog.Bootstrap bootstrap)
		{
			return false;
		}
	}
}
```

##### `controller/Demo/Session.vala`

#### Add — stub Session

New file, compiled when the host is not Android. It is not constructed. The class exists so the Android file can replace it under the same name.

```vala
namespace Argus.Controller.Demo
{
	/**
	 * Desktop stand-in. Startup never assigns this as ''app.rpc''.
	 */
	public class Session : OLLMrpc.Client.SocketSession
	{
		/**
		 * Disconnected stand-in.
		 */
		public Session()
		{
			base("", "", "");
		}
	}
}
```

##### `controller/android/Demo/Setup.vala`

#### Add — Android Setup loads the sample database

New file, compiled only on Android, in place of `controller/Demo/Setup.vala`. `prepare` builds `demo.sqlite`. `open_unconfigured` assigns `Demo.Session` and opens the window. It does not save the company and it does not start discovery.

```vala
namespace Argus.Controller.Demo
{
	/**
	 * Sample company for an Android controller with no saved server.
	 */
	public class Setup : GLib.Object
	{
		/**
		 * Controller that owns this object.
		 */
		public Application app { get; private set; }
		/**
		 * Sample database, or null before {@link prepare}.
		 */
		public SQ.Database database { get; private set; }

		/**
		 * @param app the controller process
		 */
		public Setup(Application app)
		{
			this.app = app;
		}

		/**
		 * Replace ''demo.sqlite'' and load the sample company.
		 */
		public void prepare()
		{
			var path = GLib.Path.build_filename(this.app.config_dir, "demo.sqlite");
			if (GLib.FileUtils.test(path, GLib.FileTest.EXISTS)) {
				GLib.FileUtils.unlink(path);
			}
			this.database = new SQ.Database(path, true);
			Argus.Shared.Agent.init_db(this.database);
			Argus.Shared.AgentPending.init_db(this.database);
			Argus.Shared.OsReleases.init_db(this.database);
			Argus.Shared.OSQuery.init_db(this.database);
			Argus.Shared.SQT.init_db(this.database);
			Argus.Shared.OSQuery.AptSources.init_db(this.database);
			Argus.Shared.SQV.ProgramMatrix.init_db(this.database);
			try {
				var sql = (string) GLib.resources_lookup_data(
					"/argusrm/demo-company.sql", GLib.ResourceLookupFlags.NONE).get_data();
				string errmsg;
				if (Sqlite.OK != this.database.db.exec(sql, null, out errmsg)) {
					GLib.warning("demo company: %s", this.database.db.errmsg());
				}
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
			}
		}

		/**
		 * Open the unsaved Demo company.
		 *
		 * @param bootstrap the startup dialog
		 * @return true after the demo window is requested
		 */
		public bool open_unconfigured(Dialog.Bootstrap bootstrap)
		{
			var server = new SQT.Server() {
				id = -1,
				hostname = "Demo company"
			};
			var session = new Session();
			var hello = new OLLMrpc.Request() {
				method = "RPC-Daemon.hello"
			};
			session.connect.begin(hello, null, (obj, res) => {
				session.connect.end(res);
				this.app.rpc = session;
				this.app.running_window = true;
				this.app.window.open(server, "");
				bootstrap.request_close();
			});
			return true;
		}
	}
}
```

##### `controller/android/Demo/Session.vala`

#### Add — Android Session connects locally

New file, compiled only on Android, in place of `controller/Demo/Session.vala`. Phase 4 replaces `call` with the sample-company map. Until then an unknown method is unavailable.

```vala
namespace Argus.Controller.Demo
{
	/**
	 * Local session for the sample company. No socket is opened.
	 */
	public class Session : OLLMrpc.Client.SocketSession
	{
		/**
		 * Disconnected until {@link connect}.
		 */
		public Session()
		{
			base("", "", "");
		}

		/**
		 * Mark the session connected. The hello request is not sent.
		 *
		 * @param hello_request ignored
		 * @param boot ignored
		 * @return true
		 */
		public override async bool connect(
			OLLMrpc.Request hello_request, OLLMrpc.ClientBoot? boot = null)
		{
			this.connected = true;
			return true;
		}

		/**
		 * No sample call is implemented yet.
		 *
		 * @param request the controller call
		 * @return nothing; unavailable methods throw
		 */
		public override async OLLMrpc.Response call(OLLMrpc.Request request) throws GLib.Error
		{
			GLib.Idle.add(() => {
				this.call.callback();
				return GLib.Source.REMOVE;
			});
			yield;
			if (!this.connected) {
				throw new OLLMrpc.RpcErrorCode.NOT_CONNECTED("The demo is disconnected.");
			}
			throw new OLLMrpc.RpcErrorCode.METHOD_NOT_FOUND(
				"No demo handler for " + request.method);
		}

		/**
		 * Drop the local connected flag.
		 */
		public override void disconnect()
		{
			this.connected = false;
		}
	}
}
```

##### `controller/dialog/Bootstrap.vala`

#### Remove — `request_close` is private

Setup is another namespace in this library and calls this after the demo window opens. The method body stays as it is.

```vala
		private void request_close()
```

#### Replace with

```vala
		internal void request_close()
```

#### Replace with — an empty company list asks Setup

In `check`, where an empty certificate list currently calls `connect_remote`. No platform check. The desktop stub returns false.

```vala
			if (this.adding) {
				this.connect_remote();
				return;
			}
			if (this.servers.size < 1 && this.app.setup.open_unconfigured(this)) {
				return;
			}
			if (this.servers.size < 1) {
				this.connect_remote();
				return;
			}
```

##### `shared/SQT/Server.vala`

#### Add — the company hint follows the id

On `Server`, next to `hostname`. Read-only, so the existing bin and JSON checks leave it out. No new column and no demo flag. `id` `-1` is the sample company. Zero is an unsaved company. A stored company is greater than zero.

```vala
		/**
		 * Line under the company name on the dashboard.
		 *
		 * Set when {@link id} is below zero, which is
		 * the sample company. Empty for a stored company
		 * and for one not saved yet.
		 */
		public string hint {
			owned get {
				if (this.id >= 0) {
					return "";
				}
				return "Use Companies, below or on the menu, " +
					"to connect to a real Argus RM server.";
			}
		}
```

##### `controller/tab/Dashboard.vala`

#### Add — empty company name and hint, filled later

Fields on `Dashboard`, and in the constructor before `this.append(grid)`. Both start with no text. The label is the name. The company is the `Server` passed to `fill`.

```vala
		/**
		 * Company name shown above the icon.
		 * {@link fill} sets the text.
		 *
		 * Gtk.Widget already owns the name field,
		 * so this label is company_name.
		 */
		public Gtk.Label company_name;
		/**
		 * Sample-company line.
		 * {@link fill} copies {@link SQT.Server.hint}.
		 */
		public Gtk.Label hint;
```

```vala
			this.company_name = new Gtk.Label("") {
				halign = Gtk.Align.CENTER,
				margin_top = 24,
				wrap = true,
				visible = false,
				css_classes = { "title-1" }
			};
			this.append(this.company_name);
			this.hint = new Gtk.Label("") {
				halign = Gtk.Align.CENTER,
				margin_top = 6,
				margin_start = 24,
				margin_end = 24,
				wrap = true,
				visible = false
			};
			this.append(this.hint);
```

#### Add — fill sets the name and the hint

New method on `Dashboard`.

```vala
		/**
		 * Show this company's name, and its hint
		 * when it has one.
		 *
		 * @param company the open company
		 */
		public void fill(SQT.Server company)
		{
			this.company_name.label = company.title;
			this.company_name.visible = company.title != "";
			this.hint.label = company.hint;
			this.hint.visible = company.hint != "";
		}
```

##### `controller/Window.vala` and `controller/android/Window.vala`

#### Add — fill the dashboard when the company opens

At the end of `open`, after the page content is assigned. The hostname notify that already retitles the content header calls the same `fill`.

```vala
			this.dashboard.fill(this.server);
```

##### `controller/Application.vala` and `controller/android/Application.vala`

#### Add — construct Setup before Bootstrap

Property on both `Application` classes. Desktop startup assigns `new Demo.Setup(this)` and does not call `prepare`. Android startup assigns it and calls `prepare` after `server.sqlite` is opened.

```vala
		/**
		 * Sample company. The desktop object does not open one.
		 */
		public Demo.Setup setup { get; private set; }
```

##### `controller/meson.build`

#### Add — one Setup and one Session per host

Next to the `Server.vala` host switch. The namespace file stays in the shared controller sources.

```vala
	'Demo/namespace.vala',
```

```vala
if host_machine.system() == 'android'
	sources += files(
		'android/Demo/Setup.vala',
		'android/Demo/Session.vala',
	)
else
	sources += files(
		'Demo/Setup.vala',
		'Demo/Session.vala',
	)
endif
```

### LLM

- ℹ️ Phase 2 seed follows the live list queries. Active Issues needs a global `monitor_service` with `enabled` 1, `check_id` 0, and no machine row with `enabled` -1. `pkgs_status` 0 needs `package_updates` rows plus `os_version.pkgs_updated` set. `os_status` 1 needs one `os_releases` row on that platform whose `eol` is still ahead, and no newer `released` date.
- ℹ️ `os_version` for Windows uses major 10 and minor 0 so it joins the Windows 11 release row. Debian uses major 12 and minor 0.
- ℹ️ Addresses are TEST-NET-1 (`192.0.2.0/24`). Fingerprints are repeated nybbles, not certificates.
- ℹ️ 2026-12-14: No Try demo button. Unconfigured Android boots into an unsaved Demo company. Companies → Connect or Add a connection is the live path. The demo file is recreated on each Android start. Phase 4 does not register server handlers; `Agent.user` needs a connection, and `server/` is not in the Android build.
- ℹ️ 2026-12-14: Namespace `Argus.Controller.Demo` has `Setup` and `Session`. Desktop compiles the stubs. Android compiles the replacements. `Setup.prepare` calls the shared `init_db` helpers and imports the SQL. Dashboard text is applied in `fill`, not in the constructor. The sample company is `id` `-1`. `hint` is empty unless `id` is below zero. Fill receives that row.
- ℹ️ 2026-12-14: Closed when the boot path landed. Answering the sample calls is [`2026-12-14-FEATURE-android-demo-rpc.md`](../2026-12-14-FEATURE-android-demo-rpc.md). This report does not include those handlers.
- ℹ️ 2026-12-14: Phase 2 and Phase 3 are in the tree. The seed is `controller/resources/demo-company.sql`. Android `Demo.Setup.prepare` reloads `demo.sqlite` after `server.sqlite` opens. An empty company list opens the unsaved company `id` -1. The dashboard label is `company_name` because `Gtk.Widget` already owns `name`. Play Console text is still only the note in this report.
- ℹ️ 2026-12-14: Desktop `controller/argusrm-controller` compiled. The existing Android Pixie build stopped in `Bootstrap.vala` on `allow_resume` and `allow_reconnect`, which the Android `ocrpc` VAPI does not have. Valac reported no error in the new Demo files. That Bootstrap mismatch was not changed.
- ℹ️ The subclass compiled against the Android Pixie `ocrpc` v1.4.25 VAPI and linked against the active Pixie libraries. No controller, APK, or server was built or installed.
- ℹ️ 2026-12-13: The initial Pixie preflight rejected local `ocrpc` `1.4.22`. The published `ocrpc` and `ocsqlite` `1.4.25` packages were then fetched and activated. The original sysroot was preserved at `.pixiewood/pixie-refresh.63MVoF/previous` and the Pixie preflight passed.
- ℹ️ Plain Ninja regeneration invoked `meson.real` without the shim's `PYTHONPATH`, loading system Meson `1.7.0`. The existing Android shim already had `1.12.1`. The minimum at `controller/meson.build` dates to 2026-11-15 (`463073a7`).
- ℹ️ The probe built in the same directory using the existing Android environment. Meson printed stale cached dependency version labels, but the compile/link commands point to the active Pixie sysroot and its pkg-config wrapper reports `ocrpc` and `ocsqlite` `1.4.25`.
- ✔️ 2026-12-13: The phone test staged only the executable and its dynamic dependencies in an ADB temporary directory, removed after the run. The test did not use the installed controller or its data.
- ℹ️ Most of the work is fixture coverage and mode lifecycle, not transport. Avoid duplicating complex server SQL: extract transport-free query code only where necessary and test parity with the live contract.
- 🚫 Do not ship a localhost management daemon, reuse the real registration database for demo rows, or treat a failed real connection as permission to enter demo automatically.
