# Android: tap backdrop during registration quits app

**Status:** ✅ — backdrop tap no longer dismisses `Bootstrap` or `RegisterWindow`. `can_close` stays false; header **Close** and `request_close()` call `force_close()`. `registration_dialog_open` stays set until `dialog_closed`.

### User decisions required

None.

### User reported

- 🔷 Tapping the background while the registration sheet is open crashes or kills the app.

### Success scenario

- Backdrop tap does not dismiss the bootstrap sheet while `RegisterWindow` is open.
- Backdrop tap on `RegisterWindow` does not dismiss mid-PIN (use **Close** instead).
- No `Application.quit` while registration UI is up.

### Current behavior

- `Bootstrap` is `Adw.Dialog` on `Application.window`; `RegisterWindow` is nested via `present(Bootstrap)`.
- Default backdrop dismiss closed `Bootstrap` → `closed` → `app.quit()` while registration dialog still live.

### Proposed fix ✔️

- `can_close = false` alone does not stop Android backdrop dismiss on `Adw.Dialog`.
- `Adw.Dialog` has no `close_request` — keep `can_close = false` and dismiss via `force_close()` only from header **Close** / `request_close()`.
- `Bootstrap` + `RegisterWindow`: Android `close_request`; keep `registration_dialog_open` until `dialog_closed` (not before `RegisterWindow` tears down).

### LLM

- ℹ️ Hello parse: [`2026-12-01-FIXED-android-management-hello-parse-after-enroll.md`](2026-12-01-FIXED-android-management-hello-parse-after-enroll.md). Prior double-`parse()` on enroll stream: [`2026-11-28-FIXED-android-enroll-root-parse.md`](2026-11-28-FIXED-android-enroll-root-parse.md) (`TlsClient` + `ReplyInputStream`).