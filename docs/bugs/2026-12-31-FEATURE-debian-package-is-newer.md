# Debian package versions have no compare method

**Status:** ⏳

### User decisions required

- 💩 Fleet min and max: keep SQLite `MIN` / `MAX` on a sort key written at sync, or pick min and max in Vala with `compare` when the fleet list runs?
- 💩 If a sort key is stored, is it a new column, with `version` left as osquery sent it?

### User reported

- 🔷 Find the version compare method.
- 🔷 Update to a method like `is_newer(string version, int depth, bool debian = false)`, with an optional Debian epoch strip, then the same dotted depth and filename collation.
- 🔷 This method is for comparing Debian versions. It does not need to support anything else.
- 🔷 It is not for the daemon. It is for Debian package comparisons.
- 🔷 The Debian Policy walk is too nasty. Keep something close to the pasted `is_newer`, which was relatively clean.
- 🔷 Explain in the comments what the method is doing. The rewrite still does not look like the pasted version.
- 🔷 Do not add noise to the function. Use the method that was pasted. Do not reinterpret it.
- 🔷 Build a simple test suite for it.
- 🔷 The method is called `compare`, not `is_newer`.
- 🔷 Drop the Debian option. The original design mixed both shapes. This method is Debian only.
- 🔷 Compare will run on a large number of items. Precompile the regexes. Filling the pad on each call is too slow.
- 🔷 Do not use `static construct` for those regexes. Initialize them as null and compile them on first use.
- 🔷 Do not wrap that compile in try/catch.
- 🔷 Use `compare` for the fleet min and max version.
- 🔷 Normalize the data when it is first retrieved, and store the normalized data.
- 🔷 SQL currently ranks `1.1.100` below `1.1.99`. Each dotted part could be two bytes, so depth 8 is a 16-byte value SQL can compare.
- 🔷 Write up the discussion for review later.

### Success scenario

- `OLLMrpc.Daemon.compare` is unchanged. Hello and the patch-depth feature gates still call it.
- `DebPackages` has `compare`.
- `compare` returns `1` when this row is newer, `-1` when it is older, and `0` when the compared parts match.
- A version with epoch `1:` is newer than the same upstream with no epoch.
- `meson test -C build debpackages-compare` passes.

### Current behavior

- What you said
  - Find the version compare method.
  - Update to use something like `is_newer` with a Debian flag.
  - The method is for Debian package comparisons, not for the daemon, and it does not need to support other version shapes.
  - The Debian Policy walk is too nasty. Keep something close to the pasted `is_newer`.
  - Explain in the comments what the method is doing. The rewrite still does not look like the pasted version.
  - Do not add noise to the function. Use the method that was pasted. Do not reinterpret it.
  - Build a simple test suite for it.
  - The method is called `compare`, not `is_newer`.
  - Drop the Debian option. This method is Debian only.
  - Permissions are fixed.
  - Why report a segfault. What am I supposed to do about it.
- Tool calls
  - Read `OLLMrpc.Daemon.compare` in `/home/alan/gitlive/OLLMchat/libocrpc/Daemon.vala`.
  - Read `DebPackages.list` min and max SQL, `PackageMachine.machines`, and the Debian Versions differ filter.
  - Sample `osqueryi` `deb_packages` on this host.
  - Run `dpkg --compare-versions` and GLib filename collation on those version strings.
  - Run `meson test -C build debpackages-compare --print-errorlogs`.
  - Run `build/tests/argus-debpackages-compare` with and without `MALLOC_PERTURB_`.
  - Run gdb on that binary with `MALLOC_PERTURB_=196`.
- Observable outcome
  - `DebPackages.compare` is in the tree.
  - After the permission fix, `meson test -C build debpackages-compare` rebuilt and then `killed by signal 11 SIGSEGV`. The test printed nothing.
  - The same binary without `MALLOC_PERTURB_` printed `ok debpackages-compare`.
  - After the pad change, `meson test -C build debpackages-compare` is `OK`. `MALLOC_PERTURB_=196` on the binary also prints `ok debpackages-compare`.

### Codebase observed behavior

- [`/home/alan/gitlive/OLLMchat/libocrpc/Daemon.vala`](/home/alan/gitlive/OLLMchat/libocrpc/Daemon.vala) `compare` is the RPC hello compare. Depth 2 is the API check. Depth 3 is the patch number. Argus hello and feature gates call that method.

```41:47:/home/alan/gitlive/OLLMchat/libocrpc/Daemon.vala
		public int compare(string version, int depth)
		{
			var ours = string.joinv(".", (this.version + ".0.0.0.0").split(".")[0:depth]);
			var theirs = string.joinv(".", (version + ".0.0.0.0").split(".")[0:depth]);
			var order = GLib.strcmp(ours.collate_key_for_filename(), theirs.collate_key_for_filename());
			return order > 0 ? 1 : order < 0 ? -1 : 0;
		}
```

