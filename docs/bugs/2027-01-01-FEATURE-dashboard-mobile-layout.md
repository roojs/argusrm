# Narrow dashboard should follow the company layout, with desktop using two columns for issues and places

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Look at changing the current dashboard to the company mockup, or something similar.
- 🔷 Ignore the top bar on the mockup. The top bar is totally wrong. Keep the existing header, Argus RM Controller - Dashboard.
- 🔷 The first row on the left is the company name with a little arrow down. That pressable control opens a popover to select another company.
- 🔷 That popover is the switch-company action. Switch company is currently a text button.
- 🔷 Under the company is the version.
- 🔷 Then the asset summary. That replaces the current blue Assets box, which we will not need.
- 🔷 A missing optional row is bulk registration active. It should appear as a box styled exactly like the mockup telemetry line.
- 🔷 The mockup telemetry line is actually a critical issue. The bulk-registration box sits above that critical-issue line, and above the critical, warning, and updates pills.
- 🔷 The bulk-registration box is visible only while bulk registration is active.
- 🔷 The next row is critical, warning, and updates as very small pills, colour coded as the current tiles, with the mockup’s slightly lighter colours.
- 🔷 Below that are the critical items, all in one box, not one box for each item.
- 🔷 Warnings sit below that if they are relevant.
- 🔷 Then Distributables, Tasks, Repositories, and Scripts. Keep the existing subtext for those.
- 🔷 Then Agents / Controllers, with subtext to add or remove agents or controllers.
- 🔷 This is the new design for the dashboard page on mobile.
- 🔷 On desktop the only difference is that critical and warnings are two columns, and the bottom actions — Distributables, Tasks, Repositories, Scripts, and Agents / Controllers — are two columns.
- 🔷 The mockup is correct. The bird goes on the right.
- 🔷 Company switching is a bottom dialog like Edit Monitor: a close cross, fixed height, scroll through the companies, tap one to open it.
- 🔷 Issue row: machine, check name without the word check, then the status output, ellipsized.
- 🔷 Individual issue rows are not tappable. Tap the whole issue area to open Manage issues.
- 🔷 Tap the warning area to open the warning filter. Tap the critical area to open the critical filter. Do not open that one error.
- 🔷 If there are more than five errors, show the first five. The pills already show how many errors there are.
- 🔷 Company picker lists saved companies and Demo Mode. Demo Mode uses a very light yellow background.
- 🔷 Add a connection stays where it is. Do not show it on this picker.
- 🔷 The demo hint still says Switch company. Leave that string alone. Do not show that hint.
- 🔷 At the bottom of the dashboard, list the registration data for this company.
- 🔷 Show the edit-company controls there, so the company name can be edited from the dashboard footer.
- 🔷 The footer also has the long hold to remove the company.
- 🔷 The time since the issue started is helpful. Show that in brackets before the ellipsized problem.
- 🔷 The remove control is Deregister and Disconnect company. It is a full-width red button at the bottom with a trash bin.
- 🔷 Demo Mode does not have that disconnect, and it does not have an edit company name.
- 🔷 Keep the Settings page until we say we are getting rid of it.
- 🔷 `watch_bulk` and `connect` do the same sort of thing. Keep one general connection method.
- 🔷 That connection method should read from the app, not take passed-in page or session snippets.
- 🔷 Issue rows should not work the line out in `fill`. The elapsed text and the dashboard line belong on the issue object.
- 🔷 Use a list view and stores for the issue rows. Do not loop over issue rows in `fill`.
- 🔷 Store and refresh the dashboard data outside the dashboard view, so opening the dashboard does not fetch.
- 🔷 Keep an SQV of the company data the dashboard needs. Load it in one request when it is dirty.
- 🔷 The UI feeds off that stored data. Nested arrays in that object also need to be monitored.
- 🔷 The company navigation mockup is how company switching works.
- 🔷 A left arrow on the company name opens that company menu.
- 🔷 A pencil icon to the right of the company name edits the company name on the dashboard.
- 🔷 The company-name edit is no longer at the bottom of the dashboard.
- 🔷 Put an ASCII mockup of that layout in this plan.
- 🔷 Write up Add company as a new report.
- 🔷 The dashboard company menu shows an arrow for Add company.
- 🔷 Do not wire that arrow to do anything until that step is implemented.

### Success scenario

- The header stays `Argus RM Controller - Dashboard`. The mockup back-title bar is unused.
- Narrow dashboard, top to bottom:
  - A left arrow, the company name, and a pencil on the left. The bird mark sits on the right.
  - Version.
  - Asset summary, for example `11 Assets (8 Debian, 3 Windows)`.
  - Bulk registration active, only while that desk is open, styled like a critical-issue row.
  - Small pills for Critical, Warning, and Updates, colour coded, lighter than the current solid tiles.
  - One box of critical items, at most five rows. Rows are not tappable. A tap on the box opens Monitoring with the critical filter.
  - One box of warnings, only when warnings exist, at most five rows. A tap on the box opens Monitoring with the warning filter.
  - Distributables, Tasks, Repositories, Scripts, with the current subtext.
  - Agents / Controllers, with subtext `Add or remove agents or controllers`.
  - Footer with this company’s registration addresses and a full-width red hold button `Deregister and Disconnect company` with a trash icon.
- Each issue row is `view_machine`, then `view_check_label`, then the elapsed time in brackets, then `view_status_output`, ellipsized.
- Demo Mode hides the pencil and the deregister button.
- The demo hint is not shown. `Server.hint` stays unchanged.
- The left arrow opens the left company menu from [`docs/mockups/company navigation on left menu.webp`](../mockups/company%20navigation%20on%20left%20menu.webp). The list scrolls. Saved companies and Demo Mode are listed. Demo Mode has a very light yellow background. Tapping a company opens it.
- The left company menu ends with `Add company` and a right arrow. Tapping that row does nothing until [`docs/bugs/2027-01-01-FEATURE-add-company.md`](2027-01-01-FEATURE-add-company.md) is implemented.
- The pencil edits the company name on the dashboard.
- Settings stays as it is.
- The large centred logo, the blue Assets tile, the Updates tile, the Critical issues tile, the Warnings tile, the bulk square, and the Switch company text button are gone on this layout.
- Desktop uses the same page. Critical and warnings sit in two columns. The five place links sit in two columns.
- Reconnect still appears at the top after give-up.
- Opening the dashboard paints from the company dashboard store. It does not start the dashboard fetch.
- The store loads one `Dashboard.load` reply when the company session is up and the store is dirty.
- Nested platform and issue arrays on that store update the list views when a later load replaces them.
- Bulk visibility still follows the registration page.

### Current behavior

- What you said
  - Change the dashboard to the company mockup, or something similar.
  - Keep the existing header. Ignore the mockup top bar.
  - Company name with a down arrow opens company switching.
  - The company navigation mockup is how company switching works.
  - A left arrow on the company name opens that company menu.
  - A pencil to the right of the company name edits the name on the dashboard.
  - The company-name edit is no longer at the bottom.
  - Put an ASCII mockup of that layout in this plan.
  - Write up Add company as a new report.
  - Show an arrow for Add company on the dashboard company menu.
  - Leave that arrow unwired until that step is implemented.
  - Version sits under the company. Asset summary replaces the blue Assets box.
  - Bulk registration active is an optional box styled like the mockup telemetry line, above the critical items.
  - Critical, warning, and updates become small colour-coded pills.
  - Critical items share one box. Warnings sit below if relevant.
  - Keep Distributables, Tasks, Repositories, and Scripts with the current subtext.
  - Add Agents / Controllers with the add-or-remove subtext.
  - This is the mobile dashboard.
  - Desktop only differs by two columns for critical and warnings, and two columns for the bottom actions.
  - The bird goes on the right, as on the mockup.
  - Company switching is a bottom dialog like Edit Monitor, with a close cross, fixed height, scrolling list, and tap to open.
  - Issue rows show machine, check name without check, elapsed time in brackets, and ellipsized status output.
  - Tap the whole critical or warning area, not one row. Those taps open the matching Monitoring filter.
  - Show the first five issues. The pills already show the counts.
  - Company picker includes Demo Mode with a very light yellow background. Add a connection stays off that list.
  - Do not show the demo hint, because it still says Switch company.
  - Dashboard footer lists this company’s registration data, edits the company name, and hold-deregisters the company.
  - The hold control is a full-width red `Deregister and Disconnect company` button with a trash bin.
  - Demo Mode has no disconnect and no company-name edit on that footer.
  - Keep Settings until we say to remove it.
  - Replace `watch_bulk` and `connect` with one connection method that reads from the app.
  - Put the issue-row text on the issue object, not in nested `fill` code.
  - Use a list view and stores for the issue rows. Do not loop over issue rows.
  - Store and refresh dashboard data outside the dashboard view.
  - One SQV request when dirty. The UI reads that store. Nested arrays are monitored too.
