# List errors still stack as dialogs, and a drop dumps the user on the Dashboard

**Status:** ✅

### User decisions required

- None.

### User reported

- 🔷 Look at Phase Fifteen.
- 🔷 The **Could not load whatever** dialogue should be toasts.
- 🔷 As soon as they start flooding in, we cannot carry on with these.
- 🔷 As soon as that starts appearing we cannot carry on, so we should enter a reconnect / pre-reconnect mode.
- 🔷 Originally what we had is we go into the dashboard and we show the reconnect button.
- 🔷 What it should really do is effectively that lockdown: lock down the menu, show a spinner saying it is reconnecting, trying attempt one of whatever.
- 🔷 If it cannot, it should stop and say reconnect.
- 🔷 If it can, it should return back to wherever it was before.
- 🔷 Create a separate bug for that.
- 🔷 SystemInfo is not the only place that has failures that end up with a notice. They are all over the code base.
- 🔷 They need to fire into a centralised location, probably Application or the network connection layer, to tell it that it could not connect.
- 🔷 The store calls the network layer. The network layer will probably throw a failure.
- 🔷 Not a hundred percent sure that the store should be handling those failures, other than perhaps saying that this is where you were before.
- 🔷 When the overlay text becomes **Reconnect**, we are still going to go back to the Dashboard.
- 🔷 We had a design to hide most of the content on the Dashboard except for the header and **Switch company** and **Reconnect**.
- 🔷 When the connection completely fails we go back to the Dashboard and then we offer the user the option to reconnect or switch company.
- 🔷 If they reconnect and it reconnects okay then we can go back to where we left off.
- 🔷 The hide using the CSS never worked. It should have been done with opacity on a block.
- 🔷 How does this plan interact with the existing retries that were added to the OLLMchat library?
- 🔷 Why aren't we trying to use the library's retry stuff? Is that feasible rather than reinventing it?
- 🔷 Three reconnect attempts is fine.
- 🔷 Android and desktop should have the same lockdown behaviour.
- 🔷 A server error while the link is up: leave that message on the page that asked. The session-toast option was unclear.
- 🔷 Offline Dashboard hide should be for Windows as well. It was never intended for narrow only.
- 🔷 Do not use the library reconnect for the time being. We may come back to that later.
- 🔷 If we are not going to adjust the number of tries, why is it a property?
- 🔷 Do we inherit `dialing`, `watching`, and `connected` from the RPC layer, or are they our booleans? We should probably use an enum state.
- 🔷 `resume` seems a little pointless.
- 🔷 Where does the link status actually come from? `show_link` should mostly be notify on a property, monitored by the Dashboard and possibly the main window.
- 🔷 If we are offline and dialing, why change the title label? The overlay already says we are reconnecting. After give-up the Dashboard already offers **Reconnect**. The application title should not change.
- 🔷 Why does Dashboard test `session != null` and then `session.notify`? Why is there not a connect method for an object that may not exist during construction? Why is `show_link` a method and not inlined in that connect?
- 🔷 Call it `connect`, not `watch_link`. Other watches can go in there later.
- 🔷 After connecting, fire the current `link` so the paint runs once. Do not duplicate the switch. Whether the session is already up at that moment is not a special case.
- 🔷 Phase Fifteen is done.

### Success scenario

- A management call that cannot reach the server is reported once, from the session, not from each store or tab.
- That first connection failure puts the window in reconnect mode.
- Reconnect mode locks the menu on the desktop window and on the Android window. The user cannot keep working the current page or pick another place.
- While a retry is in flight, the page shows a spinner and **Reconnecting**, with the current attempt and the attempt cap of 3.
- A successful retry unlocks the menu and returns to the place that was open before the drop.
- A failed retry run stops the spinner and selects the Dashboard.
- On that Dashboard the user can **Reconnect** or **Switch company**.
- While the link is down on the Dashboard, the header, **Switch company**, and **Reconnect** stay. The block that holds the tiles and the place links is opacity 0. That hide runs on Windows and on Android, at every width.
- **Reconnect** starts another retry run.
- A successful **Reconnect** from that Dashboard returns to the place that was open before the drop.
- The sidebar title stays ''Argus RM Controller'' plus the version while the link is down. The overlay and the Dashboard carry the reconnect text.
- **Switch company** leaves this server.
- The window does not jump to the Dashboard on the first drop. It jumps when the retry run has given up.
- Stores keep the rows they already had. They do not open a **Could not list** / **Could not load** dialog for a connection failure.
- A server reply error while the link is still up stays on the page that asked. The session does not toast that error.
- A local file error, such as a spreadsheet save, can still use a dialog. That is not a management-link failure.
- Library `allow_reconnect` stays off. Controller `Session.attempt` owns the three redials.

### Current behavior

- What you said
  - Phase Fifteen is the list-error spam while the link is down.
  - Those **Could not load** / **Could not list** messages should be toasts.
  - Once they start flooding, the UI cannot keep going.
  - The old fallback was the Dashboard plus a reconnect button.
  - The wanted fallback is a locked menu, a reconnecting spinner with attempt count, then either **Reconnect** or a return to the previous place.
  - When it stops and shows **Reconnect**, go back to the Dashboard.
  - On that Dashboard, hide most of the content except the header, **Switch company**, and **Reconnect**.
  - After a complete failure the Dashboard offers **Reconnect** or **Switch company**.
  - A successful reconnect from there returns to where they left off.
  - The CSS hide never worked. Opacity should sit on a wrapping block.
  - Those notices are scattered. Connection failure should be reported from one place, the network layer or Application.
  - The store calls the network layer. The network layer throws. The store may only need to remember the previous rows.
  - How does this plan interact with the retries that were added to the OLLMchat library?
  - Why aren't we trying to use the library's retry stuff? Is that feasible rather than reinventing it?
  - Three reconnect attempts is fine.
  - Android and desktop should have the same lockdown.
  - A server error while the link is up should stay on the page that asked. The earlier session-toast question was unclear.
  - Offline Dashboard hide should run on Windows too. It was never meant to be narrow only.
  - Do not use the library reconnect for now. That can be revisited later.
  - If the number of tries is not going to be adjusted, it should not be a property.
  - Are `dialing`, `watching`, and `connected` inherited from the RPC layer, or are they our booleans? An enum state would be better.
  - `resume` seems pointless.
  - Where does the link status come from? `show_link` should mostly be notify on a property, monitored by the Dashboard and possibly the main window.
  - Do not change the application title while offline or dialing. The overlay and the Dashboard already say the link state.
  - Dashboard should not grab `app.rpc` in the constructor. Connect when the session exists. Inline the paint in that connect.
  - The method is `connect`, not `watch_link`. Other watches can go in there later.
  - After the notify connect, fire the current `link` once. Do not copy the switch for the first paint.
- Tool calls
  - Read `docs/bugs/2026-12-23-ISSUE-controller-reconnect-lockdown.md`.
  - Read store and tab `failed` handlers, `rpc.call` sites, `controller/Session.vala`, and `OLLMchat/libocrpc/Client/Session.vala` `call` / `issue_call`.
  - Read Dashboard offline CSS and both `show_link` methods.
  - Read `OLLMchat/libocrpc/Client/Session.vala` `retries` / `retrying` / `lost`, `SocketSessionBase.socket_lost`, Bootstrap session flags, and OLLMchat `Window.vala` `retries = 1`.
  - Read `issue_call` hold-while-`redialing`, `TlsSession.connect` resume rewrite, OLLMchat `lost` Retry/Close dialog, and controller `Session.connect` second hello.
