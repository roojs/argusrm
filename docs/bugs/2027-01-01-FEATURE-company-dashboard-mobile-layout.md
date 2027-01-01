# Narrow company dashboard should follow the company layout, with desktop using two columns for issues and places

**Status:** ✔️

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
- 🔷 The bottom footer is a full-width hold button with the trash icon on the left.
- 🔷 The IP addresses use the lesser font grade.
- 🔷 Should the footer put `Server IP addresses` as a grade headline, with the long list underneath?
- 🔷 Do not put the left company menu ASCII in this plan. That belongs to the next phase.
- 🔷 Do not add a Companies dialog. Company switching is not this plan.
- 🔷 The next phase uses the left nav for company switching.
- 🔷 For now the main dashboard has no company switching.
- 🔷 The footer heading is `Server IP addresses`.
- 🔷 That heading and the address list are soft gray tertiary text. They are not dark. The user does not act on them.
- 🔷 This is not a dashboard SQV. It is the SQV for Company.
- 🔷 Company information will not change very often. The company detail may change. Assets may update. Updates may update.
- 🔷 Platform is the OS name and the number of machines, for example Windows and that count. Platforms will not change much.
- 🔷 Critical issues, warnings, and updates are the things that change. Those need to be separate.
- 🔷 There is an initial fill of this data. Future fills are specific parts.
- 🔷 When those parts change, update progressively. Do not clear the list and reload it. Iterate, then add and remove. The visual list is a data store refreshed with add and remove.
- 🔷 The dashboard will become company dashboard. Dashboard is reserved for the overview dashboard which will come later. Rename dashboard to company dashboard.
- 🔷 The server IP addresses should be a horizontal list like it currently is. This wraps if it is long.
- 🔷 A Company store would be a list of companies. Do not store one company there.
- 🔷 Store CompanyPlatform and MonitorState as separate stores. The dashboard can hold the counts. Those counts are small.
- 🔷 Do not search a list with a nested loop. Match the existing store walk.
- 🔷 Assets, updates, critical, and warning counts stay on `CompanyDetail`. The dashboard reads those values. It does not keep its own copies.
- 🔷 Construct a company dashboard for each company. Show and hide the dashboard for the picked company. Do not unbind that company's data when the pick changes.
- 🔷 A dashboard button widget is the place link. It shows the name and the current subtext.
- 🔷 A dashboard monitor widget owns one issue list. It hides while that list is empty.
- 🔷 Connections return early. A table name may use `switch`. A session link uses `if` and return.
- 🔷 Platform counting sits at the end of `fill`. No platform rows returns after the asset count.
- 🔷 The registration page `bulk-on` flag is the open company's desk. Each company dashboard keeps its own bulk state from that company's session.
- 🔷 Bulk registration status should be part of the company SQV.
- 🔷 Do not tie Registration to the company dashboard. Those two stay disconnected.

### Success scenario

- The header is `Argus RM Controller - Company Dashboard`. The mockup back-title bar is unused.
- This page is the company dashboard. The name Dashboard is left for the later overview dashboard.
- Narrow company dashboard, top to bottom:
  - The company name and a pencil on the left. The bird mark sits on the right. This page does not switch company.
  - Version.
  - Asset summary, for example `11 Assets (8 Debian, 3 Windows)`.
  - Bulk registration active, only while that desk is open, styled like a critical-issue row.
  - Small pills for Critical, Warning, and Updates, colour coded, lighter than the current solid tiles.
  - One box of critical items, at most five rows. Rows are not tappable. A tap on the box opens Monitoring with the critical filter.
  - One box of warnings, only when warnings exist, at most five rows. A tap on the box opens Monitoring with the warning filter.
  - Distributables, Tasks, Repositories, Scripts, with the current subtext.
  - Agents / Controllers, with subtext `Add or remove agents or controllers`.
  - Footer with soft-gray `Server IP addresses`, then the addresses as one wrapping horizontal comma-separated line in the same tertiary gray, then a full-width red hold button `Deregister and Disconnect company` with the trash icon on the left.
