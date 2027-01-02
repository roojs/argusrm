# Companies overview needs the standard header, collapsible company cards, and a Companies overview place

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Create a new bug for the companies overview. That page is `app dashboard.webp`.
- 🔷 The body of that mockup is correct. The header is not.
- 🔷 On mobile the header should be the standard hamburger with Argus RM Controller dash Companies.
- 🔷 On desktop the right title will be Companies overview.
- 🔷 The top part of the mobile layout that says Argus RM Controller, Admin Overview, 24 Companies can go. Remove it. The number of companies is not needed there.
- 🔷 The cards are collapsible. There would not be a dashboard icon on the right.
- 🔷 Clicking the name takes you to that company's dashboard.
- 🔷 Clicking expand or collapse on the right expands and collapses the card.
- 🔷 Companies that do not have any active critical or warning do not need a collapse.
- 🔷 Companies that do have critical or warnings are expanded by default, and they can be collapsed.
- 🔷 This is missing bulk registration open. It should appear where the dashboard is drawn at the moment, as a bright red warning.
- 🔷 Clicking the critical area or the warning area takes you to that company's critical or warning.
- 🔷 The buttons are the same tap and touch targets.
- 🔷 Left navigation is not part of this. That will be fixed later.
- 🔷 Add Companies overview at the top of the current left navigation, to take us to this layout.
- 🔷 The only difference between desktop and narrow is the double columns for critical and warning, and the horizontal positioning of the pills with the sum totals at the top.
- 🔷 Ignore the other layout issues on the mockup.
- 🔷 The desktop mockup has the logo on the right. Put that there.
- 🔷 On the left put 24 companies registered, 14 critical, 22 warnings, 0 updates, or whatever the live totals are.
- 🔷 That left-aligned totals line also goes on mobile, as a top bar above the cards.
- 🔷 The bug report should do the ASCII art and describe all of the changes.
- 🔷 Do not take the left navigation into account, apart from adding Companies overview at the top left.
- 🔷 From a data storage point of view, there will be a collection of companies.
- 🔷 Poll every five minutes all of the companies that are connected.
- 🔷 That poll is lightweight. It asks whether there is any difference since this date.
- 🔷 If there is a difference, the poll returns the data. If not, it just says no difference, to keep the traffic down.
- 🔷 That is the load method with a flag.
- 🔷 The server might need to store what it sent to the client controller, and when it sent it.
- 🔷 There is a whole layer of that in the plan to look at.
- 🔷 Have a widget for each company, bound to the company data.
- 🔷 Properties and class names are Companies, not overview. Visible text stays.
- 🔷 Controller `Store.Company` and a nested row subclass are not acceptable. That is inconsistent with the current design.
- 🔷 What is Dashboard monitor. That name is disconnected from the naming strategy and is meaningless.
- 🔷 Dashboard monitor was a terrible name. Do not reuse it for this overview. The designs are utterly different.
- 🔷 Dashboard issue is possibly what that company dashboard issue box should be called.
- 🔷 Poll every five minutes, and the first fill at start. Each company gets a new RPC session that is only there to pull the data. Then that session shuts down.
- 🔷 The company platform store owns the string rendering for the summary. `summary` is a method of that store.
- 🔷 Saved servers are not an iterable loop in the constructor. That is a `fill` method, based on signals on the store.
- 🔷 The tab is a list view bound to the store. Add and update on that list create the companies. Hooking that is not the tab's work beyond that bind.
- 🔷 `companies_place` and `companies_filter` do not make sense. That landing belongs on the switch that opens the new window.
- 🔷 An unchanged poll is a flag, not a reply message that says no difference.
- 🔷 Comparing the server name to the demo company name is ridiculous. There should be a flag on the server to say it is the demo company.
- 🔷 If there is more than one company in the system, the demo company will never appear on the dashboard.
- 🔷 The `CompanyDetail` comparison looks wrong. It should be a method, not a long list of comparisons. A `same` helper is probably needed.
- 🔷 Directory creation for the TLS file database does not belong in `pull`.
- 🔷 Certificates are stored in the secure environment so they would not end up on the file system.
- 🔷 If that code matches the current method for using the TLS certificate, that current method needs changing too.
- 🔷 Phase Two has grown into a massive unmanageable unviewable data dump. It needs to be broken up into two or three sub phases.
- 🔷 `this.critical = this.critical + detail.critical_count` should use `+=`.
- 🔷 Clearing the summary properties and building them up is risky. Count them out of band, then do one update. Building them on the properties will trigger lots of notifications.
- 🔷 We already had a demo indicator with the ID. The proposal added a new one.
- 🔷 That is not a user decision. That is a mistake in the proposal.
- 🔷 The sample company is documented on the ID as well.
- 🔷 Why did we make company a constant. That just seemed stupid.
- 🔷 Apply Phase Two, then clear the plan from the report.
- 🔷 A HashMap of `int64` should store an `int`, as this tree already does.
- 🔷 If that value is a timestamp, casting to `int` is not enough. Subtract a date, or say whether it is seconds.
- 🔷 Store the stamp as an `int` after subtracting two billion. Add two billion when reading it.
- 🔷 Apply Phase Two. That phase is closed. Delete the proposed code from the report.
- 🔷 The summary string should not need the number of assets passed in. The data from the row should give that information.
- 🔷 For the company card, it needs a couple of helpers.
- 🔷 Possibly `on_click` as a generic handler for all of the clicks.
- 🔷 An `on_notify` handler.
- 🔷 Add `using Argus.Shared.Monitoring` to the company card so the `CheckStatus` references are shorter.
- 🔷 Do not add `on_issue_clicked`. That helper is pointless.
- 🔷 What is the `key` being added on Dialog Bootstrap. Is it supposed to be `open_after`.
- 🔷 Why would a suggestion that has just been made be a user decision.
- 🔷 Call that Bootstrap field `open_after`.
- 🔷 Phase three is ready to go.

### Success scenario

- The current left navigation starts with `Companies overview`. Tapping that row opens this page.
- The rest of the current left navigation stays as it is.
- Narrow header is the standard hamburger and `Argus RM Controller - Companies`.
- Desktop content header is `Companies overview`.
- The mockup titles `Admin Overview · 24 Companies` and `Argus RM Controller` on the page body are gone.
- Above the cards, a left-aligned summary reads the live totals, for example `24 Companies registered` and `14 Critical · 22 Warnings · 0 Updates`.
- Desktop puts the bird on the right of that summary. Narrow keeps the same left-aligned totals above the cards.
- Each saved company, and Demo Mode, is a card widget bound to that company's stored data: name, asset summary, Critical and Warning pills, and the issue lists when that card is expanded.
- A poll whose `CompanyDetail.same` flag is true leaves that widget as it is. A fill with `same` false updates the bound widget. The overview does not rebuild the card list.
- There is no Dashboard link or Dashboard icon on the card.
- A tap on the company name opens that company's dashboard.
- A company with no active critical and no active warning has no expand control.
- A company with critical or warning starts expanded. The control on the right collapses and expands that card.
- While that company's bulk registration is open, a bright red warning sits on the right of the card, where the mockup currently draws Dashboard.
- A tap on the Critical pill or the critical area opens that company's critical issues. A tap on the Warning pill or the warning area opens that company's warnings.
- Narrow stacks critical above warning. Desktop puts critical and warning in two columns.
- Narrow stacks the card pills under the asset summary. Desktop puts those pills on the card header row, beside the name.
- The page does not invent counts. Totals and card rows come from the company collection.
- The collection holds every saved company, and Demo Mode.
- Demo Mode is on Companies overview even when saved companies already exist.
- Demo Mode is `id` below zero on the server row. The overview, the pull, Company Dashboard, and Settings read that `id`. They do not compare the server name to `demo-mode`.
- An unchanged poll is `CompanyDetail.matches` against the last fill. Elapsed issue text is not part of that match.
- Overview `pull` builds TLS from the in-memory PEMs on the server row. It does not create a directory or write a CA file.
- Bootstrap and RDP Screen use that same in-memory trust. They do not write `argusrm-ca.pem`.
- Each connected company is polled every five minutes.
- The first fill at start, and each five-minute poll, opens a new RPC session for that company, pulls `Company.load`, then shuts that session down.
- The open window keeps `app.rpc`. The overview session does not replace it.
- The poll is `Company.load` with the last stamp. The reply is always `CompanyDetail`. `same` true leaves the card as it is.
- `same` false returns the new fill. The card and the summary update from that reply.
- The first fill still returns the full company data.
- The server keeps what it last sent to that controller, and when it sent it.

### Current behavior

