# Android Closed testing releases require manual rollout
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 I couldn't install the release published to Internal testing, so I had to publish it on Closed testing instead.
- 🔷 Releasing an update on Closed testing now requires manual work.

### Success scenario

- A tagged release goes directly to Closed testing without having to recreate or promote every release by hand.
- The release instructions distinguish what GitHub does from any review or publishing steps Play requires.
- A tester who opted into Closed testing can see and install the new version on their phone.

### Current behavior

- The user saw a published Internal testing release in Play Console but could not install it. The reason installation failed is not yet known.
- The user switched to the [Closed testing track in Play Console](https://play.google.com/console/u/0/developers/7796488866225071586/app/4972970048782818154/tracks/4699870156289635256).
- The recurring manual action in Play Console is not yet known.

### Codebase observed behavior

- [`.github/workflows/release.yml` at `v0.1.146`](https://github.com/roojs/argusrm/blob/v0.1.146/.github/workflows/release.yml) targets `track: internal` with `status: draft`. This describes what the [tagged CI run](https://github.com/roojs/argusrm/actions/runs/48971593049) requested, not what was later live in Play Console.
- [`.github/workflows/release.yml`](../../.github/workflows/release.yml) now targets `track: alpha` with `status: completed`. Commit `ce9081b` had already changed `draft` to `completed` after `v0.1.146`, while still targeting Internal.
- [`.github/workflows/release-android.yml`](../../.github/workflows/release-android.yml) builds an APK on demand. It does not opt into the Play bundle or publish to a Play track.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

- None.

### Proposed fix

- Use `alpha`, the default Closed testing track. No custom track name was reported. The app-specific mapping has not been verified in the authenticated Console.
- Capture whether the release still needs a Console action after a successful upload. If so, distinguish sending changes for review from publishing approved changes before proposing any publishing setting change.
- Verify that an opted-in tester can actually install from Closed testing. If installation fails, distinguish the release not being offered from an installation error after Play offers it.
- The cause of the Internal testing install failure remains unknown. Diagnosing it is not a prerequisite for automating Closed testing.

### ✔️ Phase 1 — Target Closed testing

- Where: [`.github/workflows/release.yml`](../../.github/workflows/release.yml), the Play upload step in `play-draft`. Keep `status: completed` and the existing job ID.

#### Remove — Step name

```yaml
      - name: Publish internal release
```

#### Replace with — Name the new destination

```yaml
      - name: Publish Closed testing release
```

#### Remove — Track input

```yaml
          track: internal
```

#### Replace with — Use the default Closed testing track

```yaml
          track: alpha
```

### LLM

- ℹ️ The numeric track ID in the Console URL does not establish the string to pass as `track:`. [Google's Tracks API guide](https://developers.google.com/android-publisher/tracks) documents named Closed testing tracks.
- ℹ️ [Google's testing guide](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en) distinguishes the default Closed testing track from additional named tracks. The default Alpha track is consistent with the earlier Argus Play release investigation.
- ℹ️ Use the authenticated [`edits.tracks.list` endpoint](https://developers.google.com/android-publisher/api-ref/rest/v3/edits.tracks/list) to read the API track names and release versions. It requires a Play edit ID. Do not commit any edit for this lookup.
- ℹ️ Check the app's Publishing overview for the release's review state and whether managed publishing is enabled. Those app-specific settings are not visible in the repository or the public GitHub run.
- ℹ️ The [pinned upload action](https://github.com/r0adkll/upload-google-play/blob/e738b9dd8f2476ea806d921b64aacd24f34515a5/action.yml) defaults `changesNotSentForReview` to `false` and passes it to `edits.commit`. The workflow does not override it.
- ℹ️ [Google's publishing guide](https://support.google.com/googleplay/android-developer/answer/9859654?hl=en) distinguishes **Send for review** from **Publish changes**. With managed publishing off, approved changes publish automatically. With it on, approved changes can wait for a manual publish.
- ℹ️ [Google Play's testing guide](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en) says a user opted into Internal testing is not eligible for Open or Closed testing until opting out of Internal. Use the actual tester account and Console track when verifying delivery.
- ✔️ Parsed the updated workflow and compared it with `HEAD`. Only the Play track and the step's display name changed. `git diff --check` passed for the workflow.
- ℹ️ No tag was created and nothing was published. The next tagged release still needs to confirm delivery to the intended Closed testing track and installation by an opted-in tester.
- ✅ 2026-12-13: User confirmed this work is complete. Report closed and moved to `docs/bugs/done/`. A future tag still exercises the `alpha` / `completed` upload.
