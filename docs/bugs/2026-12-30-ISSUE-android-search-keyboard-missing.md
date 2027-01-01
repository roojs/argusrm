# Android search toggle focuses entry but IME keyboard never opens

**Status:** ⏳

### User decisions required

None.

### Current conclusions

- Pixie GTK **4.25.2-20270101-pixie** shows the keyboard after a tap on the focused IP entry.
- The same build still leaves the keyboard down after Enter IP address `grab_focus()`.
- GTK **4.25.1** showed the keyboard on that `grab_focus()` path.

### User reported

- 🔷 Serious usability bug on Android: on pretty much every location, when you tap the button to show search, focus goes to the search bar but you never get a keyboard.
- 🔷 This is not Google settings. The same behaviour is on the phone and on the emulator.
- 🔷 Enter IP address is broken now as well, so this may be a change in our code rather than search-only UI.
- 🔷 The IME branch check showed this is not a library problem. Argus code that we modified is what now keeps the keyboard from appearing.
- 🔷 A 29 December note that the keyboard was open is not the working record. The report about the keyboard showing and then shifting the screen is the indicator of when it did work.
- 🔷 Reports are frequently based on the version installed on the phone, which may lag behind the version being discussed.
- 🔷 Reuse the GitHub release APKs for the version tests.
- 🔷 The sign-up flow on the standardized emulator does not need Tesseract.
- 🔷 Older versions had bugs with the sidebar pulling out, so the script may not work perfectly on those versions. The older APK that was just installed showed the keyboard.
- 🔷 Diff the last working release against the first failing release, and summarise the changes, including whether they use different GTK libraries.
- 🔷 Switch the Pixie GTK package on HEAD between **4.25.1** and **4.25.2** and see whether the keyboard result changes.
- 🔷 Pull in the latest Pixie packages, including the RPC libraries rebuilt yesterday.
- 🔷 RPC and SQLite bumps have nothing to do with the UI. Narrow Dashboard layout and registration browse changes are unlikely causes. Focus on a likely keyboard cause.
- 🔷 Update the conclusions.
- 🔷 The GTK swap is only the older GTK library. It is unconnected with any other dependencies.
- 🔷 Make a simple GTK application that shows the keyboard behaviour, so the same reference code can be taken to GTK.
- 🔷 Check whether the unpatched Pixie GTK package has the same keyboard problem.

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
  - Reuse the GitHub release APKs.
  - Use the sign-up IP flow with fixed taps on the emulator.
  - Older versions had sidebar bugs. The older APK just installed showed the keyboard.
  - Diff the two versions and say whether GTK changed.
  - Switch the Pixie GTK package on HEAD between **4.25.1** and **4.25.2**.
  - Pull in the latest Pixie packages.
  - RPC and SQLite bumps are not UI causes. Focus on a likely keyboard cause.
  - Update the conclusions.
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
  - GitHub `ArgusController-0.1.158-android-arm64-debug.apk` on `emulator-5554` focuses the registration IP entry and shows the keyboard.
  - GitHub `ArgusController-0.1.159-android-arm64-debug.apk` on the same emulator focuses that entry and leaves the keyboard down, including after a tap on the entry.
  - GitHub **0.1.163**, **0.1.164**, **0.1.165**, and **0.1.166** also leave the keyboard down on that IP path.
  - **0.1.158** and **0.1.159** both launch `org.gtk.android.ToplevelActivity`.
  - HEAD **0.1.166** built with GTK **4.25.2** focuses the registration IP entry and leaves the keyboard down.
  - The same HEAD **0.1.166** tree built with GTK **4.25.1** focuses that entry and shows the keyboard.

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
- GitHub **0.1.158** `./scripts/android/test-search-keyboard.sh`
  ```
  keyboard shown after IP entry focus versionName=0.1.158
  ```
  - Screenshot `/tmp/argus-search-keyboard/github-0.1.158/ip-focus.png` shows the keyboard.
- GitHub **0.1.159** `./scripts/android/test-search-keyboard.sh`, 2027-01-01
  ```
  keyboard stayed down versionName=0.1.159
  ```
  - Screenshots `/tmp/argus-search-keyboard/retest-0.1.159/ip-focus.png` and `ip-tap.png` show the focused IP entry and no keyboard.
- `libgtk-4.so` inside the GitHub APKs
  - **0.1.158**: GTK **4.25.1**, SHA-256 `673caa671082c344…`, 32938336 bytes, not stripped, BuildID `5580159fc75b9ae2c6c6c108f99bc77e34fd0d36`
  - **0.1.159**: GTK **4.25.2**, SHA-256 `4b2f55df46f2b3ae…`, 13234448 bytes, stripped, BuildID `3c759fac47b04b8403a3294021c7075a340a07ce`