- What you said
  - The companies overview is `docs/mockups/app dashboard.webp`.
  - The body is correct. The header is not.
  - Mobile should keep the standard hamburger and Argus RM Controller dash Companies.
  - Desktop right title should be Companies overview.
  - Remove the mockup page title and the 24 Companies line under it.
  - Cards collapse from the right. The name opens the company dashboard. There is no Dashboard icon.
  - Healthy companies have no collapse. Companies with critical or warning start expanded.
  - Bulk registration open is missing. Put a bright red warning where Dashboard is drawn.
  - Critical and warning areas, and those pills, open that company's critical or warning.
  - Leave the left navigation for later, except add Companies overview at the top.
  - Properties and class names are Companies, not overview. Visible text stays.
  - Desktop versus narrow is only two columns for critical and warning, and horizontal pills and totals.
  - Desktop summary: totals on the left, logo on the right. Mobile gets that totals bar above the cards.
  - Store a collection of companies.
  - Poll connected companies every five minutes.
  - The poll asks whether anything changed since this date. Return the data, or say no difference.
  - That is `Company.load` with a flag. The server may store what it sent, and when.
  - Have a widget for each company, bound to the company data.
  - Comparing the server name to the demo company name is ridiculous. There should be a flag on the server for the demo company.
  - If there is more than one company in the system, the demo company will never appear on the dashboard.
  - The `CompanyDetail` comparison looks wrong. It should be a method, not a long list of comparisons. A `same` helper is probably needed.
  - Directory creation for the TLS file database does not belong in `pull`.
  - Certificates are stored in the secure environment so they would not end up on the file system.
  - If that code matches the current method for using the TLS certificate, that current method needs changing too.
  - The summary string should not need the number of assets passed in. The data from the row should give that information.
  - The company card needs a couple of helpers: `on_click` for the clicks, and `on_notify`.
  - Add `using Argus.Shared.Monitoring` to the company card so the `CheckStatus` references are shorter.
  - Do not add `on_issue_clicked`. That helper is pointless.
  - What is the `key` being added on Dialog Bootstrap. Is it supposed to be `open_after`.
  - Why would a suggestion that has just been made be a user decision.
  - Call that Bootstrap field `open_after`.
  - Phase three is ready to go.
- Tool calls
  - Read [`docs/mockups/app dashboard.webp`](../mockups/app%20dashboard.webp).
  - Read [`docs/mockups/overview dashboard.png`](../mockups/overview%20dashboard.png).
  - Read [`docs/mockups/company-left-nav.webp`](../mockups/company-left-nav.webp).
  - Read [`controller/TabList.vala`](../../controller/TabList.vala).
  - Read [`controller/Window.vala`](../../controller/Window.vala) and [`controller/android/Window.vala`](../../controller/android/Window.vala) headers and first page.
  - Read [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) pills, issue boxes, bulk row, and `Company.load`.
  - Read [`controller/widget/DashboardMonitor.vala`](../../controller/widget/DashboardMonitor.vala).
  - Read [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala).
  - Read [`controller/store/MonitorState.vala`](../../controller/store/MonitorState.vala) `apply`.
  - Read [`docs/rpc-commands.md`](../rpc-commands.md) `Company.load`.
  - Read [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala) `load` registration and handler.
  - Read [`server/SQV/Company.vala`](../../server/SQV/Company.vala) `load`.
  - Read [`controller/store/Server.vala`](../../controller/store/Server.vala).
  - Read [`controller/Application.vala`](../../controller/Application.vala) `rpc`.
  - Searched `docs/plans/` for a company collection or since-date poll. None is there.
- Observable outcome
  - Companies overview is an empty page. The first sidebar place is Companies overview.
  - Narrow header is hamburger and `Argus RM Controller - Companies`.
  - Desktop content header is `Companies overview`.
  - One window holds one company session. `Company.load` fills that open company only.
  - `Company.load` takes no arguments and always returns the full `CompanyDetail`.
  - There is no `Store.Company`. Saved companies live in `Store.Server`.
  - There is no overview card widget. `DashboardMonitor` is the issue box on the company dashboard.
  - Company Dashboard is the open company only. With saved companies, startup opens a live company. Demo Mode is a Settings row. It is not on that dashboard.
  - Demo Mode is detected by comparing `server.name` to `demo-mode`. `Server.hint` already treats `id` below zero as the sample company. `company()` does not set that `id`.
  - Linux controller PEMs live in libsecret. Windows PEMs live in DPAPI. Bootstrap still writes the CA PEM to a runtime file for `GLib.TlsFileDatabase`.

### Codebase observed behavior

- [`controller/TabList.vala`](../../controller/TabList.vala) starts the sidebar at Companies overview. RDP insert is index 3. Hide-RDP selects Assets at index 2.

```vala
		public string[] keys = {
			"companies",
			"company-dashboard",
			"assets",
			"monitoring",
			"tasks",
			"distributables",
			"repositories",
			"scripts"
		};
```

```vala
		public string[] titles = {
			"Companies overview",
			"Company Dashboard",
			"Assets",
			"Monitoring",
			"Tasks",
			"Distributables",
			"Repositories",
			"Scripts"
		};
```

- [`controller/tab/Companies.vala`](../../controller/tab/Companies.vala) is an empty `Gtk.Box` page. Both windows add it as `companies`.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) packs the hamburger on the left of `content_header`. The overview title is `Argus RM Controller - Companies`. Other places keep `Argus RM Controller - ` plus the place title. Back from a later place returns to `companies`.
- [`controller/Window.vala`](../../controller/Window.vala) sets the desktop overview title to `Companies overview`. Other places keep `Argus RM Controller - ` plus the place title. `is_narrow` is always false on that window.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) is the open company's dashboard. Critical and Warning pills open Monitoring with that filter. The critical and warning boxes do the same. The bulk row opens Registration pending.
- [`controller/widget/DashboardMonitor.vala`](../../controller/widget/DashboardMonitor.vala) shows the first five `view_issue_line` rows. The box is one tap target. Rows are not tappable. The widget owns its `Store.MonitorState`. `apply` adds, removes, and replaces rows.
- [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala) is the company dashboard place link. It is not bound to company data.
- There is no widget for one overview company card.
- [`docs/rpc-commands.md`](../rpc-commands.md) `Company.load` takes no arguments and returns one `Argus.CompanyDetail` for the connected server: assets, platforms, updates, critical and warning counts and rows, `bulk_on`, `auto_accept`, and `waiting`.
- [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala) registers `"load", ""`. The shared handler always fills and replies `ok` with that object.

```vala
			OLLMrpc.Request.add_class(
				"Company", typeof(Company),
				"load", "",
				"assets", "",
				"updates", "",
				"issues", ""
			);
```

```vala
		public virtual void load(OLLMrpc.Request request)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.fill();
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
```

- [`server/SQV/Company.vala`](../../server/SQV/Company.vala) `load` fills the same object, sets issue `peer`, and copies bulk flags. It does not keep a last-sent copy or a send time.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) first fill calls `Company.load` with no arguments. Later fills use `Company.assets`, `Company.updates`, and `Company.issues` when those slices are dirty. The open company hears `db_changed` and session notices. Other companies are not loaded.
- [`controller/Application.vala`](../../controller/Application.vala) holds one `rpc` session. [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) replaces that session when another company is opened.
- [`controller/store/Server.vala`](../../controller/store/Server.vala) `list` returns the saved companies. The store is not a `ListModel` and emits nothing. Demo Mode is a separate sample company on Settings.
- [`controller/Demo/namespace.vala`](../../controller/Demo/namespace.vala) `company` sets `name` to `demo-mode` and `hostname` to `Demo Mode`. It does not set `id` below zero.
- [`controller/Demo/Setup.vala`](../../controller/Demo/Setup.vala) and [`controller/android/Demo/Setup.vala`](../../controller/android/Demo/Setup.vala) open the window with `company()`.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) skips save and deregister when `window.server.name` is `Demo.COMPANY`.
- [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) marks Demo Mode open when `live_name` is `Demo.COMPANY`. Settings always lists Demo Mode after the saved companies.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) offers Demo Mode on `Not registered` and on connect give-up. With saved companies it probes those companies and opens one. Company Dashboard then shows that live company.
- [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `hint` treats `id` below zero as the sample company. `company()` does not set `id`. `hint` is unused.
- [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `tls_certificate` builds the client identity from in-memory PEM. There is no in-memory trust method.
- [`controller/linux/Server.vala`](../../controller/linux/Server.vala) `load_certificates` reads PEMs from libsecret. [`controller/windows/Server.vala`](../../controller/windows/Server.vala) reads DPAPI.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) `use` creates the runtime directory and writes `argusrm-ca.pem`, then opens `GLib.TlsFileDatabase`.
- [`controller/Rdp/Screen.vala`](../../controller/Rdp/Screen.vala) `begin` opens `GLib.TlsFileDatabase` on that same `argusrm-ca.pem` file.
- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) `view_issue_line` appends `view_elapsed`. That elapsed text changes while the issue itself is unchanged.
- [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala) `CompanyDetail` has no match method.
- There is no `controller/store/Company.vala`. The earlier company dashboard report kept one company's detail on that dashboard. Saved companies stay on `Store.Server`.
- `docs/plans/` has no company-collection poll. List calls such as `DebPackages.list` already take a `since` stamp. `Company.load` does not.
- [`docs/mockups/app dashboard.webp`](../mockups/app%20dashboard.webp) is the narrow overview. Page title `Argus RM Controller`, subtitle `Admin Overview · 24 Companies`. Each card has a Dashboard link on the right and a chevron, including healthy companies.
- [`docs/mockups/overview dashboard.png`](../mockups/overview%20dashboard.png) is a desktop overview. Content header `Companies overview`. Summary `24 Companies registered` with `14 Critical · 22 Warnings · 0 Updates` on the left and the bird on the right. Critical and warning sit in two columns. Card pills sit on the header row.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- ASCII, narrow companies overview

