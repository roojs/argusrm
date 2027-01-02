# Company dashboard on the phone only vaguely resembles the company mockup

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 This is a screenshot of the dashboard which bears only vague resemblance to the actual design.
- 🔷 The mockup is the gold standard. The current page does not look like that mockup.
- 🔷 The page should be almost pixel perfect against the mockup.
- 🔷 Your arrows look a bit pathetic.

### Success scenario

- The phone company dashboard follows `docs/mockups/company daskboard.webp`, with the existing header kept.
- Company name is the compact bold mockup size. The bird sits on the right.
- Version and the asset summary sit on one dim line under the company, for example `0.1.168 · 27 Assets (1 Windows, 26 Debian)`.
- Demo Mode shows that version line. Demo hello is this controller version.
- Critical, Warning, and Updates are small light pills with a colour dot.
- Each issue row is a thin tinted bar with a colour dot and the short line `machine · check (elapsed)`.
- Critical and warning boxes stay one box each, with the first five rows, and a tap still opens the matching Monitoring filter.
- Distributables, Tasks, Repositories, Scripts, and Agents / Controllers are full-width white rows with a hairline separator, the current subtext, and a right chevron.
- Demo Mode still hides the pencil and the deregister footer.
- The header stays `Argus RM Controller - Company Dashboard`.

### Current behavior

- What you said
  - This is a screenshot of the dashboard which bears only vague resemblance to the actual design.
- Tool calls
  - Read the attached phone screenshot of Demo Mode Company Dashboard.
  - Read [`docs/mockups/company daskboard.webp`](../mockups/company%20daskboard.webp).
  - Read [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala).
  - Read [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala).
  - Read [`controller/resources/style.css`](../../controller/resources/style.css) company dashboard rules.
- Observable outcome
  - Header is `Argus RM Controller - Company Dashboard`.
  - Company name is `Demo Mode`. The bird sits on the right. The pencil is hidden.
  - No version line is on the page.
  - Asset summary is `27 Assets (1 Windows, 26 Debian)`.
  - Pills read `1 Critical`, `1 Warning`, `1 Updates`.
  - Critical row reads `npb-stock · Disk space (19d 19h) DISK CRITICAL - /srv ...`.
  - Warning row reads `npb-stock · Load average (18d 2h) WARNING - load ave...`.
  - Place titles are underlined blue links with the current subtext. There is no card and no chevron.

### Codebase observed behavior

- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) `fill` reads hello only after a cast to `Argus.Controller.Session`.

```vala
			var live = this.window.app.rpc as Argus.Controller.Session;
			this.version_label.label = "";
			this.version_label.visible = false;
			if (live != null && live.hello != null &&
				live.hello.version != null && live.hello.version != "") {
				this.version_label.label = live.hello.version;
				this.version_label.visible = true;
			}
```

- [`controller/Demo/Session.vala`](../../controller/Demo/Session.vala) is `OLLMrpc.Client.SocketSession`. Demo `connect` sets `hello.version` to `Argus.VERSION`. The dashboard cast fails, so Demo Mode hides the version.
- [`controller/Application.vala`](../../controller/Application.vala) `rpc` is `OLLMrpc.Client.SocketSession`. Live and Demo sessions both carry `hello` on that object.
- [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) paints version and assets as two labels. The mockup puts both on one dim line.
- [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala) builds a vertical title and subtitle. The title uses `company-dashboard-place`.
- [`controller/resources/style.css`](../../controller/resources/style.css) still paints that title as the old dashboard link.

```css
label.company-dashboard-place {
	color: #1c71d8;
	text-decoration: underline;
}

button.company-dashboard-text {
	background: none;
	border: none;
	box-shadow: none;
	border-radius: 8px;
	padding: 4px 8px;
	cursor: pointer;
}
```

- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) `view_issue_line` appends `view_status_output` after the elapsed brackets.
- [`controller/resources/demo-company.sql`](../../controller/resources/demo-company.sql) `check_disk` output is `DISK CRITICAL - /srv 94% used`.
- [`docs/mockups/company daskboard.webp`](../mockups/company%20daskboard.webp) shows company, bird, one dim version-and-assets line, dotted pills, one short critical row, then white place rows with subtext and a chevron. Its top bar is unused.

### Debugging

#### Current debug output

- `emulator-5554` Demo Mode Company Dashboard, controller **0.1.168**, installed 2027-01-01 18:24:21, screenshot `/tmp/argus-dashboard-mockup/emu-company-dashboard-5.png`
  - Header `Argus RM Controller - Company Dashboard`.
  - Compact `Demo Mode` with the bird on the right. No pencil.
  - Dim line `0.1.168 · 27 Assets (1 Windows, 26 Debian)`.
  - Light pills with dots: `1 Critical`, `1 Warning`, `1 Updates`.
  - Critical row `npb-stock · Disk space (19d 20h)`.
  - Warning row `npb-stock · Load average (18d 2h)`.
  - Place cards with the current subtext and a right chevron.
- `emulator-5554` tap on the Distributables card, screenshot `/tmp/argus-dashboard-mockup/emu-after-distributables.png`
  - Header became `Argus RM Controller - Distributables`.
- `emulator-5554` Android back, screenshot `/tmp/argus-dashboard-mockup/emu-company-dashboard-back.png`
  - Company Dashboard returned with the same version line and cards.
- `emulator-5554` `cache/argusrm/controller.log`, same start
  ```
  10:14:56.630762: G_LOG_LEVEL_CRITICAL : gtk_box_append: assertion 'gtk_widget_get_parent (child) == NULL' failed
  ```

#### Debug code added (remove when complete)

None.

### Proposed fix

- Why
  - The applied page kept the old underlined place links and hid Demo Mode version.
  - Match the mockup body. Keep the existing header, the current place subtext, Agents / Controllers, and Demo Mode hiding the pencil and footer.
  - Read version from `app.rpc.hello`, which Demo Mode already fills.
  - No new method.
- Keep
  - Header title and menu.
  - Place destinations and current subtext.
  - Issue boxes as one tap target, first five rows.
  - Demo Mode hides the pencil and the footer.
- ASCII, narrow Demo Mode after the change

```text
+------------------------------------------+
| Argus RM Controller - Company Dashboard  |
+------------------------------------------+
| Demo Mode                            bird |
| 0.1.168 · 27 Assets (1 Windows, 26 Debian)|
|                                          |
| (1 Critical) (1 Warning) (1 Updates)     |
|                                          |
| +--------------------------------------+ |
| | npb-stock · Disk space (19d 19h) ... | |
| +--------------------------------------+ |
| | npb-stock · Load average (18d 2h) ...| |
| +--------------------------------------+ |
|                                          |
| Distributables                         > |
|   Applications that can be installed...  |
| Tasks                                  > |
|   Tasks that can be run on the computers |
| Repositories                           > |
|   Repositories of scripts and ...        |
| Scripts                                > |
|   Scripts that can be run on the assets  |
| Agents / Controllers                   > |
|   Add or remove agents or controllers    |
+------------------------------------------+
```

### ✔️ Phase 1 — version from `app.rpc.hello`

**Why:** Demo Mode hello never reaches `fill`, so the version line stays hidden.

**Where:** [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) `fill`.

#### Remove

```vala
			var live = this.window.app.rpc as Argus.Controller.Session;
			this.version_label.label = "";
			this.version_label.visible = false;
			if (live != null && live.hello != null &&
				live.hello.version != null && live.hello.version != "") {
				this.version_label.label = live.hello.version;
				this.version_label.visible = true;
			}
```

#### Replace with

```vala
			this.version_label.label = "";
			this.version_label.visible = false;
			if (this.window.app.rpc.hello.version != "") {
				this.version_label.label = this.window.app.rpc.hello.version;
				this.version_label.visible = true;
			}
```

