# Software package open, Machines list, and Debian remove still fail on a narrow window

**Status:** ✅

Split from Phase 10.1 of [`2026-12-20-ISSUE-android-review-easy-wins.md`](../2026-12-20-ISSUE-android-review-easy-wins.md). Layout below maps to **`is_narrow`**. Phone is not a test target.

### User decisions required

None.

### User reported

- 🔷 Debian per-machine packages, expanding a machine, and Debian Assets crashed the controller.
- 🔷 After selecting a machine and opening the Debian tab, a long press on a package waits a long time before the popup appears.
- 🔷 The Machines tab of that popup lists no machines. This may be an old server.
- 🔷 The bar that holds search and Remove under Details and Machines has a large white gap above the machine list, and borders on the left and right.
- 🔷 On the demo company, select a machine, open Windows, long-press a Windows program: nothing happens.
- 🔷 On the test machine, Upgrade says the server is not new enough.
- 🔷 Holding trash on an apt package opens a popup titled with Search packages, No packages, and Start the task now. A machine and a package are already chosen, so that should go straight to the task.
- 🔷 Long press on a machine’s Debian packages may be eaten because the row is selectable.

**Desired**

- 🔷 Debian fleet and per-machine software stay open. Expanding a machine does not kill the controller.
- 🔷 A long press on a Debian package opens the popup without that long wait.
- 🔷 The Machines tab lists the machines that have the package, including against the server this phone is using when that call can still be answered.
- 🔷 The Machines bar sits against the list, with no white gap and no side borders.
- 🔷 On a machine’s Windows list, a long press opens the same package popup.
- 🔷 Holding trash on an apt package that already has a machine and a package starts the remove task. The empty Search packages sheet does not appear.
- 🔷 A long press on machine Debian packages still opens that popup when the row is selected.

### Success scenario

- Debian fleet and per-machine software stay open. Expanding a machine does not kill the controller.
- A long press on a Debian package, fleet or per-machine, opens Details then Machines.
- The Machines tab lists the machines that have the package.
- The Machines search and Remove bar sits on the list, with no white gap and no side borders.
- A long press on a machine’s Windows program opens Details then Machines.
- Holding trash on an apt package that already has a machine and a package starts the remove task. The empty Search packages sheet does not appear.
- Upgrade on a server older than `0.1.154` still shows that toast.

### Current behavior

- What you said
  - Debian fleet, expanding a machine, and a machine’s Debian list crashed the controller.
  - After selecting a machine and opening Debian, a long press on a package waits a long time.
  - The Machines tab lists no machines. This may be an old server.
  - The Machines search and Remove bar has a white gap and side borders.
  - Demo company, machine Windows list, long press on a program: nothing happens.
  - Test machine Upgrade: the server is not new enough.
  - Hold trash on an apt package: Search packages, No packages, Start the task now.
  - Machine Debian long press may be eaten because the row is selectable.
- Tool calls
  - `adb -s emulator-5554` screenshot, tap, and `input motionevent` hold
  - `adb logcat` on `emulator-5554`
- Observable outcome
  - Fleet Debian long press on nginx opens Details.
  - Machines lists `npb-stock` for nginx on Demo Mode.
  - The Machines bar is inset, with white on the left, right, and below it.
  - Holding trash on `npb-stock` opens Search packages, No packages, and Start the task now.
  - Expanding `npb-office` and opening Debian Assets did not kill the emulator controller.
  - A 3 second hold on machine Debian nginx does not open the popup.
  - A hold on machine Windows LibreOffice does not open the popup.

### Codebase observed behavior

