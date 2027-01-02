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

### Success scenario

- The current left navigation starts with `Companies overview`. Tapping that row opens this page.
- The rest of the current left navigation stays as it is.
- Narrow header is the standard hamburger and `Argus RM Controller - Companies`.
- Desktop content header is `Companies overview`.
- The mockup titles `Admin Overview · 24 Companies` and `Argus RM Controller` on the page body are gone.
- Above the cards, a left-aligned summary reads the live totals, for example `24 Companies registered` and `14 Critical · 22 Warnings · 0 Updates`.
- Desktop puts the bird on the right of that summary. Narrow keeps the same left-aligned totals above the cards.
- Each saved company, and Demo Mode, is a card widget bound to that company's stored data: name, asset summary, Critical and Warning pills, and the issue lists when that card is expanded.
- A poll that returns `no difference` leaves that widget as it is. A data reply updates the bound widget. The overview does not rebuild the card list.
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
- Each connected company is polled every five minutes.
- The poll is `Company.load` with the last stamp. Unchanged data replies `no difference` and the card stays as it is.
- Changed data returns a new `CompanyDetail`. The card and the summary update from that reply.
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
  - Desktop versus narrow is only two columns for critical and warning, and horizontal pills and totals.
  - Desktop summary: totals on the left, logo on the right. Mobile gets that totals bar above the cards.
  - Store a collection of companies.
  - Poll connected companies every five minutes.
  - The poll asks whether anything changed since this date. Return the data, or say no difference.
  - That is `Company.load` with a flag. The server may store what it sent, and when.
  - Have a widget for each company, bound to the company data.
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
  - Companies overview is not a page in the controller.
  - The first sidebar place is Company Dashboard.
  - Narrow header is hamburger and `Argus RM Controller - Company Dashboard`.
  - Desktop content header is `Argus RM Controller - Company Dashboard`.
  - One window holds one company session. `Company.load` fills that open company only.
  - `Company.load` takes no arguments and always returns the full `CompanyDetail`.
  - There is no `Store.Company`. Saved companies live in `Store.Server`.
  - There is no overview card widget. `DashboardMonitor` is the issue box on the company dashboard.

### Codebase observed behavior

- [`controller/TabList.vala`](../../controller/TabList.vala) starts the sidebar at Company Dashboard. There is no Companies overview key.

```vala
		public string[] keys = {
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
			"Company Dashboard",
			"Assets",
			"Monitoring",
			"Tasks",
			"Distributables",
			"Repositories",
			"Scripts"
		};
```

- [`controller/android/Window.vala`](../../controller/android/Window.vala) packs the hamburger on the left of `content_header` and sets the title to `Argus RM Controller - ` plus the place title.
- [`controller/Window.vala`](../../controller/Window.vala) sets the desktop content title the same way. `is_narrow` is always false on that window.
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
- [`controller/store/Server.vala`](../../controller/store/Server.vala) `list` returns the saved companies. Demo Mode is a separate sample company on Settings.
- There is no `controller/store/Company.vala`. The earlier company dashboard report reserved `Store.Company` for a list of companies, and kept one company's detail on that dashboard.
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
  - One `Widget.CompanyCard` per company. That widget is bound to that company's row in `Store.Company`.
  - Follow [`docs/mockups/app dashboard.webp`](../mockups/app%20dashboard.webp): company name, asset summary, Critical and Warning pills, then the issue lists.
  - Asset summary uses the same assets and platform counts as the company dashboard, for example `32 Assets (20 Debian, 12 Windows)`.
  - Issue rows use `MonitorState.view_issue_line`. Show the first five of each list, as `DashboardMonitor` already does.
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
  - `Store.Company` is the collection of companies. The overview page reads that store. It does not fetch.
  - Each row holds the saved company, that company's `CompanyDetail`, platform store, critical store, warning store, the last stamp, and whether that company is connected.
  - Each `Widget.CompanyCard` binds to one of those rows. Counts, pills, bulk, and issue lists come from that row.
  - Demo Mode is a row in the same collection.
  - A first fill is `Company.load` with `since` `0`. That always returns `CompanyDetail`.
  - Every five minutes, each connected company is polled with `Company.load` and the last stamp.
  - Unchanged: reply `no difference`. The stored detail stays. The bound widget is not rebuilt.
  - Changed: reply `ok` with the new `CompanyDetail`. The store applies that company's detail, platforms, and issue rows. The bound widget follows those stores. Lists add and remove rows. They are not cleared.
  - The server stores, per controller, the `CompanyDetail` it last sent and the time it sent it. The poll compares the current fill with that stored copy, including bulk flags.
  - A company that is not connected keeps its last stored detail. The poll skips it.
  - Summary totals are the sums of the stored details: company count, critical counts, warning counts, updates counts.
  - Do not invent zeros for a company that has not answered.
  - A later fill adds, removes, and updates company widgets. It does not clear the list and rebuild it.
