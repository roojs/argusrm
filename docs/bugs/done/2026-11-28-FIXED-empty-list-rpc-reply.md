# Server log noise during registration and controller startup

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 Dense server log during Android registration and desktop controller `hello` / list RPCs.
- 🔷 Expected: only real failures as warnings; empty lists and probes not spamming criticals or warnings.

### Success scenario

- Empty `.list` replies omit `retval` (no `type id '0' is invalid` criticals).
- Registration TCP probes and external HTTPS lookup failures do not appear as warnings in normal operation.

### Current behavior

- ✅ User confirmed cleaned up in tree.

### Codebase observed behavior

| Log | Fix in tree |
| --- | ----------- |
| `type id '0' is invalid` after empty `.list` | Handlers omit `retval` when `rows.size == 0` |
| `Unacceptable TLS certificate` on `lookup_ip` | `message.accept_certificate`; lookup failure → `GLib.debug` in `server/Offering/Network.vala` |
| Registration TLS handshake failed on plain TCP | `server/Net/SslListen.vala` logs probe at **debug** |
| `Rpc.vala:213: number rejected` | Operational (wrong PIN) — not a defect |
| Enroll parse on phone (`819`) | Closed separately in `2026-11-28-FIXED-android-enroll-root-parse.md` |

### Debugging

#### Current debug output

Pasted server log 2026-11-28 (see archived investigation in git history for this file).

#### Debug code added

None remaining.

### Proposed fix

- ✅ Applied — list handlers, `server/Offering/Network.vala`, `server/Net/SslListen.vala`, related store paths.

### LLM

- ℹ️ `docs/bug-fix-process.md`
- ℹ️ Optional OLLMchat demotion of enroll-socket `Unexpected early end-of-stream` was out of scope for Argus; not required for this closure.