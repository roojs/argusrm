# The OS colour dot stays blank on an older server

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 The OS colour dot on Debian machines is a blank space when the desktop controller talks to the dated Texan server.
- 🔷 Add temporary support that fills that dot, with a delete-me helper.
- 🔷 The helper should target a version number, not just a missing `os_status`.
- 🔷 The Texan server is 0.1.156-1.

### Success scenario

- On a server older than 0.1.157, a Debian machine whose `os_releases` row matches shows a coloured OS dot on the Machines list and on General.
- A current server still paints the dot from `SystemInfo.list` / `MachineGeneral.detail`.

### Current behavior

- Desktop controller connected to the Texan company.
- Machines OS colour dot is blank on Debian hosts.

### Codebase observed behavior

- [`controller/tab/column_renderer/Status.vala`](../../controller/tab/column_renderer/Status.vala) hides `.status-dot` unless the flag is `0`, `1`, or `2`. Default `os_status` is `-1`.
- [`shared/OSQuery/OsVersion.vala`](../../shared/OSQuery/OsVersion.vala) `OsVersion.list` does not send `os_status`. Servers older than 0.1.157 use that call for General.
- [`shared/OsReleases.vala`](../../shared/OsReleases.vala) `OsReleases.list` returns the matching release, including `eol` and `released`.

### Debugging

#### Current debug output

None yet.

### Proposed fix

#### Phase 1 — fill the missing OS status on the controller

**✔️ applied**

- [`controller/store/SystemInfo.vala`](../../controller/store/SystemInfo.vala) `delete_me_when_no_server_older_than_0_1_157` runs when the server hello is older than 0.1.157. It calls `OsReleases.list` for each list row whose `os_status` is `-1` and sets `0` / `1` / `2`.
- [`controller/store/MachineGeneral.vala`](../../controller/store/MachineGeneral.vala) `delete_me_when_no_server_older_than_0_1_157` copies `os_status` from `delete_me_after_0_1_157`, the joined `SystemInfo.list` row, or from `OsReleases.list` when that value is still `-1`.

### LLM

- ℹ️ Orange on the list fallback uses the newest matched release on that platform in the current list. `OsReleases.list` does not return the platform catalog, so a fleet that is all on the same older release stays green unless that release is past EOL.
- ℹ️ If `OsReleases.list` also finds no row, the dot stays hidden. That is the same unmatched join `SystemInfo.list` uses.
- ℹ️ 0.1.156 already sends `os_status` on `SystemInfo.list`. `MachineGeneral.detail` starts at 0.1.157, so a 0.1.156 General tab still uses `OsVersion.list`, which has no `os_status`. The 0.1.152 helper is the older `parent_id` fallback and does not run against 0.1.156.
- ℹ️ Remove both delete-me helpers when no deployed server is older than 0.1.157.
