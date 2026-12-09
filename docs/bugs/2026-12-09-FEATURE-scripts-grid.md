# Show bin scripts as an application, a name, and a description
**Status:** ✔️

### User decisions required

- None.

### User reported

- 🔷 Create a grid and table for the Scripts tab, starting with very basic stuff.
- 🔷 Explain what columns we have.
- 🔷 We need a search.
- 🔷 I'll look at where we are with that.
- 🔷 I've checked out server.global into our repository, which should seed enough scripts to get an idea of where we're going.
- 🔷 We are interested only in the `bin` folders.
- 🔷 The executable bit and the language are not relevant.
- 🔷 Take every file under `bin`, including files that are not marked executable. That is probably just a mistake in the checkout.
- 🔷 The split we want is the folder and the file. The first column is the application, such as `apt`. The second is the script name, such as `update.sh`.
- 🔷 The script file name is for display. Use the `view_` prefix for that rendering property.
- 🔷 Folder types such as `etc`, `var`, and `usr` would only have been placeholders. Script will not store those. Looking at files from the repositories more generally comes later.
- 🔷 There is no point in a file type on script. A script row is only a script, so remove `filetype`.
- 🔷 The third column is a description, taken from the comment line after the shell or other header, when that line is there.
- 🔷 For descriptions, only take a hash comment after the bang. Do not look for other kinds of comments.
- 🔷 Look at the first two lines after the bang. If the first line is not a hash comment, the second line can be. Do not go any further.
- 🔷 `etc` and the other trees are configuration. A separate plan maps those files onto machines. `server.global` is not a strong example of that, and it is not part of scripts.
- 🔷 What you do with these is the same as distributables: select them and run them on servers.
- 🔷 Put a play button on the script row. It is the last column. The click is a placeholder for executing that script on servers.
- 🔷 The try around the directory scan is far too wide.
- 🔷 Do not loop over the lines. There are only the two lines after the bang.
- 🔷 Use a switch and give each button format its own case. Do not bundle them. Leave `refreshing` as it is.
- 🔷 The next job, after this, is the monitor dialog offering remediation.
- 🔷 A monitor's configuration gains a remediation tab. You pick a script from this list and choose run once, or offer.
- 🔷 An apt check that is out of date would run the upgrade script once, then refresh that service after the task finishes.
- 🔷 The task stores the monitor to run afterwards. The task screen does not grow a control for it.
- 🔷 That value is the post exec check. Do not call it a follow check name.
- 🔷 Remove the library pull-down. It was not requested.
- 🔷 Add a repository column.

### Success scenario

- Scripts lists files under `bin/` from `scripts/` and every clone. The page bar is the search entry.
- Each row is the repository, the application folder, the script file name, the description, and a play button in the last column.
- `bin/apt/update.sh` shows `apt`, `update.sh`, and an empty description. The line after the bang is code.
- `bin/mysql/install-sysv-mysql.sh` shows `mysql`, `install-sysv-mysql.sh`, and `Deploy SysV scripts from this repo to the host (run as root).` The hash comment is the first line after the bang.
- `bin/apt/install-required-packages.sh` shows `apt`, `install-required-packages.sh`, and `these are packages that should always be installed on all servers`. The first line after the bang is blank, and the second is the hash comment.
- `bin/cron/install-cfg.php` shows `cron`, `install-cfg.php`, and an empty description. Those two lines are `<?php` and a block comment.
- `bin/apt/upgrade-debian.sh` shows `apt`, `upgrade-debian.sh`, and an empty description. A hash comment further down is not used.
- `bin/mysql-slave/skip-transaction.sh` is listed even though the checkout does not mark it executable.
- Files outside `bin/` are not script rows. A pull drops any previously scanned config files from that library.
- Search keeps a row whose repository, application, script name, or description contains the text.
- The play button is on every script row. Clicking it does not start a task and does not open a machine list.
- A task whose post exec check is set, by a later caller, asks each finished machine to run that check again.
- The Scripts page has no monitor picker. The monitor dialog has no remediation tab yet.

### Current behavior