- Each issue row is `view_machine`, then `view_check_label`, then the elapsed time in brackets, then `view_status_output`, ellipsized.
- Demo Mode hides the pencil and the deregister button.
- The demo hint is not shown. `Server.hint` stays unchanged.
- The pencil edits the company name on the company dashboard.
- Settings stays as it is. Company switching stays on Settings until the left-nav phase.
- The large centred logo, the blue Assets tile, the Updates tile, the Critical issues tile, the Warnings tile, the bulk square, and the Switch company text button are gone on this layout.
- Desktop uses the same page. Critical and warnings sit in two columns. The five place links sit in two columns.
- Reconnect still appears at the top after give-up.
- Opening the company dashboard paints from the counts and the window lists. It does not start the company fetch.
- The first fill is one `Company.load` when the company session is up. That reply holds assets, platforms, updates, critical issues, warnings, and bulk registration status.
- Later fills ask only for the part that changed. `Company.assets` is the asset count and platform rows. `Company.updates` is the updates count. `Company.issues` is the critical and warning rows.
- Platform rows are the OS name and the machine count. The asset summary line is built from those rows.
- Nested platform, critical, and warning lists stay on their stores. A later fill adds, removes, and updates rows. It does not clear the store and append the reply again.
- A row that is still present stays on the list. A new row is added. A gone row is removed.
- Bulk visibility follows `CompanyDetail.bulk_on`. The caption follows `CompanyDetail.auto_accept`. The waiting count follows `CompanyDetail.waiting`.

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
  - The footer hold button is full width, with the trash icon on the left.
  - IP addresses use the lesser font. A `Server IP addresses` headline may sit above the list.
  - The heading is `Server IP addresses`. Heading and list are soft gray tertiary text, not dark.
  - Do not put the left company menu ASCII in this plan.
  - Do not add a Companies dialog. No company switching on this dashboard yet.
  - Left nav company switching is the next phase.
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
  - Company information will not change very often. Company detail may change, including assets and updates.
  - Platform is the OS name and the number of machines. Platforms will not change much.
  - Critical issues, warnings, and updates change more, so those parts stay separate.
  - Initial fill of this data. Future fills are specific parts.
  - When those parts change, update the list store progressively with add and remove. Do not clear and reload.
  - Rename this dashboard to company dashboard. Dashboard is reserved for the later overview dashboard.
  - Server IP addresses stay a horizontal list like the current Settings subtitle. The line wraps when it is long.
  - Bulk registration status should be part of the company SQV.
  - Do not tie Registration to the company dashboard.
- Tool calls
  - Read [`docs/mockups/company daskboard.webp`](../mockups/company%20daskboard.webp).
  - Read [`docs/mockups/company navigation on left menu.webp`](../mockups/company%20navigation%20on%20left%20menu.webp).
  - Read [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala).
  - Read [`controller/resources/style.css`](../../controller/resources/style.css) dashboard rules.
  - Read [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) company list, name edit, and hold remove.
  - Read [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) for the bottom dialog and close cross.
  - Read the `elapsed` renderer in [`controller/tab/Base.vala`](../../controller/tab/Base.vala).
