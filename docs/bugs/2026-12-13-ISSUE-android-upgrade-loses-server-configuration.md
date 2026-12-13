# Android update loses the saved server configuration
**Status:** ⏳

### User decisions required

- 💩 Confirm whether the previous install came from Google Play or a downloaded APK, and whether the new version was installed without uninstalling the old one.

### User reported

- 🔷 After installing the latest Android update, the app lost its configuration and no longer knew where the server was.
- 🔷 It is unclear whether Android removed the configuration or Argus stopped preserving it.

### Success scenario

- An in-place Play update keeps the configured server address and existing registration. The app reconnects without asking the user to register again.
- If moving from the old sideload to Google Play requires a separate install, users have a documented way to move to Play and know whether they need to register again.

### Current behavior

- The phone had a configured server before installation.
- After installation, the controller no longer knew the server address.
- The package IDs, version codes, and install sources before and after the update have not been confirmed on the phone.

### Codebase observed behavior

- [`packaging/android/pixiewood-argus.xml`](../../packaging/android/pixiewood-argus.xml) changed the generated Android application ID from `org.roojs.argus` in `v0.1.144` to `org.roojs.argusrm_controller` in `v0.1.145` and `v0.1.146`. Commit `adc601c` made the change.
- [`.github/workflows/x-android.yml`](../../.github/workflows/x-android.yml) uses that manifest to build both the downloadable debug APK and the signed Play bundle. The [GitHub release for `v0.1.146`](https://github.com/roojs/argusrm/releases/tag/v0.1.146) includes a debug APK, not the Play-distributed APK.
- [`controller/android/Application.vala`](../../controller/android/Application.vala) creates `server.sqlite` and a `certs/` directory in the installed app's private `files/argusrm` directory.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) reads saved server rows and keeps rows that have a certificate. An empty database and existing rows without certificates can both lead to the remote setup screen.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

- None.

### Proposed fix

- Identify the install path before changing code.
  - Check the two package IDs, version codes, and installer sources on the phone where possible. If the old app is still installed, open it and check whether it still knows the server without clearing or uninstalling either app.
  - If this was a move from `org.roojs.argus`, record how to move from the sideload to Play. Android treats the two IDs as separate apps, so the new app cannot read the old app's private files. Assess whether anything beyond re-registration is needed once we know whether the old install still exists.
  - If this was Play-to-Play for `org.roojs.argusrm_controller`, reproduce an in-place update with a registered test install. Compare the database and certificate presence before and after first launch without dumping their contents. Fix the specific step that loses or ignores the saved registration.
- Verify the next update from an already-registered Play build on a phone. A clean install does not test the failure.
- No product code change is proposed until the failing install path is known.

### LLM

- ℹ️ The ID change explains why a legacy sideload followed by a first Play install would look like a reset. It does not explain an in-place Play update under the same ID. Changing testing tracks alone does not move app data to another package.
- ℹ️ The home of the configuration and the bootstrap filtering did not change between tags `v0.1.145` and `v0.1.146`. This does not rule out a same-package failure at runtime.
- ℹ️ Verify user/profile, application ID, install source, and first-install versus last-update timestamps before drawing conclusions from the version string or icon.
