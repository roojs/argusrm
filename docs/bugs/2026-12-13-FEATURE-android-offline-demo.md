# Android controller needs an offline demo for first-time users and Google Play review
**Status:** ⏳

### User decisions required

- 💩 Approve the North Pier Books inserts under **Proposed fix → Phase 2** before `controller/resources/demo-company.sql` is added.

### User reported

- 🔷 Most people installing from the Android Store are unlikely to have a server set up. They will only get a prompt to connect, which is not useful for trying the app or reviewing it.
- 🔷 Provide a dummy scenario where the RPC calls are handled locally against a test database, without running a second process.
- 🔷 Evaluate what would have to change in the API or RPC library to call something locally instead of relaying it to a server.
- 🔷 Try the Phase 1 synthetic probe under `tests/` only. Build and test it without changing the main app.
- 🔷 Phase 2 is a SQL file under resources, imported into the in-memory demo database on load. Propose the inserts in this report first.

### Success scenario

- A fresh install of the Google Play build offers **Try demo** and **Connect to a server** without waiting for discovery.
- In airplane mode, **Try demo** opens the normal controller pages with a clearly labelled sample company and no credentials, PIN, or separate server.
- A reviewer can browse sample machines, inventory, monitoring issues and task history. Supported edits change only the sample database and show up when the page reloads.
- Every call reachable in demo mode is answered locally or explicitly marked unavailable. Commands, enrollment and remote desktop never contact a real system.
- **Exit demo** discards the sample session and returns to the normal connection flow. Saved companies and credentials are unchanged.

### Current behavior

- What you said
  - A Play Store install without a server has no useful way to try the controller.
- Outcome from source inspection
  - Without a usable saved connection, Android opens registration. There is no local sample company option.
  - This is a missing first-run feature, not a failure of normal registration. No device run or Google Play rejection was observed.

### Codebase observed behavior

- [`controller/android/Application.vala`](../../controller/android/Application.vala) creates the existing `server.sqlite` for saved connections and opens `Dialog.Bootstrap`. Its `rpc` property is typed as `OLLMrpc.Client.SocketSession`.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) filters out records without certificates, then starts registration when none remain. Its live path creates `TlsSession`, sends `RPC-Daemon.hello`, and assigns `app.rpc` before calling `Window.open`.
- [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) starts discovery on the registration page and supports entering a server address. The same-machine registration button is excluded on Android.
- [`controller/android/Window.vala`](../../controller/android/Window.vala) builds the normal pages in `open` and polls the session's `connected` state. It forwards `event.osquery` notifications to the stores.
- [`controller/store/Agent.vala`](../../controller/store/Agent.vala), [`controller/store/Monitoring/Issues.vala`](../../controller/store/Monitoring/Issues.vala), and [`controller/tab/Tasks.vala`](../../controller/tab/Tasks.vala) already use `app.rpc` for calls or notifications. They do not need a separate demo UI or fake data injected into each store.
- [`controller/Rdp/Viewer.vala`](../../controller/Rdp/Viewer.vala) also opens a local listener for the real RDP viewer. Replacing `app.rpc` alone does not turn every network action into a simulation.
- [`meson.build`](../../meson.build) builds the management server only for Linux. [`packaging/android/fetch-pixie-deps.sh`](../../packaging/android/fetch-pixie-deps.sh) takes Android `ocrpc` and `ocsqlite` from the OLLMchat release packages.
- [`server/SQT/Agent.vala`](../../server/SQT/Agent.vala) reads agent rows but derives connection status from live sockets. [`server/SQT/Task.vala`](../../server/SQT/Task.vala) also touches scheduler and agent state. These handlers cannot be reused wholesale by pointing them at another database.
- [`shared/OSQuery/SystemInfo.vala`](../../shared/OSQuery/SystemInfo.vala) uses a transport-based caller check and a class-level database even though it lives under `shared/`. [`shared/Agent.vala`](../../shared/Agent.vala) reads caller identity from `request.connection`.
- [`server/tests/monitoring-issues.vala`](../../server/tests/monitoring-issues.vala) already demonstrates in-process `Request.dispatch()` with a fake connection and test database. It still constructs the server `Application` and registers server handlers, so it is precedent for a harness, not a drop-in Android backend.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ Phase 1 — Prove the existing RPC session can dispatch locally

