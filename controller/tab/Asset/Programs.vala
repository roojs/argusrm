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

namespace Argus.Controller.Tab.Asset
{
	/**
	 * Windows program grid on the Software page.
	 *
	 * {@link Argus.Controller.Tab.Base.column_menu} reads
	 * ''programs.csv''. {@link Argus.Controller.Store.Programs}
	 * loads ''Programs.list'' with zero, every agent.
	 * {@link Argus.Controller.Filters.Programs} is the bar above
	 * the grid: search, Filters, and versions differ.
	 * Desktop adds a save icon on the right. It writes a
	 * spreadsheet of this list: one row per package, one
	 * column per Windows machine, and the version in each
	 * cell. The rows above the versions are the computer
	 * name, the logged-in user, and the operating system.
	 * Android leaves that icon out.
	 * A double-click, or a long press, opens
	 * {@link Argus.Controller.Dialog.PackageMachines} for that name.
	 * Several rows can be selected. A right-click on a row opens
	 * Categorize. The menu closes, a Saving toast shows, and
	 * ''ProgramClass.classify'' stores the choice. The flag updates
	 * when that call returns. The list stays. A system mark
	 * drops that row when Hide system is selected. The grid
	 * loads when
	 * this page is shown.
	 * An empty grid
	 * shows a spinner over it while that call is in flight.
	 * {@link refreshing} is true when rows are already shown
	 * and a later call is in flight.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Asset.Programs(window);
	 * }}}
	 */
	public class Programs : Argus.Controller.Tab.Base
	{
		public Argus.Controller.Window window;
		private Argus.Controller.Store.Programs store;
		private Argus.Controller.Filters.Programs filter;
		private Argus.Controller.Dialog.PackageMachines machines;
#if !ANDROID
		/**
		 * True while the save dialog or the spreadsheet write
		 * is in progress.
		 */
		private bool exporting = false;
#endif

