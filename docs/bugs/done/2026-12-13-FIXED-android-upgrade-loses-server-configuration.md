# Android update loses the saved server configuration
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 After installing the latest Android update, the app lost its configuration and no longer knew where the server was.
- 🔷 It is unclear whether Android removed the configuration or Argus stopped preserving it.
- 🔷 0.1.148 was released through the usual Play track, and installation trashed the current configuration.
- 🔷 The application id rename was a couple of versions ago. The install already on the phone was a Play version, so this update would not have changed the name. That conclusion is wrong.
- 🔷 The emulator reproduces it. The database is still on the device, and startup is not reading the server list.
- 🔷 The bug status does not show whether the emulator reproduced the wipe.
- 🔷 The emulator now has one connection, to this machine. Build an Android package, upgrade that install, and see whether the database stays.
- 🔷 Check whether the logging is enough to see what happens.
- 🔷 `no_backup` is a strange name. Persistent is the relevant property. This data does not need a backup.
- 🔷 The certificate files are sensitive. They must stay on the phone and not be left where something else can read them.
- 🔷 Use Android's `no_backup` directory. It survives the file refresh and is left out of backup.

### Success scenario

- An in-place update keeps the configured server address and existing registration. The app reconnects without asking the user to register again.
- That still holds when the new package carries a different asset fingerprint and refreshes `files/`.

### Current behavior

- Reproduction
  - Reproduced on `emulator-5554` on 2026-12-15.
  - The install was already configured with one server, `192.168.0.16`.
  - Package update from 0.1.148 (`versionCode` 1172) to 0.1.150 (`versionCode` 1174) left `files/argusrm/server.sqlite` and `files/argusrm/credentials/192.168.0.16.json` in place. Checksums matched the pre-install copies. `firstInstallTime` stayed 2026-12-13 12:26:53.
  - The new process then started on its own. Before it opened `server.sqlite`, that directory contained only `certs/`.
  - After startup the database, the credentials directory, `keep-me.txt`, and `argusrm-ca.pem` were gone. `registration.pem` and `registration.cer` had been written again. Startup logged `server rows=0` and `saved servers kept=0`.
  - The connection set up this morning on the emulator is gone. Register again after the fix, then upgrade once more, to confirm it survives.
- Logging before this run
  - Startup recorded `controller starting` and `config_dir` only. That could not show whether the database was present.
- What you said earlier
  - 0.1.148 went out through Play and the existing configuration was gone after installation.
  - The open window was version 0.1.148 and the registration page, headed **Not registered**.

### Codebase observed behavior

- [`controller/android/Application.vala`](../../controller/android/Application.vala) stores `server.sqlite` under `no_backup/argusrm`, the sibling of `files/` that backup skips.
- [`packaging/android/build-apk.sh`](../../packaging/android/build-apk.sh) writes a new 128 random bytes to `assets/afpr` on every package so Android recopies `files/`.
- [`.pixiewood/android/app/src/main/java/org/gtk/android/SystemFilesystem.java`](../../.pixiewood/android/app/src/main/java/org/gtk/android/SystemFilesystem.java) `doWriteResources` deletes every file under `getFilesDir()` when that fingerprint differs, then extracts assets again.

```java
File dir = context.getFilesDir();
cleanDirectory(dir);
copyFromAssets(context, "", dir);
```

- [`shared/android/ArgusApplication.java`](../../shared/android/ArgusApplication.java) calls `super.onCreate()` with no copy beforehand. The parent `onCreate` runs that refresh before the native controller starts.
- [`controller/android/Server.vala`](../../controller/android/Server.vala) stores the certificate material in `files/argusrm/credentials/<name>.json`. A missing file leaves the certificate fields empty.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) drops rows whose certificate fields are empty. No remaining row opens the unconfigured page.

### Debugging

#### Current debug output

- Source: `run-as` `cache/argusrm/controller.log` on `emulator-5554`, first start of 0.1.150 after `adb install -r`, 2026-12-15 09:13.

```
01:13:36.581126: G_LOG_LEVEL_MESSAGE : Application.vala:209: controller starting
01:13:37.811806: G_LOG_LEVEL_DEBUG : Application.vala:148: config before-open name=certs size=-1
01:13:37.812952: G_LOG_LEVEL_DEBUG : Application.vala:172: credential before-open missing
01:13:38.640129: G_LOG_LEVEL_DEBUG : Application.vala:185: server rows=0
01:13:38.640417: G_LOG_LEVEL_DEBUG : Application.vala:148: config after-open name=certs size=-1
01:13:38.640494: G_LOG_LEVEL_DEBUG : Application.vala:172: credential after-open missing
01:13:40.599080: G_LOG_LEVEL_DEBUG : Application.vala:243: controller activate config_dir=/data/user/0/org.roojs.argusrm_controller/files/argusrm version=0.1.150
01:13:44.041473: G_LOG_LEVEL_DEBUG : Bootstrap.vala:254: saved servers loaded=0
01:13:44.041944: G_LOG_LEVEL_DEBUG : Bootstrap.vala:264: saved servers kept=0
```

