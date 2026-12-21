# The Android review's small layout mistakes

**Status:** ⏳

Continuation of [`done/2026-12-16-CLOSED-android-review-easy-wins.md`](done/2026-12-16-CLOSED-android-review-easy-wins.md). **Proposal fences and codebase notes for phases 1–16 live in that closed report** (and in linked spin-out reports). This file is the review checklist only.

In **Proposed fix**, each phase uses **Wrong** (what you see or what breaks today) and **Desired** (what should be true). **✔️** phases list **Desired** only — that work is already in the tree.

**Narrow vs Android build**

- You reviewed on the phone app, so **User reported** still says **Android**. For implementation, **layout and columns mean `window.is_narrow`** (under ~600 application pixels), same rule as [`2026-12-18-ISSUE-assets-software-windows-categories-and-status.md`](2026-12-18-ISSUE-assets-software-windows-categories-and-status.md) — not `#if ANDROID`.
- A narrow desktop window should get the same layout as a phone; a wide Android tablet should keep wide layout (except where a phase is tagged **Android build**).
- **Android build** (`#if ANDROID`) only when the fix is genuinely mobile-only: drawer defaults, Play Store About link, missing Android icon theme, mobile IME/chrome, Take Control on the controller APK.

### User decisions required

None.

### User reported

Light split so wrong vs intent is obvious. Wording is still your review notes, not agent analysis.

**Still open from the closed report**

**Wrong**

- 🔷 Container expanders show the text **LXC web** instead of jigsaw + **web**.
- 🔷 The scripts page shows a broken icon when the library is empty.
- 🔷 While the link is down, **Could not list machines** modals keep stacking even though the dashboard already shows Offline / Reconnecting.
- 🔷 On narrow layout while Offline / Reconnecting, the dashboard still shows the main tile buttons and the place links below **Switch company**.

**Desired**

- 🔷 Container expanders show jigsaw and **web** (no **LXC web** text).
- 🔷 Machine names in monitoring match Assets (**parent · jigsaw · container** for LXC guests).
- 🔷 Offline / Reconnecting on the dashboard is enough; no repeated list-error modals for the same outage.
- 🔷 On narrow layout while Offline / Reconnecting, hide everything below **Switch company** (tile grid and place links); keep **Switch company** and the reconnect control.

**2026-12-23 — Phone review (homepage through monitoring)** — wording says Android; layout items below map to **`is_narrow`** in **Proposed fix**

**Wrong**

- 🔷 On the phone homepage, Critical Issues and Warnings tiles are too tall and push the rest of the dashboard down (three rows of tiles).
- 🔷 Assets → Machines still has a status filter on the phone layout.
- 🔷 The LXC jigsaw icon is missing in the machine list on the phone layout.
- 🔷 The narrow machine list is computer name, S/W, and OS status circles only; the OS circle spans the whole cell and does not help.
- 🔷 Debian OS version text is still wrong (may already be logged elsewhere).
- 🔷 Machine detail does not show the orange OS status circle beside a label when the list does (Windows example).
- 🔷 Take Control’s icon is broken on the Android controller build.
- 🔷 Selected software category buttons are white text on white (e.g. WeChat → Bad).
- 🔷 Enable all and Disable all on Monitors fire on single tap.
- 🔷 Microsoft + Status on software shows no machines when you expect installs listed.
- 🔷 Machine monitors split on phone is roughly 30/70 list vs detail.
- 🔷 Edit Monitors forces horizontal scroll because the Check column is too wide.
- 🔷 Focusing Monitors search shifts the whole app up and scrolls the header off screen.

**Desired**

