# A release tag does not upload a signed Android App Bundle as a Google Play draft
**Status:** ✅

### User decisions required

None.

### User reported

- 🔷 The application is already set up in Google Play under my account.
- 🔷 We need to go through the setup step by step.
- 🔷 Automate up to pushing the draft version to Google Play.
- 🔷 Do that automatically on a release build.
- 🔷 Publishing is a signed AAB.
- 🔷 The signature material has to go in GitHub.
- 🔷 The phases are not all coding. Some are manual setup in GitHub and in Google Play.
- 🔷 Our id is `org.roojs.argusrm_controller`.
- 🔷 No release has been uploaded yet.
- 🔷 Play App Signing is not set up. Nothing has been released.
- 🔷 Phases 1–4 are done. Phase 5 is the build.
- 🔷 The draft upload is done.
- 🔷 Publishing that draft waits on a finished Play Store listing and the rest of the console setup. Play will not publish until those are filled in.

### Success scenario

- A version tag `v*` runs the Release workflow and uploads one signed Android App Bundle to [Google Play Console](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing).
- The Play release status is `draft` on the track chosen above.
- Nobody has to press roll out for that upload to count as done. Starting the rollout stays a manual step in [Play Console](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing).
- That publish stays blocked until the store listing is filled in and the other dashboard tasks that show as errors are done. Warnings on the release preview do not block it. Errors do.
- The bundle application id is `org.roojs.argusrm_controller`.
- `versionName` is the first `CHANGELOG.md` version. `versionCode` is that version packed with `sem121010`.
- The first draft upload enrolls Play App Signing. Google creates the app signing key then. GitHub holds the upload keystore we create in phase 2, and the Play Developer API service-account JSON, as Actions secrets.
- The keystore file, its passwords, and the service-account JSON are not in the git tree.
- The GitHub release still attaches the arm64 debug APK. It does not attach the app bundle.
- **Release - Android** (`workflow_dispatch` of [`.github/workflows/release-android.yml`](../../../.github/workflows/release-android.yml)) still builds that debug APK and does not call Play.
- Debian, RPM, and Windows release jobs are unchanged.

### Current behavior

