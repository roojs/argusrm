# Ubuntu 26.04 LTS shows up to date while 26.10 is already released

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 One of our servers is Ubuntu 26.04, which is an LTS version.
- 🔷 The UI claims that it is up to date, and the EOL is in the future.
- 🔷 Ubuntu 26.10 is out.
- 🔷 End of life should be red.
- 🔷 There is also a superseded state, orange, when a new OS version is available and the current one is not end of life.
- 🔷 The OS catalog pull is done at install time, or maybe at startup. Confirm online whether Ubuntu 26.10 is in the osinfo database, and whether a pull would work.
- 🔷 This is not fixable here. Close the bug. It is an upstream issue.

### Success scenario

- A Ubuntu 26.04 host that is still in support shows orange, with a tooltip that a newer release is available (`26.10`), while its EOL date stays in the future.
- The same host stays red only after its own EOL date.
- Ubuntu 26.10, once it is the newest released Ubuntu in the catalog, shows green until a later release exists or 26.10 reaches EOL.

### Current behavior

- What you said
  - Ubuntu 26.04 LTS is shown as up to date, with EOL in the future.
  - Ubuntu 26.10 is already out.
  - EOL should be red, and a newer release that is not yet EOL should be orange.
- Tool calls
  - `sqlite3` on `sgdb1` `/var/lib/argusrm/argus.sqlite` for Ubuntu `os_releases` and live `os_version`.
- Observable product outcome
  - The General tab OS label for status `1` is `Up to date (EOL …)`.
  - Status `2` is `Update available (…)`.
  - Agent `37` is `Ubuntu` `26.04.1 LTS (Resolute Raccoon)`, `major` `26`, `minor` `4`, `platform` `ubuntu`.
  - Live Ubuntu `os_releases` ends at `ubuntu26.04` (`2026-04-23` / `2036-04-23`). There is no `ubuntu26.10` row.

### Codebase observed behavior

- [`shared/OSQuery/SystemInfo.vala`](../../../shared/OSQuery/SystemInfo.vala) `list` sets `os_status` from the matched `os_releases` row.
  - `-1` when the join misses.
  - `0` when `eol` is set and `eol < date('now')`.
  - `2` when another row on the same `platform` has `released <= date('now')` later than this row's `released`.
  - otherwise `1`.

```152:162:shared/OSQuery/SystemInfo.vala
						CASE
							WHEN os_releases.id IS NULL THEN -1
							WHEN os_releases.eol != '' AND os_releases.eol < date('now') THEN 0
							WHEN (
								SELECT MAX(released)
								FROM os_releases
								WHERE platform = os_version.platform
								AND released <= date('now')
							) > os_releases.released THEN 2
							ELSE 1
						END as os_status,
```

- [`shared/SQV/MachineGeneral.vala`](../../../shared/SQV/MachineGeneral.vala) and [`shared/SQV/MachineSheet.vala`](../../../shared/SQV/MachineSheet.vala) use the same `os_status` cases.
- [`shared/OSQuery/OsVersion.vala`](../../../shared/OSQuery/OsVersion.vala) `tooltip_os_status` maps `1` to `Up to date (EOL …)` and `2` to `Update available (…)`.
- [`server/OsUpdate.vala`](../../../server/OsUpdate.vala) `check_distro` fills `os_releases` from `osinfo-query`. A row with an empty release date is skipped.
- [`debian/argusrm-server.postinst`](../../../debian/argusrm-server.postinst) and [`packaging/rpm/argusrm.spec`](../../../packaging/rpm/argusrm.spec) `%post` run `osinfo-db-import --local --latest` at package configure. That is the download.
- [`server/Application.vala`](../../../server/Application.vala) calls `os_update.start()` at server start. That first `OsUpdate.check` re-reads the local `osinfo-query` database into `os_releases`. It does not download a new osinfo-db.
- Later `OsUpdate.check` runs hourly, and again when an agent sends `OsVersion`. Those runs also read the local database only.
- `is_lts` is stored. The status SQL does not read it.
- Ubuntu 26.04 LTS was released 2026-04-23. Ubuntu 26.10 was released 2026-10-15.

### Debugging

#### Current debug output

- This Argus server host, `osinfo-query` Ubuntu catalog, 2026-12-31
  - Package `osinfo-db` `0.20250606-0ubuntu0.25.04.1`.
  - `/usr/share/osinfo/VERSION` is `20250620`.
  - `/etc/osinfo` is missing. `osinfo-db-import` is not installed.
  - Newest Ubuntu row with dates is `ubuntu25.04` (`2025-04-17` / `2026-01-15`).
  - `ubuntu25.10` is present with empty release and EOL dates.
  - `ubuntu26.04` and `ubuntu26.10` are absent (`osinfo-query` exit 1).

```text
ubuntu25.04          | Ubuntu 25.04                                       | 25.04    | 2025-04-17   | 2026-01-15   | Plucky Puffin
ubuntu25.10          | Ubuntu 25.10                                       | 25.10    |              |              | Questing Quokka
```

- This host, `/usr/share/distro-info/ubuntu.csv`
  - Last row is `26.04 LTS,Resolute Raccoon,resolute,2025-10-09,2026-04-23,2031-05-29,2031-05-29,2036-04-23`.
  - No `26.10` row.