- 🔷 Squash Critical Issues and Warnings into two half-height boxes in the same combined square as today; dashboard is **two** tile rows; other dashboard tiles unchanged for now.
- 🔷 Remove the Machines status filter on narrow layout.
- 🔷 Add a text column for OS name and version on narrow layout (e.g. Debian 12, Windows 11).
- 🔷 On the Android build, hide **Groups**; show **Users** only for now.
- 🔷 Windows fleet software on narrow layout: flag and application name only, like Machines; long-press opens edit; no row edit icon.
- 🔷 Long-press software edit opens **Details** (full fields, like machine detail) then **Machines** (where installed).
- 🔷 On narrow machine monitors: no **Status** column header; narrower status glyph; check name visible; ellipsize status output.
- 🔷 List vs detail split nearer **50/50** or **60/40**.
- 🔷 Enable all / Disable all are long-press when `is_narrow` only.
- 🔷 With search toggled on, only content height shrinks when the keyboard opens; header and window chrome stay fixed.

### Success scenario

Plain **desired** outcomes for **⏳** phases only. Applied phases: closed report **Success scenario**.

- When `is_narrow`, dashboard: Critical and Warnings are half-height in one tile footprint; two tile rows total.
- When `is_narrow` and the management link is down, dashboard hides tile grid and place links below **Switch company**; reconnect control remains.
- When `is_narrow`, Machines: no status filter; jigsaw for LXC; OS name/version column (`operating_system`); detail shows OS circle + label.
- **Android build:** Take Control icon draws.
- When `is_narrow`, fleet software: readable category selection; flag + name columns; long-press edit with Details and Machines tabs; Microsoft + Status lists expected machines.
- When `is_narrow`, machine monitors: ~50/50 or 60/40 split; column layout as in **Desired** above; Edit Monitors fits without horizontal scroll; Enable/Disable all on long-press; search + IME does not scroll chrome away.
- **Android build:** empty scripts page uses an icon that draws.
- No **Could not list machines** spam while Offline / Reconnecting / dialing.

### Current behavior

Wrong-state summary for **⏳** work only. Session detail and closed baseline: [`done/2026-12-16-CLOSED-android-review-easy-wins.md`](done/2026-12-16-CLOSED-android-review-easy-wins.md) **Current behavior** / **Codebase observed behavior**.

- Narrow-layout tiles and Machines/software/monitoring issues match **User reported → Wrong** until fixed.
- Phase 2.2 monitoring labels: **Desired** for LXC-style names is in tree at **0.1.158**; narrow Machines list issues in Phase 2.3 are separate.

### Proposed fix

**Read ⏳ only** unless checking a regression. **Wrong** / **Desired** under each phase.

| Review | Phases |
| ------ | ------ |
| ✔️ Dashboard | **17** |
| ✔️ Assets | **2.3**, **2.4** |
| ⏳ Assets | **10.1** |
| ⏳ Monitoring | **3.1**, **6.1** |
| ⏳ About / connection | **14**, **15** |

---

### Group — Dashboard

#### ✔️ Phase 1 — Updates opens Software

**Desired**

- Updates tile opens Assets on the **software** stack page.
- Distributables tile still opens Distributables.

- ℹ️ Closed report — Phase 1.

#### ✔️ Phase 17 — Narrow dashboard tiles and offline chrome

**Wrong**

- When `is_narrow`, Critical Issues and Warnings are full-height tiles; dashboard uses three tile rows.
- When `is_narrow` and the session is down or dialing, [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) still shows the tile `FlowBox` and the `places` links below **Switch company**.

**Desired**

- When `is_narrow`, Critical and Warnings are two half-height tiles in the footprint of one full tile today; dashboard uses two tile rows; Updates, Assets, and other tiles stay as they are.
- When `is_narrow` and `!connected` (Offline, **Reconnect**, or **Reconnecting...**), hide everything on the dashboard below **Switch company** except the reconnect button — tile grid first, then all place links.
- Logo, company name, sample hint, and **Switch company** stay visible; tiles and links return when the link is up again.
- Wide layout (`!is_narrow`) keeps today’s full dashboard whether connected or not.

---

### Group — Assets (Machines and machine detail)