- Observable outcome
  - The company dashboard is in the tree. Phases 1 to 18 are applied.
  - Bulk registration status lives on `CompanyDetail`. Registration does not write the company dashboard.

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
- [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `addresses` is one host per line. `addresses_subtitle` joins those hosts with `", "`. Settings shows that subtitle on one line.
- [`controller/widget/HoldButton.vala`](../../controller/widget/HoldButton.vala) defaults to `user-trash-symbolic`. A short press emits `short_click`. A finished hold emits `confirmed`.
- [`controller/dialog/EditMonitor.vala`](../../controller/dialog/EditMonitor.vala) is an `Adw.Dialog` with fixed `content_height` 520. Its header close is `window-close-symbolic`. On Android that dialog presents from the bottom.
- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) `fill` already loads `Agent.list`, `SystemInfo.list`, and `MonitorCheck.issues` when the page maps. Issue rows carry `view_machine`, `view_check_label`, `view_status_output`, and `view_issue_since_ts`.
- There is no company SQV. [`shared/SQV/MachineGeneral.vala`](../../shared/SQV/MachineGeneral.vala) is the existing one-call nested-object pattern.
- Current dashboard refresh runs only while the page is mapped, from `db_changed` and `event.agent`.
- Current dashboard `fill` counts updates when `pkgs_status == 2`. Live `SystemInfo.list` uses `0` for updates waiting. Assets already treats `0` as updates waiting.
- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) `issues` orders by hostname, computer name, then check name.
- Critical and Warnings tiles call `monitoring_page.show_issues(...)`. Updates opens Assets Software. The bulk square opens Registration and `focus_pending()`.
- [`docs/mockups/company daskboard.webp`](../mockups/company%20daskboard.webp) shows company plus arrow, bird on the right, version and asset summary, three pills, one critical row, then the four place links. It does not show bulk registration, Agents / Controllers, or a company footer. Its top bar is a back title, which this report leaves unused.
- [`docs/mockups/company navigation on left menu.webp`](../mockups/company%20navigation%20on%20left%20menu.webp) is a left company menu over a dimmed dashboard. The menu title is `Argus RM Controller` with the version under it. `COMPANIES (6)` heads the list. The open company shows Active. Other companies show a right chevron. Demo Mode is the yellow row. `Add company` sits at the bottom of the menu.
- [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala) `CompanyDetail` holds assets, updates, critical count, warning count, platforms, critical rows, and warning rows. It has no bulk fields.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) keeps `bulk_on`, `auto_accept`, and `waiting` on the page. `bulk` asks `Offering.is_bulk_open` and `Offering.is_auto_accept`. `fill` paints the bulk row from those page fields.
- [`server/SQV/Company.vala`](../../server/SQV/Company.vala) `load` fills the database slices and sets issue `peer`. It does not copy `Offering.Network.pending`, `polling`, or `auto_accept`.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `is_bulk_open` is true while `pending` and not `polling`. `is_auto_accept` reads `network.auto_accept`. Waiting machines are `agent_pending` rows.
- [`controller/Demo/Rows.vala`](../../controller/Demo/Rows.vala) `company` returns `fill` with no bulk flags. [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala) keeps `bulk_open` and `bulk_auto` for the Offering calls.
- [`controller/Window.vala`](../../controller/Window.vala), [`controller/android/Window.vala`](../../controller/android/Window.vala), [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala), and [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala) call `company_dashboard.bulk`. Pending `show_auto` writes `company_dashboard.auto_accept` and the bulk caption.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) bulk `open` replies to the caller and does not broadcast. [`docs/rpc-commands.md`](../../docs/rpc-commands.md) `event.pair` has `closed`, `auto`, `pending`, `completing`, and `rejected`. There is no open action.
- [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala) bulk `Offering.open` sets `bulk_open` and later sends sample `pending` rows. Bulk `Offering.close` clears the flags and sends no `event.pair` `closed`.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- ASCII, narrow company dashboard

```text
+------------------------------------------+
| Argus RM Controller - Company Dashboard  |
+------------------------------------------+
| texon  [pencil]                      bird |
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
| Server IP addresses                      |
| 10.0.0.12, 10.0.0.13                     |
| [trash] Deregister and Disconnect        |
+------------------------------------------+
```

