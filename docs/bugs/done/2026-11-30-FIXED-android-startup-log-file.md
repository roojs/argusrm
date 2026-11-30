# Android controller startup does not create the GLib debug log file

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Starting the application should instantly log to the log file using GLib debug, and it does not.
- 🔷 Without that log we cannot tell what is going on on the phone.
- 🔷 Llama chat was assumed to have valid logging, and this was supposed to copy that layout. That was never really checked.

### Success scenario

- Cold start of `org.roojs.argus` on the phone creates the log file before any later registration work.
- The file’s first line is the constructor `GLib.message` (`controller starting`).
- A following `GLib.debug` from `activate` is in the same file.
- If the file cannot be opened, that failure is visible in logcat.

### Current behavior

- What you said
  - Startup should write the GLib debug log immediately, and it does not.
  - OLLMchat was the layout this was copied from, and that logging was never checked.
- On device (`SM-S9380`, `org.roojs.argus`, build installed 2026-11-30 09:41)
  - `main()` runs (`GTK Runtime: Calling main()`).
  - The window comes up.
  - External `files/cache/argusrm/controller.log` is not created.
  - Logcat has no `controller starting` and no `FAILED TO OPEN DEBUG LOG FILE`.
- After the directory was created from outside the app, a relaunch wrote the file at once.
  - First line: `controller starting`.
  - Later line: `G_LOG_LEVEL_DEBUG` `controller activate config_dir=...`.
  - Logcat still had neither line.
- Cold start again after deleting `files/cache`
  - `Calling main()` at 10:28:39.
  - `files/cache` was still absent.

### Codebase observed behavior

- [`controller/android/Application.vala`](../../../controller/android/Application.vala) installs `GLib.Log.set_default_handler` in the constructor, then calls `GLib.message("controller starting")`. `activate` calls `GLib.debug`.
- The handler writes every level that reaches it. Stderr is only for `debug_on` or critical. `debug_on` is never set. `fprintf(stderr)` is not GTK’s printerr handler, so a failed open does not reach logcat.
- Log directory is `dirname(get_user_data_dir())/cache/argusrm`. GDK’s `XDG_DATA_HOME` is external `files/share`, so this is external `files/cache/argusrm/controller.log`.
- The Android controller is not built with `G_LOG_USE_STRUCTURED`. The installed `libargus-controller.so` calls `g_log` for that startup message (`G_LOG_LEVEL_MESSAGE`, `0x20`). GLib 2.91 `g_logv` calls the default handler for that path. `GLib.debug` is not dropped before the handler.
- GDK (`gdkandroidruntime.c`) installs its own default handler and `g_log_set_writer_func` before `main`. The writer cannot be replaced. Structured messages go to logcat. This app’s `g_log` calls do not.
- [`OLLMchat/libollmchat/ApplicationInterface.vala`](../../../../OLLMchat/libollmchat/ApplicationInterface.vala) `debug_log` is the layout: lazy file under `~/.cache/ollmchat/{app}.debug.log`, stderr only when `debug_on`.
- [`OLLMchat/ollmapp/Application.vala`](../../../../OLLMchat/ollmapp/Application.vala) installs that handler in the desktop constructor.
- [`OLLMchat/ollmapp/android/OllmchatWindow.vala`](../../../../OLLMchat/ollmapp/android/OllmchatWindow.vala) `main` does not install a file handler. It sets a stderr handler only when `debug_on` (`--debug` / touch-debug). Android OLLMchat does not write a startup log file.
- On this phone GDK leaves `HOME=/data` and does not set `XDG_CACHE_HOME`. `get_user_cache_dir()` is not a usable cache directory. `XDG_DATA_DIRS` is internal `/data/user/0/org.roojs.argus/files/share`. The platform cache directory `/data/user/0/org.roojs.argus/cache` already exists. The same process creates directories under internal `files/` (asset tree at install). It does not create new directories under external `files/`.

### Debugging

#### Current debug output

- Source: phone external `files/cache/argusrm/controller.log`, 2026-11-30 10:26, after that directory was created outside the app and Argus was relaunched. `adb shell cat` of that path.
  - Takeaway: once the directory exists, `GLib.message` and `GLib.debug` are written immediately, and they do not show in logcat.

```text
02:26:01.164269: G_LOG_LEVEL_MESSAGE : Application.vala:122: controller starting
02:26:01.258617: G_LOG_LEVEL_MESSAGE : android pair: bound
02:26:01.272458: G_LOG_LEVEL_WARNING : Application.vala:130: Could not create the configuration directory
02:26:01.277534: G_LOG_LEVEL_DEBUG : Application.vala:147: controller activate config_dir=/storage/emulated/0/Android/data/org.roojs.argus/files/etc/argusrm
02:26:01.310156: G_LOG_LEVEL_CRITICAL : argus_controller_sqt_server_query: assertion 'db != NULL' failed
02:26:01.310207: G_LOG_LEVEL_CRITICAL : sq_query_selectWhere: assertion 'self != NULL' failed
```

- Source: same phone, cold start 2026-11-30 10:28:39 after `rm -rf` of external `files/cache`. `adb logcat` plus `ls` of external `files/`.
  - Takeaway: `main()` runs and the log directory is still missing.

```text
11-30 10:28:39.083  6866  6913 D GTK Runtime: Calling main()
```

