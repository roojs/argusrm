# Android search toggle focuses entry but IME keyboard never opens

**Status:** ⏳

### User decisions required

- 💩 Repro on an Android emulator or device before any fix — no emulator was active when this was filed; defer implementation until IME behavior is confirmed.

### User reported

- 🔷 Serious usability bug on Android: on pretty much every location, when you tap the button to show search, focus goes to the search bar but you never get a keyboard.

### Success scenario

- On Android (`is_narrow`), tapping the search icon on any list page reveals the search row, focuses `Gtk.SearchEntry`, and the soft keyboard opens so the operator can type immediately.
- Dismissing search or pressing Back hides the search row and closes the keyboard without leaving a focused but idle entry.

### Current behavior

- What you said
  - On Android, search is behind a toggle on most narrow list pages.
  - Tapping that toggle puts focus in the search bar.
  - The soft keyboard does not appear, so search is unusable without an external keyboard.
- Observable outcome
  - Reported from a physical Android session in chat; not re-run in this filing.
  - No emulator capture or `controller.log` from a repro in this session.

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
- No `show_keyboard`, `Gtk.IMContext`, or Android-specific focus helper under `controller/android/` in a quick grep — focus is GTK `grab_focus()` only.

### Debugging

- Current debug output
  - None.

### Proposed fix

- Investigate
  - Repro on Android emulator or device: pick Monitoring → Monitors, Assets → Machines, and one Registration list; toggle search; note whether focus ring appears and whether IME opens.
  - Compare distribution build vs debug; note GTK/Android version if relevant.
  - If focus is on `Gtk.SearchEntry` but IME stays hidden, check whether programmatic focus after `ToggleButton` needs a realized widget, idle callback, or platform IME show (GTK Android or JNI) — root cause must be confirmed before code, not a defensive retry loop.
  - If some pages work and others do not, diff widget parent visibility, `search_bar.visible`, and map state at toggle time.

### LLM

- ℹ️ Opened 2026-12-30 from user report; documentation-only — no product changes.
- 🚫 Do not fold this into `2026-12-24-ISSUE-narrow-monitoring-and-edit-monitor.md` or reopen Phase 15 keyboard chrome there; user asked for a separate minor issue log only.
- ⏳ No proposal fences until emulator/device evidence.