		/**
		 * Build the grid.
		 *
		 * @param window the window this page belongs to
		 */
		public Programs(Argus.Controller.Window window)
		{
			base("programs", "name");
			this.window = window;
			this.store = new Argus.Controller.Store.Programs(window.app);
			this.filter = new Argus.Controller.Filters.Programs();
			this.machines = new Argus.Controller.Dialog.PackageMachines(window.app, "programs");
			var rows = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.column_grid(rows, true);
			Gtk.PopoverMenu rate_menu = null;
			var rate_group = new GLib.SimpleActionGroup();
			var rate = new GLib.SimpleAction("classify", GLib.VariantType.INT32);
			rate.activate.connect((parameter) => {
				if (parameter == null) {
					return;
				}
				var rating = parameter.get_int32();
				var selection = (Gtk.MultiSelection) this.grid.model;
				var chosen = selection.get_selection();
				string[] refs = {};
				var picked = new Gee.ArrayList<Argus.Shared.OSQuery.Programs>();
				uint index = 0;
				while (index < chosen.get_size()) {
					var at = chosen.get_nth(index);
					var row = (Argus.Shared.OSQuery.Programs) selection.get_item(at);
					refs += row.source + "\n" + row.name;
					picked.add(row);
					index++;
				}
				if (refs.length == 0) {
					return;
				}
				rate_menu.popdown();
				this.toasts.add_toast(new Adw.Toast("Saving"));
				this.window.app.rpc.call.begin(new OLLMrpc.Request() {
					method = "ProgramClass.classify",
					args = OLLMrpc.args("iS", rating, refs, refs.length)
				}, (obj, res) => {
					OLLMrpc.Response response;
					try {
						response = this.window.app.rpc.call.end(res);
					} catch (GLib.Error e) {
						this.toasts.add_toast(new Adw.Toast(e.message));
						return;
					}
					if (response.error != null) {
						this.toasts.add_toast(new Adw.Toast(response.error.message));
						return;
					}
					var hide = !this.filter.show_system &&
						rating == Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM;
					foreach (var row in picked) {
						row.rating = rating;
						if (!hide) {
							continue;
						}
						var at = this.store.items.index_of(row);
						if (at < 0) {
							continue;
						}
						this.store.items_changed((uint) at, 1, 1);
					}
				});
			});
			rate_group.add_action(rate);
			this.insert_action_group("software", rate_group);
			var choices = new GLib.Menu();
			var later = new GLib.Menu();
			var categorize = new GLib.Menu();
			categorize.append_section(null, choices);
			categorize.append_section(null, later);
			var system = new GLib.MenuItem(
				"System - included with Windows",
				"software.classify(%d)".printf(
					Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM));
			system.set_icon(new ThemedIcon("applications-system-symbolic"));
			choices.append_item(system);
			var keep = new GLib.MenuItem(
				"Keep - regular application",
				"software.classify(%d)".printf(
					Argus.Shared.OSQuery.ProgramClass.Rating.INSTALLED));
			keep.set_icon(new ThemedIcon("object-select-symbolic"));
			choices.append_item(keep);
			var bad = new GLib.MenuItem(
				"Bad - this should probably be removed",
				"software.classify(%d)".printf(
					Argus.Shared.OSQuery.ProgramClass.Rating.BAD));
			bad.set_icon(new ThemedIcon("face-devilish-symbolic"));
			choices.append_item(bad);
			var unknown = new GLib.MenuItem(
				"Unknown - need to check",
				"software.classify(%d)".printf(
					Argus.Shared.OSQuery.ProgramClass.Rating.UNKNOWN));
			unknown.set_icon(new ThemedIcon("weather-clear-symbolic"));
			later.append_item(unknown);
			var rate_model = new GLib.Menu();
			rate_model.append_submenu("Categorize", categorize);
			rate_menu = new Gtk.PopoverMenu.from_model_full(
				rate_model, Gtk.PopoverMenuFlags.NESTED) {
				has_arrow = false,
				position = Gtk.PositionType.BOTTOM
			};
			rate_menu.insert_action_group("software", rate_group);
			rate_menu.set_parent(this.grid);
			var menu_click = new Gtk.GestureClick() {
				button = Gdk.BUTTON_SECONDARY,
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			var menu_press = false;
			menu_click.pressed.connect((n_press, x, y) => {
				menu_press = false;
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					menu_click.set_state(Gtk.EventSequenceState.DENIED);
					return;
				}
				menu_click.set_state(Gtk.EventSequenceState.CLAIMED);
				menu_press = true;
				var selection = (Gtk.MultiSelection) this.grid.model;
				if (!selection.is_selected(row_item.position)) {
					selection.select_item(row_item.position, true);
				}
			});
			menu_click.released.connect((n_press, x, y) => {
				if (!menu_press) {
					return;
				}
				menu_press = false;
				rate_menu.set_pointing_to(Gdk.Rectangle() {
					x = (int) x,
					y = (int) y,
					width = 1,
					height = 1
				});
				rate_menu.popup();
			});
			this.grid.add_controller(menu_click);
			this.store.failed.connect((heading, message) => {
				var notice = new Argus.Shared.Notice(heading, message);
				notice.add_response("ok", "OK");
				notice.present(this);
			});
			this.map.connect(() => {
				this.store.load(0);
			});
			var task_store = new Argus.Controller.Store.TaskTarget(window.app);
			task_store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			task_store.submitted.connect((count) => {
				var label = count == 1 ?
					"Task created and running — view it in the Tasks tab" :
					count.to_string() + " tasks created and running — view them in the Tasks tab";
				this.toasts.add_toast(new Adw.Toast(label));
			});
			this.remove_confirmed.connect((obj) => {
				var row = obj as Argus.Shared.OSQuery.Programs;
				if (row == null) {
					return;
				}
				this.store.load_machines(row.name, row.source);
			});
			this.store.machines_loaded.connect((name, rows) => {
				var grouped = new Gee.HashMap<string, Gee.ArrayList<int32>>();
				var total = 0;
				foreach (var row in rows) {
					if (row.agent_id < 1) {
						continue;
					}
					var cmd = row.silent_command();
					if (cmd == "") {
						continue;
					}
					if (!grouped.has_key(cmd)) {
						grouped.set(cmd, new Gee.ArrayList<int32>());
					}
					var ids = grouped.get(cmd);
					if (!ids.contains((int32) row.agent_id)) {
						ids.add((int32) row.agent_id);
						total++;
					}
				}
				if (total < 1) {
					this.toasts.add_toast(new Adw.Toast(
						"No uninstall command found for " + name));
					return;
				}
				var count_label = total == 1 ? "1 machine" : total.to_string() + " machines";
				this.on_delete_all("Uninstall " + name,
						"This removes " + name + " from " + count_label + ".\nType \"delete all\" to confirm.",
						grouped, name);
			});
			this.delete_all.connect((commands, software) => {
				foreach (var entry_cmd in commands.entries) {
					task_store.run_command(
						"Uninstall " + software, entry_cmd.key, entry_cmd.value);
				}
			});
			var filters = this.filter.menu();
			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			var spread = new Gtk.CheckButton.with_label("Versions differ");
			spread.toggled.connect(() => {
				this.filter.spread = spread.active;
			});
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
#if ANDROID
			bar.spacing = 6;
			var search_toggle = new Gtk.ToggleButton() {
				icon_name = "system-search-symbolic",
				tooltip_text = "Search"
			};
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				css_classes = { "machines-filter" },
				hexpand = true,
				visible = false
			};
			search_bar.append(search);
			search_toggle.toggled.connect(() => {
				search_bar.visible = search_toggle.active;
				if (search_toggle.active) {
					search.grab_focus();
				}
			});
			bar.append(search_toggle);
			bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			bar.append(filters);
			bar.append(spread);
			this.content.append(bar);
			this.content.append(search_bar);
#else
			var save = new Gtk.Button() {
				icon_name = "document-save-symbolic",
				tooltip_text = "Save version spreadsheet",
				halign = Gtk.Align.END
			};
			save.clicked.connect(() => {
				this.export(save);
			});
			bar.append(search);
			bar.append(filters);
			bar.append(spread);
			bar.append(save);
			this.content.append(bar);
#endif
			var click = new Gtk.GestureClick() {
				button = Gdk.BUTTON_PRIMARY
			};
			click.pressed.connect((n_press, x, y) => {
				if (n_press < 2) {
					return;
				}
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					return;
				}
				this.machines.open(this.window,
					((Argus.Shared.OSQuery.Programs) row_item.item).name);
			});
			var hold = new Gtk.GestureLongPress() {
				touch_only = true
			};
			hold.pressed.connect((x, y) => {
				var row_item = this.pick(x, y);
				if (row_item == null || row_item.item == null) {
					return;
				}
				this.machines.open(this.window,
					((Argus.Shared.OSQuery.Programs) row_item.item).name);
			});
			this.grid.add_controller(click);
			this.grid.add_controller(hold);
			this.content.append(this.overlay);
		}

