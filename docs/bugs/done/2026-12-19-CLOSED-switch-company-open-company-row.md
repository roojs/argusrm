# The open company on Switch company stays collapsed

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 On Switch company, the company that is open should start expanded.
- 🔷 Edit name sits inside that row, above deregister and connect or disconnect.
- 🔷 Save sits there too.
- 🔷 Do not use a second row that says Save.
- 🔷 Put the typical save disk icon on the right of the company name, where the pencil is.
- 🔷 Click that icon to save the name.
- 🔷 Expanding another saved company row should allow editing that company's name as well.
- 🔷 There is no need to save the name. Save it as it is typed.

### Success scenario

- Switch company opens with the company that is open already expanded.
- That row holds the company name above Deregister and disconnect.
- Expanding another saved company shows the same company name row above Connect.
- There is no Save name row and no save disk.
- Typing in the company name writes that company's name.
- Saving a company that is not open does not change the open company's name.
- The Connected company group is gone.

### Current behavior

- What you said
  - The open company should start expanded, with the name inside that row.
  - Save should be the disk icon on the name row, not a second Save row.
  - Expanding another saved company should allow editing that name too.
  - The name should save as it is typed.
- Observable outcome
  - Before this apply, the open company started expanded.
  - Company name was one row, and Save name was the next row.
  - The Company name entry showed the Adwaita pencil on the right.
  - Another saved company expanded to Connect only.

### Codebase observed behavior

- [`controller/tab/Settings.vala`](../../../controller/tab/Settings.vala) builds each saved company as an `Adw.ExpanderRow`.
  - Every saved company gets a Company name entry.
  - The open row sets `expanded` true, then Deregister and disconnect.
  - Other company rows offer Connect under the name entry.
  - `changed` on the entry writes that row's `hostname`. It updates `this.window.server.hostname` only for the open company.
- Save writes `hostname` on the client server row and updates the expander title.
- [`controller/tab/Monitoring/EditSettings.vala`](../../../controller/tab/Monitoring/EditSettings.vala) already puts a suffix widget on an `Adw.EntryRow` with `add_suffix`.
- Libadwaita 1.7 draws the pencil as `.edit-icon` on the right of `row.entry`.
- Demo Mode has no name field.
- [`controller/Window.vala`](../../../controller/Window.vala) and [`controller/android/Window.vala`](../../../controller/android/Window.vala) each construct this page once.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✔️ Phase 1 — The open company row holds the name

- The open company expander starts expanded.
- The name entry and Save are rows inside it, above Deregister and disconnect.
- The Connected company group goes away.
- Save still writes `hostname` the way it does now.
- Demo Mode stays as it is.

##### `controller/tab/Settings.vala` — class overview

Drop the control tour. Keep what the page is for.

#### Remove

```vala
	 * The Companies group lists each saved company, then
	 * Demo Mode. The row
	 * title is that server's host name. The subtitle is its
	 * IP addresses, cut off with an ellipsis, and a hover
	 * shows the full list. The company
	 * this window has open shows a green circle. Expanding
	 * that row offers deregister and disconnect via
	 * {@link Argus.Controller.Widget.HoldButton}. Holding for two
	 * seconds removes that saved company, closes this window,
	 * and walks the remaining companies.
	 * Expanding another row offers connect. Add a connection is
	 * the last row in that group. Connect and add open
	 * {@link Dialog.Bootstrap}. Below that, ''Connected company''
	 * names the open connection. The field defaults to its
	 * address; **Save** writes {@link Argus.Shared.SQT.Server.hostname}
	 * on the window {@link Argus.Controller.Window.server} row.
```

#### Replace with

```vala
	 * Lists each saved company, then Demo Mode.
	 *
	 * Connect and Add a connection open {@link Dialog.Bootstrap}.
```

##### `controller/tab/Settings.vala` — constructor locals

`open_expander` exists only so Save can retitle the row after the loop. The name fields move into the open branch, so that local goes away.

#### Remove

```vala
			Argus.Controller.SQT.Server? open_row = null;
			Adw.ExpanderRow? open_expander = null;
```

#### Replace with