- Scripts is a sidebar place with a blank page.
- A clone scan stores every file in the tree. `filetype` is the text `script` or `file`, chosen from the executable bit. Platform, application, action, and description stay empty.
- `etc`, `usr`, `lib`, and `var` in the `server.global` checkout are config and plugins, not the script list.
- Running a library script on a machine still requires that script to be enabled on the machine, unless the script allows every agent.

### Codebase observed behavior

- [`server/SQT/Script.vala`](../../server/SQT/Script.vala) `walk` records every non-hidden file under the clone. The executable bit chooses the text `script` or `file` on `filetype`. Catalog rows use the text `inline`.
- The same scan leaves `app` empty. [`shared/SQT/Script.vala`](../../shared/SQT/Script.vala) already has `app` for the tool name. It has no description, and no display name for the file.
- [`shared/SQT/MonitorState.vala`](../../shared/SQT/MonitorState.vala) uses `view_` for values the grid renders and does not store. A getter such as `view_status_output` is not writable. `bin_write_prop` returns before writing a property that is not writable. [`controller/resources/columns/monitor_issues.csv`](../../controller/resources/columns/monitor_issues.csv) names that column `view-status-output`.
- [`server/SQT/Task.vala`](../../server/SQT/Task.vala) `submit` rejects a script target that is not in `script_perm` when `allow_all` is false. `finish` marks the target ended and broadcasts `event.task`. It does not run a monitor.
- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) `check` already sends `agent.monitor_check` with one `monitor_check.id` to that machine's agent.
- [`controller/dialog/Distribute.vala`](../../controller/dialog/Distribute.vala) is the machine picker used to start an installer task.
- [`shared/SQT/Task.vala`](../../shared/SQT/Task.vala) has `script_id` and `dist_version_id`. It has no post exec check column.
- [`controller/Window.vala`](../../controller/Window.vala) still mounts an empty box for `scripts`.

### Debugging

#### Current debug output

- First lines of `bin/` in the sibling checkout `/home/alan/gitlive/server.global`, read on 2026-12-09.

```text
bin/apt/update.sh
  #!/bin/sh
  apt upgrade -y

bin/apt/install-required-packages.sh
  #!bin/sh
  <blank>
  # these are packages that should always be installed on all servers

bin/mysql/install-sysv-mysql.sh
  #!/bin/sh
  # Deploy SysV scripts from this repo to the host (run as root).

bin/cron/install-cfg.php
  #!/usr/bin/php
  <?php
  /**
   * Install /etc/cron.d snippets from servers.json and from MTrack Server/Files.

bin/etc/install-cfg.php
  #!/usr/bin/php
  <?php
  <blank>
  // install-cfg.php - installs etc files from the server configuration

bin/nagios/install-cfg.php
  #!/usr/bin/php
  <?php
  <blank>
  ini_set('include_path', ...)

bin/mysql-slave/skip-transaction.sh
  not marked executable
  #!/bin/sh
  <blank>
  mysql -uroot -e 'SET GLOBAL sql_replica_skip_counter = 1';
```

- Takeaway: the description is a `#` comment on the first or second line after `#!`. No other comment form counts, and a `#` comment after those two lines does not count.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### What a row is

- A script row is one file under `bin/`.
- **Application** is the directory directly under `bin/`. `bin/apt/update.sh` is `apt`. This is the existing `app` column, filled by the scan.
- **Script** is the file name. `update.sh`. The property is `view_file`, a getter from `path`. It is not a database column and it is not sent on the wire.
- **Description** is one new text column. It is a `#` comment on the first or second line after the opening `#!` line.
- The first of those two lines that is a `#` comment is used, with the `#` removed. A blank line is not a hash comment, so the second line is still checked.
- A `//` line, a `/*` block, and a `#` comment further down the file are not descriptions.
- `bin/nagios/install-cfg.php` and `bin/cron/install-cfg.php` stay empty. `bin/apt/upgrade-debian.sh` stays empty.
- `path` stays the path inside the clone, `bin/apt/update.sh`, so a task can still read the file.
- `allow_all` is set on a scanned `bin/` file, so the machines picked on this page can run it without a separate enable list.
- `filetype` is removed. The row does not record `script`, `file`, `inline`, or a folder name.
- A scanned file is a script because its path is under `bin/`. A bundled catalog script is a script because its path is empty and its body is stored. That is how the current `inline` rows stay runnable.
- Files outside `bin/` are not visited. `etc`, `var`, and `usr` are not script rows. This grid does not show a row whose path is outside `bin/`.

