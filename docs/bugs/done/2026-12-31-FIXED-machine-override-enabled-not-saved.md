# Saving a machine override with Enabled unticked does not disable the check

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 SG3 has a B monitor active issue. It is read as a failure because there are no B processes. That check is not actually supposed to run there.
- 🔷 From the UI, edit that issue, tick Override global settings, untick Enabled, and save.
- 🔷 That save should disable the check on that server.
- 🔷 Save should reload Active Issues. That reload should be a progressive load, not a clear and then load. The SG3 row should disappear.
- 🔷 The save does not seem to keep the change. The same edit can be repeated and nothing happens.

### Success scenario

- Override global settings, untick Enabled, and Save writes a machine disable for that check.
- Active Issues reloads in place. The disabled SG3 row leaves the list. Other rows stay.
- Opening that machine check again shows Enabled off while the disable is stored.
- Ticking Enabled on a stored override and saving lets that machine follow the global setting again.

### Current behavior

- What you said
  - SG3 B monitor is an active issue because no B processes were found.
  - Edit, Override global settings, untick Enabled, Save.
  - That should disable the check on that server and progressively reload Active Issues so the row disappears.
  - The change does not stick. The same loop can be repeated.
- Tool calls
  - Read `~/.cache/argusrm/controller.log` from the running controller.
  - Read Edit Monitor save, `MonitorService.machine`, and `MonitorCheck.issues`.
- Observable outcome
  - At 13:25:16 the controller sent `MonitorService.save`, then `MonitorService.machine`, then `MonitorCheck.issues`. Both saves replied.
  - At 13:25:35 the same three calls ran again.
  - After each save, Active Issues kept polling. The disable did not take the row off the list.
  - `/var/lib/argusrm/argus.sqlite` is not readable from this session.

### Codebase observed behavior

- [`controller/dialog/EditMonitor.vala`](../../../controller/dialog/EditMonitor.vala) collects the machine form when Override global settings is ticked. `EditSettings.collect` writes `enabled` as `1` or `0`.
```888:893:controller/dialog/EditMonitor.vala
			if (this.check_id > 0 && this.machine.override_settings.active &&
				!this.machine.fields.collect(this.pending_machine, out message)) {
				this.error.label = message;
				this.error.visible = true;
				return;
			}
```
- The same save then calls `MonitorService.machine` with that row. It does not map an unticked Enabled to a machine disable of `-1`.
- [`server/SQT/MonitorService.vala`](../../../server/SQT/MonitorService.vala) stores description and timing. A new row gets `enabled` `0`. An existing row keeps its current `enabled`. The request `enabled` is ignored.
```271:286:server/SQT/MonitorService.vala
			} else if (rows.size == 0) {
				query.insert(new Argus.Shared.SQT.MonitorService() {
					check_id = settings.check_id,
					service_description = settings.service_description,
					check_interval_sec = settings.check_interval_sec,
					timeout_sec = settings.timeout_sec,
					retry_interval_sec = settings.retry_interval_sec,
					max_check_attempts = settings.max_check_attempts,
					enabled = 0,
					added_dt = now
				});
			} else {
				var row = rows.get(0);
				row.copy_from(settings, {
					"id", "enabled", "agent-group-id", "anchor-dow", "anchor-min",
					"added-dt", "updated-dt", "deleted-dt"
				});
```
- [`docs/rpc-commands.md`](../../../docs/rpc-commands.md) records that contract: any interval stores description and timing and keeps the current `enabled` value. A new row uses `enabled` `0`.
- [`server/SQT/MonitorCheck.vala`](../../../server/SQT/MonitorCheck.vala) `issues` lists a check only while the global row is enabled and the machine has no `enabled = -1` row. A timing override with `enabled` `0` stays on the list.
- [`controller/tab/Monitoring/Issues.vala`](../../../controller/tab/Monitoring/Issues.vala) reloads on `saved`. [`controller/store/Monitoring/Issues.vala`](../../../controller/store/Monitoring/Issues.vala) `load` already merges into the current rows. The first fill is the only replace.
- Opening an override from Active Issues or machine Monitors copies description and timing. It does not copy `enabled`. [`controller/tab/Monitoring/EditSettings.vala`](../../../controller/tab/Monitoring/EditSettings.vala) `fill` ticks Enabled only when `enabled == 1`, so a stored override reopens with Enabled off even when the check is still running.
- `MonitorCheck.issues` does not select `view_enabled` or `view_forced_off`. Those properties already exist on [`shared/SQT/MonitorState.vala`](../../../shared/SQT/MonitorState.vala). `MonitorCheck.list` does fill them.

