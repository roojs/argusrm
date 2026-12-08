# Update reports that selected checks were not sent

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 I get the message "could not send three checks" when I check the status of three monitors.

### Success scenario

- Select three rows on Active Issues and press Update.
- The toast "Could not send 3 selected checks" does not appear when the server accepted those checks.
- Each selected row keeps its spinner until that check's result arrives.

### Current behavior

- What you said: checking the status of three monitors shows "could not send three checks".
- `controller.log` at 10:27: `MonitorCheck.check` replies, then three `controller.monitor_checked` notifications. A second Update does the same.
- The toast still says the three checks were not sent.

### Codebase observed behavior

- [`controller/store/Monitoring/Issues.vala`](../../controller/store/Monitoring/Issues.vala) `check()` counts a check as rejected unless `response.retval.holds(typeof(GLib.Variant))` and the variant type is `ai`.
- [`docs/rpc-commands.md`](../rpc-commands.md) `MonitorCheck.check`: reply `retval` `ai` is the accepted check IDs, and it is omitted when none were sent.
- The RPC usage note for an array on `retval` (OLLMchat `docs/bin-rpc-protocol.md`, `string[]` on `retval`) says to read the value directly. A check of the decoded `GValue` type rejects a valid reply. Use `retval.type() == GLib.Type.INVALID` only when the method may omit `retval`.
- The same protocol's `ai` letter is one `int[]` plus length, packed with `OLLMrpc.val("ai", ids, ids.length)`. OLLMchat `tests/rpc/values-test.vala` reads that value with `dup_variant()`, then `n_children()` and `get_int32()`. It does not gate on `holds(typeof(GLib.Variant))`.

### Debugging

#### Current debug output

- `~/.cache/argusrm/controller.log`, 2026-12-08 10:27, controller `--debug`.

```
10:27:14.257894: G_LOG_LEVEL_DEBUG : TlsSession.vala:228: id=6 method=MonitorCheck.check
10:27:14.566446: G_LOG_LEVEL_DEBUG : Session.vala:327: replied id=6
10:27:17.730999: G_LOG_LEVEL_DEBUG : Session.vala:339: notification method=controller.monitor_checked object_type=
10:27:19.784720: G_LOG_LEVEL_DEBUG : Session.vala:339: notification method=controller.monitor_checked object_type=
10:27:19.834855: G_LOG_LEVEL_DEBUG : Session.vala:339: notification method=controller.monitor_checked object_type=
10:27:22.583243: G_LOG_LEVEL_DEBUG : TlsSession.vala:228: id=7 method=MonitorCheck.check
10:27:22.586525: G_LOG_LEVEL_DEBUG : Session.vala:327: replied id=7
10:27:22.691860: G_LOG_LEVEL_DEBUG : Session.vala:339: notification method=controller.monitor_checked object_type=
10:27:22.742196: G_LOG_LEVEL_DEBUG : Session.vala:339: notification method=controller.monitor_checked object_type=
10:27:24.697293: G_LOG_LEVEL_DEBUG : Session.vala:339: notification method=controller.monitor_checked object_type=
```

- Takeaway: both Updates were accepted and each of the three checks reported a result. The toast is the controller failing to read the accepted IDs.

- `/tmp/ai-retval-probe`, 2026-12-08. Packed `{ 11, 22, 33 }` with `OLLMrpc.val("ai", …)` and read it back through `OLLMrpc.Bin.Stream`.

```
before round trip
packed type=GVariant
packed holds_variant=true
packed variant_type=ai children=3
packed variant [0]=11
packed variant [1]=22
packed variant [2]=33
packed int_cast length=6
packed int_cast [0]=84
packed int_cast [1]=0
packed int_cast [2]=-1200140048
packed int_cast [3]=22605
packed int_cast [4]=0
packed int_cast [5]=0
after round trip
reply type=GVariant
reply holds_variant=true
reply variant_type=ai children=3
reply variant [0]=11
reply variant [1]=22
reply variant [2]=33
reply int_cast length=6
reply int_cast [0]=84
reply int_cast [1]=0
reply int_cast [2]=-1200099840
reply int_cast [3]=22605
reply int_cast [4]=0
reply int_cast [5]=0
words type=GStrv length=2
words [0]=alpha
words [1]=beta
```

- Takeaway: after the same codec the client uses, `dup_variant()` returns 11, 22, and 33. `(int[])` returns six words from the value struct, not those IDs. `(string[])` still returns `alpha` and `beta`.

#### Debug code added (remove when complete)

- `/tmp/ai-retval-probe.vala` packs `{ 11, 22, 33 }` with `OLLMrpc.val("ai", ids, ids.length)`, writes the reply through `OLLMrpc.Bin.Stream`, and prints the reads. Not part of the Argus build.

### Proposed fix

#### ✔️ `controller/store/Monitoring/Issues.vala` — `check()`: read the accepted IDs

**Why:** The type gate on `retval` drops a valid `ai` reply, so every selected ID is counted as not sent.
**Where:** `check()`, the block that fills `accepted` after `MonitorCheck.check` returns.
**Depends on:** none.

#### Remove

```vala
			var accepted = new Gee.HashSet<int>();
			if (response.retval.holds(typeof(GLib.Variant))) {
				var returned = response.retval.dup_variant();
				if (returned != null && returned.is_of_type(new GLib.VariantType("ai"))) {
					for (var i = 0; i < returned.n_children(); i++) {
						accepted.add(returned.get_child_value(i).get_int32());
					}
				}
			}
```

#### Replace with

An omitted `retval` means no ID was accepted. Otherwise copy each integer out of the `ai` value.

```vala
			var accepted = new Gee.HashSet<int>();
			if (response.retval.type() != GLib.Type.INVALID) {
				var returned = response.retval.dup_variant();
				for (var i = 0; i < returned.n_children(); i++) {
					accepted.add(returned.get_child_value(i).get_int32());
				}
			}
```

### LLM

- `controller/store/Monitoring/Issues.vala`
- `docs/rpc-commands.md`
- OLLMchat `docs/bin-rpc-protocol.md` (`string[]` on `retval`, `ai` letter)
- OLLMchat `tests/rpc/values-test.vala`
- `~/.cache/argusrm/controller.log`
- ℹ️ The server did send `agent.monitor_check`. The agents ran the checks. The toast is only the controller's reply read.
- 🚫 Do not change `MonitorCheck.check` on the server. It already returns `OLLMrpc.val("ai", …)` and omits `retval` when nothing was sent.
- ℹ️ `Offering.accept`, `Offering.reject`, and `Task.submit` pass `int[]` with `OLLMrpc.args("ai", ids, ids.length)`. The server method parameter is `int[]`, filled by RPC dispatch. None of those calls read an `ai` reply.
- 🚫 `(int[]) response.retval` is not that parameter. Valac accepts the cast and emits a copy of the `GValue` struct: length `sizeof(GValue) / sizeof(int)`, pointer at the value itself. Those words are not the check IDs. `(string[]) response.retval` works for `Task.logs` because `string[]` has a GType. `int[]` does not.
- 🚫 The monitoring-issues test rebuild stopped at `unable to open build/server/argus-monitoring-issues-rpc.p/namespace.c for writing`. That file is owned by root. The test was not relinked.
