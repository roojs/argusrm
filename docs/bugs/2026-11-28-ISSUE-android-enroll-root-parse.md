# Android controller registration: `root parse does not accept object arrays`

**Status:** ⏳ open — reproduce and correlate with remote server

**Debugging:** `docs/bug-fix-process.md`

---

## User reported

- Samsung phone (USB debug, `org.roojs.argus`), registration with six-digit PIN fails.
- UI: **`root parse does not accept object arrays`** (or similar).
- Management server is **remote** (not on the dev machine used for adb).
- Desktop/controller on LAN may work; Android build **0.1.69** era APK was on device during adb sessions (2026-11-28).

## What the error means

- Message text comes from **`OLLMrpc.Bin.Stream.parse`** when the **next root read** sees an object-array marker (`0xD0`). That is the decoder complaining after it is already out of sync — same family as the empty-list GObject criticals (`type id '0' is invalid`), not “the protocol forbids this on purpose.”
- Surfaces in **`Register.try_connection`** via **`TlsClient.call`** (`shared/Register.vala`). **`Register` must treat enroll `retval` like list stores treat `.list`** (check `GLib.Type.INVALID`, unpack `string[]` with `get_boxed()`, not a blind cast).
- Server **`Offering.enroll`** success is still `retval = OLLMrpc.val("as", …)` (utf8 string array). Empty object-list noise is from **other** RPCs on the management connection and from stores that do not accept omitted `retval`.

## Crash (adb, 2026-11-28 ~16:43, debug APK)

- After sixth PIN digit: **SIGABRT** on GTK thread in `OLLMrpc.Transport.Cert.ensure` via `Register.try_connection` / `submit_pin` (`g_log` → `abort`).
- Distinct from `root parse` on wire (may not reach TLS enroll if `ensure` aborts first).
- ✔️ **adb 16:50** Same `cert_ensure+308`; no `files/etc/argusrm` on device → cert path under `/.config/...` (GDK dirs not usable) makes `Cert.ensure` `mkdir` abort.
- ✔️ **adb 17:17** Log `android cert dir fallback /data/files/...` — bogus `$HOME=/data`.
- ✔️ **adb 17:22** GDK XDG: `config=.../files/etc`, `data=.../files/share`; cert `ensure` OK under scoped storage (not `run-as …/files`).
- ✔️ Cert path: same as [`2026-11-16-FIXED-android-runtime-dir`](/docs/bugs/done/2026-11-16-FIXED-android-runtime-dir-and-close-countdown.md) — `get_user_config_dir()/argusrm` (+ `certs/` for enroll); removed temporary Android path helpers from `Register`.

## Confirmed (adb, 2026-11-28)

| Observation | Detail |
| ----------- | ------ |
| adb | `R5CY134DA0W` SM-S9380, `run-as org.roojs.argus` OK |
| mDNS | `ArgusPair: discovery started/stopped _rpc._tcp` when opening registration |
| PIN | six digits entered (~16:39 local) |
| logcat | **No** `root parse`, **no** `registering` — current APK does not mirror `GLib.warning` to logcat |
| `controller.log` | **Missing** under app data (`find` / `files/argusrm/controller.log`) — file logger likely never opened or wrong XDG path on shipped build |
| Local `offering-registration` test | **Passes** against tree server (not remote) |

## Not yet confirmed (needs remote server log same timestamp)

- `recv id=… method=Offering.enroll` and client IP.
- `number rejected` / `bad csr` vs silent success then client parse fail.
- **Host:port** shown on phone before PIN (must be **registration port**, default **819**, not app **817**).

## Hypotheses (ordered)

1. **Consumer** — Argus code (Gtk stores, `Register` enroll unpack, or stale **ocrpc** Pixie on the APK) does not handle omitted `retval` / empty lists / `GLib.Value` shape; decoder then mis-reads and the next root byte looks like `0xD0`. Vala `string[]` `retval` must use `(string[]) response.retval`, not `retval.type() == typeof(string[])` — see OLLMchat `docs/bin-rpc-protocol.md` (**`string[]` on `retval` (Vala usage)**).
2. **Wrong endpoint** — still worth ruling out (819 registration vs 817 app) if browse/manual address is wrong.
3. **PIN / policy** — normal path is `Response.error` (`number rejected`); seen on server logs for some attempts.

## Prove before product change (bug-fix process)

1. **Consumer sweep** — same pattern as empty lists: server omits empty `retval` where applied; every `controller/store/*.vala` list handler treats `GLib.Type.INVALID` as empty; `Register.try_connection` validates `string[]` before use.
2. **Throwaway** — `TlsClient` enroll to `HOST:819` with tree ocrpc; if decode is clean, APK ocrpc pin is the drift.
3. **Correlate** — phone attempt ↔ server `Offering.enroll` line (success / `number rejected`).

## Dummy registration / emulator (what exists)

| Harness | What it tests | Emulator UI? | `Register.try_connection`? |
| ------- | ------------- | ------------ | -------------------------- |
| `meson test -C build offering-registration` | [`OfferingRegistrationTestServer`](../../server/tests/offering-registration-server.vala) stub, `TlsClient` `Offering.enroll` (incl. `is_controller` + `android` family) | No | No — direct `TlsClient.call` only |
| `meson test -C build registration-register-tls` | Same stub; [`Register.try_connection`](../../shared/Register.vala) as controller (`is_controller`, username/hostname) | No | Yes — host consumer path |
| `registration-wire` / `registration-enroll` / `registration-bootstrap` | JSON + `Register.save`, no TLS | No | No |
| `registration-local-login` | Full server + pkexec cert (root) | No | Partial |
| **`/tmp/argus-emulator-registration.sh`** (throwaway) | Dev `argusrm-server` + `argusrm-controller-cli --pin`; emulator manual **`10.0.2.2:819`** | Yes | Yes (APK path) |
| `avahi-publish-service` | mDNS reachability only ([`2026-11-15-FIXED-android-registration-broadcast-discovery.md`](done/2026-11-15-FIXED-android-registration-broadcast-discovery.md)) | Discovery to PIN prompt | No real enroll |

**Gap:** nothing in-tree stays up for manual enroll on the emulator UI — use throwaway `/tmp/argus-emulator-registration.sh` + debug APK. Host **`registration-register-tls`** catches **root parse** in `Register.detail` without the phone.

## Related

- Server log noise: [`2026-11-28-ISSUE-empty-list-rpc-reply.md`](2026-11-28-ISSUE-empty-list-rpc-reply.md) (empty lists — separate from this enroll parse).