- Tool calls
  - Read [`docs/mockups/company daskboard.webp`](../mockups/company%20daskboard.webp).
  - Read [`docs/mockups/company navigation on left menu.webp`](../mockups/company%20navigation%20on%20left%20menu.webp).
  - Read [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala).
  - Read [`controller/resources/style.css`](../../controller/resources/style.css) dashboard rules.
  - Read [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) company list, name edit, and hold remove.
  - Read [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) for the bottom dialog and close cross.
  - Read the `elapsed` renderer in [`controller/tab/Base.vala`](../../controller/tab/Base.vala).
- Observable outcome
  - The live dashboard is still the logo, centred company, Switch company link, square tiles, and centred place links.
  - Company edit, registration addresses, and hold remove currently live on Settings.
  - No product code was changed in this session.

### Codebase observed behavior

- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) builds one centred page for desktop and Android.
  - Large logo `org.roojs.ArgusController` at 96px, then `company_name`, then the demo hint expander, then a Switch company button that opens Settings.

```vala
			switch_company.clicked.connect(() => {
				this.window.tabs.select_key("settings");
			});
```

  - `fill` writes company and hello version into one label.

```vala
			if (company != "" && live != null && live.hello != null &&
				live.hello.version != null && live.hello.version != "") {
				company = company + " - " + live.hello.version;
			}
```

  - Four square tiles: Assets (blue, count plus platform lines), Updates, Critical issues, Warnings.
  - Narrow windows stack Critical issues and Warnings inside one 148px pair.
  - While bulk registration is open, a warm square sits first and shows the waiting count.
  - Place links are Distributables, Tasks, Repositories, Scripts, then `Add or remove agents or controllers` with no separate title.
- [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `hint` is set only for the sample company. The text still names Switch company.

```vala
				return "This is a demonstration of what the data looks like. " +
					"You can use Switch company to set up a connection to a real Argus RM server.";
```

- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) `view_check_label` prefers the description, otherwise drops a `check_` prefix. `view_issue_since_ts` is the Duration stamp. There is no dashboard line property.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `elapsed` shows `12s`, `5m`, `1h 12m`, or `2d 3h` from that stamp.
- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) `watch_bulk` takes the registration page. `connect` takes the session. [`controller/Window.vala`](../../controller/Window.vala) and [`controller/android/Window.vala`](../../controller/android/Window.vala) call both.
- [`controller/resources/style.css`](../../controller/resources/style.css) paints solid tiles: assets `#1c71d8`, hot `#c01c28`, warm `#f5c211`, zero `#9a9a9a`.
- [`controller/Window.vala`](../../controller/Window.vala) `is_narrow` is always false. [`controller/android/Window.vala`](../../controller/android/Window.vala) measures the screen.
- Header title is already `Argus RM Controller - Dashboard` in both windows. The header bar stays title and menu only.
- [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) lists saved companies. The open company row shows `addresses_subtitle`, a Company name entry, and a hold `Deregister and disconnect` that runs `win.deregister`. Other companies have hold `Remove` and Connect. Demo Mode has hold `Disconnect`. Add a connection sits at the bottom.
- [`controller/widget/HoldButton.vala`](../../controller/widget/HoldButton.vala) defaults to `user-trash-symbolic`. A short press emits `short_click`. A finished hold emits `confirmed`.
- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) is an `Adw.Dialog` with fixed `content_height` 520. Its header close is `window-close-symbolic`. On Android that dialog presents from the bottom.
- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) `fill` already loads `Agent.list`, `SystemInfo.list`, and `MonitorCheck.issues` when the page maps. Issue rows carry `view_machine`, `view_check_label`, `view_status_output`, and `view_issue_since_ts`.
- There is no dashboard SQV. [`shared/SQV/MachineGeneral.vala`](../../shared/SQV/MachineGeneral.vala) is the existing one-call nested-object pattern.
- Current dashboard refresh runs only while the page is mapped, from `db_changed` and `event.agent`.
- Current dashboard `fill` counts updates when `pkgs_status == 2`. Live `SystemInfo.list` uses `0` for updates waiting. Assets already treats `0` as updates waiting.
- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) `issues` orders by hostname, computer name, then check name.
- Critical and Warnings tiles call `monitoring_page.show_issues(...)`. Updates opens Assets Software. The bulk square opens Registration and `focus_pending()`.
- [`docs/mockups/company daskboard.webp`](../mockups/company%20daskboard.webp) shows company plus arrow, bird on the right, version and asset summary, three pills, one critical row, then the four place links. It does not show bulk registration, Agents / Controllers, or a company footer. Its top bar is a back title, which this report leaves unused.
- [`docs/mockups/company navigation on left menu.webp`](../mockups/company%20navigation%20on%20left%20menu.webp) is a left company menu over a dimmed dashboard. The menu title is `Argus RM Controller` with the version under it. `COMPANIES (6)` heads the list. The open company shows Active. Other companies show a right chevron. Demo Mode is the yellow row. `Add company` sits at the bottom of the menu.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- ASCII, narrow dashboard

```text
+------------------------------------------+
| Argus RM Controller - Dashboard          |
+------------------------------------------+
| <- texon  [pencil]                  bird |
| v0.1.167                                 |
| 11 Assets (8 Debian, 3 Windows)          |
|                                          |
| (1 Critical) (0 Warning) (0 Updates)     |
|                                          |
| +--------------------------------------+ |
| | srv-02  Disk Full 99%  (1h 12m)      | |
| +--------------------------------------+ |
|                                          |
| Distributables                         > |
|   Install or upgrade software            |
| Tasks                                  > |
|   Run commands and actions               |
| Repositories                           > |
|   Git scripts and configuration data     |
| Scripts                                > |
|   Scripts that can be run on assets      |
| Agents / Controllers                   > |
|   Add or remove agents or controllers    |
|                                          |
| 10.0.0.12                                |
| [trash] Deregister and Disconnect        |
+------------------------------------------+
```

- ASCII, left company menu

```text
+-----------------------------+------------+
| Argus RM Controller         |            |
| 0.1.167                     |       bird |
|                             |            |
| COMPANIES (6)               |            |
| texon                Active |            |
| 11 Assets · 1 Critical      |            |
| Apex Logistics Group      > |            |
| 32 Servers · 3 Critical     |            |
| Summit Transit Corp       > |            |
| 18 Servers · 2 Critical     |            |
| Vanguard Delivery         > |            |
| Crossroads Hauling        > |            |
| Demonstration Company  Demo |            |
|                             |            |
| Add company               > |            |
+-----------------------------+------------+
```

- Layout, narrow
  - Keep reconnect at the top.
  - Left-align the body. Drop the large logo and the square tile grid.
  - Company row: left arrow, company name, pencil, then bird `org.roojs.ArgusController` on the right.
  - The left arrow opens the left company menu.
  - The pencil edits the company name on the dashboard. Demo Mode hides the pencil.
  - Do not show the demo hint.
  - Version on its own line, from the hello version.
  - Asset summary on its own line: registered non-controller count, then the platform breakdown in parentheses.
  - Optional bulk row, same chrome as a critical-issue row, visible only while `bulk_on`. Caption stays `Bulk registration active`. Waiting count stays on that row. Tap opens Registration pending.
  - Pill row: Critical, Warning, Updates. Light tinted capsules. Zero stays muted. Critical and Warning pills open the matching Monitoring filter. Updates still opens Assets Software.
  - Critical box: one rounded box with a `Gtk.ListView` of the first five critical rows from the dashboard store. Hidden when the critical count is zero. The box is one tap target and opens the critical filter.
  - Warning box: same shape under it, first five warning rows, only when the warning count is above zero. The box opens the warning filter.
  - Issue row text comes from `MonitorState.view_issue_line`: machine, check label, elapsed in brackets, then status output. The label ellipsizes.
  - Issue list views bind to nested arrays on the dashboard store.
  - Place list: Distributables, Tasks, Repositories, Scripts, with the current subtext. Then Agents / Controllers with subtext `Add or remove agents or controllers`.
  - Footer: `addresses_subtitle`, then a full-width red hold button `Deregister and Disconnect company` with `user-trash-symbolic`. Hold runs `win.deregister`. Demo Mode hides that button.
- Company menu
  - Left overlay menu, matching [`docs/mockups/company navigation on left menu.webp`](../mockups/company%20navigation%20on%20left%20menu.webp).
  - Title `Argus RM Controller`, version under it, then `COMPANIES` and the count.
  - Saved companies, then Demo Mode with a very light yellow background.
  - The open company shows Active. Other companies show a right chevron.
  - Tap a company to open it, using the same Bootstrap Connect path as Settings. Demo Mode uses `setup.open_demo()`.
  - Tap the already-open company closes the menu.
  - The menu ends with `Add company` and a right arrow.
  - That Add company row has no click handler. Wiring it belongs to [`docs/bugs/2027-01-01-FEATURE-add-company.md`](2027-01-01-FEATURE-add-company.md).
- Layout, desktop
  - Same order and the same widgets.
  - Critical box and warning box sit side by side.
  - The five place links sit in two columns. Agents / Controllers sits on the left of the last row.
