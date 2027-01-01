# Left company menu needs Add company to start a new connection

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Write up Add company as a new report.
- 🔷 The dashboard company menu shows an arrow for Add company.
- 🔷 Do not wire that arrow to do anything until this step is implemented.

### Success scenario

- The left company menu shows `Add company` with a right arrow, matching the other company rows.
- Until this report is implemented, tapping that row does nothing.
- After this report is implemented, tapping `Add company` starts adding a connection, the same job as Settings `Add a connection`.

### Current behavior

- What you said
  - Write up Add company as a new report.
  - Show an arrow for Add company on the dashboard company menu.
  - Leave that arrow unwired until this step is implemented.
- Tool calls
  - Read [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) `Add a connection`.
  - Read [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala).
  - Read [`docs/mockups/company navigation on left menu.webp`](../mockups/company%20navigation%20on%20left%20menu.webp).
  - Read [`docs/bugs/2027-01-01-FEATURE-company-dashboard-mobile-layout.md`](2027-01-01-FEATURE-company-dashboard-mobile-layout.md).
- Observable outcome
  - Settings already has `Add a connection`. That row opens Bootstrap with `add`.
  - The dashboard company menu is still a proposal. Add company is not on the live dashboard.

### Codebase observed behavior

- [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) ends the company list with `Add a connection`. That row opens Bootstrap for another server.

```vala
			var add = new Adw.ActionRow() {
				title = "Add a connection",
				activatable = true
			};
			add.add_prefix(new Gtk.Image.from_icon_name("list-add-symbolic"));
			add.activated.connect(() => {
				new Dialog.Bootstrap(this.window.app, "add", this.window);
			});
```

- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) treats `add` as the hunt for another server. A saved server uses the heading `Add a connection`.
- [`docs/mockups/company navigation on left menu.webp`](../mockups/company%20navigation%20on%20left%20menu.webp) puts `+ Add company` at the bottom of the left menu.
- [`docs/bugs/2027-01-01-FEATURE-company-dashboard-mobile-layout.md`](2027-01-01-FEATURE-company-dashboard-mobile-layout.md) is the company dashboard layout. That plan does not implement company switching. Left-nav switching, including the Add company arrow, is the next phase.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Investigate
  - Left-nav company switching is the next phase after the dashboard layout.
  - That menu will show `Add company` with a right arrow and no click handler until this report wires it.
  - Settings `Add a connection` already opens `Dialog.Bootstrap` with `add`. That is the existing add-connection path.

### LLM

- ℹ️ Opened 2027-01-01 from the dashboard company-menu Add company placeholder.
- ℹ️ Company dashboard layout report: [`docs/bugs/2027-01-01-FEATURE-company-dashboard-mobile-layout.md`](2027-01-01-FEATURE-company-dashboard-mobile-layout.md).
- ℹ️ Mockup: `docs/mockups/company navigation on left menu.webp`.
- ✔️ Company dashboard layout plan does not implement the left menu. Add company stays on this report.
- ⏳ Do not apply product code until this proposal is approved.