```text
+------------------------------------------+
| [=] Argus RM Controller - Companies      |
+------------------------------------------+
| 24 Companies registered                  |
| 14 Critical · 22 Warnings · 0 Updates    |
|                                          |
| +--------------------------------------+ |
| | Apex Logistics Group              ^  | |
| | 32 Assets (20 Debian, 12 Windows)    | |
| | (3 Critical) (5 Warning)             | |
| | Bulk registration open               | |
| | CRITICAL (3)                         | |
| | srv-telemetry-02 · Disk Full ...     | |
| | WARNING (5)                          | |
| | container-cache-03 · High Memory ... | |
| +--------------------------------------+ |
|                                          |
| +--------------------------------------+ |
| | Summit Transit Corp               v  | |
| | 18 Assets (18 Debian)                | |
| | (2 Critical) (1 Warning)             | |
| +--------------------------------------+ |
|                                          |
| +--------------------------------------+ |
| | Crossroads Hauling LLC               | |
| | 12 Assets (12 Debian)                | |
| | (0 Critical) (0 Warning)             | |
| +--------------------------------------+ |
+------------------------------------------+
```

- ASCII, desktop companies overview

```text
+------------------+--------------------------------------------------+
| Argus RM ...     | Companies overview                               |
| Companies overview|                                                 |
| Company Dashboard| 24 Companies registered                      bird |
| Assets           | 14 Critical · 22 Warnings · 0 Updates            |
| Monitoring       |                                                  |
| ...              | +----------------------------------------------+ |
|                  | | Apex Logistics Group     (3 Critical)        | |
|                  | | (5 Warning)                               ^  | |
|                  | | Bulk registration open                       | |
|                  | | CRITICAL (3)          WARNING (5)            | |
|                  | | srv-telemetry-02 ...  container-cache-03 ... | |
|                  | +----------------------------------------------+ |
|                  | | Crossroads Hauling LLC  (0 Critical)         | |
|                  | | (0 Warning)                                  | |
|                  | +----------------------------------------------+ |
+------------------+--------------------------------------------------+
```

- Header
  - Narrow keeps the existing hamburger and the standard `Argus RM Controller - ` title. Place title is `Companies`.
  - Desktop content header is `Companies overview`.
  - Drop the mockup page titles `Argus RM Controller`, `Admin Overview · 24 Companies`, and the desktop left-nav redesign.
  - Header bar stays title and menu only. The bird sits on the desktop summary row, not in the header.
- Summary bar
  - Sits above the cards on narrow and on desktop.
  - Left-aligned live totals: `{n} Companies registered`, then `{critical} Critical · {warnings} Warnings · {updates} Updates`.
  - Desktop puts the bird `org.roojs.ArgusController` on the right of that bar.
  - Narrow uses the same left-aligned totals. No mockup subtitle under a page title.
- Left navigation, this step only
  - Insert `Companies overview` as the first current sidebar place.
  - Leave Company Dashboard and the other current places where they are.
  - Do not replace the sidebar with the company list mockups.
- Card body
  - One `Widget.CompanyCard` per company. That widget is bound to that company's `SQT.Server` and `CompanyDetail`.
  - Follow [`docs/mockups/app dashboard.webp`](../mockups/app%20dashboard.webp): company name, asset summary, Critical and Warning pills, then the issue lists.
  - Asset summary uses the same assets and platform counts as the company dashboard, for example `32 Assets (20 Debian, 12 Windows)`.
  - `Store.CompanyPlatform.summary` renders that line from the platform rows. The card and the company dashboard call it with no asset count.
  - Issue rows use `MonitorState.view_issue_line`. Show the first five of each list. The card draws those lists. It does not reuse the company dashboard issue box.
  - Card chrome follows the mockup: tinted border when that company has critical or warning, plain when it has neither.
  - No Dashboard text, no Dashboard arrow, no Dashboard icon.
- Collapse
  - Expand control sits on the right of the card.
  - A company with `critical_count` and `warning_count` both zero has no expand control and no issue lists.
  - A company with critical or warning starts expanded.
  - The right control collapses and expands that card. Collapsed still shows the name, summary, and pills.
  - A tap on the expand control does not open the company dashboard.
- Bulk registration
  - While that company's `CompanyDetail.bulk_on` is true, show a bright red warning on the right of the card, in the place the mockup draws Dashboard.
  - Caption follows the company dashboard: `Bulk registration active`, or `Bulk registration open (auto accept on)`.
  - Hidden while bulk registration is closed.
- Taps
  - Company name opens that company's dashboard. If that company is not the open window, switch to it first, then show Company Dashboard.
  - Critical pill and critical area open that company's critical issues. Switch to that company first when needed, then Monitoring with the critical filter.
  - Warning pill and warning area do the same with the warning filter.
  - Issue rows are not separate tap targets. The area is the target, matching the company dashboard.
  - Bulk warning opens that company's Registration pending, after the same switch when needed.
- Narrow and desktop
  - Same cards, same taps, same summary totals.
  - Narrow: pills under the asset summary. Critical list above warning list.
  - Desktop: pills on the card header row. Critical and warning lists side by side.
- Data
  - Saved companies stay on `Store.Server`. That store is the list model. The overview binds a list view to it. Demo Mode is a row on that store, including when saved companies already exist.
  - Demo Mode is `id` below zero. `Demo.company` sets `id` to `-1`. Cards, pull, Company Dashboard, and Settings read `id < 0`. `hint` already uses that test.
  - There is no `Store.Company` and no nested row subclass. Stores stay lists of the existing row types.
  - Each `Widget.CompanyCard` owns that company's `CompanyDetail`, `Store.CompanyPlatform`, and issue stores, the same way `CompanyDashboard` owns the open company's detail.
  - The card binds to its `SQT.Server` and `CompanyDetail`. Counts, pills, bulk, and issue lists come from those objects.
  - Demo Mode is a card on the same page.
  - A first fill is `Company.load` with `since` `0`. That always returns `CompanyDetail`.
  - The first fill at start, and every five-minute poll, opens a new RPC session for that company. That session pulls `Company.load`, then shuts down.
  - `app.rpc` stays the open window session. The overview session does not replace it and does not shut it down.
  - Demo Mode opens a local `Demo.Session` for that pull, then shuts it down. It does not call `Setup.open_demo`.
  - Every five minutes, each company is polled with `Company.load` and the last stamp.
  - Unchanged: `CompanyDetail.matches` is true against the last fill. Reply `ok` with `CompanyDetail.same` true. The stored detail stays. The bound widget is not rebuilt.
  - `matches` is a method on `CompanyDetail`. Server `load` and Demo `Company.load` call it. They do not inline the field compares.
  - Overview `pull` asks the server row for `tls_certificate` and `tls_database`. Those PEMs stay in memory.
  - Bootstrap `use` and RDP Screen `begin` call `tls_database` the same way. They do not write `argusrm-ca.pem`.
  - Changed: reply `ok` with `same` false and the new `CompanyDetail`. The store writes that detail. Lists add and remove rows. They are not cleared.
  - The server stores, per controller, the `CompanyDetail` it last sent and the time it sent it. The poll compares the current fill with that stored copy, including bulk flags.
  - A company whose session does not open keeps its last stored detail. The card stays unanswered until a session opens.
  - Summary totals are the sums of the stored details: company count, critical counts, warning counts, updates counts.
  - Do not invent zeros for a company that has not answered.
  - A later fill adds, removes, and updates company widgets. It does not clear the list and rebuild it.