- [`controller/tab/Asset/DebPackages.vala`](../../../controller/tab/Asset/DebPackages.vala) opens [`controller/dialog/PackageMachines.vala`](../../../controller/dialog/PackageMachines.vala) on double-click and long press. [`controller/resources/columns/deb_packages.csv`](../../../controller/resources/columns/deb_packages.csv) has an `edit` column, so [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) also installs a capture long press that activates the row.
- [`controller/tab/Asset/Machine/DebPackages.vala`](../../../controller/tab/Asset/Machine/DebPackages.vala) adds a bubble-phase `Gtk.GestureLongPress`. [`controller/resources/columns/deb_packages_machine.csv`](../../../controller/resources/columns/deb_packages_machine.csv) has no `edit` column, so Base does not install its capture hold. The grid uses `Gtk.SingleSelection`.
- [`controller/tab/Asset/Machine/Programs.vala`](../../../controller/tab/Asset/Machine/Programs.vala) builds a `Gtk.MultiSelection` grid and has no double-click or long-press open.
- [`controller/dialog/PackageMachines.vala`](../../../controller/dialog/PackageMachines.vala) `machines_filter_bar` uses CSS class `machines-filter` plus start, end, top, and bottom margins of 16, 16, 8, and 8. [`controller/resources/style.css`](../../../controller/resources/style.css) `.machines-filter` paints a filled bar with padding.
- Debian Remove in that dialog calls `this.depends.open(this, this.package_name)`. Remove all calls `this.depends.open(this.parent_window, this.package_name)`.
- [`controller/dialog/AptDepends.vala`](../../../controller/dialog/AptDepends.vala) placeholder is **Search packages**. Empty body is **No packages**. **Start the task now** is created `sensitive = false` and is never enabled.
- [`server/resources/scripts/linux.json`](../../../server/resources/scripts/linux.json) has apt and dnf `update` and `upgrade`. It has no `remove`.
- Upgrade in PackageMachines toasts when the server hello is older than `0.1.154`.
- [`controller/store/PackageMachines.vala`](../../../controller/store/PackageMachines.vala) calls `PackageMachine.machines` with `sss`. Demo Mode answers that call.

### Debugging

#### Current debug output

- `adb logcat`, SM-S9380, 2026-12-24 08:23:37, pid `20858`
  ```
  Adwaita:ERROR:../subprojects/libadwaita/src/adw-dialog-host.c:221:dialog_closing_cb: assertion failed: (g_ptr_array_find (self->dialogs, dialog, &index))
  Bail out! Adwaita:ERROR:../subprojects/libadwaita/src/adw-dialog-host.c:221:dialog_closing_cb: assertion failed: (g_ptr_array_find (self->dialogs, dialog, &index))
  Fatal signal 6 (SIGABRT), code -1 (SI_QUEUE) in tid 20879 (GTK Thread), pid 20858 (usrm_controller)
  ```
  - Touch release is at 08:23:37.530. The assertion is 5 ms later.
  - Tombstone backtrace includes `adw_bottom_sheet_set_open`.
- Crash buffer, same pid
  ```
  Process org.roojs.argusrm_controller (pid 20858) has died: fg TOP
  ```
- `emulator-5554`, 2026-12-24, controller **0.1.159**
  - Expand `npb-office`, open Debian Assets, hold fleet nginx, hold Machines trash: process stayed pid `7648`. No `dialog_closing_cb` line.
  - Hold machine Debian nginx for 3 seconds: popup did not open.
  - Hold machine Windows LibreOffice: popup did not open.
  - [`/tmp/argus-review/emu-101-deb-machines.png`](/tmp/argus-review/emu-101-deb-machines.png): Machines bar inset; `npb-stock` listed.
  - [`/tmp/argus-review/emu-101-trash.png`](/tmp/argus-review/emu-101-trash.png): Search packages, No packages, Start the task now.

#### Debug code added (remove when complete)

None.

### Proposed fix

Edits are **Remove** / **Replace with** / **Add** from the tree.

### ✔️ Phase 1 — Machine software row open

**Why:** machine Debian long press is bubble-phase, so selection keeps the hold. Machine Windows has no open gesture.

**Where:** [`controller/tab/Asset/Machine/DebPackages.vala`](../../../controller/tab/Asset/Machine/DebPackages.vala) hold gesture; [`controller/tab/Asset/Machine/Programs.vala`](../../../controller/tab/Asset/Machine/Programs.vala) constructor, matching fleet [`controller/tab/Asset/Programs.vala`](../../../controller/tab/Asset/Programs.vala).