#### ✔️ Phase 2 — Computer name carries tree and kind

**Desired**

- No Tree or Kind columns; expander on computer name; narrow list is name, S/W, OS status.

- ℹ️ Closed report — Phase 2.

##### ✔️ Phase 2.1 — `tree-machine` on Machines grid

- ℹ️ [`done/2026-12-17-CLOSED-column-renderer-registration.md`](done/2026-12-17-CLOSED-column-renderer-registration.md).

##### ✔️ Phase 2.2 — Monitoring machine label on the wire

**Desired**

- Monitoring rows use the same machine label rules as Assets (`view_name` / `view_machine`, **0.1.158**).

- ℹ️ Closed report — Phase 2.2; [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md).

#### ✔️ Phase 2.3 — Narrow Machines list and detail (reopened 2026-12-23)

**Wrong**

- When `is_narrow`, status filter is still on Assets → Machines.
- **Android build:** LXC jigsaw does not show in the machine list (`is_narrow` is separate).
- Narrow column file has no OS name/version text; OS status circle dominates the cell.
- Machine detail omits the OS status circle + explanatory label beside it.
- **Android build:** Take Control icon does not draw.

**Desired**

- When `is_narrow`, no status filter on Machines.
- **Android build:** LXC jigsaw visible in the list (`application-x-addon-symbolic` in `/argusrm/icons`).
- When `is_narrow`, OS name/version in a text column (`system_info.narrow.csv` or equivalent).
- Machine detail shows OS status circle beside an explanatory label (e.g. orange on Windows).
- **Android build:** Take Control icon draws (if regression, see [`done/2026-12-03-CLOSED-android-take-control-rdp.md`](done/2026-12-03-CLOSED-android-take-control-rdp.md)).

**Applied**

- ✔️ No Status filter when `is_narrow`.
- ✔️ `name` (`os_version.name`) in `system_info.narrow.csv` after `os-status` — wired on `SystemInfo.list(join=true)` ([`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala)).
- ✔️ LXC jigsaw (**Android build**).
- ✔️ OS status on Machine **General** under **OS version**.
- ✔️ Take Control icon bundled (**Android build**; confirm on device).

**Osquery `os_version` columns** (agent sync → [`shared/OSQuery/OsVersion.vala`](../../shared/OSQuery/OsVersion.vala))

| Column | Demo Debian | Demo Windows |
| --- | --- | --- |
| `name` | Debian GNU/Linux | Microsoft Windows 11 Pro |
| `version` | 12 | 24H2 |
| `major` | 12 | 10 |
| `minor` | 0 | 0 |
| `patch` | 0 | 0 |
| `build` | | 26200 |
| `platform` | debian | windows |
| `platform_like` | debian | windows |
| `codename` | bookworm | 24H2 |
| `arch` | x86_64 | x86_64 |

**Machines list (`SystemInfo.list` join) — CSV property on the row**

| CSV property in [`system_info.csv`](../../controller/resources/columns/system_info.csv) | From osquery `os_version`? | On row today? |
| --- | --- | --- |
| `name` | yes | yes (narrow column uses this) |
| `version` | yes | **no** |
| `major` | yes | yes |
| `minor` | yes | yes |
| `patch` | yes | yes |
| `build` | yes | yes |
| `platform` | yes | yes |
| `platform-like` | yes | yes |
| `codename` | yes | yes |
| `arch` | yes | yes |
| `operating-system` | uses `name` + `version` | yes — **server-generated** in `SystemInfo.list` join SQL, not an osquery column |

- Osquery **`system_info`** table has host/CPU/hardware fields only ([`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala)); no OS name or version there.
**Narrow column `name` — demo cell text**

| |
| --- |
| Debian GNU/Linux |
| Microsoft Windows 11 Pro |

#### ✔️ Phase 2.4 — Assets tabs: Users only (reopened 2026-12-23)

**Desired**

