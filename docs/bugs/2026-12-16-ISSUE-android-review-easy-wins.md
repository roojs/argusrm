# The Android review's small layout mistakes

**Status:** ⏳

### User decisions required

- 💩 Phase 7.2 waits for a warm-open repro on the emulator at home. The phone has the distribution build.

### User reported

- 🔷 Updates on the dashboard opens Distributables.
- 🔷 It should open Assets, on Software.
- 🔷 The machine list added a tree column and a kind column.
- 🔷 Those two columns take too much space.
- 🔷 The expander belongs on the computer name, the first column.
- 🔷 There is no kind column.
- 🔷 The computer name is prefixed with the kind.
- 🔷 On Android the next column is the software and OS status.
- 🔷 System info is fine.
- 🔷 Users and groups were not part of this.
- 🔷 Selecting an active issue shows the bottom pane.
- 🔷 Dragging that bar resizes the pane.
- 🔷 On Android the pane stays at its current default height.
- 🔷 "NRPE did not accept a local address" is not a warning and not critical.
- 🔷 It is still an issue, and the dashboard has to count it.
- 🔷 The Edit button on that lower pane is a pencil icon, with no Edit label.
- 🔷 Monitors should follow the mobile bar.
- 🔷 Search is a button.
- 🔷 The button opens the search and focuses it.
- 🔷 Opening Monitors should not put the keyboard up.
- 🔷 Check and description are one column.
- 🔷 The defaults column, on the desktop as well, is only the frequency.
- 🔷 The other default fields are not useful there.
- 🔷 300 seconds and 86400 seconds should read as a short interval, such as 1D.
- 🔷 That column is a little wider than a single letter, and the value is right aligned.
- 🔷 An unconfigured check shows a dash. "Not configured" reads oddly.
- 🔷 Enabled shows nothing when the count is zero.
- 🔷 The check name and description stack on Android only. The desktop check is one line.
- 🔷 A cold open of the Android controller shows the left menu.
- 🔷 Switching company does the same.
- 🔷 The menu starts collapsed. The menu button still opens it.
- 🔷 Minimizing the app and opening it again shows the keyboard.
- 🔷 Nothing on that page is focused. This warm open has not been reproduced as a reliable step.
- 🔷 The monitor editor's top right is the usual close circle.
- 🔷 That close is Cancel.
- 🔷 A long press on it discards when there are unsaved edits.
- 🔷 The Cancel button on the bottom goes away.
- 🔷 The asset list inside that editor uses the same mobile search button, on its own row.
- 🔷 A long press on a Debian package shows the name and "Search machines or users".
- 🔷 That window needs the status circle.
- 🔷 A package that has not been updated needs an Upgrade button on that window.
- 🔷 A swipe on the text moves the dialog instead of scrolling the list.
- 🔷 That list's columns are machine, an up arrow for upgrade, version, then remove.
- 🔷 The upgrade arrow sits to the left of the version.
- 🔷 On Windows software, the selected bottom button is white text on a white background.
- 🔷 The selected button uses the category color.
- 🔷 Keep is green.
- 🔷 Bad is red.
- 🔷 Unknown is dark grey.
- 🔷 System is orange.
- 🔷 Versions differ is no use on Windows, because the version is not shown.
- 🔷 The current controller's kind, on the desktop and on Android, is a narrow green bar around the letter C.
- 🔷 That mark should be a circle with the letter in the middle.
- 🔷 On Agent / Controller registration the title is too long.
- 🔷 That page says Argus RM, not Argus RM Controller.
- 🔷 On Switch company, the company that is open should start expanded.
- 🔷 Edit name sits inside that row, above deregister and connect or disconnect.
- 🔷 Save sits there too.
- 🔷 Saved company names seem to disappear after an update.
- 🔷 The about page has the details and a website link.
- 🔷 Add a Play Store link as well if the dialog can show two links.
- 🔷 If it cannot, the website link becomes the Play Store link.
- 🔷 The scripts page icon is broken, or that library has no scripts.
- 🔷 Android cannot select several monitors to update them.
- 🔷 A long touch would select a row and turn multi-select on.
- 🔷 Further taps add or remove until none remain, which turns multi-select off.
- 🔷 The update button would then apply to the selection.
- 🔷 The lower pane hides while multi-select is on.
- 🔷 Editing one machine's monitor should show that machine's colored circle, then the usual output summary, under the menu.
- 🔷 A long press on Windows software should open the same kind of dialog, with details and with the machines it is installed on.
- 🔷 That Windows dialog is its own piece of work, not one of these small fixes.
- 🔷 Seven point two waits until the emulator at home.
- 🔷 The phone has the distribution build, so that may not be a debug target.
- 🔷 Number eight is a separate bug, with the proposed code in it.
- 🔷 The circular grey cross is the standard close icon, and that is the icon to manipulate.
- 🔷 Phase 9 is the narrow package-machines dialog. The desktop stays as it is.
- 🔷 The logged-in users column does not go away. On the narrow list it was never there.
- 🔷 That is the narrow window, not Android.
- 🔷 That dialog is missing an X to close it.
- 🔷 The top bar is a search button on the left, the package name, and the X on the right.
- 🔷 The search button exposes the search bar.
- 🔷 A swipe scrolls the list. It does not move the dialog up and down.
- 🔷 The wide dialog, on the desktop, needs that close button too.
- 🔷 There is no other way to close it. Without the X the dialog is a dead end.
- 🔷 Container expanders should show jigsaw and **web**, not the text **LXC web**.
- 🔷 Machine names in monitoring should match the LXC **parent · jigsaw · container** style from Assets.

### Success scenario

- The Updates tile opens Assets on Software.
- The machine grid has no Tree column and no Kind column.
- The computer name cell has the expander, and the name is prefixed with the kind when there is one.
- A narrow machine list shows that name, then the software status and the OS status.
- Users and groups are unchanged.
- On Android, the active-issue pane does not move when the divider is dragged.
- An Unknown issue, including the NRPE local-address failure, increases the dashboard Warnings number and stays labelled Unknown.
- The issue pane's edit control is a pencil.
- On a narrow screen, Monitors, the monitor asset list, and the package-machines dialog keep search behind a button.
- The keyboard appears only after that button is pressed.
- The monitors grid has one check column. A narrow screen stacks the description under the name. The desktop check is one line.
- Its defaults column shows only a short frequency, such as 5m or 1D, right aligned.
- An unconfigured check shows a dash.
- Enabled is blank when the count is zero.
- A cold open and a company switch leave the Android left menu collapsed.
- A warm open does not show the keyboard when no entry is focused.
- A selected Windows category button is green, red, dark grey, or orange, with readable text.
- Windows software does not show Versions differ.
- The current controller's kind is a circle with the letter centered, on the desktop and on Android.
- Agent / Controller registration is titled Argus RM, then the page name.
- The open company row starts expanded, with the name and Save above deregister or disconnect.
- About keeps the website and adds a Play Store link.
- The scripts empty page uses an icon that draws.
- LXC containers under a host show the jigsaw and the container name, not a kind prefix.
- Active Issues, Monitors assets, and issue detail use the same machine label as Assets (`parent · container` for an LXC guest).

