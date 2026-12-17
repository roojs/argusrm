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
	 * Mirrors the Agent.list patch in
	 * {@link Store.SystemInfo.delete_me_when_no_server_older_than_0_1_152}.
	 */
	private static void patch_listed_from_agents(
		Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo> listed,
		Gee.ArrayList<Argus.Shared.Agent> agents
	) {
		var by_agent = new Gee.HashMap<int, Argus.Shared.Agent>();
		foreach (var agent in agents) {
			by_agent.set((int) agent.id, agent);
		}
		var by_id = new Gee.HashMap<int, Argus.Shared.OSQuery.SystemInfo>();
		foreach (var row in listed) {
			if (row.agent_id != 0) {
				by_id.set((int) row.agent_id, row);
			}
		}
		foreach (var row in listed) {
			var id = (int) row.agent_id;
			if (!by_agent.has_key(id)) {
				continue;
			}
			var agent = by_agent.get(id);
			row.parent_id = agent.parent_id;
			if (row.parent_id != 0) {
				row.kind = "LXC";
			} else if (row.kind == "") {
				var vendor = row.hardware_vendor.casefold();
				var model = row.hardware_model.casefold();
				if (vendor == "qemu" || vendor == "bochs" || vendor == "innotek" ||
					vendor == "oracle" || vendor == "vmware" || vendor == "xen" ||
					model == "qemu" || model == "bochs" || model == "innotek" ||
					model == "oracle" || model == "vmware" || model == "xen" ||
					model == "virtual machine") {
					row.kind = "virtual machine";
				}
			}
			var parent_id = (int) row.parent_id;
			if (parent_id != 0 && by_id.has_key(parent_id)) {
				var parent = by_id.get(parent_id);
				row.host = parent.computer_name != "" ? parent.computer_name :
					parent.hostname;
			}
		}
	}

	/**
	 * Mirrors tree filing in {@link Store.SystemInfo.load} / delete_me.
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

		var listed = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
		listed.add(new Argus.Shared.OSQuery.SystemInfo() {
			agent_id = 1,
			hostname = "host",
			computer_name = "Host"
		});
		listed.add(new Argus.Shared.OSQuery.SystemInfo() {
			agent_id = 2,
			hostname = "web",
			computer_name = "web"
		});
		var agents = new Gee.ArrayList<Argus.Shared.Agent>();
		agents.add(new Argus.Shared.Agent() { id = 1, parent_id = 0 });
		agents.add(new Argus.Shared.Agent() { id = 2, parent_id = 1 });

		foreach (var guest in listed) {
			if (guest.parent_id != 0) {
				GLib.printerr("fail: fixture should mimic old SystemInfo.list (parent_id 0)\n");
				return 1;
			}
		}
		patch_listed_from_agents(listed, agents);
		if (listed.get(1).parent_id != 1 || listed.get(1).kind != "LXC") {
			GLib.printerr("fail: patch_listed_from_agents did not set child parent/kind\n");
			return 1;
		}
		if (listed.get(1).host != "Host") {
			GLib.printerr("fail: patch_listed_from_agents host expected Host, got '%s'\n",
				listed.get(1).host);
			return 1;
		}

		Gee.ArrayList<int> roots;
		Gee.HashMap<int, Gee.ArrayList<int>> children;
		file_tree_ids(listed, out roots, out children);
		if (!children.has_key(1) || children.get(1).size != 1 ||
			children.get(1).get(0) != 2) {
			GLib.printerr("fail: file_tree_ids expected parent 1 to have child 2\n");
			return 1;
		}
		if (!roots.contains(1)) {
			GLib.printerr("fail: file_tree_ids expected root id 1\n");
			return 1;
		}
		if (roots.contains(2)) {
			GLib.printerr("fail: file_tree_ids child should not be a root\n");
			return 1;
		}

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