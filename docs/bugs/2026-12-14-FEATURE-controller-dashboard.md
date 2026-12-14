# Controller dashboard shows counts and jumps to each place
**Status:** ⏳

### User decisions required

- 💩 Approve **Proposed fix** before product code changes.

### User reported

- 🔷 The phone title is the full application name: Argus RM Controller - Dashboard.
- 🔷 The same top bar continues: Argus RM Controller - Assets, Argus RM Controller - Distributables, and the same dash for the other pages.
- 🔷 Argus has a capital A, RM is capitals, and Controller has a capital C.
- 🔷 The version stays on the left bar. It stays off the top bar.
- 🔷 Registration says Argus Remote Manager. It should say Argus RM Controller and the version.
- 🔷 The front page has two rows of rectangles.
- 🔷 The first rectangle is Assets. The count is large, for example 7, and underneath it says 7 machines.
- 🔷 The rectangle on the right is how many machines have software that needs updating, for example 6 machines require software updates.
- 🔷 Monitoring moves under Distributables in the left menu, so it is the third place after Assets and Distributables.
- 🔷 The monitoring rectangle shows critical on the left and warnings on the right. Critical is red, warnings are yellow, and a count of zero is grey.
- 🔷 Those two jump to the monitoring tabs.
- 🔷 Under that, the dashboard is text that links to each place.
- 🔷 Distributables: applications that can be installed or upgraded.
- 🔷 Tasks: tasks that can be run on the computers.
- 🔷 Repositories moves before Scripts in the left menu.
- 🔷 Repositories: repositories of scripts and configuration data checked out from Git.
- 🔷 Scripts: scripts that can be run on the assets.
- 🔷 At the bottom: add or remove agents or controllers.
- 🔷 Where the company name is shown, a Switch company button opens the companies page.
- 🔷 The rectangles and the text are quick links. Some of them also show a count.
- 🔷 The counts are separate square boxes with rounded corners. The text in each box is centred.
- 🔷 Each box has a title, then the count at about twice the title size.
- 🔷 Assets shows the count, then a breakdown such as 2 Windows, 5 Debian. It does not say 7 machines.
- 🔷 The second box is titled Updates. It stands on its own.
- 🔷 The lower boxes are titled Critical issues and Warnings. Each one stands on its own.
- 🔷 Assets is blue. Updates is red when the count is above zero, and grey when the count is zero.
- 🔷 The middle of the page is the Argus logo, a bit smaller than it is now, then the company name, then the demo hint, which can collapse, then Switch company as a blue link.
- 🔷 Windows and Debian are stacked, one line each, under the Assets count.
- 🔷 On the desktop the four squares are one horizontal row.
- 🔷 Clicking Assets, Updates, Critical issues, or Warnings opens that tab.
- 🔷 The demo hint says this is a demonstration of what the data looks like, and that Switch company sets up a connection to a real Argus RM server.