- Files
  - New page [`controller/tab/Companies.vala`](../../controller/tab/Companies.vala).
  - New [`controller/widget/CompanyCard.vala`](../../controller/widget/CompanyCard.vala).
  - [`controller/TabList.vala`](../../controller/TabList.vala) first key and title.
  - [`controller/Window.vala`](../../controller/Window.vala) and [`controller/android/Window.vala`](../../controller/android/Window.vala) add the page, and set the overview header titles.
  - [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala), [`server/SQV/Company.vala`](../../server/SQV/Company.vala), [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala), and [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) for `Company.load` with `since`.
  - [`docs/rpc-commands.md`](../rpc-commands.md) `Company.load`.
  - [`controller/meson.build`](../../controller/meson.build) and [`docs/meson.build`](../../docs/meson.build) list the new page and widget.
  - [`controller/store/Server.vala`](../../controller/store/Server.vala) `ListModel`, `load`, last fill, and summary counts.
  - [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `id` docblock and `tls_database`.
  - New [`shared/SQT/Trust.vala`](../../shared/SQT/Trust.vala) in-memory CA trust.
  - [`shared/meson.build`](../../shared/meson.build) and [`docs/meson.build`](../../docs/meson.build) list `Trust`.
  - [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) `use` and [`controller/Rdp/Screen.vala`](../../controller/Rdp/Screen.vala) `begin` use `tls_database`.
  - [`controller/Demo/namespace.vala`](../../controller/Demo/namespace.vala) drops `COMPANY`. `company` sets `id` to `-1` and `name` to `demo-mode`.
  - [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) and [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) read `id < 0`.
  - [`controller/store/CompanyPlatform.vala`](../../controller/store/CompanyPlatform.vala) `summary`.
  - [`controller/resources/style.css`](../../controller/resources/style.css) overview card, summary, and bright red bulk warning.

Edits below are **Remove** / **Replace with** / **Add** from the tree. Verify surrounding context before applying.

#### ✔️ Phase 1 — Companies overview place and headers

- Why
  - The page did not exist.
  - The first place was Company Dashboard.
  - Headers followed the current place title.
  - RDP is inserted under Assets by index. That index moved when Companies overview became the first place.
- Phase 1 added an empty `Tab.Companies` so the stack has a named page. Phase 4 fills that page.
- Applied
  - [`controller/TabList.vala`](../../controller/TabList.vala) first key `companies`, first title `Companies overview`, RDP insert 3, hide-RDP Assets index 2.
  - New [`controller/tab/Companies.vala`](../../controller/tab/Companies.vala) empty page.
  - [`controller/Window.vala`](../../controller/Window.vala) field, first title `Companies overview`, stack, chosen title.
  - [`controller/android/Window.vala`](../../controller/android/Window.vala) field, first title `Argus RM Controller - Companies`, stack, chosen title, back to `companies`.
  - [`controller/meson.build`](../../controller/meson.build) and [`docs/meson.build`](../../docs/meson.build) list the page.

#### ✔️ Phase 2 — Company store list and Demo Mode id

- Why
  - The overview is a list view bound to saved companies. Current `Store.Server` only returns a list and emits nothing.
  - Demo Mode is a row on that store, including when saved companies already exist.
  - `Server.hint` already treats `id` below zero as the sample company. The `id` docblock says that too. Cards, pull, Company Dashboard, and Settings read that `id`. They do not compare the server name to `demo-mode`.
- `Store.Server` becomes a `ListModel` of `SQT.Server`. `load` reads saved companies, adds Demo Mode, and `apply` adds, removes, and replaces rows.
- The last fill and the summary counts live on this store so a recycled card can bind again. First fill stays in Phase 5.
- `stamps` is `Gee.HashMap<string, int>`. A stored stamp is Unix seconds minus `2000000000`. `loaded_ts` adds that offset back. Phase 2 does not write a stamp. `CompanyDetail.loaded_ts` arrives in Phase 5.
- `list` stays for Settings and Bootstrap.
- Applied
  - [`controller/store/Server.vala`](../../controller/store/Server.vala) `ListModel`, `load`, `apply`, last fill, summary counts, stamp map as `int`.
  - [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `id` docblock: below zero is the sample company.
  - [`controller/Demo/namespace.vala`](../../controller/Demo/namespace.vala) drops `COMPANY`. `company` sets `id` to `-1` and `name` to `demo-mode`.
  - [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) save and deregister read `id`.
  - [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) `demo_open` reads `id < 0`.

#### ✔️ Phase 3 — Company card and landing

- Why
  - Each company is a widget bound to that company's stored data.
  - Healthy companies have no collapse. Companies with issues start expanded.
  - The overview card draws its own issue lists. The company dashboard issue box is renamed `DashboardIssue`.
  - A tap on another company sets `open_after` on Bootstrap or Demo Setup, then opens that company.
- `Store.CompanyPlatform.summary` renders the asset and platform line from the platform rows. The card and `CompanyDashboard.fill` call it with no asset count.
- After the new window is up, Bootstrap or Demo Setup selects `open_after`.
- Landing stays off `Application` and off the `Window` constructor.
- A company that has not answered stays unanswered on the store. The card shows the name. Counts, pills, and issue rows stay hidden.
- Named constructor: `Widget.CompanyCard`. Paint is `on_notify`. Landing clicks, including critical and warning taps, go through `on_click`.
- Applied
  - [`controller/widget/DashboardIssue.vala`](../../controller/widget/DashboardIssue.vala) replaces `DashboardMonitor`.
  - [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) uses `DashboardIssue` and `platforms.summary()`.
  - [`controller/store/CompanyPlatform.vala`](../../controller/store/CompanyPlatform.vala) `summary`.
  - New [`controller/widget/CompanyCard.vala`](../../controller/widget/CompanyCard.vala).
  - [`controller/resources/style.css`](../../controller/resources/style.css) overview card chrome.
  - [`controller/meson.build`](../../controller/meson.build) and [`docs/meson.build`](../../docs/meson.build) list `DashboardIssue` and `CompanyCard`.
  - [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala), [`controller/Demo/Setup.vala`](../../controller/Demo/Setup.vala), and [`controller/android/Demo/Setup.vala`](../../controller/android/Demo/Setup.vala) hold `open_after` and `status`, then select that place after the window is up.

#### Phase 4 — Overview list

- Why
  - Phase 1 left an empty page. The overview is a summary bar and a list view bound to `Store.Server`.
  - The factory creates a `CompanyCard` when a row is added, and binds that card when the row updates.
- The tab does not walk saved servers, keep a card map, or sum card totals. The store owns the list and the summary counts.
- The tab does not special-case Demo Mode. Demo Mode is a row on the store.
- First fill and the five-minute poll stay in Phase 5 and Phase 6.

### 24. `controller/tab/Companies.vala` — summary bar and a list view bound to `Store.Server`

**Why:** Phase 1 left an empty page. The overview is a list view bound to the company store. The factory creates a card when a row is added and binds it when the row updates.

**Where:** whole file. Phase 1 stub is replaced.

**Depends on:** §2, §7, §16.

#### Remove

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
	 * Companies overview page.
	 *
	 * The first sidebar place. {@link Argus.Controller.Window}
	 * shows this page as ''companies''.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Companies(window);
	 * stack.add_named(page, "companies");
	 * }}}
	 */
	public class Companies : Gtk.Box
	{
		/**
		 * Controller window this page belongs to.
		 */
		public Argus.Controller.Window window;

		/**
		 * Build the companies overview page.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Companies(Argus.Controller.Window window)
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0,
				hexpand: true,
				vexpand: true
			);
			this.window = window;
		}
	}
}
```

#### Replace with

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
	 * Companies overview page.
	 *
	 * A {@link Gtk.ListView} bound to
	 * {@link Argus.Controller.Store.Server}. The factory creates
	 * a {@link Argus.Controller.Widget.CompanyCard} when a row is
	 * added, and binds that card when the row updates.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Companies(window);
	 * stack.add_named(page, "companies");
	 * }}}
	 */
	public class Companies : Gtk.Box
	{
		/**
		 * Controller window this page belongs to.
		 */
		public Argus.Controller.Window window;
		public Argus.Controller.Store.Server store;
		public Gtk.Label registered;
		public Gtk.Label totals;
		public Gtk.ListView cards;

		/**
		 * Build the companies overview.
		 *
		 * @param window the controller window this page belongs to
		 */
		public Companies(Argus.Controller.Window window)
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0,
				hexpand: true,
				vexpand: true
			);
			this.window = window;
			this.add_css_class("companies");
			this.registered = new Gtk.Label("") {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "companies-registered" }
			};
			this.totals = new Gtk.Label("") {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "companies-totals" }
			};
			var summary_text = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				hexpand = true
			};
			summary_text.append(this.registered);
			summary_text.append(this.totals);
			var summary = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				hexpand = true,
				margin_top = 12,
				margin_bottom = 8,
				margin_start = 16,
				margin_end = 16
			};
			summary.append(summary_text);
			if (!this.window.is_narrow) {
				summary.append(new Gtk.Image.from_icon_name("org.roojs.ArgusController") {
					pixel_size = 52,
					valign = Gtk.Align.CENTER
				});
			}
			this.store = new Argus.Controller.Store.Server(this.window.app);
			var factory = new Gtk.SignalListItemFactory();
			factory.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				item.child = new Argus.Controller.Widget.CompanyCard(
					this.window, this.store);
			});
			factory.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var card = (Argus.Controller.Widget.CompanyCard) item.child;
				card.server = (Argus.Controller.SQT.Server) item.item;
				card.platforms.apply(this.store.detail(card.server.name).platforms);
				card.critical_store.apply(this.store.detail(card.server.name).critical);
				card.warning_store.apply(this.store.detail(card.server.name).warnings);
			});
			this.cards = new Gtk.ListView(
				new Gtk.NoSelection(this.store),
				factory) {
				hexpand = true,
				margin_start = 12,
				margin_end = 12,
				margin_bottom = 16,
				css_classes = { "companies-cards" }
			};
			var page = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				valign = Gtk.Align.START
			};
			page.append(summary);
			page.append(this.cards);
			this.append(new Gtk.ScrolledWindow() {
				child = page,
				hexpand = true,
				vexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			});
			this.store.items_changed.connect(() => {
				this.registered.label =
					this.store.get_n_items().to_string() + " Companies registered";
			});
			this.store.notify["critical"].connect(() => {
				this.totals.label = "";
				this.totals.visible = false;
				if (!this.store.any_filled) {
					return;
				}
				this.totals.label = this.store.critical.to_string() + " Critical · " +
					this.store.warnings.to_string() + " Warnings · " +
					this.store.updates.to_string() + " Updates";
				this.totals.visible = true;
			});
			this.totals.visible = false;
			try {
				this.store.load();
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
			}
		}
	}
}
```

#### Phase 5 — Company fill and `Company.load` since

- Why
  - The overview lists every saved company. The tree has one session and one `CompanyDetail` on the open dashboard.
  - `Company.load` always returns the full object. A five-minute poll of every connected company needs a cheap unchanged reply.
  - The server has to know whether this controller already has the current fill.
  - That match is `CompanyDetail.matches`. `view_issue_line` includes elapsed time, so it is the wrong compare.
  - `pull` does not create a runtime directory or write the CA PEM. The server row already holds those PEMs in memory.
  - Bootstrap and RDP Screen currently write or read `argusrm-ca.pem`. That is the same file-database path. Those callers move to `tls_database` in Phase 6.
- Each `Widget.CompanyCard` from Phase 3 owns that company's detail and stores.
  - First fill calls `Company.load` with `since` `0` and writes that fill onto `Store.Server`. The list rebinds the card.
  - The open company dashboard keeps its own fill. The overview store holds the same kind of objects.
- The first fill at start opens a new RPC session for every company on the store. That session pulls `Company.load` with `since` `0`, then shuts down.
- `app.rpc` stays the open window session. The overview session does not replace it.
- Demo Mode opens a local `Demo.Session` for that pull, then shuts it down.
- A company whose session does not open stays unanswered. The card shows the name.
- `apply_fill` stores `loaded_ts` minus `2000000000` in `stamps`. The store `loaded_ts` method adds that offset back.
- `Company.load` is unreleased in **0.1.169**. Tagged **0.1.168** does not have that call. Changing the arguments in this tree does not need a shipped-controller fallback. [`docs/rpc-upgrades.md`](../rpc-upgrades.md) stays as it is unless **0.1.169** ships first.

### 25. `shared/SQV/Company.vala` — `rpc_register`: `load` takes `since`

**Why:** The poll sends the last stamp. The registered argument list has to match `load`.

**Where:** `rpc_register`, the `add_class` argument letters for `load`.

**Depends on:** none.

#### Remove

```vala
			OLLMrpc.Request.add_class(
				"Company", typeof(Company),
				"load", "",
				"assets", "",
				"updates", "",
				"issues", ""
			);