- Layout, narrow
  - Keep reconnect at the top.
  - Left-align the body. Drop the large logo and the square tile grid.
  - Company row: company name, pencil, then bird `org.roojs.ArgusController` on the right.
  - This page does not switch company. Left-nav switching is the next phase.
  - The pencil edits the company name on the company dashboard. Demo Mode hides the pencil.
  - Do not show the demo hint.
  - Version on its own line, from the hello version.
  - Asset summary on its own line: registered non-controller count, then the platform breakdown in parentheses.
  - Optional bulk row, same chrome as a critical-issue row, visible only while that company's `bulk_on` is true. Caption stays `Bulk registration active`. Waiting count stays on that row. Tap opens Registration pending. The registration page `bulk-on` flag is not the source.
  - Pill row: Critical, Warning, Updates. Light tinted capsules. Zero stays muted. Critical and Warning pills open the matching Monitoring filter. Updates still opens Assets Software.
  - Critical box: `Widget.DashboardMonitor` with critical chrome. It owns that company's critical store and shows the first five rows. Hidden while that list is empty. The box is one tap target and opens the critical filter.
  - Warning box: same widget with warning chrome. Hidden while that list is empty. The box opens the warning filter.
  - Issue row text comes from `MonitorState.view_issue_line`: machine, check label, elapsed in brackets, then status output. The label ellipsizes.
  - Each `DashboardMonitor` owns its `Store.MonitorState` list. Those stores add and remove rows. They are not cleared on a later fill.
  - Place list: `Widget.DashboardButton` for Distributables, Tasks, Repositories, Scripts, with the current subtext. Then Agents / Controllers with subtext `Add or remove agents or controllers`.
  - Footer: heading `Server IP addresses`, then `server.addresses_subtitle` as one horizontal comma-separated line. The label wraps when the line is long. Heading and list use `dim-label` soft gray. They are tertiary and not actionable.
  - Then a full-width red hold button `Deregister and Disconnect company` with `user-trash-symbolic` on the left. Hold runs `win.deregister`. Demo Mode hides the footer.
- Layout, desktop
  - Same order and the same widgets.
  - Critical box and warning box sit side by side.
  - The five place links sit in two columns. Agents / Controllers sits on the left of the last row.
- Data
  - Company name, version, and server IP addresses stay on the window and the session. They are not this SQV.
  - New SQV [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala). `CompanyDetail` holds asset count, updates count, critical count, warning count, nested `CompanyPlatform` rows, nested critical `MonitorState` rows, and nested warning `MonitorState` rows.
  - Nested platform row is `CompanyPlatform`: `name` and `count`. `name` is the OS, for example `Windows`. `count` is how many machines use it.
  - Nested issues are `MonitorState` rows. The dashboard shows the first five of each nested issue array. Warning rows include Warning and Unknown, as the current dashboard does.
  - Shared `Company.fill` fills the whole object from the company database. Later reads are `Company.fill_assets`, `Company.fill_updates`, and `Company.fill_issues`. RPC handlers are `load`, `assets`, `updates`, and `issues`. Vala has no overloaded methods, so the query name and the RPC name stay different. Server [`server/SQV/Company.vala`](../../server/SQV/Company.vala) answers those calls. Demo Mode uses the same shared reads.
  - No `Store.Company`. A Company store would hold companies.
  - Each `CompanyDashboard` owns that company's `company_detail` and `platforms`.
  - Each dashboard owns a critical `DashboardMonitor` and a warning `DashboardMonitor`. Each of those widgets owns its issue store.
  - `company_detail` is the `CompanyDetail` object. Counts stay on that object.
  - The company dashboard holds the dirty flags and the fetch. `fill` reads the counts from `company_detail`.
  - This plan constructs the dashboard for the open company. The next phase constructs one dashboard per company and shows the picked one. Hidden dashboards keep their bindings.
  - First fill runs when the company window opens. That fill is `Company.load`.
  - Later fills ask only for the dirty part. `event.agent` accepted or removed, and `db_changed` for `SystemInfo` or `OsVersion`, mark assets dirty. `db_changed` for `OsVersion` or `PackageUpdates` marks updates dirty. `event.agent` removed and `controller.monitor_checked` mark issues dirty. Refresh does not wait for the dashboard to be mapped.
  - A later fill walks the matching store. A missing row is removed. A new row is added. A changed row is replaced in place. The store is not cleared.
  - Issue rows match on `check_id`. Platform rows match on `name`.
  - Company dashboard `fill` paints from that dashboard's `company_detail` and lists. Map does not fetch.
  - `fill` paints the platform breakdown last. No platform rows returns after `N Assets`.
  - `CompanyDetail` holds `bulk_on`, `auto_accept`, and `waiting`. The dashboard reads those values. It does not keep its own copies.
  - Shared `Company.fill` counts `agent_pending` into `waiting`. Bulk open and auto accept are live desk flags, not table rows. Server `Company.load` copies them from `Offering.Network`. Demo Mode copies them from the sample session.
  - Registration does not write the company dashboard. Current, Pending, and `check_bulk_open` leave `company_dashboard` alone.
  - The dashboard hears bulk changes on the company session. `event.pair` writes `company_detail`. Bulk `Offering.open` broadcasts `event.pair` action `open`. Demo Mode sends the same `open` and `closed` notices.
  - `CompanyDashboard.bulk` goes. `fill` stays private.
  - Updates count uses `pkgs_status == 0`, the live `SystemInfo.list` code for updates waiting.
  - Keep
  - Header bar with title and menu only. The title becomes `Argus RM Controller - Company Dashboard`.
  - Settings page.
  - reconnect, registered non-controller assets, platform breakdown, and warning rows that include Unknown.
  - Current place destinations.
  - `Server.hint` text.
- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) becomes [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala). Class `Tab.CompanyDashboard`. Window field `company_dashboard`. Place key `company-dashboard`. Place title `Company Dashboard`.
- `CompanyDashboard` drops `watch_bulk`. `connect` takes no arguments. It reads `this.window.app.rpc`. Bulk state comes from `company_detail`, not from `register_page`.
- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) gains `view_elapsed` and `view_issue_line`.
- Named methods: `CompanyDetail.rpc_register`, `CompanyPlatform.rpc_register`, `Shared.SQV.Company.rpc_register`, `Shared.SQV.Company.init_db`, `Shared.SQV.Company.fill`, `Shared.SQV.Company.fill_assets`, `Shared.SQV.Company.fill_updates`, `Shared.SQV.Company.fill_issues`, `Shared.SQV.Company.load`, `Shared.SQV.Company.assets`, `Shared.SQV.Company.updates`, `Shared.SQV.Company.issues`, `Server.SQV.Company.rpc_register`, `Server.SQV.Company.load`, `Server.SQV.Company.issues`, `Store.CompanyPlatform.apply`, `Store.MonitorState.apply`, `Widget.DashboardButton`, `Widget.DashboardMonitor`, `CompanyDashboard.load`, `CompanyDashboard.on_notification`, `Demo.Rows.company`, `Demo.Rows.company_assets`, `Demo.Rows.company_updates`, `Demo.Rows.company_issues`.
- `CompanyDashboard.load` is the one fetch. The list stores only apply rows.

### ✔️ Phase 1 — `shared/SQT/MonitorState.vala`

- Why: the dashboard line and elapsed text belong on the issue object.
- Where: after `view_issue_since_ts`.
- Applied: `view_elapsed` and `view_issue_line`.

### ✔️ Phase 2 — `shared/SQV/Company.vala`

- Why: the first fill needs one company object. Later fills need the changing parts on their own.
- Where: new file.
- Applied: [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala).
- Query methods are `fill`, `fill_assets`, `fill_updates`, and `fill_issues`. RPC handlers keep `load`, `assets`, `updates`, and `issues`.

### ✔️ Phase 3 — shared SQV lists

- Why: the new SQV must compile, register, and appear in valadoc.
- Where: after `MachineGeneral` in the shared lists and `rpc_register`.
- Applied: `shared/meson.build`, `docs/meson.build`, and `shared/SQV/namespace.vala`.

### ✔️ Phase 4 — `server/SQV/Company.vala`

- Why: the server answers the company reads.
- Where: new file.
- Applied: [`server/SQV/Company.vala`](../../server/SQV/Company.vala).