- HEAD **0.1.166** `./scripts/android/test-search-keyboard.sh` with GTK **4.25.2**
  ```
  keyboard stayed down versionName=0.1.166
  ```
  - Screenshot `/tmp/argus-search-keyboard/head-gtk4252/ip-tap.png` shows the focused IP entry and no keyboard.
- HEAD **0.1.166** `./scripts/android/test-search-keyboard.sh` with GTK **4.25.1**
  ```
  keyboard shown after IP entry focus versionName=0.1.166
  ```
  - Screenshot `/tmp/argus-search-keyboard/head-gtk4251/ip-focus.png` shows the keyboard.
  - HEAD **0.1.166** GTK **4.25.2** retest with logcat, 2027-01-01 11:13
  ```
  keyboard stayed down versionName=0.1.166
  CLIP: click GtkText n_press=1 touch_press=1 button=1 touch=1 layout_x=0 y=31
  ```
  - The tap reached `GtkText`. The keyboard stayed down. Screenshot `/tmp/argus-search-keyboard/head-gtk4252-log/ip-tap.png`.
- HEAD **0.1.166** with GTK **4.25.2-20270101-pixie**, `./scripts/android/test-search-keyboard.sh`, 2027-01-01 12:33
  ```
  keyboard shown after IP entry tap versionName=0.1.166
  ```
  - Screenshot `/tmp/argus-search-keyboard/gtk-20270101/ip-focus.png` shows the focused IP entry and no keyboard.
  - Screenshot `/tmp/argus-search-keyboard/gtk-20270101/ip-tap.png` shows the keyboard after the tap.
  - APK `libgtk-4.so` SHA-256 `105e11cd4ca5d45a6b60128c426b8eb102abad19273e8bbb20507553e6583d00`.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Investigate
  - GTK **4.25.2-20270101-pixie** restores the tap path. A tap on the focused IP entry opens the keyboard.
  - [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) still calls `address_entry.grab_focus()` after Enter IP address. That focus leaves the keyboard down.
  - Narrow search toggles still call `search.grab_focus()` after revealing the search row.
  - GTK **4.25.2** `focus_in` attaches the input connection. The keyboard is shown from `activate_osk`.
  - [`gtk/gtksearchbar.c`](../../../../git/gtk-Knowles/gtk/gtksearchbar.c) `gtk_search_bar_set_search_mode` calls `gtk_text_activate_osk` when search opens. Argus search rows are a `Gtk.Box`, not `Gtk.SearchBar`.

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
- ℹ️ `scripts/android/test-search-keyboard.sh` now opens Switch company, Add a connection, and the IP entry with fixed 1080x2400 taps.
- ℹ️ GitHub **0.1.158** shows the keyboard on that IP path. GitHub **0.1.159** does not.
- ℹ️ GitHub **0.1.158** ships GTK **4.25.1**. GitHub **0.1.159** ships GTK **4.25.2**. Later GitHub APKs through **0.1.166** keep that same **4.25.2** `libgtk-4.so`.
- ℹ️ `v0.1.158..v0.1.159` does not change `packaging/android/fetch-pixie-deps.sh` or `build-apk.sh`. Neither tag contains `android/pixie-gtk.pins` in git.
- ℹ️ RegisterWindow IP `grab_focus()` is the same on both tags.
- ✔️ HEAD **0.1.166** GTK swap: **4.25.2** hides the keyboard, **4.25.1** shows it.
- ✔️ GTK **4.25.1** shows the IME in `focus_in`. GTK **4.25.2** shows the IME from `activate_osk`.
- 🚫 `libocrpc` / `libocsqlite` bumps are not the keyboard cause.
- 🚫 Narrow Dashboard layout and registration browse changes are not the keyboard cause.
- 🚫 `ControllerActivity` is not the first failing GitHub release. It arrives in **0.1.165**.
- 🚫 Do not treat emulator Gboard enable as the fix.
- ✔️ GTK **4.25.2-20270101-pixie** at `66fe9fa757` shows the keyboard after a tap on the focused IP entry.
- ℹ️ Sysroot pin resolved to `4.25.2-20270101-pixie`. `android/pixie-gtk.pins` still tracks `latest`.
- ℹ️ GTK IME branch report: `/home/alan/git/gtk-Knowles/docs/bugs/2027-01-01-ISSUE-android-entry-tap-keyboard-missing.md`.
- ⏳ Enter IP address `grab_focus()` still leaves the keyboard down on **4.25.2-20270101-pixie**.
- ⏳ Do not close this report or tag a release until that `grab_focus()` path opens the keyboard.
