# Machines grid — Debian OS status circle missing

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 On Assets → Machines, **release / OS text is fine**; the problem is the **OS status circle** (blank — no coloured dot).
- 🔷 Happens on **current** server as well as Texan (~0.1.156). Not a blank text column.
- 🔷 Prior controller guesses targeted the wrong symptom.
- 🔷 Close up the OS status one.

### Success scenario

- Debian hosts with a known `os_version` row show a green / orange / red OS dot when the server can classify the release, same as Windows rows on the same fleet.

### Current behavior

- OS text columns show the expected string (e.g. `Debian GNU/Linux 13 (trixie)`).
- **OS** status column shows an empty circle area — no dot.
- **2026-12-23:** User confirmed this report done.

### Codebase observed behavior

- [`controller/tab/column_renderer/Status.vala`](../../../controller/tab/column_renderer/Status.vala): `os-status` dot is **hidden** unless the flag is `0`, `1`, or `2`. Default `os_status` is `-1`.
- [`shared/OSQuery/SystemInfo.vala`](../../../shared/OSQuery/SystemInfo.vala): `os_status` comes from `os_releases` join on `platform` + `major` + `minor`. No matching catalog row → `-1`.
- [`shared/OsReleases.vala`](../../../shared/OsReleases.vala) `OsReleases.list`: same join; empty list omits `retval` on the wire.
- [`controller/store/SystemInfo.vala`](../../../controller/store/SystemInfo.vala) `delete_me_when_no_server_older_than_0_1_157`: only runs when hello &lt; 0.1.157; calls `OsReleases.list` when `os_status == -1`; skips patching when `retval` is not an `ArrayList` (empty reply).

### Debugging

#### Debug code added

- Temporary `GLib.debug()` in [`controller/store/SystemInfo.vala`](../../../controller/store/SystemInfo.vala) `load` / `delete_me_when_no_server_older_than_0_1_157` removed when the report closed.

#### Current debug output

Texan (~08:44, `~/.cache/argusrm/controller.log`):

```text
agent=5 platform=debian operating_system=Debian GNU/Linux 13 (trixie) major=13 minor=0 os_status=-1 os_latest=12
```

- Debian agents **2–9**: **`os_status=-1`** before and after the 0.1.157 helper.
- Eight `OsReleases.list` RPCs; no `release row` debug (empty replies — no `retval` `o`).
- Windows agents on same load: `os_status=2` (dots paint).

**Current machine (~09:19, same `controller.log`):**

```text
id=11 method=SystemInfo.list
id=15 method=SystemInfo.list
```

- No `OsReleases.list` burst (hello ≥ 0.1.157 — server SQL only, no `delete_me_when_no_server_older_than_0_1_157`).
- No `SystemInfo.vala` `agent=…` debug lines (installed controller without debug build, or log rotated past the 08:44 Texan trace).

### SQL (same on current and old server)

[`shared/OSQuery/SystemInfo.vala`](../../../shared/OSQuery/SystemInfo.vala) `list(join=true)`:

- `LEFT JOIN os_releases` on **`platform` + `major` + `minor`** (integer match to `os_version` / `os_releases`).
- `os_status = -1` when **`os_releases.id IS NULL`** (unchecked / unmatched).
- `os_latest` still comes from latest **`released`** row on that **platform** (hence `12` while host is **13**).

[`shared/OsReleases.vala`](../../../shared/OsReleases.vala) `list(agent_id)` uses the **same join** (INNER) — no row ⇒ empty reply, no `retval` `o`.

**Verify on the server database** (company `argus.sqlite`):

```sql
SELECT
	ov.agent_id,
	ov.platform,
	ov.major,
	ov.minor,
	ov.version AS os_ver,
	orl.id AS release_id,
	orl.version AS catalog_ver,
	orl.short_id
FROM os_version ov
LEFT JOIN os_releases orl
	ON orl.platform = ov.platform
	AND orl.major = ov.major
	AND orl.minor = ov.minor
WHERE ov.platform = 'debian' AND ov.deleted_dt = 0;
```

- **`release_id` NULL** for trixie hosts ⇒ `os_status -1` and hidden dot — **catalog / sync**, not controller column wiring.
- After [`server/OsUpdate.vala`](../../../server/OsUpdate.vala) runs, expect a `os_releases` row with `major=13`, `minor=0` if `osinfo-query` lists Debian 13.

### Proposed fix

#### Phase 1 — `os_releases` never gets Debian 13 (root cause on this machine)

