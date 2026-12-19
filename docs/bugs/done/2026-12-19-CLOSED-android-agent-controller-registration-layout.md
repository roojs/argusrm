# Android Agent / Controller registration layout

**Status:** ✅

Spun out of easy-wins phases 11 and 12 (`2026-12-16-ISSUE-android-review-easy-wins.md`). Those were one topic — registration list and title — split across two phase numbers. This report holds that work only. Switch company row layout stays in easy-wins Phase 12.

### User decisions required

None.

### User reported

- 🔷 The current controller's kind, on the desktop and on Android, is a narrow green bar around the letter C.
- 🔷 That mark should be a circle with the letter in the middle.
- 🔷 On Agent / Controller registration the title is too long.
- 🔷 That page says Argus RM, not Argus RM Controller.
- 🔷 On the narrow registration list, Connected and Remove column headers are too wide for the phone.
- 🔷 Prefer no header on those columns on mobile. Short labels such as Con and Del are acceptable if a header is required.

### Success scenario

- The current controller's kind is a circle with the letter centered, on the desktop and on Android.
- Other agent rows keep the full kind word on a wide window and the first letter on a narrow window, with no green fill.
- Agent / Controller registration is titled Argus RM, then the page name. Every other place stays Argus RM Controller.
- The narrow agent list leaves Connected and Remove without column headers, or uses Con and Del when a label is needed.

### Current behavior

- What you said
  - The current controller kind is a narrow green bar around C, and should be a circle with the letter.
  - The registration title should start with Argus RM.
  - The narrow agent list still labels the tick and remove columns Connected and Remove.

### Codebase observed behavior

- [`controller/resources/style.css`](../../../controller/resources/style.css) `.argus-this-controller` is a green background and white text on the kind label.
- [`controller/tab/Base.vala`](../../../controller/tab/Base.vala) writes the full kind on a wide window and the first letter on a narrow window.
- [`controller/resources/columns/agent.narrow.csv`](../../../controller/resources/columns/agent.narrow.csv) gives Kind a width of 32 and still uses the headers Connected and Remove on 32- and 48-wide columns.
- [`controller/Window.vala`](../../../controller/Window.vala) is never narrow, so the desktop label is the word Controller inside that green background.
- [`controller/android/Window.vala`](../../../controller/android/Window.vala) sets the content title to `Argus RM Controller - ` plus the place.
- [`controller/TabList.vala`](../../../controller/TabList.vala) uses `Agent / Controller registration` for that place.
- [`controller/Window.vala`](../../../controller/Window.vala) uses the same title prefix on desktop.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

#### ✅ Phase 1 — Kind circle, title, and narrow list headers

- The current controller's kind cell is a circle with the letter centered.
- The letter is C or A.
- The circle uses the existing green `#2ec27e` and white text.
- This is the same on the desktop and on Android.
- Other rows keep the word on a wide window and the letter on a narrow window, with no green fill.
- While the place is Agent / Controller registration, the content title starts with `Argus RM`.
- Other places stay `Argus RM Controller`.
- Both window classes set that title.
- On a narrow window, [`controller/resources/columns/agent.narrow.csv`](../../../controller/resources/columns/agent.narrow.csv) should not squeeze **Connected** and **Remove** as full headers. Prefer an empty column header on those two columns on mobile. If a header is required, use **Con** and **Del** instead of the full words.

##### `controller/android/Window.vala`

The registration branch of `tabs.chosen`.

#### Replace with

```vala
				this.content_title_label.label = "Argus RM - " + title;
```

The other branch stays `Argus RM Controller - `.

##### `controller/resources/columns/agent.narrow.csv`

#### Replace with

```text
,connected,ON,32,tick-connected,ON
,remove,ON,48,remove,ON
```

- 💩 If empty headers are awkward in the CSV loader, use `Con` and `Del` on those two lines instead of `Connected` and `Remove`.

### LLM

- ℹ️ 2026-12-19: User asked to merge easy-wins phases 11 and 12 (registration dialogues) and carry them in this report. Easy-wins Phase 11 is **Moved** here.
- ✔️ 2026-12-19: User asked to apply Phase 1. `ninja -C build controller/argusrm-controller` linked cleanly.
- ✅ 2026-12-19: User confirmed the registration layout is done for now.