### Debugging

#### Current debug output

- `~/.cache/argusrm/controller.log`, controller already running, 2026-12-31 13:25
```
13:25:16.240477: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=64 method=MonitorService.save
13:25:16.656363: G_LOG_LEVEL_DEBUG : Session.vala:449: replied id=64
13:25:16.656553: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=65 method=MonitorService.machine
13:25:16.900294: G_LOG_LEVEL_DEBUG : Session.vala:449: replied id=65
13:25:16.900505: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=66 method=MonitorCheck.issues
13:25:17.812142: G_LOG_LEVEL_DEBUG : Session.vala:449: replied id=66
…
13:25:35.455807: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=80 method=MonitorService.save
13:25:35.695108: G_LOG_LEVEL_DEBUG : Session.vala:449: replied id=80
13:25:35.695302: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=81 method=MonitorService.machine
13:25:35.933485: G_LOG_LEVEL_DEBUG : Session.vala:449: replied id=81
13:25:35.933694: G_LOG_LEVEL_DEBUG : TlsSession.vala:260: id=82 method=MonitorCheck.issues
13:25:37.106097: G_LOG_LEVEL_DEBUG : Session.vala:449: replied id=82
```
  - Save and the issues reload both completed. The row stayed because the machine row was not stored as a disable.

#### Debug code added (remove when complete)

None.

### ✅ Proposed fix

- Why
  - The machine page already has Enabled. Unticking it has to store the same `-1` disable that Assets and `MonitorCheck.enable` already use.
  - `MonitorService.machine` has to write that value. Keeping the old `enabled` is why Save looks like it did nothing.
  - Reopen has to show the stored disable, otherwise a later Save of the override would send Enabled on and clear it.
  - Active Issues `load` is already progressive. After the disable is stored, the next `issues` reply drops that row in place.
- Investigate
  - Live sqlite was not readable here. The controller log and the save path are enough to identify the dropped Enabled write.

#### [`server/SQT/MonitorService.vala`](../../../server/SQT/MonitorService.vala)

##### Where

- `machine` docblock and the write after timing is accepted.

#### Remove

```
		 * Save one machine's description and timing.
		 *
		 * An interval below 1 clears that override. A disable row
		 * stays, with the column defaults. Any other call stores the
		 * description and timing and keeps the current enabled value.
		 * A new row is not a disable.
```

#### Replace with

```
		 * Save one machine's description, timing, and enablement.
		 *
		 * An interval below 1 clears that override. A disable row
		 * stays, with the column defaults. Any other call stores the
		 * description and timing. ''enabled'' `-1` disables the check
		 * on that machine. Any other value lets it follow the global
		 * setting.
```

#### Remove

```
			var clearing = settings.check_interval_sec < 1;
			if (!clearing && (settings.timeout_sec < 1 || settings.timeout_sec > uint.MAX ||
					settings.retry_interval_sec < 1 || settings.max_check_attempts < 1)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Use positive timing values and a timeout of at most 4294967295 seconds.")
				});
				return;
			}
```

#### Replace with

```
			var clearing = settings.check_interval_sec < 1;
			if (settings.enabled < -1 || settings.enabled > 1) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Invalid monitor enabled settings.")
				});
				return;
			}
			if (!clearing && (settings.timeout_sec < 1 || settings.timeout_sec > uint.MAX ||
					settings.retry_interval_sec < 1 || settings.max_check_attempts < 1)) {
				request.reply(new OLLMrpc.Response() {
					error = new OLLMrpc.Error.INVALID_PARAMS("Use positive timing values and a timeout of at most 4294967295 seconds.")
				});
				return;
			}
```

#### Remove