### ✔️ Phase 2 — one dim line for version and assets

**Why:** The mockup puts version and the asset summary on one line under the company.

**Where:** [`controller/tab/CompanyDashboard.vala`](../../controller/tab/CompanyDashboard.vala) constructor and `fill`.

#### Remove — constructor version and assets labels

```vala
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
```

#### Replace with

Keep `version_label` as the one summary line. `assets_summary` stays the same object and is no longer appended.

```vala
			this.version_label = new Gtk.Label("") {
				halign = Gtk.Align.START,
				margin_top = 4,
				margin_start = 18,
				margin_end = 18,
				wrap = true,
				css_classes = { "dim-label" }
			};
			page.append(this.version_label);
			this.assets_summary = new Gtk.Label("") {
				visible = false
			};
```

#### Remove — `fill` asset summary paint

```vala
			this.assets_summary.label = this.company_detail.assets.to_string() + " Assets";
			if (this.platforms.get_n_items() < 1) {
				return;
			}
			string[] parts = {};
			for (var i = 0; i < this.platforms.get_n_items(); i++) {
				var platform = (Argus.Shared.SQV.CompanyPlatform)
					this.platforms.get_item(i);
				parts += platform.count.to_string() + " " + platform.name;
			}
			this.assets_summary.label = this.assets_summary.label +
				" (" + string.joinv(", ", parts) + ")";
```

#### Replace with

```vala
			var summary = this.company_detail.assets.to_string() + " Assets";
			if (this.platforms.get_n_items() > 0) {
				string[] parts = {};
				for (var i = 0; i < this.platforms.get_n_items(); i++) {
					var platform = (Argus.Shared.SQV.CompanyPlatform)
						this.platforms.get_item(i);
					parts += platform.count.to_string() + " " + platform.name;
				}
				summary = summary + " (" + string.joinv(", ", parts) + ")";
			}
			if (this.version_label.label != "") {
				summary = this.version_label.label + " · " + summary;
			}
			this.version_label.label = summary;
			this.version_label.visible = true;
```

### ✔️ Phase 3 — place rows match the mockup cards

**Why:** The place list still uses the old underlined blue links. The mockup uses a white row, the current subtext, and a chevron.

**Where:** [`controller/widget/DashboardButton.vala`](../../controller/widget/DashboardButton.vala) constructor. [`controller/resources/style.css`](../../controller/resources/style.css) after `label.company-dashboard-place`.

#### Remove — `DashboardButton` child

```vala
			var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				hexpand = true
			};
			box.append(new Gtk.Label(title) {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "company-dashboard-place" },
				cursor = pointer
			});
			box.append(new Gtk.Label(subtitle) {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			this.child = box;
			this.hexpand = true;
			this.css_classes = { "company-dashboard-text" };
			this.cursor = pointer;
```

#### Replace with

```vala
			var text = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				hexpand = true
			};
			text.append(new Gtk.Label(title) {
				halign = Gtk.Align.START,
				xalign = 0,
				css_classes = { "company-dashboard-place" },
				cursor = pointer
			});
			text.append(new Gtk.Label(subtitle) {
				halign = Gtk.Align.START,
				xalign = 0,
				wrap = true,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			var box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
				hexpand = true
			};
			box.append(text);
			box.append(new Gtk.Label("›") {
				valign = Gtk.Align.CENTER,
				css_classes = { "dim-label" },
				cursor = pointer
			});
			this.child = box;
			this.hexpand = true;
			this.css_classes = { "company-dashboard-card" };
			this.cursor = pointer;
```

#### Remove — place CSS

```css
button.company-dashboard-text {
	background: none;
	border: none;
	box-shadow: none;
	border-radius: 8px;
	padding: 4px 8px;
	cursor: pointer;
}

button.company-dashboard-text:hover {
	background-color: alpha(#1c71d8, 0.08);
}

label.company-dashboard-place {
	color: #1c71d8;
	text-decoration: underline;
}
```