- Implement an Argus-owned `DemoSession` subclass of `OLLMrpc.Client.SocketSession`, with local overrides of `call`, `connect`, and `disconnect`. Leave the `app.rpc` type and live TLS path unchanged.
  - OLLMchat [v1.4.25](https://github.com/roojs/OLLMchat/releases/tag/v1.4.25) exposes virtual async `call`, protected `connected` state, and inherited lifecycle methods on Android. No fork, socket listener, subprocess, or change to the wire protocol is indicated.
  - Use the same `Request`/`Response` objects and async `.begin`/`.end` contract. Do not call the parent socket implementations in demo mode.
  - Match response types, empty results and thrown errors at the call boundary. Where stores expect refreshes, emit the existing notification shapes after committing the local change.
  - Prefer a per-session dispatch map for the subset of supported methods. `Request.dispatch()` itself needs a `Transport.Connection`, and `Request.reply()` writes through it. Reuse database queries where practical, not production caller checks or the process-wide handler registry.
  - A controller-wide abstraction is the fallback if the packaged API lacks the required override. It would touch more call sites because some consumers, including registration, still accept `SocketSession`.

##### Standalone Android probe

- [`tests/android-demo-session-probe.vala`](../../tests/android-demo-session-probe.vala) holds the subclass and calls it through a `SocketSession` reference, the same type as `app.rpc`.
- It checks local connect, an asynchronous typed reply with the matching ID, the error from an unsupported request, and the error after disconnect. It needs no server, credentials, demo database, or installed controller.
- [`tests/meson.build`](../../tests/meson.build) exposes the probe as a non-default, non-installed Android executable.
- Use the **Prepare and configure Pixiewood** steps in the [Android CI workflow](../../.github/workflows/x-android.yml) if the local build is not configured or does not yet know the probe target. Those steps use the project's Android build helper with `PIXIEWOOD_PHASE=setup` and `PIXIEWOOD_PHASE=configure`.
- From the configured tree, build only the probe with `scripts/android/meson-for-pixiewood.sh compile -C .pixiewood/bin-aarch64 tests/argus-android-demo-session-probe`. The wrapper selects the same Meson and environment as the standard Android build.
- [`packaging/android/build-apk.sh`](../../packaging/android/build-apk.sh) is the existing entry point when an actual APK is needed. It is not needed for this standalone probe.
- The standalone arm64 probe ran on the connected Android phone with the matching Pixie libraries. It printed `PASS: local RPC reply, unsupported method, and disconnect` and exited zero.

#### Phase 2 — Build a small, isolated sample company

- Seed a separate `SQ.Database` in memory per demo session with deterministic synthetic data and stable IDs joining sample machines to inventory, checks and tasks. Reuse compatible schema/model helpers with an explicit demo database and no autosave.
- Start with machine lists and details, inventory, active issues, and task history. For example, `Agent.list` must support both the fleet and a single selected ID, and `SystemInfo.list` must honor the join flag.
- Include one safe local edit, such as enabling a sample monitoring check, to prove writes and refresh work.
- Trace startup, tab loads, refreshes and secondary actions against [`docs/rpc-commands.md`](../../docs/rpc-commands.md). Keep a supported-method inventory and test argument filtering, populated and empty replies, and errors.
- Keep actions that need agents or external services visibly unavailable unless they have an intentional local simulation. This includes shell commands, package installs, Git repository fetches, real enrollment, and remote desktop.
- Never forward an unhandled demo request to a real transport. Report the operation as unavailable instead of returning a fake success. No new RPC method name or notification is expected.

#### Phase 3 — Offer demo on first launch and verify the release path

- In Android bootstrap, show **Try demo** and **Connect to a server** in the page body before starting discovery when there is no usable saved connection. Keep saved-server startup and explicit **Add a connection** unchanged.
- Install the connected demo session before calling `Window.open` with an in-memory sample company descriptor. Never save that descriptor as a real server or pass it to deregistration code.
- Show a **Demo — sample data** label and an **Exit demo** action on the page. Exiting stops demo timers and callbacks, drops the sample database, and re-enters normal startup without letting demo replies update the next session.
- Verify the release-equivalent Android build from fresh app data in airplane mode, including the sample edit and reset on re-entry.
- With networking available, check that selecting and using demo does not start discovery or open sockets. Verify exit while a demo request is pending.
- Separately verify live enrollment and reconnect against a real test server. An offline demo does not exercise TLS, enrollment, or real remote control.
- In [Play Console's app access instructions](https://support.google.com/googleplay/android-developer/answer/9859455?hl=en#sign-in-details), give reviewers the **Try demo** steps and disclose which actions require a real server. This is a review path, not a guarantee of acceptance or a substitute for any additional access Google requests.

### LLM

- ℹ️ No product code or Play Console changes. Write the product edit hunks after the Android probe confirms the packaged API.
- ℹ️ The subclass compiled against the Android Pixie `ocrpc` v1.4.25 VAPI and linked against the active Pixie libraries. No controller, APK, or server was built or installed.
- ℹ️ 2026-12-13: The initial Pixie preflight rejected local `ocrpc` `1.4.22`. The published `ocrpc` and `ocsqlite` `1.4.25` packages were then fetched and activated. The original sysroot was preserved at `.pixiewood/pixie-refresh.63MVoF/previous` and the Pixie preflight passed.
- ℹ️ Plain Ninja regeneration invoked `meson.real` without the shim's `PYTHONPATH`, loading system Meson `1.7.0`. The existing Android shim already had `1.12.1`. The minimum at `controller/meson.build` dates to 2026-11-15 (`463073a7`).
- ℹ️ The probe built in the same directory using the existing Android environment. Meson printed stale cached dependency version labels, but the compile/link commands point to the active Pixie sysroot and its pkg-config wrapper reports `ocrpc` and `ocsqlite` `1.4.25`.
- ✔️ 2026-12-13: The phone test staged only the executable and its dynamic dependencies in an ADB temporary directory, removed after the run. The test did not use the installed controller or its data.
- ℹ️ Most of the work is fixture coverage and mode lifecycle, not transport. Avoid duplicating complex server SQL: extract transport-free query code only where necessary and test parity with the live contract.
- 🚫 Do not ship a localhost management daemon, reuse the real registration database for demo rows, or treat a failed real connection as permission to enter demo automatically.