- Observable product outcome
  - This turn did not drop a live controller session on a device.
  - Most list and load `failed` handlers still open a modal **Notice**.
  - Dashboard, Tasks, and Monitoring already toast some of the same failures.
  - Both windows still select the Dashboard when `connected` goes false.
  - Nothing in the controller listens to the library session `failed` signal.
  - Narrow Dashboard CSS rules exist for `dashboard-offline`. This turn did not drop a phone session to watch that hide.

### Codebase observed behavior

- [`controller/Window.vala`](../../../controller/Window.vala) `show_link` selects Dashboard row 0 when the link drops and another page was open.

```vala
			if (!connected && this.was_connected &&
				this.pages.visible_child_name != "dashboard") {
				this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
			}
```

- [`controller/android/Window.vala`](../../../controller/android/Window.vala) `show_link` does the same Dashboard jump.
- Both `show_link` methods paint the title **Offline** or **Reconnecting...**, and show [`controller/tab/Dashboard.vala`](../../../controller/tab/Dashboard.vala) `reconnect`.
- [`controller/Session.vala`](../../../controller/Session.vala) is the controller wrapper around the TLS session. It owns `attempt`, `watching`, `dialing`, and `state`. It does not override `call`.
- Library [`OLLMchat/libocrpc/Client/Session.vala`](../../../../OLLMchat/libocrpc/Client/Session.vala) owns `connected`. Controller `Session` inherits that flag. Stores read `app.rpc.connected`.
- `watching` and `dialing` are controller booleans. The library has neither. Library `redialing` is a different protected flag, unused while `allow_reconnect` is false.
- The window paints from controller `state(connected, dialing)`. `connected` in that signal is the library flag. `dialing` is the controller flag.
- The proposed cap added `gave_up` beside those booleans. The window would then test `connected`, `dialing`, and `gave_up` together.
- [`controller/Session.vala`](../../../controller/Session.vala) `attempt` dials, then on failure waits `pause` seconds and dials again. Desktop `pause` is 30. Android `pause` is 5. There is no attempt cap and no attempt counter.
- [`controller/Demo/Session.vala`](../../../controller/Demo/Session.vala) already overrides `call` and throws `NOT_CONNECTED` when the sample company is disconnected.
- Library [`OLLMchat/libocrpc/Client/Session.vala`](../../../../OLLMchat/libocrpc/Client/Session.vala) `call` throws. A down link throws `NOT_CONNECTED`. A timeout or disconnect abort becomes a thrown error. A server reply error is also thrown after `issue_call`.

```vala
			if (!this.connected) {
				this.failed(request, new OLLMrpc.Error.NOT_CONNECTED(""));
				throw new RpcErrorCode.NOT_CONNECTED("");
			}
```

- The same library session already has `signal void failed(Request request, Error error)`. `issue_call` emits it for a down link, a transport error, and a server reply error.
- Stores still treat `response.error` as a live path. After `call` throws, that branch is leftover for the current library.
- [`controller/store/SystemInfo.vala`](../../../controller/store/SystemInfo.vala) `load` catches the throw and emits `failed("Could not list machines", …)`.
- [`controller/store/Agent.vala`](../../../controller/store/Agent.vala) `load` returns early when `!app.rpc.connected` and does not emit `failed`. Other stores still call and then emit `failed`.
- Tab and dialog `failed` handlers that open `Argus.Shared.Notice` include Assets machines and software, machine detail, Scripts, Repositories, Distributables, Register, PackageMachines, Distribute, AptDepends, and Upload.
- Some of those handlers already toast instead: Tasks, Monitoring, Dashboard `fill`.
- Some tabs call `rpc.call` themselves and open a Notice on the catch, including Machines spreadsheet export and Windows programs matrix export.
- [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) already owns an `Adw.ToastOverlay` named `toasts`.
- [`controller/TabList.vala`](../../../controller/TabList.vala) has no lock. Places stay selectable while the link is down.
- [`controller/Application.vala`](../../../controller/Application.vala) holds `rpc`. The window holds the menu and the pages.
- CLI uses a plain socket session. It has no controller window.
- [`controller/dialog/Bootstrap.vala`](../../../controller/dialog/Bootstrap.vala) sets `call_timeout_seconds = 5` and `allow_reconnect = false`. Several in-flight calls can fail in that window, so several Notices can appear before `show_link` runs.
- Library [`OLLMchat/libocrpc/Client/Session.vala`](../../../../OLLMchat/libocrpc/Client/Session.vala) has two retry paths. Neither is the controller reconnect loop.
  - `retries` is a construct property. Default is 0. When `retries < 1`, `call` goes straight to `issue_call`.
  - When `retries >= 1`, `call` retries `NOT_CONNECTED` / disconnected, emits `retrying`, then emits `lost` and waits up to 60 seconds for `lost_reply`.
  - OLLMchat files-daemon sessions set `retries = 1` and listen to `retrying` / `lost`. Argus never sets `retries`.
  - `allow_reconnect` is opt-in and defaults false. When true, `socket_lost` redials up to three times, holds in-flight calls, and keeps `connected` true until the redial gives up.
  - `redialing` and `redial_tries` are protected. There is no public signal when a library redial starts, advances, or succeeds.
  - The three library redials run back to back. There is no `pause` between them.
  - `issue_call` parks a new call on `held` while `redialing` is true, because `connected` is still true.
  - After three failed redials, `socket_lost` calls `disconnect`. That is the first moment `connected` goes false.
- Bootstrap leaves `allow_reconnect` false on purpose. CHANGELOG 0.1.156: library reconnect is off so the two retries do not fight.
- [`controller/Session.vala`](../../../controller/Session.vala) owns the live reconnect. `disconnect` starts `attempt` while `watching`. `attempt` dials, then waits `pause` and dials again with no cap.
- Controller `Session.connect` yields the library connect, then sends a second `RPC-Daemon.hello` through `call` and stores `greeted`.
- Both windows listen to controller `state(connected, dialing)`. They do not read library `redialing`.
- Link status today is assembled on the controller session, then pushed through that signal.
  - Library `TlsSession.connect` sets `connected` true. Library `disconnect` sets it false.
  - Controller `attempt` sets `dialing`, then emits `state(connected, dialing)`.
  - The window `show_link` paints the title, the Dashboard reconnect button, and the Dashboard CSS class. Dashboard does not listen.