### Current behavior

- What you said
  - Updates on the dashboard opens Distributables instead of Assets / Software.
  - The machine list's tree column and kind column are too wide.
  - The expander should be on the computer name, and the kind should prefix that name.
  - On Android the following column should be the software and OS status.
  - System info is fine, and users and groups were not part of the request.
  - The active-issue pane can be dragged taller or shorter. On Android it should stay fixed.
  - "NRPE did not accept a local address" is neither a warning nor critical, and the dashboard still has to count it.
  - Edit on the issue pane should be a pencil.
  - Monitors opens with the keyboard up. Search should be a button that focuses when pressed.
  - Check and description should be one column.
  - Defaults should be only the frequency, written as a short interval such as 1D, in a narrow column, including on the desktop.
  - The monitor editor should cancel from the header close circle, long-press that circle to discard edits, and drop the bottom Cancel.
  - The asset search inside that editor should use the mobile search button.
  - A Debian package's machine list needs a status circle, an Upgrade button, an up-arrow column before version, and the columns machine, upgrade, version, remove.
  - Swiping that text moves the dialog instead of scrolling.
  - Phase 9 is the narrow dialog. The desktop stays as it is.
  - The logged-in users column was never on the narrow list. That is the narrow window, not Android.
  - The dialog is missing an X.
  - The top bar is a search button, the package name, and the X.
  - The search button exposes the search bar.
  - A swipe scrolls the list and does not move the dialog.
  - The wide dialog on the desktop needs the close button too.
  - There is no other way to close it, so without the X the dialog is a dead end.
  - A selected Windows category button is white on white.
  - Keep is green, Bad is red, Unknown is dark grey, and System is orange.
  - Versions differ is not useful on Windows.
  - The current controller kind is a narrow green bar around C, and should be a circle with the letter.
  - The registration title should start with Argus RM.
  - The open company should start expanded, with the name and Save inside that row.
  - Saved names appear to be lost after an update.
  - About should keep the site and add the Play Store when two links fit.
  - The scripts icon is broken, or there are no scripts.
- Observable outcome
  - The larger Android behaviors were described and are not part of the success scenario.
  - Those are multi-select on monitors, the output summary while editing one machine's monitor, and a Windows software dialog with details and installed-on.

### Codebase observed behavior

- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) sends the Updates tile to `distributables`.
  - The same method sends the Distributables place to that key as well.
  - [`controller/tab/Assets.vala`](../../controller/tab/Assets.vala) has a stack page named `software`.
  - The window keeps `monitoring_page`. It does not keep the Assets page.

```269:270:controller/tab/Dashboard.vala
				this.window.tabs.select_key("distributables");
			});
```

- [`controller/resources/columns/system_info.csv`](../../controller/resources/columns/system_info.csv) starts with a Tree column and a Kind column, each 48 wide.
  - There is no `system_info.narrow.csv`.
  - [`controller/store/Base.vala`](../../controller/store/Base.vala) loads `<table>.narrow.csv` when the window is narrow and that file is packed.
  - S/W and OS are already status columns on the wide file.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) puts the grid and the details in a `Gtk.Paned`.
  - The first time one issue is selected, `paned.position` becomes half the height.
  - The edit control is `Gtk.Button.with_label("Edit")`.
  - [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) does not use a paned on Android.
  - It uses a vertical box and sets the list height to 160.
- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) `fill` counts `CRITICAL` and `WARNING` only.
  - [`shared/Monitoring/CheckStatus.vala`](../../shared/Monitoring/CheckStatus.vala) has `UNKNOWN = 3`.
  - `UNKNOWN` uses the same CSS class as `WARNING`.
  - [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) includes every `current_state` above OK in the issues query, so Unknown is already in that list.
  - [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) raises `NRPE did not accept a local address` when no local address is accepted.
- [`controller/tab/Monitoring/Services.vala`](../../controller/tab/Monitoring/Services.vala) packs the search entry in the bar.
  - The defaults cell reads `Every N s, timeout N s, retry N s, N attempts` and is 250 wide.
  - [`controller/resources/columns/monitor_services.csv`](../../controller/resources/columns/monitor_services.csv) has separate Check and Description columns.
  - [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) already hides search behind `system-search-symbolic` on a narrow window and focuses it when that toggle turns on.
- [`controller/tab/Monitoring/EditAssets.vala`](../../controller/tab/Monitoring/EditAssets.vala) packs `Search machines` in the bar.
- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) keeps Cancel and a hold-to-cancel on the bottom row.
  - A close attempt while dirty toasts that a long press is required.
  - The header already uses `window-close-symbolic` on the machine-back hold.
- [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) is an `Adw.Dialog`.
  - The title property is Installation status. The child is a toast overlay. There is no `Adw.HeaderBar`, so the dialog has no close button.
  - Presentation mode stays the default. On a small window that is a bottom sheet, and a bottom sheet moves when it is dragged.
  - The package name is a `title-2` label in the content.
  - When `is_narrow`, the search toggle sits under that label. The entry stays hidden until the toggle is on.
  - A wide window keeps the entry in the content.
  - Columns are the machine, logged-in users, version, then remove.
  - Logged-in users is already hidden when the window is narrow. The desktop window is never narrow.
  - A waiting update paints the version with `version-spread`.
  - The list sits in a `Gtk.ScrolledWindow`.

```147:149:controller/dialog/PackageMachines.vala
			if (window.is_narrow) {
				users_column.visible = false;
			}
```
- [`controller/resources/style.css`](../../controller/resources/style.css) paints every checked toggle with `@theme_selected_bg_color` and `@theme_selected_fg_color`.
  - That rule comes after `.category-bar toggle:checked`, so the category footer gets the theme selection colors.
  - [`shared/OSQuery/ProgramClass.vala`](../../shared/OSQuery/ProgramClass.vala) names the buttons System, Keep, Unknown, and Bad.
  - Keep's flag color is `#2ec27e`. Bad's flag color is `#c01c28`.
  - Unknown's flag color is the same red as Bad. System's flag color is `#9a9996`.
- [`controller/tab/Asset/Programs.vala`](../../controller/tab/Asset/Programs.vala) has a `Versions differ` check.
  - The Debian and RPM lists have the same check.
- [`controller/resources/style.css`](../../controller/resources/style.css) `.argus-this-controller` is a green background and white text on the kind label.
  - [`controller/tab/Base.vala`](../../controller/tab/Base.vala) writes the full kind on a wide window and the first letter on a narrow window.
  - [`controller/resources/columns/agent.narrow.csv`](../../controller/resources/columns/agent.narrow.csv) gives Kind a width of 32.
  - [`controller/Window.vala`](../../controller/Window.vala) is never narrow, so the desktop label is the word Controller inside that green background.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) sets the content title to `Argus RM Controller - ` plus the place.
  - [`controller/TabList.vala`](../../controller/TabList.vala) uses `Agent / Controller registration` for that place.
  - [`controller/Window.vala`](../../controller/Window.vala) uses the same prefix.
- [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) draws a green dot on the open company and does not expand that row.
  - Deregister and disconnect is a row inside it.
  - The name entry and Save name are a later group, Connected company.
  - Save writes `hostname` through `saved_row.save` on the client database.
