# The asset list does not show which machine an LXC container or a virtual machine runs on

**Status:** ⏳

### User decisions required

- 💩 Approve the analysis table. LXC is `/dev/.lxc-boot-id`. The parent key from this capture is the bridge MAC, and that MAC is the stock `lxc-net` value, so it does not name one host. KVM/QEMU is DMI plus the qemu uuid. lxcfs mounts are not the test.
- 💩 LXC parent. Keep the bridge MAC anyway, or leave Host blank. `00:16:3e:00:00:00` is `LXC_BRIDGE_MAC` on every stock `lxcbr0`.
- 💩 Say if any test asset is VirtualBox, VMware, Hyper-V, or Xen. Those rows have a DMI kind and no parent key yet.
- 💩 Container display name on Assets. Agent / Controller registration can use that name, or keep the hostname it shows today.
- 💩 Say if "active host" means the parent row is in the Machines list. The phase 4 code uses that reading.

### User reported

- 🔷 Some assets registered on the test environment are LXC containers and some are virtual machines.
- 🔷 The asset list should show which machine each of those is attached to.
- 🔷 Work that out from osquery or from other information those machines already expose.
- 🔷 Running `lxc-ls` is a last resort and is not preferred.
- 🔷 This machine does not have any LXC containers, so it is not useful test data for that.
- 🔷 One theory for the LXC host is the container NIC MAC.
- 🔷 That MAC is obtainable on the point-to-point interface, and it matches a MAC on the host.
- 🔷 `/dev/.lxc-boot-id` flags that the machine is a container.
- 🔷 When it is a container, look up the point-to-point MAC addresses on its network interfaces.
- 🔷 A container may have a few of those interfaces.
- 🔷 They normally appear as Ethernet, not as VPNs.
- 🔷 Only the Ethernet interfaces are queried.
- 🔷 A container needs a display name and an icon.
- 🔷 Those show on Assets, and possibly on Agents.
- 🔷 An expander on Assets, and possibly on Agents, could collapse the containers under the host.
- 🔷 Prefer the MAC address plan.
- 🔷 The lxcfs plan is too clunky.
- 🔷 Prefer a table or a section for how each virtual environment is detected and how it maps to a parent.
- 🔷 On the grids, Kind is an icon.
- 🔷 A host has no icon.
- 🔷 LXC and a virtual machine both use the `application-x-addon` icon.
- 🔷 On this desktop, `lxcbr0` is Ethernet `00:16:3e:00:00:00` at `10.0.3.1`.
- 🔷 Inside `ocsinventory`, arp for `10.0.3.1` was empty until a ping, then `eth0` showed that same MAC.
- 🔷 Do not add a bridge class. Enrich the interface rows the agent already posts from osquery.
- 🔷 Store the parenting on the agent list.
- 🔷 When the interface data arrives, run the parenting check.
- 🔷 Always run it at the end of loading all interfaces.
- 🔷 For a container, see whether the parent interface is already stored somewhere.
- 🔷 For a parent, see whether any interfaces point at it.
- 🔷 The server works out parent and child when it receives the interface information.
- 🔷 SystemInfo should take LXC from the stored parent and child, not from the interface row.
- 🔷 The parent check is a lookup for that MAC in the interface table.
- 🔷 Do not loop through this agent's interfaces. It is a joined lookup.
- 🔷 One lookup, one fetch, one apply.
- 🔷 Fetch the interface that says whether this agent is a host or a container, look up the row that matches it, then fetch the agent and update it if necessary.
- 🔷 Do not alias the initial interface.
- 🔷 Do not hardcode the interface name.
- 🔷 The update changes the parent and child. The agent that just arrived can be the parent.
- 🔷 The call is `fix_parent`, not a parent taken from the interfaces.
- 🔷 The first select is this agent's interfaces where `gateway_mac` is not empty. That agent is a container. Otherwise it is a parent.
- 🔷 A container then searches interfaces where `mac` equals that gateway MAC.
- 🔷 No match returns. The match is one interface, and that first row is the parent.
- 🔷 Do not add a helper to write `parent_id`. `fix_parent` fetches the agent and updates it.
- 🔷 Use the agent update. Do not run an update statement.
- 🔷 If `parent_id` is already that agent, return. Do not set it and do not update.
- 🔷 Do not run a second select on the same query object.
- 🔷 The last select finds the children of this agent.
- 🔷 Phases 1 and 2 are good to go.
- 🔷 The RPC change has to keep working when the server and the agent are updated out of sync.
- 🔷 Controller and server compatibility is not the worry. Agent and server compatibility is.
- 🔷 The interface snapshot is posted by the agent interface-addresses row. It is not a query string returned from the shared table.
- 🔷 Get the agent from the request and call `fix_parent` on that row.
- 🔷 Machines is a collapsed tree. The first column is the tree. Expanding a host shows its containers.
- 🔷 Do not walk the filtered list on each expand. Keep a map of those child lists and look it up.
- 🔷 Cast the agent ids to `int`. An `int64` hash key does not work.
- 🔷 The machine store keeps the id-to-row map, and the child lists. `load` fills them when it sets `items`.
- 🔷 The first pass keeps the rows that have a parent. The second pass walks that list.
- 🔷 A later list reply does not clear the tree. The row already shown stays. A new id is appended. An id that left stays in its list with `deleted_dt` set, and the tree hides it.
- 🔷 A container with no active host is not collapsible.
- 🔷 Leave the QEMU parent for now.
- 🔷 Kind on Machines is an icon. LXC and a virtual machine use `application-x-addon`.
- 🔷 Machines does not get a Host column.

### Success scenario

- An LXC row's parent is the registered machine that runs that container.
- A virtual machine's parent is the registered machine whose qemu process has that guest uuid.
- An LXC row and a virtual machine row show `application-x-addon`. A computer shows no icon.
- Machines has no Host column.
- The host stays blank when that machine has no agent.
- A computer has a blank host.
- The qemu command line is not stored.
- No agent runs `lxc-ls`.

### Current behavior

- What you said
  - Registered test assets include LXC containers and virtual machines.
  - The list does not say which machine they are attached to.
  - This machine has no LXC containers and is not useful test data for that.
  - The container NIC MAC on the point-to-point interface may match a MAC on the host.
  - `/dev/.lxc-boot-id` would flag a container, and only then would those MACs be queried.
  - The interfaces normally appear as Ethernet. VPNs are skipped.
  - A container still needs a display name, an icon, and a decision on an expander on Assets and possibly Agents.
  - Prefer the MAC address plan. The lxcfs plan is too clunky.
  - The plan should be a table of how each virtual environment is detected and how it maps to a parent.
  - On the grids, Kind is an icon. A host has no icon.
  - LXC and a virtual machine both use `application-x-addon`.
  - On this desktop, `lxcbr0` is Ethernet `00:16:3e:00:00:00` at `10.0.3.1`.
  - Inside `ocsinventory`, arp for `10.0.3.1` was empty until a ping, then `eth0` showed that same MAC.
  - Do not add a bridge class. Enrich the interface rows the agent already posts from osquery.
