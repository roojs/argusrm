/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Tab.Monitoring
{
	/**
	 * Output detail for the selected active issue.
	 *
	 * Renders {@link Argus.Controller.Store.Monitoring.IssueGeneral}
	 * ({@link GLib.ListModel} of {@link Argus.Controller.Store.KeyValue})
	 * as flat aligned key-value rows. Status output wraps so the
	 * full plugin text stays in the pane.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var output = new Argus.Controller.Tab.Monitoring.Output();
	 * output.store.show(issue);
	 * }}}
	 */
	public class Output : Gtk.Box
	{
		/**
		 * Store backing this view.
		 */
		public Argus.Controller.Store.Monitoring.IssueGeneral store { get; private set; }
		private Gtk.Box list;

		/**
		 * Build the key-value list.
		 */
		public Output()
		{
			Object(
				orientation: Gtk.Orientation.VERTICAL,
				spacing: 0
			);
			this.hexpand = true;
			this.vexpand = true;
			this.store = new Argus.Controller.Store.Monitoring.IssueGeneral();
			this.list = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				css_classes = { "vertical-list" },
				hexpand = true,
				valign = Gtk.Align.START
			};
			this.store.items_changed.connect(() => {
				this.on_items_changed();
			});
			var scroll = new Gtk.ScrolledWindow() {
				child = this.list,
				hexpand = true,
				vexpand = true,
				hscrollbar_policy = Gtk.PolicyType.NEVER
			};
			this.append(scroll);
		}

		/**
		 * Rebuild the key-value rows from {@link store}.
		 */
		private void on_items_changed()
		{
			var child = this.list.get_first_child();
			while (child != null) {
				var next = child.get_next_sibling();
				this.list.remove(child);
				child = next;
			}
			var key_group = new Gtk.SizeGroup(Gtk.SizeGroupMode.HORIZONTAL);
			var section = new Gtk.ListBox() {
				selection_mode = Gtk.SelectionMode.NONE,
				show_separators = true,
				css_classes = { "vertical-list-rows" },
				hexpand = true
			};
			foreach (var entry in this.store.items) {
				var row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12) {
					css_classes = { "vertical-list-row" },
					hexpand = true
				};
				var key_label = new Gtk.Label(entry.key) {
					xalign = 0,
					yalign = 0,
					css_classes = { "dim-label", "vertical-list-key" }
				};
				key_group.add_widget(key_label);
				row.append(key_label);
				if (entry.css_class.has_prefix("status-")) {
					var status_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 8) {
						hexpand = true
					};
					status_box.append(new Gtk.Box(Gtk.Orientation.HORIZONTAL, 0) {
						css_classes = { "status-dot", entry.css_class },
						halign = Gtk.Align.START,
						valign = Gtk.Align.CENTER
					});
					status_box.append(new Gtk.Label(entry.val) {
						xalign = 0,
						yalign = 0,
						hexpand = true,
						wrap = true,
						wrap_mode = Pango.WrapMode.WORD_CHAR,
						selectable = true,
						css_classes = { "vertical-list-value" }
					});
					if (entry.tooltip != "") {
						status_box.tooltip_text = entry.tooltip;
					}
					row.append(status_box);
				}
				if (!entry.css_class.has_prefix("status-")) {
					var val_label = new Gtk.Label(entry.val) {
						xalign = 0,
						yalign = 0,
						hexpand = true,
						wrap = true,
						wrap_mode = Pango.WrapMode.WORD_CHAR,
						selectable = true,
						valign = Gtk.Align.START,
						css_classes = { "vertical-list-value" }
					};
					if (entry.css_class != "") {
						val_label.add_css_class(entry.css_class);
					}
					if (entry.tooltip != "") {
						val_label.tooltip_text = entry.tooltip;
					}
					row.append(val_label);
				}
				section.append(row);
			}
			this.list.append(section);
		}
	}
}
