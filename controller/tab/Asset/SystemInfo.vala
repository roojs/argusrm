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
	 * ''system_info'' grid on the Assets page.
	 *
	 *  * The switcher titles this half Machines.
	 *  * The filter row writes {@link Argus.Controller.Filters.SystemInfo}.
	 *    A narrow window puts search on a second row and shortens
	 *    the OS label. A wide window keeps both on the filter row.
	 *  * {@link Argus.Controller.Tab.Base.column_menu} builds the columns.
	 *  * A click selects a row. More than one row can be selected.
	 *  * The store loads when this page is shown.
	 *  * Upgrade at the right of the filter bar opens
	 *    {@link Argus.Controller.Dialog.Upgrade}.
	 *  * Save, beside Upgrade, writes the machines on this list
	 *    to a spreadsheet. The columns follow the General page.
	 *    Android leaves that button out.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var page = new Argus.Controller.Tab.Asset.SystemInfo(window);
	 * }}}
	 */
	public class SystemInfo : Argus.Controller.Tab.Base
	{
		/**
		 * Controller window this page belongs to.
		 */
		public Argus.Controller.Window window;
		/**
		 * Per-machine tabs under the grid.
		 */
		public Machine.Detail detail;
		private Argus.Controller.Store.SystemInfo store;
		private Argus.Controller.Filters.SystemInfo filter;
		private Gtk.FilterListModel listed;
		private Argus.Controller.Filters.SystemInfoTree tree_filter;
		private bool filling = false;
		/**
		 * True while the save dialog or the spreadsheet write
		 * is in progress.
		 */
		private bool exporting = false;

		/**
		 * Build the filter row and the grid.
		 *
		 * @param window the window this page belongs to
		 */
		public SystemInfo(Argus.Controller.Window window)
		{
			base("system_info", "cpu-brand");
			this.core_columns = { "pkgs-status", "os-status", "computer-name" };
			if (window.is_narrow) {
				this.core_columns = {
					"pkgs-status", "os-status", "name", "computer-name"
				};
			}
			this.window = window;
			this.store = new Argus.Controller.Store.SystemInfo(window.app);
			this.filter = new Argus.Controller.Filters.SystemInfo();
			var text_columns = new Gee.ArrayList<string>();
			var visible = new Gee.ArrayList<string>();
			foreach (var col in this.read_columns(this.table)) {
				if (col.format != "text" && col.format != "tree-text" &&
					col.format != "tree-machine") {
					continue;
				}
				text_columns.add(col.name);
				if (col.visible) {
					visible.add(col.name);
				}
			}
			this.filter.visible_text = visible;
			this.listed = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			this.tree_filter = new Argus.Controller.Filters.SystemInfoTree(
				this.store, this.filter, this.store.live);
			var live_roots = new Gtk.FilterListModel(
				this.store.roots, this.tree_filter) {
				incremental = false
			};
			var tree = new Gtk.TreeListModel(live_roots, false, false, (item) => {
				var host = (Argus.Shared.OSQuery.SystemInfo) item;
				var id = (int) host.agent_id;
				if (!this.store.children.has_key(id)) {
					return null;
				}
				return new Gtk.FilterListModel(
					this.store.children.get(id), this.tree_filter) {
					incremental = false
				};
			});
			var group = this.column_grid(tree, true);
			this.tree_filter.changed.connect(() => {
				GLib.Idle.add(() => {
					if (this.filter.get_strictness() == Gtk.FilterMatch.ALL) {
						return false;
					}
					for (var i = 0; i < tree.get_n_items(); i++) {
						var list_row = (Gtk.TreeListRow) tree.get_item(i);
						list_row.expanded = this.tree_filter.branch_expand_ids.contains(
							(int) ((Argus.Shared.OSQuery.SystemInfo) list_row.item).agent_id);
					}
					return false;
				});
			});
			this.store.notify["busy"].connect(() => {
				var busy = this.store.busy;
				var count = this.store.get_n_items();
				this.spinner.visible = busy && count == 0;
				this.refreshing = busy && count > 0;
			});
			group.action_state_changed.connect((action_name, state) => {
				if (!text_columns.contains(action_name)) {
					return;
				}
				var names = new Gee.ArrayList<string>();
				names.add_all(this.filter.visible_text);
				if (state.get_boolean()) {
					names.add(action_name);
				}
				if (!state.get_boolean()) {
					names.remove(action_name);
				}
				this.filter.visible_text = names;
			});
			var expr = new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string");
			var os_names = new Gtk.StringList(null);
			os_names.append("Any");
			var os_drop = new Gtk.DropDown(os_names, expr);
			os_drop.notify["selected"].connect(() => {
				if (this.filling) {
					return;
				}
				var selected = os_drop.selected;
				var model = (Gtk.StringList) os_drop.model;
				var label = "";
				if (selected > 0) {
					label = model.get_string(selected);
				}
				this.filter.os_type = label;
			});
			var status_names = new Gtk.StringList(null);
			status_names.append("Any");
			status_names.append("OS needs update");
			status_names.append("S/W needs update");
			var status_drop = new Gtk.DropDown(status_names, expr);
			status_drop.notify["selected"].connect(() => {
				var selected = status_drop.selected;
				var label = "";
				if (selected > 0) {
					label = status_names.get_string(selected);
				}
				this.filter.status = label;
			});
			var search = new Gtk.SearchEntry() {
				placeholder_text = "Search",
				hexpand = true
			};
			search.search_changed.connect(() => {
				this.filter.search = search.text;
			});
			// Note this loads the menu on every single load Uh, which is probably okay
			this.store.items_changed.connect((position, removed, added) => {
				this.filling = true;
				var next = new Gtk.StringList(null);
				next.append("Any");
				var seen = new Gee.ArrayList<string>();
				var keep = next.get_n_items() - 1;
				foreach (var row in this.store.items) {
					var shown = row.operating_system.strip();
					var os_name = shown;
					var major = row.major.strip();
					if (major != "") {
						var at = shown.last_index_of(" " + major);
						if (at > 0) {
							os_name = shown.substring(0, at);
						}
					}
					if (os_name == "" || seen.contains(os_name)) {
						continue;
					}
					seen.add(os_name);
					next.append(os_name);
					if (os_name == this.filter.os_type) {
						keep = next.get_n_items() - 1;
					}
				}
				os_drop.model = next;
				os_drop.selected = keep;
				if (keep == 0) {
					this.filter.os_type = "";
				}
				this.filling = false;
			});
			var upgrade_all = new Gtk.Button.with_label("Upgrade") {
				tooltip_text = "Upgrade packages",
				halign = Gtk.Align.END
			};
			var upgrade_dialog = new Argus.Controller.Dialog.Upgrade(window.app);
			upgrade_all.clicked.connect(() => {
				upgrade_dialog.open(this.window, this.store.items);
			});
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			var search_bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 6) {
				css_classes = { "machines-filter" },
				hexpand = true,
				visible = false
			};
			if (this.window.is_narrow) {
				bar.spacing = 6;
				var search_toggle = new Gtk.ToggleButton() {
					icon_name = "system-search-symbolic",
					tooltip_text = "Search"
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
				bar.append(new Gtk.Label("OS"));
			}
			if (!this.window.is_narrow) {
				bar.append(search);
				bar.append(new Gtk.Label("OS type"));
			}
			bar.append(os_drop);
			if (!this.window.is_narrow) {
				bar.append(new Gtk.Label("Status"));
				bar.append(status_drop);
			}
			bar.append(upgrade_all);
#if !ANDROID
			var save = new Gtk.Button() {
				icon_name = "document-save-symbolic",
				tooltip_text = "Save machine spreadsheet",
				halign = Gtk.Align.END
			};
			save.clicked.connect(() => {
				this.export(save);
			});
			bar.append(save);
#endif
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			this.map.connect(() => {
				this.store.load();
			});
			this.window.app.db_changed.connect((table, agent_id) => {
				if (agent_id < 1) {
					return;
				}
				if (table != "SystemInfo" && table != "OsVersion" &&
					table != "LoggedInUsers" && table != "PackageUpdates") {
					return;
				}
				if (this.get_mapped()) {
					this.store.load();
				}
			});
			this.detail = new Machine.Detail(window) {
				visible = false,
				hexpand = true,
				vexpand = true
			};
#if ANDROID
			var paned = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true,
				vexpand = true
			};
			var sep = new Gtk.Separator(Gtk.Orientation.HORIZONTAL) {
				visible = false
			};
			paned.append(this.overlay);
			paned.append(sep);
			paned.append(this.detail);
#else
			var paned = new Gtk.Paned(Gtk.Orientation.VERTICAL) {
				start_child = this.overlay,
				end_child = this.detail,
				resize_start_child = true,
				resize_end_child = true,
				hexpand = true,
				vexpand = true
			};
#endif
			var selection = (Gtk.MultiSelection) this.grid.model;
			selection.selection_changed.connect((position, n_items) => {
				var selected = selection.get_selection();
				if (selected.get_size() != 1) {
					this.detail.visible = false;
#if ANDROID
					sep.visible = false;
					this.overlay.height_request = -1;
					this.overlay.vexpand = true;
#endif
					this.detail.show_machine(new Argus.Shared.OSQuery.SystemInfo());
					return;
				}
				var picked = selection.get_item(selected.get_minimum());
				if (picked is Gtk.TreeListRow) {
					picked = ((Gtk.TreeListRow) picked).item;
				}
				this.detail.show_machine((Argus.Shared.OSQuery.SystemInfo) picked);
				if (this.detail.visible) {
					return;
				}
				this.detail.visible = true;
#if ANDROID
				sep.visible = true;
				this.overlay.vexpand = false;
				this.overlay.height_request = paned.get_height() * 6 / 10;
				if (this.overlay.height_request >= 1) {
					return;
				}
				this.add_tick_callback(() => {
					if (paned.get_height() < 1) {
						return true;
					}
					this.overlay.height_request = paned.get_height() * 6 / 10;
					return false;
				});
#else
				paned.position = paned.get_height() / 2;
#endif
			});
			this.content.append(bar);
			if (this.window.is_narrow) {
				this.content.append(search_bar);
			}
			this.content.append(paned);
		}