### ✔️ Phase 5 — server SQV lists

- Why: the server must compile and register the new handler.
- Where: after `MachineGeneral` in the server lists and `SQV` namespace.
- Applied: `server/meson.build`, `docs/meson.build`, and `server/SQV/namespace.vala`.

### ✔️ Phase 6 — platform and issue stores

- Why: a Company store would hold companies. Platforms and issue rows are lists. Each list is its own store. Counts stay on `CompanyDetail`.
- Where: new files.
- Applied: [`controller/store/CompanyPlatform.vala`](../../controller/store/CompanyPlatform.vala) and [`controller/store/MonitorState.vala`](../../controller/store/MonitorState.vala).

### ✔️ Phase 7 — controller store lists

- Why: the new stores must compile and appear in valadoc.
- Where: after `MachineGeneral` in the controller lists.
- Applied: `controller/meson.build` and `docs/meson.build`.

### ✔️ Phase 8 — `docs/rpc-commands.md`

- Why: a new call belongs in the command list.
- Where: after `MachineGeneral.detail`.
- Applied: [`docs/rpc-commands.md`](../../docs/rpc-commands.md).

### ✔️ Phase 9 — Demo Mode

- Why: Demo Mode answers controller calls locally.
- Where: `controller/Demo/Session.vala` and `controller/Demo/Rows.vala`.
- Applied: `Company.load`, `Company.assets`, `Company.updates`, and `Company.issues`.

### ✔️ Phase 10 — dashboard widgets

- Why: the place links repeat the same name and subtext button. The critical and warning boxes repeat the same list. Each box hides while that list is empty.
- Where: new files under `controller/widget/`.
- Applied: [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala) and [`controller/widget/DashboardMonitor.vala`](../../controller/widget/DashboardMonitor.vala).

### ✔️ Phase 11 — widget lists

- Why: the new widgets must compile and appear in valadoc.
- Where: after `MachineDrop` in the controller lists.
- Applied: `controller/meson.build` and `docs/meson.build`.

### ✔️ Phase 12 — `controller/tab/CompanyDashboard.vala`

- Why: this page is the company dashboard. Dashboard is reserved for the later overview. Each dashboard owns that company's detail, platforms, and the two monitor widgets.
- Where: new file. The old `Dashboard.vala` leaves the build.
- Applied: [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala).

### ✔️ Phase 13 — window, tabs, and lists

- Why: the window currently passes the registration page and the session into two dashboard methods. Each company dashboard owns that company's lists and bulk state. The place is the company dashboard.
- Where: rename the page field, key, and title. Drop `watch_bulk`. Call `company_dashboard.connect()` once after the session attach block. Load when the window opens. Local bulk open and stop ask `company_dashboard.bulk`.
- Applied: `controller/Window.vala`, `controller/android/Window.vala`, `controller/TabList.vala`, `controller/tab/Register/Pending.vala`, `controller/tab/Register/Current.vala`, `controller/meson.build`, `docs/meson.build`. `controller/tab/Dashboard.vala` is removed.

### ✔️ Phase 14 — `controller/resources/style.css`

- Why: pills, issue boxes, place links, demo row, and the red hold button need the lighter mockup colours.
- Where: after `label.dashboard-place`.
- Applied: [`controller/resources/style.css`](../../controller/resources/style.css).

### ✔️ Phase 15 — bulk status on `CompanyDetail`

- Why: counts stay on `CompanyDetail`. Bulk open, auto accept, and the waiting count are company status. The dashboard should read them from that object.
- Where: [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala), [`server/SQV/Company.vala`](../../server/SQV/Company.vala), [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala), [`docs/rpc-commands.md`](../../docs/rpc-commands.md).
- Applied: `CompanyDetail.bulk_on`, `auto_accept`, and `waiting`. Shared `fill` counts `agent_pending`. Server `load` and Demo `Company.load` set the desk flags.