```

#### Replace with

```vala
			OLLMrpc.Request.add_class(
				"Company", typeof(Company),
				"load", "x",
				"assets", "",
				"updates", "",
				"issues", ""
			);
```

### 26. `shared/SQV/Company.vala` — `CompanyDetail.loaded_ts`, `same`, and `matches`

**Why:** The controller stores the send time and sends it on the next poll. An unchanged poll sets `same`. The reply stays `ok` with that object. The field compare is `matches` on this object. `view_issue_line` includes elapsed time, so that line is not compared.

**Where:** `CompanyDetail`, after `waiting`. Then `matches` after `rpc_register`.

**Depends on:** none.

#### Add — after `waiting`, hold the send stamp and the unchanged flag

```vala
		/**
		 * Unix time this fill was sent.
		 */
		public int64 loaded_ts { get; set; default = 0; }
		/**
		 * True when a later `since` matches the last fill sent.
		 */
		public bool same { get; set; default = false; }
```

#### Add — after `rpc_register`, match this fill against the last fill

```vala
		/**
		 * True when this fill paints the same overview as ''other''.
		 *
		 * Counts, bulk flags, platform rows, and issue identity
		 * are compared. Elapsed text is left out. That clock
		 * moves while the fill is unchanged.
		 *
		 * @param other last fill sent to this controller
		 * @return true when the fills match
		 */
		public bool matches(CompanyDetail other)
		{
			if (this.assets != other.assets || this.updates != other.updates ||
				this.critical_count != other.critical_count ||
				this.warning_count != other.warning_count ||
				this.bulk_on != other.bulk_on ||
				this.auto_accept != other.auto_accept ||
				this.waiting != other.waiting) {
				return false;
			}
			if (this.platforms.size != other.platforms.size ||
				this.critical.size != other.critical.size ||
				this.warnings.size != other.warnings.size) {
				return false;
			}
			for (var i = 0; i < this.platforms.size; i++) {
				if (this.platforms.get(i).name == other.platforms.get(i).name &&
					this.platforms.get(i).count == other.platforms.get(i).count) {
					continue;
				}
				return false;
			}
			for (var i = 0; i < this.critical.size; i++) {
				if (this.critical.get(i).id == other.critical.get(i).id &&
					this.critical.get(i).current_state == other.critical.get(i).current_state &&
					this.critical.get(i).view_machine == other.critical.get(i).view_machine &&
					this.critical.get(i).view_check_label == other.critical.get(i).view_check_label &&
					this.critical.get(i).view_issue_since_ts ==
						other.critical.get(i).view_issue_since_ts) {
					continue;
				}
				return false;
			}
			for (var i = 0; i < this.warnings.size; i++) {
				if (this.warnings.get(i).id == other.warnings.get(i).id &&
					this.warnings.get(i).current_state == other.warnings.get(i).current_state &&
					this.warnings.get(i).view_machine == other.warnings.get(i).view_machine &&
					this.warnings.get(i).view_check_label == other.warnings.get(i).view_check_label &&
					this.warnings.get(i).view_issue_since_ts ==
						other.warnings.get(i).view_issue_since_ts) {
					continue;
				}
				return false;
			}
			return true;
		}
```

### 27. `controller/store/Server.vala` — `apply_fill`: store the stamp minus two billion

**Why:** `CompanyDetail.loaded_ts` is Unix seconds. `Gee.HashMap` cannot hold `int64`. The map stores that stamp minus `2000000000` as an `int`. `loaded_ts` on the store adds the offset back.

**Where:** `apply_fill`, after `answered.add`.

**Depends on:** §7, §26.

#### Remove

```vala
			this.details.set(name, detail);
			this.answered.add(name);
			this.recount();
```

#### Replace with

```vala
			this.details.set(name, detail);
			this.answered.add(name);
			this.stamps.set(name, (int) (detail.loaded_ts - 2000000000));
			this.recount();
```

### 28. `shared/SQV/Company.vala` — `load`: take `since`

**Why:** RPC unpacks the new `since` argument into `load`. The shared handler still fills and replies `ok`. The server override does the since check.

**Where:** whole `load` method.

**Depends on:** §25.

#### Remove

```vala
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
			var detail = this.fill();
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
```

#### Replace with

```vala
		/**
		 * Company dashboard slices.
		 *
		 * A controller calls this. A caller that is not a
		 * controller is refused. `since` `0` is the first fill
		 * and always returns the data. A later stamp is the
		 * poll. The server override sets `same` when that fill
		 * matches the last copy sent.
		 *
		 * @param request inbound RPC from a controller
		 * @param since last stamp this controller holds, or `0`
		 */
		public virtual void load(OLLMrpc.Request request, int64 since)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.fill();
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
```

### 29. `server/SQV/Company.vala` — last `CompanyDetail` sent to each controller

**Why:** A later `since` compares the current fill with the copy last sent to that controller.

**Where:** class body, after `app`.

**Depends on:** none.

#### Add — after `app`, keep the last copy sent to each controller

```vala
		private Gee.HashMap<string, Argus.Shared.SQV.CompanyDetail> last_detail {
			get; set; default = new Gee.HashMap<string, Argus.Shared.SQV.CompanyDetail>();
		}
```

### 30. `server/SQV/Company.vala` — `load`: `since` and last sent copy

**Why:** `since` `0` always returns the fill. A later stamp sets `same` when the fill matches the last copy sent to this controller.

**Where:** whole `load` method.

**Depends on:** §26, §28, §29.

#### Remove

```vala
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
			var detail = this.fill();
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
			detail.bulk_on = this.app.offering.pending && !this.app.offering.polling;
			detail.auto_accept = this.app.offering.auto_accept;
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
```

#### Replace with

```vala
		/**
		 * Company dashboard slices for this controller.
		 *
		 * `since` `0` always replies `ok` with the fill.
		 * A later stamp fills again. A fill that matches the
		 * last copy sent to this controller replies `ok` with
		 * `same` true. Bulk flags are part of that copy.
		 *
		 * @param request inbound RPC from a controller
		 * @param since last stamp this controller holds, or `0`
		 */
		public override void load(OLLMrpc.Request request, int64 since)
		{
			if (!Argus.Shared.Agent.is_a_controller(request)) {
				return;
			}
			var detail = this.fill();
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
			detail.bulk_on = this.app.offering.pending && !this.app.offering.polling;
			detail.auto_accept = this.app.offering.auto_accept;
			var fingerprint = request.connection.cert_fingerprint;
			if (since > 0 && this.last_detail.has_key(fingerprint) &&
				detail.matches(this.last_detail.get(fingerprint))) {
				request.reply(new OLLMrpc.Response() {
					msg = "ok",
					retval = OLLMrpc.val("o", new Argus.Shared.SQV.CompanyDetail() {
						same = true,
						loaded_ts = this.last_detail.get(fingerprint).loaded_ts
					})
				});
				return;
			}
			detail.same = false;
			detail.loaded_ts = GLib.get_real_time() / GLib.TimeSpan.SECOND;
			this.last_detail.set(fingerprint, detail);
			request.reply(new OLLMrpc.Response() {
				msg = "ok",
				retval = OLLMrpc.val("o", detail)
			});
		}
```

### 31. `controller/tab/CompanyDashboard.vala` — `load`: first fill sends `since` `0`

**Why:** `Company.load` now takes `since`. The first fill is `0`.

**Where:** `load`, the first-fill `Company.load` request.

**Depends on:** §25.

#### Remove

```vala
					response = yield this.window.app.rpc.call(new OLLMrpc.Request() {
						method = "Company.load"
					});
```

#### Replace with

```vala
					response = yield this.window.app.rpc.call(new OLLMrpc.Request() {
						method = "Company.load",
						args = OLLMrpc.args("x", (int64) 0)
					});
