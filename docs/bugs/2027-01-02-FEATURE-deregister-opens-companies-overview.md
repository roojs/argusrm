# Deregistering a live company should open Companies overview

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 After a normal deregister on anything other than a Demo company, the controller should go to the companies overview.
- 🔷 Log that destination. The companies overview is the next page to look at.

### Success scenario

- A completed deregister hold on a live company removes that company.
- The controller then opens Companies overview.
- Demo Mode is not opened by that deregister.
- A completed hold on Demo Mode still does nothing.

### Current behavior

- What you said
  - On a normal deregister on anything other than a Demo company, do we switch back to the Demo company.
  - Log that after deregister the controller goes to the companies overview, which is the next page to look at.
- Tool calls
  - Read [`controller/Window.vala`](../../controller/Window.vala) `win.deregister`.
  - Read [`controller/android/Window.vala`](../../controller/android/Window.vala) `win.deregister`.
  - Read [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) `check`.
  - Read [`docs/mockups/overview dashboard.png`](../mockups/overview%20dashboard.png).
- Observable outcome
  - A live deregister closes the company window and starts Bootstrap.
  - Bootstrap tries the remaining saved companies.
  - If none remain, Bootstrap shows `Not registered`, with `Demo Mode` as a button.
  - Companies overview is not in the tree yet. The mockup title is `Companies overview`.

### Codebase observed behavior

- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) starts `win.deregister` after a completed hold on a live company. Demo Mode returns without that action.
- [`controller/Window.vala`](../../controller/Window.vala) and [`controller/android/Window.vala`](../../controller/android/Window.vala) close the company window after the row is deleted, then open [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala).

```vala
			this.registration.remove_row_deleted.connect(() => {
				this.app.running_window = false;
				var dropped = this.app.rpc as Argus.Controller.Session;
				if (dropped != null) {
					dropped.watching = false;
				}
				this.leaving = true;
				this.close();
				new Dialog.Bootstrap(this.app);
			});
```

- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) `check` probes remaining saved companies. With none left, it offers `Demo Mode` and `Add a connection`. It does not open Demo Mode by itself.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### Phase 1 — Park the destination until Companies overview exists

- Why
  - Companies overview is the next page to look at.
  - Live deregister currently returns to Bootstrap.
  - After that overview exists, a live deregister should open it.
- No product code in this report until Companies overview is in the tree.

### LLM

- ℹ️ Mockup: [`docs/mockups/overview dashboard.png`](../mockups/overview%20dashboard.png). Header title `Companies overview`. Left list starts with `All Companies (Overview)`.
- ℹ️ Earlier dashboard report reserved the name Dashboard for that later overview: [`docs/bugs/2027-01-01-FEATURE-company-dashboard-mobile-layout.md`](2027-01-01-FEATURE-company-dashboard-mobile-layout.md).
- ℹ️ Deregister row report: [`docs/bugs/2027-01-02-FEATURE-company-dashboard-pencil-reconnect-deregister.md`](2027-01-02-FEATURE-company-dashboard-pencil-reconnect-deregister.md).
- 🚫 Do not open Demo Mode after a live deregister.
- 🚫 Do not implement the overview hop in this parking report.
- ⏳ Waiting on the Companies overview page.