- [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) already uses `notify["busy"]`. Dashboard already uses `notify["bulk-on"]`.
- Library `retries` / `lost` does not open a socket. With `allow_reconnect` false, a down link already has `connected` false, so each retry of `issue_call` throws at once. Then `lost` waits up to 60 seconds for Retry or Close.
- OLLMchat paints that path as a **Retrying…** toast, then a Retry / Close dialog. Argus has no listener for `retrying` or `lost`.
- Library `allow_reconnect` can own the three socket redials. It cannot paint **Reconnecting, attempt N of M**, lock the menu, or offer Dashboard **Reconnect** after give-up. Those stay on the controller window.
- Using library `allow_reconnect` and controller `attempt` together is the fight CHANGELOG 0.1.156 turned off. Using library `allow_reconnect` instead of the first controller run is feasible if the window watches redial state the library does not currently publish.
- The proposed cap sits on that controller `attempt` loop. The cap is 3. It does not turn on library `retries` or `allow_reconnect`.
- Dashboard **Reconnect** already calls `attempt.begin`. A separate `resume` only cleared the give-up flag so `attempt` would run again.
- [`controller/Session.vala`](../../../controller/Session.vala) `pause` is a property because the desktop sets 30 and Android sets 5. The attempt cap is 3 on both windows.
- Proposed `call` override calls `base.call`. With `retries` still 0, that throw is immediate. The override can paint `state` on the first down-link call.
- Both `show_link` methods add `dashboard-offline` while `!connected`.
- [`controller/tab/Dashboard.vala`](../../../controller/tab/Dashboard.vala) adds `is-narrow` only in the constructor, when `window.is_narrow` is true then.
- Desktop [`controller/Window.vala`](../../../controller/Window.vala) `is_narrow` is always false.
- Android [`controller/android/Window.vala`](../../../controller/android/Window.vala) `is_narrow` is true in portrait only.
- [`controller/resources/style.css`](../../../controller/resources/style.css) tries to hide `.dashboard-tiles` and `.dashboard-places` with `.is-narrow.dashboard-offline`.

```css
.is-narrow.dashboard-offline .dashboard-tiles,
.is-narrow.dashboard-offline .dashboard-places {
	opacity: 0;
	min-height: 0;
	max-height: 0;
	margin: 0;
	padding: 0;
}
```

- `flow` is a `Gtk.FlowBox` with class `dashboard-tiles`. `places` is a `Gtk.Box` with class `dashboard-places`.
- Those two widgets are siblings on the page box. There is no wrapping block around them.
- Logo, company name, sample hint, **Switch company**, and `reconnect` sit outside those two classes.
- Dashboard never sets `opacity` on a widget. The hide is CSS only.
- A wide window never gets `is-narrow`, so those CSS rules never match there.
- **Switch company** calls `tabs.select_key("settings")`.

### Debugging

#### Current debug output

`~/.cache/argusrm/controller.log` on 2026-12-23, tail of the live desktop session. The link was up. No drop and no list-error flood in this capture.

```text
14:36:23.856414: G_LOG_LEVEL_DEBUG : TlsSession.vala:255: id=134 method=MonitorCheck.issues
14:36:23.859237: G_LOG_LEVEL_DEBUG : Session.vala:436: replied id=134
```

#### Debug code added (remove when complete)

None.

### Proposed fix

Connection failure is a session event. Stores keep the rows they already had. Attempt cap is 3. Desktop and Android use the same lockdown. Library `allow_reconnect` stays off.

The earlier server-error question was: if the socket is still up and the server returns an error reply, should the session toast once, or should the page that made the call keep showing that error. The answer is the page that asked. A down link is the reconnect path. A live link with a server error is not.

Library `retries` / `lost` is not the reconnect. It retries `issue_call` and then waits for a Retry / Close dialog. It does not dial.

Library `allow_reconnect` stays off for this change. Controller `Session.attempt` owns the three redials.

`connected` stays the library flag. `watching` stays the controller flag for “this window wants the link kept up”. Reconnect mode is one enum property, `link`. Setting `link` notifies. The custom `state` signal goes. Dashboard paints reconnect, opacity, and the offline class. The window paints lockdown, the overlay, and the title.

#### Phase 1 ✔️ — `controller/Session.vala`: report a failed call and cap retries

**Why:** Stores already call this session. `call` throws. `link` is a property, so Dashboard and the window can watch `notify["link"]`.

**Where:** replace `dialing` and drop the `state` signal; add `Link` and `try_n`; new `call` override after `disconnect`; replace `disconnect` retry test and the whole `attempt` method.

**Depends on:** none.

##### `controller/Session.vala` — `Link` before the class

#### Add — before `public class Session`

```vala
	/**
	 * Controller view of the management link.
	 *
	 * ''UP'' follows library {@link OLLMrpc.Client.Session.connected}.
	 * ''DIALING'' is one {@link Session.attempt} in flight.
	 * ''WAITING'' is the pause between those attempts.
	 * ''DOWN'' is give-up after three failed dials.
	 */
	public enum Link {
		UP,
		DIALING,
		WAITING,
		DOWN
	}
```

##### `controller/Session.vala` — replace `dialing` and drop `state`

#### Remove

```vala
		/**
		 * True while {@link attempt} is in flight.
		 */
		public bool dialing { get; private set; default = false; }
		/**
		 * The link painted by the window.
		 *
		 * ''connected'' follows {@link OLLMrpc.Client.Session.connected}.
		 * ''dialing'' is true only while a retry dial is in flight.
		 */
		public signal void state(bool connected, bool dialing);
```

#### Replace with

```vala
		/**
		 * Link painted by the window.
		 *
		 * Starts ''UP'' after a successful open. {@link attempt}
		 * moves it through ''DIALING'' and ''WAITING'', then
		 * ''DOWN'' after three failed dials.
		 */
		public Link link { get; private set; default = Link.UP; }
		/**
		 * Attempt number in the current run.
		 *
		 * Zero while {@link link} is ''UP''. {@link attempt}
		 * increments it. One run stops after three failed dials.
		 */
		public int try_n { get; private set; default = 0; }
```

#### Replace with — `disconnect` retry test

#### Remove

```vala
			var retry = this.watching && !this.dialing;
```

#### Replace with

```vala
			var retry = this.watching && this.link != Link.DIALING &&
				this.link != Link.DOWN;
```

#### Add — `call` override after `disconnect`

```vala
		/**
		 * Send one management call.
		 *
		 * A throw while the link is down sets {@link link} so
		 * notify can put the window in reconnect mode. The throw
		 * still reaches the store.
		 *
		 * @param request the controller call
		 * @return the server reply
		 */
		public override async OLLMrpc.Response call(
			OLLMrpc.Request request
		) throws GLib.Error {
			try {
				return yield base.call(request);
			} catch (GLib.Error e) {
				if (!this.connected) {
					if (this.link == Link.UP) {
						this.link = Link.WAITING;
					}
				}
				throw e;
			}
		}
```

#### Remove — whole `attempt` method

```vala
		public async void attempt()
		{
			if (this.dialing || !this.watching || this.connected) {
				return;
			}
			if (this.pause_id != 0) {
				GLib.Source.remove(this.pause_id);
				this.pause_id = 0;
			}
			this.dialing = true;
			this.state(false, true);
			this.disconnect();
			var opened = false;
			try {
				opened = yield this.connect(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				});
			} catch (GLib.Error e) {
#if ANDROID
				GLib.warning("management reconnect failed %s %s",
					this.socket_path,
					this.connect_error != "" ? this.connect_error : e.message);
#else
				GLib.debug("%s", e.message);
#endif
			}
			this.dialing = false;
			if (!this.watching) {
				return;
			}
			if (opened) {
				this.state(true, false);
				return;
			}
			this.state(false, false);
			this.pause_id = GLib.Timeout.add_seconds((uint) this.pause, () => {
				this.pause_id = 0;
				this.attempt.begin();
				return false;
			});
		}
```

#### Replace with