- When `is_narrow`, **Groups** hidden; **Users** shown.

**Applied**

- ✔️ [`controller/tab/Asset/Machine/Users.vala`](../../controller/tab/Asset/Machine/Users.vala) omits the groups list and `Groups.list` when `window.is_narrow`. Wide layout shows Groups beside Users on every build.

---

### Group — Assets (Software and categories)

#### Phase 10 — Moved

- [`docs/bugs/2026-12-18-ISSUE-assets-software-windows-categories-and-status.md`](2026-12-18-ISSUE-assets-software-windows-categories-and-status.md).

#### ⏳ Phase 10.1 — Narrow software fleet and categories (reopened 2026-12-23)

**Wrong**

- When `is_narrow`, selected category footer toggles can be white-on-white.
- When `is_narrow`, fleet grid shows extra columns and/or a row edit icon.
- Long-press edit does not match the Details + Machines tab pattern.
- Microsoft + Status yields an empty machine list when installs exist (investigate at all widths if needed).

**Desired**

- When `is_narrow`, selected category uses readable colours (confirm Phase 10 / Windows report on device if unsure).
- When `is_narrow`, fleet list: flag and application name only, like Machines.
- When `is_narrow`, long-press opens edit with **Details** then **Machines**; no row edit icon.
- Microsoft + Status lists machines that have the package installed.

**Observed**