- Data
  - New SQV [`shared/SQV/Dashboard.vala`](../../shared/SQV/Dashboard.vala). `DashboardDetail` holds asset count, updates count, critical count, warning count, nested `DashboardPlatform` rows, nested critical `MonitorState` rows, and nested warning `MonitorState` rows.
  - Nested platform row is `DashboardPlatform`: `name` and `count`.
  - Nested issues are `MonitorState` rows. The dashboard shows the first five of each nested issue array. Warning rows include Warning and Unknown, as the current dashboard does.
  - Shared `Dashboard.load` fills that object from the company database. Server [`server/SQV/Dashboard.vala`](../../server/SQV/Dashboard.vala) replies with that object. Demo Mode uses the same shared load.
  - Controller [`controller/store/Dashboard.vala`](../../controller/store/Dashboard.vala) lives on the window, not on the page. It holds the SQV, `dirty`, and a `GLib.ListStore` for each nested array.
  - First load runs when the company window opens and the store is dirty. Later loads run when `dirty` is set.
  - Dirty on `event.agent` accepted or removed, `db_changed` for `SystemInfo`, `OsVersion`, or `PackageUpdates`, and `controller.monitor_checked`. Refresh does not wait for the dashboard to be mapped.
  - A load replaces the nested arrays and emits `items_changed` on those models.
  - Dashboard `fill` paints from the store. Map does not fetch.
  - Updates count uses `pkgs_status == 0`, the live `SystemInfo.list` code for updates waiting.
- Keep
  - Existing header.
  - Settings page.
  - reconnect, registered non-controller assets, platform breakdown, and warning rows that include Unknown.
  - Current place destinations.
  - `Server.hint` text.
- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) drops `watch_bulk`. `connect` takes no arguments. It reads `this.window.register_page` and `this.window.app.rpc`.
- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) gains `view_elapsed` and `view_issue_line`.
- `Companies.open` and `Companies.fill` belong to the new dialog class named here.
- Named methods: `DashboardDetail.rpc_register`, `DashboardPlatform.rpc_register`, `Shared.SQV.Dashboard.rpc_register`, `Shared.SQV.Dashboard.init_db`, `Shared.SQV.Dashboard.load`, `Server.SQV.Dashboard.rpc_register`, `Server.SQV.Dashboard.load`, `Store.Dashboard.load`, `Store.Dashboard.on_notification`, `Demo.Rows.dashboard`.
- `Store.Dashboard.load` is the one fetch. No other new Dashboard page methods.

### Phase 1 — `controller/dialog/Companies.vala`

- Why: company switching needs a fixed-height scrolling list with a close cross.
- Where: new file.

#### Add — new file `controller/dialog/Companies.vala`

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.Dialog
{
	/**
	 * Saved companies for the dashboard company row.
	 *
	 * The list is the saved servers, then Demo Mode. A tap opens
	 * that company. Add a connection stays on Settings.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var dialog = new Argus.Controller.Dialog.Companies(window);
	 * dialog.open();
	 * }}}
	 */
	public class Companies : Adw.Dialog
	{
		private Argus.Controller.Window window;
		private Gtk.ListBox list;
		private Adw.ToastOverlay toasts;

		/**
		 * @param window controller window that presents this dialog
		 */
		public Companies(Argus.Controller.Window window)
		{
			Object(
				title: "Companies",
				content_width: 480,
				content_height: 520,
				width_request: 360,
				height_request: 480
			);
			this.window = window;
			this.list = new Gtk.ListBox() {
				selection_mode = Gtk.SelectionMode.NONE,
				activate_on_single_click = true,
				hexpand = true,
				vexpand = true
			};
			this.list.row_activated.connect((row) => {
				if (row.name == this.window.server.name) {
					this.close();
					return;
				}
				this.close();
				if (row.name == Argus.Controller.Demo.COMPANY) {
					this.window.app.setup.open_demo();
					return;
				}
				new Bootstrap(this.window.app, row.name, this.window);
			});
			var scroll = new Gtk.ScrolledWindow() {
				child = this.list,
				hexpand = true,
				vexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			};
			this.toasts = new Adw.ToastOverlay() {
				child = scroll,
				hexpand = true,
				vexpand = true
			};
			var header = new Adw.HeaderBar() {
				show_start_title_buttons = false,
				show_end_title_buttons = false,
				title_widget = new Gtk.Label("Companies") {
					css_classes = { "title" }
				}
			};
			var close_button = new Gtk.Button.from_icon_name("window-close-symbolic") {
				tooltip_text = "Close",
				css_classes = { "flat" }
			};
			close_button.clicked.connect(() => {
				this.close();
			});
			header.pack_end(close_button);
			var bar = new Adw.ToolbarView() {
				hexpand = true,
				vexpand = true
			};
			bar.add_top_bar(header);
			bar.content = this.toasts;
			this.child = bar;
		}

		/**
		 * Load the saved companies and present this dialog.
		 */
		public void open()
		{
			this.fill();
			this.present(this.window);
		}

		/**
		 * Rebuild the company rows from the client database.
		 */
		private void fill()
		{
			var child = this.list.get_first_child();
			while (child != null) {
				var next = child.get_next_sibling();
				this.list.remove(child);
				child = next;
			}
			var saved = new Gee.ArrayList<Argus.Controller.SQT.Server>();
			try {
				var store = new Argus.Controller.Store.Server(this.window.app);
				saved = store.list();
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast("Could not list companies: " + e.message));
				return;
			}
			for (var i = 0; i < saved.size; i++) {
				var row = saved.get(i);
				if (row.name == "") {
					continue;
				}
				var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
					margin_top = 8,
					margin_bottom = 8,
					margin_start = 12,
					margin_end = 12
				};
				box.append(new Gtk.Label(row.title) {
					xalign = 0,
					hexpand = true
				});
				if (row.addresses_subtitle != "") {
					box.append(new Gtk.Label(row.addresses_subtitle) {
						xalign = 0,
						hexpand = true,
						css_classes = { "dim-label" }
					});
				}
				var list_row = new Gtk.ListBoxRow() {
					name = row.name,
					child = box
				};
				this.list.append(list_row);
			}
			var demo_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				margin_top = 8,
				margin_bottom = 8,
				margin_start = 12,
				margin_end = 12
			};
			demo_box.append(new Gtk.Label("Demo Mode") {
				xalign = 0,
				hexpand = true
			});
			demo_box.append(new Gtk.Label("Sample company on this computer") {
				xalign = 0,
				hexpand = true,
				css_classes = { "dim-label" }
			});
			this.list.append(new Gtk.ListBoxRow() {
				name = Argus.Controller.Demo.COMPANY,
				child = demo_box,
				css_classes = { "dashboard-demo" }
			});
		}
	}
}
```

### Phase 2 — meson lists

- Why: the new dialog must compile and appear in valadoc.
- Where: after `dialog/EditMonitor.vala` in both lists.

#### Add — `controller/meson.build` after `'dialog/EditMonitor.vala',`

```
	'dialog/Companies.vala',
```

#### Add — `docs/meson.build` after `'../controller/dialog/EditMonitor.vala',`

```
  '../controller/dialog/Companies.vala',
```

### Phase 3 — `shared/SQT/MonitorState.vala`

- Why: the dashboard line and elapsed text belong on the issue object.
- Where: after `view_issue_since_ts`.

#### Add — after `view_issue_since_ts` in `shared/SQT/MonitorState.vala`

```vala
		/**
		 * Duration column text from {@link view_issue_since_ts}.
		 *
		 * Empty when that stamp is unset. Same units as the
		 * monitoring Duration renderer.
		 */
		public string view_elapsed {
			owned get {
				if (this.view_issue_since_ts < 1) {
					return "";
				}
				var diff = new GLib.DateTime.now_local().to_unix() - this.view_issue_since_ts;
				if (diff < 0) {
					diff = 0;
				}
				if (diff < 60) {
					return diff.to_string() + "s";
				}
				if (diff < 3600) {
					return (diff / 60).to_string() + "m";
				}
				if (diff < 86400) {
					var hours = (diff / 3600).to_string() + "h";
					var rem_mins = (diff % 3600) / 60;
					if (rem_mins > 0) {
						return hours + " " + rem_mins.to_string() + "m";
					}
					return hours;
				}
				var days = (diff / 86400).to_string() + "d";
				var rem_hours = (diff % 86400) / 3600;
				if (rem_hours > 0) {
					return days + " " + rem_hours.to_string() + "h";
				}
				return days;
			}
		}

		/**
		 * Dashboard issue line.
		 *
		 * Machine, check label, elapsed in brackets when set,
		 * then the first output line.
		 */
		public string view_issue_line {
			owned get {
				var line = this.view_machine + " · " + this.view_check_label;
				if (this.view_elapsed != "") {
					line = line + " (" + this.view_elapsed + ")";
				}
				if (this.view_status_output != "") {
					line = line + " " + this.view_status_output;
				}
				return line;
			}
		}