```vala
		public async void attempt()
		{
			if (this.link == Link.DIALING || !this.watching || this.connected) {
				return;
			}
			if (this.pause_id != 0) {
				GLib.Source.remove(this.pause_id);
				this.pause_id = 0;
			}
			if (this.link == Link.DOWN) {
				this.try_n = 0;
			}
			this.try_n++;
			this.link = Link.DIALING;
			this.disconnect();
			var opened = false;
			try {
				opened = yield this.connect(new OLLMrpc.Request() {
					method = "RPC-Daemon.hello",
					args = OLLMrpc.args("iss", 1, "argus-controller", Argus.VERSION)
				});
			} catch (GLib.Error e) {
#if ANDROID
				GLib.warning("management reconnect failed %s %s",
					this.socket_path,
					this.connect_error != "" ? this.connect_error : e.message);
#else
				GLib.debug("%s", e.message);
#endif
			}
			if (!this.watching) {
				return;
			}
			if (opened) {
				this.try_n = 0;
				this.link = Link.UP;
				return;
			}
			if (this.try_n >= 3) {
				this.link = Link.DOWN;
				return;
			}
			this.link = Link.WAITING;
			this.pause_id = GLib.Timeout.add_seconds((uint) this.pause, () => {
				this.pause_id = 0;
				this.attempt.begin();
				return false;
			});
		}
```

Dashboard **Reconnect** and the Android title press keep calling `attempt.begin`. After give-up, `attempt` sees `DOWN`, clears `try_n`, and starts a new run.

#### Phase 2 ✔️ — stores keep previous rows on a thrown call

**Why:** The session already reports the drop. A store only needs to stop the load and leave the old list. A throw while the link is still up is a server error. That message stays on the page that asked.

**Where:** each `rpc.call` catch that currently calls `failed` with the throw message. Drop `failed` only when `!rpc.connected`. Leave `invalid reply` and local file errors.

**Depends on:** Phase 1.

##### `controller/store/SystemInfo.vala` — `load` catch

#### Remove

```vala
			} catch (GLib.Error e) {
				if (epoch != this.epoch) {
					return;
				}
				this.busy = false;
				this.failed("Could not list machines", e.message);
				return;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				if (epoch != this.epoch) {
					return;
				}
				this.busy = false;
				if (this.app.rpc.connected) {
					this.failed("Could not list machines", e.message);
				}
				return;
			}
```

##### `controller/store/SystemInfo.vala` — `OsReleases.list` catch

#### Remove

```vala
				} catch (GLib.Error e) {
					if (epoch != this.epoch) {
						return false;
					}
					this.busy = false;
					this.failed("Could not list machines", e.message);
					return false;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					if (epoch != this.epoch) {
						return false;
					}
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list machines", e.message);
					}
					return false;
				}
```

##### `controller/store/SystemInfo.vala` — `Agent.list` catch

#### Remove

```vala
			} catch (GLib.Error e) {
				if (epoch != this.epoch) {
					return;
				}
				this.busy = false;
				this.failed("Could not list machines", e.message);
				return;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				if (epoch != this.epoch) {
					return;
				}
				this.busy = false;
				if (this.app.rpc.connected) {
					this.failed("Could not list machines", e.message);
				}
				return;
			}
```

##### `controller/store/Agent.vala` — `load` catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.finish_load();
					this.failed("Could not list machines", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.finish_load();
					if (this.app.rpc.connected) {
						this.failed("Could not list machines", e.message);
					}
					return;
				}
```

##### `controller/store/Agent.vala` — `remove` catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not remove", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not remove", e.message);
					}
					return;
				}
```

##### `controller/store/Programs.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list Windows programs", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list Windows programs", e.message);
					}
					return;
				}
```

##### `controller/store/Programs.vala` — `load_machines` catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.failed("Could not list machines for " + name, e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					if (this.app.rpc.connected) {
						this.failed("Could not list machines for " + name, e.message);
					}
					return;
				}
```

##### `controller/store/DebPackages.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list Debian packages", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list Debian packages", e.message);
					}
					return;
				}
```

##### `controller/store/RpmPackages.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list RPM packages", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list RPM packages", e.message);
					}
					return;
				}
```

##### `controller/store/Users.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list users", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list users", e.message);
					}
					return;
				}
```

##### `controller/store/Groups.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list groups", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list groups", e.message);
					}
					return;
				}
```

##### `controller/store/Mounts.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not load Mounts.list", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not load Mounts.list", e.message);
					}
					return;
				}
```

##### `controller/store/InterfaceAddresses.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list interfaces", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list interfaces", e.message);
					}
					return;
				}
```

##### `controller/store/PackageMachines.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list machines", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list machines", e.message);
					}
					return;
				}
```

##### `controller/store/Script.vala` — libraries catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.epoch++;
					this.busy = false;
					this.failed("Could not list libraries", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.epoch++;
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list libraries", e.message);
					}
					return;
				}
```

##### `controller/store/Script.vala` — scripts catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.epoch++;
					this.busy = false;
					this.failed("Could not list scripts", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.epoch++;
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list scripts", e.message);
					}
					return;
				}
```

##### `controller/store/Repository.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list repositories", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list repositories", e.message);
					}
					return;
				}
```

##### `controller/store/Distributable.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list distributables", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list distributables", e.message);
					}
					return;
				}
```

##### `controller/store/TaskTarget.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.finish_load();
					this.failed("Could not list tasks", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.finish_load();
					if (this.app.rpc.connected) {
						this.failed("Could not list tasks", e.message);
					}
					return;
				}
```

##### `controller/store/TaskTarget.vala` — `fetch_logs` catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.failed("Could not load logs", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					if (this.app.rpc.connected) {
						this.failed("Could not load logs", e.message);
					}
					return;
				}
```

##### `controller/store/TaskTarget.vala` — script search catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.failed("Could not find script", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					if (this.app.rpc.connected) {
						this.failed("Could not find script", e.message);
					}
					return;
				}
```

##### `controller/store/MachineGeneral.vala` — detail catch

#### Remove

```vala
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					this.failed("Could not load MachineGeneral.detail", e.message);
				}
				return false;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not load MachineGeneral.detail", e.message);
					}
				}
				return false;
			}
```

##### `controller/store/MachineGeneral.vala` — CpuInfo catch

#### Remove

```vala
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					this.failed("Could not load CpuInfo.list", e.message);
				}
				return false;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not load CpuInfo.list", e.message);
					}
				}
				return false;
			}
```

##### `controller/store/MachineGeneral.vala` — OsVersion catch

#### Remove

```vala
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					this.failed("Could not load OsVersion.list", e.message);
				}
				return false;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not load OsVersion.list", e.message);
					}
				}
				return false;
			}
```

##### `controller/store/MachineGeneral.vala` — OsReleases catch

#### Remove

```vala
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					this.failed("Could not load OsReleases.list", e.message);
				}
				return false;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not load OsReleases.list", e.message);
					}
				}
				return false;
			}
```

##### `controller/store/MachineGeneral.vala` — `load_section` catch

#### Remove

```vala
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					this.failed("Could not load " + method, e.message);
				}
				return false;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				if (epoch == this.epoch) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not load " + method, e.message);
					}
				}
				return false;
			}
```

##### `controller/store/Monitoring/Issues.vala` — `load` catch

#### Remove

```vala
			} catch (GLib.Error e) {
				this.busy = false;
				if (!quiet) {
					this.failed(e.message);
				}
				return;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				this.busy = false;
				if (!quiet && this.app.rpc.connected) {
					this.failed(e.message);
				}
				return;
			}