```vala
			Argus.Controller.SQT.Server? open_row = null;
```

##### `controller/tab/Settings.vala` — open company branch

After the green prefix is added, and before the disconnect hold is built. Expand the row, then add Company name and Save name. The disconnect hold stays last.

#### Remove

```vala
				if (open) {
					open_row = row;
					open_expander = server;
					server.add_prefix(new Gtk.Label("●") {
						valign = Gtk.Align.CENTER,
						css_classes = { "server-current" }
					});
					var disconnect = new Argus.Controller.Widget.HoldButton() {
```

#### Replace with

```vala
				if (open) {
					open_row = row;
					server.expanded = true;
					server.add_prefix(new Gtk.Label("●") {
						valign = Gtk.Align.CENTER,
						css_classes = { "server-current" }
					});
					var name_entry = new Adw.EntryRow() {
						title = "Company name"
					};
					name_entry.text = row.default_display_name(this.window.host);
					var save_row = new Adw.ActionRow() {
						title = "Save name",
						activatable = true
					};
					save_row.add_prefix(
						new Gtk.Image.from_icon_name("document-save-symbolic"));
					var saved_row = row;
					var list_row = server;
					save_row.activated.connect(() => {
						var text = name_entry.text.strip();
						if (text == "") {
							return;
						}
						saved_row.hostname = text;
						this.window.server.hostname = text;
						try {
							saved_row.save(this.window.app.client_db);
						} catch (GLib.Error e) {
							GLib.warning("%s", e.message);
							return;
						}
						list_row.title = text;
					});
					server.add_row(name_entry);
					server.add_row(save_row);
					var disconnect = new Argus.Controller.Widget.HoldButton() {
```

##### `controller/tab/Settings.vala` — Connected company group

After `this.add(servers);`. The name fields now live on the open row.

#### Remove

```vala
			if (open_row != null) {
				var naming = new Adw.PreferencesGroup() {
					title = "Connected company",
					description =
						"Name for the company you have open. " +
						"The list above shows addresses until you save a name here."
				};
				var default_name = open_row.default_display_name(this.window.host);
				var name_entry = new Adw.EntryRow() {
					title = "Company name"
				};
				name_entry.text = default_name;
				var save_row = new Adw.ActionRow() {
					title = "Save name",
					activatable = true
				};
				save_row.add_prefix(
					new Gtk.Image.from_icon_name("document-save-symbolic"));
				var saved_row = open_row;
				var list_row = open_expander;
				save_row.activated.connect(() => {
					var text = name_entry.text.strip();
					if (text == "") {
						return;
					}
					saved_row.hostname = text;
					this.window.server.hostname = text;
					try {
						saved_row.save(this.window.app.client_db);
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
						return;
					}
					if (list_row != null) {
						list_row.title = text;
					}
				});
				naming.add(name_entry);
				naming.add(save_row);
				this.add(naming);
			}
```

#### ✔️ Phase 2 — Name edit on every saved company, save from the disk

- Every saved company expander gets the Company name row, with the save disk on the right.
- Drop the Save name row.
- Hide the Adwaita pencil on that entry so the disk sits where the pencil was.
- The name row sits above Deregister and disconnect, or above Connect.
- Clicking the disk writes that row's `hostname` and updates that expander title.
- Update `this.window.server.hostname` only when that row is the open company.
- Prefill the open company with `default_display_name(this.window.host)`. Prefill another company with `default_display_name()` so it does not pick up the live session address.
- Tooltip is Save.
- Demo Mode stays as it is.

##### `controller/tab/Settings.vala` — name row on each saved company

After the address subtitle is set, and before `if (open)`. Build the name entry once for every saved company.

#### Add