```

### Phase 4 — `shared/SQV/Dashboard.vala`

- Why: the dashboard needs one company object, including nested platform and issue arrays.
- Where: new file.

#### Add — new file `shared/SQV/Dashboard.vala`

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Shared.SQV
{
	/**
	 * One platform name and how many dashboard assets use it.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.DashboardPlatform.rpc_register();
	 * }}}
	 */
	public class DashboardPlatform : GLib.Object, OLLMrpc.Bin.Serializable
	{
		public string name { get; set; default = ""; }
		public int count { get; set; default = 0; }

		/**
		 * Register the wire name ''Argus.DashboardPlatform''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register(
				"Argus.DashboardPlatform", typeof(DashboardPlatform));
		}
	}

	/**
	 * Counts and nested rows for one company dashboard.
	 *
	 * {@link platforms} is the asset breakdown.
	 * {@link critical} and {@link warnings} are the current issues.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.DashboardDetail.rpc_register();
	 * }}}
	 */
	public class DashboardDetail : GLib.Object, OLLMrpc.Bin.Serializable
	{
		public int assets { get; set; default = 0; }
		public int updates { get; set; default = 0; }
		public int critical_count { get; set; default = 0; }
		public int warning_count { get; set; default = 0; }
		public Gee.ArrayList<DashboardPlatform> platforms {
			get; set; default = new Gee.ArrayList<DashboardPlatform>();
		}
		public Gee.ArrayList<Argus.Shared.SQT.MonitorState> critical {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
		}
		public Gee.ArrayList<Argus.Shared.SQT.MonitorState> warnings {
			get; set; default = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
		}

		/**
		 * Register the wire name ''Argus.DashboardDetail''.
		 */
		public static void rpc_register()
		{
			OLLMrpc.Bin.register(
				"Argus.DashboardDetail", typeof(DashboardDetail));
		}
	}

	/**
	 * One {@link Dashboard.load} read for the company dashboard.
	 *
	 * Not a table. {@link load} runs the same counts as the
	 * dashboard asset, update, and issue lists.
	 *
	 * == Example ==
	 *
	 * {{{
	 * Argus.Shared.SQV.Dashboard.rpc_register();
	 * Argus.Shared.SQV.Dashboard.init_db(db);
	 * OLLMrpc.Request.register("Dashboard",
	 *     new Argus.Server.SQV.Dashboard.for_rpc(app));
	 * }}}
	 */
	public class Dashboard : GLib.Object
	{
		private static SQ.Database db;

		/**
		 * Store the database {@link load} reads.
		 *
		 * @param db Argus database
		 */
		public static void init_db(SQ.Database db)
		{
			Dashboard.db = db;
		}

		/**
		 * Register {@link DashboardDetail} and ''Dashboard.load''.
		 */
		public static void rpc_register()
		{
			DashboardPlatform.rpc_register();
			DashboardDetail.rpc_register();
			OLLMrpc.Request.add_class(
				"Dashboard", typeof(Dashboard),
				"load", ""
			);
		}

		/**
		 * Stored dashboard slices for this company.
		 *
		 * @return the joined slices
		 */
		public DashboardDetail load()
		{
			var detail = new DashboardDetail();
			var agents = new Gee.ArrayList<Argus.Shared.Agent>();
			Argus.Shared.Agent.query(Dashboard.db).select(
				"WHERE id IN (SELECT id FROM agent)", agents);
			foreach (var row in agents) {
				if (row.status != 1 || row.is_controller) {
					continue;
				}
				detail.assets++;
			}
			var systems = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
			var query = Argus.Shared.OSQuery.SystemInfo.query(Dashboard.db);
			var columns = string.joinv(", ", query.getColsExcept(null, "system_info."));
			query.selectQuery(@"
				SELECT
					$(columns),
					os_version.platform as platform,
					CASE
						WHEN os_version.id IS NULL OR os_version.pkgs_updated = 0 THEN -1
						WHEN EXISTS (
							SELECT 1
							FROM package_updates
							WHERE package_updates.agent_id = system_info.agent_id
						) THEN 0
						ELSE 1
					END as pkgs_status
				FROM
					system_info
				LEFT JOIN
					os_version
				ON
					os_version.agent_id = system_info.agent_id
					AND os_version.deleted_dt = 0
					AND os_version.agent_id IN (SELECT id FROM agent)
				WHERE
					system_info.agent_id IN (SELECT id FROM agent)
				", systems);
			var names = new Gee.ArrayList<string>();
			var counts = new Gee.HashMap<string, int>();
			foreach (var row in systems) {
				if (row.pkgs_status == 0) {
					detail.updates++;
				}
				if (row.platform == "") {
					continue;
				}
				var shown = row.platform.substring(0, 1).up() + row.platform.substring(1);
				if (!counts.has_key(shown)) {
					names.add(shown);
					counts.set(shown, 0);
				}
				counts.set(shown, counts.get(shown) + 1);
			}
			foreach (var shown in names) {
				detail.platforms.add(new DashboardPlatform() {
					name = shown,
					count = counts.get(shown)
				});
			}
			var states = (1 << (int) Argus.Shared.Monitoring.CheckStatus.WARNING) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) |
				(1 << (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN);
			var state_where = @"monitor_state.current_state >= $((int) Argus.Shared.Monitoring.CheckStatus.OK) AND
				($(states) = 0 OR
					($(states) & (1 << monitor_state.current_state)) != 0)";
			var issues = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			Argus.Shared.SQT.MonitorState.query(Dashboard.db).selectQuery(@"
				SELECT
					monitor_state.id,
					monitor_state.agent_id,
					monitor_state.service_id,
					monitor_check.id AS check_id,
					COALESCE(NULLIF(agent.hostname, ''), NULLIF(agent.requester, ''),
						CAST(agent.id AS TEXT)) AS view_machine,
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
					monitor_service.check_name AS view_check_name,
					monitor_service.service_description AS view_service_description,
					COALESCE(monitor_service.check_interval_sec, 300) AS view_interval,
					COALESCE(monitor_service.timeout_sec, 10) AS view_timeout,
					COALESCE(monitor_service.retry_interval_sec, 60) AS view_retry,
					COALESCE(monitor_service.max_check_attempts, 3) AS view_attempts,
					CASE
						WHEN monitor_service.enabled = 1 THEN 1
						ELSE 0
					END AS view_global_enabled,
					CASE
						WHEN override.id IS NOT NULL AND override.enabled = -1 THEN 1
						ELSE 0
					END AS view_forced_off,
					CASE
						WHEN monitor_service.enabled = 1 AND
							(override.id IS NULL OR override.enabled != -1) THEN 1
						ELSE 0
					END AS view_enabled,
					CASE
						WHEN override.id IS NULL THEN 0
						WHEN override.service_description = '' AND
							override.check_interval_sec = 300 AND
							override.timeout_sec = 10 AND
							override.retry_interval_sec = 60 AND
							override.max_check_attempts = 3 THEN 0
						ELSE 1
					END AS view_overriding,
					COALESCE(override.service_description, '') AS view_override_description,
					COALESCE(override.check_interval_sec, 0) AS view_override_interval,
					COALESCE(override.timeout_sec, 0) AS view_override_timeout,
					COALESCE(override.retry_interval_sec, 0) AS view_override_retry,
					COALESCE(override.max_check_attempts, 0) AS view_override_attempts,
					monitor_state.current_state,
					monitor_state.hard_state,
					monitor_state.issue_since_ts,
					monitor_state.last_state_change_ts,
					monitor_state.last_hard_change_ts,
					monitor_state.received_ts,
					monitor_state.plugin_output,
					COALESCE(monitor_state.task_id, 0) AS task_id,
					CASE
						WHEN task_target.started > 0 THEN task_target.started
						ELSE COALESCE(task.scheduled, 0)
					END AS view_resolution_runtime,
					CASE
						WHEN monitor_state.current_state = 0 AND
							COALESCE(monitor_state.task_id, 0) > 0 THEN 1
						ELSE 0
					END AS view_clean_last_check
				FROM
					monitor_state
				JOIN
					agent ON agent.id = monitor_state.agent_id
				LEFT JOIN
					system_info ON system_info.agent_id = agent.id AND
						system_info.deleted_dt = 0
				LEFT JOIN
					agent AS parent_agent ON parent_agent.id = agent.parent_id
				LEFT JOIN
					system_info AS parent_system_info ON
						parent_system_info.agent_id = parent_agent.id AND
						parent_system_info.deleted_dt = 0
				JOIN
					monitor_service ON monitor_service.id = monitor_state.service_id
				JOIN
					monitor_check ON monitor_check.agent_id = monitor_state.agent_id AND
						monitor_check.check_name = monitor_service.check_name
				LEFT JOIN
					monitor_service AS override ON override.check_id = monitor_check.id AND
						override.deleted_dt = 0
				LEFT JOIN
					task ON task.id = monitor_state.task_id
				LEFT JOIN
					task_target ON task_target.task_id = task.id AND
						task_target.agent_id = monitor_state.agent_id
				WHERE
					$(state_where) AND
					monitor_state.deleted_dt = 0 AND
					agent.status = 1 AND monitor_check.deleted_dt = 0 AND
					monitor_service.check_id = 0 AND monitor_service.agent_group_id = 0 AND
					monitor_service.enabled = 1 AND monitor_service.deleted_dt = 0 AND
					monitor_check.id NOT IN (
						SELECT
							check_id
						FROM
							monitor_service
						WHERE
							enabled = -1 AND deleted_dt = 0
					)
				ORDER BY
					view_hostname COLLATE NOCASE,
					view_computer_name COLLATE NOCASE,
					monitor_service.check_name
				", issues);
			var heard = new OLLMrpc.Daemon() {
				version = Argus.VERSION
			};
			foreach (var row in issues) {
				row.peer = heard;
				if (row.current_state == (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) {
					detail.critical.add(row);
					continue;
				}
				if (row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.WARNING &&
					row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.UNKNOWN) {
					continue;
				}
				detail.warnings.add(row);
			}
			detail.critical_count = detail.critical.size;
			detail.warning_count = detail.warnings.size;
			return detail;
		}

		/**
		 * Company dashboard slices.
		 *
		 * A controller calls this. A caller that is not a
		 * controller is refused.
		 *
		 * @param request inbound RPC from a controller
		 */
		public virtual void load(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.load();
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
	}
}
```

