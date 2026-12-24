# The Windows release build stops while compiling agent resources

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Windows build failed.

### Success scenario

- The `v0.1.159` Windows job compiles `argus-agent.exe` and writes `ArgusAgent-0.1.159-Setup.exe`.
- The release publish job can attach that installer.

### Current behavior

- What you said
  - Windows build failed.
- Tool calls
  - `gh run view 51366917559 --repo roojs/argusrm`
  - Downloaded job `158701490955` logs.
- Observable outcome
  - Tag `v0.1.159` Release run failed.
  - Debian, Fedora, and Android jobs succeeded.
  - Windows job `windows / windows` failed in **Build Argus RM**.
  - NSIS installer and publish were skipped.
  - GitHub Release `v0.1.159` is not published.

### Codebase observed behavior

- [`.github/workflows/x-windows.yml`](../../.github/workflows/x-windows.yml) installs MSYS2 UCRT64, then `meson compile -C build-windows ./agent/argus-agent:executable`.
- [`agent/meson.build`](../../agent/meson.build) compiles two GResources for the Windows agent: `argus-agent-icons` and `argus-agent-windows`.
- [`agent/windows/resources/argus-windows.gresource.xml`](../../agent/windows/resources/argus-windows.gresource.xml) packs `windows.css`.
- `v0.1.158` Windows used the same workflow, the same `glib2-2.90.3-1`, and the same `windows-2025-vs2026` image `20261213.340.1`, and those four `glib-compile-resources` steps succeeded.

### Debugging

#### Current debug output

- GitHub Actions job `158701490955`, run `51366917559`, 2026-12-23
  ```
  [1/109] Generating agent/argus-agent-icons_h with a custom command
  [2/109] Generating agent/argus-agent-icons_c with a custom command
  [3/109] Generating agent/argus-agent-windows_c with a custom command
  FAILED: [code=1] agent/argus-agent-windows.c
  "D:/a/_temp/msys64/ucrt64/bin/glib-compile-resources.exe" ".../argus-windows.gresource.xml" ... "--generate" "--target" "agent/argus-agent-windows.c" ...
  Can't open temp file: Failed to create file "D:\a\_temp\msys64\tmp\.ALVO03": Permission denied
  [4/109] Generating agent/argus-agent-windows_h with a custom command
  ...
  Compilation succeeded - 46 warning(s)
  ninja: build stopped: subcommand failed.
  ```
  - `icons_c` finished, so `D:\a\_temp\msys64\tmp` was writable for that process.
  - Header generation does not open a temp file, so `windows_h` continuing does not prove the temp directory was writable.
- Same run after `gh run rerun --failed`, 2026-12-23
  - Windows job succeeded. Publish attached `ArgusAgent-0.1.159-Setup.exe`.

#### Debug code added (remove when complete)

None.

### Proposed fix

No tree change. The same tag rebuilt cleanly on rerun.

- First Windows attempt failed in `glib-compile-resources` temp-file create.
- Rerun of the failed jobs on `v0.1.159` compiled the agent, published `ArgusAgent-0.1.159-Setup.exe`, and finished the GitHub Release.

### LLM

- ℹ️ Run: https://github.com/roojs/argusrm/actions/runs/51366917559
- ℹ️ Failed job: https://github.com/roojs/argusrm/actions/runs/51366917559/job/158701490955
- ℹ️ Successful predecessor: https://github.com/roojs/argusrm/actions/runs/50570575483/job/156041397285
- ℹ️ `glib-compile-resources --generate` calls `g_file_open_tmp` before writing the `.c` file.
- ℹ️ `HEAD` and `v0.1.159` are both `8f139ba`. `CHANGELOG.md` still says `0.1.159` Unreleased.
- ℹ️ `snappr-win` still does not resolve from this machine.
- ✔️ 2026-12-23: reran failed jobs on run `51366917559`. Windows, publish, and play-draft succeeded. Release assets include `ArgusAgent-0.1.159-Setup.exe`.
- 🚫 Do not treat the Vala unhandled-error warnings as the failure. Ninja stopped on the resource compile.
- 🚫 Do not edit OLLMchat. Windows already installed `libocrpc`/`libocsqlite` 1.4.28.
- 🚫 Do not add a TMPDIR workaround unless the same temp-file error returns.