**Depends on:** none.

#### Remove

```vala
			var hold = new Gtk.GestureLongPress() {
				touch_only = true
			};
			hold.pressed.connect((x, y) => {
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					return;
				}
				machines.open(window, row_item.item);
			});
```

#### Replace with

```vala
			var hold = new Gtk.GestureLongPress() {
				touch_only = true,
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			hold.pressed.connect((x, y) => {
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					return;
				}
				hold.set_state(Gtk.EventSequenceState.CLAIMED);
				machines.open(window, row_item.item);
			});
```

#### Add — machine Windows open, after `this.content.append(this.overlay);` and before the category bar

```vala
			var machines = new Argus.Controller.Dialog.PackageMachines(window, "programs");
			var click = new Gtk.GestureClick() {
				button = Gdk.BUTTON_PRIMARY
			};
			click.pressed.connect((n_press, x, y) => {
				if (n_press < 2) {
					return;
				}
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					return;
				}
				machines.open(window, row_item.item);
			});
			var hold = new Gtk.GestureLongPress() {
				touch_only = true,
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			hold.pressed.connect((x, y) => {
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					return;
				}
				hold.set_state(Gtk.EventSequenceState.CLAIMED);
				machines.open(window, row_item.item);
			});
			this.grid.add_controller(click);
			this.grid.add_controller(hold);
```

### ✔️ Phase 2 — Machines bar sits on the list

**Why:** start, end, top, and bottom margins inset the filled bar and leave a white gap above the machine list.

**Where:** [`controller/dialog/PackageMachines.vala`](../../../controller/dialog/PackageMachines.vala) `machines_filter_bar` and `machines_search_row` constructors.

**Depends on:** none.

#### Remove

```vala
				margin_start = 16,
				margin_end = 16,
				margin_top = 8,
				margin_bottom = 8,
```

from `machines_filter_bar`.

#### Remove

```vala
					margin_start = 16,
					margin_end = 16,
					margin_bottom = 8
```

from `machines_search_row`.

### ✔️ Phase 3 — Debian trash starts the remove task

**Why:** the Machines row already has a machine and a package. Opening AptDepends presents a second sheet, lists dependents, and never starts a task. Nested bottom sheets match the phone `dialog_closing_cb` close.

**Where:** PackageMachines remove hold and `remove_all`; [`server/resources/scripts/linux.json`](../../../server/resources/scripts/linux.json); [`controller/resources/demo-company.sql`](../../../controller/resources/demo-company.sql) so Demo Mode can find `apt` `remove`.

**Depends on:** none.

#### Replace with — per-row Debian hold, after `var row = ...`

```vala
						if (this.kind == "deb") {
							var ids = new Gee.ArrayList<int>();
							ids.add((int) row.agent_id);
							var daemon = new OLLMrpc.Daemon();
							var live = this.app.rpc as Argus.Controller.Session;
							if (live != null) {
								daemon = live.hello;
							}
							if (daemon.compare("0.1.154", 3) < 0) {
								this.toasts.add_toast(new Adw.Toast(
									"The server is not new enough to remove one package"));
								return;
							}
							this.tasks.run_script(
								"linux", "apt", "remove", ids, { this.package_name });
							return;
						}
```

in place of `this.depends.open(this, this.package_name);`.

#### Replace with — `remove_all` Debian branch

```vala
			if (this.kind == "deb") {
				var ids = new Gee.ArrayList<int>();
				for (uint i = 0; i < this.store.get_n_items(); i++) {
					var row = (Argus.Shared.SQV.PackageMachine) this.store.get_item(i);
					if (row.agent_id < 1) {
						continue;
					}
					ids.add((int) row.agent_id);
				}
				if (ids.size < 1) {
					return;
				}
				var daemon = new OLLMrpc.Daemon();
				var live = this.app.rpc as Argus.Controller.Session;
				if (live != null) {
					daemon = live.hello;
				}
				if (daemon.compare("0.1.154", 3) < 0) {
					this.toasts.add_toast(new Adw.Toast(
						"The server is not new enough to remove one package"));
					return;
				}
				this.tasks.run_script("linux", "apt", "remove", ids, { this.package_name });
				return;
			}
```