- [`shared/OSQuery/DebPackages.vala`](../../shared/OSQuery/DebPackages.vala) `compare` strips, compares epoch, then cuts `depth` dotted parts and uses filename collation.

```455:481:shared/OSQuery/DebPackages.vala
		public int compare(string version, int depth)
		{
			var a = this.version.strip();
			var b = version.strip();

			if (DebPackages.epoch_head == null) {
				DebPackages.epoch_head = new GLib.Regex("^[0-9]+:", GLib.RegexCompileFlags.OPTIMIZE);
				DebPackages.epoch_rest = new GLib.Regex("^[^:]+:", GLib.RegexCompileFlags.OPTIMIZE);
			}

			var ea = DebPackages.epoch_head.match(a) ?
				int.parse(a.split(":", 2)[0]) : 0;
			var eb = DebPackages.epoch_head.match(b) ?
				int.parse(b.split(":", 2)[0]) : 0;
			if (ea != eb) {
				return ea > eb ? 1 : -1;
			}
			var pa = DebPackages.epoch_rest.split(a);
			var pb = DebPackages.epoch_rest.split(b);
			a = pa.length > 1 ? pa[1] : a;
			b = pb.length > 1 ? pb[1] : b;

			var ours = string.joinv(".", (a + ".0.0.0.0.0.0.0.0").split(".")[0:depth]);
			var theirs = string.joinv(".", (b + ".0.0.0.0.0.0.0.0").split(".")[0:depth]);
			var order = GLib.strcmp(ours.collate_key_for_filename(), theirs.collate_key_for_filename());
			return order > 0 ? 1 : order < 0 ? -1 : 0;
		}
```

- [`tests/debpackages-compare.vala`](../../tests/debpackages-compare.vala) first case is `row.compare("1.0", 8)`.
- [`shared/OSQuery/DebPackages.vala`](../../shared/OSQuery/DebPackages.vala) `list` fills fleet `min_version` and `max_version` with SQLite `MIN` and `MAX`.

```235:236:shared/OSQuery/DebPackages.vala
						MIN(deb_packages.version || '-' || deb_packages.revision) AS min_version,
						MAX(deb_packages.version || '-' || deb_packages.revision) AS max_version,
```

- [`controller/filter/DebPackages.vala`](../../controller/filter/DebPackages.vala) Versions differ keeps a row when `min_version` and `max_version` are unequal strings.
- [`server/SQV/PackageMachine.vala`](../../server/SQV/PackageMachine.vala) `machines` sends Debian `version || '-' || revision`.
- osquery `deb_packages.version` on this host already holds the full Debian version, including epoch and revision. `revision` is the Debian revision alone.
  - `bash` `5.2.37-1.1ubuntu1` / `1.1ubuntu1`
  - `openssh-server` `1:9.9p1-3ubuntu3.2` / `3ubuntu3.2`
  - `firefox` `147.0+build1-0ubuntu0.25.04.1~mt1` / `0ubuntu0.25.04.1~mt1`
  - `dpkg` `1.22.18ubuntu2.2` with an empty revision
- The sketched method, with depth 3, cuts on `.` before the compare. On those osquery strings that cut drops the revision.
  - `5.2.37-1.1ubuntu2` and `5.2.37-1.1ubuntu1` both become `5.2.37-1`. `is_newer` is false. `dpkg` says the first is newer.
  - `1.22.18ubuntu2.10` and `1.22.18ubuntu2.2` both become `1.22.18ubuntu2`. `is_newer` is false. `dpkg` says `.10` is newer.
- The same sketch with the epoch strip and no depth cut, comparing the rest with filename collation, matches `dpkg` on those Ubuntu strings. It still disagrees with `dpkg` here:
  - `1.0` against `1.0~rc1`. `dpkg` says `1.0` is newer. Filename collation says `1.0~rc1` is newer.
  - `1.0-0` against `1.0`. `dpkg` says they are equal. Filename collation says `1.0-0` is newer.

### Debugging

#### Current debug output

- This host, `osqueryi --json` `deb_packages`, 2026-12-31

```text
bash            5.2.37-1.1ubuntu1                         revision 1.1ubuntu1
openssh-server  1:9.9p1-3ubuntu3.2                        revision 3ubuntu3.2
firefox         147.0+build1-0ubuntu0.25.04.1~mt1         revision 0ubuntu0.25.04.1~mt1
dpkg            1.22.18ubuntu2.2                          revision empty
```

- `dpkg --compare-versions`

```text
1.2.3-10 gt 1.2.3-4
1.0 gt 1.0~rc1
1:9.9p1-3ubuntu3.2 gt 9.9p1-3ubuntu3.2
1.22.18ubuntu2.10 gt 1.22.18ubuntu2.2
1.0-0 eq 1.0
```

- gdb, `MALLOC_PERTURB_=196 build/tests/argus-debpackages-compare`, before the pad change