#if !ANDROID
		/**
		 * Ask where to save the machine spreadsheet, write it,
		 * and open it in the registered spreadsheet application.
		 *
		 * Rows are the machines on this list, including the current
		 * search, OS type, and status. Columns follow the General
		 * page. A click while a save is already open is ignored.
		 * A list that is still loading shows a toast.
		 *
		 * @param save the save button, disabled until the write ends
		 */
		private void export(Gtk.Button save)
		{
			if (this.exporting) {
				return;
			}
			if (this.store.busy) {
				this.toasts.add_toast(new Adw.Toast("The machine list is still loading"));
				return;
			}
			if (this.listed.get_n_items() < 1) {
				this.toasts.add_toast(new Adw.Toast("No machines to save"));
				return;
			}
			var shown = new Gee.ArrayList<string>();
			for (var i = 0; i < this.listed.get_n_items(); i++) {
				shown.add(((Argus.Shared.OSQuery.SystemInfo)
					this.listed.get_item(i)).agent_id.to_string());
			}
			this.exporting = true;
			save.sensitive = false;
			var chooser = new Gtk.FileDialog() {
				title = "Save machine spreadsheet",
				modal = true,
				initial_name = "Argus-Machines-" +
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
					if (chosen == null) {
						this.exporting = false;
						save.sensitive = true;
						return;
					}
					var chosen_path = chosen.get_path();
					if (chosen_path == null || chosen_path == "") {
						this.exporting = false;
						save.sensitive = true;
						return;
					}
					path = chosen_path;
				} catch (GLib.Error e) {
					this.exporting = false;
					save.sensitive = true;
					return;
				}
				this.window.app.rpc.call.begin(new OLLMrpc.Request() {
					method = "MachineSheet.sheet"
				}, (sheet_obj, sheet_res) => {
					OLLMrpc.Response reply;
					try {
						reply = this.window.app.rpc.call.end(sheet_res);
					} catch (GLib.Error e) {
						this.exporting = false;
						save.sensitive = true;
						if (this.window.app.rpc.connected) {
							var notice = new Argus.Shared.Notice(
								"Could not list machines", e.message);
							notice.add_response("ok", "OK");
							notice.present(this);
						}
						return;
					}
					if (reply.error != null) {
						this.exporting = false;
						save.sensitive = true;
						var notice = new Argus.Shared.Notice(
							"Could not list machines", reply.error.message);
						notice.add_response("ok", "OK");
						notice.present(this);
						return;
					}
					var listed = new Gee.ArrayList<Argus.Shared.SQV.MachineSheet>();
					if (reply.retval.type().is_a(typeof(Gee.ArrayList))) {
						listed = (Gee.ArrayList<Argus.Shared.SQV.MachineSheet>) reply.retval.get_object();
					}
					var by_id = new Gee.HashMap<string, Argus.Shared.SQV.MachineSheet>();
					foreach (var row in listed) {
						by_id.set(row.agent_id.to_string(), row);
					}
					string[] headers = {
						"Agent",
						"Hostname",
						"Local hostname",
						"Computer name",
						"UUID",
						"Hardware vendor",
						"Hardware model",
						"Hardware version",
						"Hardware serial",
						"Board vendor",
						"Board model",
						"Board version",
						"Board serial",
						"Physical memory",
						"CPU brand",
						"CPU type",
						"CPU subtype",
						"CPU physical cores",
						"CPU logical cores",
						"CPU microcode",
						"System added",
						"System updated",
						"Connected",
						"Last connected",
						"Logged in users",
						"OS name",
						"OS version",
						"OS major",
						"OS minor",
						"OS patch",
						"OS build",
						"OS platform",
						"Platform like",
						"OS codename",
						"Arch",
						"Package updated",
						"S/W status",
						"Package updates",
						"Reboot required",
						"OS added",
						"OS updated",
						"OS status",
						"Latest OS",
						"Release name",
						"Short ID",
						"Distro",
						"Release platform",
						"Family",
						"Release version",
						"Release major",
						"Release minor",
						"Release codename",
						"Released",
						"End of life",
						"LTS",
						"Release updated",
						"Up for",
						"Uptime days",
						"Uptime hours",
						"Uptime minutes",
						"Uptime seconds",
						"Processors",
						"CPU model",
						"CPU cores",
						"CPU logical",
						"Current MHz",
						"Max MHz",
						"CPU manufacturer",
						"CPU socket"
					};
					var book = new Lxw.Workbook(path);
					unowned Lxw.Worksheet sheet = book.add_worksheet("Machines");
					unowned Lxw.Format header = book.add_format();
					header.set_bold();
					unowned Lxw.Format when_fmt = book.add_format();
					when_fmt.set_num_format("yyyy-mm-dd hh:mm");
					var local_offset = new GLib.DateTime.now_local().get_utc_offset() /
						GLib.TimeSpan.SECOND;
					for (var h = 0; h < headers.length; h++) {
						sheet.write_string(0, (uint16) h, headers[h], header);
					}
					var line = (uint) 1;
					for (var i = 0; i < shown.size; i++) {
						if (!by_id.has_key(shown.get(i))) {
							continue;
						}
						var row = by_id.get(shown.get(i));
						uint16 col = 0;
						sheet.write_number(line, col, (double) row.agent_id);
						col++;
						sheet.write_string(line, col, row.hostname);
						col++;
						sheet.write_string(line, col, row.local_hostname);
						col++;
						sheet.write_string(line, col, row.computer_name);
						col++;
						sheet.write_string(line, col, row.uuid);
						col++;
						sheet.write_string(line, col, row.hardware_vendor);
						col++;
						sheet.write_string(line, col, row.hardware_model);
						col++;
						sheet.write_string(line, col, row.hardware_version);
						col++;
						sheet.write_string(line, col, row.hardware_serial);
						col++;
						sheet.write_string(line, col, row.board_vendor);
						col++;
						sheet.write_string(line, col, row.board_model);
						col++;
						sheet.write_string(line, col, row.board_version);
						col++;
						sheet.write_string(line, col, row.board_serial);
						col++;
						if (row.physical_memory > 0) {
							sheet.write_string(line, col, GLib.format_size(
								(uint64) row.physical_memory,
								GLib.FormatSizeFlags.IEC_UNITS)
								.replace("\xc2\xa0", " ")
								.replace("TiB", "TB")
								.replace("GiB", "GB")
								.replace("MiB", "MB")
								.replace("KiB", "KB")
								.replace(".0 ", " "));
						}
						col++;
						sheet.write_string(line, col, row.cpu_brand);
						col++;
						sheet.write_string(line, col, row.cpu_type);
						col++;
						sheet.write_string(line, col, row.cpu_subtype);
						col++;
						sheet.write_number(line, col, row.cpu_physical_cores);
						col++;
						sheet.write_number(line, col, row.cpu_logical_cores);
						col++;
						sheet.write_string(line, col, row.cpu_microcode);
						col++;
						if (row.system_added > 0) {
							sheet.write_unixtime(line, col,
								row.system_added + local_offset, when_fmt);
						}
						col++;
						if (row.system_updated > 0) {
							sheet.write_unixtime(line, col,
								row.system_updated + local_offset, when_fmt);
						}
						col++;
						var connected = "No";
						if (row.connected) {
							connected = "Yes";
						}
						sheet.write_string(line, col, connected);
						col++;
						if (row.last_connected > 0) {
							sheet.write_unixtime(line, col,
								row.last_connected + local_offset, when_fmt);
						}
						col++;
						sheet.write_string(line, col, row.logged_in_users);
						col++;
						sheet.write_string(line, col, row.os_name);
						col++;
						sheet.write_string(line, col, row.os_version_string);
						col++;
						sheet.write_string(line, col, row.os_major);
						col++;
						sheet.write_string(line, col, row.os_minor);
						col++;
						sheet.write_string(line, col, row.os_patch);
						col++;
						sheet.write_string(line, col, row.os_build);
						col++;
						sheet.write_string(line, col, row.os_platform);
						col++;
						sheet.write_string(line, col, row.os_platform_like);
						col++;
						sheet.write_string(line, col, row.os_codename);
						col++;
						sheet.write_string(line, col, row.os_arch);
						col++;
						if (row.pkgs_updated > 0) {
							sheet.write_unixtime(line, col,
								row.pkgs_updated + local_offset, when_fmt);
						}
						col++;
						var sw = "";
						if (row.pkgs_status == 0) {
							sw = "Package updates waiting";
						}
						if (row.pkgs_status == 1) {
							sw = "Packages up to date";
						}
						sheet.write_string(line, col, sw);
						col++;
						sheet.write_number(line, col, row.pkgs_updates);
						col++;
						var reboot = "No";
						if (row.reboot_required == 1) {
							reboot = "Yes";
						}
						sheet.write_string(line, col, reboot);
						col++;
						if (row.version_added > 0) {
							sheet.write_unixtime(line, col,
								row.version_added + local_offset, when_fmt);
						}
						col++;
						if (row.version_updated > 0) {
							sheet.write_unixtime(line, col,
								row.version_updated + local_offset, when_fmt);
						}
						col++;
						var os = "";
						if (row.os_status == 0) {
							os = "End of life (" + row.release_eol + ")";
						}
						if (row.os_status == 2) {
							os = "Update available (" + row.os_latest + ")";
						}
						if (row.os_status == 1 && row.release_eol == "") {
							os = "Up to date";
						}
						if (row.os_status == 1 && row.release_eol != "") {
							os = "Up to date (EOL " + row.release_eol + ")";
						}
						sheet.write_string(line, col, os);
						col++;
						sheet.write_string(line, col, row.os_latest);
						col++;
						sheet.write_string(line, col, row.release_name);
						col++;
						sheet.write_string(line, col, row.release_short_id);
						col++;
						sheet.write_string(line, col, row.release_distro);
						col++;
						sheet.write_string(line, col, row.release_platform);
						col++;
						sheet.write_string(line, col, row.release_family);
						col++;
						sheet.write_string(line, col, row.release_version);
						col++;
						sheet.write_string(line, col, row.release_major);
						col++;
						sheet.write_string(line, col, row.release_minor);
						col++;
						sheet.write_string(line, col, row.release_codename);
						col++;
						sheet.write_string(line, col, row.release_released);
						col++;
						sheet.write_string(line, col, row.release_eol);
						col++;
						var lts = "";
						if (row.release_name != "" && row.release_lts != 1) {
							lts = "No";
						}
						if (row.release_name != "" && row.release_lts == 1) {
							lts = "Yes";
						}
						sheet.write_string(line, col, lts);
						col++;
						if (row.release_updated > 0) {
							sheet.write_unixtime(line, col,
								row.release_updated + local_offset, when_fmt);
						}
						col++;
						var up = "";
						if (row.uptime_total >= 1 && row.uptime_total < 60) {
							up = row.uptime_total.to_string() + "s";
						}
						if (row.uptime_total >= 60 && row.uptime_total < 3600) {
							up = (row.uptime_total / 60).to_string() + "m";
						}
						if (row.uptime_total >= 3600 && row.uptime_total < 86400) {
							up = (row.uptime_total / 3600).to_string() + "h";
							var rem_mins = (row.uptime_total % 3600) / 60;
							if (rem_mins > 0) {
								up += " " + rem_mins.to_string() + "m";
							}
						}
						if (row.uptime_total >= 86400 && row.uptime_total < 365 * 86400) {
							up = (row.uptime_total / 86400).to_string() + "d";
							var rem_hours = (row.uptime_total % 86400) / 3600;
							if (rem_hours > 0) {
								up += " " + rem_hours.to_string() + "h";
							}
						}
						if (row.uptime_total >= 365 * 86400) {
							up = (row.uptime_total / (365 * 86400)).to_string() + "y";
							var rem_days = (row.uptime_total % (365 * 86400)) / 86400;
							if (rem_days > 0) {
								up += " " + rem_days.to_string() + "d";
							}
						}
						sheet.write_string(line, col, up);
						col++;
						if (row.uptime_total > 0) {
							sheet.write_number(line, col, row.uptime_days);
						}
						col++;
						if (row.uptime_total > 0) {
							sheet.write_number(line, col, row.uptime_hours);
						}
						col++;
						if (row.uptime_total > 0) {
							sheet.write_number(line, col, row.uptime_minutes);
						}
						col++;
						if (row.uptime_total > 0) {
							sheet.write_number(line, col, row.uptime_seconds);
						}
						col++;
						sheet.write_number(line, col, row.cpu_count);
						col++;
						sheet.write_string(line, col, row.cpu_model);
						col++;
						if (row.cpu_count > 0) {
							sheet.write_number(line, col, row.cpu_cores);
						}
						col++;
						if (row.cpu_count > 0) {
							sheet.write_number(line, col, row.cpu_logical);
						}
						col++;
						if (row.cpu_mhz > 0) {
							sheet.write_number(line, col, row.cpu_mhz);
						}
						col++;
						if (row.cpu_max_mhz > 0) {
							sheet.write_number(line, col, row.cpu_max_mhz);
						}
						col++;
						sheet.write_string(line, col, row.cpu_manufacturer);
						col++;
						sheet.write_string(line, col, row.cpu_socket);
						line++;
					}
					var last_col = (uint16) (headers.length - 1);
					var last_row = line - 1;
					sheet.freeze_panes(1, 4);
					sheet.set_autofilter(0, 0, last_row, last_col);
					sheet.set_column(0, last_col, 16);
					sheet.set_column(1, 4, 28);
					sheet.set_column(13, 14, 24);
					var closed = book.close();
					this.exporting = false;
					save.sensitive = true;
					if (closed != Lxw.Error.NO_ERROR) {
						var notice = new Argus.Shared.Notice(
							"Could not save the spreadsheet", Lxw.strerror(closed));
						notice.add_response("ok", "OK");
						notice.present(this);
						return;
					}
					var count = (int) last_row;
					var count_label = "1 machine";
					if (count != 1) {
						count_label = count.to_string() + " machines";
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
#endif
	}
}