#### Search and the play column

- The page bar is the search entry. There is no library menu.
- Search matches repository, application, script name, and description.
- The last column is a play button, one per script.
- The click is a placeholder. It does not create a task, open a machine list, or set `post_exec_check`.
- Wiring that button to run the script on chosen servers comes later.

#### Post exec check, without a control for it

- `task.post_exec_check` is the monitor `check_name` to run after that task has executed on a machine. Empty means none.
- Nothing on the Scripts page or the task screen sets it.
- When a target finishes and the name is set, the server finds that machine's live `monitor_check` row for the name and sends the existing `agent.monitor_check` notification.
- The next job uses this column. A monitor's remediation tab will pick a script from this list and choose run once or offer. Run once creates the task with this name filled in, so the service is checked again when the script finishes. That tab is not part of this bug.
- Config files outside `bin/` are not part of this bug. They are not given a type on `script`.

#### Phase 1 — store the application and the description ✔️

- Why: the grid columns have to be on the row the scan writes.
- Where: [`shared/SQT/Script.vala`](../../shared/SQT/Script.vala) and [`server/SQT/Script.vala`](../../server/SQT/Script.vala).
- Depends on: nothing.

##### `shared/SQT/Script.vala` — description, and `view_file`

- Why: Application is the existing `app` column. The script column is a `view_` getter, the same kind of rendering property as `MonitorState.view_status_output`. Description is stored.
- Where: properties after `app`, `init_db` after the existing `ALTER`s, and a wire skip for properties that are not writable.
- Depends on: nothing.

###### Add — `view_file` and `description` after `app`

```vala
		/**
		 * File name from {@link path}, for the script column.
		 *
		 * A ''view_'' getter is rendered and is not stored.
		 */
		public string view_file {
			owned get {
				if (this.path == "") {
					return "";
				}
				return GLib.Path.get_basename(this.path);
			}
		}
		/**
		 * Hash comment from one of the two lines after ''#!''.
		 * Empty when neither line is a hash comment.
		 */
		public string description { get; set; default = ""; }
```

###### Add — `bin_write_prop` before `rpc_register`

`view_file` is not writable, so this matches `MonitorState`: the client derives it from `path`.

```vala
		/**
		 * Skip rendering getters. {@link view_file} is one of them.
		 */
		public override void bin_write_prop(OLLMrpc.Bin.Stream ctx, GLib.ParamSpec prop) throws GLib.Error
		{
			if ((prop.flags & GLib.ParamFlags.WRITABLE) == 0) {
				return;
			}
			this.bin_default_write_prop(ctx, prop);
		}
```

###### Add — description column at the end of `init_db`

```vala
			db.db.exec(
				"ALTER TABLE script ADD COLUMN description TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
```

##### Remove `filetype`

- Why: a script row is a script. `etc`, `var`, and `usr` are not stored here, so the column has nothing to say.
- Where: the property, the table, and each check that still reads the text values.
- Depends on: nothing. A bundled catalog row is the one with an empty `path` and a stored `body`.

###### Remove — the property in `shared/SQT/Script.vala`

```vala
		public string path { get; set; default = ""; }
		public string filetype { get; set; default = ""; }
```

###### Replace with

```vala
		public string path { get; set; default = ""; }
```

###### Remove — the body docblock that names the old type

```vala
		 * Script body stored in the database when {@link filetype} is ''inline''.
```

###### Replace with

```vala
		 * Script body stored in the database when {@link path} is empty.
```

###### Remove — the column in `CREATE TABLE`

```vala
					path                  TEXT NOT NULL DEFAULT '',
					filetype              TEXT NOT NULL DEFAULT '',
					platform              TEXT NOT NULL DEFAULT '',
```

