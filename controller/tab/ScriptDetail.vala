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

namespace Argus.Controller.Tab
{
	/**
	 * Detail and file viewer pane for the selected script.
	 *
	 * Narrow windows show a Details/View switcher defaulting to the
	 * ''.vertical-list'' details ({@link store}, ''script.csv'') and
	 * loading the script body on demand via ''Script.read''. Wide
	 * windows hide the switcher and show the script body directly.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var detail = new Argus.Controller.Tab.ScriptDetail(window, store, toasts);
	 * detail.show_script(row);
	 * }}}
	 */
	public class ScriptDetail : Argus.Controller.Tab.Base
	{
		/**
		 * Store backing the narrow key-value details view.
		 */
		public Argus.Controller.Store.KeyValue store { get; private set; }
		private Argus.Controller.Store.Script scripts;
		private Adw.ToastOverlay page_toasts;
		private Gtk.Stack pages;
		private Gtk.TextBuffer buffer;
		private Adw.Spinner view_spinner;
		private int script_id = 0;
		private int loaded_id = 0;
		private int read_epoch = 0;

		/**
		 * Emitted when the Run button is clicked.
		 */
		public signal void play();

		/**
		 * Build the action bar, narrow Details/View switcher, and script body viewer.
		 *
		 * Narrow windows default to Details and switch to View on demand.
		 * Wide windows hide the switcher and show the script body directly.
		 *
		 * @param window the controller window this pane belongs to
		 * @param scripts script store used to call ''Script.read''
		 * @param toasts where read errors appear
		 */
		public ScriptDetail(
			Argus.Controller.Window window,
			Argus.Controller.Store.Script scripts,
			Adw.ToastOverlay toasts
		) {
			base("");
			this.window = window;
			this.scripts = scripts;
			this.page_toasts = toasts;
			this.store = new Argus.Controller.Store.KeyValue("script");
			this.store.items_changed.connect(() => {
				this.fill_detail(this.store);
			});
			var bar = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				css_classes = { "machines-filter" },
				hexpand = true
			};
			this.pages = new Gtk.Stack() {
				hexpand = true,
				vexpand = true,
				transition_type = Gtk.StackTransitionType.NONE
			};
			var tabs = new Adw.ToggleGroup() {
				orientation = Gtk.Orientation.HORIZONTAL,
				valign = Gtk.Align.CENTER,
				visible = window.is_narrow
			};
			tabs.add(new Adw.Toggle() {
				name = "details",
				label = "Details"
			});
			tabs.add(new Adw.Toggle() {
				name = "view",
				label = "View"
			});
			tabs.active_name = window.is_narrow ? "details" : "view";
			tabs.notify["active-name"].connect(() => {
				var name = tabs.active_name;
				if (name == null || name == "") {
					return;
				}
				this.pages.visible_child_name = name;
				if (name == "view") {
					this.load_body.begin();
				}
			});
			bar.append(tabs);
			this.pages.add_named(this.detail_scroll, "details");
			var run = new Gtk.Button() {
				child = new Adw.ButtonContent() {
					icon_name = "media-playback-start-symbolic",
					label = "Run"
				},
				tooltip_text = "Run",
				halign = Gtk.Align.END,
				valign = Gtk.Align.CENTER
			};
			run.clicked.connect(() => {
				this.play();
			});
			bar.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
				hexpand = true
			});
			bar.append(run);
			this.buffer = new Gtk.TextBuffer(null);
			var text = new Gtk.TextView.with_buffer(this.buffer) {
				editable = false,
				cursor_visible = false,
				monospace = true,
				wrap_mode = Gtk.WrapMode.NONE,
				left_margin = 12,
				right_margin = 12,
				top_margin = 8,
				bottom_margin = 8,
				css_classes = { "monospace", "script-preview" }
			};
			var view_scroll = new Gtk.ScrolledWindow() {
				child = text,
				hexpand = true,
				vexpand = true,
				hscrollbar_policy = Gtk.PolicyType.AUTOMATIC,
				vscrollbar_policy = Gtk.PolicyType.AUTOMATIC
			};
			this.view_spinner = new Adw.Spinner() {
				visible = false,
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER
			};
			var view_overlay = new Gtk.Overlay() {
				child = view_scroll,
				hexpand = true,
				vexpand = true
			};
			view_overlay.add_overlay(this.view_spinner);
			this.pages.add_named(view_overlay, "view");
			this.pages.visible_child_name = window.is_narrow ? "details" : "view";
			this.content.append(bar);
			this.content.append(this.pages);
		}

		/**
		 * Display ''row'' or clear the pane when ''row'' is null.
		 *
		 * @param row selected script, or null when nothing is selected
		 */
		public void show_script(Argus.Shared.SQT.Script? row)
		{
			if (row == null) {
				this.read_epoch++;
				this.script_id = 0;
				this.loaded_id = 0;
				this.view_spinner.visible = false;
				this.buffer.text = "";
				this.store.clear();
				return;
			}
			if (this.window.is_narrow) {
				this.store.load_object(row);
			}
			if ((int) row.id != this.script_id) {
				this.read_epoch++;
				this.script_id = (int) row.id;
				this.loaded_id = 0;
				this.buffer.text = "";
			}
			if (this.pages.visible_child_name == "view") {
				this.load_body.begin();
			}
		}

		/**
		 * Load the selected script's body via ''Script.read'' when not cached.
		 */
		private async void load_body()
		{
			if (this.script_id < 1 || this.loaded_id == this.script_id) {
				return;
			}
			var id = this.script_id;
			var epoch = ++this.read_epoch;
			this.view_spinner.visible = true;
			try {
				var body = yield this.scripts.read(id);
				if (epoch != this.read_epoch) {
					return;
				}
				this.buffer.text = body;
				this.loaded_id = id;
			} catch (GLib.Error e) {
				if (epoch == this.read_epoch) {
					this.page_toasts.add_toast(new Adw.Toast("Could not read script: " + e.message));
				}
			}
			if (epoch == this.read_epoch) {
				this.view_spinner.visible = false;
			}
		}
	}
}