- Observable outcome
  - The Machines grid has no kind column and no host column.
  - On `sg4`, `/proc/sys/kernel/random/boot_id` is `7016294e-98a4-4995-95ac-0bcd3d51b283`.
  - Inside LXC `wordpress-sg4`, the same file is `242416bf-209b-4336-8087-5f559d8ae62e`.
  - The container kernel is `6.12.107+deb13-amd64`. The ids still differ.

### Codebase observed behavior

- [`controller/tab/Assets.vala`](../../controller/tab/Assets.vala) puts [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) on the Machines half of Assets.
- [`controller/resources/columns/system_info.csv`](../../controller/resources/columns/system_info.csv) is that grid. Hostname, hardware vendor, and hardware model are columns. Nothing there is a parent machine.
- [`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala) stores the osquery `system_info` row, including `uuid`, `hardware_vendor`, and `hardware_model`. `SystemInfo.list` with `join` true adds the operating system and logged-in users. It does not add a host.
- [`agent/OSQuery/Execute.vala`](../../agent/OSQuery/Execute.vala) `send_startup` posts `system_info`, `cpu_info`, `uptime`, `mounts`, `interface_addresses`, and `os_version`. It does not post processes, routes, or a boot id.
- [`shared/OSQuery/Mounts.vala`](../../shared/OSQuery/Mounts.vala) stores `device`, `path`, and `type` for every mount.
- [`shared/OSQuery/InterfaceAddresses.vala`](../../shared/OSQuery/InterfaceAddresses.vala) stores `address`, `mask`, `broadcast`, `point_to_point`, and `type`.
  - `point_to_point` is the peer address osquery returns for that row.
  - The MAC is absent from this table.
- [`agent/OSQuery/Execute.vala`](../../agent/OSQuery/Execute.vala) does not post `interface_details`. That osquery table is the one with `mac` and `type`.
- [`controller/tab/Register/Current.vala`](../../controller/tab/Register/Current.vala) is the Current list on Agent / Controller registration.
  - [`shared/Agent.vala`](../../shared/Agent.vala) `display_kind` is `Controller` or `Agent`.
  - [`controller/resources/columns/agent.csv`](../../controller/resources/columns/agent.csv) shows that kind. There is no container kind.
- [`controller/store/ColumnSchema.vala`](../../controller/store/ColumnSchema.vala) format `expander` is a section on the machine General page. The Machines grid has no parent row that collapses children.
- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) format `kind` is a 16px image.
  - [`controller/resources/columns/programs.csv`](../../controller/resources/columns/programs.csv) uses it for Type.
  - The image reads `source`. Application is `video-display-symbolic`. Service is `network-wireless-symbolic`.
  - That format is the programs list. A machine kind cannot reuse it.
- [`packaging/systemd/argusrm-agent.service`](../../packaging/systemd/argusrm-agent.service) has no `User=`. The service runs as root, so the agent's osquery can read DMI and every process command line.

### Debugging

#### Current debug output

- Source: `osqueryi` 5.24.0 on this workstation, 2026-12-15, not as root. This is not a dump of the registered asset rows.
  - No osquery column is named `boot_id`. `kernel_info` is `version`, `arguments`, `path`, and `device`.
  - `processes` has `cgroup_path` and `cmdline`. `process_namespaces` has the namespace ids as text.

```
CREATE TABLE kernel_info(`version` TEXT, `arguments` TEXT, `path` TEXT, `device` TEXT);
```

  - Takeaway: the boot id has to be read from a file. osquery will not return it.

- Source: same workstation, `/proc` and a mounts query.
  - Pid 1 cgroup is `0::/init.scope`. osquery reports `/init.scope`.
  - `/run/systemd/container` is absent.
  - Boot id file is world-readable. Value `85b07408-bafb-4c10-bfeb-4b51b4a12041`.
  - The only `lxcfs` mount is the host daemon, not a container's `/proc`.

```
{"device":"lxcfs","path":"/var/lib/lxcfs","type":"fuse.lxcfs"}
```

  - Takeaway: this machine has no LXC containers. `lxcfs` on `/var/lib/lxcfs` is only the daemon mount. Kind must not treat that path as a container.

- Source: same workstation, `processes` filtered by process name. No container was running.
  - `lxcfs`, `lxc-monitord`, and `lxc-net` were processes here. They are not containers.
  - Names under `/var/lib/lxc` (`alan-container`, `opensuse-container`) are not guests. Ignore them.
  - One libvirt guest is `qemu-system-x86`. Its cgroup path names the guest. Its command line carries `-name`, `-uuid`, and `mac`.
  - The same command line also points at a libvirt secret file. The excerpt below is only the identity fields.
  - A second `qemu-system-x86` is the Android emulator (`-avd Medium_Phone`) and has no `-uuid`.
  - Unprivileged osquery left `hardware_vendor` empty and left pid 1's namespace ids empty. The same process's own namespace ids were numeric and matched `readlink` of `/proc/self/ns/uts`.

```
cgroup_path=/machine.slice/machine-qemu\x2d2\x2dubuntu26.04.scope/libvirt/emulator
-name guest=ubuntu26.04
-uuid c9d27297-ddaf-45d7-852f-873ca4f6fb0b
mac=52:54:00:00:1f:86
```

  - Takeaway: the KVM sample is only a virtual machine. Nothing here shows an LXC guest sharing a boot id with a computer. The qemu command line should not be kept.

- Source: same workstation, default route.
  - Destination `0.0.0.0` on `wlp0s20f3` has gateway `192.168.0.251`.

  - Takeaway: the default gateway is the LAN router. Pairing on it would attach ordinary computers to the router, and it would do the same for a bridged virtual machine.

- Source: `ifconfig lxcbr0` on `alan-office-desktop`, then `arp` and `ping` as root on `ocsinventory`, 2026-12-15.

```
lxcbr0: flags=4099<UP,BROADCAST,MULTICAST>  mtu 1500
        inet 10.0.3.1  netmask 255.255.255.0  broadcast 10.0.3.255
        inet6 fc42:5009:ba4b:5ab0::1  prefixlen 64  scopeid 0x0<global>
        ether 00:16:3e:00:00:00  txqueuelen 1000  (Ethernet)

arp: in 0 entries no match found.

? (10.0.3.1) at 00:16:3e:00:00:00 [ether] on eth0

10.0.3.1                 ether   00:16:3e:00:00:00   C                     eth0
```

  - Takeaway: after the ping, the container's Ethernet ARP entry for the bridge is the host `lxcbr0` MAC. It was empty before the ping. The container's own NIC MAC is not in this capture.

- Source: `/usr/libexec/lxc/lxc-net` and `/etc/default/lxc-net` on this desktop.
  - The script default is `LXC_BRIDGE_MAC="00:16:3e:00:00:00"`, `LXC_ADDR="10.0.3.1"`, and `LXC_IPV6_ADDR="fc42:5009:ba4b:5ab0::1"`.
  - `/etc/default/lxc-net` sets the bridge name and `10.0.3.1`. It does not set a MAC.

  - Takeaway: this desktop's `lxcbr0` is the stock bridge. That MAC is the same on every stock `lxcbr0`. Matching it does not name one host.
  - `start` creates the bridge when it is missing, then `_ifup` runs `ip link set dev lxcbr0 address $LXC_BRIDGE_MAC` before `ip link set up`. `stop` brings the link down and deletes the bridge only when nothing is attached. The next start sets the same MAC again. This desktop does not override `LXC_BRIDGE_MAC`.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### Analysis — kind and parent

- The parent is another registered asset. Kind is still filled when that asset is missing.
- `lxc-ls` is not used.
- Test `/dev/.lxc-boot-id` first. Then test DMI. Anything else is a computer.

| Environment | Kind | Detect | Parent |
| --- | --- | --- | --- |
| Computer | Computer | No `/dev/.lxc-boot-id`, and DMI is not a row below | Blank |
| LXC | LXC | `/dev/.lxc-boot-id` exists | ARP on the container Ethernet interface for the bridge address matches `lxcbr0`. Stock `lxc-net` sets that MAC to `00:16:3e:00:00:00` on every bridge, so it does not name one host. |
| KVM / QEMU | Virtual machine | `hardware_vendor` or `hardware_model` is QEMU or Bochs | `system_info.uuid` matches qemu `-uuid` on the host |
| VirtualBox | Virtual machine | `hardware_vendor` or `hardware_model` is innotek or Oracle | No parent key yet |
| VMware | Virtual machine | `hardware_vendor` or `hardware_model` is VMware | No parent key yet |
| Hyper-V | Virtual machine | `hardware_vendor` or `hardware_model` is `Virtual Machine` | No parent key yet |
| Xen | Virtual machine | `hardware_vendor` or `hardware_model` is Xen | No parent key yet |

- The Kind cell is that icon. A computer shows no icon. Machines has no Host column.
- An LXC guest that also shows the host's QEMU DMI stays LXC. The boot-id file wins.
- One matching host fills Host. Two hosts with the same key leave Host blank.
- The LXC ARP read runs only when the boot-id file is present.
- The MAC in the `ocsinventory` capture is the bridge, learned on `eth0`. It is not the container NIC's own address, and it is not `point_to_point`.
- `interface_addresses.point_to_point` is the peer address. The bridge MAC is the ARP entry. The host side is `interface_details.mac` on `lxcbr0`.

#### Phase 1 — Kind icon on the Machines grid

- `SystemInfo.list` with `join` true returns `kind` and `host`. They are derived. They are not stored on `system_info`.
- DMI in the analysis table yields `virtual machine`. Anything else yields an empty kind, so the icon cell is blank.
- LXC still waits for Phase 2. A guest that also shows QEMU DMI stays `virtual machine` until that flag arrives.
- `host` stays on the row. Machines has no Host column.
- LXC and a virtual machine both use `application-x-addon`. A computer leaves the image empty. The tooltip is the kind string.
- The reply change is recorded in the same change. 0.1.152 is still unreleased. A controller built before this change has to be rebuilt with the server.

##### `controller/resources/columns/system_info.csv`

After the header line, before `Pkgs`.

#### Add

```
Kind,kind,ON,48,machine-kind,ON
```

##### `shared/OSQuery/SystemInfo.vala`

`list` with `join` true. The two values sit on the row beside `logged_in_users`.

#### Remove

```vala
						), '') as logged_in_users
					FROM 
