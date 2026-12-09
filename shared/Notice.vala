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

namespace Argus.Shared
{
	/**
	 * Standard message dialog for the agent.
	 *
	 * A short message: a header, a centred heading and body, then
	 * action buttons. The dialog is the size of that text. The
	 * registration window is the large one, used when a PIN is
	 * entered. The elevation prompt and the already-registered
	 * prompt use this instead of {@link Adw.AlertDialog}.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var notice = new Argus.Shared.Notice(
	 *     "This application needs to run as admin",
	 *     "You will be prompted to escalate privileges.");
	 * notice.add_response("ok", "OK");
	 * notice.responded.connect((response) => {
	 *     // ok
	 * });
	 * notice.present(null);
	 * }}}
	 */
	public class Notice : Adw.Dialog
	{
		/**
		 * A button was pressed.
		 *
		 * @param response id passed to {@link add_response}
		 */
		public signal void responded(string response);

		/**
		 * Large centred title.
		 */
		public Gtk.Label heading_label { get; private set; }

		/**
		 * Dim text under the heading.
		 */
		public Gtk.Label body_label { get; private set; }

		/**
		 * The buttons along the bottom.
		 */
		public Gtk.Box actions { get; private set; }

		/**
		 * Centred Argus logo above the heading.
		 *
		 * Hidden until the caller shows it. The connected status
		 * dialog uses it. The icon is ''org.roojs.ArgusController''.
		 */
		public Gtk.Image logo { get; private set; }

		/**
		 * Create the dialog.
		 *
		 * @param heading large centred title
		 * @param body dim text under the heading, or empty
		 */
		public Notice(string heading, string body)
		{
			this.title = "Argus Remote Manager " + Argus.VERSION;
			this.follows_content_size = true;

			var content = new Gtk.Box(Gtk.Orientation.VERTICAL, 0);
			content.append(new Adw.HeaderBar() {
				decoration_layout = ":close"
			});

			var body_box = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				margin_top = 12,
				margin_bottom = 12,
				margin_start = 18,
				margin_end = 18,
				valign = Gtk.Align.CENTER
			};
			this.logo = new Gtk.Image() {
				icon_name = "org.roojs.ArgusController",
				pixel_size = 160,
				visible = false,
				halign = Gtk.Align.CENTER
			};
			body_box.append(this.logo);
			this.heading_label = new Gtk.Label(heading) {
				wrap = true,
				xalign = 0.5f,
				justify = Gtk.Justification.CENTER,
				css_classes = {"title-2"}
			};
			body_box.append(this.heading_label);
			this.body_label = new Gtk.Label(body) {
				wrap = true,
				xalign = 0.5f,
				justify = Gtk.Justification.CENTER,
				css_classes = {"dim-label"},
				visible = body != ""
			};
			body_box.append(this.body_label);
			this.actions = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
				halign = Gtk.Align.CENTER,
				margin_top = 12
			};
			body_box.append(this.actions);
			content.append(body_box);
			this.set_child(content);
		}

		/**
		 * Add a button. The last one is the suggested action.
		 *
		 * ''dismiss'' false leaves the window open. The caller
		 * closes it after showing the result.
		 *
		 * @param response id emitted on {@link responded}
		 * @param label button text
		 * @param dismiss true closes the window when pressed
		 */
		public void add_response(string response, string label, bool dismiss = true)
		{
			var child = this.actions.get_first_child();
			while (child != null) {
				child.remove_css_class("suggested-action");
				child = child.get_next_sibling();
			}
			var button = new Gtk.Button.with_label(label) {
				width_request = 120,
				css_classes = {"suggested-action"}
			};
			button.clicked.connect(() => {
				this.responded(response);
				if (dismiss) {
					this.close();
				}
			});
			this.actions.append(button);
		}
	}
}