```
+-----------------------------+----------------------------------------------------------------------------------------+
| Argus RM Controller 0.1.148 |                            Argus RM Controller - Dashboard                             |
+-----------------------------+----------------------------------------------------------------------------------------+
| Dashboard                   |                                     ( Argus logo )                                     |
| Assets                      |                                                                                        |
| Distributables              |                                      Demo company                                      |
| Monitoring                  |                                                                                        |
| Tasks                       |                  This is a demonstration of what the data looks like.                  |
| Repositories                |                   You can use Switch company to set up a connection                    |
| Scripts                     |                               to a real Argus RM server.                               |
|                             |                                       [collapse]                                       |
|                             |                                                                                        |
|                             |                                     Switch company                                     |
|                             |                                      (blue link)                                       |
|                             |                                                                                        |
|                             | .------------------.  .------------------.  .------------------.  .------------------. |
|                             | |      Assets      |  |     Updates      |  | Critical issues  |  |     Warnings     | |
|                             | |                  |  |                  |  |                  |  |                  | |
|                             | |        7         |  |        6         |  |        2         |  |        1         | |
|                             | |    2 Windows     |  |                  |  |                  |  |                  | |
|                             | |     5 Debian     |  |                  |  |                  |  |                  | |
|                             | '------------------'  '------------------'  '------------------'  '------------------' |
|                             |         blue           red, grey at zero     red, grey at zero    yellow, grey at zero |
|                             |                                                                                        |
|                             |                                     Distributables                                     |
|                             |                     Applications that can be installed or upgraded                     |
|                             |                                                                                        |
|                             |                                         Tasks                                          |
|                             |                         Tasks that can be run on the computers                         |
|                             |                                                                                        |
|                             |                                      Repositories                                      |
|                             |                     Repositories of scripts and configuration data                     |
|                             |                                  checked out from Git                                  |
|                             |                                                                                        |
|                             |                                        Scripts                                         |
|                             |                         Scripts that can be run on the assets                          |
|                             |                                                                                        |
|                             |                          Add or remove agents or controllers                           |
| ----------                  |                                                                                        |
| Agent / Controller          |                                                                                        |
| registration                |                                                                                        |
| Switch company              |                                                                                        |
+-----------------------------+----------------------------------------------------------------------------------------+
```

### Success scenario

- The top bar is `Argus RM Controller - Dashboard` on the dashboard, `Argus RM Controller - Assets` on Assets, `Argus RM Controller - Distributables` on Distributables, and the same pattern for Monitoring, Tasks, Repositories, and Scripts.
- That top bar has no version.
- The left bar shows `Argus RM Controller` and the version, as in `Argus RM Controller 0.1.148`.
- Registration window titles say `Argus RM Controller` and the version.
- The dashboard page is centred.
- The Argus logo is first, smaller than the current half-pane picture.
- The company name is under the logo.
- The demo hint is under the company name. It reads: This is a demonstration of what the data looks like. You can use Switch company to set up a connection to a real Argus RM server.
- The user can collapse that hint. A company with an empty hint leaves no gap.
- Switch company is a blue text link under the hint. It opens the companies page.
- The left menu order is Dashboard, Assets, Distributables, Monitoring, Tasks, Repositories, Scripts.
- Agent / Controller registration and Switch company stay pinned at the bottom of the menu.
- Four separate square boxes with rounded corners sit under the link. On the desktop they are one horizontal row. A narrow window uses two rows of two: Assets and Updates, then Critical issues and Warnings. The text in each box is centred.
- Each box shows its title, then the count at about twice the title size.
- Assets is blue. Under the count, each system is its own line, for example 2 Windows and then 5 Debian. It opens Assets.
- Updates is its own box. The box is red when the count is above zero, and grey when the count is zero. It opens Distributables.
- Critical issues is its own box. The box is red when the count is above zero, and grey when the count is zero.
- Warnings is its own box. The box is yellow when the count is above zero, and grey when the count is zero.
- Critical opens Active Issues with the Critical filter selected. Warnings opens Active Issues with the Warning filter selected, unless those targets change in **User decisions required**.
- Text rows open Distributables, Tasks, Repositories, Scripts, and Agent / Controller registration.
- The Distributables row says applications that can be installed or upgraded.
- The Tasks row says tasks that can be run on the computers.
- The Repositories row says repositories of scripts and configuration data checked out from Git.
- The Scripts row says scripts that can be run on the assets.
- The last row says add or remove agents or controllers.
- While the connection is down, Reconnect is still on the dashboard and still retries.

### Current behavior

- What you said
  - The dashboard should name the connection, show asset and monitoring counts, and link to the other places.
  - Monitoring should sit under Distributables. Repositories should sit before Scripts.
  - The top bar should read Argus RM Controller, then a dash and the page name, with no version.
  - The version stays on the left bar.
  - Registration should say Argus RM Controller and the version.
  - The page centre is a smaller Argus logo, the company name, the collapsible demo hint, and a blue Switch company link.
  - Assets, Updates, Critical issues, and Warnings are four separate rounded boxes. On the desktop they are one row. The count is about twice the title size. Assets is blue, with each system on its own line. Updates is red, or grey at zero. Each box opens its tab.
  - The demo hint says this is a demonstration of what the data looks like, and that Switch company sets up a connection to a real Argus RM server.
