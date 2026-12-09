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

namespace Argus.Controller.Dialog
{
	/**
	 * Clone dialog for one script repository.
	 *
	 * URL, name, username, password, and key. The name fills from the
	 * last part of the path, without a trailing .git, once the URL is
	 * past the host. That happens on key release or mouse release.
	 * A hand-typed name stays. Clone is a button under the fields.
	 * It stays quiet until a URL and a password or a key are filled
	 * in. Clone calls
	 * {@link Argus.Controller.Store.Repository.save}. A failure while
	 * this dialog is showing is presented here.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var dialog = new Argus.Controller.Dialog.Repository(store);
	 * dialog.open(page);
	 * }}}
	 */
	public class Repository : Adw.Dialog
	{
		public Argus.Controller.Store.Repository store;
		/**
		 * True while this dialog is on screen.
		 */
		public bool showing { get; private set; default = false; }
		/**
		 * Name last filled from the URL. A different value was typed
		 * by hand and is left alone.
		 */
		private string offered = "";
		private Adw.EntryRow url_row;
		private Adw.EntryRow name_row;
		private Adw.EntryRow user_row;
		private Adw.PasswordEntryRow pass_row;
		private Adw.EntryRow key_row;
		private Gtk.Button go;

		/**
		 * @param store repository list that clones the row
		 */
		public Repository(Argus.Controller.Store.Repository store)
		{
			Object(title: "Clone", content_width: 440);
			this.store = store;
			this.url_row = new Adw.EntryRow() {
				title = "URL",
				input_purpose = Gtk.InputPurpose.URL
			};
			this.name_row = new Adw.EntryRow() {
				title = "Name"
			};
			this.user_row = new Adw.EntryRow() {
				title = "Username"
			};
			this.pass_row = new Adw.PasswordEntryRow() {
				title = "Password"
			};
			this.key_row = new Adw.EntryRow() {
				title = "Key"
			};
			this.go = new Gtk.Button.with_label("Clone") {
				sensitive = false,
				css_classes = { "suggested-action" },
				halign = Gtk.Align.END
			};
			var fields = new Adw.PreferencesGroup() {
				description = "A password or a private key.",
				margin_top = 12,
				margin_start = 12,
				margin_end = 12
			};
			fields.add(this.url_row);
			fields.add(this.name_row);
			fields.add(this.user_row);
			fields.add(this.pass_row);
			fields.add(this.key_row);
			var actions = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				margin_top = 18,
				margin_bottom = 18,
				margin_start = 18,
				margin_end = 18,
				halign = Gtk.Align.END
			};
			actions.append(this.go);
			var box = new Gtk.Box(Gtk.Orientation.VERTICAL, 0);
			box.append(new Adw.HeaderBar() {
				title_widget = new Gtk.Label("Clone") {
					css_classes = { "title" }
				}
			});
			box.append(fields);
			box.append(actions);
			this.child = box;
			this.closed.connect(() => {
				this.showing = false;
			});
			var keys = new Gtk.EventControllerKey() {
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			this.url_row.add_controller(keys);
			keys.key_released.connect((keyval, keycode, state) => {
				this.refresh();
			});
			var pointer = new Gtk.EventControllerLegacy() {
				propagation_phase = Gtk.PropagationPhase.CAPTURE
			};
			this.url_row.add_controller(pointer);
			pointer.event.connect((event) => {
				if (event.get_event_type() != Gdk.EventType.BUTTON_RELEASE) {
					return false;
				}
				GLib.Idle.add(() => {
					if (this.showing) {
						this.refresh();
					}
					return GLib.Source.REMOVE;
				});
				return false;
			});
			this.url_row.changed.connect(() => {
				this.refresh();
			});
			this.pass_row.changed.connect(() => {
				this.refresh();
			});
			this.key_row.changed.connect(() => {
				this.refresh();
			});
			this.store.failed.connect((heading, message) => {
				if (!this.showing) {
					return;
				}
				this.refresh();
				var notice = new Argus.Shared.Notice(heading, message);
				notice.add_response("ok", "OK");
				notice.present(this);
			});
			this.store.saved.connect(() => {
				if (!this.showing) {
					return;
				}
				this.close();
			});
			this.go.clicked.connect(() => {
				if (this.store.busy || !this.go.sensitive) {
					return;
				}
				var url = this.url_row.text.strip();
				var key_text = this.key_row.text.strip();
				var row = new Argus.Shared.SQT.ScriptRepository() {
					url = url,
					name = this.name_row.text.strip(),
					username = this.user_row.text.strip(),
					password = this.pass_row.text,
					key = key_text
				};
				this.go.sensitive = false;
				this.store.save(row);
			});
		}

		/**
		 * Fill the name from the path after the host, then enable
		 * Clone when a URL and a password or a key are set.
		 *
		 * The host itself is not a name. A trailing .git is dropped.
		 * A hand-typed name is left alone.
		 */
		private void refresh()
		{
			var url = this.url_row.text.strip();
			var query = url.index_of_char('?');
			if (query >= 0) {
				url = url.substring(0, query);
			}
			var fragment = url.index_of_char('#');
			if (fragment >= 0) {
				url = url.substring(0, fragment);
			}
			var path = "";
			var scheme = url.index_of("://");
			if (scheme >= 0) {
				var slash = url.index_of_char('/', scheme + 3);
				if (slash >= 0 && slash < url.length - 1) {
					path = url.substring(slash + 1);
				}
			}
			if (scheme < 0 && url.contains(":")) {
				var colon = url.last_index_of_char(':');
				if (colon >= 0 && colon < url.length - 1) {
					path = url.substring(colon + 1);
				}
			}
			if (scheme < 0 && !url.contains(":") && url.contains("/")) {
				var slash = url.index_of_char('/');
				if (slash > 0 && slash < url.length - 1) {
					path = url.substring(slash + 1);
				}
			}
			var tail = "";
			if (path != "") {
				tail = GLib.Path.get_basename(path);
			}
			if (tail.has_suffix(".git")) {
				tail = tail.substring(0, tail.length - 4);
			}
			if (tail == "" || tail == "." || tail == ".." ||
				tail.contains("/") || tail.contains(":")) {
				if (this.name_row.text == this.offered && this.offered != "") {
					this.offered = "";
					this.name_row.text = "";
				}
			}
			if (tail != "" && tail != "." && tail != ".." &&
				!tail.contains("/") && !tail.contains(":") &&
				(this.name_row.text == "" || this.name_row.text == this.offered) &&
				this.name_row.text != tail) {
				this.offered = tail;
				this.name_row.text = tail;
			}
			if (this.store.busy) {
				this.go.sensitive = false;
				return;
			}
			this.go.sensitive = this.url_row.text.strip() != "" &&
				(this.pass_row.text != "" || this.key_row.text.strip() != "");
		}

		/**
		 * Clear the fields and present the dialog.
		 *
		 * @param parent widget the dialog is shown over
		 */
		public void open(Gtk.Widget parent)
		{
			if (this.showing) {
				return;
			}
			this.offered = "";
			this.name_row.text = "";
			this.user_row.text = "";
			this.pass_row.text = "";
			this.key_row.text = "";
			this.url_row.text = "";
			this.refresh();
			this.showing = true;
			this.present(parent);
			this.url_row.grab_focus();
		}
	}
}
