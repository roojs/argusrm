# Phone: `root parse does not accept object arrays` — Server: `Unexpected early end-of-stream`

**Status:** ⏳

### User decisions required

None.

### User reported

- 🔷 Six-digit PIN registration on the phone fails.
- 🔷 The UI shows `root parse does not accept object arrays`.
- 🔷 After the server was rebuilt and restarted, the same PIN attempt still shows that error.

### Success scenario

- A six-digit PIN on the phone finishes registration.
- The phone log has `enroll reply` for that attempt.
- The phone log does not have `root parse does not accept object arrays`.
- The server log for that attempt has `enroll reply ok` and does not then log `Unexpected early end-of-stream` on that connection.

### Current behavior

- What you said
  - The server was rebuilt and restarted, and the phone still got the root-parse error.
  - Skipping `event.pair` did not change it. Put that broadcast back.
  - Log the bytes on the ocrpc transport, both directions, without a large change.

#### 1. Phone sends `Offering.enroll`

#### 2. Server receives it and replies `ok`

#### 3. Phone throws `root parse does not accept object arrays`

#### 4. Server logs `Unexpected early end-of-stream`

### Codebase observed behavior

#### 1. Phone sends — [`shared/Register.vala`](../../shared/Register.vala)

```vala
response = connection.call(new OLLMrpc.Request() {
	method = "Offering.enroll",
	args = OLLMrpc.args("ssssbbss", pin, csr, device,
		family, this.is_controller, this.batch, this.username, this.hostname)
});
```

#### 2. Server receives — `OLLMchat/libocrpc/Transport/Connection.vala`

```vala
request = this.bin.parse() as OLLMrpc.Request;
GLib.debug(
	"recv id=%d method=%s conn=%p",
	request.id,
	request.method,
	this
);
```

#### 2. Server replies — [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `enroll_success`

```vala
retval = OLLMrpc.val("o", row),
msg = reply_msg
```

#### 3. Phone throws — `OLLMchat/libocrpc/Bin/Stream.vala` `parse`

```vala
if ((b & 0x80) != 0) {
	throw new StreamError.PROTOCOL(
		"root parse does not accept object arrays"
	);
}
```

#### 3. Phone shows it — [`shared/Register.vala`](../../shared/Register.vala)

```vala
} catch (GLib.Error e) {
	GLib.warning("%s", e.message);
	this.detail = e.message;
```

#### 3. Phone shows it — [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala)

```vala
this.error_occurred.connect((error_message) => {
	this.listen_label.label = error_message;
	GLib.warning("%s", error_message);
});
```

#### 4. Server reads again — `OLLMchat/libocrpc/Transport/Connection.vala`

```vala
} catch (GLib.Error e) {
	GLib.warning("%s", e.message);
```

### Debugging

#### 1. Phone sends — `controller.log`

```text
02:51:19.660568: G_LOG_LEVEL_DEBUG : Register.vala:496: registering 10.9.188.16:819
02:51:19.664932: G_LOG_LEVEL_DEBUG : Register.vala:556: enroll 10.9.188.16:819 android csr 895
```

#### 2. Server receives and replies — `server.log`

```text
10:51:20.290391: G_LOG_LEVEL_DEBUG : Connection.vala:389: recv id=0 method=Offering.enroll conn=0x597215bc9e70
10:51:20.290587: G_LOG_LEVEL_DEBUG : Rpc.vala:191: enroll android controller true pin 6
10:51:20.297711: G_LOG_LEVEL_WARNING : Rpc.vala:305: replaced registration u0_a608 Android SM-S9380 Samsung Galaxy S25 Ultra
10:51:20.302188: G_LOG_LEVEL_DEBUG : Rpc.vala:381: enroll reply ok 7
```

#### 3. Phone throws — `controller.log`

```text
02:51:20.310961: G_LOG_LEVEL_WARNING : Register.vala:568: root parse does not accept object arrays
02:51:20.311393: G_LOG_LEVEL_WARNING : RegisterWindow.vala:404: root parse does not accept object arrays
```

#### 4. Server reads again — `server.log`

```text
10:51:20.481072: G_LOG_LEVEL_WARNING : Connection.vala:381: Unexpected early end-of-stream
```

#### 5. Reply bytes — `/var/log/argusrm/server.log` at 13:13:05

```text
13:13:05.563954: G_LOG_LEVEL_DEBUG : Rpc.vala:385: enroll reply ok cert 1009 ca 1046 path 0
13:13:05.564723: G_LOG_LEVEL_DEBUG : Rpc.vala:418: enroll bytes 2525 …
13:13:05.673383: G_LOG_LEVEL_WARNING : Connection.vala:381: Unexpected early end-of-stream
```

First part of that reply, same layout as `docs/bin-rpc-protocol.md`:

```text
;; --- introduce type "Response" (first send on this connection) ---
FF FE                    ;; TOKEN_REG_TYPE
01                       ;; reg_id 1
08                       ;; alias length
52 65 73 70 6F 6E 73 65  ;; "Response"

;; --- root object header ---
50                       ;; G_TYPE_OBJECT
;; 13:44 phone: the first parse() reached this byte and continued
01                       ;; reg_id 1 → "Response"

;; --- property "id" = 0 ---
FF FF                    ;; TOKEN_REG_KEY
00 03                    ;; assigned token 3
02                       ;; name length
69 64                    ;; "id"
00 03                    ;; name token 3
18                       ;; G_TYPE_INT
01                       ;; width: 1 byte
00                       ;; value 0

;; --- property "retval" starts; type "Argus.Shared.SQT.Server" ---
FF FF                    ;; TOKEN_REG_KEY
00 05                    ;; assigned token 5
06                       ;; name length
72 65 74 76 61 6C        ;; "retval"
;; ^^
;; 13:44 phone: TlsClient.call started parse() again here
;; 0x72 is 'r'
;; threw: expected object type byte, got 0x72
00 05                    ;; name token 5
FF FE                    ;; TOKEN_REG_TYPE
07                       ;; reg_id 7
17                       ;; alias length
41 72 67 75 73 2E …      ;; "Argus.Shared.SQT.Server" (continues)
```

