# Android search toggle focuses entry but IME keyboard never opens

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Serious usability bug on Android: on pretty much every location, when you tap the button to show search, focus goes to the search bar but you never get a keyboard.
- 🔷 This is not Google settings. The same behaviour is on the phone and on the emulator.
- 🔷 Enter IP address is broken now as well, so this may be a change in our code rather than search-only UI.
- 🔷 The IME branch check showed this is not a library problem. Argus code that we modified is what now keeps the keyboard from appearing.
- 🔷 A 29 December note that the keyboard was open is not the working record. The report about the keyboard showing and then shifting the screen is the indicator of when it did work.
- 🔷 Reports are frequently based on the version installed on the phone, which may lag behind the version being discussed.

### Success scenario

- On Android (`is_narrow`), tapping the search icon on any list page reveals the search row, focuses `Gtk.SearchEntry`, and the soft keyboard opens so the operator can type immediately.
- Enter IP address on Add a connection focuses the address entry and opens the soft keyboard.
- Dismissing search or pressing Back hides the search row and closes the keyboard without leaving a focused but idle entry.

### Current behavior

- What you said
  - On Android, search is behind a toggle on most narrow list pages.
  - Tapping that toggle puts focus in the search bar.
  - The soft keyboard does not appear, so search is unusable without an external keyboard.
  - The same failure is on the phone and on the emulator.
  - Enter IP address is also broken.
  - The IME branch is not the library cause. Look at Argus changes.
  - Use the keyboard-shift report as the last working record.
  - Treat installed phone versions as possibly older than the version a report is discussing.
- Tool calls
  - `adb devices -l`
  - `adb -s emulator-5554 shell dumpsys package org.roojs.argusrm_controller`
  - `adb -s emulator-5554` tap, `screencap`, `dumpsys input_method`, and `logcat` on the already-running emulator
  - Pull of the installed Argus APK and the GTK demo APK
  - `git log` / `git show` of Argus commits after the last recorded working keyboard
- Observable outcome
  - `adb devices -l` on 2026-12-31 lists only `emulator-5554`. No USB phone is attached.
  - Emulator package `org.roojs.argusrm_controller` is versionName **0.1.165**, lastUpdateTime **2026-12-30 10:45:10**, firstInstallTime **2026-12-28 15:06:47**.
  - Tasks search toggle reveals the search row and focuses the entry. `mInputShown=false`. Log shows `CLIP: IME onCreateInputConnection kind=GtkText`. There is no ImeTracker show request.
  - A tap on that focused search entry recreates the InputConnection. The keyboard still stays hidden.
  - Add a connection → Connect to machine by IP address focuses the IP entry. The keyboard stays hidden. A tap on that entry also leaves it hidden.
  - `adb input text` can type into the focused search field while the keyboard is hidden.
  - GTK demo **4.25.2** on the same emulator opens the keyboard when its search field is tapped.
  - The phone version currently installed is not recorded in this session.

### Codebase observed behavior

- Narrow search uses the same pattern on many pages: toggle reveals a `search_bar` box and calls `search.grab_focus()` when active.
- Example — [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala):

```vala
				search_toggle.toggled.connect(() => {
					search_bar.visible = search_toggle.active;
					if (search_toggle.active) {
						search.grab_focus();
					}
				});
```

- Same `search_toggle` + `grab_focus()` shape appears in (non-exhaustive): `Tasks.vala`, `Scripts.vala`, `Register/Current.vala`, `Monitoring/Services.vala`, `Monitoring/EditAssets.vala`, `Distributables.vala`, `Asset/SystemInfo.vala`, machine tabs (`Monitors`, `Programs`, `DebPackages`, `Users`, `Storage`, etc.), `PackageMachines.vala`, and other asset list tabs.
- [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) reveals the IP entry and calls `grab_focus()`. That click path was already present in the 0.1.164 tree.

```vala
			this.address_button.clicked.connect(() => {
				this.address_button.visible = false;
				this.address_box.visible = true;
				this.address_entry.grab_focus();
			});
```

- [`packaging/android/build-apk.sh`](../../packaging/android/build-apk.sh) now copies [`shared/android/ControllerActivity.java`](../../shared/android/ControllerActivity.java) and points the launcher activity at `org.roojs.argus.ControllerActivity`. That activity subclasses `ToplevelActivity`.
- [`shared/android/ControllerActivity.java`](../../shared/android/ControllerActivity.java) registers an `OnBackInvokedCallback` at priority `1000000` and sends Back to `nativeBack()`.

```java
		getOnBackInvokedDispatcher().registerOnBackInvokedCallback(
			1000000,
			new OnBackInvokedCallback() {
				@Override
				public void onBackInvoked() {
					GlibContext.runOnMain(ControllerActivity.this::nativeBack);
				}
			});
```

- [`controller/android/Window.vala`](../../controller/android/Window.vala) binds that Back handler. Back closes a visible dialog, closes the side menu, or restores the previous place. It does not show or hide the IME.
- [`.pixiewood/android/app/src/main/java/org/gtk/android/ToplevelActivity.java`](../../.pixiewood/android/app/src/main/java/org/gtk/android/ToplevelActivity.java) `setImeKeyboardState(true)` calls `WindowInsetsController.show(WindowInsets.Type.ime())`. GTK demo still uses `ToplevelActivity` as the launcher.
- The installed Argus manifest launcher is `org.roojs.argus.ControllerActivity`. GTK demo’s launcher is `org.gtk.android.ToplevelActivity`. Both use `windowSoftInputMode=adjustResize` and `enableOnBackInvokedCallback=true`.

### Debugging

#### Current debug output

