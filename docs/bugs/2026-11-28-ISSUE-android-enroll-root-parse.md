# Android controller registration: `root parse does not accept object arrays`

**Status:** ⏳ open — `root parse` not reproduced in tree; enroll consumer path passes

**Debugging:** `docs/bug-fix-process.md`

---

## User reported

- Samsung phone (USB debug, `org.roojs.argus`), registration with six-digit PIN fails.
- UI: **`root parse does not accept object arrays`** (or similar).
- 2026-11-30: the UI is **`expected object type byte, got 0x08`**.
- Management server is **remote** (not on the dev machine used for adb).
- Desktop/controller on LAN may work; Android build **0.1.69** era APK was on device during adb sessions (2026-11-28).

## What the error means

- Message text comes from **`OLLMrpc.Bin.Stream.parse`** when the **next root read** sees an object-array marker (`0xD0`). That is illegal at message root — the stream is out of sync or not bin RPC (wrong port, proxy, truncated TLS, version skew).
- Surfaces in **`Register.try_connection`** via **`TlsClient.call`** (`shared/Register.vala`) as **`detail`**; **`RegisterWindow`** shows that text instead of a generic failure.
- **`Offering.enroll`** success is **`retval = OLLMrpc.val("as", …)`** inside a normal **`Response`** object — not an empty object list. Empty-list server fixes (**0.1.70**) apply to **management** `.list` RPCs on port **817**, not this one-shot TLS enroll on **819**.

## Reproduced in tree (2026-11-29)

| Case | Result |
| ---- | ------ |
| `registration-register-tls` — `Register.try_connection` on **registration** port, worker thread + main-context pump | ✔️ passes; **no** `root parse` in `detail` |
| Same harness, enroll on **app** socket port (817 class) | ✔️ **`Server required TLS certificate`** (handshake), **not** `root parse` |
| Same harness, enroll on **registration** port from **main thread** with **no** pump (in-process test server) | ✔️ **`Socket I/O timed out`** (~10s), **not** `root parse` |
| User server log (2026-11-28) | ✔️ **`Offering.enroll` → `number rejected`** for at least one attempt — normal **`Response.error`**, not parse failure |
| Samsung adb (2026-11-28) | ⏳ **no** `root parse` in logcat; **`controller.log` missing** on device; cert **SIGABRT** before enroll on debug APK |

**Conclusion so far:** The in-tree consumer path with current OLLMchat **does not** produce `root parse` against the registration test stub. The phone message is still **unreproduced** here — likely needs **0.1.71 APK + correlated server log** on a failing attempt, or wire capture on **819**.

## Crash (adb — cert path, blocks `root parse` repro)

- After sixth PIN digit: **SIGABRT** on GTK thread in `OLLMrpc.Transport.Cert.ensure` via `Register.try_connection` / `submit_pin` (`GLib.error` → `abort`).
- Reproduced again **2026-11-30 ~08:47** on wireless adb after PIN (tombstone: `oll_mrpc_transport_cert_ensure` before any `Offering.enroll` log).
- **0.1.71 `activate` timing** — DB/`certs` mkdir moved out of constructor; **does not** clear the crash by itself.
- **Storage:** Android config (`etc/argusrm`): sqlite, credentials, enroll certs, `argusrm-ca.pem` (`2026-11-16-FIXED-android-runtime-dir`). Debug log: `files/cache/argusrm/controller.log` (not config; `get_user_cache_dir()` is unusable on Gdk Android).

## Debug code added (temporary)

Remove when the report is **✅** in `docs/bugs/done/`. Grep: `enroll %s:%u`, `enroll reply`, `enroll %s controller`.

The earlier `enroll cert dir` / `enroll xdg data` / `enroll before cert ensure` / `enroll after cert ensure` / `enroll tls call failed` / `enroll retval` lines are gone from the tree. They are not put back.

| File | Where | Output |
| ---- | ----- | ------ |
| [`shared/Register.vala`](../../shared/Register.vala) | `try_connection` before the TLS call | `enroll %s:%u %s csr %d` — host, port, family, CSR length |
| [`shared/Register.vala`](../../shared/Register.vala) | `try_connection` after a decoded reply with a retval | `enroll reply %s %s` — `msg` and retval type name |
| [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) | `enroll` entry | `enroll %s controller %s pin %d` — family, controller flag, PIN length |
| [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) | `enroll_success` before `request.reply` | `enroll reply %s %d` — `ok` or `pending`, and the string count |

`try_connection` already warns with the caught message (`expected object type byte, got 0x08` lands there). `registering %s:%u` is still the line before certificate setup.

## Hypotheses (ordered, after tree runs)

1. **Stale APK / ocrpc pin** — phone not on same libocrpc as tree; decode throws `root parse` on a reply the host test accepts.
2. **Wrong endpoint or middlebox** — manual **`host:817`**, VPN, or non-RPC bytes on **819** (not reproduced as `root parse` on app port here — TLS fails first).
3. **PIN / policy** — server **`number rejected`**; UI may still say “registration failed” unless `detail` is read (log showed this; distinct from `root parse`).
4. ~~Empty `.list` `retval` on same socket~~ — enroll uses **dedicated** `TlsClient`; registration socket does **not** receive `Application.broadcast` notifications.

## Prove next (not yet done)

1. **Phone** — controller log around the PIN. Expect `enroll host:port`, then either `enroll reply` or the warning `expected object type byte, got 0x08`.
2. **Server** — same time. Expect `enroll` at entry, then `enroll reply` or an existing refusal warning such as `number rejected`.
3. **Throwaway** — if the phone still shows `0x08` after those lines match a server success reply, the next capture is the response bytes on **819**. That capture is not in this tree.

## Harness

| Harness | What it tests |
| ------- | ------------- |
| `meson test -C build registration-register-tls` | Full **`Register.try_connection`** (controller, android-shaped fields); asserts **no** `root parse` on **registration** port |
| `meson test -C build offering-registration` | Raw **`TlsClient` `Offering.enroll`** |
| `/tmp/argus-emulator-registration.sh` (throwaway) | Dev server + emulator **`10.0.2.2:819`** + APK |

## LLM

- ℹ️ 2026-11-30: phone UI is `expected object type byte, got 0x08`. That throw is `OLLMrpc.Bin.Stream.parse` when the root byte is not `GLib.Type.OBJECT`. Not edited. Library code stays as it is.
- ℹ️ `0x08` is the alias-length byte in a type registration for an 8-character name such as `Response` (`FF FE`, id, `08`, name, then `50`). The new lines do not print that byte. They show whether this process reached the call, whether a reply decoded, and whether the server sent the success array.
- ℹ️ A client `enroll host:port` line followed by the existing warning, and no client `enroll reply`, means parse threw. A server `enroll` line plus `enroll reply ok` at the same time means the server sent the string array.
- 🚫 Do not add debug in `libocrpc`.

## Related

- Empty-list noise: [`2026-11-28-ISSUE-empty-list-rpc-reply.md`](2026-11-28-ISSUE-empty-list-rpc-reply.md)
- Vala `string[]` `retval`: OLLMchat `docs/bin-rpc-protocol.md`