# NRPE TLS errors appear as monitor results

**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 The monitors show a fatal TLS alert that should not be there.
- 🔷 Explain the problem and plan how to handle it before making changes.
- 🔷 Accept the local NRPE daemon's certificate-less TLS.
- 🔷 Implement the TLS handling in Vala, not C.
- 🔷 Keep any missing GnuTLS declarations in a GnuTLS VAPI, not a Monitoring-specific binding.
- 🔷 Keep the regression test in Vala with no Python runner.
- 🔷 Replace the three TLS classes with one Vala class and remove the extra helpers.

### Success scenario

- Argus runs the configured checks against the local NRPE daemon and reports their actual output.
- If Argus cannot reach NRPE, Monitoring shows that one daemon problem for the machine. It does not show a failed plugin result for each check that did not run.
- A real plugin result of Unknown remains visible. After NRPE recovers, fresh check results replace stale results.
- Existing Nagios clients can still run their checks.

### Current behavior

- On `fastboy`, `build/tests/argus-monitoring-client _NRPE_CHECK 5666 5` exits 4 before receiving a reply.
- The packaged `check_nrpe` can query the same daemon and get both its version and real plugin output.

### Codebase observed behavior

- [`agent/Monitoring/Client.vala`](../../agent/Monitoring/Client.vala) connects to `localhost:5666` with normal GIO TLS certificate validation.
- [`agent/Monitoring/Schedule.vala`](../../agent/Monitoring/Schedule.vala) uses the TLS default and reports an exchange failure as Unknown, with the error text in the output field.
- [`server/SQT/MonitorCheck.vala`](../../server/SQT/MonitorCheck.vala) returns confirmed Unknown states in the Active Issues list.

### Debugging

#### Current debug output

- Standalone Argus client against the installed daemon:
  ```text
  Exchange failed: Peer sent fatal TLS alert: Handshake failed
  ```
- OpenSSL against the same daemon using anonymous Diffie–Hellman:
  ```text
  Protocol version: TLSv1.2
  Ciphersuite: ADH-AES256-GCM-SHA384
  No peer certificate or raw public key
  ```
- Argus client against an isolated copy of the same daemon with a trusted `localhost` certificate:
  ```text
  Status: 1
  Output: LOAD WARNING - fixture
  Perfdata: load=2.1
  ```

#### Debug code added (remove when complete)

None in the product. The isolated test set the test CA only in the probe process.

### Proposed fix

#### 1. Use one TLS session for local NRPE

- In `agent/Monitoring/LocalTls.vala`, use only `LocalTls` and its async `transfer` method. Drive the GnuTLS session with socket readiness sources and use the client's existing cancellation deadline.
- Keep handshake and certificate verification together in one private `handshake` helper. Leave byte transfer and socket waits in `transfer`.
- In `agent/Monitoring/Client.vala`, use that session for the Linux TLS connection to the `localhost` loopback endpoint. Keep NRPE framing and validation in `Client` and preserve GIO TLS for other hosts.
- Offer anonymous DH only on this loopback path. When the handshake uses a certificate, verify its system trust chain, `localhost` identity, and TLS server purpose. Do not retry an untrusted certificate or fall back to plaintext.
- Use the system GnuTLS VAPI plus only the missing declarations in `vapi/gnutls-extra.vapi`. Do not add a C shim, input/output wrapper classes, or a new test runner.

#### 2. Separate daemon health from individual check results

- Keep a valid NRPE reply in the normal check-result path, including a real Unknown.
- Treat an unsuccessful connection or TLS handshake as a daemon health problem. Show one actionable issue per affected machine, without replacing the last real check results. Mark those results stale while execution is blocked.
- When NRPE recovers, clear the daemon issue and refresh check results even when a plugin returns the same status as before. Do not clear existing database rows by matching error message text.
- Before implementation, agree on the health state and rollout for older agents. Verify several affected checks produce one daemon issue, and that recovery and real Unknown results still work.

#### 3. Verify on `fastboy`

- Probe the live daemon with the standalone Argus client, then run a configured check and confirm that it returns plugin output. Do not change the daemon configuration or trust store.
- After upgrading the installed agent, verify that Active Issues shows fresh results instead of the TLS errors.

### LLM

- ℹ️ The live daemon has no configured certificate or key. Ordinary TLS also fails with OpenSSL. The anonymous handshake and stock client succeed.
- ℹ️ With only the two certificate settings added to an isolated NRPE 4.1.3 daemon, Argus and the stock client forced to use anonymous TLS both returned `NRPE v4.1.3`.
- ℹ️ A separate isolated run with a fixture check verified plugin status and output with the correct CA and rejection when the CA was untrusted.
- 🚫 The prototype proved anonymous TLS against the unchanged `fastboy` daemon. Its transport classes, bindings, and associated test were removed after review.
- ℹ️ The scheduler currently reports status changes only. A first successful plugin reply of Unknown after a transport error can leave the old text on the server because both use status 3.
- ℹ️ The installed agent, live NRPE configuration, and system trust store were not changed. Noninteractive sudo is unavailable.
- ℹ️ `docs/bug-fix-process.md`
