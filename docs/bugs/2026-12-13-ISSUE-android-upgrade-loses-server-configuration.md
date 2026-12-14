# Android update loses the saved server configuration
**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 After installing the latest Android update, the app lost its configuration and no longer knew where the server was.
- 🔷 It is unclear whether Android removed the configuration or Argus stopped preserving it.
- 🔷 0.1.148 was released through the usual Play track, and installation trashed the current configuration.
- 🔷 The application id rename was a couple of versions ago. The install already on the phone was a Play version, so this update would not have changed the name. That conclusion is wrong.
- 🔷 The emulator reproduces it. The database is still on the device, and startup is not reading the server list.

### Success scenario

- An in-place Play update keeps the configured server address and existing registration. The app reconnects without asking the user to register again.
- If moving from the old sideload to Google Play requires a separate install, users have a documented way to move to Play and know whether they need to register again.

### Current behavior

- What you said
  - 0.1.148 went out through Play and the existing configuration was gone after installation.
- On the phone after that install
  - The open window is version 0.1.148 and the registration page, headed **Not registered**.
  - It is searching for a registration broadcast. It is not connecting to a saved server.
- Install recorded by Android
  - Package `org.roojs.argusrm_controller`, installer `com.android.vending`.
  - `versionName` 0.1.148, `versionCode` 1172.
  - First install 2026-12-12 10:39:48. Last update 2026-12-14 08:53:26.
  - Play logged the install as a returning user. Package Manager logged `Retain data and using new`.
  - Backup Manager logged no delayed restore for this package.
  - `org.roojs.argus` is not installed.
- Retained size
  - Disk stats still show about 3.7 MB of app data and 0.5 MB of cache for `org.roojs.argusrm_controller`.
  - The registration files on a configured debug install are about 16 KB, so this total does not show whether those files are inside the 3.7 MB.

### Codebase observed behavior

- [`packaging/android/pixiewood-argus.xml`](../../packaging/android/pixiewood-argus.xml) sets the application id to `org.roojs.argusrm_controller`. Commit `adc601c` changed it from `org.roojs.argus` at `v0.1.145`. `v0.1.148` does not change it again.
- [`controller/android/Application.vala`](../../controller/android/Application.vala) stores `server.sqlite` under the internal `files/argusrm` directory. `v0.1.147` to `v0.1.148` does not change that path.
- [`controller/android/Server.vala`](../../controller/android/Server.vala) stores the certificate material in `files/argusrm/credentials/<name>.json`. A missing file leaves the certificate fields empty and does not throw.
- [`controller/store/Server.vala`](../../controller/store/Server.vala) loads those files for every non-deleted row.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) drops rows whose certificate fields are empty. No remaining row opens the registration page headed **Not registered**.
- [`shared/SQT/Server.vala`](../../shared/SQT/Server.vala) `has_certificate` is true only when the private key, client certificate, and CA certificate are all non-empty.

### Debugging

#### Current debug output

- Source: `adb logcat` on the phone, 2026-12-14 08:53, Play install of versionCode 1172.

```
PackageManager: Update package org.roojs.argusrm_controller code path from /data/app/~~UEabupg-8sZP8nYQbSHjlw==/org.roojs.argusrm_controller-cQ_32jMwLeEktUjVYbQ6Ew== to /data/app/~~t_BSID3Wr_0rQ-0yRRfAAA==/org.roojs.argusrm_controller-c4t-ZGlRsZ3RdUA1EAY2-w==; Retain data and using new
BackupManagerService: No delayed restore requests for the given dependency: org.roojs.argusrm_controller
ActivityManager: Force stopping org.roojs.argusrm_controller appid=10668 user=0: killDueToPackageUpdate
```

- Takeaway: Android updated the same package and kept its data directory. It did not restore a backup over that directory.

- Source: `adb shell dumpsys package` and `dumpsys diskstats` on the same phone, after the app had opened.

```
versionCode=1172
versionName=0.1.148
lastUpdateTime=2026-12-14 08:53:26
installerPackageName=com.android.vending
firstInstallTime=2026-12-12 10:39:48
flags=[ HAS_CODE ALLOW_CLEAR_USER_DATA ALLOW_BACKUP KILL_AFTER_RESTORE ]
signatures=PackageSignatures{version:3, signatures:[679022e4], past signatures:[1a5d2a82 flags: 17, 85a2eea0 flags: 17, 679022e4 flags: 17]}
App Data Size for org.roojs.argusrm_controller: 3883008
```

- Takeaway: the Play app has been the same install since 12 Dec. The update was signed with a key-rotation lineage. App data was not reduced to an empty install. `run-as` failed because the Play build is not debuggable.

- Source: `run-as` `cache/argusrm/controller.log` on `emulator-5554`, process started 2026-12-14 09:49.

```
01:49:01.092301: G_LOG_LEVEL_MESSAGE : Application.vala:140: controller starting
01:49:05.822391: G_LOG_LEVEL_DEBUG : Application.vala:168: controller activate config_dir=/data/user/0/org.roojs.argusrm_controller/files/argusrm
```

- Takeaway: startup logged that directory and nothing about `server.sqlite` or the server list. After this start that directory has no `server.sqlite`.

#### Debug code added (remove when complete)

- None.

### Proposed fix

- No product code change yet. The application-id rename is not the cause of this morning's loss.
- `org.roojs.argus` became `org.roojs.argusrm_controller` in `v0.1.145` on 12 Dec. This phone's Play package was already `org.roojs.argusrm_controller` from its first install at 10:39 that day. The 0.1.148 install updated that same package.
- Package Manager kept the data directory. `v0.1.148` does not delete saved servers, move `files/argusrm`, or change the certificate check. The step that left **Not registered** on a retained directory is still unidentified.

### LLM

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