```text
Program received signal SIGSEGV, Segmentation fault.
#0  __strlen_avx2 ()
#1  _vala_g_strjoinv (separator=".", str_array=..., str_array_length1=8)
#2  argus_shared_os_query_deb_packages_compare (..., version="1.0", depth=8) at ../shared/OSQuery/DebPackages.vala:470
#3  deb_packages_compare_test_main () at ../tests/debpackages-compare.vala:29
```

- `meson test -C build debpackages-compare --print-errorlogs`, after the pad change

```text
1/1 debpackages-compare OK              0.04s
```

#### Debug code added (remove when complete)

- None.

### Proposed fix

Leave `OLLMrpc.Daemon.compare` alone.

Add `compare` on [`shared/OSQuery/DebPackages.vala`](../../shared/OSQuery/DebPackages.vala). Same locals, epoch strip, depth cut, and filename collation as the paste. Always treat the strings as Debian versions. Return `1`, `0`, or `-1`, the same as `OLLMrpc.Daemon.compare`.

Keep the epoch regexes as null statics. Compile them on the first `compare`. Pad with the constant `.0.0.0.0.0.0.0.0` so the `[0:depth]` slice stays inside the split for depth 8.

`GLib.Regex` is the coding-standards prefix. Method braces sit on their own lines.

Add [`tests/debpackages-compare.vala`](../../tests/debpackages-compare.vala) and register `debpackages-compare`.

Do not change fleet `MIN` / `MAX` in this change unless that call site is chosen.

#### ✔️ Add — `compare` on `DebPackages`, after the `leaf` property

The pasted steps, Debian only, named `compare`. Regexes compile once. Pad is eight zeros.

```vala
		public int compare(string version, int depth)
		{
			var a = this.version.strip();
			var b = version.strip();

			if (DebPackages.epoch_head == null) {
				DebPackages.epoch_head = new GLib.Regex("^[0-9]+:", GLib.RegexCompileFlags.OPTIMIZE);
				DebPackages.epoch_rest = new GLib.Regex("^[^:]+:", GLib.RegexCompileFlags.OPTIMIZE);
			}

			var ea = DebPackages.epoch_head.match(a) ?
				int.parse(a.split(":", 2)[0]) : 0;
			var eb = DebPackages.epoch_head.match(b) ?
				int.parse(b.split(":", 2)[0]) : 0;
			if (ea != eb) {
				return ea > eb ? 1 : -1;
			}
			var pa = DebPackages.epoch_rest.split(a);
			var pb = DebPackages.epoch_rest.split(b);
			a = pa.length > 1 ? pa[1] : a;
			b = pb.length > 1 ? pb[1] : b;

			var ours = string.joinv(".", (a + ".0.0.0.0.0.0.0.0").split(".")[0:depth]);
			var theirs = string.joinv(".", (b + ".0.0.0.0.0.0.0.0").split(".")[0:depth]);
			var order = GLib.strcmp(ours.collate_key_for_filename(), theirs.collate_key_for_filename());
			return order > 0 ? 1 : order < 0 ? -1 : 0;
		}
```

### LLM

- ℹ️ `Daemon.compare` lives in OLLMchat `libocrpc`. This feature stays in Argus.
- 🚫 Do not put this method on `OLLMrpc.Daemon`.
- 🚫 Do not replace this with a Debian Policy character walk unless asked. That version was rejected as too nasty.
- 🚫 Do not rewrite the pasted method. Depth stays as given.
- ℹ️ Depth 3 cuts `1.22.18ubuntu2.10` at the second Ubuntu number. That is the pasted method. Callers choose `depth`.
- ℹ️ Filename collation disagrees with `dpkg` on `~` and on `1.0-0` against `1.0`.
- ℹ️ First meson run after the permission fix: `1/1 debpackages-compare FAIL ... killed by signal 11 SIGSEGV`.
- ℹ️ Root cause: Vala `[0:depth]` does not clamp. `"1.0.0.0.0.0".split(".")` has six parts. `joinv` was told length 8. With `MALLOC_PERTURB_` the extra slots were `0xc4`. `strlen` crashed.
- ℹ️ Bare run without perturb printed `ok` because leftover memory happened not to crash. Meson sets `MALLOC_PERTURB_`, so the test failed there.
- ✔️ Pad is `depth` copies of `.0`. Slice `[0:depth]` is in range. Test passes.
- ✔️ Epoch regexes compile once. Pad is the constant eight-zero string. `meson test -C build debpackages-compare` is OK.
- ✔️ Regex statics start as null and compile on first `compare`. No `static construct`. No try/catch.
- 💩 A later fleet list could load the distinct `version` values and pick min and max with `compare`. SQLite `MIN` / `MAX` cannot call this method.
- Paths: `shared/OSQuery/DebPackages.vala`, `tests/debpackages-compare.vala`, `server/SQV/PackageMachine.vala`, `controller/filter/DebPackages.vala`, `docs/rpc-commands.md`.
- ℹ️ Min/max and normalize discussion: [`docs/bugs/2026-12-31-FEATURE-debian-package-version-sort.md`](2026-12-31-FEATURE-debian-package-version-sort.md).