- [`controller/About.vala`](../../controller/About.vala) sets `website` to `https://github.com/roojs/argusrm`.
  - `Adw.AboutDialog` can take another link through `add_link`.
  - [`packaging/android/pixiewood-argus.xml`](../../packaging/android/pixiewood-argus.xml) uses the id `org.roojs.argusrm_controller`.
- [`controller/tab/Scripts.vala`](../../controller/tab/Scripts.vala) shows an empty status page with `text-x-script-symbolic` when the library has no files under `bin/`.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `tree-text` prefixes every non-empty `kind`, so LXC children read **LXC web** instead of jigsaw plus **web**.
- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) sets `view_machine` from hostname or requester only. [`server/SQV/MonitorSummary.vala`](../../server/SQV/MonitorSummary.vala) `assets` uses the same fallback. [`server/SQV/PackageMachine.vala`](../../server/SQV/PackageMachine.vala) already prefers `system_info.computer_name` and is the pattern to extend for LXC.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ Phase 1 — Updates opens Software

- The Updates tile selects Assets and the `software` stack page.
- The Distributables place stays on Distributables.
- The window holds the Assets page the same way it holds `monitoring_page`.

##### `controller/tab/Dashboard.vala`

The Updates click.

#### Replace with

```vala
				this.window.tabs.select_key("assets");
				this.window.assets_page.pages.visible_child_name = "software";
```

#### Phase 2 — The computer name carries the tree and the kind

- ✔️ Remove the Tree and Kind columns from [`controller/resources/columns/system_info.csv`](../../controller/resources/columns/system_info.csv).
- ✔️ The computer-name cell is the expander (`tree-text` on [`controller/resources/columns/system_info.csv`](../../controller/resources/columns/system_info.csv) and [`controller/resources/columns/system_info.narrow.csv`](../../controller/resources/columns/system_info.narrow.csv)).
- ✔️ When `kind` is `LXC` or `virtual machine`, the cell shows `application-x-addon` and `computer_name` only. The icon tooltip is the kind string. A computer has no kind icon and no prefix on the name.
- ✔️ Add `system_info.narrow.csv` with the computer name, S/W, and OS.
- ✔️ Users, groups, and the machine System Info page stay as they are.
- ⏳ 🔷 Monitoring machine text matches Assets via `view_name` / `view_machine` on the row (Phase 2.2 below, not applied). **🚫 Phase 2.2 changes controller↔server RPC** — read the red callout there before apply.

##### ✔️ Phase 2.1 — `tree-machine` on the Machines grid only

Do not change generic `tree-text` for other tables. Machines-only format via [`2026-12-17-CLOSED-column-renderer-registration.md`](done/2026-12-17-CLOSED-column-renderer-registration.md) (✔️).

[`controller/resources/columns/system_info.csv`](../../controller/resources/columns/system_info.csv) and [`controller/resources/columns/system_info.narrow.csv`](../../controller/resources/columns/system_info.narrow.csv).

#### Replace

```text
Computer name,computer-name,ON,150,tree-text,ON
```

#### With

```text
Computer name,computer-name,ON,150,tree-machine,ON
```

(Use width **160** in the narrow file.)

##### Phase 2.2 — Monitoring machine label (facts on the wire, format in the controller)

- ⏳ Not applied in the tree.
- 🔷 Join live `system_info` with `deleted_dt = 0`. No `MAX(id)`. No `|| ' · ' ||` in SQL.
- 🔷 New controllers derive `view_name` / `view_machine` on the row, like `view_check_label`.
- 🚫 No static helper class. No store `fill` after RPC.
- 🚫 Do not drop legacy `view-machine` / `machine` on the wire without the version gate below.
- 💩 Orphan `system_info` when an `agent` row is removed: set `deleted_dt` on snapshot tables — follow-up, not part of this phase.