```
			} else if (rows.size == 0) {
				query.insert(new Argus.Shared.SQT.MonitorService() {
					check_id = settings.check_id,
					service_description = settings.service_description,
					check_interval_sec = settings.check_interval_sec,
					timeout_sec = settings.timeout_sec,
					retry_interval_sec = settings.retry_interval_sec,
					max_check_attempts = settings.max_check_attempts,
					enabled = 0,
					added_dt = now
				});
			} else {
				var row = rows.get(0);
				row.copy_from(settings, {
					"id", "enabled", "agent-group-id", "anchor-dow", "anchor-min",
					"added-dt", "updated-dt", "deleted-dt"
				});
				row.deleted_dt = 0;
				row.updated_dt = now;
				query.updateById(row);
			}
```

#### Replace with

```
			} else if (rows.size == 0) {
				query.insert(new Argus.Shared.SQT.MonitorService() {
					check_id = settings.check_id,
					service_description = settings.service_description,
					check_interval_sec = settings.check_interval_sec,
					timeout_sec = settings.timeout_sec,
					retry_interval_sec = settings.retry_interval_sec,
					max_check_attempts = settings.max_check_attempts,
					enabled = settings.enabled == -1 ? -1 : 0,
					added_dt = now
				});
			} else {
				var row = rows.get(0);
				row.copy_from(settings, {
					"id", "enabled", "agent-group-id", "anchor-dow", "anchor-min",
					"added-dt", "updated-dt", "deleted-dt"
				});
				row.enabled = settings.enabled == -1 ? -1 : 0;
				row.deleted_dt = 0;
				row.updated_dt = now;
				query.updateById(row);
			}
```

#### [`controller/dialog/EditMonitor.vala`](../../../controller/dialog/EditMonitor.vala)

##### Where

- `open` signature and the machine fill.
- `save`, after the machine form is collected.
- `pick_machine`, after the machine fill.

#### Remove

```
		 * @param machine_settings stored override, or null to follow the global values
		 */
		public void open(
			Gtk.Widget parent,
			Argus.Shared.SQV.MonitorSummary row,
			string machine_name = "",
			int64 check_id = 0,
			Argus.Shared.SQT.MonitorService? machine_settings = null
		) {
```

#### Replace with

```
		 * @param machine_settings stored override, or null to follow the global values
		 * @param machine_enabled false when this machine currently has the check disabled
		 */
		public void open(
			Gtk.Widget parent,
			Argus.Shared.SQV.MonitorSummary row,
			string machine_name = "",
			int64 check_id = 0,
			Argus.Shared.SQT.MonitorService? machine_settings = null,
			bool machine_enabled = true
		) {
```

#### Remove

```
			this.settings.fill(row.settings);
			this.machine.fill(row.settings);
			if (machine_settings != null) {
				this.machine_saved = machine_settings;
				this.machine.show_override(row.settings, machine_settings);
			}
```

#### Replace with

```
			this.settings.fill(row.settings);
			this.machine.fill(row.settings);
			if (machine_settings != null) {
				this.machine_saved = machine_settings;
				this.machine.show_override(row.settings, machine_settings);
			}
			if (machine_settings == null && check_id > 0 && !machine_enabled) {
				this.machine.fields.fill(new Argus.Shared.SQT.MonitorService() {
					service_description = row.settings.service_description,
					enabled = 0,
					check_interval_sec = row.settings.check_interval_sec,
					timeout_sec = row.settings.timeout_sec,
					retry_interval_sec = row.settings.retry_interval_sec,
					max_check_attempts = row.settings.max_check_attempts
				});
			}
```

#### Remove

```
			if (this.check_id > 0 && this.machine.override_settings.active &&
				!this.machine.fields.collect(this.pending_machine, out message)) {
				this.error.label = message;
				this.error.visible = true;
				return;
			}
			var wrote_machine = this.pending_machine.check_id > 0;
			var machine_written = this.pending_machine;
```

#### Replace with

```
			if (this.check_id > 0 && this.machine.override_settings.active &&
				!this.machine.fields.collect(this.pending_machine, out message)) {
				this.error.label = message;
				this.error.visible = true;
				return;
			}
			var wrote_machine = this.pending_machine.check_id > 0;
			var machine_written = this.pending_machine;
			var machine_rpc = new Argus.Shared.SQT.MonitorService() {
				check_id = machine_written.check_id,
				service_description = machine_written.service_description,
				enabled = 0,
				check_interval_sec = machine_written.check_interval_sec,
				timeout_sec = machine_written.timeout_sec,
				retry_interval_sec = machine_written.retry_interval_sec,
				max_check_attempts = machine_written.max_check_attempts
			};
			if (this.check_id > 0 && this.machine.override_settings.active &&
				machine_written.enabled != 1) {
				machine_rpc.enabled = -1;
			}
```

