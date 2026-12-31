# Debian package fleet min and max need a sortable version

**Status:** ⏳

### User decisions required

- 💩 Should fleet min and max stay on SQLite, using a sort key written at sync, or should the fleet list pick min and max in Vala with `compare`?
- 💩 If a sort key is stored, is it a new column, with `version` left as osquery sent it?
- 💩 Which key shape: filename collate key of the current `compare` steps, integer columns per dotted part, or a packed string?

### User reported

- 🔷 Use `compare` for the fleet min and max version.
- 🔷 Normalize the data when it is first retrieved, and store the normalized data.
- 🔷 SQL currently ranks `1.1.100` below `1.1.99`.
- 🔷 Each dotted part could be two bytes, so depth 8 is a 16-byte value SQL can compare.
- 🔷 If versions are already split into numbers, SQLite might compare that series of numbers.
- 🔷 If a number is below 1000, store it as three digits. If it is 1000 or more, store the full digit string. Join the parts with no separators.
- 🔷 Numbers of 1000 or more are probably not sequential numbering.
- 🔷 Write up the discussion for review later.

### Success scenario

- Fleet `min_version` and `max_version` follow Debian order for epoch, `1.1.100` against `1.1.99`, and `1.2.3-10` against `1.2.3-4`.
- The controller still shows the original osquery `version` string.
- Versions differ still keeps a row when the fleet min and max disagree.

### Current behavior

- What you said
  - Use `compare` for min and max.
  - Normalize on first retrieve and store the normalized data.
  - `1.1.100` currently sorts below `1.1.99` in SQL.
  - Two bytes per dotted part, depth 8, 16-byte SQL compare.
  - After a numeric split, can SQLite compare the series of numbers.
  - Pad parts below 1000 to three digits, leave larger parts as the full digit string, join with no separators.
  - Numbers of 1000 or more are probably not sequential.
  - Write up the discussion for review later.
- Tool calls
  - Count dotted parts on `dpkg-query` for this host.
  - Count numeric and non-numeric parts, and parts of 1000 or more.
  - Run SQLite 3.46.1 row-value, `MIN` / `MAX`, JSON, and `ORDER BY` checks.
  - Encode sample versions with the three-digit pad and ask SQLite for `MIN` / `MAX` of that key.
  - Compare filename collation and plain string order for `1.1.100` against `1.1.99`.
- Observable outcome
  - Fleet list still uses SQLite `MIN` / `MAX` of `version || '-' || revision`.
  - `DebPackages.compare` exists. Fleet list does not call it.
  - No normalized sort key is stored.

### Codebase observed behavior

- [`shared/OSQuery/DebPackages.vala`](../../shared/OSQuery/DebPackages.vala) `compare` strips, compares epoch, pads eight `.0` parts, cuts `depth`, and uses filename collation.
- The same file `list` fills fleet `min_version` and `max_version` with SQLite `MIN` and `MAX` of `version || '-' || revision`.
- [`controller/filter/DebPackages.vala`](../../controller/filter/DebPackages.vala) Versions differ keeps a row when those two strings differ.
- Agent retrieve is `osqueryi --json`. Server `DebPackages.sync` stores the snapshot columns as they arrived.
- osquery `version` on this host is already the full Debian version, including epoch and revision.
  - `bash` `5.2.37-1.1ubuntu1`
  - `openssh-server` `1:9.9p1-3ubuntu3.2`
  - `dpkg` `1.22.18ubuntu2.2` with empty revision
- Joining `version` and `revision` repeats the revision when `version` already contains it.

### Discussion

#### Why SQL min and max are wrong today

- SQLite `MIN` / `MAX` use text order on the stored string.
- `1.1.100` is below `1.1.99` as text. Filename collation puts `1.1.100` above `1.1.99`.
- Epoch `1:9.9p1-3ubuntu3.2` against `9.9p1-3ubuntu3.2` is also text order, not Debian order.
- `compare` can rank two strings. SQLite cannot call it.

#### Depth 8

- Depth 8 was the test depth. No caller uses `DebPackages.compare` yet.
- `Daemon.compare` is only asked for depth 2 or 3.
- This host, 7069 installed packages, dotted parts after epoch:
  - 1 to 4 parts: 6432 packages
  - 5 to 7 parts: 630 packages
  - 8 parts: 3 packages
  - 9 to 13 parts: 4 packages
- Longest here: `node-write` and `node-flat-cache`, 13 parts.
- Depth 8 sees the test versions. It cuts those 13-part strings.

#### Compare crash and pad

- `.0.0.0.0` adds four parts. `"1.0"` plus that pad splits to six parts.
- Depth 8 sliced past the split. Meson `MALLOC_PERTURB_` made that a `SIGSEGV`.
- Current `compare` pads eight `.0` parts, so depth 8 stays inside the split.
- A pad sized from `depth` on every call was rejected as too slow for a large list.

#### Regex compile

- `compare` will run on many rows.
- Epoch regexes start as null and compile on first `compare`.
- `static construct` was rejected.
- try/catch around those fixed patterns was rejected.

#### Normalize at retrieve

- Doing the work once at sync is cheaper than reparsing every version on every fleet list.
- Older agents still send raw osquery rows, so the server has to write any stored key on `sync`.
- Rows already in the database need that key filled once, or on the next snapshot.
- Display should keep the osquery `version`. A padded or packed key is a poor UI string.

#### Two bytes per dotted part

- A two-byte integer holds 0 through 65535.
- Depth 8 would be 16 bytes. SQLite compares a `BLOB` byte by byte.
- A 64-bit `INTEGER` cannot hold eight 16-bit parts.
- This host:
  - 183 versions are digits and dots only
  - 6886 versions have a dotted part that is not a plain integer, because the split is on `.` and the hyphen stays in the part: `9-7ubuntu1`, `1.1ubuntu1`, `9.9p1-3ubuntu3.2`
  - 46 numeric parts are larger than 65535, mostly dates such as `20250708`
  - largest numeric part: `20210525003002` on `pencil`