> **🚫 RPC WIRE CHANGE — read before apply**
>
> Phase 2.2 changes the **controller ↔ server** bin shape for monitoring rows. **Agents are not affected.**
>
> | Call / notification | What changes |
> | ------------------- | ------------ |
> | `MonitorCheck.issues` | Factual `view_*` fields for **new** controllers; **legacy** `view-machine` only for older controllers |
> | `MonitorCheck.list` | Same |
> | `MonitorSummary.assets` | Factual `view_*` for **new** controllers; **legacy** `machine` only for older controllers |
> | `controller.monitor_checked` | Same row shape as the recheck that produced it |
>
> If a **new server** sends bin properties an **old controller** does not know, decode fails (`unknown bin property`) and the session drops — same class as an older controller against a new `SystemInfo` field ([`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md)).
>
> **Same change must include:** factual SQL (below, one shape for all callers), `peer` + `bin_write_prop` on shared row types (same pattern as [`shared/SQT/Task.vala`](../../shared/SQT/Task.vala) `args`), bump [`meson.build`](../../meson.build) / [`CHANGELOG.md`](../../CHANGELOG.md) (💩 **0.1.156** placeholder until release), and a **Changes** entry in [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md).
>
> 🚫 **No row flags.** 🚫 **No `machine_facts_wire` helper** — the controller hello always carries `Argus.VERSION`; branch on `row.peer.compare("0.1.156", 3)` in `bin_write_prop` only.

**Why `bin_write_prop`?** The `view_check_name == ""` guard still drops joined `view_*` on **agent** `report` bodies. For **controller** replies the server hydrates SQL; `peer.compare` picks wire shape like `Task.args`. Shipped legacy is **`view-machine` / `view_machine`** (hostname fallback) and **`machine`** on `MonitorAsset` — never a separate `view_machine_wire` property. Controllers **≥ 0.1.156** get the five facts; older controllers still get those same legacy property names.

Set `row.peer` / `asset.peer` from `Argus.Shared.Agent.user(request).version` only immediately before those controller replies and notifications, not on the agent `report` ack.

#### Backward compatibility (version **0.1.156** 💩 — set to the release that ships this)

- **Threshold:** controller hello `version` (`Argus.VERSION`), compared at patch depth **3** with `peer.compare("0.1.156", 3)`.
- **New server, old controller:** set `row.peer` before reply; `bin_write_prop` omits the five new fact names; sends shipped `view-machine` / `machine` strings from SQL as today.
- **New server, new controller:** `bin_write_prop` omits `view-machine` / `machine`; sends facts; `view_machine` getter formats the grid like Assets.
- **Old server, new controller:** only shipped legacy strings on the wire; facts empty; `view_machine` shows the decoded legacy string.
- **Agents:** unchanged.

Modern wire facts: `view_computer_name`, `view_parent_id`, `view_host`, `view_hostname`, `view_requester` (and `agent_id` on `MonitorAsset`).

| Controller version | `MonitorState` on the wire | `MonitorAsset` on the wire | UI column binds |
| -------------------- | --------------------------- | --------------------------- | ---------------- |
| **&lt; 0.1.156** | `view-machine` (shipped hostname string) | `machine` (shipped) | `view_machine` as decoded |
| **≥ 0.1.156** | five `view_*` facts (not `view-machine`) | `agent-id` + five facts (not `machine`) | `view_machine` getter formats like Assets grid |
| Agent `report` | no joined `view_*` (unchanged) | — | — |

ℹ️ `peer.compare` is an **instance** method on [`OLLMrpc.Daemon`](../../server/Daemon.vala): `this.compare(other_version_string, depth)` — same as [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) (`live.greeted.compare("0.1.154", 3)`). (`0.1.156` is the 💩 placeholder; bump in the same change.)

##### `server/SQT/MonitorCheck.vala` — set `peer` before the row leaves the server

Before `request.reply` in `issues()` and `list()`, and on the `MonitorState` passed to `controller.monitor_checked` in `report()` (both branches). Same pattern as [`server/SQT/Task.vala`](../../server/SQT/Task.vala) setting `wire.peer` before send.

#### Add

```vala
			var heard = new OLLMrpc.Daemon() {
				version = Argus.Shared.Agent.user(request).version
			};
			foreach (var row in rows) {
				row.peer = heard;
			}
```

(Use the single `row` in `report()` instead of `foreach`.)

##### `server/SQV/MonitorSummary.vala`

`assets()` uses the same SQL as below (shipped `machine` column kept for controllers before **0.1.156**). Set `asset.peer` from the caller before rows return.

##### `shared/SQT/MonitorState.vala`

`peer` and factual fields (no serialize flags).

#### Add

```vala
		/**
		 * Daemon of the peer that will read this object.
		 *
		 * Set from the controller hello version before a list
		 * reply or notification. Not stored. Same idea as
		 * {@link SQT.Task.peer} for ''args''.
		 */
		public OLLMrpc.Daemon peer = new OLLMrpc.Daemon();
```

#### Add (after `view_service_description`, keep shipped `view_machine` column)

```vala
		/**
		 * Machine facts from ''system_info''. On the wire from **0.1.156**;
		 * see {@link bin_write_prop}.
		 */
		public string view_computer_name { get; set; default = ""; }
		public int64 view_parent_id { get; set; default = 0; }
		public string view_host { get; set; default = ""; }
		public string view_hostname { get; set; default = ""; }
		public string view_requester { get; set; default = ""; }

		/**
		 * Display name only. Derived in the controller; never serialized.
		 */
		public string view_name {
			owned get {
				var name = this.view_computer_name;
				if (name == "") {
					name = this.view_hostname;
				}
				if (name == "") {
					name = this.view_requester;
				}
				if (name == "") {
					name = this.agent_id.to_string();
				}
				return name;
			}
		}
```

#### Replace `view_machine` (shipped wire name unchanged: `view-machine`)

```vala
		public string view_machine { get; set; default = ""; }
```

#### With

```vala
		/**
		 * Shipped hostname fallback string from SQL (`view-machine` before
		 * **0.1.156**). Not a wire name — storage for the setter only.
		 */
		private string view_machine_legacy { get; set; default = ""; }

		/**
		 * Machine column. **0.1.156+** formats from factual fields; older
		 * controllers use {@link view_machine_legacy} as today.
		 */
		public string view_machine {
			get {
				if (this.view_computer_name != "" || this.view_parent_id != 0 ||
					this.view_hostname != "" || this.view_requester != "") {
					if (this.view_parent_id != 0 && this.view_host != "") {
						return this.view_host + " · " + this.view_name;
					}
					return this.view_name;
				}
				return this.view_machine_legacy;
			}
			set {
				this.view_machine_legacy = value;
			}
		}
```

(💩 Keep **0.1.156** in comments in sync with the release bump. `bin_write_prop` must emit {@link view_machine_legacy} for `view-machine` when `peer` is before **0.1.156**, not the getter, if both legacy and facts are loaded.)

`bin_write_prop`.

#### Replace

```vala
		public override void bin_write_prop(OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			if ((prop.flags & GLib.ParamFlags.WRITABLE) == 0 || prop.name == "display-status") {
				return;
			}
			if ((prop.name.has_prefix("view") || prop.name == "issue-since-ts") &&
				this.view_check_name == "") {
				return;
			}
			this.bin_default_write_prop(ctx, prop);
		}
```

#### With

```vala
		public override void bin_write_prop(OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			if ((prop.flags & GLib.ParamFlags.WRITABLE) == 0 || prop.name == "display-status" ||
				prop.name == "view-name") {
				return;
			}
			// Agent ''report'' rows: joined list fields never leave the server.
			if ((prop.name.has_prefix("view") || prop.name == "issue-since-ts") &&
				this.view_check_name == "") {
				return;
			}
			// Controller **0.1.156+**: facts on the wire; {@link view_machine} is local only.
			if (prop.name == "view-machine" && this.peer.compare("0.1.156", 3) >= 0) {
				return;
			}
			// Controller **before 0.1.156**: legacy ''view-machine'' only; omit new fact names.
			if (this.peer.compare("0.1.156", 3) < 0) {
				switch (prop.name) {
					case "view-computer-name":
					case "view-parent-id":
					case "view-host":
					case "view-hostname":
					case "view-requester":
						return;
					default:
						break;
				}
			}
			this.bin_default_write_prop(ctx, prop);
		}
```

ℹ️ Run the `view_check_name == ""` guard **first** so agent reports never hit `peer.compare`. Version gating below it applies only when joined `view_*` are actually written (controller `issues` / `list` / `monitor_checked`). `MonitorAsset` has no such guard — factual vs legacy `machine` uses `peer` only (see below).

##### `shared/SQV/MonitorAsset.vala`

Keep legacy `machine` on the wire for old controllers.

#### Add

```vala
		public OLLMrpc.Daemon peer = new OLLMrpc.Daemon();
```

#### Add

```vala
		public int64 agent_id { get; set; default = 0; }
		// Machine facts for Edit Monitor → Assets (controllers 0.1.156+). See bin_write_prop.
		public string view_computer_name { get; set; default = ""; }
		public int64 view_parent_id { get; set; default = 0; }
		public string view_host { get; set; default = ""; }
		public string view_hostname { get; set; default = ""; }
		public string view_requester { get; set; default = ""; }

		/** Display name only; not serialized. */
		public string view_name {
			owned get {
				var name = this.view_computer_name;
				if (name == "") {
					name = this.view_hostname;
				}
				if (name == "") {
					name = this.view_requester;
				}
				if (name == "") {
					name = this.agent_id.to_string();
				}
				return name;
			}
		}

		/**
		 * Assets grid label. **0.1.156+** uses facts; **before 0.1.156** uses
		 * legacy {@link machine} from SQL.
		 */
		public string view_machine {
			owned get {
				if (this.view_computer_name != "" || this.view_parent_id != 0 ||
					this.view_hostname != "" || this.view_requester != "") {
					if (this.view_parent_id != 0 && this.view_host != "") {
						return this.view_host + " · " + this.view_name;
					}
					return this.view_name;
				}
				return this.machine;
			}
		}
```

(`machine { get; set; }` is the legacy wire field for controllers **before 0.1.156**.)

`bin_write_prop`.

#### Replace

```vala
		public override void bin_write_prop(OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			if (prop.name == "use-default" || prop.name == "edit-visible") {
				return;
			}
			this.bin_default_write_prop(ctx, prop);
		}
```

#### With

```vala
		public override void bin_write_prop(OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			if (prop.name == "use-default" || prop.name == "edit-visible" ||
				prop.name == "view-name" || prop.name == "view-machine") {
				return;
			}
			// Controller **0.1.156+**: {@link view_machine} is local; send facts, not ''machine''.
			if (prop.name == "machine" && this.peer.compare("0.1.156", 3) >= 0) {
				return;
			}
			// Controller **before 0.1.156**: legacy ''machine'' only.
			if (this.peer.compare("0.1.156", 3) < 0) {
				switch (prop.name) {
					case "agent-id":
					case "view-computer-name":
					case "view-parent-id":
					case "view-host":
					case "view-hostname":
					case "view-requester":
						return;
					default:
						break;
				}
			}
			this.bin_default_write_prop(ctx, prop);
		}
```

##### `server/SQT/MonitorCheck.vala` — `issues()`

Keep shipped `view_machine` in `SELECT`; add factual columns and joins.

#### Add (after the existing `AS view_machine` line)

```vala
					COALESCE(system_info.computer_name, '') AS view_computer_name,
					agent.parent_id AS view_parent_id,
					CASE
						WHEN parent_agent.id IS NULL THEN ''
						WHEN parent_system_info.computer_name != '' THEN parent_system_info.computer_name
						WHEN parent_agent.hostname != '' THEN parent_agent.hostname
						WHEN parent_agent.requester != '' THEN parent_agent.requester
						ELSE CAST(parent_agent.id AS TEXT)
					END AS view_host,
					agent.hostname AS view_hostname,
					agent.requester AS view_requester,
```

After `agent ON agent.id = monitor_state.agent_id`.

#### Add

```vala
				LEFT JOIN
					system_info ON system_info.agent_id = agent.id AND
						system_info.deleted_dt = 0
				LEFT JOIN
					agent AS parent_agent ON parent_agent.id = agent.parent_id
				LEFT JOIN
					system_info AS parent_system_info ON
						parent_system_info.agent_id = parent_agent.id AND
						parent_system_info.deleted_dt = 0
```

#### Remove

```vala
				ORDER BY
					view_machine COLLATE NOCASE, monitor_service.check_name
```

#### Replace with

```vala
				ORDER BY
					view_hostname COLLATE NOCASE,
					view_computer_name COLLATE NOCASE,
					monitor_service.check_name
```

##### `server/SQT/MonitorCheck.vala` — `list()`

Keep shipped `view_machine` in `SELECT`; add factual columns and joins (same as `issues()`).

#### Add (after the existing `AS view_machine` line)

```vala
					COALESCE(system_info.computer_name, '') AS view_computer_name,
					agent.parent_id AS view_parent_id,
					CASE
						WHEN parent_agent.id IS NULL THEN ''
						WHEN parent_system_info.computer_name != '' THEN parent_system_info.computer_name
						WHEN parent_agent.hostname != '' THEN parent_agent.hostname
						WHEN parent_agent.requester != '' THEN parent_agent.requester
						ELSE CAST(parent_agent.id AS TEXT)
					END AS view_host,
					agent.hostname AS view_hostname,
					agent.requester AS view_requester,
```

After `agent ON agent.id = monitor_check.agent_id`.

#### Add

```vala
				LEFT JOIN
					system_info ON system_info.agent_id = agent.id AND
						system_info.deleted_dt = 0
				LEFT JOIN
					agent AS parent_agent ON parent_agent.id = agent.parent_id
				LEFT JOIN
					system_info AS parent_system_info ON
						parent_system_info.agent_id = parent_agent.id AND
						parent_system_info.deleted_dt = 0
```

##### `server/SQT/MonitorCheck.vala` — `report()` pending row

Keep today's hostname assignment (shipped `view-machine` for controllers before **0.1.156**). **Add** factual fields for newer controllers. Set `row.peer` before `controller.monitor_checked` (see **set `peer`** above).

#### Add (after the existing `row.view_machine = …` block)

```vala
				var facts = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
				Argus.Shared.SQT.MonitorState.query(this.app.db).selectQuery(@"
					SELECT
						COALESCE(system_info.computer_name, '') AS view_computer_name,
						agent.parent_id AS view_parent_id,
						CASE
							WHEN parent_agent.id IS NULL THEN ''
							WHEN parent_system_info.computer_name != '' THEN parent_system_info.computer_name
							WHEN parent_agent.hostname != '' THEN parent_agent.hostname
							WHEN parent_agent.requester != '' THEN parent_agent.requester
							ELSE CAST(parent_agent.id AS TEXT)
						END AS view_host,
						agent.hostname AS view_hostname,
						agent.requester AS view_requester
					FROM
						agent
					LEFT JOIN
						system_info ON system_info.agent_id = agent.id AND
							system_info.deleted_dt = 0
					LEFT JOIN
						agent AS parent_agent ON parent_agent.id = agent.parent_id
					LEFT JOIN
						system_info AS parent_system_info ON
							parent_system_info.agent_id = parent_agent.id AND
							parent_system_info.deleted_dt = 0
					WHERE
						agent.id = $(agent.id)
					", facts);
				if (facts.size > 0) {
					var src = facts.get(0);
					row.view_computer_name = src.view_computer_name;
					row.view_parent_id = src.view_parent_id;
					row.view_host = src.view_host;
					row.view_hostname = src.view_hostname;
					row.view_requester = src.view_requester;
				}
```

##### `server/SQV/MonitorSummary.vala` — `assets()`

Keep shipped `machine` in `SELECT`; add factual columns and joins.

#### Add (after the existing `AS machine` line in `selectPrepare`)

```vala
					monitor_check.agent_id AS agent_id,
					COALESCE(system_info.computer_name, '') AS view_computer_name,
					agent.parent_id AS view_parent_id,
					CASE
						WHEN parent_agent.id IS NULL THEN ''
						WHEN parent_system_info.computer_name != '' THEN parent_system_info.computer_name
						WHEN parent_agent.hostname != '' THEN parent_agent.hostname
						WHEN parent_agent.requester != '' THEN parent_agent.requester
						ELSE CAST(parent_agent.id AS TEXT)
					END AS view_host,
					agent.hostname AS view_hostname,
					agent.requester AS view_requester,
```

After `agent ON agent.id = monitor_check.agent_id`.

#### Add

```vala
				LEFT JOIN
					system_info ON system_info.agent_id = agent.id AND
						system_info.deleted_dt = 0
				LEFT JOIN
					agent AS parent_agent ON parent_agent.id = agent.parent_id
				LEFT JOIN
					system_info AS parent_system_info ON
						parent_system_info.agent_id = parent_agent.id AND
						parent_system_info.deleted_dt = 0
```

#### Remove

```vala
				ORDER BY
					machine COLLATE NOCASE, check_id
```

#### Replace with

```vala
				ORDER BY
					view_hostname COLLATE NOCASE,
					view_computer_name COLLATE NOCASE,
					check_id
```

##### `controller/resources/columns/monitor_edit_assets.csv`

#### Replace

```text
Machine,machine,ON,220,text,ON
```

#### With

```text
Machine,view-machine,ON,220,text,ON
```

##### `controller/tab/Monitoring/EditAssets.vala`

Sort key passed to `Base`.

#### Remove

```vala
			base("monitor_edit_assets", "machine");
```

#### Replace with

```vala
			base("monitor_edit_assets", "view-machine");
```

##### `controller/filter/EditAssets.vala`

#### Remove

```vala
			return row.machine.down().contains(query);
```

#### Replace with

```vala
			return row.view_machine.down().contains(query);
```

##### `controller/dialog/EditMonitor.vala`

#### Remove

```vala
			this.machine_name = asset.machine;
```

#### Replace with

```vala
			this.machine_name = asset.view_machine;
```

##### `docs/rpc-commands.md` — `MonitorCheck.issues` and `MonitorCheck.list`

Under the `view_machine` bullet today.

#### Remove

```text
  - `view_check_name` is the check name. `view_machine` is the Assets Machine column: hostname, otherwise requester, otherwise the agent id.
```

#### Replace with

```text
  - `view_check_name` is the check name. Controllers at **0.1.156** or newer receive factual machine fields (`view_computer_name`, `view_parent_id`, `view_host`, `view_hostname`, `view_requester`) and derive `view_name` and `view_machine` on the row. Older controllers still receive `view_machine` as a single string (hostname, otherwise requester, otherwise the agent id).
```

#### Remove

```text
  - The rows include the issue start, last report time, and plugin output. The list also fills in `view_machine`, `view_check_name`, and `view_service_description` from the related tables. Timestamps are Unix seconds.
```

#### Replace with

```text
  - The rows include the issue start, last report time, and plugin output. The list fills `view_check_name` and `view_service_description` from the related tables, and machine labels per the version rules above. Timestamps are Unix seconds.
```

##### `meson.build` and `CHANGELOG.md`

Bump the release version in the same change (💩 **0.1.156** placeholder). That number must match `peer.compare` thresholds and [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md).

##### `docs/rpc-commands.md` — `MonitorSummary.assets`

#### Remove

```text
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorAsset` rows, empty when no machine offers the check. Each row has `check_id`, `machine`, `enabled`, and the override columns.
```

#### Replace with

```text
- Reply `msg`: `ok`. `retval` `o`: an array of `Argus.MonitorAsset` rows, empty when no machine offers the check. Controllers at **0.1.156** or newer receive `check_id`, `agent_id`, factual `view_*` machine fields, `enabled`, and the override columns; `view_name` and `view_machine` are derived on the row. Older controllers still receive `check_id`, `machine` (hostname fallback), `enabled`, and the override columns.
```

##### `docs/rpc-upgrades.md`

#### Add

```text
#### `MonitorCheck.issues` / `MonitorCheck.list` / `MonitorSummary.assets` machine fields — 0.1.156

`MonitorState` gains factual machine properties: `view_computer_name`, `view_parent_id`, `view_host`, `view_hostname`, `view_requester`. `MonitorAsset` gains `agent_id` and the same factual fields.

`MonitorState` and `MonitorAsset` gain `peer` (not on the wire). Before a list reply or `controller.monitor_checked`, the server sets `peer.version` from the controller hello. `bin_write_prop` uses `peer.compare("0.1.156", 3)` to omit properties the peer does not know — same pattern as `Task.args`.

A controller at **0.1.156** or newer receives the factual machine properties. Legacy `view-machine` / `machine` strings are omitted on that path; the row type derives `view_name` and `view_machine` for the UI.

A controller older than **0.1.156** still receives only the legacy strings. `bin_write_prop` omits the five new factual machine properties so decode does not fail.

A new controller on an older server still decodes the legacy strings. Factual fields stay empty and `view_machine` uses the legacy value.

`controller.monitor_checked` uses the same rules for the `MonitorState` payload.

Agents do not call these lists.
```

##### `controller/Demo/Rows.vala` — `issues()`

Same factual `SELECT` columns and `LEFT JOIN` block as [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) `issues()` above. Demo `FROM` / `WHERE` stay as they are today.

#### Remove

```vala
	agent.hostname AS view_machine,
```

#### Replace with

```vala
	COALESCE(system_info.computer_name, '') AS view_computer_name,
	agent.parent_id AS view_parent_id,
	CASE
		WHEN parent_agent.id IS NULL THEN ''
		WHEN parent_system_info.computer_name != '' THEN parent_system_info.computer_name
		WHEN parent_agent.hostname != '' THEN parent_agent.hostname
		WHEN parent_agent.requester != '' THEN parent_agent.requester
		ELSE CAST(parent_agent.id AS TEXT)
	END AS view_host,
	agent.hostname AS view_hostname,
	agent.requester AS view_requester,
```

After `agent ON agent.id = monitor_state.agent_id`, add the same three `LEFT JOIN` lines as in `issues()` on the server.

#### Remove

```vala
ORDER BY
	agent.hostname,
	monitor_service.check_name
```

#### Replace with

```vala
ORDER BY
	agent.hostname,
	system_info.computer_name,
	monitor_service.check_name
```

##### `controller/Demo/Rows.vala` — `checks()`

Same factual columns and joins as server `list()`.

#### Remove

```vala
	agent.hostname AS view_machine,
```

#### Replace with

```vala
	COALESCE(system_info.computer_name, '') AS view_computer_name,
	agent.parent_id AS view_parent_id,
	CASE
		WHEN parent_agent.id IS NULL THEN ''
		WHEN parent_system_info.computer_name != '' THEN parent_system_info.computer_name
		WHEN parent_agent.hostname != '' THEN parent_agent.hostname
		WHEN parent_agent.requester != '' THEN parent_agent.requester
		ELSE CAST(parent_agent.id AS TEXT)
	END AS view_host,
	agent.hostname AS view_hostname,
	agent.requester AS view_requester,
```

After `agent ON agent.id = monitor_check.agent_id`, add the same three `LEFT JOIN` lines as server `list()`.

##### `controller/Demo/Rows.vala` — `monitor_assets()`

`selectQuery` in `monitor_assets()`. Factual columns and joins match server `assets()`; keep the demo `enabled` `CASE` and `WHERE` unchanged.

#### Remove

```vala
SELECT
	monitor_check.id AS check_id,
	system_info.computer_name AS machine,
	CASE
		WHEN monitor_check.id IN (
			SELECT
				monitor_service.check_id
			FROM
				monitor_service
			WHERE
				monitor_service.enabled = -1
			AND
				monitor_service.deleted_dt = 0
		) THEN -1
		ELSE 0
	END AS enabled

FROM
	monitor_check

JOIN
	system_info
ON
	system_info.agent_id = monitor_check.agent_id

WHERE
	monitor_check.check_name = '$(name)'
AND
	monitor_check.deleted_dt = 0

ORDER BY
	system_info.computer_name
```

#### Replace with

```vala
SELECT
	monitor_check.id AS check_id,
	monitor_check.agent_id AS agent_id,
	COALESCE(system_info.computer_name, '') AS view_computer_name,
	agent.parent_id AS view_parent_id,
	CASE
		WHEN parent_agent.id IS NULL THEN ''
		WHEN parent_system_info.computer_name != '' THEN parent_system_info.computer_name
		WHEN parent_agent.hostname != '' THEN parent_agent.hostname
		WHEN parent_agent.requester != '' THEN parent_agent.requester
		ELSE CAST(parent_agent.id AS TEXT)
	END AS view_host,
	agent.hostname AS view_hostname,
	agent.requester AS view_requester,
	CASE
		WHEN monitor_check.id IN (
			SELECT
				monitor_service.check_id
			FROM
				monitor_service
			WHERE
				monitor_service.enabled = -1
			AND
				monitor_service.deleted_dt = 0
		) THEN -1
		ELSE 0
	END AS enabled

FROM
	monitor_check

JOIN
	agent ON agent.id = monitor_check.agent_id

LEFT JOIN
	system_info ON system_info.agent_id = agent.id AND
		system_info.deleted_dt = 0

LEFT JOIN
	agent AS parent_agent ON parent_agent.id = agent.parent_id

LEFT JOIN
	system_info AS parent_system_info ON
		parent_system_info.agent_id = parent_agent.id AND
		parent_system_info.deleted_dt = 0

WHERE
	monitor_check.check_name = '$(name)'
AND
	monitor_check.deleted_dt = 0

ORDER BY
	view_hostname COLLATE NOCASE,
	view_computer_name COLLATE NOCASE,
	check_id
```

##### `server/tests/monitoring-issues.vala`

Expectations that compare `view_machine` to `"office"` may need matching `view_hostname` / `view_computer_name` on the fixture after SQL stops selecting `view_machine`.

#### ✔️ Phase 3 — The issue pane stays put on Android

- The test is `#if ANDROID`, the same test Machines, Tasks, and Users already use for this split.
- `is_narrow` is a different test. Under 600 application pixels is narrow. A phone is narrow. An Android tablet stays wide. The desktop window is never narrow.
- `is_narrow` chooses column files and the search button. It does not choose the split.
- A wide Android tablet still has the paned touch handle, so `is_narrow` would leave this bug on that screen.
- On Android, [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) uses a vertical box, as the machine list already does.
- A separator sits between the list and the details.
- The list height stays 160 once one issue is selected.
- Clearing the selection restores the list height.
- Nothing assigns `paned.position` on Android.
- The desktop keeps the paned.

##### `controller/tab/Monitoring/Issues.vala`

After `refresh_id`. One widget. The constructor builds a box or a paned in a temporary and stores that.

#### Add

```vala
		/**
		 * Split between the issue list and the detail pane.
		 *
		 * A {@link Gtk.Box} on Android, with a separator
		 * between the list and the details. A {@link Gtk.Paned}
		 * on the desktop.
		 */
		private Gtk.Widget split;
```

The details box and the split that follows it. Android uses a box. The desktop paned is unchanged.

#### Remove

```vala
			var details = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				visible = false,
				hexpand = true,
				vexpand = true
			};
			details.append(tab_row);
			details.append(pages);
			var paned = new Gtk.Paned(Gtk.Orientation.VERTICAL) {
				start_child = this.overlay,
				end_child = details,
				resize_start_child = true,
				resize_end_child = true,
				shrink_end_child = true,
				vexpand = true
			};
			selection.selection_changed.connect(() => {
				this.show_issue.begin(selection, output, paned, details);
			});
			selection.items_changed.connect(() => {
				this.show_issue.begin(selection, output, paned, details);
			});
			this.dialog.saved.connect(() => {
				this.show_issue.begin(selection, output, paned, details);
			});
			this.content.append(paned);
```

#### Replace with

```vala
			var details = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				visible = false,
				hexpand = true,
				vexpand = true
			};
			details.append(tab_row);
			details.append(pages);
#if ANDROID
			var sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true
			};
			box.append(this.overlay);
			box.append(sep);
			box.append(details);
			this.split = box;
#else
			var paned = new Gtk.Paned(Gtk.Orientation.VERTICAL) {
				start_child = this.overlay,
				end_child = details,
				resize_start_child = true,
				resize_end_child = true,
				shrink_end_child = true,
				vexpand = true
			};
			this.split = paned;
#endif
			selection.selection_changed.connect(() => {
				this.show_issue.begin(selection, output, details);
			});
			selection.items_changed.connect(() => {
				this.show_issue.begin(selection, output, details);
			});
			this.dialog.saved.connect(() => {
				this.show_issue.begin(selection, output, details);
			});
			this.content.append(this.split);
```

`show_issue` no longer takes the paned. Android sets the list height. The desktop still sets the paned position.

#### Remove

```vala
		 * @param paned split between the grid and details
		 * @param details lower details pane
		 */
		private async void show_issue(
			Gtk.MultiSelection selection,
			Output output,
			Gtk.Paned paned,
			Gtk.Box details
		) {
			var epoch = ++this.resolve_epoch;
			this.resolve.visible = false;
			this.resolve.set_menu_model(null);
			var picked = selection.get_selection();
			if (picked.get_size() != 1) {
				output.store.clear();
				details.visible = false;
				return;
			}
			if (!details.visible) {
				details.visible = true;
				paned.position = paned.get_height() / 2;
			}
```

#### Replace with

```vala
		 * @param details lower details pane
		 */
		private async void show_issue(
			Gtk.MultiSelection selection,
			Output output,
			Gtk.Box details
		) {
			var epoch = ++this.resolve_epoch;
			this.resolve.visible = false;
			this.resolve.set_menu_model(null);
			var picked = selection.get_selection();
			if (picked.get_size() != 1) {
				output.store.clear();
				details.visible = false;
#if ANDROID
				var hidden = (Gtk.Separator) ((Gtk.Box) this.split).get_first_child().get_next_sibling();
				hidden.visible = false;
				this.overlay.height_request = -1;
				this.overlay.vexpand = true;
#endif
				return;
			}
			if (!details.visible) {
				details.visible = true;
#if ANDROID
				var shown = (Gtk.Separator) ((Gtk.Box) this.split).get_first_child().get_next_sibling();
				shown.visible = true;
				this.overlay.vexpand = false;
				this.overlay.height_request = 160;
#else
				var paned = (Gtk.Paned) this.split;
				paned.position = paned.get_height() / 2;
#endif
			}
```

#### ✔️ Phase 4 — Unknown issues count as warnings

- `fill` also increments the warnings total when `current_state` is `UNKNOWN`.
- The issue row stays labelled Unknown.
- The Warnings tile is the one that changes color.

#### ✔️ Phase 5 — Edit is a pencil

- The issue-pane button uses `document-edit-symbolic`.
- The tooltip is Edit.
- The label goes away.
- The monitors grid already uses that icon for its edit column.

##### `controller/tab/Monitoring/Issues.vala`

#### Replace with

```vala
			var edit = new Gtk.Button.from_icon_name("document-edit-symbolic") {
				tooltip_text = "Edit",
```

#### ✔️ Phase 6 — Search is a button on a narrow screen

- Monitors, the monitor asset list, and the package-machines dialog follow the machine list.
- A narrow window shows `system-search-symbolic`.
- The entry is on the next row and hidden until the button is on.
- Focus happens in that toggle, not when the page or dialog opens.
- A wide window keeps the entry in the bar.

#### ✔️ Phase 7 — Defaults are a short frequency

- One Check column shows the check name. A narrow screen adds the description on a second line. The desktop stays one line.
- The Description column goes away.
- The defaults cell is only the check interval, right aligned.
- 300 seconds is `5m`.
- 3600 seconds is `1h`.
- 86400 seconds is `1D`.
- A value that is not a whole minute stays in seconds, as `90s`.
- Timeout, retry, and attempts stay out of that cell.
- An unconfigured check shows `-`.
- Enabled is blank when the count is zero.
- The column width is about 80.

#### ✔️ Phase 7.1 — The Android menu starts collapsed

- [`controller/android/Window.vala`](../../controller/android/Window.vala) `open` builds the drawer with `show_sidebar` false.
- A cold open and a company switch both call `open`, so both start collapsed.
- The menu button still opens the drawer.
- Choosing a place still hides it.

#### Phase 7.2 — A warm open shows the keyboard

- Minimizing the Android app and opening it again can show the keyboard.
- No entry on the page is focused.
- The step that makes this happen is not known yet.
- This waits until it can be reproduced on the emulator at home.
- The phone has the distribution build, so that install is not the debug target.
- Do not guess a focus call until it can be reproduced.

#### Phase 8 — Moved

- The header close is 2026-12-16-CLOSED-monitor-editor-header-close.md.
- It is not a phase of this report.

#### Phase 9 — Moved

- The package-machines dialog is 2026-12-16-ISSUE-package-machines-dialog.md.
- It is not a phase of this report.

#### Phase 10 — Windows category buttons

- A checked category button does not use `@theme_selected_bg_color`.
- System is orange, Keep is `#2ec27e`, Unknown is dark grey, and Bad is `#c01c28`.
- The label on the checked button stays white.
- [`controller/tab/Asset/Programs.vala`](../../controller/tab/Asset/Programs.vala) does not show Versions differ.
- The Debian and RPM lists keep that check.
- The flag colors on the grid rows stay as they are.

#### Phase 11 — The current controller is a circle

- The current controller's kind cell is a circle with the letter centered.
- The letter is C or A.
- The circle uses the existing green `#2ec27e` and white text.
- This is the same on the desktop and on Android.
- Other rows keep the word on a wide window and the letter on a narrow window, with no green fill.

#### Phase 12 — The registration title

- While the place is Agent / Controller registration, the content title starts with `Argus RM`.
- Other places stay `Argus RM Controller`.
- Both window classes set that title.

##### `controller/android/Window.vala`

The registration branch of `tabs.chosen`.

#### Replace with

```vala
				this.content_title_label.label = "Argus RM - " + title;
```

The other branch stays `Argus RM Controller - `.

#### Phase 13 — The open company row holds the name

- The open company expander starts expanded.
- The name entry and Save are rows inside it, above Deregister and disconnect.
- The Connected company group goes away.
- Save still writes `hostname` the way it does now.

#### Phase 14 — About links to the Play Store

- The GitHub website stays.
- `add_link` adds Play Store.
- The address is `https://play.google.com/store/apps/details?id=org.roojs.argusrm_controller`.

##### `controller/About.vala`

After the dialog is built.

#### Add

```vala
				about.add_link("Play Store",
					"https://play.google.com/store/apps/details?id=org.roojs.argusrm_controller");
```

#### Phase 15 — The scripts empty icon

- The empty status page uses `text-x-generic-symbolic`.
- `text-x-script-symbolic` is not in the Android icon theme, so the page draws a broken image when `bin/` has no files`.
- An empty library is still an empty library.



### LLM

- 🚫 Do not copy a phase into the tree unless the user explicitly says to apply that proposal. Phase 3 was copied in without that. The field was then changed to `Gtk.Widget`, and the proposal fences were rewritten to match, which the user did not see happening. The widget version stays. Later phases stay proposals until they say apply.
- ✔️ 2026-12-16: Phases 1 and 2 are applied. Updates opens Assets on Software. The machine name cell is the expander with jigsaw for LXC or virtual machine and `computer_name` only. The narrow list is that name plus S/W and OS.
- ✔️ 2026-12-17: User confirmed kind is icon-only on Machines (no `LXC` / `virtual machine` text prefix). `TreeMachine` updated.
- ✔️ 2026-12-16: Phase 3 is applied. Active Issues drops the paned on Android because the handle is buggy. `split` is a `Gtk.Widget`. The list stays 160 px. The desktop paned stays. A smaller drag handle in GTK is later work.
- ℹ️ 2026-12-16 Android review. The user asked for a bug report of the easy wins. The larger items stay in User reported and are not phases.
- ⏳ Later: long-press multi-select on monitors and active issues, hide the lower pane while it is on, and let Update use that selection.
- ⏳ Later: editing one machine's monitor shows its colored circle and the output summary under the menu.
- ⏳ Later: a long press on Windows software opens a dialog with details and the machines it is installed on. The user called that its own piece of work.
- ℹ️ Company names. Save in [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) writes `hostname` on the client server row. Whether an Android update replaces that database was not checked. Phase 13 only moves the fields.
- ℹ️ The machine tree and kind columns landed with `2026-12-15-FEATURE-asset-lxc-and-vm-host.md`. Phase 2 folds them into the computer name.
- 🚫 2026-12-17: Phase 2.1–2.2 were applied without an explicit apply request (SQL helper on `SystemInfo`, generic `tree-text` box). Reverted. Proposals live under Phase 2 until you say to apply.
- ℹ️ Phase 2.1 **tree-machine**: [`2026-12-17-CLOSED-column-renderer-registration.md`](done/2026-12-17-CLOSED-column-renderer-registration.md) (✔️). Do not add LXC logic to generic `tree-text` in `Base`.
- ✔️ 2026-12-16: Phase 4 is applied. `fill` counts `UNKNOWN` on the Warnings tile. The issue row stays labelled Unknown. No separate tile.
- ✔️ 2026-12-16: Phase 5 is applied. The issue-pane Edit button is `document-edit-symbolic` with the tooltip Edit.
- ✔️ 2026-12-16: Phase 6 is applied. Monitors, the monitor asset list, and the package-machines dialog use `is_narrow`. The search entry stays hidden until the button is on.
- ✔️ 2026-12-16: Phase 7 is applied. The monitors Check cell shows the name and the description. Defaults show 5m, 1h, 1D, or 90s, in a 48-wide column.
- ℹ️ The Warnings tile still opens the warning filter, and that filter hides Unknown rows.
- ℹ️ `Adw.AboutDialog.add_link` is the second link, so the website stays.
- ℹ️ 2026-12-16: Phase 7.2 waits for a warm-open repro on the emulator at home. The phone has the distribution build.
- ℹ️ 2026-12-16: The header close moved to 2026-12-16-CLOSED-monitor-editor-header-close.md. The standard control is the window-controls close image, the circular grey cross.
- ℹ️ 2026-12-16: Phase 9 moved to 2026-12-16-ISSUE-package-machines-dialog.md.