```

#### Replace with

```vala
						), '') as logged_in_users,
						CASE
							WHEN LOWER(system_info.hardware_vendor) IN
								('qemu', 'bochs', 'innotek', 'oracle', 'vmware', 'xen')
							OR LOWER(system_info.hardware_model) IN
								('qemu', 'bochs', 'innotek', 'oracle', 'vmware', 'xen',
								'virtual machine')
							THEN 'virtual machine'
							ELSE ''
						END as kind,
						'' as host
					FROM 
```

#### Add

```vala
		/**
		 * LXC, virtual machine, or empty for a computer.
		 *
		 * Not stored on ''system_info''. The Machines grid draws
		 * an icon. Empty draws nothing.
		 */
		public string kind { get; set; default = ""; }

		/**
		 * Computer name of the machine this guest runs on.
		 *
		 * Read from ''agent.parent_id''. Empty when that parent
		 * is 0. Not stored on ''system_info''. The cell is text
		 * and has no icon.
		 */
		public string host { get; set; default = ""; }
```

Place both properties after `logged_in_users`.

##### `docs/rpc-commands.md`

On `SystemInfo.list`, after the `logged-in-users` bullets.

#### Add

```markdown
- With `join` true, the row also carries `kind` and `host`. They are not columns of `system_info`.
- `kind` is `LXC`, `virtual machine`, or empty. Empty is a computer. The Machines grid draws an icon for `LXC` and `virtual machine` and leaves a computer blank.
- `host` is the computer name of the parent machine. It is empty when that machine has no agent, or more than one machine has the same bridge MAC. The cell is text.
```

##### `docs/rpc-upgrades.md`

Under `### Changes`, before the `ProgramMatrix.matrix` entry.

#### Add

```markdown
#### `OSQuery.sync` `InterfaceAddresses` — 0.1.152

The agent posts `mac`, `gateway_mac`, and `lxc` on each `interface_addresses` row. A missing property stays at its default, so an agent older than 0.1.152 still syncs. The new server leaves `gateway_mac` empty, and `fix_parent` does not store a parent from that snapshot. A virtual-machine kind still comes from DMI already stored.

A server older than 0.1.152 does not know those properties. Bin decode throws `unknown bin property` and the interface snapshot fails. Hello still accepts the agent: the version compare there is major.minor, and 0.1.152 is the same minor as 0.1.151. The agent reads the server version from that hello. When it is older than 0.1.152 at patch depth, the interface post stays `SELECT *` and the three columns are not on the wire.

`SystemInfo.list` and `Agent.list` gain `kind`, `host`, and `parent_id` for the controller. Controllers move with the server. Agents do not call those lists.
```

#### Phase 2 — LXC flag on the interface rows, parent on the agent

