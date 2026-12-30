/*
 * Copyright (C) 2026 Alan Knowles <alan@roojs.com>
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 3 of the License, or (at your option) any later version.
 */

namespace Argus.Controller
{
	/**
	 * Mirrors tree filing in {@link Store.SystemInfo.load}.
	 * Returns root agent ids and parent id to child agent ids.
	 */
	private static void file_tree_ids(
		Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo> listed,
		out Gee.ArrayList<int> root_ids,
		out Gee.HashMap<int, Gee.ArrayList<int>> child_ids
	) {
		root_ids = new Gee.ArrayList<int>();
		child_ids = new Gee.HashMap<int, Gee.ArrayList<int>>();
		var seen = new Gee.HashMap<int, bool>();
		var guests = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
		var fresh = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
		foreach (var row in listed) {
			if (row.agent_id == 0) {
				continue;
			}
			var id = (int) row.agent_id;
			seen.set(id, true);
			if (row.parent_id != 0) {
				guests.add(row);
				continue;
			}
			fresh.add(row);
		}
		foreach (var row in guests) {
			var id = (int) row.agent_id;
			var parent = (int) row.parent_id;
			if (!seen.has_key(parent)) {
				parent = 0;
			}
			if (parent == 0) {
				root_ids.add(id);
				continue;
			}
			if (!child_ids.has_key(parent)) {
				child_ids.set(parent, new Gee.ArrayList<int>());
			}
			child_ids.get(parent).add(id);
		}
		foreach (var row in fresh) {
			root_ids.add((int) row.agent_id);
		}
	}

	private static int main()
	{
		Argus.Shared.OSQuery.SystemInfo.rpc_register();

		var row = new Argus.Shared.OSQuery.SystemInfo() {
			agent_id = 1,
			computer_name = "office",
			hostname = "office.example"
		};
		if (row.view_computer_name != "office") {
			GLib.printerr("fail: view_computer_name should prefer computer_name\n");
			return 1;
		}
		row.computer_name = "";
		if (row.view_computer_name != "office.example") {
			GLib.printerr("fail: view_computer_name should fall back to hostname\n");
			return 1;
		}
		row.hostname = "";
		row.local_hostname = "local";
		if (row.view_computer_name != "local") {
			GLib.printerr("fail: view_computer_name should fall back to local_hostname\n");
			return 1;
		}
		row.pkgs_status = 1;
		var pkgs_pspec = row.get_class().find_property("pkgs-status");
		if (pkgs_pspec == null || pkgs_pspec.value_type != GLib.Type.INT) {
			GLib.printerr("fail: pkgs-status property missing\n");
			return 1;
		}
		var pkgs_val = GLib.Value(GLib.Type.INT);
		((GLib.Object) row).get_property(pkgs_pspec.name, ref pkgs_val);
		if (pkgs_val.get_int() != 1) {
			GLib.printerr("fail: pkgs-status get_property\n");
			return 1;
		}

		Gee.ArrayList<int> roots;
		Gee.HashMap<int, Gee.ArrayList<int>> children;
		var current = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
		current.add(new Argus.Shared.OSQuery.SystemInfo() {
			agent_id = 1,
			parent_id = 0,
			computer_name = "Host"
		});
		current.add(new Argus.Shared.OSQuery.SystemInfo() {
			agent_id = 2,
			parent_id = 1,
			computer_name = "web"
		});
		file_tree_ids(current, out roots, out children);
		if (!children.has_key(1) || children.get(1).get(0) != 2) {
			GLib.printerr("fail: current-server list filing broken\n");
			return 1;
		}

		GLib.print("ok system-info-tree\n");
		return 0;
	}
}