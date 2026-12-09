# The build compiles the same sources many times

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 The build is up to about a thousand items and is taking a long time.
- 🔷 Write a bug about ways to cut that time: split things out, make libraries, or see what is wrong with the build.
- 🔷 Turn off the test build unless the tests are requested.

### Success scenario

- A default Linux `ninja` in `build/` does not compile test or probe binaries.
- `meson test -C build` still builds the programs registered with `test()`.
- A probe that is not registered still builds when its target is named.
- The installed programs (`argusrm-server`, both agents, both controllers) stay in the default build.

### Current behavior

- What you said: the build lists about a thousand items and takes a long time.
- `build/build.ninja` in this tree, counted 2026-12-09:
  - 1084 build edges.
  - 946 of those are C compiles (`c_COMPILER`).
  - 49 are `valac` invocations.
  - 45 are executable links.
  - 4 are static libraries.
- 324 distinct generated C names are compiled 946 times.
  - 622 of the 946 compiles are repeats of a name already compiled for another target.
- `ninja -t targets all` prints 2032 lines because each `valac` edge lists every generated file as its own target.
- The `.ninja_log` mixes many runs, so it is not a single build's wall time.
  - Individual controller objects in that log often take about 4 to 5 seconds each.

### Codebase observed behavior

- [`server/meson.build`](../../server/meson.build) puts the same `sources` list on the server binary and on nine test binaries (`allowlist`, `packages`, `monitoring-audit`, `monitoring-defaults`, `monitoring-issues`, `apt-url-sources`, `apt-depends`, `registration-certificate`, `registration-local-login`).
  - Each of those targets is its own `valac` run and its own set of about 44 object files.
  - Together with `argusrm-server` that is about 441 object compiles of one body of code.
- Two server tests already avoid that paste: `apt-catalog` and `apt-explicit-install` compile a few files and link `shared_server_dep`.
- [`shared/meson.build`](../../shared/meson.build) builds four static libraries whose sources overlap.
  - `libargus-shared-server.a` compiles the core (55 objects).
  - `libargus-shared-cli.a` compiles core plus register again (58 objects).
  - `libargus-shared.a` compiles core plus register plus the UI again (60 objects).
  - `libargus-shared-register.a` is only the register files (3 objects) and already links the server static lib.
- [`agent/meson.build`](../../agent/meson.build) compiles the Linux agent twice.
  - `argusrm-agent-gtk` is 28 objects.
  - `argusrm-agent` repeats that list with `linux/Application.cli.vala` and `linux/main.vala` (27 objects) and links `shared_cli_dep`.
- [`controller/meson.build`](../../controller/meson.build) is one executable of 99 objects.
  - `build/build.ninja` has one `vala_COMPILER` edge that lists every controller C file.
  - An edit to one controller `.vala` file regenerates that whole set, and every object compiles again.
- [`meson.build`](../../meson.build) `argus-rdp-relay-test` compiles `server_sources` again (48 objects) on top of the server copies above.
- The offering registration tests compile one ~20-file harness three times (`offering-registration`, `offering-accept-notify`, `registration-register-tls`).
- Server tests subclass public types such as [`server/Net/SslConnection.vala`](../../server/Net/SslConnection.vala) and [`server/Application.vala`](../../server/Application.vala). A library vapi can see those classes. Private members used by a test would not, and that has not been tried.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

Library splits stay below as later ideas. The change that is in the tree is the test opt-out.

### ✔️ Tests stay out of the default build

- Every uninstalled test, probe, and helper executable in [`meson.build`](../../meson.build), [`server/meson.build`](../../server/meson.build), [`controller/meson.build`](../../controller/meson.build), and [`tests/meson.build`](../../tests/meson.build) has `build_by_default: false`.
- The programs grid offtest resource has the same flag. The copy steps used only by tests were already off by default.
- `rdp-relay` lists `depends: rdp_desk`, because the desk path is a string and Meson would not otherwise build that helper for the test.
- Installed programs are unchanged.
- `meson test` builds `meson-test-prereq`, which is the registered test executables and their `depends`, separate from the default target.