- No new class. The agent already posts `interface_addresses`. That query gains `mac`, `gateway_mac`, and `lxc`.
- The parent decision is still open. A fleet of stock `lxcbr0` bridges shares one MAC. This code takes the first matching interface.
- `/dev/.lxc-boot-id` sets `lxc` to 1 on that agent's interface rows. The file text is not stored. The other agents post `lxc` 0.
- Every agent posts `interface_details.mac` on each address row. The host side is the row whose `mac` equals a container's `gateway_mac`. The interface name is not part of the match. On this desktop that row happens to be `lxcbr0`.
- A container also posts `gateway_mac`, the ARP MAC of the IPv4 default gateway, and only when `interface_details.type` is 1. That is the bridge address learned on `eth0` in the `ocsinventory` capture. Loopback and tunnel interfaces fail that type test, so `gateway_mac` stays empty there.
- Parenting is `agent.parent_id`. The server writes it when an `interface_addresses` snapshot has been stored. The Machines list reads that column for Host and for the LXC icon. It does not read `interface_addresses` again.
- The check always runs at the end of that snapshot. The first select is this agent's interfaces where `gateway_mac` is not empty. Rows mean it is a container. No rows mean it is a parent.
- A container's second select is interfaces where `mac` equals that `gateway_mac`. No row returns. The first row is the parent.
- A parent selects interfaces where `gateway_mac` is one of this agent's MAC addresses. Those agents are the children. A child whose `parent_id` is already this agent is left as it is.
- No matching interface leaves `parent_id` unchanged. Kind stays empty until a parent is stored.
- An empty ARP table still posts `lxc` 1, and the lookup finds nobody, so `parent_id` stays 0. The icon waits until a later sync sees the neighbor. The `ocsinventory` arp table was empty until the ping.
- An older agent posts `interface_addresses` without the new columns. They stay empty, and `fix_parent` does not store a parent from that snapshot.
- A newer agent posts those columns only when the server hello is 0.1.152 or newer at patch depth. An older server keeps the `SELECT *` snapshot.

##### `shared/OSQuery/InterfaceAddresses.vala`

`type` stays the property `ctype`. New columns are added for an existing database and included for a new one.

#### Remove

```vala
					point_to_point TEXT NOT NULL DEFAULT '',
					type           TEXT NOT NULL DEFAULT ''
				);
				""");
			Argus.Shared.init_db_audit(db, "interface_addresses");
```

#### Replace with

```vala
					point_to_point TEXT NOT NULL DEFAULT '',
					type           TEXT NOT NULL DEFAULT '',
					mac            TEXT NOT NULL DEFAULT '',
					gateway_mac    TEXT NOT NULL DEFAULT '',
					lxc            INTEGER NOT NULL DEFAULT 0
				);
				""");
			Argus.Shared.init_db_audit(db, "interface_addresses");
			db.exec("ALTER TABLE interface_addresses ADD COLUMN mac TEXT NOT NULL DEFAULT '';");
			db.exec("ALTER TABLE interface_addresses ADD COLUMN gateway_mac TEXT NOT NULL DEFAULT '';");
			db.exec("ALTER TABLE interface_addresses ADD COLUMN lxc INTEGER NOT NULL DEFAULT 0;");
```

#### Remove

```vala
		public string point_to_point { get; set; default = ""; }
		public string ctype { get; set; default = ""; }
```

#### Replace with

```vala
		public string point_to_point { get; set; default = ""; }
		public string ctype { get; set; default = ""; }

		/**
		 * MAC of this interface, from ''interface_details''.
		 */
		public string mac { get; set; default = ""; }

		/**
		 * ARP MAC of the IPv4 default gateway on this interface.
		 *
		 * Set on a container, and only for an Ethernet interface.
		 * Empty on a host and on any other interface.
		 */
		public string gateway_mac { get; set; default = ""; }

		/**
		 * 1 when ''/dev/.lxc-boot-id'' exists on the agent that
		 * posted this row.
		 */
		public int lxc { get; set; default = 0; }
```

##### `docs/rpc-commands.md`

On `InterfaceAddresses.list`.

#### Add

```markdown
- Each row also carries `mac`, `gateway_mac`, and `lxc`. An older agent omits them and they stay empty. `mac` is `interface_details.mac`. `gateway_mac` is the container's Ethernet default-gateway ARP MAC. `lxc` is 1 when `/dev/.lxc-boot-id` exists.
```

On `Agent.list`, after the `version` bullet.

#### Add

```markdown
- `parent_id` is the agent id of the machine this guest runs on. `0` means this row is not a guest, the parent has no agent, or more than one machine shares the bridge MAC. The server writes it when interface rows arrive. It is not sent by the agent.
```

##### `agent/OSQuery/Execute.vala`

`sync_table` stays `SELECT *`. Linux startup calls `InterfaceAddresses.send`, the same way it calls `LoggedInUsers.send`. Windows startup keeps `sync_table`.

#### Remove

```vala
					this.sync_table("interface_addresses", "InterfaceAddresses") +
```

#### Replace with

```vala
#if LINUX
					new InterfaceAddresses().send(this.application) +
#else
					this.sync_table("interface_addresses", "InterfaceAddresses") +
#endif
```

##### `agent/OSQuery/InterfaceAddresses.vala`

Linux only. `send` posts `mac`, `gateway_mac`, and `lxc` when the server hello is 0.1.152 or newer. An older hello, or an empty hello, calls `sync_table`.

##### `agent/Connection.vala`

Hello already returns the server version. Keep it for the interface post.

#### Add

```vala
		/**
		 * Version from the accepted server hello.
		 *
		 * Empty until that hello succeeds. An interface
		 * snapshot stays ''SELECT *'' when this is older
		 * than 0.1.152.
		 */
		internal string server_version { get; private set; default = ""; }
```

Place that next to `client_newer`.

#### Remove

```vala
			var generation = this.attempt_generation;
			var newer = false;
			new GLib.Thread<int>("mgmt-hello", () => {
```

#### Replace with

```vala
			var generation = this.attempt_generation;
			var newer = false;
			var server_version = "";
			new GLib.Thread<int>("mgmt-hello", () => {
```

#### Remove

```vala
					var daemon = new OLLMrpc.Daemon();
					daemon.version = response.retval.get_string();
					var order = daemon.compare(Argus.VERSION, 2);
```

#### Replace with

```vala
					var daemon = new OLLMrpc.Daemon();
					daemon.version = response.retval.get_string();
					server_version = daemon.version;
					var order = daemon.compare(Argus.VERSION, 2);
```

#### Remove

```vala
					if (accepted) {
						this.enter_connected(opened, true);
						return false;
					}
```

#### Replace with

```vala
					if (accepted) {
						this.server_version = server_version;
						this.enter_connected(opened, true);
						return false;
					}
```

##### `shared/OSQuery/SystemInfo.vala`

The list reads `agent.parent_id`. It does not read `interface_addresses`. This replaces the Phase 1 `kind` and `host` expressions. A stored parent is LXC and wins over the DMI kind. `host` is that parent's computer name, or its hostname when the computer name is empty.

#### Remove

```vala
						CASE
							WHEN LOWER(system_info.hardware_vendor) IN
								('qemu', 'bochs', 'innotek', 'oracle', 'vmware', 'xen')
							OR LOWER(system_info.hardware_model) IN
								('qemu', 'bochs', 'innotek', 'oracle', 'vmware', 'xen',
								'virtual machine')
							THEN 'virtual machine'
							ELSE ''
						END as kind,
						'' as host
```

#### Replace with