#### Add — apt and dnf remove scripts in `linux.json`

```json
  {
    "platform": "linux",
    "app": "apt",
    "action": "remove",
    "description": "apt-get remove",
    "allow_all": true,
    "body": "#!/bin/sh\nset -e\nif [ \"$0\" != \"sh\" ]; then\n\tDEBIAN_FRONTEND=noninteractive apt-get -y remove \"$0\"\n\texit 0\nfi\necho package name required\nexit 1\n"
  },
  {
    "platform": "linux",
    "app": "dnf",
    "action": "remove",
    "description": "dnf remove",
    "allow_all": true,
    "body": "#!/bin/sh\nset -e\nif [ \"$0\" != \"sh\" ]; then\n\tdnf -y remove \"$0\"\n\texit 0\nfi\necho package name required\nexit 1\n"
  }
```

### ✔️ Phase 4 — Demo Mode hello is this controller version

**Why:** holding trash toasted **The server is not new enough to remove one package**. Demo `connect` leaves `hello` at `0.0.0`. PackageMachines also reads `hello` only when `app.rpc` is `Argus.Controller.Session`. Demo Mode uses `Argus.Controller.Demo.Session`, so the check sees an empty daemon.

**Where:** [`controller/Demo/Session.vala`](../../../controller/Demo/Session.vala) `connect`; [`controller/dialog/PackageMachines.vala`](../../../controller/dialog/PackageMachines.vala) upgrade and remove hello reads.

**Depends on:** Phase 3.

#### Replace with — Demo `connect`

```vala
		public override async bool connect(
			OLLMrpc.Request hello_request,
			OLLMrpc.ClientBoot? boot = null
		) {
			this.hello = new OLLMrpc.Daemon() {
				version = Argus.VERSION,
				ready = true
			};
			this.connected = true;
			return true;
		}
```

#### Replace with — each PackageMachines `0.1.154` hello read

```vala
					var daemon = this.app.rpc.hello;
```

in place of the empty daemon, the `Argus.Controller.Session` cast, and the `if (live != null)` assign. Keep the `compare("0.1.154", 3)` toast.

### ✔️ Phase 5 — Remove task keeps the package name

**Why:** after Phase 4, holding trash killed the controller. Tombstone: `SIGSEGV` in `g_variant_print_string`. `addr2line` is [`controller/store/TaskTarget.vala`](../../../controller/store/TaskTarget.vala) line 271, `new GLib.Variant.strv(args).print(false)` inside the `Script.search` callback. The caller passed `{ this.package_name }`. That array is gone when the reply arrives. `submit` also sets `task.peer` only from `Argus.Controller.Session`, so Demo Mode would leave `args` off the wire.

**Where:** [`controller/store/TaskTarget.vala`](../../../controller/store/TaskTarget.vala) `run_script` and `submit`.

**Depends on:** Phase 4.

#### Replace with — print args before `Script.search`

```vala
			var stored = "";
			if (args.length > 0) {
				stored = new GLib.Variant.strv(args).print(false);
			}
			this.app.rpc.call.begin(new OLLMrpc.Request() {
```

and in the callback, drop the later `stored` print and keep `args = stored` on the task.

#### Replace with — `submit` peer

```vala
			task.peer = this.app.rpc.hello;
```

in place of the empty daemon and the `Argus.Controller.Session` cast.

### LLM