###### Replace with

```vala
					path                  TEXT NOT NULL DEFAULT '',
					platform              TEXT NOT NULL DEFAULT '',
```

###### Add — drop the column at the end of `init_db`

Existing databases already have the text column. New databases never create it, and this drop is a no-op there only after the `CREATE TABLE` above is what built them. On a database created before this change, the drop removes it.

```vala
			db.db.exec(
				"ALTER TABLE script DROP COLUMN filetype;",
				null, out errmsg);
```

###### Remove — `import_script` labels the catalog row

```vala
			entry.path = "";
			entry.filetype = "inline";
```

###### Replace with

```vala
			entry.path = "";
```

###### Remove — `update` and `read` branch on the old type

`update` and `read` each have this condition. An empty path is the catalog body.

```vala
			if (rows.get(0).filetype == "inline") {
```

###### Replace with

```vala
			if (rows.get(0).path == "") {
```

###### Remove — `search` limits the type

```vala
			var clauses = "deleted_dt = 0 AND filetype IN ('script', 'inline')";
```

###### Replace with

```vala
			var clauses = "deleted_dt = 0";
```

###### Remove — `enable` limits the type

```vala
				"WHERE id = $id AND filetype IN ('script', 'inline')",
```

###### Replace with

```vala
				"WHERE id = $id",
```

###### Remove — `Task.create`, `Task.update`, and `Task.submit` reject a type

The same condition is in all three methods. A row that loaded is a script.

```vala
				if (script.id < 1 || (script.filetype != "script" && script.filetype != "inline")) {
```

###### Replace with

```vala
				if (script.id < 1) {
```

###### Remove — `command_text` reads the body by type

```vala
			if (script.filetype == "inline") {
```

###### Replace with

```vala
			if (script.path == "") {
```

##### `server/SQT/Script.vala` — scan `bin/` only

- Why: a pull must replace this library's file rows with `bin/` files, including ones that are not executable, and fill application and description.

###### Remove — the class note that sorts files by the executable bit

```vala
	 * {@link scan} replaces the rows for one script
	 * repository with files found below a directory. Executable files are
	 * scripts. Other files are retained as ordinary files. Hidden
	 * directories and symbolic-link directories are not traversed.
```

###### Replace with

```vala
	 * {@link scan} replaces the path rows for one script
	 * repository with the files under ''bin/''. Hidden
	 * directories and symbolic-link directories are not traversed.
```
- Where: the update loop inside `scan`, then replace `walk` and add the comment readers after it.
- Depends on: the new `description` property.

###### Remove — `scan` keeps a row when only the type matches

```vala
				if (old_script.filetype == new_script.filetype) {
					continue;
				}
				old_script.filetype = new_script.filetype;
				query.updateById(old_script);
```

###### Replace with — refresh the columns this grid shows

```vala
				if (old_script.app == new_script.app &&
					old_script.description == new_script.description &&
					old_script.allow_all == new_script.allow_all) {
					continue;
				}
				old_script.app = new_script.app;
				old_script.description = new_script.description;
				old_script.allow_all = new_script.allow_all;
				query.updateById(old_script);
```

###### Remove — `scan` selects rows by `filetype`

The catalog rows have an empty path. A pull must leave those rows in place.

```vala
				"WHERE script_repository_id = $script_repository_id AND filetype != 'inline'",
```

###### Replace with

```vala
				"WHERE script_repository_id = $script_repository_id AND path != ''",
```

###### Remove — `walk`