- Observable product outcome
  - The dashboard is still the centred logo and Reconnect.
  - The menu order is still Dashboard, Assets, Distributables, Tasks, Monitoring, Scripts, Repositories.
  - No product code changed in this turn.

### Codebase observed behavior

- [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala) shows the company name, then the hint, then a logo that fills the middle half of the page. `fill` copies the company title and hint. An empty hint is hidden. `reconnect` is hidden while the connection is up.
- [`controller/TabList.vala`](../../controller/TabList.vala) place order is `dashboard`, `assets`, `distributables`, `tasks`, `monitoring`, `scripts`, `repositories`. Agent / Controller registration and Switch company are pinned under that list.
- [`controller/Window.vala`](../../controller/Window.vala) and [`controller/android/Window.vala`](../../controller/android/Window.vala) set the left bar to `Argus RM` plus `Argus.VERSION`. The content title is `server.title + " - " + place`, or `Argus RM` when that title is empty. The content title has no version.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) sets the registration window title to `Argus Remote Manager` plus `Argus.VERSION`.
- [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) does the same when `is_controller` is set. The agent window title stays `Argus RM Agent` plus the version.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) `unload` sets the window title to `Argus Remote Manager` plus the version, and the large label to `Argus Remote Manager` with no version.
- [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `title` returns `hostname`, then `name`, then the first address, then `Server`. `hint` is empty when `id` is zero or more. Below zero it returns "Use Companies, below or on the menu, to connect to a real Argus RM server."
- [`controller/tab/Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala) has two pages: Active Issues and Monitors.
- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) Active Issues has All, Warning, and Critical toggles. Those toggles set the issue filter.
- [`shared/Monitoring/CheckStatus.vala`](../../shared/Monitoring/CheckStatus.vala) `WARNING` is 1 and `CRITICAL` is 2.
- [`controller/resources/style.css`](../../controller/resources/style.css) uses `#f5c211` for a warning dot and `#c01c28` for a critical dot.
- [`docs/rpc-commands.md`](../../docs/rpc-commands.md) `Agent.list` with `agent_id` 0 returns every registered machine. `MonitorCheck.issues` returns current non-OK results, and the displayed severity is `current_state`.
- No call in [`docs/rpc-commands.md`](../../docs/rpc-commands.md) returns a count of machines that need software updates. `PackageUpdates.refresh` asks an agent to report pending packages. It is not a fleet count.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### Phase 1 — Place order

- Why: Monitoring is after Tasks, and Repositories is after Scripts.
- Where: [`controller/TabList.vala`](../../controller/TabList.vala) `keys` and `titles`.
- Desktop and Android both build the pages from that array. Registration and Switch company stay pinned.

- **Remove**

```vala
		public string[] keys = {
			"dashboard",
			"assets",
			"distributables",
			"tasks",
			"monitoring",
			"scripts",
			"repositories"
		};
```

- **Replace with**

```vala
		public string[] keys = {
			"dashboard",
			"assets",
			"distributables",
			"monitoring",
			"tasks",
			"repositories",
			"scripts"
		};
```

- **Remove**

```vala
		public string[] titles = {
			"Dashboard",
			"Assets",
			"Distributables",
			"Tasks",
			"Monitoring",
			"Scripts",
			"Repositories"
		};
```

- **Replace with**

```vala
		public string[] titles = {
			"Dashboard",
			"Assets",
			"Distributables",
			"Monitoring",
			"Tasks",
			"Repositories",
			"Scripts"
		};
```

- **Add** `select_key` on [`controller/TabList.vala`](../../controller/TabList.vala). The dashboard squares and links call it. Selecting the row runs the existing `chosen` signal.

```vala
		/**
		 * Select a sidebar place by its page name.
		 *
		 * Registration and Switch company live on the pinned
		 * list. Every other name is a scrolling place.
		 *
		 * @param key page name, such as ''assets'' or ''settings''
		 */
		public void select_key(string key)
		{
			if (this.settings_list != null) {
				for (var i = 0; ; i++) {
					var row = this.settings_list.get_row_at_index(i);
					if (row == null) {
						break;
					}
					if (row.name != key) {
						continue;
					}
					this.places.unselect_all();
					this.settings_list.select_row(row);
					return;
				}
			}
			for (var i = 0; ; i++) {
				var row = this.places.get_row_at_index(i);
				if (row == null) {
					return;
				}
				if (row.name != key) {
					continue;
				}
				if (this.settings_list != null) {
					this.settings_list.unselect_all();
				}
				this.places.select_row(row);
				return;
			}
		}
```

#### Phase 2 — Application name

- Why: the top bar should be the full name `Argus RM Controller - ` plus the place, the left bar should carry the version, and registration still says `Argus Remote Manager`.
- The header bar stays the title. Switch company is on the dashboard page.
- Left bar, in [`controller/Window.vala`](../../controller/Window.vala) and [`controller/android/Window.vala`](../../controller/android/Window.vala). Offline and Reconnecting stay as they are. The same string is the window title, the sidebar label, and the label restored when the connection returns.

- **Remove**

```vala
"Argus RM " + Argus.VERSION
```

- **Replace with**

```vala
"Argus RM Controller " + Argus.VERSION
```

- Desktop sidebar page title, [`controller/Window.vala`](../../controller/Window.vala).

- **Remove**

```vala
			var sidebar_page = new Adw.NavigationPage(sidebar_bar, "Argus RM");
```

- **Replace with**

```vala
			var sidebar_page = new Adw.NavigationPage(sidebar_bar, "Argus RM Controller");
```

- Top bar, both window files. Drop the company name from this label. The same assignment replaces the first label, the hostname notify, and `tabs.chosen`.

- **Remove**

```vala
			var host_name = server.title;
			if (host_name == "") {
				host_name = "Argus RM";
			}
			this.content_title_label = new Gtk.Label(
				host_name + " - " + this.place_title) {
				css_classes = { "title" }
			};
```

- **Replace with**

```vala
			this.content_title_label = new Gtk.Label(
				"Argus RM Controller - " + this.place_title) {
				css_classes = { "title" }
			};
```

- **Remove** the hostname notify that rewrites that label, in both window files. The company name stays on the dashboard page.

- **Remove**

```vala
				var name = this.server.title;
				if (name == "") {
					name = "Argus RM";
				}
				this.content_title_label.label = name + " - " + title;
```

- **Replace with**

```vala
				this.content_title_label.label = "Argus RM Controller - " + title;
```

- Registration titles. Leave `Argus RM Agent` as it is.

- **Remove** in [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala), in [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) when `is_controller` is set, and in [`controller/android/Window.vala`](../../controller/android/Window.vala) `unload`

```vala
"Argus Remote Manager " + Argus.VERSION
```

- **Replace with**

```vala
"Argus RM Controller " + Argus.VERSION
```

- **Remove** the large Android startup label

```vala
			host_box.append(new Gtk.Label("Argus Remote Manager") {
				css_classes = { "title-2" }
			});
```

- **Replace with**

```vala
			host_box.append(new Gtk.Label(
				"Argus RM Controller " + Argus.VERSION) {
				css_classes = { "title-2" }
			});
```

#### Phase 3 — Dashboard page

- Why: the page is the logo, the company name, and the hint. The counts and the links are missing, and the logo sits under the name.
- Where: [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala).
- Keep the Argus logo. Draw it smaller than the current half-pane picture, centred, above the company name.
- Keep the company name centred under the logo. `fill` still sets it.
- Keep the demo hint under the company name. The user can collapse it. An empty hint stays hidden, and that row takes no space.
- Where: [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `hint`.

- **Remove**

```vala
				return "Use Companies, below or on the menu, " +
					"to connect to a real Argus RM server.";
```

- **Replace with**

```vala
				return "This is a demonstration of " +
					"what the data looks like. " +
					"You can use Switch company to set up " +
					"a connection to a real Argus RM server.";
```
- Counts use calls that already exist. `Agent.list` with `agent_id` 0 counts rows whose `status` is 1. `SystemInfo.list` with `agent_id` 0 and `join` true supplies `platform` and `pkgs_status`. A `pkgs_status` of 2 is updates waiting. `MonitorCheck.issues` supplies `current_state`. No new RPC.
- A narrow window, including Android, uses a `Gtk.FlowBox` with `max_children_per_line` 4 and `min_children_per_line` 2. Four squares fit on one row on the desktop. When the row cannot fit four, Critical issues and Warnings wrap onto the next line.
- The logo is a 96 pixel image, above the company name. `Reconnect` stays at the bottom of the page.
- This phase names `tile`, `link`, `tone`, `refresh`, `select_key`, `show_issues`, and `show_status`.

- **Add** to [`controller/resources/style.css`](../../controller/resources/style.css)

```css
.dashboard-tile {
	border-radius: 12px;
}

.dashboard-tile.tile-assets {
	background-color: #1c71d8;
	color: #ffffff;
}

.dashboard-tile.tile-hot {
	background-color: #c01c28;
	color: #ffffff;
}

.dashboard-tile.tile-warm {
	background-color: #f5c211;
	color: #1c1c1c;
}

.dashboard-tile.tile-zero {
	background-color: #9a9a9a;
	color: #1c1c1c;
}

.dashboard-count {
	font-size: 2em;
	font-weight: 500;
}

button.dashboard-link {
	background: none;
	border: none;
	box-shadow: none;
	color: #1c71d8;
	text-decoration: underline;
}

button.dashboard-text {
	background: none;
	border: none;
	box-shadow: none;
}
```

- **Add** after `tasks_page` in [`controller/Window.vala`](../../controller/Window.vala) and [`controller/android/Window.vala`](../../controller/android/Window.vala)

```vala
		/**
		 * Monitoring page, so a dashboard square can open
		 * Active Issues on one status.
		 */
		public Tab.Monitoring.Page monitoring_page;
```

- **Remove** in both window files

```vala
				if (key == "monitoring") {
					pages.add_named(new Tab.Monitoring.Page(this), key);
					continue;
				}
```

- **Replace with**

```vala
				if (key == "monitoring") {
					this.monitoring_page = new Tab.Monitoring.Page(this);
					pages.add_named(this.monitoring_page, key);
					continue;
				}
```

- **Add** on [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala). Keep the existing toggle group and store it.

```vala
		private Adw.ToggleGroup status_group;
```

```vala
			this.status_group = status;
```

```vala
		/**
		 * Select All, Warning, or Critical on Active Issues.
		 *
		 * @param name ''all'', ''warning'', or ''critical''
		 */
		public void show_status(string name)
		{
			this.status_group.active_name = name;
		}
```

- **Replace** the constructor of [`controller/tab/Monitoring/Page.vala`](../../controller/tab/Monitoring/Page.vala)

```vala
		private Adw.ViewStack stack;
		private Issues issues;

		/**
		 * Put the tab switcher above the page content.
		 *
		 * @param window desktop controller window
		 */
		public Page(Argus.Controller.Window window)
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0
			);
			this.issues = new Issues(window);
			this.stack = new Adw.ViewStack() { hexpand = true, vexpand = true };
			this.stack.add_titled_with_icon(this.issues, "issues", "Active Issues",
				"dialog-warning-symbolic");
			this.stack.add_titled_with_icon(new Services(window), "services", "Monitors",
				"argus-monitors-symbolic");
			this.append(new Adw.ViewSwitcher() {
				stack = this.stack,
				policy = Adw.ViewSwitcherPolicy.WIDE,
				hexpand = true,
				margin_start = 12,
				margin_end = 12,
				margin_top = 6,
				margin_bottom = 4
			});
			this.append(this.stack);
		}

		/**
		 * Open Active Issues with one status selected.
		 *
		 * @param name ''warning'' or ''critical''
		 */
		public void show_issues(string name)
		{
			this.stack.visible_child_name = "issues";
			this.issues.show_status(name);
		}
```

- **Add** the new fields beside `hint` in [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala). **Replace** the constructor and `fill`. **Add** `tile`, `link`, `tone`, and `refresh`. The logo, company name, hint, link, squares, and text links are centred.

```vala
		public Gtk.Label assets_count;
		public Gtk.Label updates_count;
		public Gtk.Label critical_count;
		public Gtk.Label warnings_count;
		public Gtk.Box systems;
		public Gtk.Button updates_tile;
		public Gtk.Button critical_tile;
		public Gtk.Button warnings_tile;
		public Gtk.Expander hint_row;

		public Dashboard(Argus.Controller.Window window)
		{
			Object(orientation: Gtk.Orientation.VERTICAL, spacing: 0);
			this.window = window;
			this.hexpand = true;
			this.vexpand = true;
			var logo = new Gtk.Image.from_icon_name("org.roojs.ArgusController") {
				pixel_size = 96,
				halign = Gtk.Align.CENTER,
				margin_top = 24
			};
			this.append(logo);
			this.company_name = new Gtk.Label("") {
				halign = Gtk.Align.CENTER,
				margin_top = 12,
				wrap = true,
				visible = false,
				css_classes = { "title-1" }
			};
			this.append(this.company_name);
			this.hint = new Gtk.Label("") {
				halign = Gtk.Align.CENTER,
				wrap = true,
				margin_start = 24,
				margin_end = 24
			};
			this.hint_row = new Gtk.Expander("") {
				halign = Gtk.Align.CENTER,
				margin_top = 6,
				expanded = true,
				visible = false,
				child = this.hint
			};
			this.append(this.hint_row);
			var switch_company = new Gtk.Button.with_label("Switch company") {
				halign = Gtk.Align.CENTER,
				margin_top = 6,
				css_classes = { "dashboard-link" }
			};
			switch_company.clicked.connect(() => {
				this.window.tabs.select_key("settings");
			});
			this.append(switch_company);
			this.assets_count = new Gtk.Label("0");
			this.updates_count = new Gtk.Label("0");
			this.critical_count = new Gtk.Label("0");
			this.warnings_count = new Gtk.Label("0");
			this.systems = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				halign = Gtk.Align.CENTER
			};
			var flow = new Gtk.FlowBox() {
				homogeneous = true,
				selection_mode = Gtk.SelectionMode.NONE,
				min_children_per_line = 2,
				max_children_per_line = 4,
				column_spacing = 12,
				row_spacing = 12,
				halign = Gtk.Align.CENTER,
				margin_top = 18,
				margin_start = 12,
				margin_end = 12
			};
			var assets = this.tile("Assets", "tile-assets", this.assets_count, this.systems);
			assets.clicked.connect(() => {
				this.window.tabs.select_key("assets");
			});
			flow.append(assets);
			this.updates_tile = this.tile("Updates", "tile-zero", this.updates_count,
				new Gtk.Box(Gtk.Orientation.VERTICAL, 0));
			this.updates_tile.clicked.connect(() => {
				this.window.tabs.select_key("distributables");
			});
			flow.append(this.updates_tile);
			this.critical_tile = this.tile("Critical issues", "tile-zero",
				this.critical_count, new Gtk.Box(Gtk.Orientation.VERTICAL, 0));
			this.critical_tile.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues("critical");
			});
			flow.append(this.critical_tile);
			this.warnings_tile = this.tile("Warnings", "tile-zero",
				this.warnings_count, new Gtk.Box(Gtk.Orientation.VERTICAL, 0));
			this.warnings_tile.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues("warning");
			});
			flow.append(this.warnings_tile);
			this.append(flow);
			this.append(this.link("Distributables",
				"Applications that can be installed or upgraded", "distributables"));
			this.append(this.link("Tasks",
				"Tasks that can be run on the computers", "tasks"));
			this.append(this.link("Repositories",
				"Repositories of scripts and configuration data checked out from Git",
				"repositories"));
			this.append(this.link("Scripts",
				"Scripts that can be run on the assets", "scripts"));
			this.append(this.link("Add or remove agents or controllers",
				"", "registration"));
			this.reconnect = new Gtk.Button.with_label("Reconnect") {
				halign = Gtk.Align.CENTER,
				margin_top = 24,
				margin_bottom = 48,
				visible = false,
				css_classes = { "suggested-action" }
			};
			this.append(this.reconnect);
			this.map.connect(() => {
				this.refresh();
			});
		}

		/**
		 * Show this company's name, and its hint when it has one.
		 *
		 * A hint that was hidden opens. Collapsing it stays
		 * collapsed until the hint goes away and comes back.
		 *
		 * @param company the open company
		 */
		public void fill(SQT.Server company)
		{
			this.company_name.label = company.title;
			this.company_name.visible = company.title != "";
			var show = company.hint != "";
			if (show && !this.hint_row.visible) {
				this.hint_row.expanded = true;
			}
			this.hint.label = company.hint;
			this.hint_row.visible = show;
			this.refresh();
		}

		/**
		 * One centred count square.
		 *
		 * @param title the square name
		 * @param css colour class
		 * @param count the large number
		 * @param under lines under the number
		 * @return the square
		 */
		private Gtk.Button tile(
			string title,
			string css,
			Gtk.Label count,
			Gtk.Widget under
		) {
			var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			box.append(new Gtk.Label(title) {
				halign = Gtk.Align.CENTER
			});
			count.halign = Gtk.Align.CENTER;
			count.add_css_class("dashboard-count");
			box.append(count);
			box.append(under);
			return new Gtk.Button() {
				child = box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", css }
			};
		}

		/**
		 * One centred text link under the squares.
		 *
		 * @param title the place name
		 * @param note the line under the name, or empty
		 * @param key sidebar page name
		 * @return the link
		 */
		private Gtk.Button link(string title, string note, string key)
		{
			var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			box.append(new Gtk.Label(title) {
				halign = Gtk.Align.CENTER
			});
			if (note != "") {
				box.append(new Gtk.Label(note) {
					halign = Gtk.Align.CENTER,
					wrap = true,
					css_classes = { "dim-label" }
				});
			}
			var button = new Gtk.Button() {
				child = box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" }
			};
			button.clicked.connect(() => {
				this.window.tabs.select_key(key);
			});
			return button;
		}

		/**
		 * Paint Updates, Critical issues, or Warnings.
		 *
		 * @param button the square
		 * @param hot true when the count is above zero
		 * @param warm true for the yellow Warnings square
		 */
		private void tone(Gtk.Button button, bool hot, bool warm)
		{
			button.remove_css_class("tile-hot");
			button.remove_css_class("tile-warm");
			button.remove_css_class("tile-zero");
			if (!hot) {
				button.add_css_class("tile-zero");
				return;
			}
			if (warm) {
				button.add_css_class("tile-warm");
				return;
			}
			button.add_css_class("tile-hot");
		}

		/**
		 * Load the four counts and the system lines.
		 *
		 * A failed call leaves the numbers already shown.
		 */
		public void refresh()
		{
			this.window.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "Agent.list",
				args = OLLMrpc.args("i", 0)
			}, (obj, res) => {
				OLLMrpc.Response response;
				try {
					response = this.window.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					return;
				}
				if (response.error != null ||
					!response.retval.type().is_a(typeof(Gee.ArrayList))) {
					return;
				}
				var listed = (Gee.ArrayList<Argus.Shared.Agent>) response.retval.get_object();
				if (listed == null) {
					return;
				}
				var machines = 0;
				foreach (var row in listed) {
					if (row.status != 1) {
						continue;
					}
					machines++;
				}
				this.assets_count.label = machines.to_string();
			});
			this.window.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "SystemInfo.list",
				args = OLLMrpc.args("ib", 0, true)
			}, (obj, res) => {
				OLLMrpc.Response response;
				try {
					response = this.window.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					return;
				}
				if (response.error != null ||
					!response.retval.type().is_a(typeof(Gee.ArrayList))) {
					return;
				}
				var listed = (Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>) response.retval.get_object();
				if (listed == null) {
					return;
				}
				var child = this.systems.get_first_child();
				while (child != null) {
					var next = child.get_next_sibling();
					this.systems.remove(child);
					child = next;
				}
				var names = new Gee.ArrayList<string>();
				var counts = new Gee.HashMap<string, int>();
				var updates = 0;
				foreach (var row in listed) {
					if (row.pkgs_status == 2) {
						updates++;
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
					this.systems.append(new Gtk.Label(@"$(counts.get(shown)) $(shown)") {
						halign = Gtk.Align.CENTER
					});
				}
				this.updates_count.label = updates.to_string();
				this.tone(this.updates_tile, updates > 0, false);
			});
			this.window.app.rpc.call.begin(new OLLMrpc.Request() {
				method = "MonitorCheck.issues"
			}, (obj, res) => {
				OLLMrpc.Response response;
				try {
					response = this.window.app.rpc.call.end(res);
				} catch (GLib.Error e) {
					return;
				}
				if (response.error != null) {
					return;
				}
				var critical = 0;
				var warnings = 0;
				if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
					var listed = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
					if (listed != null) {
						foreach (var row in listed) {
							if (row.current_state == (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) {
								critical++;
								continue;
							}
							if (row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.WARNING) {
								continue;
							}
							warnings++;
						}
					}
				}
				this.critical_count.label = critical.to_string();
				this.warnings_count.label = warnings.to_string();
				this.tone(this.critical_tile, critical > 0, false);
				this.tone(this.warnings_tile, warnings > 0, true);
			});
		}
```

### LLM

- ℹ️ docs/bug-fix-process.md
- ℹ️ controller/tab/Dashboard.vala
- ℹ️ controller/TabList.vala
- ℹ️ controller/Window.vala
- ℹ️ controller/android/Window.vala
- ℹ️ controller/tab/Monitoring/Page.vala
- ℹ️ controller/tab/Monitoring/Issues.vala
- ℹ️ controller/tab/Settings.vala
- ℹ️ shared/SQT/Server.vala
- ℹ️ shared/Monitoring/CheckStatus.vala
- ℹ️ docs/rpc-commands.md
- 💩 The first pass treated the top bar as `Argus RM - Dashboard`. The correction is the full name `Argus RM Controller - Dashboard`, with the version only on the left bar.
- ℹ️ [`controller/About.vala`](../../controller/About.vala) still says Argus Remote Manager. This report changes the bars and the registration titles.
- 💩 "scripts sorry" in the request is read as the menu correction that Repositories comes before Scripts. Tasks stays its own row.
- 💩 Sample counts in the sketch are 7 assets, with 2 Windows and 5 Debian on separate lines, 6 updates, 2 critical, and 1 warning. They are not live data.
- 💩 Clicking a box opens its page. Updates opens Distributables. Critical issues and Warnings open Active Issues with that filter selected.
- 💩 Critical stays red and Warnings stays yellow, from the earlier instruction. This pass added blue for Assets and red or grey for Updates.
- 🚫 Switch company in the window header bar. It is a blue link on the page, under the hint.
- ℹ️ Updates counts `SystemInfo.list` rows whose `pkgs_status` is 2. That is the existing updates-waiting flag. No new RPC.
