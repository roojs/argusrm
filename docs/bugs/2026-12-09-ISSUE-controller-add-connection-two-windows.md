# Add connection opens Connecting and Not registered, and Connecting will not close

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 Add connection on the controller opened two windows, one saying Connecting and one saying Not registered. Both are wrong.
- 🔷 The expected window is Not registered, looking for servers, with the Argus logo, and without the timer or the tiny icons.
- 🔷 Manual connect is unclear. It should be connect to a machine by IP address.
- 🔷 Register on this machine should be connect to the Argus RM server on this machine.
- 🔷 Those two windows need to be fixed.
- 🔷 Closing Not registered leaves the Connecting dialog, and that dialog cannot be closed.

### Success scenario

- Add a connection shows one window: the Argus logo, Not registered, Looking for a management server, and no timer or information icon.
- The buttons are Connect to machine by IP address and, on Linux, Connect to Argus RM server on this machine.
- Closing that window returns to the main window.
- No Connecting dialog is left on screen, and its close button is not required to escape.

### Current behavior

- What you said: add connection showed Connecting and Not registered together, and closing Not registered left Connecting with no way to close it.
- Tool calls: read of [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala), [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala), [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala), and [`docs/controller-startup.md`](../controller-startup.md).
- Observable outcome: the add row presents the startup dialog, whose heading is still Connecting, and the hunt dialog on top of it. The startup dialog refuses `close()` while the hunt is open.

### Codebase observed behavior

- [`controller/tab/Settings.vala`](../../controller/tab/Settings.vala) presents a new startup dialog for `add`.
- [`controller/dialog/Bootstrap.vala`](../../controller/dialog/Bootstrap.vala) `check` calls `connect_remote` when `adding` is set, and does not change the default heading Connecting.
- `connect_remote` presents [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) and sets `can_close` false.
- Linux `request_close` calls `close()` without setting `can_close` true, so the startup dialog stays.
- The controller hunt shows a timer, an information icon, Manual connect, and Register on this machine. The logo stays hidden.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✔️ Phase 1 — One window, and it can be left

The hunt is the only window. The startup dialog stays unpresented until it has its own page. Closing the hunt closes that dialog, including when `can_close` was false.

#### Replace with — `controller/dialog/Bootstrap.vala` `request_close`

```vala
		private void request_close()
		{
			this.can_close = true;
#if ANDROID
			this.force_close();
#else
			this.close();
#endif
		}
```

#### Replace with — `controller/dialog/Bootstrap.vala` constructor tail

```vala
			this.follow = follow;
			this.check();
			if (this.registration_dialog_open || this.on_screen) {
				return;
			}
			this.present(this.follow);
			this.on_screen = true;
```

`page` and `show_connecting` present when `on_screen` is false. `connect_remote` hides this dialog when it is already up, and presents the hunt over `follow`. Callers no longer call `present` themselves.

### ✔️ Phase 2 — Hunt page

The controller hunt matches the listening page: logo, both lines the same size, no timer, no information icon. The buttons name the two actions.

#### Replace with — `shared/RegisterWindow.vala` `show_add` controller branch labels and icons

```vala
				this.listen_logo.visible = true;
				this.status_heading.remove_css_class("title-2");
				this.status_heading.add_css_class("title-1");
				this.listen_label.add_css_class("title-1");
				this.listen_timer.visible = false;
				this.listen_info.visible = false;
				this.address_button.label = "Connect to machine by IP address";
```

```vala
					this.register_local_button = new Gtk.Button.with_label(
						"Connect to Argus RM server on this machine") {
```

### LLM

- ℹ️ Root cause is two presents: Settings presents Bootstrap while `connect_remote` presents RegisterWindow, and Linux `close()` is ignored because `can_close` is false.
- ℹ️ Button copy is the wording from this report. Failure pages still say Register on this machine.
- ℹ️ `ninja -C build controller/argusrm-controller` completed. Pre-existing Vala warnings only.
- ℹ️ The first check does not present the dialog. The constructor presents it unless the hunt is already up. A hunt that is the only window quits the process if `close()` does not run.
- ℹ️ Slugs read before the edit: temporary-variables, this-prefix, reducing-nesting, line-length-breaking, brace-placement, docblocks, agent-compliance-gate.