- Takeaway: the database was already gone before `SQ.Database` opened it. Startup did not delete the row. The directory had been emptied first.

#### Debug code added (remove when complete)

- Removed. The directory listing, server-row, and credential-file lines are gone. The existing `config_dir` line on activate remains.

### ✔️ Proposed fix

Store the controller configuration in `no_backup/argusrm` from the first write. There is no copy from `files/`. The one configured phone has already lost that directory, so a rescue copy would save nothing.

`no_backup/` is Android's directory beside `files/`. The asset refresh deletes `files/` and backup skips `no_backup/`. [`controller/android/Server.vala`](../../controller/android/Server.vala) and [`shared/Register.vala`](../../shared/Register.vala) already write beside `config_dir`, so the database and the certificates stay together.

#### [`controller/android/Application.vala`](../../controller/android/Application.vala)

#### Remove

```vala
			/* Internal files/, not external XDG_CONFIG_HOME. Native mkdir
			 * does not create directories on the external files tree. */
			var internal_share = GLib.Environment.get_system_data_dirs()[0];
			var internal_files = GLib.Path.get_dirname(internal_share);
			this.config_dir = GLib.Path.build_filename(internal_files, "argusrm");
```

#### Replace with

```vala
			/* no_backup/ sits beside files/. The asset refresh deletes
			 * files/ and Android backup skips no_backup/. Native mkdir
			 * does not create directories on the external files tree. */
			var internal_share = GLib.Environment.get_system_data_dirs()[0];
			var internal_files = GLib.Path.get_dirname(internal_share);
			var package_data = GLib.Path.get_dirname(internal_files);
			this.config_dir = GLib.Path.build_filename(
				package_data, "no_backup", "argusrm");
```

### LLM

