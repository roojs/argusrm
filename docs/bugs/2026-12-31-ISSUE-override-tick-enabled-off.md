# Saving a machine disable leaves Assets on Use default and the issue on Active Issues

**Status:** ⏳

### User decisions required

- 💩 `sgdb1` is still running `/usr/bin/argusrm-server` from 2026-12-30 10:52 (0.1.166). That binary inserts machine `enabled` `0` and does not fill `issues` `view_enabled`. The tree is now **0.1.167**. Please install the 0.1.167 server on `sgdb1` next time, restart it, then edit `check_proc_rsync`, tick Override global settings, untick Enabled, Save.

### User reported

- 🔷 Edit a check, tick Override global settings. Before this, Enabled was on when that tick was used. Now Enabled is off.
- 🔷 After Override is ticked, Save. Opening the same check again always shows Override global settings unticked.
- 🔷 Saving now keeps the override and the disable on the dialog.
- 🔷 The Assets tab of that Edit Monitor still shows Use default ticked.
- 🔷 The failed check is still an Active Issue even though the check has been disabled for that host.
- 🔷 Select a monitor, disable the override settings, and Enabled defaults to off.

### Success scenario

- Save with Override ticked and Enabled unticked writes a machine disable.
- The machine page reopens with Override ticked and Enabled off.
- The Assets tab for that machine shows Use default unticked.
- Active Issues reloads and that row leaves the list.
- Opening a running issue keeps Enabled on until that machine already has the check disabled.

### Current behavior

- What you said
  - Saving now keeps the override and the disable on the dialog.
  - Assets still shows Use default ticked.
  - The failed check is still an Active Issue after that disable.
  - Select a monitor, disable the override settings, and Enabled defaults to off.
  - Check `40` is `check_proc_rsync` on agent 9. After the 15:22 save that row is `31|0|300|0`.
  - `sgdb1` `/usr/bin/argusrm-server` is 2026-12-30 10:52. `strings` found `AS view_enabled` and did not find `` `-1` disables the check ``.
- Tool calls
  - Read `~/.cache/argusrm/controller.log` from the controller started at 15:21.
  - Read Edit Monitor `open` and `save`, and `MonitorService.machine`.
  - Compared this tree with `HEAD` for `MonitorService.machine` and `MonitorCheck.issues`.
- Observable outcome
  - At 15:22:25 the Issues editor opened check `40` with `view_enabled` `0` and `view_override_interval` `0`.
  - At 15:22:31 Save logged Override on, collected Enabled `0`, and `MonitorService.machine` `enabled` `-1`.
  - Sqlite then stored machine row `31` with `enabled` `0` and interval `300`.
  - Active Issues kept polling after that save.

### Codebase observed behavior

- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) sets `machine_on` from `view_enabled` when an issue is opened.
```770:774:controller/dialog/EditMonitor.vala
				this.machine.fill(this.row.settings);
				this.machine.machine_on = check.view_enabled;
				GLib.debug("check_id=%s view_enabled=%d view_override_interval=%s",
					check.check_id.to_string(), check.view_enabled ? 1 : 0,
					check.view_override_interval.to_string());
```
- [`controller/tab/Monitoring/EditMachine.vala`](../../controller/tab/Monitoring/EditMachine.vala) turns Enabled off when Override is ticked and `machine_on` is false.
```68:73:controller/tab/Monitoring/EditMachine.vala
				if (this.machine_on) {
					return;
				}
				this.fields.fill(new Argus.Shared.SQT.MonitorService() {
					service_description = this.saved.service_description,
					enabled = 0,
```
- The same dialog sends `enabled` `-1` when Override is ticked and collected Enabled is not `1`.
```935:937:controller/dialog/EditMonitor.vala
			if (this.check_id > 0 && this.machine.override_settings.active &&
				machine_written.enabled != 1) {
				machine_rpc.enabled = -1;
```
- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) defaults `view_enabled` to false.
- `HEAD` `MonitorCheck.issues` does not select `view_enabled`. This tree adds that column. `MonitorCheck.list` already selected it, which is the one `AS view_enabled` string in the 2026-12-30 binary.
- `HEAD` `MonitorService.machine` inserts `enabled` `0` and keeps the current value on an existing row. This tree writes `-1` when the request `enabled` is `-1`.
```278:287:server/SQT/MonitorService.vala
			} else if (rows.size == 0) {
				query.insert(new Argus.Shared.SQT.MonitorService() {
					check_id = settings.check_id,
					service_description = settings.service_description,
					check_interval_sec = settings.check_interval_sec,
					timeout_sec = settings.timeout_sec,
					retry_interval_sec = settings.retry_interval_sec,
					max_check_attempts = settings.max_check_attempts,
					enabled = settings.enabled == -1 ? -1 : 0,
```
- [`controller/store/Monitoring/EditAssets.vala`](../../controller/store/Monitoring/EditAssets.vala) sets Use default from `enabled == 0`.
- `MonitorCheck.issues` leaves a check off Active Issues only when a machine row has `enabled = -1`.
- Assets and `MonitorCheck.enable` already stored `-1`. Check `113` `check_apache` has that stored disable.