#### Remove

```
				yield this.app.rpc.call(new OLLMrpc.Request() {
					method = "MonitorService.machine",
					args = OLLMrpc.args("o", machine_written)
				});
```

#### Replace with

```
				yield this.app.rpc.call(new OLLMrpc.Request() {
					method = "MonitorService.machine",
					args = OLLMrpc.args("o", machine_rpc)
				});
```

#### Remove

```
			this.machine.fill(this.row.settings);
			if (asset.overriding) {
				var saved = new Argus.Shared.SQT.MonitorService() {
					check_id = asset.check_id,
					service_description = asset.override_description,
					check_interval_sec = asset.override_interval,
					timeout_sec = asset.override_timeout,
					retry_interval_sec = asset.override_retry,
					max_check_attempts = asset.override_attempts
				};
				this.machine_saved = saved;
				this.machine_overridden = true;
				this.machine.show_override(this.row.settings, saved);
			}
```

#### Replace with

```
			this.machine.fill(this.row.settings);
			if (asset.enabled == -1) {
				this.machine.fields.fill(new Argus.Shared.SQT.MonitorService() {
					service_description = this.row.settings.service_description,
					enabled = 0,
					check_interval_sec = this.row.settings.check_interval_sec,
					timeout_sec = this.row.settings.timeout_sec,
					retry_interval_sec = this.row.settings.retry_interval_sec,
					max_check_attempts = this.row.settings.max_check_attempts
				});
			}
			if (asset.overriding) {
				var saved = new Argus.Shared.SQT.MonitorService() {
					check_id = asset.check_id,
					service_description = asset.override_description,
					enabled = asset.enabled == -1 ? 0 : 1,
					check_interval_sec = asset.override_interval,
					timeout_sec = asset.override_timeout,
					retry_interval_sec = asset.override_retry,
					max_check_attempts = asset.override_attempts
				};
				this.machine_saved = saved;
				this.machine_overridden = true;
				this.machine.show_override(this.row.settings, saved);
			}
```

#### [`controller/tab/Monitoring/Issues.vala`](../../../controller/tab/Monitoring/Issues.vala)

##### Where

- Edit click, both `dialog.open` calls.

#### Remove

```
				if (!check.view_overriding) {
					this.dialog.open(this, summary, check.view_machine, check.check_id);
					return;
				}
				this.dialog.open(this, summary, check.view_machine, check.check_id,
					new Argus.Shared.SQT.MonitorService() {
						check_id = check.check_id,
						service_description = check.view_override_description,
						check_interval_sec = check.view_override_interval,
						timeout_sec = check.view_override_timeout,
						retry_interval_sec = check.view_override_retry,
						max_check_attempts = check.view_override_attempts
					});
```

#### Replace with

```
				if (!check.view_overriding) {
					this.dialog.open(this, summary, check.view_machine, check.check_id, null, check.view_enabled);
					return;
				}
				this.dialog.open(this, summary, check.view_machine, check.check_id,
					new Argus.Shared.SQT.MonitorService() {
						check_id = check.check_id,
						service_description = check.view_override_description,
						enabled = check.view_enabled ? 1 : 0,
						check_interval_sec = check.view_override_interval,
						timeout_sec = check.view_override_timeout,
						retry_interval_sec = check.view_override_retry,
						max_check_attempts = check.view_override_attempts
					}, check.view_enabled);
```

#### [`controller/tab/Asset/Machine/Monitors.vala`](../../../controller/tab/Asset/Machine/Monitors.vala)

##### Where

- Edit action, the `machine_settings` object and `dialog.open`.

#### Remove

```
				Argus.Shared.SQT.MonitorService? machine_settings = null;
				if (check.view_overriding) {
					machine_settings = new Argus.Shared.SQT.MonitorService() {
						check_id = check.check_id,
						service_description = check.view_override_description,
						check_interval_sec = check.view_override_interval,
						timeout_sec = check.view_override_timeout,
						retry_interval_sec = check.view_override_retry,
						max_check_attempts = check.view_override_attempts
					};
				}
				this.dialog.open(this, summary, check.view_machine, check.check_id, machine_settings);
```