```vala
						CASE
							WHEN agent.parent_id != 0 THEN 'LXC'
							WHEN LOWER(system_info.hardware_vendor) IN
								('qemu', 'bochs', 'innotek', 'oracle', 'vmware', 'xen')
							OR LOWER(system_info.hardware_model) IN
								('qemu', 'bochs', 'innotek', 'oracle', 'vmware', 'xen',
								'virtual machine')
							THEN 'virtual machine'
							ELSE ''
						END as kind,
						COALESCE((
							SELECT
								CASE
									WHEN computer_name != '' THEN computer_name
									ELSE hostname
								END
							FROM
								system_info
							WHERE
								agent_id = agent.parent_id
							LIMIT 1
						), '') as host
```

`agent.parent_id` is the joined agent row, so the name lookup does not need a second name for `system_info`.

#### Remove

```vala
					FROM 
						system_info
					LEFT JOIN 
						os_version
```

#### Replace with

```vala
					FROM 
						system_info
					LEFT JOIN
						agent
					ON
						agent.id = system_info.agent_id
					LEFT JOIN 
						os_version
```

##### `shared/Agent.vala`

`parent_id` is the agent that runs this guest. `0` means none.

#### Remove

```vala
		public string version { get; set; default = ""; }
		public bool is_controller { get; set; default = false; }
```

#### Replace with

```vala
		public string version { get; set; default = ""; }
		/**
		 * Agent id of the machine this guest runs on.
		 *
		 * ''0'' when this row is not a guest, the parent has no
		 * agent, or more than one machine shares the bridge MAC.
		 * The server writes it when interface rows arrive.
		 */
		public int64 parent_id { get; set; default = 0; }
		public bool is_controller { get; set; default = false; }
```

#### Remove

```vala
					last_connected INT64 NOT NULL DEFAULT 0,
					version       TEXT NOT NULL DEFAULT ''
```

#### Replace with

```vala
					last_connected INT64 NOT NULL DEFAULT 0,
					version       TEXT NOT NULL DEFAULT '',
					parent_id     INTEGER NOT NULL DEFAULT 0
```

#### Add

```vala
			db.db.exec("ALTER TABLE agent ADD COLUMN parent_id INTEGER NOT NULL DEFAULT 0;", null, out errmsg);
```

Place that `ALTER` after the `version` one.

##### `server/OSQuery.vala`

After a successful `InterfaceAddresses` sync, before the reply. A `gateway_mac` on this agent means it is a container, and the next select finds `mac` equal to that value. No `gateway_mac` means it is a parent, and the next select finds containers that point at this agent's MAC. The child agent is updated when `parent_id` would change.

#### Remove

```vala
			if (name == "OsVersion") {
				this.app.os_update.check.begin();
			}
```

#### Replace with

```vala
			if (name == "InterfaceAddresses") {
				Argus.Shared.Agent.user(request).fix_parent();
			}
			if (name == "OsVersion") {
				this.app.os_update.check.begin();
			}
```

#### Add

```vala
		/**
		 * Store which agent runs which guest.
		 *
		 * A ''gateway_mac'' means this agent is a container.
		 * Otherwise it is a parent. The child is the agent
		 * whose ''parent_id'' changes.
		 *
		 * @param agent_id the agent that just posted interfaces
		 */
		private void fix_parent(int64 agent_id)
		{
			var faces = new Gee.ArrayList<Argus.Shared.OSQuery.InterfaceAddresses>();
			var gateways = new SQ.Query<Argus.Shared.OSQuery.InterfaceAddresses>(
				this.app.db, "interface_addresses");
			var int_binds = new Gee.HashMap<string, int>();
			int_binds.set("agent_id", (int) agent_id);
			gateways.selectWhere("""
				WHERE
					agent_id = $agent_id
				AND
					deleted_dt = 0
				AND
					gateway_mac != ''
				""", int_binds, null, faces);
			var matched = new Gee.ArrayList<Argus.Shared.OSQuery.InterfaceAddresses>();
			if (faces.size > 0) {
				var text_binds = new Gee.HashMap<string, string>();
				text_binds.set("mac", faces.get(0).gateway_mac);
				var parents = new SQ.Query<Argus.Shared.OSQuery.InterfaceAddresses>(
					this.app.db, "interface_addresses");
				parents.selectWhere("""
					WHERE
						mac = $mac
					AND
						deleted_dt = 0
					AND
						agent_id != $agent_id
					AND
						agent_id IN (SELECT id FROM agent)
					LIMIT 1
					""", int_binds, text_binds, matched);
				if (matched.size < 1) {
					return;
				}
				var parent_id = matched.get(0).agent_id;
				var agents = new Gee.ArrayList<Argus.Shared.Agent>();
				var child_binds = new Gee.HashMap<string, int>();
				child_binds.set("id", (int) agent_id);
				Argus.Shared.Agent.query(this.app.db).selectWhere(
					"WHERE id = $id", child_binds, null, agents);
				if (agents.size != 1 || agents.get(0).parent_id == parent_id) {
					return;
				}
				agents.get(0).parent_id = parent_id;
				Argus.Shared.Agent.query(this.app.db).updateById(agents.get(0));
				return;
			}
			// This updates the children of this agent.
			var children = new SQ.Query<Argus.Shared.OSQuery.InterfaceAddresses>(
				this.app.db, "interface_addresses");
			children.selectWhere("""
				WHERE
					deleted_dt = 0
				AND
					gateway_mac != ''
				AND
					agent_id != $agent_id
				AND
					agent_id IN (SELECT id FROM agent)
				AND
					gateway_mac IN (
						SELECT
							mac
						FROM
							interface_addresses
						WHERE
							agent_id = $agent_id
						AND
							deleted_dt = 0
						AND
							mac != ''
					)
				""", int_binds, null, matched);
			foreach (var row in matched) {
				var agents = new Gee.ArrayList<Argus.Shared.Agent>();
				var child_binds = new Gee.HashMap<string, int>();
				child_binds.set("id", (int) row.agent_id);
				Argus.Shared.Agent.query(this.app.db).selectWhere(
					"WHERE id = $id", child_binds, null, agents);
				if (agents.size != 1 || agents.get(0).parent_id == agent_id) {
					continue;
				}
				agents.get(0).parent_id = agent_id;
				Argus.Shared.Agent.query(this.app.db).updateById(agents.get(0));
			}
		}
```

#### Phase 3 — KVM / QEMU parent from the qemu uuid

- 🔷 Left for now.
- The guest uuid is the `system_info.uuid` already stored. On Linux that is the SMBIOS product uuid. libvirt puts the same value in qemu's `-uuid`.
- The host agent runs one osquery:

```sql
SELECT pid, name, cgroup_path
FROM processes
WHERE
	name LIKE 'qemu-system-%'
OR
	name = 'kvm'
```

- Filter on `name`. A `cmdline` pattern of `lxc` also matches `osqueryi` itself, because the SQL text is that process's command line.
- For each pid, the agent reads that process's command line, keeps `-uuid`, the `guest=` name, and the NIC `mac`, and drops the rest.
- The observed libvirt command line includes a path to a secret file. That line is not posted and not stored.
- A qemu process with no `-uuid` is skipped. The Android emulator on this workstation is that case.
- The virtual machine's host is the registered asset that reported that uuid. Compare case-insensitively.
- When the guest uuid is empty, match `guest=` to `system_info.hostname` only if exactly one such guest exists on exactly one host.
- This query is not a standing process inventory. Startup is enough, plus a refresh when the host's process list of qemu names changes.