#### Replace with

```css
button.company-dashboard-card {
	background-color: #ffffff;
	border: 1px solid #e4e4e7;
	box-shadow: none;
	border-radius: 12px;
	padding: 12px 14px;
	cursor: pointer;
}

button.company-dashboard-card:hover {
	background-color: #f7f7f8;
}

label.company-dashboard-place {
	color: #1c1c1c;
	font-weight: 600;
	text-decoration: none;
}
```

### ✔️ Phase 4 — `CHANGELOG.md`

**Why:** Record the company dashboard look.

**Where:** Under `## [0.1.168] - Unreleased`. Add `### Changed` if that heading is missing.

#### Add

```markdown
- Company dashboard follows the company mockup: version and assets on one line, and place rows as cards with a chevron. Demo Mode shows the controller version.
```

### LLM

- ℹ️ Opened 2027-01-01 from the phone Demo Mode screenshot.
- ℹ️ Mockup: `docs/mockups/company daskboard.webp`. Converted copy: `/tmp/argus-mockups/company-daskboard.png`.
- ℹ️ Applied layout report: 2027-01-01-FEATURE-company-dashboard-mobile-layout.md.
- ℹ️ Header stays the current controller title. Mockup back bar stays unused.
- ℹ️ Place subtext stays the current sentences. Mockup subtext stays unused.
- ℹ️ Agents / Controllers stays. Mockup stops at Scripts.
- ℹ️ Demo Mode still hides the pencil and the deregister footer.
- ℹ️ Company switching stays off this page.
- 💩 Version hide is the `Argus.Controller.Session` cast. Demo `Session` is `OLLMrpc.Client.SocketSession`.
- 💩 Place titles still use `label.dashboard-place` colours from the old dashboard.
- 🚫 Do not copy the mockup top bar.
- 🚫 Do not restore underlined blue place titles.
- ✔️ User said the mockup is the gold standard. Issue line is now `machine · check (elapsed)`.
- ✔️ Compact name, dotted pills, thin issue bars, and tighter place cards applied.
- ✔️ `ninja -C build controller/argusrm-controller` linked.
- ✔️ `PIXIEWOOD_USE_PIXIE=1 bash packaging/android/build-apk.sh` succeeded.
- ✔️ APK installed on `emulator-5554` 2027-01-01 18:24:21. Screenshot `/tmp/argus-dashboard-mockup/emu-company-dashboard-5.png`.
- ✔️ Pixel pass: full-width place rows, measured type and spacing. Screenshot `/tmp/argus-dashboard-mockup/emu-company-dashboard-8.png`. Overlay `/tmp/argus-mockups/overlay-8.png`.
- ✔️ `ninja -C build controller/argusrm-controller` linked after the pixel pass.
- ✔️ `PIXIEWOOD_USE_PIXIE=1 bash packaging/android/build-apk.sh` succeeded. APK installed on `emulator-5554` 2027-01-01 18:31:34.
- 💩 Place chevron was the `›` character. That glyph is thin and small.
- ✔️ Place chevron is `argus-chevron-symbolic`. Screenshot `/tmp/argus-dashboard-mockup/emu-company-dashboard-11.png`.
- ✔️ `ninja -C build controller/argusrm-controller` linked after the chevron change.
- ✔️ `PIXIEWOOD_USE_PIXIE=1 bash packaging/android/build-apk.sh` succeeded. APK installed on `emulator-5554` 2027-01-02 08:15:49.
- ℹ️ Header, current place subtext, and Agents / Controllers stay from the earlier dashboard request.
- ℹ️ Company down-arrow stays off this page until left-nav switching.
- ℹ️ `docs/bug-fix-process.md`, `docs/guide-to-writing-bug-reports.md`, `controller/tab/CompanyDashboard.vala`, `controller/widget/DashboardButton.vala`, `controller/resources/style.css`, `controller/Demo/Session.vala`, `shared/SQT/MonitorState.vala`.