#if !ANDROID
		/**
		 * Ask where to save the version spreadsheet, write it,
		 * and open it in the registered spreadsheet application.
		 *
		 * Rows are the packages on this page, including the
		 * current search, version spread, and system setting.
		 * Columns are the Windows machines. The first three
		 * rows are the computer name, the logged-in user, and
		 * the operating system. Each later cell is the version
		 * on that machine, or blank. A click while a save is
		 * already open is ignored. A list that is still loading
		 * shows a toast.
		 *
		 * @param save the save button, disabled until the write ends
		 */
		private void export(Gtk.Button save)
		{
			if (this.exporting) {
				return;
			}
			if (this.store.busy) {
				this.toasts.add_toast(new Adw.Toast("The program list is still loading"));
				return;
			}
			this.exporting = true;
			save.sensitive = false;
			var chooser = new Gtk.FileDialog() {
				title = "Save version spreadsheet",
				modal = true,
				initial_name = "Argus-Windows-Software-" +
					new GLib.DateTime.now_local().format("%Y-%m-%d") + ".xlsx"
			};
			var xlsx = new Gtk.FileFilter();
			xlsx.set_filter_name("Excel workbook");
			xlsx.add_mime_type("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
			xlsx.add_suffix("xlsx");
			var filters = new GLib.ListStore(typeof(Gtk.FileFilter));
			filters.append(xlsx);
			chooser.filters = filters;
			chooser.default_filter = xlsx;
			chooser.save.begin(this.window, null, (obj, res) => {
				var path = "";
				try {
					var chosen = chooser.save.end(res);
					if (chosen == null || chosen.get_path() == null || chosen.get_path() == "") {
						this.exporting = false;
						save.sensitive = true;
						return;
					}
					path = chosen.get_path();
				} catch (GLib.Error e) {
					this.exporting = false;
					save.sensitive = true;
					return;
				}
				this.window.app.rpc.call.begin(new OLLMrpc.Request() {
					method = "ProgramMatrix.matrix"
				}, (matrix_obj, matrix_res) => {
					OLLMrpc.Response matrix_reply;
					try {
						matrix_reply = this.window.app.rpc.call.end(matrix_res);
					} catch (GLib.Error e) {
						this.exporting = false;
						save.sensitive = true;
						var notice = new Argus.Shared.Notice(
							"Could not list Windows programs", e.message);
						notice.add_response("ok", "OK");
						notice.present(this);
						return;
					}
					if (matrix_reply.error != null) {
						this.exporting = false;
						save.sensitive = true;
						var notice = new Argus.Shared.Notice(
							"Could not list Windows programs", matrix_reply.error.message);
						notice.add_response("ok", "OK");
						notice.present(this);
						return;
					}
					var rows = new Gee.ArrayList<Argus.Shared.SQV.ProgramMatrix>();
					if (matrix_reply.retval.type().is_a(typeof(Gee.ArrayList))) {
						rows = (Gee.ArrayList<Argus.Shared.SQV.ProgramMatrix>) matrix_reply.retval.get_object();
					}
					var count = 0;
					var closed = this.sheet(path, rows, out count);
					this.exporting = false;
					save.sensitive = true;
					if (closed != Lxw.Error.NO_ERROR) {
						var notice = new Argus.Shared.Notice(
							"Could not save the spreadsheet", Lxw.strerror(closed));
						notice.add_response("ok", "OK");
						notice.present(this);
						return;
					}
					var count_label = "1 package";
					if (count != 1) {
						count_label = count.to_string() + " packages";
					}
					this.toasts.add_toast(new Adw.Toast("Saved " + count_label));
					var launcher = new Gtk.FileLauncher(GLib.File.new_for_path(path));
					launcher.launch.begin(this.window, null, (launch_obj, launch_res) => {
						try {
							launcher.launch.end(launch_res);
						} catch (GLib.Error e) {
							var open_notice = new Argus.Shared.Notice(
								"Could not open the spreadsheet", e.message);
							open_notice.add_response("ok", "OK");
							open_notice.present(this);
						}
					});
				});
			});
		}

		/**
		 * Write the version spreadsheet.
		 *
		 * Packages run down the sheet. Each Windows machine is a
		 * column. The top rows are the computer name, the logged-in
		 * user, and the operating system. A cell is the version on
		 * that machine. The current search, version spread, and
		 * system setting choose which packages are written.
		 *
		 * @param path file to create
		 * @param rows installs and Windows machines from ''ProgramMatrix.matrix''
		 * @param count packages written
		 * @return the workbook close result
		 */
		private Lxw.Error sheet(
			string path,
			Gee.ArrayList<Argus.Shared.SQV.ProgramMatrix> rows,
			out int count
		) {
			count = 0;
			var by_id = new Gee.HashMap<string, Argus.Shared.SQV.ProgramMatrix>();
			var query = this.filter.search.strip().down();
			var versions = new Gee.HashMap<string, string>();
			var min_ver = new Gee.HashMap<string, string>();
			var max_ver = new Gee.HashMap<string, string>();
			var matched = new Gee.HashSet<string>();
			var seen = new Gee.HashSet<string>();
			var packages = new Gee.ArrayList<string>();
			foreach (var cell in rows) {
				var id = cell.agent_id.to_string();
				if (!by_id.has_key(id)) {
					by_id.set(id, cell);
				}
				if (cell.source == "" && cell.name == "") {
					continue;
				}
				if (!this.filter.show_system &&
					cell.rating == Argus.Shared.OSQuery.ProgramClass.Rating.SYSTEM) {
					continue;
				}
				var key = cell.source + "\x01" + cell.name;
				versions.set(key + "\x01" + id, cell.version);
				if (!min_ver.has_key(key) || cell.version < min_ver.get(key)) {
					min_ver.set(key, cell.version);
				}
				if (!max_ver.has_key(key) || cell.version > max_ver.get(key)) {
					max_ver.set(key, cell.version);
				}
				if (query == "" || cell.name.down().contains(query) ||
					cell.publisher.down().contains(query)) {
					matched.add(key);
				}
				if (seen.contains(key)) {
					continue;
				}
				seen.add(key);
				packages.add(key);
			}
			var machines = new Gee.ArrayList<Argus.Shared.SQV.ProgramMatrix>();
			machines.add_all(by_id.values);
			machines.sort((a, b) => {
				var left = a.machine;
				if (left == "") {
					left = a.agent_id.to_string();
				}
				var right = b.machine;
				if (right == "") {
					right = b.agent_id.to_string();
				}
				return left.ascii_casecmp(right);
			});
			var book = new Lxw.Workbook(path);
			unowned Lxw.Worksheet page = book.add_worksheet("Software");
			unowned Lxw.Format header = book.add_format();
			header.set_bold();
			page.write_string(0, 0, "Computer", header);
			page.write_string(1, 0, "Logged in user", header);
			page.write_string(2, 0, "OS", header);
			page.write_string(3, 0, "Source", header);
			page.write_string(3, 1, "Name", header);
			for (var i = 0; i < machines.size; i++) {
				var info = machines.get(i);
				var label = info.machine;
				if (label == "") {
					label = info.agent_id.to_string();
				}
				var col = (uint16) (i + 2);
				page.write_string(0, col, label, header);
				page.write_string(1, col, info.logged_in_users, header);
				page.write_string(2, col, info.operating_system, header);
			}
			var line = 4;
			foreach (var key in packages) {
				if (query != "" && !matched.contains(key)) {
					continue;
				}
				if (this.filter.spread && min_ver.get(key) == max_ver.get(key)) {
					continue;
				}
				var at = key.index_of("\x01");
				page.write_string((uint) line, 0, key.substring(0, at));
				page.write_string((uint) line, 1, key.substring(at + 1));
				for (var i = 0; i < machines.size; i++) {
					var vkey = key + "\x01" + machines.get(i).agent_id.to_string();
					if (!versions.has_key(vkey)) {
						continue;
					}
					page.write_string((uint) line, (uint16) (i + 2), versions.get(vkey));
				}
				line++;
			}
			var last_col = (uint16) 1;
			if (machines.size > 0) {
				last_col = (uint16) (machines.size + 1);
			}
			page.freeze_panes(4, 2);
			page.set_autofilter(3, 0, (uint) (line - 1), last_col);
			page.set_column(0, 0, 16, null);
			page.set_column(1, 1, 36, null);
			if (machines.size > 0) {
				page.set_column(2, last_col, 18, null);
			}
			count = line - 4;
			return book.close();
		}

#endif

		/**
		 * The words ''delete all'' were confirmed for one uninstall.
		 *
		 * @param commands one command and the agents that run it
		 * @param name software name
		 */
		private signal void delete_all(
			Gee.HashMap<string, Gee.ArrayList<int32>> commands,
			string name);

		/**
		 * Ask for the words ''delete all''.
		 *
		 * Uninstall stays off until the entry matches those words.
		 * A match emits {@link delete_all}.
		 *
		 * @param heading dialog title
		 * @param body dialog text
		 * @param commands one command and the agents that run it
		 * @param name software name
		 */
		private void on_delete_all(
			string heading,
			string body,
			Gee.HashMap<string, Gee.ArrayList<int32>> commands,
			string name)
		{
			var confirm = new Adw.AlertDialog(heading, body);
			var entry = new Gtk.Entry() {
				placeholder_text = "delete all"
			};
			confirm.set_extra_child(entry);
			confirm.add_response("cancel", "Cancel");
			confirm.add_response("uninstall", "Uninstall");
			confirm.set_response_appearance(
				"uninstall", Adw.ResponseAppearance.DESTRUCTIVE);
			confirm.set_response_enabled("uninstall", false);
			confirm.set_default_response("cancel");
			confirm.set_close_response("cancel");
			entry.changed.connect(() => {
				confirm.set_response_enabled(
					"uninstall", entry.text.strip() == "delete all");
			});
			confirm.response.connect((response) => {
				if (response != "uninstall" || entry.text.strip() != "delete all") {
					return;
				}
				this.delete_all(commands, name);
			});
			confirm.present(this);
		}
	}
}