```

##### `controller/store/Monitoring/AgentChecks.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not load monitors: " + e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not load monitors: " + e.message);
					}
					return;
				}
```

##### `controller/store/Monitoring/Services.vala` — `load` catch

#### Remove

```vala
			} catch (GLib.Error e) {
				this.failed(e.message);
				this.busy = false;
				return;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				this.busy = false;
				if (this.app.rpc.connected) {
					this.failed(e.message);
				}
				return;
			}
```

##### `controller/store/Monitoring/EditAssets.vala` — `load` catch

#### Remove

```vala
			} catch (GLib.Error e) {
				this.busy = false;
				this.failed(e.message);
				return;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				this.busy = false;
				if (this.app.rpc.connected) {
					this.failed(e.message);
				}
				return;
			}
```

##### `controller/store/Monitoring/EditResolutions.vala` — `load` catch

#### Remove

```vala
			} catch (GLib.Error e) {
				this.busy = false;
				this.failed(e.message);
				return;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				this.busy = false;
				if (this.app.rpc.connected) {
					this.failed(e.message);
				}
				return;
			}
```

##### `controller/store/AptDepends.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list packages", e.message);
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list packages", e.message);
					}
				}
```

##### `controller/store/Distribute.vala` — list catch

#### Remove

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					this.failed("Could not list machines", e.message);
					return;
				}
```

#### Replace with

```vala
				} catch (GLib.Error e) {
					this.busy = false;
					if (this.app.rpc.connected) {
						this.failed("Could not list machines", e.message);
					}
					return;
				}
```

##### `controller/tab/Dashboard.vala` — `fill` connection toasts

#### Remove

```vala
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast("Could not load assets: " + e.message));
				return;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				if (this.window.app.rpc.connected) {
					this.toasts.add_toast(new Adw.Toast("Could not load assets: " + e.message));
				}
				return;
			}
```

#### Remove

```vala
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast("Could not list machines: " + e.message));
				return;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				if (this.window.app.rpc.connected) {
					this.toasts.add_toast(new Adw.Toast("Could not list machines: " + e.message));
				}
				return;
			}
```

#### Remove

```vala
			} catch (GLib.Error e) {
				this.toasts.add_toast(new Adw.Toast("Could not load active issues: " + e.message));
				return;
			}
```

#### Replace with

```vala
			} catch (GLib.Error e) {
				if (this.window.app.rpc.connected) {
					this.toasts.add_toast(new Adw.Toast("Could not load active issues: " + e.message));
				}
				return;
			}
```

##### `controller/tab/Asset/SystemInfo.vala` — sheet export catch

#### Remove

```vala
					} catch (GLib.Error e) {
						this.exporting = false;
						save.sensitive = true;
						var notice = new Argus.Shared.Notice(
							"Could not list machines", e.message);
						notice.add_response("ok", "OK");
						notice.present(this);
						return;
					}
```

#### Replace with

```vala
					} catch (GLib.Error e) {
						this.exporting = false;
						save.sensitive = true;
						if (this.window.app.rpc.connected) {
							var notice = new Argus.Shared.Notice(
								"Could not list machines", e.message);
							notice.add_response("ok", "OK");
							notice.present(this);
						}
						return;
					}
```

##### `controller/tab/Asset/Programs.vala` — matrix export catch

#### Remove

```vala
					} catch (GLib.Error e) {
						this.exporting = false;
						save.sensitive = true;
						var notice = new Argus.Shared.Notice(
							"Could not list Windows programs", e.message);
						notice.add_response("ok", "OK");
						notice.present(this);
						return;
					}
```

#### Replace with

```vala
					} catch (GLib.Error e) {
						this.exporting = false;
						save.sensitive = true;
						if (this.window.app.rpc.connected) {
							var notice = new Argus.Shared.Notice(
								"Could not list Windows programs", e.message);
							notice.add_response("ok", "OK");
							notice.present(this);
						}
						return;
					}
```

List and load Notice handlers become toasts. A server error while the link is up still reaches `failed`, so that toast stays on the page that asked. Invalid reply and a user action can still reach `failed`. Spreadsheet save and open stay Notice.

##### Notice handlers — replace each with a toast

#### Remove — `controller/tab/Asset/SystemInfo.vala`

```vala
			this.store.failed.connect((heading, message) => {
				var notice = new Argus.Shared.Notice(heading, message);
				notice.add_response("ok", "OK");
				notice.present(this);
			});
```

#### Replace with

```vala
			this.store.failed.connect((heading, message) => {
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
```

Apply that same Remove / Replace with on:

- `controller/tab/Asset/DebPackages.vala`
- `controller/tab/Asset/RpmPackages.vala`
- `controller/tab/Asset/Programs.vala`
- `controller/tab/Asset/Machine/DebPackages.vala`
- `controller/tab/Asset/Machine/RpmPackages.vala`
- `controller/tab/Asset/Machine/Programs.vala`
- `controller/tab/Asset/Machine/Users.vala`
- `controller/tab/Asset/Machine/Groups.vala`
- `controller/tab/Asset/Machine/Storage.vala`
- `controller/tab/Asset/Machine/General.vala`
- `controller/tab/Asset/Machine/InterfaceAddresses.vala`
- `controller/tab/Scripts.vala`

#### Remove — `controller/tab/Repository.vala`

```vala
			this.store.failed.connect((heading, message) => {
				if (this.dialog.showing) {
					return;
				}
				var notice = new Argus.Shared.Notice(heading, message);
				notice.add_response("ok", "OK");
				notice.present(this);
			});
```

#### Replace with

```vala
			this.store.failed.connect((heading, message) => {
				if (this.dialog.showing) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
```

#### Remove — `controller/tab/Distributables.vala`

```vala
			this.store.failed.connect((heading, message) => {
				if (this.distribute.showing) {
					return;
				}
				var notice = new Argus.Shared.Notice(heading, message);
				notice.add_response("ok", "OK");
				notice.present(this);
			});
```

#### Replace with

```vala
			this.store.failed.connect((heading, message) => {
				if (this.distribute.showing) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
```

#### Remove — `controller/tab/Register/Current.vala`

```vala
			this.store.failed.connect((heading, message) => {
				remove_queue.clear();
				removing_label.visible = false;
				var notice = new Argus.Shared.Notice(heading, message);
				notice.add_response("ok", "OK");
				notice.present(this);
			});
```

#### Replace with

```vala
			this.store.failed.connect((heading, message) => {
				remove_queue.clear();
				removing_label.visible = false;
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
```

#### Remove — `controller/dialog/PackageMachines.vala`

```vala
			this.store.failed.connect((heading, message) => {
				if (!this.showing) {
					return;
				}
				var notice = new Argus.Shared.Notice(heading, message);
				notice.add_response("ok", "OK");
				notice.present(this);
			});
```

#### Replace with

```vala
			this.store.failed.connect((heading, message) => {
				if (!this.showing) {
					return;
				}
				this.toasts.add_toast(new Adw.Toast(heading + ": " + message));
			});
```

`controller/dialog/Distribute.vala`, `controller/dialog/Repository.vala`, and `controller/dialog/AptDepends.vala` have no toast overlay. Leave those Notice handlers. A connection throw no longer reaches them. A server error while the link is up still does.

#### Phase 3 ✔️ — windows lock the current page while retrying