#### Phase 4 — Collapsed tree

- The grid has no tree. No `Gtk.TreeListModel` and no `Gtk.TreeExpander` anywhere in this repo. GTK 4 has both.
- Machines starts collapsed. The first column is the tree. Expanding a host shows its containers.
- A container whose `parent_id` matches a loaded row sits under that row and is not also at the top.
- A container whose parent is not in the loaded list is a top-level row. It has no expander.
- A row with no containers in the loaded list has no expander.
- Kind stays the icon. There is no Host column.
- The column sorter sorts each level. `Gtk.TreeListRowSorter` does that, and it only sorts `Gtk.TreeListRow`, so `passthrough` is false.
- No new class. `Store.SystemInfo` keeps `by_id` and `children`. Keys are `(int) agent_id`.
- `by_id` is the id-to-row map. `children` is the lists already built for each host. Expand looks up `children`.
- `load` assigns `items`. The first pass walks the reply. The second pass walks only the rows that have a parent. A third pass sets `deleted_dt` on any id the reply left out.
- A row already in the same place stays that object. `copy_from` writes the new fields onto it. A new id is appended. A row that left, or that changed parent, stays in the old list with `deleted_dt` set. The tree's filter hides `deleted_dt != 0`. The lists are not rebuilt.
- The search, OS, and status filter changes the flat list the spreadsheet walks. It does not rebuild the tree.
- The spreadsheet walks the filtered list, so a collapsed container is still saved.

##### `controller/resources/columns/system_info.csv`

Before `Kind`.

#### Add

```
Tree,tree,ON,48,tree,off
```

##### `shared/OSQuery/SystemInfo.vala`

In the `join` true query, immediately before `END as kind`.

#### Add

```vala
						agent.parent_id as parent_id,
```

After the `kind` property.

#### Add

```vala
		/**
		 * Agent id of the machine this guest runs on.
		 *
		 * Copied from ''agent.parent_id'' when ''join'' is true.
		 * ''0'' when this row is not a guest, or the parent is not stored.
		 * Not a column of ''system_info''.
		 */
		public int64 parent_id { get; set; default = 0; }
```

##### `docs/rpc-commands.md`

On `SystemInfo.list`, after the `host` bullet.

#### Add

```markdown
- `parent_id` is `agent.parent_id`. `0` means this row is not a guest, or the parent is not stored. It is not a column of `system_info`.
```

##### `controller/store/SystemInfo.vala`

`load` replaces the flat `items` list. The tree keeps the row objects it already has. A missing id is marked with `deleted_dt` and hidden. New hosts are appended after the containers are filed, so a host's arrow is known on the first insert. `Gtk.TreeListRow.expandable` does not change until that row is removed.

#### Add

After the `busy` property.

```vala
		/**
		 * Rows keyed by agent id.
		 *
		 * The key is ''(int) agent_id''. Filled when {@link load} sets {@link items}.
		 */
		public Gee.HashMap<int, Argus.Shared.OSQuery.SystemInfo> by_id {
			get; private set;
			default = new Gee.HashMap<int, Argus.Shared.OSQuery.SystemInfo>();
		}

		/**
		 * Containers keyed by the parent agent id.
		 *
		 * The key is ''(int) parent_id''. The list is already the child rows.
		 * Expand returns that list. Filled when {@link load} sets {@link items}.
		 */
		public Gee.HashMap<int, GLib.ListStore> children {
			get; private set;
			default = new Gee.HashMap<int, GLib.ListStore>();
		}

		/**
		 * Top-level rows for the tree.
		 *
		 * A row whose parent is in {@link by_id} is left out.
		 * Filled when {@link load} sets {@link items}.
		 */
		public GLib.ListStore roots {
			get; private set;
			default = new GLib.ListStore(typeof(Argus.Shared.OSQuery.SystemInfo));
		}

		/**
		 * Where each id was appended.
		 *
		 * ''0'' is {@link roots}. Any other value is that
		 * parent's list in {@link children}. A hidden row
		 * keeps its old entry.
		 */
		private Gee.HashMap<int, int> place {
			get; set;
			default = new Gee.HashMap<int, int>();
		}

		/**
		 * Hides a row whose ''deleted_dt'' is set.
		 *
		 * The tree watches this. {@link load} calls
		 * {@link Gtk.Filter.changed} after the flags are written.
		 */
		public Gtk.CustomFilter live {
			get; private set;
		}
```

#### Remove

```vala
		public SystemInfo(Application app)
		{
			Object();
			this.app = app;
		}
```

#### Replace with

```vala
		public SystemInfo(Application app)
		{
			Object();
			this.app = app;
			this.live = new Gtk.CustomFilter((item) => {
				var row = (Argus.Shared.OSQuery.SystemInfo) item;
				return row.deleted_dt == 0;
			});
		}
```

The `items` setter only replaces the flat list. `load` files the tree from the reply, then assigns `items`.

#### Remove

```vala
				this.items = listed;
				this.busy = false;
```

#### Replace with

```vala
				var seen = new Gee.HashMap<int, bool>();
				var guests = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
				var fresh = new Gee.ArrayList<Argus.Shared.OSQuery.SystemInfo>();
				var now = (int) new GLib.DateTime.now_utc().to_unix();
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
					if (!this.by_id.has_key(id) || this.place.get(id) != 0) {
						if (this.by_id.has_key(id)) {
							this.by_id.get(id).deleted_dt = now;
						}
						fresh.add(row);
						continue;
					}
					this.by_id.get(id).copy_from(row, {});
				}
				foreach (var row in guests) {
					var id = (int) row.agent_id;
					var parent = (int) row.parent_id;
					if (!seen.has_key(parent)) {
						parent = 0;
					}
					if (this.by_id.has_key(id) && this.place.get(id) == parent) {
						this.by_id.get(id).copy_from(row, {});
						continue;
					}
					if (this.by_id.has_key(id)) {
						this.by_id.get(id).deleted_dt = now;
					}
					this.by_id.set(id, row);
					this.place.set(id, parent);
					if (parent == 0) {
						this.roots.append(row);
						continue;
					}
					if (!this.children.has_key(parent)) {
						this.children.set(parent,
							new GLib.ListStore(typeof(Argus.Shared.OSQuery.SystemInfo)));
					}
					((GLib.ListStore) this.children.get(parent)).append(row);
				}
				foreach (var row in fresh) {
					var id = (int) row.agent_id;
					this.by_id.set(id, row);
					this.place.set(id, 0);
					this.roots.append(row);
				}
				foreach (var id in this.by_id.keys) {
					if (seen.has_key(id)) {
						continue;
					}
					this.by_id.get(id).deleted_dt = now;
				}
				this.live.changed(Gtk.FilterChange.DIFFERENT);
				this.items = listed;
				this.busy = false;
```

