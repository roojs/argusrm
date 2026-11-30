# Phone: `root parse does not accept object arrays` — Server: `Unexpected early end-of-stream`

**Status:** ✅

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

- ✅ User confirmed fixed: server **0.1.72**, `Offering.enroll` `SQT.Server` reply, and `TlsClient` / ocrpc Pixie with `ReplyInputStream` on enroll.
- Phone log shows `enroll reply ok ArgusSharedSQTServer` on VPN and LAN enroll attempts after upgrade.

### Codebase observed behavior

#### 1. Phone sends — `shared/Register.vala`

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

#### 2. Server replies — `server/Offering/Rpc.vala` `enroll_success`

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

#### 3. Phone shows it — `shared/Register.vala`

```vala
} catch (GLib.Error e) {
	GLib.warning("%s", e.message);
	this.detail = e.message;
```

#### 3. Phone shows it — `shared/RegisterWindow.vala`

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

#### 3. Phone throws — `controller.log` (failure capture)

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

- **Where:** OLLMchat `libocrpc` — not Argus product code.
- **Why:** Old `TlsClient.call` caught `WOULD_BLOCK`, polled 200 ms, and called `bin.parse()` again. Android TLS can stall mid-reply; the second `parse()` read body bytes (`0x72`, `retval`) as a new root type.
- **Fix:** `Transport/ReplyInputStream.vala` polls on `WOULD_BLOCK` inside `read()` so the same `parse()` continues. `Transport/TlsClient.vala` `call` arms `reply_in.wait_until` and no longer re-enters `parse()` after a partial read.
- **Argus:** Rebuild Android APK against ocrpc Pixie that includes the above; server enroll `SQT.Server` in **0.1.72**.
- ✅ User confirmed enroll works after upgrade.

### LLM

- ℹ️ Phone package `org.roojs.argus`. Controller log `cache/argusrm/controller.log`. Enrollment port **819**.
- ℹ️ Android VPN / remote registration — parked `2026-11-30-CLOSED-android-vpn-remote-registration.md` (reopen on regression).
- ℹ️ `meson test -C build registration-register-tls` and `offering-registration` pass in tree.