### ✔️ Phase 16 — `CompanyDashboard` reads `company_detail`

- Why: the page currently keeps its own bulk copies and asks Offering. Those values belong on `company_detail`.
- Where: [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala).
- Applied: dashboard bulk fields and `bulk` are gone. `fill` reads `company_detail`. `event.pair` `open` sets bulk open.

### ✔️ Phase 17 — Registration leaves the company dashboard alone

- Why: Registration and the company dashboard stay disconnected. Current, Pending, and the window must not write dashboard fields or call dashboard methods.
- Where: [`controller/Window.vala`](../../controller/Window.vala), [`controller/android/Window.vala`](../../controller/android/Window.vala), [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala), [`controller/tab/Register/Pending.vala`](../../controller/tab/Register/Pending.vala).
- Applied: those files no longer call or write `company_dashboard` for bulk status.

### ✔️ Phase 18 — bulk open notice on the company session

- Why: bulk `Offering.open` currently tells only the caller. After Registration stops writing the dashboard, the dashboard needs a session notice. `event.pair` `closed` and `auto` already work that way.
- Where: [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala), [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala), [`docs/rpc-commands.md`](../../docs/rpc-commands.md), [`docs/rpc-upgrades.md`](../../docs/rpc-upgrades.md).
- Applied: bulk `Offering.open` broadcasts `event.pair` action `open`. Demo Mode sends `open` and `closed`.

### LLM