##### `controller/tab/Asset/SystemInfo.vala`

The page reads `store.roots` and `store.children`. `load` has already filled them.

#### Remove

```vala
		private Argus.Controller.Store.SystemInfo store;
		private Argus.Controller.Filters.SystemInfo filter;
```

#### Replace with

```vala
		private Argus.Controller.Store.SystemInfo store;
		private Argus.Controller.Filters.SystemInfo filter;
		private Gtk.FilterListModel listed;
```

#### Remove

```vala
			var rows = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			var group = this.column_grid(rows, true);
```

#### Replace with

```vala
			this.listed = new Gtk.FilterListModel(this.store, this.filter) {
				incremental = true
			};
			var visible = new Gtk.FilterListModel(this.store.roots, this.store.live) {
				incremental = true
			};
			var tree = new Gtk.TreeListModel(visible, false, false, (item) => {
				var row = (Argus.Shared.OSQuery.SystemInfo) item;
				var id = (int) row.agent_id;
				if (!this.store.children.has_key(id)) {
					return null;
				}
				return new Gtk.FilterListModel(this.store.children.get(id), this.store.live) {
					incremental = true
				};
			});
			var group = this.column_grid(tree, true);
			this.store.notify["busy"].connect(() => {
				var busy = this.store.busy;
				var count = this.store.get_n_items();
				this.spinner.visible = busy && count == 0;
				this.refreshing = busy && count > 0;
			});
```

The open machine and the spreadsheet must read a `SystemInfo` row. The grid item is a `Gtk.TreeListRow`.

#### Remove

```vala
				detail.show_machine(
					(Argus.Shared.OSQuery.SystemInfo) selection.get_item(selected.get_minimum()));
```

#### Replace with

```vala
				var picked = selection.get_item(selected.get_minimum());
				if (picked is Gtk.TreeListRow) {
					picked = ((Gtk.TreeListRow) picked).item;
				}
				detail.show_machine((Argus.Shared.OSQuery.SystemInfo) picked);
```

#### Remove

```vala
			if (this.grid.model.get_n_items() < 1) {
				this.toasts.add_toast(new Adw.Toast("No machines to save"));
				return;
			}
			var shown = new Gee.ArrayList<string>();
			for (var i = 0; i < this.grid.model.get_n_items(); i++) {
				shown.add(((Argus.Shared.OSQuery.SystemInfo)
					this.grid.model.get_item(i)).agent_id.to_string());
			}
```

#### Replace with

```vala
			if (this.listed.get_n_items() < 1) {
				this.toasts.add_toast(new Adw.Toast("No machines to save"));
				return;
			}
			var shown = new Gee.ArrayList<string>();
			for (var i = 0; i < this.listed.get_n_items(); i++) {
				shown.add(((Argus.Shared.OSQuery.SystemInfo)
					this.listed.get_item(i)).agent_id.to_string());
			}
```

##### `controller/tab/Base.vala`

The tree column is an expander with no other child. Other formats still bind the machine row. A tree sorts each level.

In `column_grid`, a tree sorts each level. The busy spinner stays on the flat lists. The Machines page connects `store.busy` itself, because the tree's model is a `GLib.ListStore`.

#### Remove

```vala
			sorted.sorter = this.grid.sorter;
```

#### Replace with

```vala
			if (model is Gtk.TreeListModel) {
				sorted.sorter = new Gtk.TreeListRowSorter(this.grid.sorter);
			}
			if (!(model is Gtk.TreeListModel)) {
				sorted.sorter = this.grid.sorter;
			}
```

#### Remove

```vala
			var source = model;
			while (source is Gtk.FilterListModel) {
				source = ((Gtk.FilterListModel) source).model;
			}
			((GLib.Object) source).notify["busy"].connect(() => {
```

#### Replace with

```vala
			var source = model;
			while (source is Gtk.FilterListModel) {
				source = ((Gtk.FilterListModel) source).model;
			}
			if (((GLib.Object) source).get_class().find_property("busy") == null) {
				return this.column_menu();
			}
			((GLib.Object) source).notify["busy"].connect(() => {
```

In `column_sorter`, a tree row's fields are on `Gtk.TreeListRow.item`.

#### Remove

```vala
			var item_type = model.get_item_type();
			var klass = (GLib.ObjectClass) item_type.class_ref();
			var prop = klass.find_property(sort_name);
			if (prop == null) {
				return null;
			}
			var expr = (Gtk.Expression) new Gtk.PropertyExpression(item_type, null, sort_name);
```

#### Replace with

```vala
			var item_type = model.get_item_type();
			Gtk.Expression? through = null;
			if (model is Gtk.TreeListModel) {
				item_type = ((Gtk.TreeListModel) model).model.get_item_type();
				through = new Gtk.PropertyExpression(typeof(Gtk.TreeListRow), null, "item");
			}
			var klass = (GLib.ObjectClass) item_type.class_ref();
			var prop = klass.find_property(sort_name);
			if (prop == null) {
				return null;
			}
			var expr = (Gtk.Expression) new Gtk.PropertyExpression(item_type, through, sort_name);
```

In the `column_factory` format list, add `tree`.

#### Remove

```vala
		 *   kind, or machine-kind
```

#### Replace with

```vala
		 *   kind, machine-kind, or tree
```

#### Add

After the `machine-kind` format bullet.

```vala
		 *  * ''tree'' is a {@link Gtk.TreeExpander} with no child.
		 *    The arrow is hidden when the row has no containers.
```

In `setup`, before `default`.

#### Add

```vala
					case "tree":
						item.child = new Gtk.TreeExpander() {
							indent_for_depth = true,
							indent_for_icon = false
						};
						break;
```

In `bind`, the grid item may be a `Gtk.TreeListRow`. The tree cell uses that row. Every other cell uses the machine.

#### Remove

```vala
				var row = (GLib.Object) item.item;
				if (item.child == null) {
					return;
				}
```

#### Replace with

```vala
				var row = (GLib.Object) item.item;
				if (item.child == null) {
					return;
				}
				if (format == "tree") {
					var expander = (Gtk.TreeExpander) item.child;
					if (!(row is Gtk.TreeListRow)) {
						expander.hide_expander = true;
						return;
					}
					var list_row = (Gtk.TreeListRow) row;
					expander.list_row = list_row;
					expander.hide_expander = !list_row.expandable;
					return;
				}
				if (row is Gtk.TreeListRow) {
					var listed = ((Gtk.TreeListRow) row).item;
					if (listed == null) {
						return;
					}
					row = listed;
				}
```

### LLM