- Two bytes cannot encode those Debian parts.

#### SQLite on a series of numbers

- This host has SQLite 3.46.1.
- SQLite has no built-in version-compare function.
- `(1, 1, 100) > (1, 1, 99)` is true. Row values compare left to right.
- `ORDER BY a, b, c` puts `1.1.99` before `1.1.100`.
- `MIN` and `MAX` take one scalar. `MAX((a, b, c))` is `row value misused`.
- `MIN` of the joined text `a || '.' || b || '.' || c` still returns `1.1.100`.
- A JSON array compares as text.
- Fleet min and max can still be picked in SQL after a numeric split:

```sql
SELECT name,
  (SELECT version FROM deb_packages AS inner_v
   WHERE inner_v.name = deb_packages.name
   ORDER BY a, b, c LIMIT 1) AS min_version,
  (SELECT version FROM deb_packages AS inner_v
   WHERE inner_v.name = deb_packages.name
   ORDER BY a DESC, b DESC, c DESC LIMIT 1) AS max_version
FROM deb_packages
GROUP BY name;
```

- That query needs every part stored as a number, missing parts filled as 0, and the same column count on every row.
- SQLite will not split `1.1ubuntu1` into those numbers.

#### Three-digit pad, larger parts left full, no separators

- Parts below 1000 become three digits. Parts of 1000 or more keep the full digit string. Parts are joined with no separators.
- `1.1.99` → `001001099`, `1.1.100` → `001001100`. SQLite `MIN` / `MAX` get that pair right.
- `999` → `999`, `1000` → `1000`. `"1000" < "999"`. SQLite `MIN` is `1000`.
- `1.999` → `001999`, `1.1000` → `0011000`. SQLite `MIN` is `0011000`.
- `1.2` → `001002`, `1.2.0` → `001002000`. Those keys differ, and `1.2` sorts first.
- The scheme needs every compared part to keep the same width. Crossing 1000 changes the width.

#### Are numbers of 1000 or more sequential

- Many large parts on this host are dates. 189 parts of 1000 or more are 8 digits.
- 36 parts of 1000 or more are not date-like. Sequential examples:
  - `chromium` `159.0.8154.112`
  - `google-chrome-stable` `133.0.6943.141`
  - `firebird4.0-common` `4.0.5.3140`
  - `teams` `1.5.00.23861`
  - `libfile-slurp-perl` `9999.32`
  - `liberror-perl` `0.17030`
  - `xsane` `0.999-12.2`
- Chrome and Chromium build numbers are sequential and already four digits.
- `8154` against `8200` still sorts as text, because both are four characters.
- The break is one machine on `999` and another on `1000` or `8154` in the same slot.
- `xsane` is on `0.999` here.

#### Filename collate key

- Current `compare` already builds a string whose `strcmp` order matches filename collation of the depth-cut version.
- Store that key at sync. Fleet `MIN` / `MAX` can run on the key. The reply still sends the original `version`.
- Filename collation still disagrees with `dpkg` on `1.0` against `1.0~rc1`, and on `1.0-0` against `1.0`.
- Depth still decides how much of the string enters the key.

### Debugging

#### Current debug output

- This host, `dpkg-query`, 2026-12-31
  - 7069 packages
  - max dotted parts 13
  - numeric-only versions 183
  - versions with a non-numeric dotted part 6886
  - versions with a numeric part of 100 or more: 333
  - numeric parts over 65535: 46

- SQLite 3.46.1

```text
SELECT (1, 1, 100) > (1, 1, 99);   -- 1
SELECT (1, 1, 99) > (1, 1, 100);   -- 0
SELECT MAX((1, 1, 100));           -- row value misused
MIN/MAX of '1.1.99' and '1.1.100' as text -- min 1.1.100, max 1.1.99
```

- Three-digit pad keys, SQLite `MIN` / `MAX`

```text
1.1.99  001001099
1.1.100 001001100
min 001001099  max 001001100

999  999
1000 1000
min 1000  max 999
```

- Filename collation

```text
collate_key 1.1.100 > 1.1.99
plain text  1.1.100 < 1.1.99
```

#### Debug code added (remove when complete)

- None.

### Proposed fix

- None chosen. The open choices are under **User decisions required**.
- [`docs/bugs/2026-12-31-FEATURE-debian-package-is-newer.md`](2026-12-31-FEATURE-debian-package-is-newer.md) holds the `compare` method that is already in the tree.

### LLM

- ℹ️ This file is the review write-up for the min/max and normalize discussion on 2026-12-31.
- ℹ️ `compare` lives in [`shared/OSQuery/DebPackages.vala`](../../shared/OSQuery/DebPackages.vala). Fleet `MIN` / `MAX` are still the joined-string query in `list`.
- 🚫 Do not treat the three-digit pad as safe for fleet compare. `999` against `1000` fails, and sequential parts of 1000 or more exist on this host.
- 🚫 Do not pack Debian parts as two-byte integers. Most versions here are not plain integers, and some numeric parts exceed 65535.
- ℹ️ SQLite can `ORDER BY` integer columns after a numeric split. It cannot `MIN` / `MAX` a row value.
- 💩 Depth for any stored key is still open. Depth 8 cuts 13-part versions on this host.
- Paths: `shared/OSQuery/DebPackages.vala`, `controller/filter/DebPackages.vala`, `docs/bugs/2026-12-31-FEATURE-debian-package-is-newer.md`.