#### Replace with

```
				Argus.Shared.SQT.MonitorService? machine_settings = null;
				if (check.view_overriding) {
					machine_settings = new Argus.Shared.SQT.MonitorService() {
						check_id = check.check_id,
						service_description = check.view_override_description,
						enabled = check.view_enabled ? 1 : 0,
						check_interval_sec = check.view_override_interval,
						timeout_sec = check.view_override_timeout,
						retry_interval_sec = check.view_override_retry,
						max_check_attempts = check.view_override_attempts
					};
				}
				this.dialog.open(this, summary, check.view_machine, check.check_id, machine_settings, check.view_enabled);
```

#### [`server/SQT/MonitorCheck.vala`](../../../server/SQT/MonitorCheck.vala)

##### Where

- `issues` select list, after `view_global_enabled`.

#### Add

```
					CASE
						WHEN override.id IS NOT NULL AND override.enabled = -1 THEN 1
						ELSE 0
					END AS view_forced_off,
					CASE
						WHEN monitor_service.enabled = 1 AND
							(override.id IS NULL OR override.enabled != -1) THEN 1
						ELSE 0
					END AS view_enabled,
```

#### [`controller/Demo/Rows.vala`](../../../controller/Demo/Rows.vala)

##### Where

- `save_machine_service`, the stored timing branch.

#### Remove

```
			} else {
				row.service_description = settings.service_description;
				row.check_interval_sec = settings.check_interval_sec;
				row.timeout_sec = settings.timeout_sec;
				row.retry_interval_sec = settings.retry_interval_sec;
				row.max_check_attempts = settings.max_check_attempts;
				row.anchor_dow = settings.anchor_dow;
				row.anchor_min = settings.anchor_min;
			}
```

#### Replace with

```
			} else {
				row.service_description = settings.service_description;
				row.check_interval_sec = settings.check_interval_sec;
				row.timeout_sec = settings.timeout_sec;
				row.retry_interval_sec = settings.retry_interval_sec;
				row.max_check_attempts = settings.max_check_attempts;
				row.anchor_dow = settings.anchor_dow;
				row.anchor_min = settings.anchor_min;
				row.enabled = settings.enabled == -1 ? -1 : 0;
			}
```

#### [`docs/rpc-commands.md`](../../../docs/rpc-commands.md)

##### Where

- `MonitorService.machine` bullets.
- `MonitorCheck.issues` row fields.

#### Remove

```
- A `check_interval_sec` below 1 clears the description and timing override. A disable row stays, with the column defaults. No row replies `ok` and writes nothing.
- Any other interval stores the description and timing and keeps the current `enabled` value. A new row uses `enabled` 0, so it is not a disable.
- A missing check is `The machine check list has changed or contains invalid choices.` Invalid timing is `Use positive timing values and a timeout of at most 4294967295 seconds.`
```

#### Replace with

```
- A `check_interval_sec` below 1 clears the description and timing override. A disable row stays, with the column defaults. No row replies `ok` and writes nothing.
- Any other interval stores the description and timing. `enabled` `-1` disables the check on that machine. `0` or `1` lets it follow the global setting.
- A missing check is `The machine check list has changed or contains invalid choices.` Invalid timing is `Use positive timing values and a timeout of at most 4294967295 seconds.` An `enabled` outside `-1` to `1` is `Invalid monitor enabled settings.`
```

#### Add

```
  - `view_enabled` is true when the global default is on and this machine has no disable. `view_forced_off` is true when this machine has a saved disable.
```

#### [`docs/rpc-upgrades.md`](../../../docs/rpc-upgrades.md)

##### Where

- `### Changes`, newest entry first.

#### Add

```
#### `MonitorService.machine` stores `enabled` — 0.1.166

The call still takes one `Argus.MonitorService`. A controller at **0.1.166** sends `enabled` `-1` to disable that machine's check, or `0` to follow the global setting. A server at **0.1.166** writes that value. A controller older than **0.1.166** sends `0` or `1` from the Enabled tick and never sends `-1`. That older save still stores description and timing. `1` is stored as follow. `0` from that older controller is also stored as follow, so it still cannot disable from this dialog. `MonitorCheck.issues` now fills `view_enabled` and `view_forced_off`. Those properties were already on `Argus.MonitorState`.
```

