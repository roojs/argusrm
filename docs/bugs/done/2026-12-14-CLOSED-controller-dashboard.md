# Controller dashboard shows counts and jumps to each place
**Status:** ✅

### User decisions required

None.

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
- 🔷 While the dashboard is the page on screen, a notice about those counts loads them again.
- 🔷 The asset count is three high. There are eight assets under management on the main server. It is counting controllers or the server as well.
- 🔷 Distributables, Tasks, Repositories, Scripts, and add or remove controllers need a distinct space between each group.
- 🔷 Those titles should be the blue Switch company link. The text is clickable, and the pointer changes when the mouse is over them.
- 🔷 The pointer also changes over the four count boxes. The primary number is bold. The frame shows a hover state. They behave like buttons.
- 🔷 When the window is too small, the dashboard scrolls. It does not squash the page under the header.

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
- While the dashboard is the page on screen, a notice that changes those counts loads them again. Showing another page ignores those notices. Opening the dashboard still loads them.
- A machine accepted or removed loads the four counts and the system lines again.
- A posted `SystemInfo`, `OsVersion`, or `PackageUpdates` snapshot loads them again.
- A machine connecting or disconnecting does not. That does not change the registered count, the system lines, or the updates count.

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
  - While the dashboard is the page on screen, a notice about the counts loads them again.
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
- [`controller/Window.vala`](../../controller/Window.vala) and [`controller/android/Window.vala`](../../controller/android/Window.vala) turn `event.osquery` into `Application.db_changed`. The action is the table name. The argument is the agent id. [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) reloads on `SystemInfo`, `OsVersion`, `LoggedInUsers`, and `PackageUpdates` when that page is mapped.
- `event.agent` is a broadcast. `accepted` and `removed` change the registered machines. `connected` and `disconnected` do not change `status` 1.
- `MonitorCheck.report` stores a result and does not broadcast. `controller.monitor_checked` goes only to the controller that asked for that recheck. No notice tells every controller that the issue counts changed.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✅ Phase 1 — Place order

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

#### ✅ Phase 2 — Application name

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

- **Remove** the hostname notify in both window files. The top bar no longer follows the company. The company name stays on the dashboard, and `fill` reads it when that page is shown.

- **Remove**

```vala
			this.server.notify.connect((obj, pspec) => {
				if (pspec.name != "hostname") {
					return;
				}
				var name = this.server.title;
				if (name == "") {
					name = "Argus RM";
				}
				this.content_title_label.label = name + " - " + this.place_title;
				this.dashboard.fill(this.server);
			});
```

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

#### ✅ Phase 3 — Dashboard page

- Why: the page is the logo, the company name, and the hint. The counts and the links are missing, and the logo sits under the name.
- Where: [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala).
- Keep the Argus logo. Draw it smaller than the current half-pane picture, centred, above the company name.
- Keep the company name centred under the logo. `fill` reads it from the window's server.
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
- `fill` is async. Showing the dashboard, or a matching notice while that page is on screen, starts it with `fill.begin()`. It reads the company from the window, then yields `Agent.list`, `SystemInfo.list`, and `MonitorCheck.issues`. Another page ignores the notice. `event.agent` `accepted` or `removed` matches the machine count. `db_changed` for `SystemInfo`, `OsVersion`, or `PackageUpdates` matches the system lines and the updates count. `connected`, `disconnected`, and `LoggedInUsers` do not match. There is no issue-count notice, so Critical issues and Warnings move when the page opens or when one of those other notices already starts `fill`.
- A narrow window, including Android, uses a `Gtk.FlowBox` with `max_children_per_line` 4 and `min_children_per_line` 2. Four squares fit on one row on the desktop. When the row cannot fit four, Critical issues and Warnings wrap onto the next line.
- The logo is a 96 pixel image, above the company name. `Reconnect` stays at the bottom of the page.
- This phase names `fill`, `select_key`, `show_issues`, and `show_status`. The squares and the text rows are built in the constructor.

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

- **Add** the new fields beside `hint` in [`controller/tab/Dashboard.vala`](../../controller/tab/Dashboard.vala). **Replace** the constructor and `fill`. The logo, company name, hint, squares, and text rows are centred. The constructor builds each square and each text row in place. `fill` takes no company. It reads `this.window.server`.

