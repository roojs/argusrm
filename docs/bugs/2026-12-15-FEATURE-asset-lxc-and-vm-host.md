# The asset list does not show which machine an LXC container or a virtual machine runs on

**Status:** ⏳

### User decisions required

- 💩 Approve the pairing in **Proposed fix**. Kind comes from mounts and DMI. An LXC container's host is the registered computer with the same kernel boot id. A virtual machine's host is the registered computer whose qemu process carries that guest uuid. The gateway is not used. `lxc-ls` is not used.
- 💩 Say if any test asset is VirtualBox, VMware, or Hyper-V. The qemu uuid join does not cover those.

### User reported

- 🔷 Some assets registered on the test environment are LXC containers and some are virtual machines.
- 🔷 The asset list should show which machine each of those is attached to.
- 🔷 Work that out from osquery or from other information those machines already expose.
- 🔷 Running `lxc-ls` is a last resort and is not preferred.
- 🔷 This machine does not have any LXC containers, so it is not useful test data for that.

### Success scenario

- An LXC asset shows kind LXC and the computer name of the registered machine that shares its kernel boot id.
- A virtual machine asset shows kind virtual machine and the computer name of the registered machine whose qemu process has that guest uuid.
- A computer shows kind Computer and a blank host.
- The host stays blank when that machine has no agent.
- The kind still shows in that case.
- The qemu command line is not stored.
- No agent runs `lxc-ls`.

### Current behavior

- What you said
  - Registered test assets include LXC containers and virtual machines.
  - The list does not say which machine they are attached to.
  - This machine has no LXC containers and is not useful test data for that.
- Observable outcome
  - The Machines grid has no kind column and no host column.

### Codebase observed behavior

- [`controller/tab/Assets.vala`](../../controller/tab/Assets.vala) puts [`controller/tab/Asset/SystemInfo.vala`](../../controller/tab/Asset/SystemInfo.vala) on the Machines half of Assets.
- [`controller/resources/columns/system_info.csv`](../../controller/resources/columns/system_info.csv) is that grid. Hostname, hardware vendor, and hardware model are columns. Nothing there is a parent machine.
- [`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala) stores the osquery `system_info` row, including `uuid`, `hardware_vendor`, and `hardware_model`. `SystemInfo.list` with `join` true adds the operating system and logged-in users. It does not add a host.
- [`agent/OSQuery/Execute.vala`](../../agent/OSQuery/Execute.vala) `send_startup` posts `system_info`, `cpu_info`, `uptime`, `mounts`, `interface_addresses`, and `os_version`. It does not post processes, routes, or a boot id.
- [`shared/OSQuery/Mounts.vala`](../../shared/OSQuery/Mounts.vala) stores `device`, `path`, and `type` for every mount.
- [`shared/OSQuery/InterfaceAddresses.vala`](../../shared/OSQuery/InterfaceAddresses.vala) stores the address and the mask. It does not store a MAC.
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

#### Debug code added (remove when complete)

None.

### Proposed fix

The parent is always another registered asset. Kind is still filled when that asset is missing.

`lxc-ls` is not part of this. A directory listing of `/var/lib/lxc` would only show names on that one computer. It would not match them to the asset that enrolled from inside the container.

#### Phase 1 — Kind from data the agent already sends

- LXC when that asset has a `mounts` row whose device is `lxcfs` and whose path is under `/proc/` or `/sys/devices/system/cpu`.
- Those are the files lxcfs overlays inside the container (`/proc/uptime`, `/proc/meminfo`, `/proc/cpuinfo`, and the rest).
- A `/var/lib/lxcfs` row stays a computer. This workstation has that mount and has no containers.
- Virtual machine when it is not LXC and `hardware_vendor` or `hardware_model` is QEMU, Bochs, innotek, Oracle, VMware, Xen, or `Virtual Machine`.
- Computer otherwise.
- An LXC guest that also shows the host's QEMU DMI stays LXC. The mount test wins.
- Add two columns on the Machines grid.

```
Kind,kind,ON,90,text,ON
Host,host,ON,150,text,ON
```

- `SystemInfo.list` with `join` true returns `kind` and `host`. They are derived. They are not new osquery columns.
- An older agent that never sends the later fields still gets a kind from `mounts` and `system_info`. `host` stays blank until the matching field arrives.
- Record that reply change in `docs/rpc-upgrades.md` and `docs/rpc-commands.md` in the same change.

#### Phase 2 — LXC host from the kernel boot id

- osquery 5.24 has no boot id column. The agent reads `/proc/sys/kernel/random/boot_id` and posts that single value with the machine.
- LXC shares the host kernel, so the container and the computer report the same id.
- lxcfs replaces `/proc/uptime` inside the container. The stored `uptime` row is the wrong clock for this join. Do not use it.
- The host is the other registered asset with that boot id whose kind is Computer.
- Docker and Podman share the boot id as well. Before the computer is chosen, any asset whose `/run/systemd/container` is `docker` or `podman`, or whose pid 1 cgroup contains `docker` or `libpod`, is a container, not the computer.
- `/run/systemd/container` and `/proc/1/cgroup` are short file reads. A guest cgroup namespace often shows `0::/` only, so the container name is not taken from inside.
- More than one Computer with the same boot id leaves `host` blank.
- No process list is required for this join.

#### Phase 3 — Virtual machine host from the qemu uuid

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

### LLM

- ℹ️ 2026-12-15: the user said this machine has no LXC containers. The earlier read of `/var/lib/lxc` as stopped guests was wrong. Those names are not test data.
- ℹ️ Registered rows on the test server were not opened. Phase 2 has not been seen on a live container. The qemu uuid sample on this workstation is the virtual-machine half only.
- ℹ️ Namespace inodes are a second LXC join and are not proposed. Root osquery can see `process_namespaces.uts_namespace`. The guest's pid 1 inode equals some process on the host, and that process `cgroup_path` names the container. Unprivileged osquery returned blanks for pid 1. Boot id is one value per machine and does not need that table.
- 🚫 Gateway pairing. This workstation's default route is `192.168.0.251`. Bridged guests use that same router. NAT guests often use `virbr0` or `lxcbr0`, which is a better hint, and still weaker than the uuid or the boot id.
- 🚫 Storing qemu command lines, running `lxc-ls`, `pct`, `qm`, or `virsh`.
- ℹ️ VirtualBox, VMware, and Hyper-V need a later host-side source. They are the open decision above.
- ℹ️ `docs/rpc-commands.md` `SystemInfo.list`. `docs/rpc-upgrades.md` when the reply gains `kind` and `host`.
- ⏳ Next is approval of the three phases, then the schema and the list query.
