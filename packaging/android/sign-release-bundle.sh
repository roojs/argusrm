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
    "\\1            signingConfig signingConfigs.upload\n"
    "            ndk {\n"
    "                debugSymbolLevel 'FULL'\n"
    "            }\n",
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

jni="${ROOT}/.pixiewood/android/app/src/main/jniLibs"
controller="${jni}/arm64-v8a/libargus-controller.so"
if [[ ! -f "${controller}" ]]; then
	echo "error: unstripped controller library missing: ${controller}" >&2
	exit 1
fi
if ! readelf -S "${controller}" | grep -q '\.symtab'; then
	echo "error: ${controller} has no symbol table for Play" >&2
	exit 1
fi
stage="$(mktemp -d)"
mkdir -p "${stage}/lib"
cp -a "${jni}/." "${stage}/lib/"
rm -f "${ROOT}/artifacts/native-debug-symbols.zip"
(
	cd "${stage}"
	zip -qr "${ROOT}/artifacts/native-debug-symbols.zip" lib
)
rm -rf "${stage}"
unzip -l "${ROOT}/artifacts/native-debug-symbols.zip" | grep -q 'lib/arm64-v8a/libargus-controller.so'