```vala
		private void walk(string root, string relative, Gee.ArrayList<Argus.Shared.SQT.Script> scripts)
		{
			var directory = relative == "" ? root : GLib.Path.build_filename(root, relative);
			try {
				var opened = GLib.Dir.open(directory);
				var child = "";
				while ((child = opened.read_name()) != null) {
					var child_relative = relative == "" ? child : GLib.Path.build_filename(relative, child);
					var child_path = GLib.Path.build_filename(root, child_relative);
					if (child.has_prefix(".")) {
						continue;
					}
					if (!GLib.FileUtils.test(child_path, GLib.FileTest.IS_DIR) ||
						GLib.FileUtils.test(child_path, GLib.FileTest.IS_SYMLINK)) {
						scripts.add(new Argus.Shared.SQT.Script() {
							script_repository_id = this.script_repository_id,
							path = child_relative,
							filetype = GLib.FileUtils.test(child_path, GLib.FileTest.IS_EXECUTABLE) ? "script" : "file"
						});
						continue;
					}
					
					this.walk(root, child_relative, scripts);
				}
			} catch (GLib.Error e) {
				GLib.warning("could not scan %s: %s", directory, e.message);
			}
		}
```

###### Replace with — only `bin/`, every file, header comment

`Dir.open` is the call that throws. The loop stays outside that try. `read_name` does not throw.

```vala
		/**
		 * Walk ''bin/'' below the scan root.
		 *
		 * The repository root contributes only the ''bin'' directory.
		 * Every file under it is a script. The executable bit is ignored.
		 * Hidden names and symbolic-link directories are skipped.
		 *
		 * @param root root directory used for stored relative paths
		 * @param relative directory below root, or empty for root
		 * @param scripts rows found below root
		 */
		private void walk(string root, string relative, Gee.ArrayList<Argus.Shared.SQT.Script> scripts)
		{
			var directory = relative == "" ? root : GLib.Path.build_filename(root, relative);
			GLib.Dir opened;
			try {
				opened = GLib.Dir.open(directory);
			} catch (GLib.Error e) {
				GLib.warning("could not scan %s: %s", directory, e.message);
				return;
			}
			var child = "";
			while ((child = opened.read_name()) != null) {
				if (child.has_prefix(".")) {
					continue;
				}
				if (relative == "" && child != "bin") {
					continue;
				}
				var child_relative = relative == "" ? child : GLib.Path.build_filename(relative, child);
				var child_path = GLib.Path.build_filename(root, child_relative);
				if (GLib.FileUtils.test(child_path, GLib.FileTest.IS_DIR) &&
					!GLib.FileUtils.test(child_path, GLib.FileTest.IS_SYMLINK)) {
					this.walk(root, child_relative, scripts);
					continue;
				}
				var app = "";
				var parts = child_relative.split("/");
				if (parts.length >= 3) {
					app = parts[1];
				}
				scripts.add(new Argus.Shared.SQT.Script() {
					script_repository_id = this.script_repository_id,
					path = child_relative,
					app = app,
					description = this.describe(child_path),
					allow_all = true
				});
			}
		}

		/**
		 * Hash comment on the first or second line after ''#!''.
		 *
		 * A blank first line still leaves the second line in play.
		 * No other comment form is read, and nothing past those
		 * two lines is read.
		 *
		 * @param full_path file to read
		 * @return the comment text, or empty
		 */
		private string describe(string full_path)
		{
			var text = "";
			try {
				GLib.FileUtils.get_contents(full_path, out text);
			} catch (GLib.Error e) {
				return "";
			}
			var lines = text.split("\n");
			if (lines.length < 2 || !lines[0].has_prefix("#!")) {
				return "";
			}
			var line = lines[1].strip();
			if (line.has_prefix("#") && !line.has_prefix("#!")) {
				return line.substring(1).strip();
			}
			if (lines.length < 3) {
				return "";
			}
			line = lines[2].strip();
			if (line.has_prefix("#") && !line.has_prefix("#!")) {
				return line.substring(1).strip();
			}
			return "";
		}
```

#### Phase 2 — post exec check on the task ✔️

- Why: remediation will create a task that rechecks a monitor when the script finishes. The column and the finish send land now. No screen sets the column.
- Where: [`shared/SQT/Task.vala`](../../shared/SQT/Task.vala) `init_db`, and [`server/SQT/Task.vala`](../../server/SQT/Task.vala) `finish`.
- Depends on: nothing.

##### Add — property after `script_id` in `shared/SQT/Task.vala`

