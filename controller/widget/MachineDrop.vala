/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller.Widget
{
	/**
	 * Machine picker for a Monitoring tab.
	 *
	 * The first row is ''All''. Later rows come from
	 * {@link Argus.Controller.Store.SystemInfo}. An LXC guest shows
	 * the parent host, the jigsaw, then the container name.
	 *
	 * == Example ==
	 *
	 * {{{
	 * var drop = new Argus.Controller.Widget.MachineDrop(window.app, toasts);
	 * drop.fill.begin();
	 * }}}
	 */
	public class MachineDrop : Gtk.Box
	{
		private Argus.Controller.Store.SystemInfo store;
		private Adw.ToastOverlay toasts;
		private GLib.ListStore machines;
		private Gtk.DropDown drop;

		/**
		 * Chosen machine. Zero is ''All''.
		 */
		public int agent_id { get; private set; default = 0; }

		/**
		 * Selected row on the inner drop-down. Zero is ''All''.
		 */
		public uint selected {
			get { return this.drop.selected; }
			set { this.drop.selected = value; }
		}

		/**
		 * Build the picker with ''All'' selected.
		 *
		 * @param app controller process
		 * @param toasts where a list failure appears
		 */
		public MachineDrop(Argus.Controller.Application app, Adw.ToastOverlay toasts)
		{
			Object(orientation: Gtk.Orientation.HORIZONTAL, spacing: 0);
			this.machines = new GLib.ListStore(typeof(Argus.Shared.OSQuery.SystemInfo));
			this.machines.append(new Argus.Shared.OSQuery.SystemInfo() {
				computer_name = "All"
			});
			this.drop = new Gtk.DropDown(this.machines, null);
			this.drop.hexpand = true;
			this.store = new Argus.Controller.Store.SystemInfo(app);
			this.toasts = toasts;
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
			var factory = new Gtk.SignalListItemFactory();
			factory.setup.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 4);
				box.append(new Gtk.Label("") {
					xalign = 0
				});
				box.append(new Gtk.Image() {
					pixel_size = 16,
					visible = false
				});
				box.append(new Gtk.Label("") {
					xalign = 0,
					hexpand = true,
					ellipsize = Pango.EllipsizeMode.END
				});
				item.child = box;
			});
			factory.bind.connect((obj) => {
				var item = (Gtk.ListItem) obj;
				var machine = (Argus.Shared.OSQuery.SystemInfo) item.item;
				var box = (Gtk.Box) item.child;
				var host_label = (Gtk.Label) box.get_first_child();
				var kind_icon = (Gtk.Image) host_label.get_next_sibling();
				var name_label = (Gtk.Label) kind_icon.get_next_sibling();
				host_label.label = "";
				host_label.visible = false;
				kind_icon.icon_name = null;
				kind_icon.visible = false;
				name_label.label = machine.view_computer_name;
				if (machine.agent_id == 0) {
					name_label.label = "All";
					return;
				}
				if (machine.parent_id == 0) {
					return;
				}
				host_label.label = machine.host;
				host_label.visible = machine.host != "";
#if ANDROID
				kind_icon.icon_name = "application-x-addon-symbolic";
#else
				kind_icon.icon_name = "application-x-addon";
#endif
				kind_icon.visible = true;
			});
			this.drop.factory = factory;
			this.drop.list_factory = factory;
			this.drop.notify["selected"].connect(() => {
				if (this.drop.selected == 0) {
					this.agent_id = 0;
					return;
				}
				var machine = (Argus.Shared.OSQuery.SystemInfo) this.machines.get_item(this.drop.selected);
				this.agent_id = (int) machine.agent_id;
			});
			this.append(this.drop);
		}

		/**
		 * Reload the machine list and keep the current choice when it is still there.
		 */
		public async void fill()
		{
			var keep = this.agent_id;
			yield this.store.load();
			this.machines.remove_all();
			this.machines.append(new Argus.Shared.OSQuery.SystemInfo() {
				computer_name = "All"
			});
			foreach (var row in this.store.items) {
				if (row.agent_id < 1 || row.deleted_dt != 0) {
					continue;
				}
				this.machines.append(row);
			}
			this.drop.selected = 0;
			this.agent_id = 0;
			if (keep < 1) {
				return;
			}
			for (var i = 1; i < this.machines.get_n_items(); i++) {
				var machine = (Argus.Shared.OSQuery.SystemInfo) this.machines.get_item(i);
				if ((int) machine.agent_id != keep) {
					continue;
				}
				this.drop.selected = i;
				this.agent_id = keep;
				return;
			}
		}
	}
}