- Upstream `osinfo-db`, checked again 2026-12-31 15:03
  - `https://db.libosinfo.org/latest.json` is what `osinfo-db-import --latest` reads:

```json
{
 "version": 1,
 "release": {
 "version": "20260812",
 "archive": "https://gitlab.com/libosinfo/osinfo-db/-/releases/v20260812/downloads/osinfo-db-20260812.tar.xz",
 "signature": "https://gitlab.com/libosinfo/osinfo-db/-/releases/v20260812/downloads/osinfo-db-20260812.tar.xz.asc"
 }
}
```

  - Latest tagged release is `v20260812`.
  - `v20260812` and `main` both contain `ubuntu-26.04.xml.in` (`release-date` 2026-04-23, `eol-date` 2036-04-23).
  - `ubuntu-26.10.xml.in` is 404 on `v20260812`, on `main`, and on current `main` commit `70cf409e`.
  - The `main` `data/os/ubuntu.com` listing ends at `ubuntu-26.04.xml.in`.
  - A `--latest` pull would install `20260812`. That archive still has no Ubuntu 26.10.

- Current Debian `distro-info-data` `ubuntu.csv`
  - Contains `26.10,Stonking Stingray,stonking,2026-04-24,2026-10-15,2027-07-15`.

- Live database on `sgdb1`, 2026-12-31
  - Newest Ubuntu catalog rows:

```text
ubuntu25.04|ubuntu|25.04|25|4|2025-04-17|2026-01-15|Ubuntu 25.04
ubuntu25.10|ubuntu|25.10|25|10|2025-10-09||Ubuntu 25.10
ubuntu26.04|ubuntu|26.04|26|4|2026-04-23|2036-04-23|Ubuntu 26.04
```

  - Agent `37`: `Ubuntu|26.04.1 LTS (Resolute Raccoon)|26|4|ubuntu|debian|resolute`
  - Join on `platform` `ubuntu`, `major` `26`, `minor` `4` hits `ubuntu26.04`.
  - `MAX(released)` for `platform` `ubuntu` is `2026-04-23`, the same date as that row, so `os_status` is `1`.
  - `eol` `2036-04-23` is after today, so the host is not `0`.
  - `ubuntu25.10` has a release date and an empty `eol`.

#### Debug code added (remove when complete)

- None.

### Proposed fix

The status SQL already implements the red / orange / green split. Orange needs a newer released row on the same platform. Ubuntu 26.10 is missing from every `osinfo-db` snapshot checked on 2026-12-31, including the latest tarball. While 26.04 is the newest Ubuntu row with a release date, a 26.04 host is status `1`.

No Argus code change. After libosinfo publishes Ubuntu 26.10, a later `osinfo-db-import --local --latest` and server restart will put `26.10` in `os_releases`. The existing SQL then marks 26.04 as `2`.

#### Investigate

- ✔️ Agent `37` joins `ubuntu26.04`. Live Ubuntu `os_releases` has no `26.10` row.

### LLM

- ℹ️ Status codes on the Machines list: `1` up to date, `2` update available, `0` EOL, `-1` unmatched.
- ℹ️ 2026-11-14 sample already showed Ubuntu 24.04 as `os_status = 2` with `os_latest = 25.04` while EOL was 2034-04-25. LTS does not keep a host green.
- ℹ️ `docs/rpc-commands.md` `SystemInfo.list` still documents NRPE codes (`0` up to date, `1` newer, `2` EOL). The Machines list and `MachineSheet.sheet` use `1` / `2` / `0`. Unrelated to this catalog gap.
- ℹ️ The laptop used for the first `osinfo-query` is Ubuntu 25.04 with packaged `osinfo-db` `0.20250606`. The live Argus database is on `sgdb1`. That catalog already has `ubuntu25.10` and `ubuntu26.04`, so `sgdb1` is not using that June 2025 snapshot.
- ℹ️ Install downloads osinfo-db. Startup only re-reads whatever is already on disk.
- ℹ️ 2026-12-31 15:03: `latest.json` is still `20260812`. Ubuntu 26.10 is not in that release or in current `main`. A pull on `sgdb1` would not add `ubuntu26.10`.
- ℹ️ `osinfo-db-import --local --latest` can pull `v20260812`, which includes 26.04 and still has no 26.10. Refreshing osinfo on `sgdb1` would still leave agent `37` green.
- ℹ️ `ubuntu25.10` empty `eol` is a separate catalog hole. Agent `37` is 26.04, so that row does not change this host's status.
- 🚫 Do not special-case LTS in the status SQL unless the user asks. The reported orange rule is “a newer release exists and this one is not EOL”.
- 🚫 Do not treat a missing 26.10 row as a controller display bug.
- ✔️ 2026-12-31: `sgdb1` sqlite dump. Agent `37` is Ubuntu 26.04.1. Newest Ubuntu `os_releases` row is `ubuntu26.04`.
- ✅ 2026-12-31: User closed the report. Missing Ubuntu 26.10 is an upstream `osinfo-db` gap, not an Argus status bug.
- Paths: `server/OsUpdate.vala`, `server/Application.vala`, `debian/argusrm-server.postinst`, `packaging/rpm/argusrm.spec`, `shared/OSQuery/SystemInfo.vala`, `shared/SQV/MachineGeneral.vala`, `shared/OSQuery/OsVersion.vala`, `docs/rpc-commands.md`.