### Debugging

#### Current debug output

- `~/.cache/argusrm/controller.log`, controller started 2026-12-31 15:21
```
15:22:25.872329: G_LOG_LEVEL_DEBUG : EditMonitor.vala:772: check_id=40 view_enabled=0 view_override_interval=0
15:22:31.296541: G_LOG_LEVEL_DEBUG : EditMonitor.vala:939: check_id=40 override=1 collected=0 rpc=-1
15:22:31.299105: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=24 method=MonitorService.save
15:22:31.693434: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=25 method=MonitorService.machine
15:22:31.952907: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=26 method=MonitorCheck.issues
15:22:33.237473: G_LOG_LEVEL_DEBUG : Session.vala:449: replied id=26
```
  - The issue opened with `view_enabled` false. Save sent `enabled` `-1`. The machine write replied.
- sqlite for check `40`, as you ran it
```
40|check_proc_rsync|9|31|0|300|0
```
  - The override interval was stored. The disable was not.
- `sgdb1` server binary, as you ran it
```
-rwxr-xr-x 1 root root 1571440 2026-12-30 10:52 /usr/bin/argusrm-server
					END AS view_enabled,
```
  - That binary is the 2026-12-30 10:52 install. The `machine` disable docblock is absent.

#### Debug code added (remove when complete)

- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) `open` logs `check_id`, `view_enabled`, and `view_override_interval` for a machine open.
- The same file `save` logs `check_id`, Override active, collected Enabled, and the `enabled` value sent to `MonitorService.machine`.

### Proposed fix

- Why
  - The controller sent `-1`. The 2026-12-30 server stored `0`. Assets and Active Issues follow that stored `0`.
  - That server's `issues` reply leaves `view_enabled` at the client default false. Ticking Override then turns Enabled off.
  - This tree already writes the disable and fills `view_enabled`. `sgdb1` has to run that server.
- Investigate
  - After that server is installed, the same Save should store `enabled` `-1` for the machine row.

### LLM

- ℹ️ `/usr/bin/argusrm-controller` is the 15:11 debug binary. The controller talks to `10.9.188.77:817`.
- ℹ️ `90b4f39` `prep release` is 2026-12-30 10:51. The `sgdb1` binary mtime is 10:52 the same day.
- ℹ️ `HEAD` `machine` insert is still `enabled = 0`. The write of `-1` is uncommitted in this tree.
- ℹ️ `check_apache` `enabled` `-1` can come from Assets or `MonitorCheck.enable`, which already wrote `-1`.
- 🚫 Do not change the controller save path. It sent `-1`.
- 🚫 Do not change `note_override` to untick Use default. The stored value is `0`.
- 🚫 Do not add a client fallback for missing `view_enabled`. The issues reply has to fill it.
- ℹ️ Tree version is **0.1.167**. Tagged **0.1.166** is the 2026-12-30 server still on `sgdb1`.
- ⏳ `sgdb1` has to run the 0.1.167 server before the disable save can be verified.
- 🚫 Do not start the controller to collect logs.