- ℹ️ 2026-12-15: the user said this machine has no LXC containers. The earlier read of `/var/lib/lxc` as stopped guests was wrong. Those names are not test data.
- ℹ️ 2026-12-15: `sg4` boot id `7016294e-98a4-4995-95ac-0bcd3d51b283`. LXC `wordpress-sg4` boot id `242416bf-209b-4336-8087-5f559d8ae62e`. Same proc path. A shared kernel boot id is not the LXC join.
- 🚫 lxcfs mounts as the kind test. The user called that plan clunky. A `/var/lib/lxcfs` row on this workstation is the daemon, not a guest. Kind does not read `mounts` for this.
- 🚫 Reading `/dev/.lxc-boot-id` from the host through the container root, and comparing that id to the guest. The file is only the LXC flag. LXC has written it since 2019 in `lxc_setup_boot_id` and bind-mounts it onto `/proc/sys/kernel/random/boot_id`.
- ℹ️ 2026-12-15: the user prefers the MAC parent for LXC, and an analysis table of environment, detection, and parent. lxcfs is out of the proposal.
- ℹ️ Registered rows on the test server were not opened. The qemu uuid sample on this workstation is the virtual-machine half only.
- ℹ️ Namespace inodes are a second LXC join and are not proposed. Root osquery can see `process_namespaces.uts_namespace`. The guest's pid 1 inode equals some process on the host, and that process `cgroup_path` names the container. Unprivileged osquery returned blanks for pid 1. Boot id is one value per machine and does not need that table.
- 🚫 Gateway pairing. This workstation's default route is `192.168.0.251`. Bridged guests use that same router. NAT guests often use `virbr0` or `lxcbr0`, which is a better hint, and still weaker than the uuid or the boot id.
- 🚫 Storing qemu command lines, running `lxc-ls`, `pct`, `qm`, or `virsh`.
- ℹ️ VirtualBox, VMware, Hyper-V, and Xen have a DMI kind and no parent key. They are the open decision above.
- ℹ️ `docs/rpc-commands.md` `SystemInfo.list`. `docs/rpc-upgrades.md` when the reply gains `kind` and `host`.
- ℹ️ 2026-12-15: the user added an LXC host theory. `/dev/.lxc-boot-id` flags the container. Only then query Ethernet NIC MACs. Those are the point-to-point veth ends. VPN interfaces are left out. That MAC should match a MAC on the host's point-to-point interface.
- ℹ️ `interface_addresses.point_to_point` is a peer address. `interface_details.mac` is the MAC, and that table is not posted. A prior `osqueryi` on this workstation showed type `1` for Ethernet, including `lxcbr0` and `vnet0`, and type `254` for `tun3`.
- ℹ️ 2026-12-15: `alan-office-desktop` `lxcbr0` ether `00:16:3e:00:00:00`, inet `10.0.3.1`, inet6 `fc42:5009:ba4b:5ab0::1`. Inside `ocsinventory`, arp for `10.0.3.1` was empty, then after one ping `eth0` had that MAC. The container's own NIC MAC was not read.
- ℹ️ `/usr/libexec/lxc/lxc-net` defaults `LXC_BRIDGE_MAC`, `LXC_ADDR`, and `LXC_IPV6_ADDR` to those three values. `/etc/default/lxc-net` does not override the MAC. The match is the stock bridge, not a per-host address.
- 🚫 Using `00:16:3e:00:00:00` as a host id. Every stock `lxcbr0` advertises it. `lxc-net` writes that address on every up. It is not a new random MAC per boot.
- ℹ️ 2026-12-15: Kind on the grids is an icon. LXC and a virtual machine both use `application-x-addon`. A computer has no kind icon. Host is the computer name with no icon. Display name and the expander stay open.
- ℹ️ 2026-12-15: Phase 2 does not add a class. `mac`, `gateway_mac`, and `lxc` are columns on `interface_addresses`. The server writes `agent.parent_id` by looking up that MAC. The Machines list reads `parent_id` for Host and for the LXC icon. Stock `00:16:3e:00:00:00` still leaves Host blank when two assets post it.
- 🚫 `SystemInfo.list` reading `interface_addresses.lxc` to decide Kind. Kind is LXC when `agent.parent_id` is set.
- 🚫 Loading this agent's interface rows and looping them to find a parent. The parent is one join of `interface_addresses` to itself.
- 🚫 Folding that join into the `UPDATE`, and updating other agents in the same statement. One select fetches the parent. One update writes this agent's `parent_id`.
- 🚫 Naming the starting `interface_addresses` and matching on `interface = 'lxcbr0'`. The starting table keeps its name. The match is the MAC.
- 🚫 `parent_from_interfaces`, and writing `parent_id` only on the agent that just posted. The call is `fix_parent`. That agent may be the parent, and the child is the row that is updated.
- 🚫 Joining `interface_addresses` to itself to decide container or host. A `gateway_mac` on this agent means container. The next select is `mac` equal to that value. No `gateway_mac` means parent.
- 🚫 `apply_parent`. `fix_parent` fetches the agent and calls `updateById`. A raw `UPDATE` on `agent` is not the write.
- 🚫 Setting `parent_id` and calling `updateById` when the stored parent is already that agent. That fetch returns.
- 🚫 Reusing one `SQ.Query` for the gateway select, the parent select, and the child select. Each select has its own query. The child select is the one that updates this agent's children.
- ℹ️ 2026-12-15: Phases 1 and 2 are accepted. Controller compatibility is not the worry. An old server throws `unknown bin property` when a new agent sends `mac`, `gateway_mac`, or `lxc`. Hello compares major.minor, so 0.1.152 still connects to 0.1.151. The agent keeps `SELECT *` until the server hello is 0.1.152 at patch depth. An old agent omits those properties. The new server leaves them at the default and does not store a parent from that snapshot.
- 🚫 Walking every MAC match and storing `parent_id` 0 when the agent ids differ. No row returns. The first interface is the parent.
- ℹ️ 2026-12-15: Phases 1 and 2 are applied, including the agent holding `SELECT *` until the server hello is 0.1.152 at patch depth. The existing `build/` tree could not be compiled: ninja cannot write `.ninja_deps`.
- ℹ️ 2026-12-15: Kind on Machines is the `application-x-addon` icon. There is no Host column.
- 🚫 A static `InterfaceAddresses.sql` that returns the osquery text. On Windows that string was empty, so `sync_table` still ran `SELECT *`. Linux posts from `agent/OSQuery/InterfaceAddresses.vala` `send`. Windows keeps `sync_table`.
- ℹ️ 2026-12-15: `OSQuery.sync` takes the agent with `Agent.user(request)` and calls `fix_parent` on that row. The method uses `this.id`. A container updates this row. A parent updates the children.
- 🚫 A separate plan file for the Machines tree. The proposed code stays in this note. The grid does not already have a tree column.
- 🚫 A new class for the top-level rows. `load` fills `roots` when it sets `items`.
- 🚫 Helper methods on the machine store for the tree. `load` does both passes. The `items` setter only replaces the flat list.
- 🚫 Rebuilding the tree from the filtered list. Search, OS, and status do not call `load`.
- ℹ️ 2026-12-15: The user left the QEMU parent.
- ℹ️ 2026-12-15: Phase 4 is applied. The Machines grid is a collapsed tree. A missing id stays in its list with `deleted_dt` set, and the tree hides it.
- ⏳ Next is a build once that deps log is writable, and the LXC parent decision.