- [`controller/widget/CategoryBar.vala`](../../controller/widget/CategoryBar.vala) adds plain `Adw.Toggle` objects. `Adw.Toggle` is a `GLib.Object`, so it cannot take a CSS class.
- Desktop libadwaita 1.7 ToggleGroup children are hidden separator, toggle, separator, toggle, … so [`controller/resources/style.css`](../../controller/resources/style.css) `toggle:nth-child(2|4|6|8)` hits System, Keep, Unknown, Bad.
- Android pixie libadwaita is 1.10. If that tree has no leading hidden separator, those nth-child rules miss, and the global `toggle-group > toggle:checked` rule paints theme selected colours.
- [`controller/resources/columns/programs.narrow.csv`](../../controller/resources/columns/programs.narrow.csv) still lists Publisher, Installed, and Status. [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `fit_columns` keeps core Flag and Name, then adds any other ON column that fits.
- Debian and RPM fleet lists have no narrow CSV, so a narrow window still loads the wide columns.
- Long-press on the fleet grids opens [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) with the machine list only.
- Fleet `Programs.list` groups by `source` and `name`, and the Windows list includes `appx`, `service`, and `chocolatey`. Search **Microsoft** matches those publishers and names.
- [`server/SQV/PackageMachine.vala`](../../server/SQV/PackageMachine.vala) `machines` for `kind` `programs` adds `source = 'programs'`. A Store app or other non-`programs` row then returns no machines. Demo [`controller/Demo/Rows.vala`](../../controller/Demo/Rows.vala) does not apply that source filter.

**Proposed fix**

- Paint category toggles from classes on the ToggleGroup `toggle` widgets, not from nth-child.
- Narrow Windows fleet CSV is Flag and Name. Narrow Debian and RPM CSVs are Name. Drop the Status edit column on those narrow files.
- When `is_narrow`, PackageMachines opens on **Details** (row fields) then **Machines** (the current list). Wide layout stays the Status machine list.
- `PackageMachine.machines` takes `name`, `kind`, and `source`. Windows Status filters that source. Debian and RPM send an empty source.

##### `controller/widget/CategoryBar.vala`

After the four toggles are added, **add**:

```vala
			this.categories.map.connect(() => {
				string[] paint = {
					"category-system", "category-keep", "category-unknown", "category-bad"
				};
				var n = 0;
				var child = this.categories.get_first_child();
				while (child != null && n < paint.length) {
					if (child.get_css_name() == "toggle") {
						child.add_css_class(paint[n]);
						n++;
					}
					child = child.get_next_sibling();
				}
			});
```

##### `controller/resources/style.css`

#### Replace

```css
.category-bar toggle-group > toggle:nth-child(2):checked,
.category-bar toggle-group > toggle:nth-child(2):checked:hover,
.category-bar toggle-group > toggle:nth-child(2):checked:active,
.category-bar toggle-group > toggle:nth-child(2):checked.keyboard-activating {
	background-color: #e66100;
	background-image: none;
	color: #ffffff;
}

.category-bar toggle-group > toggle:nth-child(4):checked,
.category-bar toggle-group > toggle:nth-child(4):checked:hover,
.category-bar toggle-group > toggle:nth-child(4):checked:active,
.category-bar toggle-group > toggle:nth-child(4):checked.keyboard-activating {
	background-color: #2ec27e;
	background-image: none;
	color: #ffffff;
}

.category-bar toggle-group > toggle:nth-child(6):checked,
.category-bar toggle-group > toggle:nth-child(6):checked:hover,
.category-bar toggle-group > toggle:nth-child(6):checked:active,
.category-bar toggle-group > toggle:nth-child(6):checked.keyboard-activating {
	background-color: #5e5c64;
	background-image: none;
	color: #ffffff;
}

.category-bar toggle-group > toggle:nth-child(8):checked,
.category-bar toggle-group > toggle:nth-child(8):checked:hover,
.category-bar toggle-group > toggle:nth-child(8):checked:active,
.category-bar toggle-group > toggle:nth-child(8):checked.keyboard-activating {
	background-color: #c01c28;
	background-image: none;
	color: #ffffff;
}
```

#### With

```css
.category-bar toggle-group > toggle.category-system:checked,
.category-bar toggle-group > toggle.category-system:checked:hover,
.category-bar toggle-group > toggle.category-system:checked:active,
.category-bar toggle-group > toggle.category-system:checked.keyboard-activating {
	background-color: #e66100;
	background-image: none;
	color: #ffffff;
}

.category-bar toggle-group > toggle.category-keep:checked,
.category-bar toggle-group > toggle.category-keep:checked:hover,
.category-bar toggle-group > toggle.category-keep:checked:active,
.category-bar toggle-group > toggle.category-keep:checked.keyboard-activating {
	background-color: #2ec27e;
	background-image: none;
	color: #ffffff;
}

.category-bar toggle-group > toggle.category-unknown:checked,
.category-bar toggle-group > toggle.category-unknown:checked:hover,
.category-bar toggle-group > toggle.category-unknown:checked:active,
.category-bar toggle-group > toggle.category-unknown:checked.keyboard-activating {
	background-color: #5e5c64;
	background-image: none;
	color: #ffffff;
}

.category-bar toggle-group > toggle.category-bad:checked,
.category-bar toggle-group > toggle.category-bad:checked:hover,
.category-bar toggle-group > toggle.category-bad:checked:active,
.category-bar toggle-group > toggle.category-bad:checked.keyboard-activating {
	background-color: #c01c28;
	background-image: none;
	color: #ffffff;
}
```

##### Narrow column files

[`controller/resources/columns/programs.narrow.csv`](../../controller/resources/columns/programs.narrow.csv):

```text
Column header | Database name [JSON] | Visible | Width | Format | Sort

Flag,rating,ON,40,rating,ON
Name,view-name,ON,180,text,ON
```

Add [`controller/resources/columns/deb_packages.narrow.csv`](../../controller/resources/columns/deb_packages.narrow.csv) and [`controller/resources/columns/rpm_packages.narrow.csv`](../../controller/resources/columns/rpm_packages.narrow.csv) with a Name column only. Pack both in [`controller/resources/argusrm.gresource.xml`](../../controller/resources/argusrm.gresource.xml).

When `window.is_narrow`, [`controller/tab/Asset/DebPackages.vala`](../../controller/tab/Asset/DebPackages.vala) and [`controller/tab/Asset/RpmPackages.vala`](../../controller/tab/Asset/RpmPackages.vala) set `core_columns` to `{ "name" }`.

##### `PackageMachine.machines` source

- Arguments become `sss`: name, kind, source.
- Windows Status uses `programs.source` from the fleet row.
- Debian and RPM pass `""`.
- Update [`docs/rpc-commands.md`](../../docs/rpc-commands.md) and [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md). An older controller still sends `ss`; this controller and server move together.

##### Narrow Details + Machines

- When `is_narrow`, [`controller/dialog/PackageMachines.vala`](../../controller/dialog/PackageMachines.vala) shows **Details** then **Machines**.
- Details lists the opened row fields. Machines keeps the current machine grid, search, Upgrade all, and Remove all.
- Open starts on Details.
- Call sites pass the fleet or machine row so Details and `source` are known.
- Wide layout stays the machine list titled **Status**.

---

### Group — Monitoring (issues, monitors, defaults, search)

#### ✔️ Phase 3 — Active Issues pane on Android build

**Desired**

- **`#if ANDROID`:** Active Issues uses a vertical box, fixed list height when selected (wide Android tablet keeps paned — not `is_narrow`).

- ℹ️ Closed report — Phase 3. **Exception:** shipped as Android build, not narrow-width test.

#### ✔️ Phase 4 — Unknown issues count as warnings

**Desired**

- Dashboard **Warnings** count includes `UNKNOWN`; issue row label stays Unknown.

- ℹ️ Closed report — Phase 4.

#### ✔️ Phase 5 — Edit is a pencil

**Desired**

- Issue pane edit control is `document-edit-symbolic` with tooltip **Edit**.

- ℹ️ Closed report — Phase 5.

#### ✔️ Phase 6 — Search is a button when narrow

**Desired**

- On narrow width, Monitors-related search is behind a toggle; keyboard does not open with the page.

- ℹ️ Closed report — Phase 6.

#### ✔️ Phase 7 — Defaults are a short frequency

**Desired**

- One Check column; defaults show short intervals; Enabled blank when count is zero.

- ℹ️ Closed report — Phase 7.

#### ✔️ Phase 7.1 — Drawer starts collapsed (**Android build**)

**Desired**

- **Android build:** cold open and company switch start with drawer collapsed; menu button still opens it.

- ℹ️ Closed report — Phase 7.1.

#### ✔️ Phase 7.2 — Warm open keyboard

**Desired**

- Warm resume does not show keyboard with nothing focused (closed on distro build; reopen if regresses).

- ℹ️ Closed report — Phase 7.2.

#### ⏳ Phase 3.1 — Narrow machine monitors layout (reopened 2026-12-23)

**Wrong**

- When `is_narrow`, machine monitors list/detail split is ~30/70.
- When `is_narrow`, Status column header and glyph width waste space; status text layout is awkward.
- When `is_narrow`, Edit Monitors Check column forces horizontal scroll.
- When `is_narrow`, Enable all and Disable all activate on single tap.

**Desired**

- When `is_narrow`, split ~50/50 or 60/40 (separate from ✔️ Phase 3 Active Issues pane, which is `#if ANDROID`).
- When `is_narrow`, no **Status** header; narrower status glyph; check name visible; ellipsize status output.
- When `is_narrow`, Edit Monitors fits without horizontal scroll.
- When `is_narrow`, Enable all and Disable all on long-press only.

#### ⏳ Phase 6.1 — Monitors search and IME chrome when `is_narrow` (reopened 2026-12-23)

**Wrong**

- When `is_narrow`, focusing search after the Phase 6 toggle moves the whole app up and scrolls the header off screen (often seen on Android; fix by narrow layout, not only `#if ANDROID`).

**Desired**

- When `is_narrow`, header and window chrome stay fixed; only the content area gives height to the IME.

#### Moved — Phases 8–9, 11–12

- Phase 8 — [`done/2026-12-16-CLOSED-monitor-editor-header-close.md`](done/2026-12-16-CLOSED-monitor-editor-header-close.md)
- Phase 9 — [`done/2026-12-16-CLOSED-package-machines-dialog.md`](done/2026-12-16-CLOSED-package-machines-dialog.md)
- Phase 11 — [`done/2026-12-19-CLOSED-android-agent-controller-registration-layout.md`](done/2026-12-19-CLOSED-android-agent-controller-registration-layout.md)
- Phase 12 — [`done/2026-12-19-CLOSED-switch-company-open-company-row.md`](done/2026-12-19-CLOSED-switch-company-open-company-row.md)

---

### Group — About, scripts, and connection UX

#### ✔️ Phase 13 — About Play Store link

**Desired**

- About shows website and Play Store listing link.

- ℹ️ Closed report — Phase 13.

#### ⏳ Phase 14 — Scripts empty icon (**Android build**)

**Wrong**

- **Android build:** empty scripts page uses `text-x-script-symbolic`, which the Android icon theme does not ship; icon is broken.

**Desired**

- **Android build:** empty scripts page uses `text-x-generic-symbolic` (or another icon that draws).

#### ⏳ Phase 15 — No list-error spam while offline

**Wrong**

- List loads keep raising **Could not list machines** while the session is already down or reconnecting.

**Desired**

- While disconnected or dialing, the dashboard Offline / Reconnecting state is enough; no stacked modals for the same episode.

- ℹ️ [`done/2026-12-13-FIXED-android-controller-drops-connection-on-task.md`](done/2026-12-13-FIXED-android-controller-drops-connection-on-task.md); closed report Phase 15 for intent detail.

#### ✔️ Phase 16 — About copy

**Desired**

- About text is a short feature list with no WIP/beta status line.

- ℹ️ Closed report — Phase 16.

### LLM

- ℹ️ 2026-12-23: **Wrong** / **Desired** labels on all agent-written phase bullets; **User reported** split the same way.
- ℹ️ **Narrow vs Android build:** default layout scope is **`window.is_narrow`**; exceptions called out (**Phase 3** applied as `#if ANDROID`, **7.1**, **13**–**14**, Take Control).
- ℹ️ Thinned report — no proposal fences here; closed archive holds detail.
- ℹ️ Reopen map: **17**, **2.3–2.4**, **10.1**, **3.1**, **6.1** (not Phase 17–28).
- ℹ️ 2026-12-21: Phase **17** is all **`is_narrow`** dashboard work — half tiles plus hide below Switch company while offline (`show_link` on shared Dashboard).
- ✔️ 2026-12-21: Phase **17** applied — [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) `refresh_layout` / `set_link_connected`; [`controller/resources/style.css`](../../controller/resources/style.css) `dashboard-tile-half`; wired from desktop and Android `show_link`.
- ✔️ Phase 2.2 shipped **0.1.158**.
- ✔️ 2026-12-21: Phase **2.4** applied — narrow Users page is the users grid only (`window.is_narrow` in [`controller/tab/Asset/Machine/Users.vala`](../../controller/tab/Asset/Machine/Users.vala)). Wide layout keeps the Groups paned on every build. The old `#if ANDROID` stack was only for showing Groups on a narrow phone.
- ℹ️ 2026-12-21: Phase **10.1** source edits are in the tree. `ninja -C build` stopped: `Error writing to build log: Permission denied`. `build/.ninja_log` is `root:root` and not writable.
- ℹ️ Desktop ToggleGroup child order was dumped on libadwaita 1.7: hidden separator, then toggles on even nth-child indexes. Android pixie is 1.10; category paint now uses classes on the `toggle` widgets.
- ℹ️ Live `/var/lib/argusrm` is not readable in this session. Microsoft Status empty list is explained by `source = 'programs'` against a fleet list that includes `appx`.