```

### 32. `controller/Demo/Session.vala` — last sample `CompanyDetail` sent

**Why:** Demo Mode keeps the same last-sent copy for the sample company.

**Where:** class body, after `bulk_auto`.

**Depends on:** none.

#### Add — after `bulk_auto`, keep the last sample fill sent

```vala
		private Argus.Shared.SQV.CompanyDetail last_detail {
			get; set; default = new Argus.Shared.SQV.CompanyDetail();
		}
		private bool last_sent = false;
```

### 33. `controller/Demo/Session.vala` — `call`: `Company.load` reads `since`

**Why:** Demo Mode answers the same `since` poll as the server.

**Where:** `call`, `Company.load` case.

**Depends on:** §26, §32.

#### Remove

```vala
				case "Company.load":
					var loaded = rows.company();
					var company = (Argus.Shared.SQV.CompanyDetail) loaded.retval.get_object();
					company.bulk_on = this.bulk_open;
					company.auto_accept = this.bulk_auto;
					return loaded;
```

#### Replace with

```vala
				case "Company.load":
					var since = request.args.get(0).get_int64();
					var loaded = rows.company();
					var company = (Argus.Shared.SQV.CompanyDetail) loaded.retval.get_object();
					company.bulk_on = this.bulk_open;
					company.auto_accept = this.bulk_auto;
					if (since > 0 && this.last_sent && company.matches(this.last_detail)) {
						return new OLLMrpc.Response() {
							msg = "ok",
							retval = OLLMrpc.val("o", new Argus.Shared.SQV.CompanyDetail() {
								same = true,
								loaded_ts = this.last_detail.loaded_ts
							})
						};
					}
					company.same = false;
					company.loaded_ts = GLib.get_real_time() / GLib.TimeSpan.SECOND;
					this.last_detail = company;
					this.last_sent = true;
					return loaded;
```

### 34. `controller/store/Server.vala` — short-lived session, then `Company.load`

**Why:** Each fill and poll opens a new RPC session for that company, pulls the data, then shuts that session down. `app.rpc` stays the open window session. The list view recycles cards, so the pull writes the store. TLS comes from `tls_certificate` and `tls_database` on the server row.

**Where:** add `pull` after `apply_fill`.

**Depends on:** §7, §25, §26, §27, §33, §8, §9, §37, §38.

#### Add — after `apply_fill`, open a session, pull this company, then shut the session down

```vala
		/**
		 * Fetch this company's fill.
		 *
		 * Opens a session for this company only. `since` `0` is
		 * the first fill. A later stamp is the poll.
		 * `same` true leaves the stored detail. The session
		 * shuts down after the pull.
		 *
		 * @param server saved company to pull
		 * @param since last stamp this store holds, or `0`
		 */
		public async void pull(Argus.Controller.SQT.Server server, int64 since)
		{
			if (server.id < 0) {
				if (this.app.setup.database == null) {
					this.app.setup.prepare();
				}
				var demo = new Argus.Controller.Demo.Session(this.app.setup.database);
				var demo_opened = false;
				try {
					demo_opened = yield demo.connect(new OLLMrpc.Request() {
						method = "RPC-Daemon.hello"
					});
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					demo.disconnect();
					return;
				}
				if (!demo_opened) {
					demo.disconnect();
					return;
				}
				OLLMrpc.Response demo_response;
				try {
					demo_response = yield demo.call(new OLLMrpc.Request() {
						method = "Company.load",
						args = OLLMrpc.args("x", since)
					});
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					demo.disconnect();
					return;
				}
				demo.disconnect();
				if (demo_response.error != null) {
					GLib.warning("%s", demo_response.error.message);
					return;
				}
				var demo_detail = (Argus.Shared.SQV.CompanyDetail) demo_response.retval.get_object();
				if (demo_detail.same) {
					return;
				}
				this.apply_fill(server.name, demo_detail);
				return;
			}
			if (!server.has_certificate) {
				return;
			}
			var hosts = new Gee.ArrayList<string>();
			if (server.last_host != "") {
				hosts.add(server.last_host);
			}
			foreach (var host in server.address_list()) {
				if (host == server.last_host) {
					continue;
				}
				hosts.add(host);
			}
			GLib.TlsCertificate certificate;
			GLib.TlsDatabase trust;
			try {
				certificate = server.tls_certificate();
				trust = server.tls_database();
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				return;
			}
			var session_open = false;
			var rpc = new Argus.Controller.Session("") {
				live_handles = true,
				call_timeout_seconds = 5,
				force_localhost_tls = true,
				allow_resume = false,
				allow_reconnect = false
			};
			foreach (var host in hosts) {
				var session = new Argus.Controller.Session(
					"tcp://" + host + ":" + server.port.to_string()) {
					live_handles = true,
					call_timeout_seconds = 5,
					force_localhost_tls = true,
					allow_resume = false,
					allow_reconnect = false
				};
				session.debug = false;
				session.watching = false;
				session.configure_tls.connect((tls) => {
					tls.certificate = certificate;
					tls.database = trust;
					var base_stream = tls.base_io_stream as GLib.SocketConnection;
					if (base_stream != null && session.call_timeout_seconds > 0) {
						base_stream.socket.timeout = session.call_timeout_seconds;
					}
				});
				var opened = false;
				try {
					opened = yield session.connect(new OLLMrpc.Request() {
						method = "RPC-Daemon.hello",
						args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
					});
				} catch (GLib.Error e) {
					GLib.warning("%s", e.message);
					session.disconnect();
					continue;
				}
				if (!opened) {
					session.disconnect();
					continue;
				}
				if (server.last_host != host) {
					server.last_host = host;
					try {
						server.save(this.app.client_db);
					} catch (GLib.Error save_err) {
						GLib.warning("%s", save_err.message);
					}
				}
				rpc = session;
				session_open = true;
				break;
			}
			if (!session_open) {
				return;
			}
			OLLMrpc.Response response;
			try {
				response = yield rpc.call(new OLLMrpc.Request() {
					method = "Company.load",
					args = OLLMrpc.args("x", since)
				});
			} catch (GLib.Error e) {
				GLib.warning("%s", e.message);
				rpc.disconnect();
				return;
			}
			rpc.disconnect();
			if (response.error != null) {
				GLib.warning("%s", response.error.message);
				return;
			}
			var detail = (Argus.Shared.SQV.CompanyDetail) response.retval.get_object();
			if (detail.same) {
				return;
			}
			this.apply_fill(server.name, detail);
		}
```

### 35. `docs/rpc-commands.md` — `Company.load` takes `since`

**Why:** The call list names the argument letters, the socket, and the reply.

**Where:** whole `Company.load` section, up to but not including `Company.assets`.

**Depends on:** §25, §26, §30.

#### Remove

```text
### `Company.load`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments: none.
- Reply `retval` `o`: one `Argus.CompanyDetail` object. It carries the registered non-controller asset count, the updates-waiting count, the critical and warning counts, nested `Argus.CompanyPlatform` rows, nested critical `Argus.MonitorState` rows, nested warning `Argus.MonitorState` rows, `bulk_on`, `auto_accept`, and `waiting`. Warning rows include Warning and Unknown. `bulk_on` is true while bulk registration is open. `waiting` is the `agent_pending` count.
- Nested issue rows use the same order and machine fields as `MonitorCheck.issues`.
- A caller that is not a controller is `controller only`. Older controllers never send this call.
- The query is `Company.fill` in `shared/SQV/Company.vala`. The RPC handler is `load`. The server handler is `server/SQV/Company.vala`. `CompanyDashboard` calls `Company.load` for the first fill. Demo mode reads `fill`.
```

#### Replace with

```text
### `Company.load`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `x`: `since`. `0` is the first fill. A later stamp is the poll.
- Reply `retval` `o`: one `Argus.CompanyDetail` object. It carries the registered non-controller asset count, the updates-waiting count, the critical and warning counts, nested `Argus.CompanyPlatform` rows, nested critical `Argus.MonitorState` rows, nested warning `Argus.MonitorState` rows, `bulk_on`, `auto_accept`, `waiting`, `loaded_ts`, and `same`. Warning rows include Warning and Unknown. `bulk_on` is true while bulk registration is open. `waiting` is the `agent_pending` count. `loaded_ts` is the time this reply was sent. `same` is true when a later `since` matches the last copy sent to this controller.
- Nested issue rows use the same order and machine fields as `MonitorCheck.issues`.
- `since` `0` always returns that object with `same` false. A later `since` returns the full object with `same` false when the fill differs from the last copy sent to this controller. When that fill is the same, the reply is still `ok` with `same` true and no nested rows.
- A caller that is not a controller is `controller only`. Older controllers never send this call.
- The query is `Company.fill` in `shared/SQV/Company.vala`. The RPC handler is `load`. The server handler is `server/SQV/Company.vala`. `CompanyDashboard` calls `Company.load` with `since` `0` for the first fill. Each overview card polls with that card's last `loaded_ts`. Demo mode reads `fill`.
```

#### Phase 6 — Five-minute poll of connected companies

- Why
  - Connected companies change while the overview is open.
  - A full `Company.load` every five minutes is heavier than a since check.
- `Tab.Companies` pulls every company on the store at start, then starts a five-minute timer.
- Each pull and each tick opens a new RPC session per company, pulls `Company.load`, then shuts that session down.
- A company that has not answered uses `since` `0`. A filled company uses that store stamp.
- `same` true leaves that store fill alone.
- A data reply writes the new `CompanyDetail` on the store. The list rebinds the card. The summary follows the store counts.
- A company whose session does not open keeps its last stored detail.
- Phase 3 already lands on that company's dashboard, Monitoring filter, or Registration pending after a switch.
- Bind a card when that saved company exists. Paint it when that company's first fill arrives. Leave a company unanswered until then. Do not fill fake issue rows.
- In-memory TLS trust belongs with this pull. Bootstrap and RDP Screen move off `argusrm-ca.pem` in this phase.

### 36. `controller/tab/Companies.vala` — first pull, then a five-minute poll

**Why:** Start pulls every company on the store. Every five minutes each company is pulled again. Each pull uses a short-lived session. The list view already owns the cards.

**Where:** Phase 4 `Companies` constructor, after the `store.load` catch. Then add `poll` after the constructor.

**Depends on:** §24, §34.

#### Add — after the `store.load` catch, pull every company, then poll every five minutes

```vala
			this.poll.begin();
			GLib.Timeout.add_seconds(300, () => {
				this.poll.begin();
				return true;
			});