```text
/storage/emulated/0/Android/data/org.roojs.argus/files:
argusrm
run-log-probe
```

- Source: throwaway probe file still on the phone, external `files/argusrm/controller.debug.log`, 2026-11-30 09:21. Not produced by the current `Application` handler.
  - Takeaway: a handler of this shape can write `GLib.debug` on this phone when the directory already exists. `HOME` is `/data`.

```text
01:21:59.982300: G_LOG_LEVEL_MESSAGE : LogProbeApplication.vala:26: android-log-probe start
01:21:59.982473: G_LOG_LEVEL_MESSAGE : LogProbeApplication.vala:27: user_data=/storage/emulated/0/Android/data/org.roojs.argus/files/share
home=/data
private=/storage/emulated/0/Android/data/org.roojs.argus/files
data_dir=/storage/emulated/0/Android/data/org.roojs.argus/files/argusrm
cache_log=/storage/emulated/0/Android/data/org.roojs.argus/files/argusrm/controller.debug.log
01:21:59.982483: G_LOG_LEVEL_DEBUG : LogProbeApplication.vala:28: android-log-probe debug line
01:21:59.982491: G_LOG_LEVEL_WARNING : LogProbeApplication.vala:29: android-log-probe warning line
```

#### Debug code added (remove when complete)

- None added for this report. The `controller starting` and `controller activate` lines are already in [`controller/android/Application.vala`](../../../controller/android/Application.vala).

### ✅ Proposed fix

Why

- The handler and `g_log` path already write `GLib.debug` as soon as the file can be opened.
- The file is never created on a cold start because `DirUtils.create_with_parents` does not create external `files/cache/argusrm` from this app process. `fopen` then fails. The error uses `stderr.printf`, which logcat does not show.
- The same failure shows up once a log exists: `Could not create the configuration directory` for external `files/etc/argusrm`.
- Internal `/data/user/0/org.roojs.argus/cache` is the platform cache directory, not config, and it already exists. Sibling internal `files/` is where this process successfully creates directories.

#### Replace with

`controller/android/Application.vala` — log directory and open failure.

```vala
			debug_log_in_progress = true;
			if (debug_log_file == null) {
				/* XDG_DATA_HOME is external files/share. Native mkdir does not
				 * create a new directory there. XDG_DATA_DIRS is internal
				 * files/share; the platform cache dir is its grandparent's cache/. */
				var internal_share = GLib.Environment.get_system_data_dirs()[0];
				var internal_files = GLib.Path.get_dirname(internal_share);
				var log_dir = GLib.Path.build_filename(
					GLib.Path.get_dirname(internal_files), "cache", "argusrm");
				var log_file_path = GLib.Path.build_filename(log_dir, "controller.log");
				if (GLib.DirUtils.create_with_parents(log_dir, 0700) != 0) {
					GLib.printerr("ERROR: FAILED TO CREATE DEBUG LOG DIR: %s (%d)\n",
						log_dir, GLib.errno);
				}
				debug_log_file = GLib.FileStream.open(log_file_path, "w");
				if (debug_log_file == null) {
					GLib.printerr("ERROR: FAILED TO OPEN DEBUG LOG FILE: %s (%d)\n",
						log_file_path, GLib.errno);
					debug_log_in_progress = false;
					return;
				}
			}
```

### LLM

- ℹ️ Phone: `adb-R5CY134DA0W-LrNhQc._adb-tls-connect._tcp`, package `org.roojs.argus`, versionName `0.1.3`. GLib from pixie is 2.91.0.
- ℹ️ `run-as org.roojs.argus mkdir` on external `files/` succeeds (`runas_app`). The app process is `untrusted_app_34`. No `avc` denial was in logcat. Errno from the app’s `mkdir` was not captured because the failure string never reaches logcat.
- ℹ️ Disassembly of `argus_controller_application_construct` in `libargus-controller.so`: `g_log_set_default_handler` then `g_log` of `Application.vala:122: controller starting`. `activate` also calls `g_log`.
- ℹ️ Do not call `g_log_set_writer_func` from the app. GDK already installed the only writer. A second call aborts.
- ℹ️ Do not set `G_MESSAGES_DEBUG` or `Log.set_debug_enabled` for this. `g_debug` already reaches the handler.
- ℹ️ External `files/run-log-probe` is an empty file left from an earlier probe. Current `main` does not read it.
- ℹ️ Config-directory creation on external `files/etc/argusrm` fails the same way. Out of scope here except as evidence. Enrollment still needs that directory.
- ✔️ Log directory fence is in [`controller/android/Application.vala`](../../../controller/android/Application.vala).
- ✔️ `config_dir` is internal `files/argusrm` (`get_system_data_dirs()[0]` parent + `argusrm`), not external `files/etc/argusrm`. Certificate, sqlite, CA pem, and credential JSON paths that used `get_user_config_dir()` now use `app.config_dir`.
- ✅ User confirmed 2026-11-30. Process 8326 wrote `cache/argusrm/controller.log` (290466 bytes). First line `02:36:50` `controller starting`. Next line `controller activate config_dir=/data/user/0/org.roojs.argus/files/argusrm`. `files/argusrm/` exists, with `certs/` and `client.pem`, `client-key.pem`, `client.csr`. `server.sqlite` was not in that listing.