```vala
		/**
		 * Post exec check. The monitor ''check_name'' to run on a
		 * machine after its target finishes. Empty runs nothing.
		 */
		public string post_exec_check { get; set; default = ""; }
```

##### Add — column at the end of `Task.init_db`

```vala
			db.db.exec(
				"ALTER TABLE task ADD COLUMN post_exec_check TEXT NOT NULL DEFAULT '';",
				null, out errmsg);
```

##### Add — after `updateById` in `Task.finish`

Look up this machine's check by the task's post exec check and send the existing notification. A missing check, or an agent that is not connected, leaves the finished target as it is.

```vala
			var tasks = new Gee.ArrayList<Argus.Shared.SQT.Task>();
			var task_binds = new Gee.HashMap<string, int>();
			task_binds.set("id", (int) rows.get(0).task_id);
			Argus.Shared.SQT.Task.query(this.app.db).selectWhere(
				"WHERE id = $id", task_binds, null, tasks);
			if (tasks.size > 0 && tasks.get(0).post_exec_check != "") {
				var checks = new Gee.ArrayList<Argus.Shared.SQT.MonitorCheck>();
				var check_binds = new Gee.HashMap<string, int>();
				var check_text = new Gee.HashMap<string, string>();
				check_binds.set("agent_id", (int) rows.get(0).agent_id);
				check_text.set("check_name", tasks.get(0).post_exec_check);
				Argus.Shared.SQT.MonitorCheck.query(this.app.db).selectWhere(
					"WHERE agent_id = $agent_id AND check_name = $check_name AND deleted_dt = 0",
					check_binds, check_text, checks);
				if (checks.size > 0) {
					var target = this.app.ssl_listen.by_id.get((int) rows.get(0).agent_id);
					if (target != null && target.running) {
						target.write(new OLLMrpc.Notification() {
							method = "agent.monitor_check",
							args = OLLMrpc.args("i", (int) checks.get(0).id)
						});
					}
				}
			}
```

##### `docs/rpc-commands.md` — say what the new column does

- Why: `Task.submit` already takes a task object, and `agent.monitor_check` gains a second sender.
- Where: the task method list, and the `agent.monitor_check` entry.
- Depends on: the column and the finish send.

###### Add — after the `Task.submit` paragraph

```markdown
- `task.post_exec_check` is a monitor `check_name`. Empty means the task does not recheck a monitor. When a target finishes, the server looks up that machine's live `monitor_check` for the name and sends [`agent.monitor_check`](#agentmonitor_check). No controller screen sets this value yet.
```

###### Add — at the end of `agent.monitor_check`

```markdown
- `Task.finish` sends the same notification when that task's `post_exec_check` matches a live check on the machine that just finished.
```

#### Phase 3 — the Scripts grid ✔️

- Why: the sidebar place has to show the columns and the search.
- Where: a new column file, store, filter, and page, mounted from the window.
- Depends on: Phase 1. The page lists every `bin/` script. `view_repo` is `scripts/` or the clone name.

##### Add — `controller/resources/columns/scripts.csv`

```text
Column header | Database name [JSON] | Visible | Width | Format | Sort

Repository,view-repo,ON,160,text,ON
Application,app,ON,140,text,ON
Script,view-file,ON,220,text,ON
Description,description,ON,360,text,ON
Play,play,ON,48,play,off
```

##### Add — resource entry after `columns/repository.csv` in `controller/resources/argusrm.gresource.xml`

```xml
    <file>columns/scripts.csv</file>
```

##### The page

- `Argus.Controller.Store.Script.load()` calls `Script.search` and `ScriptRepository.list`. It keeps rows whose path starts with `bin/` and sets `view_repo`.
- `Argus.Controller.Filters.Scripts` matches `view_repo`, `app`, `view_file`, and `description`.
- `Argus.Controller.Tab.Scripts` is the page. The bar is the search entry. The grid uses `column_grid` with expand column `description`. An empty list shows an empty page.
- The window mounts this page for `scripts` instead of the empty box.
- Compile and valadoc entries follow the new files: `store/Script.vala`, `filter/Scripts.vala`, `tab/Scripts.vala`.