- `emulator-5554` `dumpsys package org.roojs.argusrm_controller`, 2026-12-31
  ```
      versionCode=1189 minSdk=31 targetSdk=36
      versionName=0.1.165
      lastUpdateTime=2026-12-30 10:45:10
        firstInstallTime=2026-12-28 15:06:47
  ```
- `emulator-5554` Tasks search toggle, clean process, Gboard enabled
  ```
      mInputShown=false
  ```
  - Log excerpt from that toggle
  ```
  CLIP: IME onCreateInputConnection kind=GtkText
  ```
- `emulator-5554` GTK demo search tap after the 2026-12-31 09:14:19 demo rebuild
  ```
      mInputShown=true
  ```
  - ImeTracker recorded `SHOW_SOFT_INPUT_BY_INSETS_API`.
- `emulator-5554` `./scripts/android/test-search-keyboard.sh` on installed **0.1.165**
  ```
  keyboard stayed down versionName=0.1.165
  ```
  - Tasks search row opened. The entry was focused. The keyboard stayed down after the toggle and after a tap on the entry.
- `v0.1.164` `bash packaging/android/build-apk.sh`
  ```
  ../../controller/Session.vala:282.5-282.34: error: Assignment: Cannot convert from `string' to `OLLMrpc.Error?'
  Compilation failed: 7 error(s), 32 warning(s)
  ```
  - The current pixie sysroot has `ocrpc` **1.4.15**. Tag `v0.1.164` still assigns `connect_error` as a string.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Investigate
  - Create [`scripts/android/test-search-keyboard.sh`](../../scripts/android/test-search-keyboard.sh). It opens Tasks search on the emulator and exits 0 only when `mInputShown=true`.
  - Check out tags, build, install, and run that test. Diff the last tag that shows the keyboard against the first tag that does not.
  - Last recorded working keyboard is the screen-shift report: keyboard opened, then the header moved off screen.
  - That working record has two installed versions. The 2026-12-24 phone review was controller **0.1.159**. The 2026-12-28 emulator Phase 15 run was controller **0.1.164**, lastUpdateTime **2026-12-28 15:06:47**.
  - Do not treat a report date, changelog date, or tree `meson.build` version as the phone install. The phone install may lag.
  - Current failing emulator install is **0.1.165**, lastUpdateTime **2026-12-30 10:45:10**. The phone install for the current failure is unknown until the phone is attached or the user names that version.
  - Emulator regression window: installed **0.1.164** with keyboard shown, then installed **0.1.165** with keyboard missing.
  - Phone regression window stays open until the phone’s last working install and current install are named.
  - After the 2026-12-28 15:06 emulator install, the Android launcher change in tree is `ControllerActivity` from the 2026-12-29 Back commit, which bumped `meson.build` to **0.1.165**.
  - Confirm whether installed **0.1.165** is the first Argus APK that fails to show the IME, and whether `ControllerActivity` is the Argus change that blocks `setImeKeyboardState(true)`.
  - Overlay Back priority explains Back stealing from a visible IME. It is not yet shown to be the reason the IME never appears.
  - `grab_focus()` without an OSK activate explains a toggle that only focuses. It does not explain a tap on the already focused entry, which also fails in Argus and succeeds in GTK demo.

### LLM

- ℹ️ Opened 2026-12-30 from user report. Documentation-only so far. No product changes.
- ℹ️ Tree `meson.build` is **0.1.166**. Emulator install is **0.1.165**. Those are different.
- ℹ️ Emulator `firstInstallTime=2026-12-28 15:06:47` matches the 0.1.164 install that later showed the keyboard. `lastUpdateTime=2026-12-30 10:45:10` is the current 0.1.165 update.
- ℹ️ 2026-12-27 asked to install on the phone. `adb devices` then listed only the emulator.
- ℹ️ Last recorded phone controller version is **0.1.159** from the 2026-12-24 phone review. Later phone installs are not recorded in the reports checked this session.
- ℹ️ The 0.1.164 tree still launched `org.gtk.android.ToplevelActivity`. The installed 0.1.165 APK contains `ControllerActivity` and `Java_org_roojs_argus_ControllerActivity_nativeBack`.
- ℹ️ Commits after the working 2026-12-28 15:06 emulator install and still named 0.1.165: `1d7b390` (still meson 0.1.164), `8983828` (Back / `ControllerActivity`, meson 0.1.165), `a16060b` (narrow Scripts and Distributables).
- ℹ️ 2026-12-29 emulator screenshot with search focused and keyboard open used pid 12590, the same process as the 2026-12-28 0.1.164 keyboard-shift run. User said that 29 December open-keyboard note is not the working record.
- ℹ️ GTK demo 4.25.2 on this emulator shows the keyboard. User said the IME branch check ruled out a library cause.
- ℹ️ IME-branch helper `launch_demo` plus search tap at `(227,122)` showed the demo keyboard. ImeTracker logged `SHOW_SOFT_INPUT_BY_INSETS_API`.
- ℹ️ IME-branch `numeric-keyboard/text-area.sh` reached Spin Buttons and left the keyboard down on this emulator.
- ℹ️ Installed Argus `libgtk-4.so` and demo `libgtk-4.so` are different builds. Both export `gtk_im_context_activate_osk` and contain `setImeKeyboardState`.
- ℹ️ `scripts/android/test-search-keyboard.sh` failed on installed **0.1.165**.
- 💩 `ControllerActivity` is the global Android change between the working 0.1.164 emulator install and the failing 0.1.165 install. Need evidence that it blocks IME show, not only Back.
- 🚫 Do not treat emulator Gboard enable as the fix.
- ⏳ Tag bisect stopped at `v0.1.164`. That tag does not compile against the current pixie `ocrpc` **1.4.15**.
- ⏳ Phone current version and last working phone version are still unrecorded.
- ⏳ No proposal fences until the Argus change that blocks IME show is confirmed.