**Debian 13 is released** — [Debian 13.0 on 2025-08-09](https://www.debian.org/News/2025/20250809); current stable with LTS through 2030. The fleet running trixie is not on a prerelease.

**Stale `osinfo-db` on the server host, then our ingest filter**

On this machine, installed **`osinfo-db` 0.20250606** (2025-06-06) — **before** trixie shipped. Its `/usr/share/osinfo/os/debian.org/debian-13.xml` still has `<release-status>prerelease</release-status>` and **no** `<release-date>` / `<eol-date>`, so `osinfo-query` prints empty date columns for `debian13`:

```text
debian13 | Debian 13 | 13 | debian | (release date empty) | (eol empty) | trixie
```

Upstream [libosinfo/osinfo-db `debian-13.xml.in`](https://gitlab.com/libosinfo/osinfo-db) on `main` now has `release-date` **2025-08-09** and `eol-date` **2030-06-30** (post-release updates). Ubuntu plucky’s apt **candidate is still 0.20250606** — no newer package in archive yet.

[`server/OsUpdate.vala`](../../../server/OsUpdate.vala) `check_distro` **skips** any row with `rel_date == ""` (intended for unreleased entries when the DB is current):

```vala
if (short_id == "" || ... || rel_date == "" || seen.has_key(short_id)) {
    continue;
}
```

With the June 2025 osinfo snapshot, **`os_releases` never gets `major=13`** after sync. `SystemInfo.list` join and `OsReleases.list` both fail → **`os_status = -1`** → circle hidden. Same on Texan and current if their `osinfo-db` is equally stale.

**💩 fix direction (needs product call)**

- **Ops:** refresh `osinfo-db` on each Argus server once distro packages ship a post–2025-08 snapshot (expect ingest to work without code change).
- **Product:** tolerate stale osinfo — ingest rows with empty `released` when `version` / `major` are valid, and/or fallback `os_status` when `os_version` exists but the catalog join misses.

Confirm on server DB: no `os_releases` row with `major=13` and `platform='debian'`; on the host, `osinfo-query` date columns for `debian13`.

#### Phase 1b — Ops plan: upstream osinfo-db (without waiting for distro)

**Scope:** Argus **server host** only. Agents do not need `osinfo`. Do not hand-edit XML under `/usr/share/osinfo` — use the upstream import tool so layout and checksums stay valid.

**Why not only `apt`:** Ubuntu/Debian may ship `osinfo-db` **0.20250606** while libosinfo publishes newer dated snapshots (e.g. **v20251212**, **v20260812**) with Debian 13 `release-date` **2025-08-09**. Argus already depends on `libosinfo-bin` + `osinfo-db` ([`debian/control`](../../../debian/control)); that path is “refresh when the distro publishes,” not “always latest.”

**Official source (libosinfo, not Debian):**

- Releases: [gitlab.com/libosinfo/osinfo-db/-/releases](https://gitlab.com/libosinfo/osinfo-db/-/releases)
- Tarball name pattern: `osinfo-db-YYYYMMDD.tar.xz` (matches tag `vYYYYMMDD`, e.g. `osinfo-db-20251212.tar.xz`)
- Procedure: [libosinfo.org/download](https://libosinfo.org/download) → **Deployment procedure → osinfo-db**
- Signed `.asc` alongside the tarball (verify before use; release keys documented on that page)

**Prerequisites on the server host:**

| Package | Provides | Notes |
| --- | --- | --- |
| `libosinfo-bin` | `osinfo-query` | Already a dependency of `argusrm-server` |
| `osinfo-db-tools` | `osinfo-db-import` | **Separate** Ubuntu/Debian package; install if missing |

**Recommended install mode: `--local` (not `--system`)**

Upstream documents three targets:

| Flag | Location | When to use |
| --- | --- | --- |
| `--system` | Vendor system DB (same tree as the `osinfo-db` package) | OS packagers only; **overwrites** packaged files — next `apt upgrade` on `osinfo-db` can revert |
| `--local` | Host admin overlay under **`/etc`** | **Preferred here:** newer DB without fighting the Ubuntu `osinfo-db` package |
| `--user` | Per-account overlay | Wrong for `argusrm-server` (service does not use your login) |

`osinfo-query` merges overlays (local overrides system). After import, **`osinfo-query` must show the new dates** before touching Argus.

**Planned steps (run on each Argus server — document only; not applied on dev laptop):**

1. **Baseline check**
   ```bash
   osinfo-query --fields=short-id,release-date,eol-date os short-id=debian13
   # `id=` is the full libosinfo URI (e.g. id=http://debian.org/debian/13), not `debian13`.
   dpkg -l osinfo-db osinfo-db-tools libosinfo-bin   # or rpm -q
   ```
   Empty dates ⇒ stale packaged DB (confirmed on plucky at 0.20250606).

2. **Install import tool** (if `osinfo-db-import` is missing)
   ```bash
   sudo apt install osinfo-db-tools    # Debian/Ubuntu
   # sudo dnf install osinfo-db-tools  # Fedora-style if applicable
   ```

3. **Download a post–trixie-release snapshot** from GitLab releases (pick a tag **after** 2025-08-09, e.g. `v20251212` or newer `v20260812`).

4. **Verify signature** (optional but documented upstream): import the matching `.asc` with the release signing key from libosinfo.org.

5. **Import without replacing the distro package**
   ```bash
   sudo osinfo-db-import --local /path/to/osinfo-db-YYYYMMDD.tar.xz
   ```

6. **Acceptance test on the host** (must pass before Argus work)
   ```bash
   osinfo-query --fields=short-id,release-date,eol-date os short-id=debian13
   ```
   Expect **`debian13 | 2025-08-09 | …`** and exit **0**. Wrong filter `id=debian13` prints the header only and exits **1** (no match).

7. **Force Argus to re-ingest** — restart `argusrm-server` after osinfo is fixed (first `OsUpdate` run ignores the 24h platform throttle). If the server is older than that behaviour, Option A: `DELETE FROM os_releases WHERE platform = 'debian' OR distro = 'debian';` on company `argus.sqlite`, then restart; Option B: wait ≥ 24h since last debian catalog sync.

8. **Confirm in SQLite**
   ```sql
   SELECT major, minor, short_id, released, eol
   FROM os_releases WHERE platform = 'debian' ORDER BY major DESC LIMIT 5;
   ```
   Expect **`major = 13`** and Machines dots for trixie hosts.

**Operational risks (call out in runbooks):**

- **`--system` + apt:** `apt upgrade osinfo-db` may undo a system import; prefer **`--local`** until the distro ships a new `osinfo-db`.
- **Automation:** Repeat import when adopting a new upstream `osinfo-db-*.tar.xz` (no Argus-specific updater).
- **If dates are correct in step 6 but `os_releases` still has no 13:** still a product issue (`rel_date == ""` skip no longer applies once osinfo is fixed); re-check server DB and `OsUpdate` logs.

**Out of scope for this ops plan:** changing Argus to download osinfo over HTTP (rejected in [2026-11-13-FIXED-os-updates.md](2026-11-13-FIXED-os-updates.md)); product fallback for empty `released` remains Phase 1 “product” bullet.

#### Phase 1c — Server package runs `osinfo-db-import` (implemented)

On **`argusrm-server`** install and upgrade (`configure`):

- **Debian:** [`debian/control`](../../../debian/control) **`Depends: osinfo-db-tools`**; [`debian/argusrm-server.postinst`](../../../debian/argusrm-server.postinst) runs **`osinfo-db-import --local --latest -v`**, non-fatal on failure (`|| :`) so offline installs still complete.
- **RPM:** [`packaging/rpm/argusrm.spec`](../../../packaging/rpm/argusrm.spec) **`Requires: osinfo-db-tools`** and the same import in **`%post`**.

Uses **`--local`** (overlay under `/etc`) so the distro `osinfo-db` package is not modified. Requires network at configure time when libosinfo has a newer release than the installed local overlay; `--latest` skips download when already current.

After upgrade, **restart `argusrm-server`** once host `osinfo-query` shows Debian 13 dates; the startup `OsUpdate` pass should ingest without deleting **`os_releases`** rows.

### LLM

- 🚫 Not old-server-only; `delete_me_when_no_server_older_than_0_1_157` irrelevant when hello ≥ 0.1.157.
- 🚫 Wrong track: blank OS/release **text** — user confirmed text is fine.
- ℹ️ 08:44 Texan trace (`os_status=-1`, `os_latest=12`) matches missing catalog row, not controller wire gap.
- ℹ️ 2026-12-23: Debian 13 release is real; gap is **stale `osinfo-db`** on server + `rel_date == ""` skip, not “trixie unreleased.”
- ℹ️ 2026-12-23: **Phase 1b** — manual upstream refresh via `osinfo-db-import --local` + GitLab tarball when not using the server package hook.
- ✔️ 2026-12-23: **Phase 1c** — `argusrm-server` postinst / RPM `%post` runs `osinfo-db-import --local --latest`; `Depends` / `Requires: osinfo-db-tools`.
- ✅ User confirmed the Debian OS status circle report done on 2026-12-23. Temporary `SystemInfo.vala` debug removed.