**Why:** A drop must not jump to the Dashboard. The user cannot keep working.

**Where:** window fields; wrap `pages` in an overlay; replace `state` listen with `notify["link"]`; replace `show_link` so it reads `session.link`; call `dashboard.connect` when the controller session is attached. Dashboard paint moves to Phase 4. Dashboard **Reconnect** keeps calling `attempt.begin`.

**Depends on:** Phase 1.

##### `controller/Window.vala` — fields after `closed`

#### Add

```vala
		private string held_place = "";
		private Gtk.Overlay hold;
		private Gtk.Box wait;
		private Gtk.Label wait_label;
		private Adw.Spinner wait_spin;
```

##### `controller/Window.vala` — wrap the page stack

#### Remove

```vala
			var pages = this.pages;
			this.content_bar.content = pages;
```

#### Replace with

```vala
			var pages = this.pages;
			this.hold = new Gtk.Overlay() {
				hexpand = true,
				vexpand = true,
				child = pages
			};
			this.wait_spin = new Adw.Spinner() {
				width_request = 48,
				height_request = 48,
				halign = Gtk.Align.CENTER
			};
			this.wait_label = new Gtk.Label("") {
				halign = Gtk.Align.CENTER
			};
			this.wait = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				visible = false
			};
			this.wait.append(this.wait_spin);
			this.wait.append(this.wait_label);
			this.hold.add_overlay(this.wait);
			this.content_bar.content = this.hold;
```

##### `controller/Window.vala` — listen to `link`

#### Remove

```vala
					this.session.state.disconnect(this.show_link);
```

#### Remove

```vala
				session.state.connect(this.show_link);
				session.pause = 30;
				session.watching = true;
				this.show_link(session.connected, session.dialing);
```

#### Replace with

```vala
				session.notify["link"].connect(() => {
					this.show_link();
				});
				this.dashboard.connect(session);
				session.pause = 30;
				session.watching = true;
				this.show_link();
```

##### `controller/Window.vala` — replace `show_link`

#### Remove

```vala
		private void show_link(bool connected, bool dialing)
		{
			if (connected) {
				this.dashboard.remove_css_class("dashboard-offline");
			} else {
				this.dashboard.add_css_class("dashboard-offline");
			}
			this.dashboard.reconnect.visible = !connected;
			this.dashboard.reconnect.sensitive = !dialing;
			if (dialing) {
				this.dashboard.reconnect.label = "Reconnecting...";
			}
			if (!dialing) {
				this.dashboard.reconnect.label = "Reconnect";
			}
			if (!connected && this.was_connected &&
				this.pages.visible_child_name != "dashboard") {
				this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
			}
			if (!connected && this.was_connected) {
				this.registration_relay.stop();
			}
			if (!connected && this.was_connected && !this.told_offline) {
				foreach (var agent_id in this.rdp.screens.keys) {
					this.rdp.toast(agent_id,
						Argus.Rdp.State.RETRY_SERVER_DISCONNECTED, 1);
				}
				this.told_offline = true;
			}
			if (!connected && this.was_connected) {
				this.was_connected = false;
			}
			if (connected) {
				this.title_label.label = "Argus RM Controller " + Argus.VERSION;
				this.title_label.css_classes = { "title" };
			}
			if (connected && this.told_offline) {
				foreach (var agent_id in this.rdp.screens.keys) {
					this.rdp.toast(agent_id,
						Argus.Rdp.State.SUCCESS_SERVER_RECONNECTED, 0);
				}
				this.told_offline = false;
				this.told_wait = false;
			}
			if (connected && !this.was_connected) {
				this.check_bulk_open.begin();
			}
			if (connected) {
				this.was_connected = true;
			}
			if (!connected && dialing) {
				this.title_label.label = "Reconnecting...";
				this.title_label.css_classes = { "title", "offline-title" };
				this.told_wait = false;
			}
			if (!connected && !dialing) {
				this.title_label.label = "Offline";
				this.title_label.css_classes = { "title", "offline-title" };
			}
			if (!connected && !dialing && !this.told_wait && !this.was_connected) {
				foreach (var agent_id in this.rdp.screens.keys) {
					this.rdp.toast(agent_id,
						Argus.Rdp.State.RETRY_SERVER_CONNECT_REFUSED, 1);
				}
				this.told_wait = true;
			}
		}
```

#### Replace with

```vala
		private void show_link()
		{
			if (this.session == null) {
				return;
			}
			switch (this.session.link) {
				case Argus.Controller.Session.Link.UP:
					this.wait.visible = false;
					this.tabs.sensitive = true;
					if (this.told_offline) {
						foreach (var agent_id in this.rdp.screens.keys) {
							this.rdp.toast(agent_id,
								Argus.Rdp.State.SUCCESS_SERVER_RECONNECTED, 0);
						}
						this.told_offline = false;
						this.told_wait = false;
					}
					if (!this.was_connected) {
						this.check_bulk_open.begin();
					}
					if (this.held_place != "") {
						this.tabs.select_key(this.held_place);
						this.held_place = "";
					}
					this.was_connected = true;
					break;

				case Argus.Controller.Session.Link.DIALING:
				case Argus.Controller.Session.Link.WAITING:
					if (this.was_connected && this.held_place == "") {
						this.held_place = this.pages.visible_child_name;
					}
					this.tabs.sensitive = false;
					this.wait.visible = true;
					this.wait_label.label = "Reconnecting, attempt " +
						this.session.try_n.to_string() + " of 3";
					if (this.was_connected) {
						this.registration_relay.stop();
					}
					if (this.was_connected && !this.told_offline) {
						foreach (var agent_id in this.rdp.screens.keys) {
							this.rdp.toast(agent_id,
								Argus.Rdp.State.RETRY_SERVER_DISCONNECTED, 1);
						}
						this.told_offline = true;
					}
					if (this.was_connected) {
						this.was_connected = false;
					}
					this.told_wait = false;
					break;

				case Argus.Controller.Session.Link.DOWN:
					this.wait.visible = false;
					this.tabs.sensitive = false;
					this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
					if (!this.told_wait && !this.was_connected) {
						foreach (var agent_id in this.rdp.screens.keys) {
							this.rdp.toast(agent_id,
								Argus.Rdp.State.RETRY_SERVER_CONNECT_REFUSED, 1);
						}
						this.told_wait = true;
					}
					break;
			}
		}
```

##### `controller/android/Window.vala` — fields after `closed`

#### Add

```vala
		private string held_place = "";
		private Gtk.Overlay hold;
		private Gtk.Box wait;
		private Gtk.Label wait_label;
		private Adw.Spinner wait_spin;
		private Gtk.ToggleButton menu_button;
```

##### `controller/android/Window.vala` — keep the menu button

#### Remove

```vala
			var menu_button = new Gtk.ToggleButton() {
				icon_name = "open-menu-symbolic",
				tooltip_text = "Menu"
			};
			this.content_header.pack_start(menu_button);
```

#### Replace with

```vala
			this.menu_button = new Gtk.ToggleButton() {
				icon_name = "open-menu-symbolic",
				tooltip_text = "Menu"
			};
			this.content_header.pack_start(this.menu_button);
```

#### Remove

```vala
			split.bind_property("show-sidebar", menu_button, "active",
				GLib.BindingFlags.BIDIRECTIONAL | GLib.BindingFlags.SYNC_CREATE);
```