- What you said
  - The [Play Console](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/app-dashboard) app already exists on your account.
  - Automation should stop at a draft upload.
  - That upload happens on a release build.
  - The file is a signed AAB.
  - Signing material lives in GitHub.
  - Setup includes manual [Play Console](https://play.google.com/console) and GitHub steps.
  - The Play application id is `org.roojs.argusrm_controller`.
  - No release has been uploaded. Play App Signing is not set up.
- Outcome
  - No product change in this step.

### Codebase observed behavior

- [`scripts/release.sh`](../../../scripts/release.sh) is the human release command. It tags `v` plus the first changelog version and pushes that tag. It prints that the GitHub mirror starts the release workflow.
- [`.github/workflows/release.yml`](../../../.github/workflows/release.yml) runs on tag `v*` and on `workflow_dispatch`. The `publish` job runs only for a tag. It attaches `*.deb`, `*.rpm`, `*.exe`, and `*.apk` to the GitHub release. Any other artifact name fails the job.
- [`.github/workflows/release-android.yml`](../../../.github/workflows/release-android.yml) is `workflow_dispatch` only. It calls the Android workflow and does not publish.
- [`.github/workflows/x-android.yml`](../../../.github/workflows/x-android.yml) builds one debug APK and uploads artifact `argusrm-android`.
  - The file it copies is `.pixiewood/android/app/build/outputs/apk/debug/app-arm64-v8a-debug.apk`.
  - The artifact file name uses `scripts/release/changelog.sh packaging-version`.
- [`packaging/android/build-apk.sh`](../../../packaging/android/build-apk.sh) runs the Pixiewood generate and Gradle assemble path copied from OLLMchat. It does not set a release signing config and it does not call `bundleRelease`.
- [`packaging/android/pixiewood-argus.xml`](../../../packaging/android/pixiewood-argus.xml) sets the application id and the Android version Pixiewood generates. [Play Console](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/app-dashboard)'s id is `org.roojs.argusrm_controller`.
- [`shared/android/ArgusApplication.java`](../../../shared/android/ArgusApplication.java) and [`shared/android/PairBrowse.java`](../../../shared/android/PairBrowse.java) use Java package `org.roojs.argus`. [`packaging/android/build-apk.sh`](../../../packaging/android/build-apk.sh) points the manifest application class at `org.roojs.argus.ArgusApplication`. That Java package is not the Play application id.

```xml
<meta:id>org.roojs.argus</meta:id>
```

```xml
<metainfo vercalc="sem121010">
```

```xml
<meta:release version="0.1.3" date="2026-11-10"/>
```

- `vercalc="sem121010"` packs `MAJOR.MINOR.PATCH` into `versionCode` as 12 bits, 10 bits, and 10 bits: `(major << 20) | (minor << 10) | patch`.
  - `0.1.3` is `1027`.
  - The changelog and [`meson.build`](../../../meson.build) are `0.1.145`, which packs to `1169`.
  - Patch `1024` or above overflows into the minor field. Minor `1024` or above overflows into the major field.
- The copied OLLMchat Gradle helper can assemble a release APK only when `PIXIEWOOD_ASSEMBLE_RELEASE=1`, and that path writes `signingConfig signingConfigs.debug`. This repo never sets that variable.
- No workflow file reads an Actions secret. There is no upload keystore, no Play service account, and no Play Developer API call in the tree.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

- The Play product names for this work:
  - [Google Play Console](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/app-dashboard) is where the app already exists. No release has been uploaded, so Play has no signing key for it yet.
  - Play App Signing is the key Google creates on the first bundle upload and uses to re-sign what phones install. We never create that key and it never goes in GitHub.
  - The upload key is a second key we create before that first upload. CI signs the bundle with it. Google checks that signature, then re-signs with the Play App Signing key.
  - The Google Play Developer API is what the release workflow calls.
  - A draft release is API `status: draft` on one track. [Play Console](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing) shows that release as a draft until a person starts the rollout.
- [Internal testing](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing) is the track this proposal uses. Its API name is `internal`. Closed testing is `alpha`. Open testing is `beta`. Production is `production`.
- The page is [Test and release > Testing > Internal testing](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing).
  - Testing is the submenu under Test and release.
  - Internal testing is the item under Testing.
  - The tag workflow uploads the draft onto that page.
- Publishing the draft is manual. Play Console blocks it until the store listing is complete and the other setup tasks that show as errors are done.
- The store listing is Grow users > Store presence > Store listings: app name, short description, full description, icon, feature graphic, and phone screenshots, plus the dashboard category and contact details. [Create and set up your app](https://support.google.com/googleplay/android-developer/answer/9859152).
- The rest of the setup is Monitor and improve > Policy and programs > App content: privacy policy, ads declaration, target audience and content, content rating, data safety, and sign-in details when the app needs a login. [Prepare your app for review](https://support.google.com/googleplay/android-developer/answer/9859455). [Prepare and roll out a release](https://support.google.com/googleplay/android-developer/answer/9859348) says Create new release stays disabled while dashboard tasks are still open, and you cannot publish while the preview still lists errors.
- The upload runs from the tag Release workflow. It uses the same checkout the debug APK already built. `bundleRelease` is Gradle-only after that native build.
- The GitHub release job keeps attaching the debug APK. The app bundle is a second artifact, downloaded only by the Play job.
- Phases 1–8 are done. The tag workflow stamps the changelog version, signs the app bundle, and uploads the draft. The draft is on [Internal testing](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing).
- Do not paste the keystore, its passwords, or the service-account JSON into chat or into this report.
- The Play application id is `org.roojs.argusrm_controller`.
  - [`packaging/android/pixiewood-argus.xml`](../../../packaging/android/pixiewood-argus.xml) `meta:id` changes to that id. Debug APKs and the Play bundle both come from this file, so both use it.
  - The Java package stays `org.roojs.argus`. `ArgusApplication` stays `org.roojs.argus.ArgusApplication`.
  - An installed sideload of `org.roojs.argus` stays a different app. Its files under that package name are not the Play install.

#### ✅ Phase 1 — Record the Play Console app

- Why: the bundle's application id and the upload certificate have to match the app you already created. The API track has to be one the service account is allowed to use.
- Where: [Play Console](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/app-dashboard), the existing app. No repo edit.
- Depends on: none.
- Steps:
  - Application id recorded: `org.roojs.argusrm_controller`.
  - No release has been uploaded, so [App integrity](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/keymanagement) has no upload certificate yet. Skip looking for one.
  - Open [Test and release > Testing > Internal testing](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing).
  - Tester lists can wait until after the first draft exists. Publishing that draft waits on the store listing and the other dashboard tasks. Those are not part of the upload.

#### ✅ Phase 2 — Upload key

- Why: phones trust the key Google creates on the first upload. CI has to sign the file Google accepts before that. This phase creates that upload key. The first draft upload is what enrolls Play App Signing.
- Where: your machine, outside this repo. No repo edit.
- Depends on: none. No release has been uploaded, so there is no upload certificate to match.
- Steps:
  - Create a keystore outside the repo. JDK `keytool` writes PKCS12 by default. Pick a store password, a key password, and an alias you can type again into GitHub.

```bash
keytool -genkeypair -v \
  -keystore argus-upload.keystore \
  -alias argus-upload \
  -keyalg RSA -keysize 2048 -validity 10000
```

  - Export the certificate [Play Console](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/keymanagement) shows you when it asks for the upload key. The first API upload can also register this certificate when none is enrolled yet.

```bash
keytool -exportcert -rfc \
  -keystore argus-upload.keystore \
  -alias argus-upload \
  -file argus-upload.pem
```

  - Keep a copy of `argus-upload.keystore` somewhere you control besides GitHub. Losing it blocks later uploads until Play support resets the upload key.
  - If [App integrity](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/keymanagement) already lists an upload certificate, stop and say so. That would mean a release was uploaded already, and this new keystore would be the wrong key.

#### ✅ Phase 3 — Play Developer API service account

- Why: the workflow authenticates to Play as a service account. Your user login is not the CI credential.
- Where: Google Cloud Console, and the developer account home in [Play Console](https://play.google.com/console). No repo edit.
- Depends on: phase 1.
- Steps in Google Cloud Console:
  - Project created: Argus RM.
  - Service account created in that project. Account name: GitHub.
  - Invite address: `github@argusrm.iam.gserviceaccount.com`.
  - In project Argus RM, navigation menu → APIs & Services → Library.
  - Search Google Play Android Developer API.
  - Open that result.
  - Enable.
  - Navigation menu → IAM & Admin → Service Accounts.
  - Open GitHub.
  - Keys → Add key → Create new key.
  - Key type JSON, then Create. The file downloads once.
- Steps in Play Console, done:
  - Manage account → Users and permissions → Invite new users.
  - Email: `github@argusrm.iam.gserviceaccount.com`.
  - Give permissions for specific apps → Add app. Tick the app. Apply.
  - In Permissions for Argus RM controller, tick View app information (read-only).
  - Under Releases, tick Release apps to testing tracks.
  - Invite user.
  - Users and permissions lists the account owner and `github@argusrm.iam.gserviceaccount.com`.

#### ✅ Phase 4 — GitHub Actions secrets

- Why: the mirror that runs [`.github/workflows/release.yml`](../../../.github/workflows/release.yml) is where the secrets have to live. [`scripts/release.sh`](../../../scripts/release.sh) only pushes the tag.
- Where: that GitHub repository, **Settings → Secrets and variables → Actions → Repository secrets**. No repo edit. No environment protection rule. The draft status is the human gate.
- Depends on: phases 2 and 3.
- Create these secrets:

| Secret | Value |
| --- | --- |
| `ARGUS_UPLOAD_KEYSTORE_BASE64` | `base64 -w0 argus-upload.keystore` |
| `ARGUS_UPLOAD_STORE_PASSWORD` | keystore store password |
| `ARGUS_UPLOAD_KEY_ALIAS` | alias from phase 2, `argus-upload` if you used the command above |
| `ARGUS_UPLOAD_KEY_PASSWORD` | key password |
| `PLAY_SERVICE_ACCOUNT_JSON` | the full service-account JSON file |

- The workflow decodes the keystore into a temp file on the runner and deletes it with the job. It does not print the secrets.

#### ✅ Phase 5 — Stamp `versionName` from the changelog

- Why: Pixiewood reads [`packaging/android/pixiewood-argus.xml`](../../../packaging/android/pixiewood-argus.xml) at generate time. That file still says `0.1.3`, so every build would upload `versionCode` `1027` and Play would reject the second one.
- Where: new [`packaging/android/stamp-play-version.sh`](../../../packaging/android/stamp-play-version.sh), called at the start of [`packaging/android/build-apk.sh`](../../../packaging/android/build-apk.sh) and before Pixiewood configure in [`.github/workflows/x-android.yml`](../../../.github/workflows/x-android.yml).
- Depends on: none. Safe to land with phases 6 and 7.
- The script reads `scripts/release/changelog.sh packaging-version`.
- It accepts only `MAJOR.MINOR.PATCH` with each field inside the `sem121010` widths (major ≤ 4095, minor ≤ 1023, patch ≤ 1023).
- It rewrites the `meta:release` version and date in the manifest in the worktree. It does not commit that rewrite.
- `0.1.145` becomes `versionName` `0.1.145` and `versionCode` `1169`.
- The debug APK from the same build picks up that version too. The artifact file name already uses the changelog version.

##### `packaging/android/stamp-play-version.sh`

###### Add — stamp script

```bash
#!/usr/bin/env bash
# Rewrite pixiewood-argus.xml version from CHANGELOG.md before Pixiewood generate.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
manifest="${ROOT}/packaging/android/pixiewood-argus.xml"
version="$(bash "${ROOT}/scripts/release/changelog.sh" packaging-version)"

if [[ ! "${version}" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
	echo "error: changelog version ${version} is not MAJOR.MINOR.PATCH" >&2
	exit 1
fi

major="${BASH_REMATCH[1]}"
minor="${BASH_REMATCH[2]}"
patch="${BASH_REMATCH[3]}"
if (( major > 4095 || minor > 1023 || patch > 1023 )); then
	echo "error: ${version} does not fit sem121010 (major 12 bits, minor 10, patch 10)" >&2
	exit 1
fi

today="$(date -u +%Y-%m-%d)"
python3 - "${manifest}" "${version}" "${today}" <<'PY'
import re
import sys

path, version, today = sys.argv[1:]
with open(path, encoding="utf-8") as fh:
    text = fh.read()
start = text.find("<meta:release ")
end = text.find("/>", start)
if start < 0 or end < 0:
    sys.exit("meta:release element missing")
element = text[start:end]
element = re.sub(r'version="[^"]*"', f'version="{version}"', element, count=1)
element = re.sub(r'date="[^"]*"', f'date="{today}"', element, count=1)
if f'version="{version}"' not in element or f'date="{today}"' not in element:
    sys.exit("failed to stamp meta:release")
with open(path, "w", encoding="utf-8") as fh:
    fh.write(text[:start] + element + text[end:])
PY

code=$(( (major << 20) | (minor << 10) | patch ))
echo "Android versionName ${version} versionCode ${code}"
```

##### `packaging/android/build-apk.sh`

###### Add — stamp before Pixiewood generate

Call the stamp script after the manifest export and before the runner generates the Gradle project.

```bash
bash "$ARGUS_ROOT/packaging/android/stamp-play-version.sh"
```

#### ✅ Phase 6 — Signed app bundle on a tag

- Why: Play accepts an Android App Bundle signed with the upload key. The debug APK signing key is not that key.
- Where: [`packaging/android/pixiewood-argus.xml`](../../../packaging/android/pixiewood-argus.xml), new [`packaging/android/sign-release-bundle.sh`](../../../packaging/android/sign-release-bundle.sh), then [`.github/workflows/x-android.yml`](../../../.github/workflows/x-android.yml) and the `android` job in [`.github/workflows/release.yml`](../../../.github/workflows/release.yml).
- Depends on: phases 4 and 5. The script refuses to run when the upload env vars are missing, so a debug-only build never signs a release.
- The script runs only after `build-apk.sh` has produced the Gradle project.
- It inserts an `upload` signing config that reads `ARGUS_UPLOAD_STORE_FILE`, `ARGUS_UPLOAD_STORE_PASSWORD`, `ARGUS_UPLOAD_KEY_ALIAS`, and `ARGUS_UPLOAD_KEY_PASSWORD`.
- It sets `release` to `signingConfig signingConfigs.upload`.
- It exits if the release type already contains `signingConfigs.debug`.
- It runs `./gradlew --no-daemon bundleRelease` in `.pixiewood/android`.
- It copies the single `*.aab` to `artifacts/ArgusController-<version>-android-arm64.aab`.
- `unzip -l` on that bundle must list `lib/arm64-v8a/libargus-controller.so`.
- `jarsigner -verify` must succeed.
- More than one `.aab` is an error.

##### `packaging/android/pixiewood-argus.xml`

###### Replace — `meta:id`

Pixiewood copies this into `applicationId`. The Java package is unchanged.

```xml
      <meta:id>org.roojs.argus</meta:id>
```

```xml
      <meta:id>org.roojs.argusrm_controller</meta:id>
```

##### `packaging/android/sign-release-bundle.sh`

###### Add — signing config and `bundleRelease`

```bash
#!/usr/bin/env bash
# Sign a Play upload bundle from the Gradle project build-apk.sh just configured.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
gradle="${ROOT}/.pixiewood/android/app/build.gradle"
: "${ARGUS_UPLOAD_STORE_FILE:?}"
: "${ARGUS_UPLOAD_STORE_PASSWORD:?}"
: "${ARGUS_UPLOAD_KEY_ALIAS:?}"
: "${ARGUS_UPLOAD_KEY_PASSWORD:?}"
: "${ANDROID_SDK_ROOT:?}"

if [[ ! -f "${gradle}" ]]; then
	echo "error: Gradle project missing: ${gradle}" >&2
	exit 1
fi
if grep -q 'signingConfigs.debug' "${gradle}"; then
	echo "error: release signing still points at the debug keystore" >&2
	exit 1
fi

python3 - "${gradle}" <<'PY'
import re
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as fh:
    text = fh.read()
if "signingConfigs.upload" in text:
    sys.exit(0)
block = """
    signingConfigs {
        upload {
            storeFile file(System.getenv("ARGUS_UPLOAD_STORE_FILE"))
            storePassword System.getenv("ARGUS_UPLOAD_STORE_PASSWORD")
            keyAlias System.getenv("ARGUS_UPLOAD_KEY_ALIAS")
            keyPassword System.getenv("ARGUS_UPLOAD_KEY_PASSWORD")
        }
    }
"""
marker = "    buildTypes {"
if marker not in text:
    sys.exit("buildTypes block missing")
text = text.replace(marker, block + marker, 1)
text2, n = re.subn(
    r"(release \{\n)",
    r"\1            signingConfig signingConfigs.upload\n",
    text,
    count=1,
)
if n != 1:
    sys.exit("release buildType missing")
with open(path, "w", encoding="utf-8") as fh:
    fh.write(text2)
PY

(
	cd "${ROOT}/.pixiewood/android"
	export ANDROID_HOME="${ANDROID_SDK_ROOT}"
	./gradlew --no-daemon bundleRelease
)

mapfile -t bundles < <(find "${ROOT}/.pixiewood/android/app/build/outputs/bundle" -name '*.aab' -print)
if (( ${#bundles[@]} != 1 )); then
	echo "error: expected one app bundle, found ${#bundles[@]}" >&2
	exit 1
fi
unzip -l "${bundles[0]}" | grep -q 'lib/arm64-v8a/libargus-controller.so'
jarsigner -verify "${bundles[0]}" >/dev/null
version="$(bash "${ROOT}/scripts/release/changelog.sh" packaging-version)"
mkdir -p "${ROOT}/artifacts"
cp "${bundles[0]}" "${ROOT}/artifacts/ArgusController-${version}-android-arm64.aab"
```

##### `.github/workflows/x-android.yml`

###### Add — `play_bundle` input

```yaml
      play_bundle:
        type: boolean
        default: false
```

###### Add — stamp, then the existing prepare step

```yaml
      - name: Stamp Android version from the changelog
        working-directory: argusrm
        run: bash packaging/android/stamp-play-version.sh
```

###### Add — bundle step after the debug APK is collected, before `upload-artifact`

```yaml
      - name: Build signed Play app bundle
        if: inputs.play_bundle
        working-directory: argusrm
        env:
          ARGUS_UPLOAD_STORE_PASSWORD: ${{ secrets.ARGUS_UPLOAD_STORE_PASSWORD }}
          ARGUS_UPLOAD_KEY_ALIAS: ${{ secrets.ARGUS_UPLOAD_KEY_ALIAS }}
          ARGUS_UPLOAD_KEY_PASSWORD: ${{ secrets.ARGUS_UPLOAD_KEY_PASSWORD }}
        run: |
          set -euo pipefail
          umask 077
          store="${RUNNER_TEMP}/argus-upload.keystore"
          echo "${{ secrets.ARGUS_UPLOAD_KEYSTORE_BASE64 }}" | base64 -d > "${store}"
          export ARGUS_UPLOAD_STORE_FILE="${store}"
          bash packaging/android/sign-release-bundle.sh
          rm -f "${store}"

      - uses: actions/upload-artifact@v4
        if: inputs.play_bundle
        with:
          name: argusrm-android-aab
          path: argusrm/artifacts/*.aab
```

`ANDROID_SDK_ROOT` has to be the same value the Pixiewood build already exported. If that variable is not visible in the following step, the step exports it from the Pixiewood local env before calling the script.

##### `.github/workflows/release.yml`

###### Replace — pass `play_bundle` and secrets into the Android job

```yaml
  android:
    needs: verify
    uses: ./.github/workflows/x-android.yml
    with:
      non_blocking: false
    permissions:
      contents: read
```

```yaml
  android:
    needs: verify
    uses: ./.github/workflows/x-android.yml
    with:
      non_blocking: false
      play_bundle: ${{ startsWith(github.ref, 'refs/tags/v') }}
    secrets: inherit
    permissions:
      contents: read
```

###### Replace — ignore an app bundle in the GitHub release file list

The `publish` job downloads every artifact from the jobs it needs. The debug APK stays attached. The app bundle is not attached.

```yaml
            case "${file}" in
              *.deb|*.rpm|*.exe|*.apk) release_files+=("${file}") ;;
              *) echo "Unknown release artifact: ${file}" >&2; exit 1 ;;
            esac
```

```yaml
            case "${file}" in
              *.aab) ;;
              *.deb|*.rpm|*.exe|*.apk) release_files+=("${file}") ;;
              *) echo "Unknown release artifact: ${file}" >&2; exit 1 ;;
            esac
```

#### ✅ Phase 7 — Upload the draft

- Why: the tag build should leave a draft release in [Play Console](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing). It does not start a rollout.
- Where: new `play-draft` job in [`.github/workflows/release.yml`](../../../.github/workflows/release.yml).
- Depends on: phases 3, 4, and 6.
- The job runs only for a `v*` tag, after `android`.
- It downloads artifact `argusrm-android-aab` only.
- It uploads with `r0adkll/upload-google-play`, pinned to a commit SHA when the phase is applied.
- `packageName` is `org.roojs.argusrm_controller`.
- `track` is `internal` unless you pick another track.
- `status` is `draft`.
- The job does not set `inProgress` or `completed`.
- `publish` does not wait on this job. A Play API failure still fails the Release workflow. The GitHub release can already exist.
- [`.github/workflows/release-android.yml`](../../../.github/workflows/release-android.yml) does not pass `play_bundle`.

##### `.github/workflows/release.yml`

###### Add — `play-draft` job after `android`

```yaml
  play-draft:
    if: startsWith(github.ref, 'refs/tags/v')
    needs: android
    runs-on: ubuntu-24.04
    steps:
      - uses: actions/download-artifact@v5
        with:
          name: argusrm-android-aab
          path: aab

      - name: Upload Play draft
        uses: r0adkll/upload-google-play@v1
        with:
          serviceAccountJsonPlainText: ${{ secrets.PLAY_SERVICE_ACCOUNT_JSON }}
          packageName: org.roojs.argusrm_controller
          releaseFiles: aab/*.aab
          track: internal
          status: draft
```

Pin `uses` to a full commit SHA in the applied workflow. `v1` in this fence is the action line to confirm, not the pin.

#### ✅ Phase 8 — Look at the draft

- Why: the report is done when you can see the draft. Rollout is outside this report.
- Where: [Play Console](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing), [Test and release > Testing > Internal testing](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing). No repo edit.
- Depends on: a tag release after phases 5–7.
- Steps:
  - Open [Test and release > Testing > Internal testing](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/tracks/internal-testing). The new release is a draft for this `versionName` and `versionCode`.
  - The signing section shows the upload key from phase 2, and Play App Signing's own app signing key.
  - Finish the store listing and the App content declarations before publishing. Play lists the missing pieces as errors on the [dashboard](https://play.google.com/console/developers/app/org.roojs.argusrm_controller/app-dashboard) and on the release preview. The publish control stays disabled until those errors are gone.

### LLM

- ℹ️ Report created 2026-12-11 from the request to automate a Play draft on a release build. No code in this turn.
- ℹ️ `sem121010` check: OLLMchat `.pixiewood/android/app/build.gradle` has `versionName` `0.2.0` and `versionCode` `2048`, which is `(0 << 20) | (2 << 10) | 0`. The name is 12 + 10 + 10 bits. Argus `0.1.3` in the manifest packs to `1027`. `0.1.145` packs to `1169`.
- ℹ️ `scripts/release/changelog.sh version` requires the first section to still say `Unreleased`. A tag commit is in that state. `packaging-version` is what the APK artifact name already uses, and what phase 5 uses.
- ℹ️ Origin is `https://git.roojs.com/argusrm`. `scripts/release.sh` says the GitHub mirror runs the workflow. Secrets go on that mirror.
- ℹ️ 2026-12-11: Play application id is `org.roojs.argusrm_controller`. Tree `meta:id` is still `org.roojs.argus`. Java package stays `org.roojs.argus`.
- ℹ️ 2026-12-11: no Play release has been uploaded. No upload certificate. Phase 2 creates the upload key. The first draft upload enrolls Play App Signing.
- ℹ️ 2026-12-11: Phases 1–4 are done. Phases 5–7 are the build and still wait on approval of Proposed fix. Phase 8 is the Play Console check after a tag.
- ℹ️ 2026-12-12: User asked for the coding phases. Phases 5–7 are in the tree. `meta:id` is `org.roojs.argusrm_controller`. The committed manifest version stays `0.1.3`; `stamp-play-version.sh` rewrites it at build time. `0.1.145` stamps to versionCode `1169`. Play upload action is `r0adkll/upload-google-play` at `e738b9dd8f2476ea806d921b64aacd24f34515a5` (v1.1.5). `status` is `draft`, track `internal`. Release - Android passes `secrets: inherit` so the shared workflow can read secrets, and it does not set `play_bundle`. Phase 8 waits on a `v*` tag after this change is on the GitHub mirror.
- ℹ️ 2026-12-11: Internal testing is **Test and release > Testing > Internal testing**. The draft upload uses that page. The service account invite is Manage account → Users and permissions card → Invite new users.
- ℹ️ 2026-12-11: Cloud project name is Argus RM. Service account name is GitHub. Invite address is `github@argusrm.iam.gserviceaccount.com`. Play Console users list shows the account owner and that address.
- ℹ️ 2026-12-12: `play-draft` waits until Debian, Fedora, Windows, and Android have all succeeded. A retry was uploading versionCode `1169` while Windows was still red, and the next upload was rejected as already used.
- ℹ️ 2026-12-12: The next bundle also uploads `native-debug-symbols.zip`, the unstripped `jniLibs` tree, as `debugSymbols`. The deobfuscation warning stays: release minify is off, so there is no R8 map.
- ✅ 2026-12-12: User confirmed the draft upload is done. Publishing stays blocked until the store listing is filled in and the other dashboard tasks that show as errors are done. The store listing is Grow users > Store presence > Store listings. The rest is Monitor and improve > Policy and programs > App content, plus category, contact details, and pricing.
- ℹ️ 2026-12-12: Play rejected the native debug symbol file. That upload is removed from this release. The missing symbols are a pixiewood-pkgs bug, `docs/bugs/2026-12-12-ISSUE-stripped-pixie-libraries.md`.
- ℹ️ 2026-12-12: The user asked for the internal track to roll out from GitHub. `release.yml` `play-draft` now sets `status: completed` on track `internal`. A bundle already stored as a draft is not changed by that.
