# Update reports that selected checks were not sent

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 I get the message "could not send three checks" when I check the status of three monitors.

### Success scenario

- Select three rows on Active Issues and press Update.
- The toast "Could not send 3 selected checks" does not appear when the server accepted those checks.
- Each selected row keeps its spinner until that check's result arrives.

### Current behavior

- What you said: checking the status of three monitors shows "could not send three checks". A later build, tested live, still failed.
- `controller.log` at 10:27: `MonitorCheck.check` replies, then three `controller.monitor_checked` notifications. A second Update does the same.
- `controller.log` at 08:25 on 2026-12-09: `MonitorCheck.check` id=18 replies, then one `controller.monitor_checked`.
- The toast still says the selected checks were not sent.

### Codebase observed behavior

- [`controller/tab/Monitoring/Issues.vala`](../../controller/tab/Monitoring/Issues.vala) builds a local `int[]` in the Update click handler and calls `this.store.check.begin(ids)`. The handler then returns.
- [`controller/store/Monitoring/Issues.vala`](../../controller/store/Monitoring/Issues.vala) `check()` is `async`. It packs `ids` into the request before `yield`, then after the reply walks `ids` again to count IDs missing from the `ai` retval.
- Vala stores that parameter as a pointer (`_data_->ids = ids`) and does not copy the elements. The length is a separate integer and stays correct.
- [`docs/rpc-commands.md`](../rpc-commands.md) `MonitorCheck.check`: reply `retval` `ai` is the accepted check IDs. The server sends those IDs. The toast is the controller comparing them to the freed array.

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

- Takeaway: after the same codec the client uses, `dup_variant()` returns 11, 22, and 33. `(int[])` returns six words from the value struct, not those IDs. `(string[])` still returns `alpha` and `beta`. Keeping the caller's array alive across the yield also returns `rejected=0`.

- `/tmp/ai-retval-probe`, 2026-12-09. Same echo over a Unix socket. The caller drops the `int[]` when `begin()` returns, then fills the heap with `{ 7, 8, 9 }`, matching Update.

```
before yield length=3 [0]=11 [1]=22 [2]=33
caller returned; heap filled with 7,8,9
server received length=3
server received [0]=11
server received [1]=22
server received [2]=33
after yield parameter length=3
after yield parameter [0]=7
after yield parameter [1]=8
after yield parameter [2]=9
parameter read
variant=ai children=3
child[0]=11
child[1]=22
child[2]=33
missing 7
missing 8
missing 9
rejected=3 of 3
after yield copy [0]=11
after yield copy [1]=22
after yield copy [2]=33
owned copy read
rejected=0 of 3
```

- Takeaway: the server got 11, 22, 33 and the reply still holds them. After the yield the parameter is 7, 8, 9, so all three look rejected. An array allocated inside `check()` before the yield is still 11, 22, 33.

#### Debug code added (remove when complete)

- `/tmp/ai-retval-probe.vala` is outside the repo. It is not part of the Argus build.

### Proposed fix

#### ✔️ `controller/store/Monitoring/Issues.vala` — `check()`: read the accepted IDs

**Why:** A direct cast of `retval` to `int[]` does not read an `ai` value. `dup_variant()` does. This is not what made the live toast fire: a probe that keeps the caller's array alive gets `rejected=0`.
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

#### ✔️ `controller/store/Monitoring/Issues.vala` — `check()`: keep the selected IDs across the yield

**Why:** `check.begin(ids)` stores the click handler's pointer. That handler returns at the yield and frees the array. The reply is the real IDs. The loop after the yield reads the freed memory, so every selected check is counted as not sent.
**Where:** `check()`, copy `ids` before the yield and use that copy for the request, `pending`, and the rejected count.
**Depends on:** none.

#### Remove

```vala
		public async void check(int[] ids)
		{
			this.checking = true;
			foreach (var id in ids) {
				this.pending.add(id);
			}
```

#### Replace with

```vala
		public async void check(int[] ids)
		{
			// Update frees `ids` when the click handler returns, at this yield.
			var selected = ids[0:ids.length];
			this.checking = true;
			foreach (var id in selected) {
				this.pending.add(id);
			}
```

#### Remove

```vala
			request.args = OLLMrpc.args("ai", ids, ids.length);
```

#### Replace with

```vala
			request.args = OLLMrpc.args("ai", selected, selected.length);
```

#### Remove

```vala
			foreach (var id in ids) {
				if (!accepted.contains(id)) {
```

#### Replace with

```vala
			foreach (var id in selected) {
				if (!accepted.contains(id)) {
```

### LLM

- `controller/store/Monitoring/Issues.vala`
- `docs/rpc-commands.md`
- OLLMchat `docs/bin-rpc-protocol.md` (`string[]` on `retval`, `ai` letter)
- OLLMchat `tests/rpc/values-test.vala`
- `~/.cache/argusrm/controller.log`
- ℹ️ The server did send `agent.monitor_check`. The agents ran the checks. The reply's `ai` value is the accepted IDs.
- 🚫 Reading `retval` was not the live failure. A socket echo that keeps the caller's `int[]` alive prints `rejected=0`. The same echo, after the caller returns and the heap is reused, prints `rejected=3 of 3` while the server still received 11, 22, 33.
- ℹ️ Generated C for that async method is `_data_->ids = ids` with no `g_memdup`. `_data_->ids_length1` is a separate integer, so the length stays 3 and the elements change. That is "Could not send 3 selected checks".
- ✔️ The owned `selected` array is allocated inside `check()` before the yield. The same probe reads it back as 11, 22, 33 and prints `rejected=0`.
- 🚫 Do not change `MonitorCheck.check` on the server. It already returns `OLLMrpc.val("ai", …)` and omits `retval` when nothing was sent.
- ℹ️ `Offering.accept`, `Offering.reject`, and `Task.submit` pass `int[]` with `OLLMrpc.args("ai", ids, ids.length)`. The server method parameter is `int[]`, filled by RPC dispatch. None of those calls read an `ai` reply.
- 🚫 `(int[]) response.retval` is not that parameter. Valac accepts the cast and emits a copy of the `GValue` struct: length `sizeof(GValue) / sizeof(int)`, pointer at the value itself. Those words are not the check IDs. `(string[]) response.retval` works for `Task.logs` because `string[]` has a GType. `int[]` does not.
- 🚫 The monitoring-issues test rebuild stopped at `unable to open build/server/argus-monitoring-issues-rpc.p/namespace.c for writing`. That file is owned by root. The test was not relinked.
- ✅ 2026-12-09: closed. The toast was the Vala `int[]` parameter being freed across the yield. The owned copy is the fix.
