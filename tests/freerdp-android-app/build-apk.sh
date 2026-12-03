#!/usr/bin/env bash
# Package the throwaway FreeRDP probe as its own APK. Does not touch the
# controller app. The shared library must already be built.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SDK="/mnt/storage/Downloads/OLLMchat-build/.android-sdk"
BT="$SDK/build-tools/36.0.0"
JAR="$SDK/platforms/android-36/android.jar"
PIXIE="/mnt/storage/Downloads/OLLMchat-build/.pixiewood/pixie/lib/arm64-v8a"
READELF="$SDK/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-readelf"
APP="$ROOT/tests/freerdp-android-app"
SO="$ROOT/build-phone/tests/libargus-freerdp-android-probe.so"
WORK="$ROOT/build-phone/freerdp-android-app"
KEYSTORE="$ROOT/build-phone/freerdp-probe-debug.keystore"

if [ ! -f "$SO" ]; then
	echo "Probe library missing: $SO" >&2
	exit 1
fi

export JAVA_HOME="/usr/lib/jvm/java-21-openjdk-amd64"
export PATH="$JAVA_HOME/bin:$PATH"

rm -rf "$WORK"
mkdir -p "$WORK/classes" "$WORK/lib/arm64-v8a"

javac -classpath "$JAR" -d "$WORK/classes" "$APP/ProbeActivity.java"
"$BT/d8" --min-api 31 --output "$WORK" "$WORK/classes/org/roojs/argus/freerdpprobe/"*.class
"$BT/aapt2" link -o "$WORK/linked.apk" -I "$JAR" \
	--manifest "$APP/AndroidManifest.xml" \
	--min-sdk-version 31 --target-sdk-version 34

python3 - "$SO" "$PIXIE" "$READELF" "$WORK/lib/arm64-v8a" << 'PY'
import os, shutil, subprocess, sys
probe, pixie, readelf, dest = sys.argv[1:]
skip = {
    "libc.so", "libm.so", "libdl.so", "liblog.so", "libandroid.so",
    "libz.so", "libc++.so", "libstdc++.so", "libOpenSLES.so",
    "libaaudio.so", "libEGL.so", "libGLESv2.so", "libjnigraphics.so",
}
pending = [probe]
seen = set()
copied = []
while pending:
    path = pending.pop()
    if path in seen:
        continue
    seen.add(path)
    out = subprocess.check_output([readelf, "-d", path], text=True)
    for line in out.splitlines():
        if "(NEEDED)" not in line or "[" not in line:
            continue
        name = line.split("[", 1)[1].split("]", 1)[0]
        if name in skip:
            continue
        dep = os.path.join(pixie, name)
        if not os.path.isfile(dep):
            sys.exit(f"missing library {name}")
        pending.append(dep)
shutil.copy2(probe, os.path.join(dest, os.path.basename(probe)))
for path in seen:
    if path == probe:
        continue
    target = os.path.join(dest, os.path.basename(path))
    shutil.copy2(path, target)
    copied.append(os.path.basename(path))
print("packed", len(copied), "libraries")
PY

cp "$WORK/linked.apk" "$WORK/packed.apk"
(
	cd "$WORK"
	zip -q -j packed.apk classes.dex
	zip -q -r packed.apk lib
)
"$BT/zipalign" -f 4 "$WORK/packed.apk" "$WORK/aligned.apk"
if [ ! -f "$KEYSTORE" ]; then
	keytool -genkeypair -keystore "$KEYSTORE" -storepass android \
		-keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 \
		-validity 10000 -dname "CN=FreeRDP Probe"
fi
"$BT/apksigner" sign --ks "$KEYSTORE" --ks-pass pass:android \
	--key-pass pass:android --out "$WORK/freerdp-probe.apk" "$WORK/aligned.apk"
echo "apk $WORK/freerdp-probe.apk"
