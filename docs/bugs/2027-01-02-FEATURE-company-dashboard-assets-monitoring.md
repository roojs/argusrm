# Company dashboard place list is missing Assets and Monitoring

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 For the company overview page, we have info directionals at distributables, task repositories, and so on.
- 🔷 Above distributables we need assets. This is basically monitored machines and software audits.
- 🔷 Then another one which is monitors, which are issues with NRPE.
- 🔷 Reports? What should we call it?
- 🔷 Report on issues with NRPE monitors still does not sound right.
- 🔷 Process and application monitors status.
- 🔷 Do a short proposal for that in a bug report.
- 🔷 Assets has to be called managed machines and software audits. Monitored is confusing with Monitoring.
- 🔷 Monitoring can say process and application issue status.
- 🔷 Assets subtitle is managed machines, software audits and upgrades.
- 🔷 The issues box goes below Monitoring.
- 🔷 Bulk registration goes below Agents / Controllers.
- 🔷 Repositories subtitle drops `Repositories of` from the start. The rest stays.

### Success scenario

- Company Dashboard place rows start with Assets, then the monitoring card.
- The critical and warning issue boxes sit below those two rows, then Distributables and the later place rows.
- Bulk registration sits below Agents / Controllers, then Deregister and disconnect.
- Assets opens the Assets page.
- The monitoring card opens the Monitoring page, with no status filter forced.
- Narrow keeps one full-width row per place, with the current chevron and subtext style.
- Desktop keeps two columns. Assets sits beside the monitoring card. Distributables and Tasks stay a pair. Agents / Controllers stays on the left of the last place row.
- Visible titles match the sidebar places unless a different title is chosen above.
- Repositories subtitle is `Scripts and configuration data checked out from Git`.

### Current behavior

- What you said
  - The company page place rows start at Distributables, Tasks, Repositories, and so on.
  - Assets should sit above Distributables, for managed machines, software audits and upgrades.
  - A second row should cover process and application issue status.
  - The name for that second row is still open.
  - The issues box goes below Monitoring.
  - Bulk registration goes below Agents / Controllers.
- Tool calls
  - Read [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) place rows.
  - Read [`controller/TabList.vala`](../../controller/TabList.vala) sidebar titles.
  - Read [`controller/tab/Assets.vala`](../../controller/tab/Assets.vala) Machines and Software tabs.
  - Read [`controller/tab/Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala) Active Issues and Monitors tabs.
  - Read [`docs/mockups/company daskboard.webp`](../mockups/company%20daskboard.webp).
- Observable outcome
  - Company Dashboard place rows are Distributables, Tasks, Repositories, Scripts, then Agents / Controllers.
  - Bulk registration sits above the pills. The critical and warning issue boxes sit above the place rows.
  - Sidebar already has Assets and Monitoring.
  - Companies overview has no Distributables place rows.

### Codebase observed behavior

- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) builds the place list and appends Distributables first.
- The Repositories subtitle is `Repositories of scripts and configuration data checked out from Git`.

```vala
			var distributables = new Argus.Controller.Widget.DashboardButton(
				"Distributables",
				"Applications that can be installed or upgraded");
			distributables.clicked.connect(() => {
				this.window.tabs.select_key("distributables");
			});
			this.places.append(distributables);
```

- [`controller/TabList.vala`](../../controller/TabList.vala) already names those places `Assets` and `Monitoring`.
- [`controller/tab/Assets.vala`](../../controller/tab/Assets.vala) is Machines and Software.
- [`controller/tab/Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala) is Active Issues and Monitors. The dashboard pills already open Monitoring with a status filter. A place row can open the page as it is.
- [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala) is the existing place row.
- The same dashboard file appends `bulk_row` to `page` before the pills, appends the issue boxes to `page` before `places`, and appends `places` first on `body`.

```vala
			page.append(this.bulk_row);
```

```vala
			page.append(issues);
```

```vala
			this.body.append(this.places);
			this.body.append(this.remove_hold);
			this.body.append(this.footer);
```

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Applied
  - [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) Assets and Monitoring rows, issue boxes below those rows, bulk registration below Agents / Controllers, Repositories subtitle `Scripts and configuration data checked out from Git`.
  - Monitoring card title is `Monitoring`.

### LLM

- ℹ️ The place rows the user described are on Company Dashboard. Companies overview is a different page.
- ℹ️ Sidebar titles already use Assets and Monitoring.
- ℹ️ `Monitors` on the Monitoring page is the check grid, not the whole place.
- ℹ️ Updates pill already opens Assets Software. The new Assets row opens the Assets page as it is.
- ℹ️ Critical and Warning pills already open Monitoring with a filter. The new Monitoring row should not force that filter.
- 🚫 Do not add these rows to Companies overview.
- 🚫 Do not invent a new widget. Reuse `DashboardButton`.
- ℹ️ User chose Assets subtitle `Managed machines, software audits and upgrades`. `Monitored` reads as Monitoring.
- ℹ️ User chose Monitoring subtitle `Process and application issue status`.
- ℹ️ User asked for the issue boxes below Monitoring, and bulk registration below Agents / Controllers.
- ℹ️ `lead` is a local `FlowBox` for Assets and Monitoring. A new field is not needed. `places` stays the later place rows.
- ℹ️ Current Repositories subtitle is `Repositories of scripts and configuration data checked out from Git`. After dropping the start it is `Scripts and configuration data checked out from Git`.
- ✔️ Applied. `ninja -C build` succeeded. Proposed Remove / Replace with / Add fences removed from this report.
- 🚫 Do not start the desktop controller UI.
- docs/bug-fix-process.md
- docs/guide-to-writing-bug-reports.md
- controller/tab/CompanyDashboard.vala
- controller/widget/DashboardButton.vala
- controller/TabList.vala
- controller/tab/Assets.vala
- controller/tab/Monitoring/Page.vala
- docs/mockups/company daskboard.webp