### Phase 5 — shared SQV lists

- Why: the new SQV must compile, register, and appear in valadoc.
- Where: after `MachineGeneral` in the shared lists and `rpc_register`.

#### Add — `shared/meson.build` after `'SQV/MachineGeneral.vala',`

```
	'SQV/Dashboard.vala',
```

#### Add — `docs/meson.build` after `'../shared/SQV/MachineGeneral.vala',`

```
  '../shared/SQV/Dashboard.vala',
```

#### Add — `shared/SQV/namespace.vala` after `MachineGeneral.rpc_register();`

```vala
		Dashboard.rpc_register();
```

### Phase 6 — `server/SQV/Dashboard.vala`

- Why: the server answers the one dashboard call.
- Where: new file.

#### Add — new file `server/SQV/Dashboard.vala`

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Server.SQV
{
	/**
	 * Company dashboard SQV on the management server.
	 *
	 * Extends {@link Argus.Shared.SQV.Dashboard}. Nested issue
	 * rows take the controller hello version as {@link Argus.Shared.SQT.MonitorState.peer}.
	 */
	public class Dashboard : Argus.Shared.SQV.Dashboard
	{
		public Application app { get; private set; }

		/**
		 * @param app running server
		 */
		public Dashboard.for_rpc(Application app)
		{
			Object();
			this.app = app;
		}

		/**
		 * Company dashboard slices for this controller.
		 *
		 * @param request inbound RPC from a controller
		 */
		public override void load(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.load();
			var heard = new OLLMrpc.Daemon() {
				version = request.connection.cert_fingerprint == "" ?
					Argus.VERSION : Argus.Shared.Agent.user(request).version
			};
			foreach (var row in detail.critical) {
				row.peer = heard;
			}
			foreach (var row in detail.warnings) {
				row.peer = heard;
			}
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
	}
}
```

### Phase 7 — server SQV lists

- Why: the server must compile and register the new handler.
- Where: after `MachineGeneral` in the server lists and `SQV` namespace.

#### Add — `server/meson.build` after `'SQV/MachineGeneral.vala',`

```
	'SQV/Dashboard.vala',
```

#### Add — `docs/meson.build` after `'../server/SQV/MachineGeneral.vala',`

```
  '../server/SQV/Dashboard.vala',
```

#### Add — `server/SQV/namespace.vala` `rpc_register` after `MachineGeneral.rpc_register();`

```vala
		Dashboard.rpc_register();
```

#### Add — `server/SQV/namespace.vala` `register` after the `MachineGeneral` handler

```vala
		Argus.Shared.SQV.Dashboard.init_db(app.db);
		OLLMrpc.Request.register("Dashboard", new Dashboard.for_rpc(app));
```

`Dashboard.rpc_register` on the server class calls the shared register. Use `public static new void rpc_register()` on the server class, matching `MonitorSummary`.

#### Add — server `Dashboard.rpc_register`

```vala
		public static new void rpc_register()
		{
			Argus.Shared.SQV.Dashboard.rpc_register();
		}
```

### Phase 8 — `controller/store/Dashboard.vala`

- Why: the company dashboard data lives off the page and reloads when dirty.
- Where: new file.

#### Add — new file `controller/store/Dashboard.vala`

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.Store
{
	/**
	 * Company dashboard slices for the open window.
	 *
	 * {@link load} talks to ''Dashboard.load'' when {@link dirty}
	 * is set. Nested {@link platforms}, {@link critical}, and
	 * {@link warnings} are {@link GLib.ListStore} models.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var store = new Argus.Controller.Store.Dashboard(app);
	 * store.dirty = true;
	 * store.load.begin();
	 * }}}
	 */
	public class Dashboard : GLib.Object
	{
		public Application app;
		public Argus.Shared.SQV.DashboardDetail data {
			get; private set; default = new Argus.Shared.SQV.DashboardDetail();
		}
		public GLib.ListStore platforms {
			get; private set; default = new GLib.ListStore(typeof(Argus.Shared.SQV.DashboardPlatform));
		}
		public GLib.ListStore critical {
			get; private set; default = new GLib.ListStore(typeof(Argus.Shared.SQT.MonitorState));
		}
		public GLib.ListStore warnings {
			get; private set; default = new GLib.ListStore(typeof(Argus.Shared.SQT.MonitorState));
		}
		public bool dirty { get; set; default = true; }
		public bool busy { get; private set; default = false; }

		/**
		 * The dashboard call failed.
		 *
		 * @param message server or transport message
		 */
		public signal void failed(string message);

		/**
		 * @param app controller process
		 */
		public Dashboard(Application app)
		{
			this.app = app;
			this.app.rpc.notification.connect((notification) => {
				var live = this.app.rpc as Argus.Controller.Session;
				if (live != null && !GLib.MainContext.default().is_owner()) {
					var hop = new GLib.IdleSource();
					hop.set_callback(() => {
						this.on_notification(notification);
						return false;
					});
					hop.attach(GLib.MainContext.default());
					return;
				}
				this.on_notification(notification);
			});
			this.app.db_changed.connect((table, agent_id) => {
				if (agent_id < 1) {
					return;
				}
				switch (table) {
					case "SystemInfo":
					case "OsVersion":
					case "PackageUpdates":
						this.dirty = true;
						this.load.begin();
						break;

					default:
						break;
				}
			});
		}

		/**
		 * Mark the store dirty after an agent or check change.
		 *
		 * @param notification server notification
		 */
		private void on_notification(OLLMrpc.Notification notification)
		{
			if (notification.method == "controller.monitor_checked") {
				this.dirty = true;
				this.load.begin();
				return;
			}
			if (notification.method != "event.agent") {
				return;
			}
			if (notification.action != "accepted" &&
				notification.action != "removed") {
				return;
			}
			this.dirty = true;
			this.load.begin();
		}

		/**
		 * Fetch the company dashboard when it is dirty.
		 *
		 * A load already in flight leaves {@link dirty} set and
		 * runs again after that reply. A failed call leaves the
		 * slices already stored.
		 */
		public async void load()
		{
			if (this.busy) {
				return;
			}
			if (!this.dirty) {
				return;
			}
			this.busy = true;
			this.dirty = false;
			OLLMrpc.Response response;
			try {
				response = yield this.app.rpc.call(new OLLMrpc.Request() {
					method = "Dashboard.load"
				});
			} catch (GLib.Error e) {
				this.busy = false;
				this.dirty = true;
				if (this.app.rpc.connected) {
					this.failed(e.message);
				}
				return;
			}
			if (response.error != null) {
				this.busy = false;
				this.dirty = true;
				this.failed(response.error.message);
				return;
			}
			this.data = (Argus.Shared.SQV.DashboardDetail) response.retval.get_object();
			this.platforms.remove_all();
			foreach (var row in this.data.platforms) {
				this.platforms.append(row);
			}
			this.critical.remove_all();
			foreach (var row in this.data.critical) {
				this.critical.append(row);
			}
			this.warnings.remove_all();
			foreach (var row in this.data.warnings) {
				this.warnings.append(row);
			}
			this.busy = false;
			if (this.dirty) {
				yield this.load();
			}
		}
	}
}
```

The notification lambda in the constructor calls `on_notification`. That method is named here.

### Phase 9 — controller store lists

- Why: the new store must compile and appear in valadoc.
- Where: after `MachineGeneral` in the controller lists.

#### Add — `controller/meson.build` after `'store/MachineGeneral.vala',`

```
	'store/Dashboard.vala',
```

#### Add — `docs/meson.build` after `'../controller/store/MachineGeneral.vala',`

```
  '../controller/store/Dashboard.vala',
```

### Phase 10 — `docs/rpc-commands.md`

- Why: a new call belongs in the command list.
- Where: after `MachineGeneral.detail`.

#### Add — after `MachineGeneral.detail`

```
### `Dashboard.load`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `o`: one `Argus.DashboardDetail` object. It carries the registered non-controller asset count, the updates-waiting count, the critical and warning counts, nested `Argus.DashboardPlatform` rows, nested critical `Argus.MonitorState` rows, and nested warning `Argus.MonitorState` rows. Warning rows include Warning and Unknown.
- Nested issue rows use the same order and machine fields as `MonitorCheck.issues`.
- A caller that is not a controller is `controller only`. Older controllers never send this call.
- The method is `shared/SQV/Dashboard.vala`. The server handler is `server/SQV/Dashboard.vala`. `Store.Dashboard` calls it when the company store is dirty. Demo mode reads the same query.
```

### Phase 11 — Demo Mode

- Why: Demo Mode answers controller calls locally.
- Where: `controller/Demo/Session.vala` and `controller/Demo/Rows.vala`.

#### Add — `controller/Demo/Session.vala` after the `MachineGeneral.detail` case

```vala
				case "Dashboard.load":
					return rows.dashboard();
```

#### Add — `controller/Demo/Rows.vala` after `machine_general_detail`

```vala
		/**
		 * ''Dashboard.load''.
		 *
		 * @return company dashboard slices for the sample company
		 */
		public OLLMrpc.Response dashboard()
		{
			Argus.Shared.SQV.Dashboard.init_db(this.database);
			var detail = new Argus.Shared.SQV.Dashboard().load();
			return new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			};
		}
```

### Phase 12 — `controller/tab/Dashboard.vala`

- Why: the current centred tiles, Switch company link, and hint expander are the old page. The page paints from the window dashboard store.
- Where: replace the whole file.

#### Replace with — complete `controller/tab/Dashboard.vala`

```vala
/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public License
 * along with this library; if not, write to the Free Software Foundation,
 * Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301  USA
 */

namespace Argus.Controller.Tab
{
	/**
	 * Dashboard page.
	 *
	 * Shows the company, the counts, the first issues, and links
	 * to the other places. While bulk registration is open, a
	 * row sits above the issue boxes. A short window scrolls
	 * this page. The header stays put. After give-up,
	 * {@link reconnect} is the way back on.
	 * {@link Argus.Controller.Window} switches the right-hand
	 * page here for that.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Dashboard(window);
	 * stack.add_named(page, "dashboard");
	 * }}}
	 */
	public class Dashboard : Gtk.Box
	{
		/**
		 * Controller window this page belongs to.
		 */
		public Argus.Controller.Window window;
		/**
		 * Opens the server connection again.
		 *
		 * Collapsed while the connection is up. Expanded at the
		 * top of this page after give-up. Click starts the retry.
		 */
		public Gtk.Button reconnect;
		/**
		 * Company name shown on the company row.
		 * {@link fill} sets the text.
		 *
		 * Gtk.Widget already owns the name field,
		 * so this label is company_name.
		 */
		public Gtk.Label company_name;
		public Gtk.Label version_label;
		public Gtk.Label assets_summary;
		public Gtk.Button bulk_row;
		/**
		 * Machines waiting to be approved.
		 *
		 * This page copies the pending queue size here when
		 * that queue changes and when bulk registration opens.
		 */
		public Gtk.Label bulk_count;
		/**
		 * Caption on the bulk registration row.
		 */
		public Gtk.Label bulk_label;
		public Gtk.Label updates_count;
		public Gtk.Label critical_count;
		public Gtk.Label warnings_count;
		public Gtk.Button updates_pill;
		public Gtk.Button critical_pill;
		public Gtk.Button warnings_pill;
		public Gtk.Button critical_area;
		public Gtk.Button warnings_area;
		public Gtk.ListView critical_list;
		public Gtk.ListView warning_list;
		public Adw.ToastOverlay toasts;
		/**
		 * Links below the issue boxes to the other places.
		 */
		public Gtk.FlowBox places;
		/**
		 * Issue boxes and place links under the company heading.
		 */
		public Gtk.Box body;
		public Gtk.Box footer;
		public Gtk.Label addresses_label;
		public Adw.EntryRow name_entry;
		public Argus.Controller.Widget.HoldButton remove_hold;
		private Argus.Controller.Dialog.Companies companies;

		/**
		 * Build the dashboard.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Dashboard(Argus.Controller.Window window)
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0,
				hexpand: true,
				vexpand: true
			);
			this.window = window;
			if (window.is_narrow) {
				this.add_css_class("is-narrow");
			}
			var page = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				valign = Gtk.Align.START
			};
			var scroll = new Gtk.ScrolledWindow() {
				child = page,
				hexpand = true,
				vexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			};
			this.toasts = new Adw.ToastOverlay() {
				child = scroll,
				hexpand = true,
				vexpand = true
			};
			this.append(this.toasts);
			this.reconnect = new Gtk.Button.with_label("Reconnect") {
				halign = Gtk.Align.CENTER,
				margin_top = 24,
				margin_bottom = 12,
				visible = false,
				css_classes = { "suggested-action" }
			};
			page.append(this.reconnect);
			var pointer = new Gdk.Cursor.from_name("pointer", null);
			this.company_name = new Gtk.Label("") {
				halign = Gtk.Align.START,
				hexpand = true,
				xalign = 0,
				wrap = true,
				css_classes = { "title-1" }
			};
			var company_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				hexpand = true
			};
			company_box.append(this.company_name);
			company_box.append(new Gtk.Image.from_icon_name("pan-down-symbolic") {
				valign = Gtk.Align.CENTER
			});
			var company_button = new Gtk.Button() {
				child = company_box,
				hexpand = true,
				halign = Gtk.Align.FILL,
				css_classes = { "flat" },
				cursor = pointer
			};
			this.companies = new Argus.Controller.Dialog.Companies(window);
			company_button.clicked.connect(() => {
				this.companies.open();
			});
			var bird = new Gtk.Image.from_icon_name("org.roojs.ArgusController") {
				pixel_size = 48,
				valign = Gtk.Align.CENTER
			};
			var company_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 18,
				margin_start = 18,
				margin_end = 18,
				hexpand = true
			};
			company_row.append(company_button);
			company_row.append(bird);
			page.append(company_row);
			this.version_label = new Gtk.Label("") {
				halign = Gtk.Align.START,
				margin_top = 4,
				margin_start = 18,
				margin_end = 18,
				css_classes = { "dim-label" }
			};
			page.append(this.version_label);
			this.assets_summary = new Gtk.Label("") {
				halign = Gtk.Align.START,
				margin_top = 4,
				margin_start = 18,
				margin_end = 18,
				wrap = true,
				css_classes = { "dim-label" }
			};
			page.append(this.assets_summary);
			this.bulk_label = new Gtk.Label("Bulk registration active") {
				halign = Gtk.Align.START,
				hexpand = true,
				xalign = 0,
				wrap = true
			};
			this.bulk_count = new Gtk.Label("0") {
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			var bulk_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				hexpand = true
			};
			bulk_box.append(this.bulk_label);
			bulk_box.append(this.bulk_count);
			this.bulk_row = new Gtk.Button() {
				child = bulk_box,
				visible = false,
				margin_top = 12,
				margin_start = 18,
				margin_end = 18,
				css_classes = { "dashboard-issue", "dashboard-bulk" },
				cursor = pointer
			};
			this.bulk_row.clicked.connect(() => {
				this.window.tabs.select_key("registration");
				this.window.register_page.focus_pending();
			});
			page.append(this.bulk_row);
			this.critical_count = new Gtk.Label("0 Critical") {
				halign = Gtk.Align.CENTER
			};
			this.warnings_count = new Gtk.Label("0 Warning") {
				halign = Gtk.Align.CENTER
			};
			this.updates_count = new Gtk.Label("0 Updates") {
				halign = Gtk.Align.CENTER
			};
			this.critical_pill = new Gtk.Button() {
				child = this.critical_count,
				css_classes = { "dashboard-pill", "pill-zero" },
				cursor = pointer
			};
			this.critical_pill.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.CRITICAL);
			});
			this.warnings_pill = new Gtk.Button() {
				child = this.warnings_count,
				css_classes = { "dashboard-pill", "pill-zero" },
				cursor = pointer
			};
			this.warnings_pill.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.WARNING);
			});
			this.updates_pill = new Gtk.Button() {
				child = this.updates_count,
				css_classes = { "dashboard-pill", "pill-zero" },
				cursor = pointer
			};
			this.updates_pill.clicked.connect(() => {
				this.window.tabs.select_key("assets");
				this.window.assets_page.pages.visible_child_name = "software";
			});
			var pills = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				margin_top = 12,
				margin_start = 18,
				margin_end = 18
			};
			pills.append(this.critical_pill);
			pills.append(this.warnings_pill);
			pills.append(this.updates_pill);
			page.append(pills);
			this.window.dashboard_store.failed.connect((message) => {
				this.toasts.add_toast(new Adw.Toast("Could not load the dashboard: " + message));
			});
			this.window.dashboard_store.platforms.items_changed.connect(() => {
				this.fill();
			});
			this.window.dashboard_store.critical.items_changed.connect(() => {
				this.fill();
			});
			this.window.dashboard_store.warnings.items_changed.connect(() => {
				this.fill();
			});
			var critical_factory = new Gtk.SignalListItemFactory();
			critical_factory.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				item.child = new Gtk.Label("") {
					halign = Gtk.Align.START,
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END
				};
			});
			critical_factory.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQT.MonitorState) item.item;
				((Gtk.Label) item.child).label = row.view_issue_line;
			});
			this.critical_list = new Gtk.ListView(
				new Gtk.NoSelection(new Gtk.SliceListModel(this.window.dashboard_store.critical, 0, 5)),
				critical_factory) {
				can_target = false,
				hexpand = true
			};
			this.critical_area = new Gtk.Button() {
				child = this.critical_list,
				visible = false,
				hexpand = true,
				css_classes = { "dashboard-issue", "dashboard-critical" },
				cursor = pointer
			};
			this.critical_area.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.CRITICAL);
			});
			var warning_factory = new Gtk.SignalListItemFactory();
			warning_factory.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				item.child = new Gtk.Label("") {
					halign = Gtk.Align.START,
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END
				};
			});
			warning_factory.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var row = (Argus.Shared.SQT.MonitorState) item.item;
				((Gtk.Label) item.child).label = row.view_issue_line;
			});
			this.warning_list = new Gtk.ListView(
				new Gtk.NoSelection(new Gtk.SliceListModel(this.window.dashboard_store.warnings, 0, 5)),
				warning_factory) {
				can_target = false,
				hexpand = true
			};
			this.warnings_area = new Gtk.Button() {
				child = this.warning_list,
				visible = false,
				hexpand = true,
				css_classes = { "dashboard-issue", "dashboard-warning" },
				cursor = pointer
			};
			this.warnings_area.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues(Argus.Shared.Monitoring.CheckStatus.WARNING);
			});
			var issues = new Gtk.Box(
				window.is_narrow ? Gtk.Orientation.VERTICAL : Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 12,
				margin_start = 18,
				margin_end = 18,
				hexpand = true
			};
			issues.append(this.critical_area);
			issues.append(this.warnings_area);
			page.append(issues);
			this.places = new Gtk.FlowBox() {
				homogeneous = true,
				selection_mode = Gtk.SelectionMode.NONE,
				min_children_per_line = window.is_narrow ? 1 : 2,
				max_children_per_line = window.is_narrow ? 1 : 2,
				column_spacing = 12,
				row_spacing = 12,
				margin_top = 18,
				margin_start = 18,
				margin_end = 18,
				css_classes = { "dashboard-places" }
			};
			var distributables_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				hexpand = true
			};
			distributables_box.append(new Gtk.Label("Distributables") {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "dashboard-place" },
				cursor = pointer
			});
			distributables_box.append(new Gtk.Label(
				"Applications that can be installed or upgraded") {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			var distributables = new Gtk.Button() {
				child = distributables_box,
				hexpand = true,
				css_classes = { "dashboard-text" },
				cursor = pointer
			};
			distributables.clicked.connect(() => {
				this.window.tabs.select_key("distributables");
			});
			this.places.append(distributables);
			var tasks_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				hexpand = true
			};
			tasks_box.append(new Gtk.Label("Tasks") {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "dashboard-place" },
				cursor = pointer
			});
			tasks_box.append(new Gtk.Label(
				"Tasks that can be run on the computers") {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			var tasks = new Gtk.Button() {
				child = tasks_box,
				hexpand = true,
				css_classes = { "dashboard-text" },
				cursor = pointer
			};
			tasks.clicked.connect(() => {
				this.window.tabs.select_key("tasks");
			});
			this.places.append(tasks);
			var repositories_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				hexpand = true
			};
			repositories_box.append(new Gtk.Label("Repositories") {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "dashboard-place" },
				cursor = pointer
			});
			repositories_box.append(new Gtk.Label(
				"Repositories of scripts and configuration data checked out from Git") {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			var repositories = new Gtk.Button() {
				child = repositories_box,
				hexpand = true,
				css_classes = { "dashboard-text" },
				cursor = pointer
			};
			repositories.clicked.connect(() => {
				this.window.tabs.select_key("repositories");
			});
			this.places.append(repositories);
			var scripts_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				hexpand = true
			};
			scripts_box.append(new Gtk.Label("Scripts") {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "dashboard-place" },
				cursor = pointer
			});
			scripts_box.append(new Gtk.Label(
				"Scripts that can be run on the assets") {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			var scripts = new Gtk.Button() {
				child = scripts_box,
				hexpand = true,
				css_classes = { "dashboard-text" },
				cursor = pointer
			};
			scripts.clicked.connect(() => {
				this.window.tabs.select_key("scripts");
			});
			this.places.append(scripts);
			var registration_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				hexpand = true
			};
			registration_box.append(new Gtk.Label("Agents / Controllers") {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "dashboard-place" },
				cursor = pointer
			});
			registration_box.append(new Gtk.Label(
				"Add or remove agents or controllers") {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			var registration = new Gtk.Button() {
				child = registration_box,
				hexpand = true,
				css_classes = { "dashboard-text" },
				cursor = pointer
			};
			registration.clicked.connect(() => {
				this.window.tabs.select_key("registration");
			});
			this.places.append(registration);
			this.addresses_label = new Gtk.Label("") {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "dim-label" }
			};
			this.name_entry = new Adw.EntryRow() {
				title = "Company name"
			};
			this.name_entry.changed.connect(() => {
				var text = this.name_entry.text.strip();
				if (text == "") {
					return;
				}
				this.window.server.hostname = text;
				try {
					this.window.server.save(this.window.app.client_db);
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					return;
				}
				this.company_name.label = text;
			});
			var name_group = new Adw.PreferencesGroup();
			name_group.add(this.name_entry);
			this.remove_hold = new Argus.Controller.Widget.HoldButton() {
				icon_name = "user-trash-symbolic",
				label = "Deregister and Disconnect company",
				hexpand = true,
				css_classes = { "dashboard-remove" }
			};
			this.remove_hold.short_click.connect(() => {
				this.toasts.add_toast(new Adw.Toast("Press and hold to deregister"));
			});
			this.remove_hold.confirmed.connect(() => {
				this.window.activate_action("win.deregister", null);
			});
			this.footer = new Gtk.Box(Gtk.Orientation.VERTICAL, 8) {
				margin_top = 24,
				margin_bottom = 18,
				margin_start = 18,
				margin_end = 18,
				hexpand = true
			};
			this.footer.append(this.addresses_label);
			this.footer.append(name_group);
			this.footer.append(this.remove_hold);
			this.body = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true
			};
			this.body.append(this.places);
			this.body.append(this.footer);
			page.append(this.body);
			this.map.connect(() => {
				this.fill();
			});
		}

		/**
		 * Attach this page to the window registration page and session.
		 *
		 * Reads {@link Window.register_page} and
		 * {@link Application.rpc}. Bulk visibility follows
		 * that page. A live {@link Session} paints
		 * {@link reconnect} from {@link Session.link}.
		 * ''DOWN'' expands {@link reconnect} at the top.
		 * Any other link collapses it. After the watch is
		 * attached, {@link GLib.Object.notify_property} fires
		 * the current link once.
		 */
		public void connect()
		{
			this.window.register_page.notify["bulk-on"].connect(() => {
				this.bulk_row.visible = this.window.register_page.bulk_on;
				var waiting = this.window.register_page.pending.queue.store.get_n_items();
				this.bulk_count.label = waiting.to_string();
				this.bulk_label.label = "Bulk registration active";
				this.bulk_row.css_classes = { "dashboard-issue", "dashboard-bulk" };
				if (waiting > 0) {
					this.bulk_row.css_classes = { "dashboard-issue", "dashboard-critical" };
				}
			});
			this.window.register_page.pending.queue.store.items_changed.connect(() => {
				var waiting = this.window.register_page.pending.queue.store.get_n_items();
				this.bulk_count.label = waiting.to_string();
				this.bulk_row.css_classes = { "dashboard-issue", "dashboard-bulk" };
				if (waiting > 0) {
					this.bulk_row.css_classes = { "dashboard-issue", "dashboard-critical" };
				}
			});
			var session = this.window.app.rpc as Argus.Controller.Session;
			if (session == null) {
				return;
			}
			session.notify["link"].connect(() => {
				switch (session.link) {
					case Argus.Controller.Session.Link.UP:
						this.reconnect.visible = false;
						break;

					case Argus.Controller.Session.Link.DIALING:
					case Argus.Controller.Session.Link.WAITING:
						this.reconnect.visible = false;
						break;

					case Argus.Controller.Session.Link.DOWN:
						this.reconnect.visible = true;
						this.reconnect.sensitive = true;
						this.reconnect.label = "Reconnect";
						break;
				}
			});
			session.notify_property("link");
		}

		/**
		 * Show the open company from the dashboard store.
		 *
		 * The company comes from the window. The version comes
		 * from the server hello. Counts, platform rows, and
		 * issue rows come from {@link Window.dashboard_store}.
		 * This paint does not fetch.
		 */
		private void fill()
		{
			this.company_name.label = this.window.server.title;
			this.company_name.visible = this.window.server.title != "";
			var live = this.window.app.rpc as Argus.Controller.Session;
			this.version_label.label = "";
			this.version_label.visible = false;
			if (live != null && live.hello != null &&
				live.hello.version != null && live.hello.version != "") {
				this.version_label.label = live.hello.version;
				this.version_label.visible = true;
			}
			var demo = this.window.server.name == Argus.Controller.Demo.COMPANY;
			this.footer.visible = !demo;
			this.addresses_label.label = this.window.server.addresses_subtitle;
			this.addresses_label.visible = this.window.server.addresses_subtitle != "";
			this.name_entry.text = this.window.server.default_display_name(this.window.host);
			var summary = this.window.dashboard_store.data.assets.to_string() + " Assets";
			if (this.window.dashboard_store.platforms.get_n_items() > 0) {
				summary = summary + " (";
				for (var i = 0; i < this.window.dashboard_store.platforms.get_n_items(); i++) {
					if (i > 0) {
						summary = summary + ", ";
					}
					var platform = (Argus.Shared.SQV.DashboardPlatform)
						this.window.dashboard_store.platforms.get_item(i);
					summary = summary + platform.count.to_string() + " " + platform.name;
				}
				summary = summary + ")";
			}
			this.assets_summary.label = summary;
			var updates = this.window.dashboard_store.data.updates;
			this.updates_count.label = updates.to_string() + " Updates";
			this.updates_pill.css_classes = { "dashboard-pill", "pill-zero" };
			if (updates > 0) {
				this.updates_pill.css_classes = { "dashboard-pill", "pill-hot" };
			}
			var critical = this.window.dashboard_store.data.critical_count;
			var warnings = this.window.dashboard_store.data.warning_count;
			this.critical_count.label = critical.to_string() + " Critical";
			this.warnings_count.label = warnings.to_string() + " Warning";
			this.critical_pill.css_classes = { "dashboard-pill", "pill-zero" };
			if (critical > 0) {
				this.critical_pill.css_classes = { "dashboard-pill", "pill-hot" };
			}
			this.warnings_pill.css_classes = { "dashboard-pill", "pill-zero" };
			if (warnings > 0) {
				this.warnings_pill.css_classes = { "dashboard-pill", "pill-warm" };
			}
			this.critical_area.visible = critical > 0;
			this.warnings_area.visible = warnings > 0;
		}
	}
}
```

### Phase 13 — window attach

- Why: the window currently passes the registration page and the session into two dashboard methods. The dashboard store belongs on the window.
- Where: create the store before the dashboard page. Drop `watch_bulk`. Call `dashboard.connect()` once after the registration page exists and the session attach block. Load the store when the window opens.

#### Add — `controller/Window.vala` after `public Tab.Dashboard dashboard;`

```vala
		/**
		 * Company dashboard slices for this window.
		 *
		 * The dashboard page paints from this store.
		 */
		public Store.Dashboard dashboard_store;
```

#### Add — `controller/Window.vala` before `this.dashboard = new Tab.Dashboard(this);`

```vala
			this.dashboard_store = new Store.Dashboard(this.app);
```

#### Add — `controller/android/Window.vala` after `public Tab.Dashboard dashboard;`

```vala
		/**
		 * Company dashboard slices for this window.
		 *
		 * The dashboard page paints from this store.
		 */
		public Store.Dashboard dashboard_store;
```

#### Add — `controller/android/Window.vala` before `this.dashboard = new Tab.Dashboard(this);`

```vala
			this.dashboard_store = new Store.Dashboard(this.app);
```

#### Remove — `controller/Window.vala` after `this.register_page = new Tab.Register.Agent(this);`

```vala
			this.dashboard.watch_bulk(this.register_page);
```

#### Remove — `controller/Window.vala` inside the session attach block

```vala
				this.dashboard.connect(session);
```

#### Add — `controller/Window.vala` after the session attach `if` block, before `this.app.rpc.notification.connect`

```vala
			this.dashboard.connect();
			this.dashboard_store.dirty = true;
			this.dashboard_store.load.begin();
```

#### Remove — `controller/android/Window.vala` after `this.register_page = new Tab.Register.Agent(this);`

```vala
			this.dashboard.watch_bulk(this.register_page);
```

#### Remove — `controller/android/Window.vala` inside the session attach block

```vala
				this.dashboard.connect(session);
```

#### Add — `controller/android/Window.vala` after the session attach `if` block, before `this.app.rpc.notification.connect`

```vala
			this.dashboard.connect();
			this.dashboard_store.dirty = true;
			this.dashboard_store.load.begin();
```

### Phase 14 — `controller/resources/style.css`

- Why: pills, issue boxes, demo row, and the red hold button need the lighter mockup colours.
- Where: after `label.dashboard-place`.

#### Add — after `label.dashboard-place` in `controller/resources/style.css`

```css
button.dashboard-pill {
	border-radius: 999px;
	padding: 2px 10px;
	min-height: 24px;
	box-shadow: none;
	cursor: pointer;
}

.dashboard-pill.pill-hot {
	background-color: #f8d7da;
	color: #c01c28;
}

.dashboard-pill.pill-warm {
	background-color: #fff3cd;
	color: #9a7b00;
}

.dashboard-pill.pill-zero {
	background-color: #ececec;
	color: #5e5c64;
}

button.dashboard-issue {
	border-radius: 12px;
	padding: 10px 12px;
	box-shadow: none;
	cursor: pointer;
}

button.dashboard-critical {
	background-color: #fdecee;
	color: #1c1c1c;
	border-left: 4px solid #c01c28;
}

button.dashboard-warning,
button.dashboard-bulk {
	background-color: #fff8e1;
	color: #1c1c1c;
	border-left: 4px solid #f5c211;
}

.dashboard-demo {
	background-color: #fff8dc;
}

.dashboard-remove.hold-button,
.dashboard-remove.hold-button button {
	background-color: #c01c28;
	background-image: none;
	color: #ffffff;
}

.dashboard-remove.hold-button label,
.dashboard-remove.hold-button image {
	color: #ffffff;
}
```

### LLM

- ℹ️ Opened 2027-01-01 from the dashboard mockup request. Documentation only. No product changes.
- ℹ️ Mockup file: `docs/mockups/company daskboard.webp`. Converted copy used for reading: `/tmp/argus-mockups/company-daskboard.png`.
- ℹ️ Company switching mockup: `docs/mockups/company navigation on left menu.webp`. Converted copy: `/tmp/argus-mockups/company-navigation-on-left-menu.png`.
- ℹ️ Other mockups in that folder are the companies overview, not this page.
- ℹ️ Tree version is **0.1.168**.
- ℹ️ User said mobile first, then desktop two-column issues and two-column place links.
- ℹ️ User asked to keep existing subtext for Distributables, Tasks, and Repositories. Scripts already has `Scripts that can be run on the assets`.
- ✔️ Bird on the right. Large centred logo goes.
- ✔️ Company switching is the left company menu from the navigation mockup. The left arrow on the company name opens it.
- ✔️ Pencil to the right of the company name edits the name on the dashboard. The footer no longer holds that edit.
- ✔️ Issue row: machine, `view_check_label`, elapsed in brackets, ellipsized `view_status_output`.
- ✔️ Issue rows are not tappable. The critical box opens the critical filter. The warning box opens the warning filter.
- ✔️ Show the first five rows in each box. Pills keep the full counts.
- ✔️ Company picker lists saved companies and Demo Mode. Demo Mode is very light yellow.
- ✔️ Left menu shows `Add company` with a right arrow. The tap stays unwired.
- ℹ️ Add company wiring: [`docs/bugs/2027-01-01-FEATURE-add-company.md`](2027-01-01-FEATURE-add-company.md).
- ✔️ Do not show the demo hint. Leave `Server.hint` unchanged.
- ✔️ Footer: addresses, full-width red hold `Deregister and Disconnect company` with a trash icon.
- ✔️ Demo Mode hides the pencil and the deregister button.
- ✔️ Keep Settings until the user says to remove it.
- ✔️ One `Dashboard.connect()` reads `window.register_page` and `window.app.rpc`. `watch_bulk` goes.
- ✔️ `MonitorState.view_elapsed` and `view_issue_line` own the dashboard row text.
- ✔️ Issue boxes use the dashboard store nested arrays, a slice of five, and `Gtk.ListView`.
- ✔️ Dashboard data lives on `Window.dashboard_store`. Opening the page does not fetch.
- ✔️ One `Dashboard.load` SQV when the store is dirty. Nested platform and issue arrays are ListStores.
- ✔️ Updates count uses live `pkgs_status == 0`.
- 💩 Desktop places: Distributables | Tasks, Repositories | Scripts, Agents / Controllers on the left of the last row.
- 🚫 Mockup top bar, back chevron, and `Argus RM Controller` as the page title.
- 🚫 Mockup place subtext. Keep the current sentences.
- 🚫 One box per issue.
- 🚫 Blue Assets tile on the new layout.
- 🚫 Large centred dashboard logo.
- 🚫 Demo hint on this page.
- 🚫 Down arrow and bottom company dialog. Company switching is the left menu.
- 🚫 Company-name edit on the dashboard footer.
- 🚫 Demo Mode disconnect or pencil on the dashboard.
- ⏳ Phase 1 still proposes the old bottom dialog. Rewrite those fences for the left menu, including the unwired Add company arrow.
- ⏳ Dashboard company-row fences still show the down arrow and the footer name entry.
- 🚫 Nested elapsed formatting in `Dashboard.fill`.
- 🚫 Looping over issue rows in `Dashboard.fill`.
- 🚫 Fetching dashboard counts or issues from `Dashboard.fill` or `map`.
- 🚫 `watch_bulk` and `connect(session)`.
- ⏳ Do not apply product code until the proposal is approved.
