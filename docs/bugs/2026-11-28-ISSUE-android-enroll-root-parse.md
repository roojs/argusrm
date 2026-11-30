# Android registration reply is rejected as an object array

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
- On the phone
  - The PIN attempt reached `10.9.188.16:819`.
  - The UI and the controller log show `root parse does not accept object arrays`.
- On the server
  - The same attempt was accepted.
  - The server sent `ok` with 7 strings, then logged `Unexpected early end-of-stream`.

### Codebase observed behavior

- [`shared/Register.vala`](../../shared/Register.vala) `try_connection` sends `Offering.enroll` and stores a thrown parse error on `detail`.

```vala
response = connection.call(new OLLMrpc.Request() {
	method = "Offering.enroll",
	args = OLLMrpc.args("ssssbbss", pin, csr, device,
		family, this.is_controller, this.batch, this.username, this.hostname)
});
} catch (GLib.Error e) {
	GLib.warning("%s", e.message);
	this.detail = e.message;
```

- [`shared/RegisterWindow.vala`](../../shared/RegisterWindow.vala) shows that `detail` text and warns with the same string.
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) `enroll_success` replies with `msg` `ok` or `pending` and one `string[]`.
  - Documented pack for that return is `OLLMrpc.val("as", array)` (`OLLMchat/docs/bin-rpc-protocol.md`, `string[]` on `retval`). `Offering.enroll` uses that.
  - `S` is the same `string[]` on the wire. It is the letter for a method parameter that also takes a length. It is not this return.

```vala
request.reply(new OLLMrpc.Response() {
	retval = OLLMrpc.val("as", reply),
	msg = reply_msg
});
```

- [`shared/Register.vala`](../../shared/Register.vala) reads that array only after `call()` returns.

```vala
var packed = (string[]) response.retval;
```

- `call()` throws before that line. `OLLMchat/libocrpc/Bin/Stream.vala` `parse` is where the UI text is thrown.

```vala
if ((b & 0x80) != 0) {
	throw new StreamError.PROTOCOL(
		"root parse does not accept object arrays"
	);
}
```

### Debugging

#### Current debug output

- Source: phone `/data/user/0/org.roojs.argus/cache/argusrm/controller.log`, file mtime 2026-11-30 10:51, `adb exec-out run-as`. Stamps in the file are 02:51.
  - Takeaway: the phone sent the enroll and rejected the reply. No `enroll reply` line.

```text
02:51:19.660568: G_LOG_LEVEL_DEBUG : Register.vala:496: registering 10.9.188.16:819
02:51:19.664932: G_LOG_LEVEL_DEBUG : Register.vala:556: enroll 10.9.188.16:819 android csr 895
02:51:20.310961: G_LOG_LEVEL_WARNING : Register.vala:568: root parse does not accept object arrays
02:51:20.311393: G_LOG_LEVEL_WARNING : RegisterWindow.vala:404: root parse does not accept object arrays
```

- Source: `/var/log/argusrm/server.log` after `argusrm-server` pid 193611 started 2026-11-30 10:51:06.
  - Takeaway: the server sent `ok` with 7 strings, and the phone closed the connection.

```text
10:51:20.290391: G_LOG_LEVEL_DEBUG : Connection.vala:389: recv id=0 method=Offering.enroll conn=0x597215bc9e70
10:51:20.290587: G_LOG_LEVEL_DEBUG : Rpc.vala:191: enroll android controller true pin 6
10:51:20.297711: G_LOG_LEVEL_WARNING : Rpc.vala:305: replaced registration u0_a608 Android SM-S9380 Samsung Galaxy S25 Ultra
10:51:20.302188: G_LOG_LEVEL_DEBUG : Rpc.vala:381: enroll reply ok 7
10:51:20.481072: G_LOG_LEVEL_WARNING : Connection.vala:381: Unexpected early end-of-stream
```

#### Debug code added (remove when complete)

Remove these when the report is done. The server process must be the binary that contains them. The phone build must be the APK that contains them.

- [`shared/Register.vala`](../../shared/Register.vala) before the TLS call: `enroll %s:%u %s csr %d` (host, port, family, CSR length).
- [`shared/Register.vala`](../../shared/Register.vala) after a decoded retval: `enroll reply %s %s` (`msg`, retval type name).
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) at `enroll` entry: `enroll %s controller %s pin %d` (family, controller flag, PIN length).
- [`server/Offering/Rpc.vala`](../../server/Offering/Rpc.vala) before the success reply: `enroll reply %s %d` (`ok` or `pending`, string count).

`try_connection` already warns with the caught message. `registering %s:%u` is the line before certificate setup.

### LLM

- ℹ️ Phone package `org.roojs.argus`. Controller log path above. Server log `/var/log/argusrm/server.log`. Enrollment target `10.9.188.16:819`.
- ℹ️ `Offering.enroll` arguments are `ssssbbss`. The 10:51 server line `enroll android controller true pin 6` is those arguments accepted.
- ℹ️ The return is `val("as", reply)`. The phone log has no `enroll reply` line, so `(string[]) response.retval` did not run.
- ℹ️ Server `libocrpc` is `1.4.20`. The Android build that produced this APK resolved `ocrpc` `1.4.15`. `Stream.vala`, `StreamValue.vala`, and `Response.vala` are unchanged from `v1.4.15` to the server's tree.
- ℹ️ Same morning, before this pair: phone `expected object type byte, got 0x72` at 10:48, then `root parse does not accept object arrays` at 10:50 against the server process started 29 Nov. The 10:51 pair is the one that matches a restarted server.
- 🚫 Certificate `SIGABRT` on `Cert.ensure` is not this failure. The 10:51 line `csr 895` is after that step.
- 🚫 Empty `.list` replies on the management socket are not this path. Enroll uses its own `TlsClient` on the registration port.
- ℹ️ `meson test -C build registration-register-tls` and `offering-registration` pass in tree and do not throw `root parse`.
- ⏳ The phone still has no capture of the reply bytes. The server log names the reply shape and not the bytes on the wire.