#### Replace with

```vala
			split.bind_property("show-sidebar", this.menu_button, "active",
				GLib.BindingFlags.BIDIRECTIONAL | GLib.BindingFlags.SYNC_CREATE);
```

##### `controller/android/Window.vala` — wrap the page stack

#### Remove

```vala
			var pages = this.pages;
			this.content_bar.content = pages;
```

#### Replace with

```vala
			var pages = this.pages;
			this.hold = new Gtk.Overlay() {
				hexpand = true,
				vexpand = true,
				child = pages
			};
			this.wait_spin = new Adw.Spinner() {
				width_request = 48,
				height_request = 48,
				halign = Gtk.Align.CENTER
			};
			this.wait_label = new Gtk.Label("") {
				halign = Gtk.Align.CENTER
			};
			this.wait = new Gtk.Box(Gtk.Orientation.VERTICAL, 12) {
				halign = Gtk.Align.CENTER,
				valign = Gtk.Align.CENTER,
				visible = false
			};
			this.wait.append(this.wait_spin);
			this.wait.append(this.wait_label);
			this.hold.add_overlay(this.wait);
			this.content_bar.content = this.hold;
```

##### `controller/android/Window.vala` — listen to `link`

#### Remove

```vala
					this.session.state.disconnect(this.show_link);
```

#### Remove

```vala
				this.session.state.disconnect(this.show_link);
```

#### Remove

```vala
				this.session.state.disconnect(this.show_link);
				this.session.watching = false;
				this.session = null;
```

#### Replace with

```vala
				this.session.watching = false;
				this.session = null;
```

#### Remove

```vala
				session.state.connect(this.show_link);
				session.pause = 5;
				session.watching = true;
				this.show_link(session.connected, session.dialing);
```

#### Replace with

```vala
				session.notify["link"].connect(() => {
					this.show_link();
				});
				this.dashboard.connect(session);
				session.pause = 5;
				session.watching = true;
				this.show_link();
```

Dashboard **Reconnect** and the Android title press keep calling `attempt.begin`.

##### `controller/android/Window.vala` — replace `show_link`

#### Remove

```vala
		private void show_link(bool connected, bool dialing)
		{
			if (connected) {
				this.dashboard.remove_css_class("dashboard-offline");
			} else {
				this.dashboard.add_css_class("dashboard-offline");
			}
			this.dashboard.reconnect.visible = !connected;
			this.dashboard.reconnect.sensitive = !dialing;
			if (dialing) {
				this.dashboard.reconnect.label = "Reconnecting...";
			}
			if (!dialing) {
				this.dashboard.reconnect.label = "Reconnect";
			}
			if (!connected && this.was_connected &&
				this.pages.visible_child_name != "dashboard") {
				this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
			}
			if (!connected && this.was_connected) {
				this.was_connected = false;
			}
			if (connected) {
				this.title_label.label = "Argus RM Controller " + Argus.VERSION;
				this.title_label.css_classes = { "title" };
			}
			if (connected && !this.was_connected) {
				this.check_bulk_open.begin();
			}
			if (connected) {
				this.was_connected = true;
			}
			if (!connected && dialing) {
				this.title_label.label = "Reconnecting...";
				this.title_label.css_classes = { "title", "offline-title" };
			}
			if (!connected && !dialing) {
				this.title_label.label = "Offline";
				this.title_label.css_classes = { "title", "offline-title" };
			}
		}
```

#### Replace with

```vala
		private void show_link()
		{
			if (this.session == null) {
				return;
			}
			switch (this.session.link) {
				case Argus.Controller.Session.Link.UP:
					this.wait.visible = false;
					this.tabs.sensitive = true;
					this.menu_button.sensitive = true;
					if (!this.was_connected) {
						this.check_bulk_open.begin();
					}
					if (this.held_place != "") {
						this.tabs.select_key(this.held_place);
						this.held_place = "";
					}
					this.was_connected = true;
					break;

				case Argus.Controller.Session.Link.DIALING:
				case Argus.Controller.Session.Link.WAITING:
					if (this.was_connected && this.held_place == "") {
						this.held_place = this.pages.visible_child_name;
					}
					this.tabs.sensitive = false;
					this.menu_button.sensitive = false;
					this.wait.visible = true;
					this.wait_label.label = "Reconnecting, attempt " +
						this.session.try_n.to_string() + " of 3";
					if (this.was_connected) {
						this.was_connected = false;
					}
					break;

				case Argus.Controller.Session.Link.DOWN:
					this.wait.visible = false;
					this.tabs.sensitive = false;
					this.menu_button.sensitive = false;
					this.tabs.places.select_row(this.tabs.places.get_row_at_index(0));
					break;
			}
		}
```

Give-up leaves the sidebar locked. **Switch company** on the Dashboard page still opens Settings. The sidebar title stays the application name.

#### Phase 4 ✔️ — Dashboard wraps tiles and places in one block

**Why:** The CSS hide never sat on a block. Opacity belongs on that block. Dashboard watches `notify["link"]` and paints its own reconnect button and hide.

**Where:** Dashboard field after `places`; wrap after `places` is built; `connect` after `watch_bulk`; both windows call `connect` when they attach the controller session; remove the CSS rule.

**Depends on:** Phase 1 `link`. Phase 3 window attaches the session and no longer paints Dashboard chrome.

`connect` is a new method. This proposal names it. The window calls it when the controller session exists. Later watches can go in the same method. The sample company session is not `Argus.Controller.Session`, so the window never calls `connect` there.

##### `controller/tab/Dashboard.vala` — field

#### Add — after `places`

```vala
		/**
		 * Tiles and place links.
		 *
		 * Opacity 0 while the link is down on this page after
		 * reconnect has given up.
		 */
		public Gtk.Box body;
```

##### `controller/tab/Dashboard.vala` — wrap

#### Remove

```vala
			page.append(this.flow);
```

#### Remove

```vala
			this.places.append(registration);
			page.append(this.places);
```

#### Replace with

```vala
			this.places.append(registration);
			this.body = new Gtk.Box(Gtk.Orientation.VERTICAL, 0) {
				hexpand = true
			};
			this.body.append(this.flow);
			this.body.append(this.places);
			page.append(this.body);
```

##### `controller/tab/Dashboard.vala` — `connect`

#### Add — after `watch_bulk`

```vala
		/**
		 * Attach this page to the controller session.
		 *
		 * The window calls this when it attaches the session.
		 * The first watch paints reconnect and the tile block
		 * from {@link Session.link}. ''DOWN'' shows
		 * {@link reconnect} and sets {@link body} opacity 0.
		 * Any other link restores opacity 1 and hides
		 * {@link reconnect}. After the watch is attached,
		 * {@link GLib.Object.notify_property} fires the current
		 * link once. Later watches can sit here too.
		 *
		 * @param session the controller session for this window
		 */
		public void connect(Argus.Controller.Session session)
		{
			session.notify["link"].connect(() => {
				switch (session.link) {
					case Argus.Controller.Session.Link.UP:
						this.remove_css_class("dashboard-offline");
						this.body.opacity = 1;
						this.reconnect.visible = false;
						break;

					case Argus.Controller.Session.Link.DIALING:
					case Argus.Controller.Session.Link.WAITING:
						this.add_css_class("dashboard-offline");
						this.body.opacity = 1;
						this.reconnect.visible = false;
						break;

					case Argus.Controller.Session.Link.DOWN:
						this.add_css_class("dashboard-offline");
						this.body.opacity = 0;
						this.reconnect.visible = true;
						this.reconnect.sensitive = true;
						this.reconnect.label = "Reconnect";
						break;
				}
			});
			session.notify_property("link");
		}
```