- ℹ️ Split from Phase **10.1** of [`2026-12-20-ISSUE-android-review-easy-wins.md`](../2026-12-20-ISSUE-android-review-easy-wins.md) on 2026-12-24. User asked to move that phase into its own bug and apply fixes.
- 🚫 Phone is not a test target. Reproduce and verify on `emulator-5554` only.
- ℹ️ Fleet Debian long press works because Base installs a capture hold for the `edit` column. Machine Debian has no `edit` column, so only the bubble hold runs, and selection keeps that hold.
- ℹ️ Demo Mode `PackageMachine.machines` `sss` lists `npb-stock` for nginx. Empty Machines on the phone pass may still be an older server. That call was not retried on the phone.
- ℹ️ Upgrade toast is the existing `0.1.154` hello check. Leave it.
- ℹ️ Nested `depends.open(this, …)` presents AptDepends on the PackageMachines sheet. Phone crash is Adwaita `dialog_closing_cb` on bottom-sheet close. Emulator trash opened AptDepends and did not crash.
- ℹ️ `import_script` inserts a missing `(repository, platform, app, action)` row. A live server picks up apt `remove` on the next start.
- ℹ️ Coding sections read: temporary-variables, this-prefix, reducing-nesting, method-names-new-methods, line-length-breaking, agent-compliance-gate, switch-case, defensive-code-null-checks, signal-handlers-construct, property-initialization, gee-arraylist-access.
- ℹ️ 2026-12-24 emulator apply pass, `emulator-5554`: machine Debian hold on nginx opened Details. Machines listed `npb-stock`. The Machines bar sat on the list. Holding trash on that row toasted **The server is not new enough to remove one package**. Search packages did not open. Demo Mode `connect` does not fill `hello`, so the `0.1.154` check fails. The remove task did not start on that pass.
- ℹ️ 2026-12-24: user asked to go for this plan. Phase 4 fills Demo `hello` and reads `app.rpc.hello`. After that, trash crashed pid `10417` at 09:57:17. `g_variant_print_string`, `TaskTarget.vala:271`.
- ✔️ 2026-12-24: Phase 4 and Phase 5 applied. `ninja -C build` succeeded. APK 0.1.159 installed on `emulator-5554` only.
- ✔️ 2026-12-24 emulator verify, pid `11578`:
  - Fleet Debian hold on nginx opened Details. Machines listed `npb-stock`. The Machines bar sat on the list.
  - Machine Debian hold on selected nginx opened Details. Machines listed `npb-stock`.
  - Machine Windows hold on LibreOffice opened Details. Machines listed `npb-till`.
  - Holding trash on `npb-stock` toasted **Task created and running — view it in the Tasks tab**. Search packages did not open. Process stayed up.
  - Demo `demo.sqlite` task 4 is `apt remove`, `args` `['nginx']`, target agent 3. Tasks Active after Refresh lists `npb-stock` / `apt remove` / Offline. Demo marks agent 3 disconnected.
  - [`/tmp/argus-review/emu-101-v3-deb-hold.png`](/tmp/argus-review/emu-101-v3-deb-hold.png), [`/tmp/argus-review/emu-101-v3-machines2.png`](/tmp/argus-review/emu-101-v3-machines2.png), [`/tmp/argus-review/emu-101-v3-trash2.png`](/tmp/argus-review/emu-101-v3-trash2.png), [`/tmp/argus-review/emu-101-v3-win-hold.png`](/tmp/argus-review/emu-101-v3-win-hold.png), [`/tmp/argus-review/emu-101-v3-win-machines.png`](/tmp/argus-review/emu-101-v3-win-machines.png), [`/tmp/argus-review/emu-101-v3-fleet-deb-hold4.png`](/tmp/argus-review/emu-101-v3-fleet-deb-hold4.png), [`/tmp/argus-review/emu-101-v3-fleet-machines.png`](/tmp/argus-review/emu-101-v3-fleet-machines.png), [`/tmp/argus-review/emu-101-v3-tasks-refresh.png`](/tmp/argus-review/emu-101-v3-tasks-refresh.png).
- ℹ️ Tasks `map` reloads only when the store is empty or dirty. The first Active view after the toast was empty until Refresh. That is the existing Tasks load, not a failed submit.
- ℹ️ Upgrade toast on a server older than `0.1.154` was not retried. Demo Mode hello is this controller version.
- ✔️ User asked for this report to move to `done/`.
