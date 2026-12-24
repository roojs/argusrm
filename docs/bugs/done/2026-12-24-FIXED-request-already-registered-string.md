# `--request` recognizes already registered by matching a sentence

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 This is still checking a string. This is what I objected to.
- 🔷 Why are we doing string tests.
- 🔷 Expand the error types rather than testing for strings.
- 🔷 That does not look like it should be an RPC layer error.
- 🔷 Bundling more changes into this ticket is insane.
- 🔷 Separate the proposal into a new document.

### Success scenario

- After `--clear-cert`, `--request` enrolls with the same `registration.cer`.
- The server still has this machine registered.
- `argusrm-agent --request --server 139.162.44.215` tests `RegistrationError.ALREADY_REGISTERED`. It prints:
```
This machine has no management certificate, and the server still has this machine registered.
The server will not issue a new management certificate while that record is there.
Delete this machine on the server, then run this command again.
```

### Current behavior

- What you said
  - This is still checking a string. This is what I objected to.
- Outcome
  - `--request` enroll fails.
  - The CLI chooses the recovery message by comparing `registration.detail` with `This machine is already registered.`

### Codebase observed behavior

- [`agent/linux/Application.vala`](../../../agent/linux/Application.vala) `cli` tests the sentence after `try_batch` / `try_connection`. [`agent/linux/Application.cli.vala`](../../../agent/linux/Application.cli.vala) has the same test.
```vala
				if (code != 0) {
					if (registration.detail == "This machine is already registered.") {
						command_line.printerr(@"This machine has no management certificate, and the server still has this machine registered.
The server will not issue a new management certificate while that record is there.
Delete this machine on the server, then run this command again.
");
						return 1;
					}
```
- [`shared/Register.vala`](../../../shared/Register.vala) `try_connection` copies `response.error.message` into `detail` and returns `response.error.code`.
```vala
			if (response.error != null) {
				GLib.warning("%s", response.error.message);
				this.detail = response.error.message;
				return response.error.code;
			}
```
- [`server/Offering/Rpc.vala`](../../../server/Offering/Rpc.vala) enroll replies `OLLMrpc.Error.INVALID_REQUEST` with that sentence. The same `INVALID_REQUEST` code is also `rejected`, `bad csr`, and `number rejected`.
```vala
						error = new OLLMrpc.Error.INVALID_REQUEST("This machine is already registered.")
```
- [`shared/Register.vala`](../../../shared/Register.vala) already has `Argus.Shared.RegistrationError.ALREADY_REGISTERED` for local enroll.
```vala
	public errordomain RegistrationError {
		ALREADY_REGISTERED
	}
```

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- Problem
  - Linux `--request` matches the already-registered reply by sentence.
  - Enroll sends that reply as `INVALID_REQUEST`, which other enroll refusals also use.
- Proposed solution
  - Give `Argus.Shared.RegistrationError.ALREADY_REGISTERED` a wire value.
  - Bulk enroll sends that code. The sentence stays for older agents.
  - Linux `--request` tests `code`.
  - `OLLMrpc.RpcErrorCode` stays the RPC layer.

Edits are **Remove** / **Replace with** / **Add**. Verify surrounding context before applying.

#### Phase 1 — enroll already registered is `RegistrationError.ALREADY_REGISTERED`

**Why:** `--request` needs a code to test. Already registered is an Argus registration outcome.

**Where:** `RegistrationError`, `Offering.enroll` already-registered replies, both Linux `--request` failure paths, `docs/rpc-commands.md`, `docs/rpc-upgrades.md`, and `CHANGELOG.md`.

**Depends on:** none.

##### `shared/Register.vala` — `RegistrationError.ALREADY_REGISTERED` wire value

**Where:** the existing errordomain.

###### Remove

```vala
	/**
	 * Local enroll and related Gtk flows (not RPC numeric codes).
	 */
	public errordomain RegistrationError {
		ALREADY_REGISTERED
	}
```

###### Replace with

```vala
	/**
	 * Registration outcomes.
	 *
	 * Enroll sends ''ALREADY_REGISTERED'' as the reply error code.
	 * Local enroll throws the same value.
	 */
	public errordomain RegistrationError {
		ALREADY_REGISTERED = -32004
	}
```

##### `server/Offering/Rpc.vala` — bulk enroll already registered

**Where:** the fingerprint match and the `request_hash` match.

###### Remove

```vala
						error = new OLLMrpc.Error.INVALID_REQUEST("This machine is already registered.")
```

###### Replace with

```vala
						error = new OLLMrpc.Error(
							(int) Argus.Shared.RegistrationError.ALREADY_REGISTERED,
							"This machine is already registered.")
```

###### Remove

```vala
							error = new OLLMrpc.Error.INVALID_REQUEST(
								"This machine is already registered.")
```

###### Replace with

```vala
							error = new OLLMrpc.Error(
								(int) Argus.Shared.RegistrationError.ALREADY_REGISTERED,
								"This machine is already registered.")
```

##### `agent/linux/Application.cli.vala` — `--request` tests the already-registered code

**Where:** `cli`, `if (opt_request)` after `try_batch` / `try_connection`.

###### Remove

```vala
					if (registration.detail == "This machine is already registered.") {
```

###### Replace with

```vala
					if (code == (int) Argus.Shared.RegistrationError.ALREADY_REGISTERED) {
```

##### `agent/linux/Application.vala` — same `--request` code test

**Where:** `cli`, `if (opt_request)` after `try_batch` / `try_connection`.

###### Remove

```vala
					if (registration.detail == "This machine is already registered.") {
```

###### Replace with

```vala
					if (code == (int) Argus.Shared.RegistrationError.ALREADY_REGISTERED) {
```

##### `docs/rpc-commands.md` — `Offering.enroll` already registered

**Where:** the batch-flag bullet that names `This machine is already registered.`

###### Remove

```markdown
An accepted row with that same request is `This machine is already registered.`
```

###### Replace with

```markdown
An accepted row with that same request is `This machine is already registered.` with `Argus.Shared.RegistrationError.ALREADY_REGISTERED`.
```

##### `docs/rpc-upgrades.md` — enroll already-registered code

**Where:** `### Changes`, first entry.

###### Add — first entry under `### Changes`

```markdown
#### `Offering.enroll` already registered — 0.1.160

The already-registered refusal changes from `INVALID_REQUEST` to `Argus.Shared.RegistrationError.ALREADY_REGISTERED` (`-32004`). The message stays `This machine is already registered.` An agent older than **0.1.160** still matches that sentence. An agent at **0.1.160** or newer talking to a server older than **0.1.160** still receives `INVALID_REQUEST` and that same sentence.
```

##### `CHANGELOG.md` — `--request` tests the already-registered code

**Where:** `## [0.1.160]` **Fixed**, first bullet.

###### Add — first bullet under **Fixed**

```markdown
- `argusrm-agent --request` recognizes an already-registered enroll reply by `RegistrationError.ALREADY_REGISTERED`.
```

### LLM

- ℹ️ This file is only the Linux `--request` string test.
- ℹ️ `Registration.certificate`, the Windows tray, and the controller still match the sentence. Those callers are out of this ticket.
- 💩 `-32004` is the next free application number after OLLMchat `TOO_MANY_RESULTS = -32003`.
- ✔️ Applied. Linux `--request` tests `RegistrationError.ALREADY_REGISTERED`. Enroll sends that code.
- ⏳ `ninja -C build` stopped: `Error writing to deps log: Permission denied.` Compile is unverified.