- **Remove** at the end of `open` in [`controller/Window.vala`](../../controller/Window.vala) and [`controller/android/Window.vala`](../../controller/android/Window.vala). Showing the dashboard starts `fill`.

```vala
			this.dashboard.fill(this.server);
```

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
		public Adw.ToastOverlay toasts;

		public Dashboard(Argus.Controller.Window window)
		{
			Object(orientation: Gtk.Orientation.VERTICAL, spacing: 0);
			this.window = window;
			this.hexpand = true;
			this.vexpand = true;
			var page = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true
			};
			this.toasts = new Adw.ToastOverlay() {
				child = page,
				hexpand = true,
				vexpand = true
			};
			this.append(this.toasts);
			var logo = new Gtk.Image.from_icon_name("org.roojs.ArgusController") {
				pixel_size = 96,
				halign = Gtk.Align.CENTER,
				margin_top = 24
			};
			page.append(logo);
			this.company_name = new Gtk.Label("") {
				halign = Gtk.Align.CENTER,
				margin_top = 12,
				wrap = true,
				visible = false,
				css_classes = { "title-1" }
			};
			page.append(this.company_name);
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
			page.append(this.hint_row);
			var switch_company = new Gtk.Button.with_label("Switch company") {
				halign = Gtk.Align.CENTER,
				margin_top = 6,
				css_classes = { "dashboard-link" }
			};
			switch_company.clicked.connect(() => {
				this.window.tabs.select_key("settings");
			});
			page.append(switch_company);
			this.assets_count = new Gtk.Label("0") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-count" }
			};
			this.updates_count = new Gtk.Label("0") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-count" }
			};
			this.critical_count = new Gtk.Label("0") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-count" }
			};
			this.warnings_count = new Gtk.Label("0") {
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-count" }
			};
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
			var assets_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			assets_box.append(new Gtk.Label("Assets") {
				halign = Gtk.Align.CENTER
			});
			assets_box.append(this.assets_count);
			assets_box.append(this.systems);
			var assets = new Gtk.Button() {
				child = assets_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-assets" }
			};
			assets.clicked.connect(() => {
				this.window.tabs.select_key("assets");
			});
			flow.append(assets);
			var updates_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			updates_box.append(new Gtk.Label("Updates") {
				halign = Gtk.Align.CENTER
			});
			updates_box.append(this.updates_count);
			this.updates_tile = new Gtk.Button() {
				child = updates_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-zero" }
			};
			this.updates_tile.clicked.connect(() => {
				this.window.tabs.select_key("distributables");
			});
			flow.append(this.updates_tile);
			var critical_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			critical_box.append(new Gtk.Label("Critical issues") {
				halign = Gtk.Align.CENTER
			});
			critical_box.append(this.critical_count);
			this.critical_tile = new Gtk.Button() {
				child = critical_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-zero" }
			};
			this.critical_tile.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues("critical");
			});
			flow.append(this.critical_tile);
			var warnings_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 4) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			warnings_box.append(new Gtk.Label("Warnings") {
				halign = Gtk.Align.CENTER
			});
			warnings_box.append(this.warnings_count);
			this.warnings_tile = new Gtk.Button() {
				child = warnings_box,
				width_request = 148,
				height_request = 148,
				css_classes = { "dashboard-tile", "tile-zero" }
			};
			this.warnings_tile.clicked.connect(() => {
				this.window.tabs.select_key("monitoring");
				this.window.monitoring_page.show_issues("warning");
			});
			flow.append(this.warnings_tile);
			page.append(flow);
			var distributables_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			distributables_box.append(new Gtk.Label("Distributables") {
				halign = Gtk.Align.CENTER
			});
			distributables_box.append(new Gtk.Label(
				"Applications that can be installed or upgraded") {
				halign = Gtk.Align.CENTER,
				wrap = true,
				css_classes = { "dim-label" }
			});
			var distributables = new Gtk.Button() {
				child = distributables_box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" }
			};
			distributables.clicked.connect(() => {
				this.window.tabs.select_key("distributables");
			});
			page.append(distributables);
			var tasks_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			tasks_box.append(new Gtk.Label("Tasks") {
				halign = Gtk.Align.CENTER
			});
			tasks_box.append(new Gtk.Label(
				"Tasks that can be run on the computers") {
				halign = Gtk.Align.CENTER,
				wrap = true,
				css_classes = { "dim-label" }
			});
			var tasks = new Gtk.Button() {
				child = tasks_box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" }
			};
			tasks.clicked.connect(() => {
				this.window.tabs.select_key("tasks");
			});
			page.append(tasks);
			var repositories_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			repositories_box.append(new Gtk.Label("Repositories") {
				halign = Gtk.Align.CENTER
			});
			repositories_box.append(new Gtk.Label(
				"Repositories of scripts and configuration data checked out from Git") {
				halign = Gtk.Align.CENTER,
				wrap = true,
				css_classes = { "dim-label" }
			});
			var repositories = new Gtk.Button() {
				child = repositories_box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" }
			};
			repositories.clicked.connect(() => {
				this.window.tabs.select_key("repositories");
			});
			page.append(repositories);
			var scripts_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			scripts_box.append(new Gtk.Label("Scripts") {
				halign = Gtk.Align.CENTER
			});
			scripts_box.append(new Gtk.Label(
				"Scripts that can be run on the assets") {
				halign = Gtk.Align.CENTER,
				wrap = true,
				css_classes = { "dim-label" }
			});
			var scripts = new Gtk.Button() {
				child = scripts_box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" }
			};
			scripts.clicked.connect(() => {
				this.window.tabs.select_key("scripts");
			});
			page.append(scripts);
			var registration_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 2) {
				halign = Gtk.Align.CENTER
			};
			registration_box.append(new Gtk.Label(
				"Add or remove agents or controllers") {
				halign = Gtk.Align.CENTER
			});
			var registration = new Gtk.Button() {
				child = registration_box,
				halign = Gtk.Align.CENTER,
				css_classes = { "dashboard-text" }
			};
			registration.clicked.connect(() => {
				this.window.tabs.select_key("registration");
			});
			page.append(registration);
			this.reconnect = new Gtk.Button.with_label("Reconnect") {
				halign = Gtk.Align.CENTER,
				margin_top = 24,
				margin_bottom = 48,
				visible = false,
				css_classes = { "suggested-action" }
			};
			page.append(this.reconnect);
			this.map.connect(() => {
				this.fill.begin();
			});
			this.window.app.rpc.notification.connect((notification) => {
				if (!this.get_mapped()) {
					return;
				}
				if (notification.method != "event.agent") {
					return;
				}
				if (notification.action != "accepted" &&
					notification.action != "removed") {
					return;
				}
				this.fill.begin();
			});
			this.window.app.db_changed.connect((table, agent_id) => {
				if (agent_id < 1 || !this.get_mapped()) {
					return;
				}
				switch (table) {
					case "SystemInfo":
					case "OsVersion":
					case "PackageUpdates":
						this.fill.begin();
						break;

					default:
						break;
				}
			});
		}

		/**
		 * Show the open company and load the four counts.
		 *
		 * The company comes from the window. A hint that was
		 * hidden opens. Collapsing it stays collapsed until
		 * the hint goes away and comes back. Each call follows
		 * {@link Store.Monitoring.Issues.load}. A transport
		 * error or a reply error toasts, leaves the numbers
		 * already shown, and stops. An empty system info
		 * list does the same and does not ask for issues.
		 */
		private async void fill()
		{
			var company = this.window.server;
			this.company_name.label = company.title;
			this.company_name.visible = company.title != "";
			var show = company.hint != "";
			if (show && !this.hint_row.visible) {
				this.hint_row.expanded = true;
			}
			this.hint.label = company.hint;
			this.hint_row.visible = show;
			OLLMrpc.Response response;
			try {
				var request = new OLLMrpc.Request() {
					method = "Agent.list"
				};
				request.args = OLLMrpc.args("i", 0);
				response = yield this.window.app.rpc.call(request);
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast("Could not load assets: " + e.message));
				return;
			}
			if (response.error != null) {
				this.toasts.add_toast(new Adw.Toast("Could not load assets: " + response.error.message));
				return;
			}
			if (response.retval.type().is_a(typeof(Gee.ArrayList))) {
				var rows = (Gee.ArrayList<Argus.Shared.Agent>) response.retval.get_object();
				var machines = 0;
				foreach (var row in rows) {
					if (row.status != 1) {
						continue;
					}
					machines++;
				}
				this.assets_count.label = machines.to_string();
			}
			try {
				var request = new OLLMrpc.Request() {
					method = "SystemInfo.list"
				};
				request.args = OLLMrpc.args("ib", 0, true);
				response = yield this.window.app.rpc.call(request);
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast("Could not list machines: " + e.message));
				return;
			}
			if (response.error != null) {
				this.toasts.add_toast(new Adw.Toast("Could not list machines: " + response.error.message));
				return;
			}
			if (!response.retval.type().is_a(typeof(Gee.ArrayList))) {
				this.toasts.add_toast(new Adw.Toast("Could not list machines"));
				return;
			}
			var rows = (Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>) response.retval.get_object();
			if (rows.size < 1) {
				this.toasts.add_toast(new Adw.Toast("Could not list machines"));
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
			foreach (var row in rows) {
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
				// avoid async vala ctor bug
				var line = new Gtk.Label(@"$(counts.get(shown)) $(shown)");
				line.halign = Gtk.Align.CENTER;
				this.systems.append(line);
			}
			this.updates_count.label = updates.to_string();
			this.updates_tile.css_classes = { "dashboard-tile", "tile-zero" };
			if (updates > 0) {
				this.updates_tile.css_classes = { "dashboard-tile", "tile-hot" };
			}
			try {
				var request = new OLLMrpc.Request() {
					method = "MonitorCheck.issues"
				};
				response = yield this.window.app.rpc.call(request);
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast("Could not load active issues: " + e.message));
				return;
			}
			if (response.error != null) {
				this.toasts.add_toast(new Adw.Toast("Could not load active issues: " + response.error.message));
				return;
			}
			var issue_rows = new Gee.ArrayList<Argus.Shared.SQT.MonitorState>();
			if (response.retval.type() != GLib.Type.INVALID) {
				issue_rows = (Gee.ArrayList<Argus.Shared.SQT.MonitorState>) response.retval.get_object();
			}
			var critical = 0;
			var warnings = 0;
			foreach (var row in issue_rows) {
				if (row.current_state == (int) Argus.Shared.Monitoring.CheckStatus.CRITICAL) {
					critical++;
					continue;
				}
				if (row.current_state != (int) Argus.Shared.Monitoring.CheckStatus.WARNING) {
					continue;
				}
				warnings++;
			}
			this.critical_count.label = critical.to_string();
			this.warnings_count.label = warnings.to_string();
			this.critical_tile.css_classes = { "dashboard-tile", "tile-zero" };
			if (critical > 0) {
				this.critical_tile.css_classes = { "dashboard-tile", "tile-hot" };
			}
			this.warnings_tile.css_classes = { "dashboard-tile", "tile-zero" };
			if (warnings > 0) {
				this.warnings_tile.css_classes = { "dashboard-tile", "tile-warm" };
			}
		}
```

### LLM

- ✅ User confirmed closed 2026-12-14.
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
- 💩 `MonitorCheck.report` does not broadcast. Critical issues and Warnings have no notice of their own. They reload when the dashboard is shown, and when an agent or snapshot notice already calls `fill`. A live issue count needs a new notice. This pass does not add one.
- ✔️ 2026-12-14 follow-up. The asset count skips `is_controller`. Place titles use `dashboard-place` (the Switch company blue). Those rows sit in a box with 18px between them. The four tiles and the place rows use a pointer. The count is bold. A tile hover draws an inset frame.
- ℹ️ The squares and the text rows are built in the Dashboard constructor. `fill` is the only dashboard method, and it is async. It reads the company from the window, then yields the three list calls the same way as `Store.Monitoring.Issues.load`. Each request sets `method` in the constructor. `args` is assigned on the next line, because that call cannot sit in an object initializer inside an async method. A transport error, a reply error, or an empty `SystemInfo.list` toasts and returns, and does not start the next call. The page has an `Adw.ToastOverlay`, the same place a grid page keeps `toasts`. There is no `tile`, `link`, `tone`, or `refresh` method.