- Files
  - New page [`controller/tab/CompaniesOverview.vala`](../../controller/tab/CompaniesOverview.vala).
  - New [`controller/widget/CompanyCard.vala`](../../controller/widget/CompanyCard.vala).
  - New [`controller/store/Company.vala`](../../controller/store/Company.vala).
  - [`controller/TabList.vala`](../../controller/TabList.vala) first key and title.
  - [`controller/Window.vala`](../../controller/Window.vala) and [`controller/android/Window.vala`](../../controller/android/Window.vala) add the page, and set the overview header titles.
  - [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala), [`server/SQV/Company.vala`](../../server/SQV/Company.vala), [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala), and [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) for `Company.load` with `since`.
  - [`docs/rpc-commands.md`](../rpc-commands.md) `Company.load`.
  - [`controller/meson.build`](../../controller/meson.build) and [`docs/meson.build`](../../docs/meson.build) list the new page, widget, and store.
  - [`controller/resources/style.css`](../../controller/resources/style.css) overview card, summary, and bright red bulk warning.

#### Phase 1 — Companies overview place and headers

- Why
  - The page does not exist.
  - The current first place is Company Dashboard.
  - Headers still follow the current place title.
- [`controller/TabList.vala`](../../controller/TabList.vala)

#### Replace with

```vala
		public string[] keys = {
			"companies-overview",
			"company-dashboard",
			"assets",
			"monitoring",
			"tasks",
			"distributables",
			"repositories",
			"scripts"
		};
```

#### Replace with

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

- [`controller/android/Window.vala`](../../controller/android/Window.vala) title for this place is `Argus RM Controller - Companies`. Other places keep `Argus RM Controller - ` plus the place title.
- [`controller/Window.vala`](../../controller/Window.vala) title for this place is `Companies overview`. Other places keep `Argus RM Controller - ` plus the place title.
- Add `Tab.CompaniesOverview` on both windows and on the stack as `companies-overview`.
- First shown place becomes Companies overview, because `TabList` selects the first key.

#### Phase 2 — Summary bar and company card widgets

- Why
  - The mockup body is the card list. The mockup header and Dashboard link are unused.
  - Healthy companies have no collapse. Companies with issues start expanded.
  - Each company card is a widget bound to that company's stored data.
- New [`controller/widget/CompanyCard.vala`](../../controller/widget/CompanyCard.vala)
  - Constructed with one `Store.Company` row.
  - Binds name, asset summary, Critical and Warning pills, bulk warning, expand control, and the two issue boxes to that row.
  - Owns the collapse state. Starts expanded when that row has critical or warning.
  - Name tap, expand tap, pill taps, issue-area taps, and bulk warning as in the tap list above.
  - Narrow and desktop column and pill placement as in the layout list above.
  - Issue boxes are `DashboardMonitor`, bound to that row's critical and warning stores.