```vala
				var name_entry = new Adw.EntryRow() {
					title = "Company name",
					css_classes = { "company-name-entry" }
				};
				name_entry.text = row.default_display_name();
				if (open) {
					name_entry.text = row.default_display_name(this.window.host);
				}
				var save = new Gtk.Button.from_icon_name("document-save-symbolic") {
					tooltip_text = "Save",
					valign = Gtk.Align.CENTER,
					css_classes = { "flat" }
				};
				var saved_row = row;
				var list_row = server;
				var row_open = open;
				save.clicked.connect(() => {
					var text = name_entry.text.strip();
					if (text == "") {
						return;
					}
					saved_row.hostname = text;
					if (row_open) {
						this.window.server.hostname = text;
					}
					try {
						saved_row.save(this.window.app.client_db);
					} catch (GLib.Error e) {
						GLib.warning("%s", e.message);
						return;
					}
					list_row.title = text;
				});
				name_entry.add_suffix(save);
				server.add_row(name_entry);
```

##### `controller/tab/Settings.vala` — open company branch

The name row is already on the expander. Remove the Company name and Save name widgets from this branch. Deregister and disconnect stays last.

#### Remove

```vala
					var name_entry = new Adw.EntryRow() {
						title = "Company name"
					};
					name_entry.text = row.default_display_name(this.window.host);
					var save_row = new Adw.ActionRow() {
						title = "Save name",
						activatable = true
					};
					save_row.add_prefix(
						new Gtk.Image.from_icon_name("document-save-symbolic"));
					var saved_row = row;
					var list_row = server;
					save_row.activated.connect(() => {
						var text = name_entry.text.strip();
						if (text == "") {
							return;
						}
						saved_row.hostname = text;
						this.window.server.hostname = text;
						try {
							saved_row.save(this.window.app.client_db);
						} catch (GLib.Error e) {
							GLib.warning("%s", e.message);
							return;
						}
						list_row.title = text;
					});
					server.add_row(name_entry);
					server.add_row(save_row);
```

##### `controller/resources/style.css`

After `.server-current`. Hide the pencil on this entry so the suffix disk takes that side.

#### Add

```css
.company-name-entry .edit-icon {
	min-width: 0;
	min-height: 0;
	padding: 0;
	margin: 0;
	opacity: 0;
}
```

#### ✔️ Phase 3 — Save the name as it is typed

- Drop the save disk.
- Restore the Adwaita pencil on the Company name entry.
- `changed` writes that row's `hostname` and updates that expander title.
- Update `this.window.server.hostname` only when that row is the open company.
- An empty name is not written.

### LLM

- ℹ️ Spun out of easy-wins Phase 12 in 2026-12-16-ISSUE-android-review-easy-wins.md.
- ℹ️ `controller/tab/Settings.vala` is the Switch company page. The sidebar label is Switch company.
- ℹ️ Save writes `hostname` through `saved_row.save` on the client database. This report only moves the fields.
- ℹ️ Saved company names seeming to disappear after an update stayed on the easy-wins report. That was not Phase 12.
- 💩 Demo Mode when it is open could start expanded as well. The user asked for the open company. Demo Mode is a separate row and has no name field.
- ℹ️ 2026-12-19: The proposed class overview is two sentences. The earlier control tour was too long.
- ✔️ 2026-12-19: Phase 1 applied. The open company starts expanded, with Company name and Save name above Deregister and disconnect. `ninja -C build` passed.
- 🔷 2026-12-19: User asked to drop the Save name row and save from a disk icon on the Company name entry.
- 🔷 2026-12-19: User asked to edit the name on other saved company rows when those rows are expanded.
- ℹ️ Adwaita has no API to swap the EntryRow pencil. Phase 2 hides `.edit-icon` on `.company-name-entry` and puts the save button in `add_suffix`.
- ℹ️ Saving another company must not write `this.window.server.hostname`. That field is the open company.
- 💩 Enter in the name field could save as well. The user asked for a click on the disk.
- 💩 Demo Mode could start expanded. It still has no company name field.
- ✔️ 2026-12-19: Phase 2 applied. Every saved company row has Company name with a save disk. The Save name row is gone. `ninja -C build` passed.
- ℹ️ 2026-12-19: User said these layout edits are trivial enough to apply without waiting on the proposal.
- 🔷 2026-12-19: User said there is no need to save the name. Save it as it is typed.
- ✔️ 2026-12-19: Phase 3 applied. The save disk is gone. Typing writes `hostname`. `ninja -C build` passed.
- ✅ User asked to close today's applied bugs.