##### `controller/resources/style.css`

#### Remove

```css
.is-narrow.dashboard-offline .dashboard-tiles,
.is-narrow.dashboard-offline .dashboard-places {
	opacity: 0;
	min-height: 0;
	max-height: 0;
	margin: 0;
	padding: 0;
}
```

The opacity hide runs at every width when give-up shows the Dashboard, on Windows and on Android.

### LLM

- ℹ️ Split from Phase 15 of `2026-12-20-ISSUE-android-review-easy-wins.md`. That phase still said Dashboard Offline / Reconnecting was enough.
- ℹ️ Older drop UX: `done/2026-12-13-FIXED-android-controller-drops-connection-on-task.md` asked to stay on the page when a fast reconnect works, and to use the Dashboard when autoreconnect gives up.
- ℹ️ Session wrapper: `done/2026-12-17-CLOSED-session-connection-check.md`. Do not add this to libocrpc.
- ℹ️ Narrow Dashboard hide while offline: Phase 17 of the Android review. CSS is in the tree for `is-narrow` only. Desktop `is_narrow` is always false. Android landscape is not narrow.
- ℹ️ 2026-12-23: user suspects that CSS hide never worked. Hide should be opacity on a wrapping block, not CSS on FlowBox and places.
- 💩 GTK CSS `max-height` on a FlowBox is a likely reason the old hide failed. Not reproduced on a phone this turn.
- ℹ️ 2026-12-23: user said give-up still goes to the Dashboard, with header, Switch company, and Reconnect left.
- ℹ️ 2026-12-23: after complete failure the Dashboard offers Reconnect or Switch company. A successful Reconnect returns to the stored place.
- ℹ️ 2026-12-23: user rejected per-page Notice-to-toast edits. Failures belong on the session. Stores keep previous rows.
- ℹ️ Library `call` throws. Library `failed` already fires. Controller never connects that signal.
- ℹ️ 2026-12-23: attempt cap is 3. Bootstrap startup give-up is a different path.
- ℹ️ 2026-12-23: user asked why `tries` is a property if the cap is not adjusted. It is not. `attempt` stops at 3. The overlay paints `of 3`. `pause` stays a property because the two windows set different waits.
- ℹ️ 2026-12-23: desktop and Android use the same lockdown.
- ℹ️ 2026-12-23: a server error while the link is up stays on the page that asked. The session does not toast it. Phase 2 drops `failed` only when `!rpc.connected`.
- ℹ️ 2026-12-23: offline Dashboard hide runs on Windows and Android, at every width.
- ℹ️ 2026-12-23: library `allow_reconnect` stays off for now. Revisit later.
- ℹ️ 2026-12-23: user asked for real proposed code in this report.
- ℹ️ 2026-12-23: `connected` is library `OLLMrpc.Client.Session.connected`. `watching` and `dialing` are controller booleans. Library `redialing` is unused while `allow_reconnect` is false.
- ℹ️ 2026-12-23: user asked for an enum state. Phase 1 replaces `dialing` and `gave_up` with `Link` (`UP`, `DIALING`, `WAITING`, `DOWN`). `watching` stays a boolean. Stores still read `rpc.connected`.
- ℹ️ 2026-12-23: user said `resume` is pointless. Dashboard **Reconnect** keeps calling `attempt`. After `DOWN`, `attempt` clears `try_n` and starts a new run.
- ℹ️ 2026-12-23: user asked where link status comes from, and asked for notify on a property. Library `connected` plus controller `attempt` write `link`. Dashboard and both windows watch `notify["link"]`. The `state` signal goes.
- ℹ️ Dashboard `connect` is named in Phase 4. The window calls it when the controller session is attached. Other watches can go in that method later.
- ℹ️ The constructor `session != null` check was for the sample company cast and for Android Dashboard construction. `connect` removes that grab. Sample company never attaches a controller session.
- ℹ️ Dashboard paint is inlined in `connect`. There is no Dashboard `show_link` method.
- ℹ️ 2026-12-23: user said the method is `connect`, not `watch_link`.
- ℹ️ 2026-12-23: user asked to fire the current link after connect instead of copying the switch. Phase 4 calls `notify_property("link")`. The tree already uses that on `picked` and task display properties.
- 🚫 Do not write a fake `link` and then write the real value. The window already watches `notify["link"]`, so a fake `DOWN` would lock the menu and jump to the Dashboard.
- ℹ️ 2026-12-23: user said the application title should not change while offline or dialing. Overlay text covers the retry run. Dashboard **Reconnect** covers give-up.
- ℹ️ 2026-12-23: user asked how this plan interacts with OLLMchat library retries.
- ℹ️ Library `retries` / `lost` is the OLLMchat files-daemon path. OLLMchat `Window.vala` sets `retries = 1`. Argus Bootstrap does not set `retries`.
- ℹ️ Library `allow_reconnect` redials a dropped socket up to three times. Argus Bootstrap sets it false so that redial does not fight controller `Session.attempt`. CHANGELOG 0.1.156.
- ℹ️ This plan caps controller `attempt`. It does not enable library `retries` or `allow_reconnect`.
- ℹ️ 2026-12-23: user asked why the plan does not use the library retries, and whether that is feasible.
- ℹ️ Library `retries` / `lost` is not feasible as the reconnect. It does not dial. With the socket already down it retries a throw, then waits up to 60 seconds for Retry / Close.
- ℹ️ Library `allow_reconnect` is feasible as the three drop redials. It already holds in-flight calls. Gaps: protected `redialing` / `redial_tries`, no pause, `connected` stays true, hardcoded cap 3, known hang if `connect` never returns.
- ℹ️ 2026-12-17 session wrapper originally left `allow_reconnect` true. CHANGELOG 0.1.156 later turned it off so it would not fight controller `attempt`.
- 🚫 Do not set `retries >= 1` on the controller session. That is the OLLMchat files-daemon dialog path, not a management-server redial.
- 🚫 Do not turn `allow_reconnect` on while controller `disconnect` still starts `attempt`. That is the fight CHANGELOG 0.1.156 recorded.
- ℹ️ Library `allow_reconnect` is left off for this change. A later pass can revisit it.
- 🚫 Do not treat Notice-to-toast as the connection-failure fix. Connection throws stop at the session.
- 🚫 Do not jump to the Dashboard on the first drop. Jump when the retry run gives up and **Reconnect** is shown.
- ✅ 2026-12-23: User confirmed Phase Fifteen done.
- Paths: `docs/bug-fix-process.md`, `controller/Session.vala`, `controller/Demo/Session.vala`, `controller/Window.vala`, `controller/android/Window.vala`, `controller/TabList.vala`, `controller/tab/Dashboard.vala`, `controller/resources/style.css`, `controller/store/SystemInfo.vala`, `controller/tab/Asset/SystemInfo.vala`, `controller/Application.vala`, `controller/dialog/Bootstrap.vala`, `OLLMchat/libocrpc/Client/Session.vala`, `OLLMchat/libocrpc/Client/SocketSessionBase.vala`.