- New [`controller/tab/CompaniesOverview.vala`](../../controller/tab/CompaniesOverview.vala)
  - Summary bar with the live totals. Desktop bird on the right.
  - One `CompanyCard` per collection row, including Demo Mode.
  - Adds a card when a company row is added. Removes that card when the row is gone. A poll does not recreate the cards.
- [`controller/resources/style.css`](../../controller/resources/style.css) paints the summary, the cards, and the bright red bulk warning.
- [`controller/meson.build`](../../controller/meson.build) and [`docs/meson.build`](../../docs/meson.build) add `widget/CompanyCard.vala`.

#### Phase 3 — Company collection and `Company.load` since

- Why
  - The overview lists every saved company. The tree has one session and one `CompanyDetail` on the open dashboard.
  - `Company.load` always returns the full object. A five-minute poll of every connected company needs a cheap unchanged reply.
  - The server has to know whether this controller already has the current fill.
- New [`controller/store/Company.vala`](../../controller/store/Company.vala)
  - Collection of company rows. Each row keeps the saved server, `CompanyDetail`, platform store, critical store, warning store, last stamp, connected flag, and that company's session.
  - First fill calls `Company.load` with `since` `0`, then `apply` on that row's stores.
  - The overview cards bind to those rows. The open company dashboard can read the same row.
- [`shared/SQV/Company.vala`](../../shared/SQV/Company.vala)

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

#### Replace with

```vala
		/**
		 * Company dashboard slices.
		 *
		 * A controller calls this. A caller that is not a
		 * controller is refused. `since` `0` is the first fill
		 * and always returns the data. A later stamp is the
		 * poll. Unchanged data replies `no difference`.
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

- [`server/SQV/Company.vala`](../../server/SQV/Company.vala) `load` takes the same `since`.
  - Keep, per controller fingerprint, the last `CompanyDetail` sent and the unix time it was sent.
  - `since` `0` always replies `ok` with the fill, then stores that copy and the send time.
  - A later `since` fills again. If that fill matches the stored copy, reply `no difference` and send no object.
  - If the fill differs, reply `ok` with the new object, then store that copy and the new send time.
  - Bulk `bulk_on`, `auto_accept`, and `waiting` are part of the stored copy. A desk change is a difference.
- Reply stamp: the send time is the stamp the controller stores and sends on the next poll. Put that stamp on `CompanyDetail` as `loaded_ts`.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) first fill sends `since` `0`.
- [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala) `Company.load` reads `since`. Demo keeps the same last-sent copy for the sample company.
- [`docs/rpc-commands.md`](../rpc-commands.md) `Company.load`

#### Replace with

```text
### `Company.load`