#### Add

```meson
	build_by_default: false,
	install: false,
```

```meson
		test(
			'rdp-relay',
			rdp_relay_test,
			args: [rdp_desk.full_path(), sdl_freerdp.full_path()],
			depends: rdp_desk,
			timeout: 60,
		)
```

### 🚫 Phase 1 — Server sources compiled once

- Add one static library of the server `sources` list (not `main.vala`).
- `argusrm-server` links it and compiles `main.vala` only.
- Each test that currently pastes `sources` compiles only its test file and links the library, the same way `apt-catalog` already links `shared_server_dep`.
- Point `argus-rdp-relay-test` at that library instead of `server_sources`.
- If a test uses a member the vapi hides, record that file and stop. Do not widen visibility for the whole server to force the link.
- Expected drop on this phase: about 400 C compiles and about 10 `valac` runs.

### 🚫 Phase 2 — Shared libraries stack

- Keep `libargus-shared-server` and `libargus-shared-register` as the only compiles of core and register.
- `libargus-shared-cli` links those two and compiles no copies of their sources.
- `libargus-shared` links those two and compiles only `RegisterWindow.vala` and `Notice.vala`.
- Dependents must still receive every vapi those libraries already generate.
- Expected drop: about 110 C compiles and two large `valac` runs.

### 🚫 Phase 3 — One agent library, two mains

- One static library of the Linux agent sources that both binaries share.
- `argusrm-agent-gtk` and `argusrm-agent` each compile only the application file and `main` that differ.
- Expected drop: about 25 C compiles and one `valac` run of the agent list.

### 🚫 Phase 4 — Controller incremental rebuilds

- This phase does not shrink the clean build by much. It stops a one-file controller edit from compiling all 99 objects.
- First check whether a current Meson can run `valac` per file (fast vapi) for this project.
- If it cannot, split the controller into static libraries along the existing directories (`store/`, `tab/`, `dialog/`) so an edit rebuilds one library.
- Same visibility rule as Phase 1: if a split hides a member the caller uses, record it and stop rather than marking the world `public`.

### LLM

- ✔️ 2026-12-09: default build skips test and probe binaries (`build_by_default: false`). `ninja -C build -n all` reports no work. `all` is the four shared libraries plus `argusrm-server`, `argusrm-agent`, `argusrm-agent-gtk`, `argusrm-controller`, and `argusrm-controller-cli`. `meson-test-prereq` lists the registered tests and `argus-rdp-desk`. Library phases are not started.
- ℹ️ Counts before that change, from `build/build.ninja` (`c_COMPILER` 946, `vala_COMPILER` 49, `c_LINKER` 45, `STATIC_LINKER` 4, build edges 1084).
- ℹ️ Unique generated C stems 324. Extra compiles past the first of each stem: 622.
- ℹ️ Object counts per target: controller 99, shared GTK 60, shared CLI 58, shared server 55, server binary 45, nine server tests at 44, rdp relay 48, agent GTK 28, agent CLI 27, three offering harnesses at 20.
- 💩 ccache does not remove these repeats. Each `valac` run stamps that target's full type header into the generated C, so the same `.vala` file is not the same `.c` file across executables.
- 🚫 Adding more executables, or compiling each test with the full source list "so the types match", makes the thousand-item count worse.
- ℹ️ `docs/meson.build` must list the same sources for valadoc when a library move changes which files a target compiles. That update belongs with the phase that moves the files.
- ⏳ Wall-clock `ninja` before and after Phase 1 is not recorded yet. The `.ninja_log` clock restarts per run, so summing it is not one build.
- ✅ 2026-12-09: closed. Tests and probes stay out of the default build, and that build is fast enough. Phases 1–4 were not started.