- ✅ 2026-12-15: User confirmed closed.
- ✔️ 2026-12-15: Debug listing removed. Activate still logs `config_dir`.
- ✔️ 2026-12-15: Second upgrade on `emulator-5554` refreshed `files/afpr` at 09:36 and left `no_backup/argusrm/keep-me.txt` from 09:35. Both `no_backup` and `no_backup/argusrm` are mode `0700`. Startup logged `config_dir=.../no_backup/argusrm`.
- ✔️ 2026-12-15: Emulator upgrade reproduced the wipe. `adb install -r` of `app-arm64-v8a-debug.apk` 0.1.150 kept `server.sqlite` md5 `2889c0876f097da703cd7486e3ae1418` and `credentials/192.168.0.16.json` md5 `a4472c293f68d9074b30e8282ff33bed`. First launch logged an empty directory and `server rows=0`. `files/` then held a new `afpr` plus `geoid_map`, `images`, `share`, and `webkit`, all stamped 09:13.
- ℹ️ `org.gtk.android.RuntimeApplication.onCreate` calls `SystemFilesystem.writeResources` before `startRuntime`. That class is generated from the Pixie gtk-android Java. This turn does not edit it.
- 🚫 2026-12-15: No copy from `files/argusrm`. That copy was only a migration. One phone, and its saved files are already gone.
- ℹ️ `no_backup` is Android `Context.getNoBackupFilesDir()`. Auto Backup skips it. The generated manifest sets `android:allowBackup="true"` and has no backup rules. `files/` is in the default backup set, which is where the credential JSON lives today. A sibling named `persistent/` is still under the app data directory, so backup can include it. Other apps cannot read either directory. Credential JSON is mode `0600`. `run-as` can read a debug install and cannot read the Play build.
- ℹ️ Certificates for the saved server are `files/argusrm/credentials/<name>.json` (client certificate, private key, CA). `registration.pem` and `registration.cer` sit in the same directory. The sqlite file does not hold the PEM text. The 09:13 launch deleted the credentials directory with the database. Startup then wrote a new `registration.pem` and `registration.cer`.
- 🚫 Leaving `afpr` stable would only skip the refresh until the next asset change. The saved server still has to leave `files/`.
- 🚫 The 2026-12-14 relaunch of the same APK kept a planted database because `afpr` already matched, so `doWriteResources` did not run. That run did not contradict this one.
- ℹ️ Phone `SM_S9380`, adb `adb-R5CY134DA0W-LrNhQc._adb-tls-connect._tcp`. Screen capture at 08:58 showed **Not registered** on 0.1.148. Log excerpt saved outside the repo at `/tmp/argus-update-logcat.txt`.
- ℹ️ [How app updates work](https://developer.android.com/google/play/app-updates) (Android Developers): an update is accepted only when the application id matches and the signing certificate matches, or the new certificate has a valid proof-of-rotation. Otherwise the user must uninstall first, and uninstall erases the app's data. A normal update does not delete internal storage. Same conclusion on [Stack Overflow](https://stackoverflow.com/questions/51128655/does-updating-an-app-on-google-play-cause-the-current-versions-internal-storage).
- ℹ️ `allowBackup` does not clear data on update. This package has `ALLOW_BACKUP`. The install log says there was no restore. That rules out a backup restore as the wipe for this update.
- ℹ️ Signature flags `17` are `INSTALLED_DATA | AUTH` (`0x01 | 0x10`) on the v3 rotation lineage. The platform accepted the new certificate as allowed to keep the existing app data. The retain-data log line matches that. This update did not take the uninstall path.
- ℹ️ `v0.1.147`..`v0.1.148` in this repo adds `OLLMrpc.Daemon.rpc_register()` and sets `allow_resume` / `allow_reconnect` on the live RPC client. Neither runs before the saved-server check. The config directory and the certificate filter are unchanged.
- ℹ️ Emulator `emulator-5554` has a debuggable sideload of `org.roojs.argusrm_controller` 0.1.147 (`versionCode` 1171, installer null, first install 2026-12-13). `run-as` shows `files/argusrm/server.sqlite` at 12288 bytes and one `credentials/*.json` at 4224 bytes. `du` of that tree is about 1.2 MB of files. The same emulator still has `org.roojs.argus` 0.1.3, and that package has no `files/argusrm`. The two ids do not share a directory.
- 🚫 Do not extract `server.sqlite` or `credentials/` from the Play install. Those files hold the client certificate and private key. `run-as` failing on the release build is the intended wall. Do not sideload a debug build over this install, take an `adb backup`, or copy the directory out to see them.
- 🚫 Do not uninstall the Play app. That deletes the data directory Android retained.
- 🚫 2026-12-14: The rename explanation is spurious for this install. The previous app was already the Play package. The id change is two releases earlier and the package name did not change this morning.
- ✔️ 2026-12-14: User said to download the released Pixie packages. Moved `.pixiewood/pixie` to `.pixiewood/pixie-1.4.25` and ran `packaging/android/fetch-pixie-deps.sh`. `ocrpc.pc` and `ocsqlite.pc` are now 1.4.26.
- ✔️ 2026-12-14: `packaging/android/build-apk.sh` produced `app-arm64-v8a-debug.apk` versionName 0.1.148 versionCode 1172. `adb -s emulator-5554 install -r` succeeded. `firstInstallTime` stayed 2026-12-13 12:26:53. Package Manager logged `Retain data and using new`. Immediately after install, `server.sqlite` was still 12288 bytes and `credentials/*.json` was still 4224 bytes.
- ℹ️ After that process started, the window was the main menu on **Dashboard** with **Could not list libraries** / **No demo handler for ScriptRepository.list**. `files/argusrm/server.sqlite` and `files/argusrm/credentials` were gone. Left behind: `registration.pem`, `registration.cer`, and `certs/`. The emulator was not uninstalled.
- ℹ️ 2026-12-14 10:03, same process pid 17404: `files/argusrm` still has only `certs/`, `registration.pem`, and `registration.cer`. No `server.sqlite` anywhere under the app data directory or on external storage. `cache/argusrm/controller.log` is the three startup lines below. The process has that log open and does not have `server.sqlite` open.
- ℹ️ [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) `check()` loads non-deleted rows, keeps only `has_certificate`, and calls `Demo.Setup.open_unconfigured()` when that list is empty. That is the path that opened the demo window. The log does not record the file size or the row count at that read.
- ✔️ 2026-12-14: Planted a 21-byte `files/argusrm/server.sqlite` and a 7-byte `keep-me.txt`, force-stopped, and rebooted `emulator-5554`. Both sizes were unchanged after boot, before launch. After launch, `controller.log` reached `config_dir=.../files/argusrm` and both files were still 21 and 7 bytes. The zero-byte delete did not remove this file.
- ✔️ 2026-12-14: Replaced that with a real 12288-byte `server.sqlite` (one `server` row, name `dummy`, no certificates). `adb install -r` of the same debug APK left it at 12288 bytes. After launch it was still 12288 bytes. Startup did not delete this database.
- ℹ️ 2026-12-14: User stopped the file-extraction path. Do not treat an unread private directory as evidence that the saved server was absent before the update.
- ℹ️ `controller/android/Application.vala`, `controller/android/Server.vala`, `controller/dialog/Bootstrap.vala`, `controller/store/Server.vala`, `shared/SQT/Server.vala`, `packaging/android/pixiewood-argus.xml`.
