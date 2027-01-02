# Company dashboard stays empty after switching to another company

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 After switching to another company, the dashboard did not show monitors as updates, warnings, or the other dashboard counts.
- 🔷 After switching to another company, the dashboard still did not show monitors as updates, warnings, or the other dashboard counts.
- 🔷 For the time being, toast if the server does not have the company dashboard call.

### Success scenario

- After a company switch, a server that answers `Company.load` still fills the dashboard counts and issue rows.
- If the server does not have `Company.load`, the dashboard toasts that this server does not have the company dashboard.
- The missing-call toast is the interim behaviour. The dashboard does not invent counts from the older list calls.

### Current behavior

- What you said
  - You switched to another company and tested the dashboard.
  - None of the monitors came through as updates, warnings, and the other dashboard counts.
- Tool calls
  - Read [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) `load`.
  - Read the desktop controller log already on disk.
  - Read saved companies.
  - Read the running controller TCP connection.
  - Read the Media Outreach server binary over SSH.
- Observable outcome
  - The controller opened Texon, then switched to Media Outreach.
  - Both `Company.load` calls returned an error with an empty message.
  - `MonitorCheck.issues` on Media Outreach succeeded.
  - The dashboard first fill never stored counts or issue rows.

### Codebase observed behavior

- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) fills a live company only from `Company.load`, then later from `Company.assets`, `Company.updates`, and `Company.issues`.

```vala
					response = yield this.window.app.rpc.call(new OLLMrpc.Request() {
						method = "Company.load"
					});
				} catch (GLib.Error e) {
					this.busy = false;
					this.dirty_assets = true;
					this.dirty_updates = true;
					this.dirty_issues = true;
					if (this.window.app.rpc.connected) {
						this.failed(e.message);
					}
					return;
				}
```

- A failed first fill leaves `company_detail` at zeros. `fill` then paints `0 Updates`, `0 Critical`, and `0 Warning`, and the issue boxes stay hidden.
- [`controller/store/Monitoring/Issues.vala`](../../controller/store/Monitoring/Issues.vala) still loads `MonitorCheck.issues`. That call does not write the dashboard.
- [`OLLMchat/libocrpc/Client/Session.vala`](../../OLLMchat/libocrpc/Client/Session.vala) hello requires the server version to equal this controller. Both company connects succeeded, so both servers reported `0.1.168`.
- [`OLLMchat/libocrpc/Transport/Connection.vala`](../../OLLMchat/libocrpc/Transport/Connection.vala) replies method not found when dispatch finds no handler. [`OLLMchat/libocrpc/RpcErrorCode.vala`](../../OLLMchat/libocrpc/RpcErrorCode.vala) builds that reply with an empty message.
- [`docs/rpc-upgrades.md`](../rpc-upgrades.md) says controllers can move with the server. A new call is fine when older controllers never send it.
- [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala) was added on 2027-01-01 17:48. The Media Outreach server binary is from 2027-01-01 12:52.

### Debugging

#### Current debug output

- Desktop controller log, 2027-01-02 08:38 to 08:44

```
08:38:45.557212: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=6 method=Company.load
08:38:45.766875: G_LOG_LEVEL_DEBUG : Session.vala:448: replied id=6 error=
08:38:45.766921: G_LOG_LEVEL_WARNING : Session.vala:519: Company.load id=6:
08:39:29.597080: G_LOG_LEVEL_DEBUG : TlsSession.vala:203: disconnect socket_path=tcp://10.9.188.56:817 pending=0
08:39:30.265642: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=6 method=Company.load
08:39:30.387690: G_LOG_LEVEL_DEBUG : Session.vala:448: replied id=6 error=
08:39:30.387732: G_LOG_LEVEL_WARNING : Session.vala:519: Company.load id=6:
08:39:41.217991: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=10 method=MonitorCheck.issues
08:39:43.730609: G_LOG_LEVEL_DEBUG : Session.vala:451: replied id=10
```

- The empty `Company.load` error is the first-fill failure. `MonitorCheck.issues` on Media Outreach returned.

- Media Outreach `sgdb1`, 2027-01-02

```
ii  argusrm-server 0.1.168-1    amd64        Argus Remote Manager server
-rwxr-xr-x 1 root root 1571440 Jan  1 12:52 /usr/bin/argusrm-server
3152774 Sat Jan  2 06:26:24 2027 /usr/bin/argusrm-server
```

- `nm` and `strings` on that binary printed no `company_load` symbol and no `Company.load` string.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ Phase 1 — Toast when `Company.load` is missing

- Why
  - The dashboard first fill is `Company.load`.
  - Media Outreach still runs the 12:52 **0.1.168** server from before that call existed.
  - The current toast uses the empty method-not-found message.
  - For now, toast that this server does not have the company dashboard.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala)

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.dirty_assets = true;
					this.dirty_updates = true;
					this.dirty_issues = true;
					if (this.window.app.rpc.connected) {
						if (e.code == (int) OLLMrpc.RpcErrorCode.METHOD_NOT_FOUND) {
							this.failed("This server does not have the company dashboard");
							return;
						}
						this.failed(e.message);
					}
					return;
				}
```

### LLM

- ℹ️ Controller log: `/home/alan/.cache/argusrm/controller.log`.
- ℹ️ Saved companies still active: Texon `10.9.188.56`, Media Outreach `sgdb1.media-outreach.com` `139.162.44.215`, local `fastboy`.
- ℹ️ After the Texon disconnect, the controller is on `139.162.44.215:817`.
- ℹ️ Local `/usr/bin/argusrm-server` from 08:38 exports `argus_shared_sqv_company_load`.
- ℹ️ Media Outreach SSH is `alan@139.162.44.215` port 8022. Package **0.1.168-1**. Binary mtime 2027-01-01 12:52. Process start 2027-01-02 06:26.
- ℹ️ Texon SSH to `10.9.188.56` failed host-key check on port 22 and connection refused on port 8022. Texon `Company.load` failed with the same empty error.
- ✔️ Media Outreach `Company.load` is missing on that server. That is the empty dashboard.
- 🚫 Do not start the desktop controller UI.
- 🚫 Do not treat a hello version compare as enough. Both sides already report **0.1.168**.
- 🚫 Do not fill the dashboard from `Agent.list`, `SystemInfo.list`, or `MonitorCheck.issues` for this interim toast.
- 🚫 Do not start the desktop controller UI.
- ✔️ 2027-01-02 09:16: toast if the server does not have `Company.load`. No fallback for now.
- ✔️ Phase 1 is applied. `Company.load` method-not-found toasts `This server does not have the company dashboard`.
- ✔️ Desktop `ninja -C build` succeeded. Existing Vala/C warnings only.
- ⏳ The live toast needs a controller restart on a company whose server lacks `Company.load`. Demo Mode answers that call. Do not start the desktop controller UI from here.