```

#### Add — after the constructor, pull every company on the store one after another

```vala
		/**
		 * Pull every company on {@link store}.
		 *
		 * Each company opens its own session, pulls, then shuts
		 * that session down. A company that has not answered uses
		 * `since` `0`.
		 */
		public async void poll()
		{
			for (var i = 0; i < this.store.get_n_items(); i++) {
				var server = (Argus.Controller.SQT.Server) this.store.get_item((uint) i);
				yield this.store.pull(server, this.store.loaded_ts(server.name));
			}
		}
```

### 37. `shared/SQT/Trust.vala` — in-memory CA trust

**Why:** `GLib.TlsFileDatabase` needs a PEM file. Controller PEMs already live in memory after `load_certificates`. Trust verifies the peer against that CA without writing a file.

**Where:** new file.

**Depends on:** none.

#### Add — new file `shared/SQT/Trust.vala`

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

namespace Argus.Shared.SQT
{
	/**
	 * In-memory trust for one management CA.
	 *
	 * {@link GLib.TlsFileDatabase} needs a PEM file.
	 * This store keeps the CA from {@link Server.pem_ca_certificate}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var ca = new GLib.TlsCertificate.from_pem(pem, pem.length);
	 * tls.database = new Argus.Shared.SQT.Trust(ca);
	 * }}}
	 */
	public class Trust : GLib.TlsDatabase
	{
		private GLib.TlsCertificate ca;

		/**
		 * @param ca management CA
		 */
		public Trust(GLib.TlsCertificate ca)
		{
			this.ca = ca;
		}

		/**
		 * Verify ''chain'' against this CA.
		 *
		 * @param chain peer certificate chain
		 * @param purpose TLS purpose
		 * @param identity peer identity, or null
		 * @param interaction TLS interaction, or null
		 * @param flags verify flags
		 * @param cancellable cancellable, or null
		 * @return verification flags
		 * @throws GLib.Error verify failed
		 */
		public override GLib.TlsCertificateFlags verify_chain(
			GLib.TlsCertificate chain,
			string purpose,
			GLib.SocketConnectable? identity,
			GLib.TlsInteraction? interaction,
			GLib.TlsDatabaseVerifyFlags flags,
			GLib.Cancellable? cancellable = null
		) throws GLib.Error
		{
			return chain.verify(identity, this.ca);
		}

		/**
		 * Issuer of ''certificate'' when this CA signed it.
		 *
		 * @param certificate peer certificate
		 * @param interaction TLS interaction, or null
		 * @param flags lookup flags
		 * @param cancellable cancellable, or null
		 * @return this CA
		 * @throws GLib.Error issuer is unknown
		 */
		public override GLib.TlsCertificate lookup_certificate_issuer(
			GLib.TlsCertificate certificate,
			GLib.TlsInteraction? interaction,
			GLib.TlsDatabaseLookupFlags flags,
			GLib.Cancellable? cancellable = null
		) throws GLib.Error
		{
			var verified = certificate.verify(null, this.ca);
			if ((verified & ~GLib.TlsCertificateFlags.BAD_IDENTITY) == 0) {
				return this.ca;
			}
			throw new GLib.TlsError.BAD_CERTIFICATE("certificate issuer is unknown");
		}
	}
}
```

### 38. `shared/SQT/Server.vala` — `tls_database`: trust from in-memory CA

**Why:** `tls_certificate` already builds the client identity from PEM in memory. Trust belongs on the same row.

**Where:** after `tls_certificate`.

**Depends on:** §37.

#### Add — after `tls_certificate`, build trust from the in-memory CA

```vala
		/**
		 * Trust store for the management CA.
		 *
		 * Built from {@link pem_ca_certificate} in memory.
		 *
		 * @return trust for this company's CA
		 * @throws GLib.Error PEM material is missing or invalid
		 */
		public GLib.TlsDatabase tls_database() throws GLib.Error
		{
			if (!this.has_certificate) {
				throw new GLib.IOError.FAILED("no certificate for this server row");
			}
			return new Trust(new GLib.TlsCertificate.from_pem(
				this.pem_ca_certificate, this.pem_ca_certificate.length));
		}
```

### 39. `shared/meson.build` — list `Trust`

**Why:** The shared library compiles the new trust class.

**Where:** after `'SQT/Server.vala'`.

**Depends on:** §37.

#### Add — after `'SQT/Server.vala'`

```meson
	'SQT/Trust.vala',
```

### 40. `docs/meson.build` — valadoc input for `Trust`

**Why:** Valadoc lists the same shared sources as the build.

**Where:** after `'../shared/SQT/Server.vala'`.

**Depends on:** §37, §39.

#### Add — after `'../shared/SQT/Server.vala'`

```meson
  '../shared/SQT/Trust.vala',
```

### 41. `controller/dialog/Bootstrap.vala` — `use`: in-memory trust

**Why:** Opening a company currently writes the CA PEM to a runtime file. That is the current TLS method. The PEMs already sit on the server row.

**Where:** `use`, the TLS setup try.

**Depends on:** §38.

#### Remove

```vala
				certificate = server.tls_certificate();
#if ANDROID
				var dir = this.app.config_dir;
#else
				var dir = GLib.Environment.get_user_runtime_dir();
#endif
				if (GLib.DirUtils.create_with_parents(dir, 0700) != 0) {
					throw new GLib.FileError.FAILED(
						"Could not create the runtime directory");
				}
				var ca_path = GLib.Path.build_filename(dir, "argusrm-ca.pem");
				GLib.FileUtils.set_contents(ca_path, server.pem_ca_certificate);
				GLib.FileUtils.chmod(ca_path, 0600);
				trust = GLib.TlsFileDatabase.@new(ca_path);
```

#### Replace with

```vala
				certificate = server.tls_certificate();
				trust = server.tls_database();
```

### 42. `controller/Rdp/Screen.vala` — `begin`: in-memory trust

**Why:** RDP currently opens the CA file Bootstrap wrote. After Bootstrap stops writing that file, Screen reads trust from the open server row.

**Where:** `begin`, the TLS setup try.

**Depends on:** §38, §41.

#### Remove

```vala
				certificate = this.window.server.tls_certificate();
#if ANDROID
				var dir = this.window.app.config_dir;
#else
				var dir = GLib.Environment.get_user_runtime_dir();
#endif
				trust = GLib.TlsFileDatabase.new(
					GLib.Path.build_filename(dir, "argusrm-ca.pem"));
```

#### Replace with

```vala
				certificate = this.window.server.tls_certificate();
				trust = this.window.server.tls_database();
```
### LLM