- Socket: the Unix socket, or a controller TLS connection.
- Direction: controller calls the server.
- Arguments `x`: `since`. `0` is the first fill. A later stamp is the poll.
- Reply `retval` `o`: one `Argus.CompanyDetail` object. It carries the registered non-controller asset count, the updates-waiting count, the critical and warning counts, nested `Argus.CompanyPlatform` rows, nested critical `Argus.MonitorState` rows, nested warning `Argus.MonitorState` rows, `bulk_on`, `auto_accept`, `waiting`, and `loaded_ts`. Warning rows include Warning and Unknown. `bulk_on` is true while bulk registration is open. `waiting` is the `agent_pending` count. `loaded_ts` is the time this reply was sent.
- Nested issue rows use the same order and machine fields as `MonitorCheck.issues`.
- `since` `0` always returns that object. A later `since` returns the object when the fill differs from the last copy sent to this controller. When that fill is the same, the reply `msg` is `no difference` and there is no object.
- A caller that is not a controller is `controller only`. Older controllers never send this call.
- The query is `Company.fill` in `shared/SQV/Company.vala`. The RPC handler is `load`. The server handler is `server/SQV/Company.vala`. `CompanyDashboard` calls `Company.load` with `since` `0` for the first fill. The company collection polls with the last `loaded_ts`. Demo mode reads `fill`.
```

- `Company.load` is unreleased in **0.1.169**. Tagged **0.1.168** does not have that call. Changing the arguments in this tree does not need a shipped-controller fallback. [`docs/rpc-upgrades.md`](../rpc-upgrades.md) stays as it is unless **0.1.169** ships first.

#### Phase 4 — Five-minute poll of connected companies

- Why
  - Connected companies change while the overview is open.
  - A full `Company.load` every five minutes is heavier than a since check.
- `Store.Company` starts a five-minute timer after the first fills.
- Each tick walks connected rows and calls `Company.load` with that row's last stamp.
- `no difference` leaves that row and its bound `CompanyCard` alone.
- A data reply writes the new `CompanyDetail` and `loaded_ts`, then `apply` on that row's stores. The bound card and the summary follow the store.
- A company that is not connected is skipped. Its last stored detail stays on the card.
- After a company switch from a name, pill, issue area, or bulk warning, land on that company's dashboard, Monitoring filter, or Registration pending.
- Bind a card when that company row exists. Paint it when that company's first fill arrives. Leave a company unanswered until then. Do not fill fake issue rows.

### LLM

- ℹ️ Mockups: `docs/mockups/app dashboard.webp` narrow body, `docs/mockups/overview dashboard.png` desktop summary and two-column issues, `docs/mockups/company-left-nav.webp` later left nav.
- ℹ️ Narrow mockup converted for reading: `/tmp/argus-overview-mockup/app-dashboard.png`.
- ℹ️ Company dashboard already reserved the name Dashboard for this later overview. Page class can be `Tab.CompaniesOverview`.
- ℹ️ User said mobile title `Argus RM Controller - Companies`. Desktop title `Companies overview`. Sidebar row `Companies overview`.
- ℹ️ User said ignore other mockup layout issues. Healthy-card chevrons, Dashboard links, and the mockup page titles are overridden by this report.
- ℹ️ Mockup asset lines say Servers, Containers, Desktops. Live company data is assets and OS platforms. This proposal uses the company dashboard summary.
- ℹ️ Company dashboard `view_issue_line` is machine, check, elapsed. Mockup overview rows omit elapsed. This proposal keeps `view_issue_line`.
- ℹ️ Company dashboard bulk row is warm unless `waiting` is above zero. User asked for a bright red warning on the overview card.
- ℹ️ User did not say the bulk warning tap. Company dashboard bulk opens Registration pending. This proposal does the same after switching company.
- ℹ️ User did not say a company with only bulk open and no critical or warning. Collapse stays tied to critical or warning. The red bulk warning still shows.
- ℹ️ Current window is one company. The collection needs a session per connected company. Bootstrap already probes saved companies one after another.
- ℹ️ Earlier dashboard report reserved `Store.Company` for a list of companies. One company's detail stayed on that dashboard.
- ℹ️ User asked to look at the plan for this poll layer. `docs/plans/` has no such plan. The layer is written in this report.
- ℹ️ `Company.load` is unreleased in **0.1.169**. Tagged **0.1.168** does not have that call. Adding `since` does not need an `rpc-upgrades.md` entry unless **0.1.169** ships first.
- ℹ️ Live deregister destination is parked in `2027-01-02-FEATURE-deregister-opens-companies-overview.md` until this page exists.
- ℹ️ User said poll companies that are connected. Saved companies that are not connected stay on the overview with their last stored detail.
- ℹ️ User asked for a widget per company bound to the company data. Proposal names that widget `Widget.CompanyCard`. Each card binds to one `Store.Company` row. `DashboardMonitor` stays the issue box inside that card.
- 🚫 Do not rebuild the left navigation into the company list in this report.
- 🚫 Do not put Dashboard, hamburger extras, or the bird in the header bar.
- 🚫 Do not start the desktop controller UI.
- 🚫 Do not poll with a full `Company.load` when the since check can reply `no difference`.
- ⏳ Proposed fix is waiting for approval. No product code this turn.