- 13:44 phone, same stream `0xb400007236af5650`, every entry logged `ocrpc caller TlsClient.call`.
- The first `parse()` read `FF`, `FE`, then `50`, and kept going.
- 109 ms later `TlsClient.call` called `parse()` again. The next byte was `72`, the `r` in `retval`. That threw `expected object type byte, got 0x72`.
- `call()` does that when a read throws `WOULD_BLOCK`: it polls and starts `parse()` over. The poll is 200 ms. The earlier caller lines are 200 ms and 29 ms apart, before any byte arrived. The retry after `50` is the same loop, after part of the reply had already been read.

### Proposed fix

- **Where:** `OLLMchat/libocrpc` — not Argus product code.
- **Why:** Old `TlsClient.call` caught `WOULD_BLOCK`, polled 200 ms, and called `bin.parse()` again. Android TLS can stall mid-reply; the second `parse()` read body bytes (`0x72`, `retval`) as a new root type.
- **Fix (in tree):** [`Transport/ReplyInputStream.vala`](../../OLLMchat/libocrpc/Transport/ReplyInputStream.vala) polls on `WOULD_BLOCK` inside `read()` so the same `parse()` continues. [`Transport/TlsClient.vala`](../../OLLMchat/libocrpc/Transport/TlsClient.vala) `call` arms `reply_in.wait_until` for the reply wait and no longer has an outer poll loop that re-enters `parse()` after a partial read.
- **Argus:** Rebuild the Android APK against a new `ocrpc` Pixie that includes the above. Remove server enroll byte capture (done).
- **Verify:** PIN enroll on phone; `controller.log` has `enroll reply`, not `expected object type byte, got 0x72`.

### LLM

- ℹ️ Phone package `org.roojs.argus`. Controller log path above. Server log `/var/log/argusrm/server.log`. Enrollment target `10.9.188.16:819`.
- ℹ️ `Offering.enroll` arguments are `ssssbbss`. The 10:51 server line `enroll android controller true pin 6` is those arguments accepted.
- ℹ️ The return is `val("o", row)` — one `SQT.Server` object inside the `Response`. The phone log has no `enroll reply` line, so `retval.get_object()` did not run.
- ℹ️ Server `libocrpc` is `1.4.20`. The Android build that produced this APK resolved `ocrpc` `1.4.15`. `Stream.vala`, `StreamValue.vala`, and `Response.vala` are unchanged from `v1.4.15` to the server's tree.
- ℹ️ Same morning, before this pair: phone `expected object type byte, got 0x72` at 10:48, then `root parse does not accept object arrays` at 10:50 against the server process started 29 Nov. The 10:51 pair is the one that matches a restarted server.
- 🚫 Certificate `SIGABRT` on `Cert.ensure` is not this failure. The 10:51 line `csr 895` is after that step.
- 🚫 Empty `.list` replies on the management socket are not this path. Enroll uses its own `TlsClient` on the registration port.
- ℹ️ `meson test -C build registration-register-tls` and `offering-registration` pass in tree and do not throw `root parse`.
- ℹ️ 13:13:05 `enroll bytes` is the reply written on the enroll socket. The array check is right: it runs on `50` and passes. The 10:48 throw was the same check on `0x72` (`retval`). Those bytes were not logged.
- ℹ️ `request.reply` writes one `Response` and flushes it before it returns. `Serializable.bin_write` ends that object with `TOKEN_END` (`0xFF 0xFD`). The client does not send a byte back. `TlsClient.call` blocks in `parse()` until that token, then returns. A later byte on that socket is the next message.
- ℹ️ `enroll_success` calls `this.app.broadcast` after that flush. `Application.broadcast` writes the Unix listen and `ssl_listen` only. The phone's enroll socket is `Network.listen` (`registration = true`, port 819). `event.pair` is not written on it.
- 🚫 A manual end flag after `reply` is a second `TOKEN_END`. The next `parse()` would take `0xFF` as a type registration. That is not a way to let a broadcast follow this reply.
- 🚫 2026-11-30: skipping `event.pair` after the enroll reply did not stop the phone error. Those three writes are restored.
- ℹ️ 2026-11-30: temporary server `enroll bytes` capture and debug `libocrpc` on the phone are removed. Diagnosis kept in section 5.
- ℹ️ OLLMchat `ReplyInputStream` + `TlsClient.call` change is the library fix; Pixie on the phone predated that path until rebuilt.
- ℹ️ `root parse does not accept object arrays` is the first type byte of a root `parse()` with bit 7 set. A `Notification` root is an object (`0x50`). `string[]` retval is `0xC0` inside the reply, after the `Response` type byte. A trailing notification on this socket would not produce this error. The 10:48 line `expected object type byte, got 0x72` is the same root check on a byte that is ASCII `r`.