- ℹ️ Opened 2027-01-01 from the dashboard mockup request.
- ℹ️ Mockup file: `docs/mockups/company daskboard.webp`. Converted copy used for reading: `/tmp/argus-mockups/company-daskboard.png`.
- ℹ️ Company switching mockup: `docs/mockups/company navigation on left menu.webp`. Converted copy: `/tmp/argus-mockups/company-navigation-on-left-menu.png`.
- ℹ️ Other mockups in that folder are the companies overview, not this page.
- ℹ️ Tree version is **0.1.168**.
- ℹ️ User said mobile first, then desktop two-column issues and two-column place links.
- ℹ️ User asked to keep existing subtext for Distributables, Tasks, and Repositories. Scripts already has `Scripts that can be run on the assets`.
- ✔️ Bird on the right. Large centred logo goes.
- ✔️ This plan does not switch company. Left-nav switching is the next phase.
- ⏳ Pencil to the right of the company name edits the name on the dashboard. The footer no longer holds that edit.
- ✔️ Issue row: machine, `view_check_label`, elapsed in brackets, ellipsized `view_status_output`.
- ✔️ Issue rows are not tappable. The critical box opens the critical filter. The warning box opens the warning filter.
- ✔️ Show the first five rows in each box. Pills keep the full counts.
- ℹ️ Left company menu and Add company belong to the next phase. Add company report: [`docs/bugs/2027-01-01-FEATURE-add-company.md`](2027-01-01-FEATURE-add-company.md).
- ✔️ Do not show the demo hint. Leave `Server.hint` unchanged.
- ✔️ Footer: soft-gray `Server IP addresses`, wrapping horizontal `addresses_subtitle`, full-width red hold `Deregister and Disconnect company` with the trash icon on the left.
- ✔️ Demo Mode hides the pencil and the deregister button.
- ✔️ Keep Settings until the user says to remove it.
- ✔️ One `CompanyDashboard.connect()` reads `window.app.rpc`. `watch_bulk` goes.
- ✔️ `fill` paints platform rows last and returns when that list is empty.
- ✔️ Bulk registration status belongs on `CompanyDetail`. The dashboard reads those values.
- ✔️ `MonitorState.view_elapsed` and `view_issue_line` own the company dashboard row text.
- ✔️ Issue boxes use the window issue lists, a slice of five, and `Gtk.ListView`.
- ✔️ Each company dashboard owns that company's `company_detail` and lists. Opening the page does not fetch.
- ✔️ Issue lists now sit on the `DashboardMonitor` widgets. The dashboard still owns those widgets.
- ✔️ `Widget.DashboardButton` is the place link with the name and the current subtext.
- ✔️ `Widget.DashboardMonitor` owns one issue list and hides while that list is empty.
- ✔️ The next phase constructs one dashboard per company and shows the picked one. Hidden dashboards keep their bindings.
- 🚫 `Store.Company` for the open company. A Company store would hold companies.
- ✔️ The SQV is Company. First fill is `Company.load`. Later fills are `Company.assets`, `Company.updates`, and `Company.issues`.
- ✔️ Later list fills add, remove, and replace rows. They do not clear the store.
- ✔️ Store apply looks up the current row in a map. It does not search the list with a nested loop.
- ✔️ This page is `Tab.CompanyDashboard`. Dashboard is reserved for the later overview.
- ✔️ Updates count uses live `pkgs_status == 0`.
- 💩 Desktop places: Distributables | Tasks, Repositories | Scripts, Agents / Controllers on the left of the last row.
- 🚫 Mockup top bar, back chevron, and `Argus RM Controller` as the page title.
- 🚫 Mockup place subtext. Keep the current sentences.
- 🚫 One box per issue.
- 🚫 Blue Assets tile on the new layout.
- 🚫 Large centred dashboard logo.
- 🚫 Demo hint on this page.
- 🚫 Companies dialog, left company menu, and dashboard company switching in this plan.
- 🚫 Company-name edit on the dashboard footer.
- 🚫 Demo Mode disconnect or pencil on the dashboard.
- ⏳ Pencil click still needs a name-edit path on `CompanyDashboard`. The applied page shows the pencil and leaves it unwired.
- 🚫 Nested elapsed formatting in `CompanyDashboard.fill`.
- 🚫 Looping over issue rows in `CompanyDashboard.fill`.
- 🚫 Fetching company counts or issues from `CompanyDashboard.fill` or `map`.
- 🚫 Clearing a platform, critical, or warning store and appending the reply again.
- 🚫 `watch_bulk` and `connect(session)`.
- ✔️ Phases 1 to 18 are applied. Proposed code for those phases is removed from this report.
- 🚫 Registration writing `company_dashboard` fields or calling `company_dashboard.fill`.
- ✔️ Registration and the company dashboard stay disconnected.
- ✔️ Query methods are `fill`, `fill_assets`, `fill_updates`, and `fill_issues`. RPC handlers are `load`, `assets`, `updates`, and `issues`.
- ℹ️ Place links and issue boxes move into `controller/widget/` as `DashboardButton` and `DashboardMonitor`.
- ℹ️ Connections return early. `db_changed` keeps `switch` on the table name. Session link uses `if` and return.
- ℹ️ Registration page `bulk-on` is the open company's desk. Hidden company dashboards cannot read it.
- 💩 `waiting` moves onto `CompanyDetail` with `bulk_on` and `auto_accept`, because that count currently sits on the dashboard beside those flags.
- 💩 Reconnect `UP` sets `filled` false and runs `Company.load` again, so bulk status refreshes after the Offering ask goes.
- 💩 Bulk `Offering.open` broadcasts `event.pair` action `open`, because open currently tells only the caller and Registration must not write the dashboard.
- 💩 Demo bulk `Offering.close` sends `event.pair` `closed`, because Demo close currently sends no notice and Pending currently refreshes the dashboard.
- ℹ️ Server bulk `Offering.close` already sends `event.pair` `closed` two seconds later. After the disconnect, the local dashboard waits for that notice.
- ℹ️ Shared `Company.fill` can count `agent_pending`. Live `bulk_on` and `auto_accept` come from `Offering.Network` on the server, and from the Demo session flags.
- ℹ️ `Company.load` is unreleased in **0.1.168**. Adding fields to `CompanyDetail` does not need an `rpc-upgrades.md` entry for a shipped controller.
- ✔️ `ninja -C build` succeeded after phases 10 to 14.
- ✔️ `ninja -C build` succeeded after phases 15 to 18.