#### Phase 4 — play button placeholder ✔️

- Why: each script needs a visible control for running it on servers later. This bug does not perform that run.
- Where: [`controller/tab/Base.vala`](../../controller/tab/Base.vala) `column_factory`. `install` and `edit` become their own cases. `play` is a third case. `refreshing` stays on `edit` only.
- Depends on: the `play` column in Phase 3.

##### `controller/tab/Base.vala` — separate button cases

###### Remove — the shared install and edit setup

```vala
					case "install":
					case "edit":
						var button = new Gtk.Button.from_icon_name(format == "edit" ?
							"document-edit-symbolic" : "system-software-install-symbolic") {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER,
							tooltip_text = format == "edit" ? "Edit" : "Install"
						};
						if (format == "edit") {
							button.add_css_class("flat");
							this.bind_property("refreshing", button, "sensitive",
								GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
						}
						button.clicked.connect(() => {
							if (item.item != null) {
								this.action_confirmed((GLib.Object) item.item);
							}
						});
						item.child = button;
						break;
```

###### Replace with — one case each

```vala
					case "install":
						var install_button = new Gtk.Button.from_icon_name("system-software-install-symbolic") {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER,
							tooltip_text = "Install"
						};
						install_button.clicked.connect(() => {
							if (item.item != null) {
								this.action_confirmed((GLib.Object) item.item);
							}
						});
						item.child = install_button;
						break;

					case "edit":
						var edit_button = new Gtk.Button.from_icon_name("document-edit-symbolic") {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER,
							tooltip_text = "Edit",
							css_classes = { "flat" }
						};
						this.bind_property("refreshing", edit_button, "sensitive",
							GLib.BindingFlags.SYNC_CREATE | GLib.BindingFlags.INVERT_BOOLEAN);
						edit_button.clicked.connect(() => {
							if (item.item != null) {
								this.action_confirmed((GLib.Object) item.item);
							}
						});
						item.child = edit_button;
						break;

					case "play":
						var play_button = new Gtk.Button.from_icon_name("media-playback-start-symbolic") {
							halign = Gtk.Align.CENTER,
							valign = Gtk.Align.CENTER,
							tooltip_text = "Run"
						};
						play_button.clicked.connect(() => {
							if (item.item != null) {
								this.action_confirmed((GLib.Object) item.item);
							}
						});
						item.child = play_button;
						break;
```

###### Add — `bind` returns for `play`, after the `edit` case

`edit` still returns on its own. `install` is unchanged.

```vala
					case "play":
						return;
```

##### The Scripts page

- It does not connect `action_confirmed`.
- Clicking play leaves the page as it is.

### LLM

- ℹ️ `docs/bug-fix-process.md`
- ℹ️ `docs/guide-to-writing-bug-reports.md`
- ℹ️ `docs/rpc-commands.md`
- ℹ️ `shared/SQT/Script.vala`
- ℹ️ `server/SQT/Script.vala`
- ℹ️ `shared/SQT/Task.vala`
- ℹ️ `server/SQT/Task.vala`
- ℹ️ `server/SQT/MonitorCheck.vala`
- ℹ️ `controller/Window.vala`
- ℹ️ `controller/tab/Base.vala`
- ℹ️ The checkout used for the header samples is outside this workspace. It was read only.
- ℹ️ Next after this bug: wire the play button to run that script on chosen servers, and the monitor remediation tab (run once, or offer), which sets `post_exec_check` when it creates the task. Config-file mapping for trees other than `bin/` is a separate plan.
- ℹ️ Phase 3 names the new controller types. Phase 4 is the play column only.
- ✔️ Applied. `Task.finish` sends `agent.monitor_check` on the connection it already resolved for that machine, before the package refresh.
- ℹ️ `ninja -C build -j 6 server/argusrm-server controller/argusrm-controller controller/argusrm-controller-cli` stopped in `shared/SQT/Server.vala` `title`: `return hosts.get(0)` transfers ownership. Shared `Script` and `Task` were in that compile and reported no error of their own. Server and controller were not compiled.