- ℹ️ Mockups: `docs/mockups/app dashboard.webp` narrow body, `docs/mockups/overview dashboard.png` desktop summary and two-column issues, `docs/mockups/company-left-nav.webp` later left nav.
- ℹ️ Narrow mockup converted for reading: `/tmp/argus-overview-mockup/app-dashboard.png`.
- ℹ️ Company dashboard already reserved the name Dashboard for this later overview. Page class can be `Tab.Companies`.
- ℹ️ User said mobile title `Argus RM Controller - Companies`. Desktop title `Companies overview`. Sidebar row `Companies overview`.
- ℹ️ User said tab companies, not overview, for properties and class names. Visible text stays. Page class is `Tab.Companies`. Key is `companies`. Window field is `companies`.
- ℹ️ User said ignore other mockup layout issues. Healthy-card chevrons, Dashboard links, and the mockup page titles are overridden by this report.
- ℹ️ Mockup asset lines say Servers, Containers, Desktops. Live company data is assets and OS platforms. This proposal uses the company dashboard summary.
- ℹ️ User said the company platform store owns the summary rendering. `Store.CompanyPlatform.summary` is that method.
- ℹ️ User said `summary` should not take the asset count. The platform rows already hold each `count`. `summary` sums those counts.
- ℹ️ Company dashboard `view_issue_line` is machine, check, elapsed. Mockup overview rows omit elapsed. This proposal keeps `view_issue_line`.
- ℹ️ Company dashboard bulk row is warm unless `waiting` is above zero. User asked for a bright red warning on the overview card.
- ℹ️ User did not say the bulk warning tap. Company dashboard bulk opens Registration pending. This proposal does the same after switching company.
- ℹ️ User did not say a company with only bulk open and no critical or warning. Collapse stays tied to critical or warning. The red bulk warning still shows.
- ℹ️ Current window is one company. User said each overview pull opens a new RPC session for that company, then shuts it down. `app.rpc` stays the open window session. Bootstrap already probes saved companies one after another.
- ℹ️ Earlier dashboard report said there is no `Store.Company` for the open company. A Company store would hold companies. User rejected a controller `Store.Company` and a nested row subclass. Saved companies stay on `Store.Server`. The last fill stays on that store so the list view can bind a card again.
- ℹ️ User said saved servers are not a constructor loop. The tab binds a list view to `Store.Server`. Add and update on that list create and bind the cards.
- ℹ️ User asked to look at the plan for this poll layer. `docs/plans/` has no such plan. The layer is written in this report.
- ℹ️ `Company.load` is unreleased in **0.1.169**. Tagged **0.1.168** does not have that call. Adding `since` does not need an `rpc-upgrades.md` entry unless **0.1.169** ships first.
- ℹ️ Live deregister destination is parked until this page exists.
- ℹ️ User said poll companies that are connected. Saved companies that are not connected stay on the overview with their last stored detail.
- ℹ️ User said the first fill and the five-minute poll each open a new RPC session per company, pull the data, then shut that session down.
- ℹ️ User asked for a widget per company bound to the company data. Proposal names that widget `Widget.CompanyCard`. Each card binds to one `SQT.Server`. The last fill stays on `Store.Server` so the list view can bind a recycled card. The overview card draws its own issue lists. The company dashboard issue box is renamed `DashboardIssue`.
- ℹ️ User said the tab should be a list view bound to the store. `Tab.Companies` binds a `Gtk.ListView` to `Store.Server`. The factory setup creates the card. Factory bind sets the row.
- ℹ️ User said `companies_place` and `companies_filter` do not make sense and are in the wrong place. Bootstrap and Demo Setup already replace the window. They hold `open_after` and Monitoring `status`, then select that place after the window is up.
- ℹ️ User said the load method takes a flag, and an unchanged poll is a flag rather than a `no difference` message. `CompanyDetail.same` is that flag.
- ℹ️ User said comparing the server name to the demo company name is ridiculous. The existing indicator is `id` below zero. `hint` already uses that test. The `id` docblock says it too. `Demo.company` sets `id` to `-1`. Cards, pull, Company Dashboard, and Settings read `id < 0`.
- ℹ️ User said that with more than one company, Demo Mode never appears on the dashboard. Company Dashboard is the open company. With saved companies, Bootstrap opens a live company. Companies overview lists Demo Mode even when saved companies already exist. Settings already lists Demo Mode after the saved companies.
- ℹ️ User said the `CompanyDetail` comparison looks wrong and should be a method. `CompanyDetail.matches` is that method. The reply flag stays `same`. `view_issue_line` includes elapsed time, so `matches` compares machine, check label, state, id, and issue start stamp.
- ℹ️ User said directory creation for the TLS file database does not belong in `pull`, and certificates are stored so they would not end up on the file system. Current Bootstrap `use` writes `argusrm-ca.pem` for `GLib.TlsFileDatabase`. RDP Screen reads that file. User said that current method needs changing too. `SQT.Trust` holds the CA in memory. `Server.tls_database` builds it. `pull`, Bootstrap, and RDP Screen call that.
- ℹ️ Agent `store_certificates` still writes PEM files under the agent data directory. That is the agent store, not the controller libsecret or DPAPI row.
- ℹ️ Controller tests still write `argusrm-ca.pem` for their own TLS setup.
- ℹ️ User said Phase Two was an unviewable data dump and asked to break it into two or three sub phases. Phase 2 is the store and Demo Mode `id`. Phase 3 is the card and landing. Phase 4 is the overview list. First fill is Phase 5. The five-minute poll is Phase 6.
- ℹ️ Phase 1 moves the RDP insert from index 2 to index 3, and hide-RDP selects Assets at index 2, because Companies overview is now the first place.
- ℹ️ Android back from a later place returns to Companies overview, the new first place.
- ℹ️ Phase 3 names constructors. Paint stays in the constructor and the notify handlers.
- ℹ️ User asked for company card helpers `on_click` and `on_notify`. Expand stays on its own click. It does not open another place.
- 🚫 Do not add `on_issue_clicked`. Critical and warning taps call `on_click("monitoring", status)`.
- ℹ️ User asked for `using Argus.Shared.Monitoring` on the company card. That file then writes `CheckStatus`.
- ℹ️ Bootstrap `prefer` is the saved company to open. `open_after` is the tab to select after that window is up. Empty leaves the first place. A companies overview tap sets `company-dashboard`, `monitoring`, or `registration`. Demo Setup holds the same field.
- ℹ️ User said call that field `open_after`.
- ℹ️ User said a suggestion that has just been made is not a user decision. **User decisions required** stays for a choice that still blocks the work.
- 🚫 Do not add `controller/store/Company.vala` or a nested row subclass.
- 🚫 Do not put the overview landing on `Application` as `companies_place` or `companies_filter`.
- 🚫 Do not rebuild the left navigation into the company list in this report.
- 🚫 Do not put Dashboard, hamburger extras, or the bird in the header bar.
- 🚫 Do not start the desktop controller UI.
- 🚫 Do not poll with a full `Company.load` when the since check can set `same`.
- 🚫 Do not use reply `msg` `no difference` for an unchanged poll.
- 🚫 Do not keep an overview poll session open between the five-minute pulls.
- 🚫 Do not replace `app.rpc` with an overview poll session.
- 🚫 Do not detect Demo Mode by comparing the server name to `Demo.COMPANY`.
- 🚫 Do not keep `Demo.COMPANY` after callers read `id` below zero.
- 🚫 Do not leave Demo Mode off Companies overview when saved companies already exist.
- 🚫 Do not compare `view_issue_line` to decide an unchanged poll.
- 🚫 Do not write the controller CA PEM to a runtime file for TLS trust.
- 🚫 Do not create a runtime directory in `pull` for TLS.
- ✔️ Phase 1 applied. Empty `Tab.Companies`, first sidebar place, headers, RDP index, meson lists. `ninja -C build` succeeded.
- ✔️ Phase 1 proposed Remove / Replace with / Add fences removed from this report. Later phases stay proposed.
- ✔️ Phase 2 applied. `Store.Server` is a `ListModel`. Demo Mode is `id` below zero. `stamps` is `HashMap<string, int>`. `ninja -C build` succeeded.
- ✔️ Phase 2 proposed Remove / Replace with / Add fences removed from this report. Later phases stay proposed.
- ✔️ Phase 3 applied. `DashboardIssue`, `CompanyCard`, `CompanyPlatform.summary`, overview card CSS, and `open_after` landing. `ninja -C build` succeeded.
- ✔️ Phase 3 proposed Remove / Replace with / Add fences removed from this report. Later phases stay proposed.
- ℹ️ `stamps` holds `CompanyDetail.loaded_ts`. The Phase 5 proposal sets that with `GLib.get_real_time() / GLib.TimeSpan.SECOND`. That is Unix seconds, not microseconds.
- ℹ️ Unix seconds fit in a signed 32-bit `int` until 19 January 2038. This tree already stores Unix seconds as `int` in `shared/SQT/Server.vala`: `(int) (GLib.get_real_time() / 1000000)` for `added_dt`, `updated_dt`, and `deleted_dt`.
- ℹ️ User chose to store Unix seconds minus `2000000000` as an `int`, and add `2000000000` when reading. That keeps the stamp in range past 2038.
- ℹ️ Phase 2 keeps `stamps` and `loaded_ts`. It does not write a stamp. Phase 5 adds `CompanyDetail.loaded_ts` and the `apply_fill` store of that offset.
- ℹ️ Demo Mode `id` moved into Phase 2 so the card and the store can read `id < 0` before later phases.
- ℹ️ User asked whether `recount` should use `+=`. The tree already adds numbers that way, for example `sum += column.width` in `controller/tab/Base.vala`.
- ℹ️ User said clearing the summary properties and building them up would notify on every change. `recount` now sums into locals, writes `warnings`, `updates`, and `any_filled`, then writes `critical` once. The overview listens to `notify["critical"]` and reads the other totals in that handler. If `critical` is unchanged, `recount` notifies `critical` once so that handler still runs.
- ℹ️ `Server.hint` returns the demonstration caption when `id` is below zero. No product caller reads `hint`. `Demo.company()` left `id` at `0`. Company Dashboard and Settings detect Demo Mode by `name == Demo.COMPANY`. The proposal now sets `id` to `-1` and documents that on `id`. It does not add `SQT.Server.demo`.
- ℹ️ `Demo.COMPANY` was added in `9946775` so Settings could mark Demo Mode open by comparing `live_name` to `demo-mode`. Company Dashboard later used the same name compare. After callers read `id < 0`, that constant has no remaining job. The proposal removes it and sets `name` to `demo-mode` in `company()`.
- 🚫 Do not add `SQT.Server.demo`. Demo Mode is `id` below zero.
- 🚫 Do not store `loaded_ts` as microseconds. The proposal already divides to Unix seconds.
- 🚫 Do not put `int64` in `Gee.HashMap`. Store the stamp as `int` after subtracting `2000000000`.
- 🚫 Do not pass `CompanyDetail.assets` into `Store.CompanyPlatform.summary`.
- 🚫 Do not repeat the landing switch in each company card click.