#### [`server/tests/monitoring-defaults.vala`](../../../server/tests/monitoring-defaults.vala)

##### Where

- After the existing save loop, before the final global-row asserts.

#### Add

```
			var machine_disable = new OLLMrpc.Request() {
				method = "MonitorService.machine",
				args = OLLMrpc.args("o", new Argus.Shared.SQT.MonitorService() {
					check_id = disk.id, service_description = "Disk space", enabled = -1,
					check_interval_sec = 120, timeout_sec = 10, retry_interval_sec = 30,
					max_check_attempts = 3
				})
			};
			machine_disable.id = 100;
			memory = new GLib.MemoryOutputStream.resizable();
			new OLLMrpc.Bin.Stream(null, new GLib.DataOutputStream(memory)).write(machine_disable);
			memory.close();
			reader = new OLLMrpc.Bin.Stream(new GLib.DataInputStream(
				new GLib.MemoryInputStream.from_bytes(memory.steal_as_bytes())), null, true);
			rpc = (OLLMrpc.Request) reader.parse();
			rpc.connection = connection;
			assert(rpc.dispatch());
			assert(connection.response.error == null && connection.response.msg == "ok");
			saved.clear();
			services.select("WHERE check_id = " + disk.id.to_string(), saved);
			assert(saved.size == 1 && saved.get(0).enabled == -1);
			var machine_follow = new OLLMrpc.Request() {
				method = "MonitorService.machine",
				args = OLLMrpc.args("o", new Argus.Shared.SQT.MonitorService() {
					check_id = disk.id, service_description = "Disk space", enabled = 0,
					check_interval_sec = 120, timeout_sec = 10, retry_interval_sec = 30,
					max_check_attempts = 3
				})
			};
			machine_follow.id = 101;
			memory = new GLib.MemoryOutputStream.resizable();
			new OLLMrpc.Bin.Stream(null, new GLib.DataOutputStream(memory)).write(machine_follow);
			memory.close();
			reader = new OLLMrpc.Bin.Stream(new GLib.DataInputStream(
				new GLib.MemoryInputStream.from_bytes(memory.steal_as_bytes())), null, true);
			rpc = (OLLMrpc.Request) reader.parse();
			rpc.connection = connection;
			assert(rpc.dispatch());
			assert(connection.response.error == null && connection.response.msg == "ok");
			saved.clear();
			services.select("WHERE check_id = " + disk.id.to_string(), saved);
			assert(saved.size == 1 && saved.get(0).enabled == 0);
```

#### [`server/tests/monitoring-issues.vala`](../../../server/tests/monitoring-issues.vala)

##### Where

- After the existing row asserts for a listed issue.

#### Add

```
				assert(row.view_enabled && row.view_global_enabled && !row.view_forced_off);
```

#### [`CHANGELOG.md`](../../../CHANGELOG.md)

##### Where

- `## [0.1.166]` **Fixed**.

#### Add

```
- Saving a machine override with Enabled unticked disables that check on that machine. Active Issues then reloads in place, and the row leaves the list.
```

### LLM

- ℹ️ Root cause: machine Enabled is collected as `0`/`1` and `MonitorService.machine` ignores it. Disable is `enabled = -1`.
- ℹ️ Controller log shows two successful save loops at 13:25:16 and 13:25:35, each followed by `MonitorCheck.issues`.
- ℹ️ Issues `load` already merges. The row stayed because the server still listed the check.
- ℹ️ Live database was not readable. No UI start.
- ℹ️ Continue: existing `-1` disable pattern, no material product choice.
- ✔️ Proposal applied in the tree.
- Build: `ninja -C build controller/argusrm-controller server/argusrm-server server/argus-monitoring-defaults-rpc server/argus-monitoring-issues-rpc`
  - Vala compile of the server and both monitoring tests succeeded.
  - Ninja then stopped: `Error writing to deps log: Permission denied.`
  - Controller compile, link, and the two RPC tests did not run.
- ✅ User confirmed the fix is good to go.
- Pointers: `controller/dialog/EditMonitor.vala`, `server/SQT/MonitorService.vala`, `server/SQT/MonitorCheck.vala`, `controller/store/Monitoring/Issues.vala`, `docs/rpc-commands.md`
