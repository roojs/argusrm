#!/usr/bin/env bash
# Build the IME focus APK against the Argus Pixie sysroot.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARGUS_ROOT="$(cd "$HERE/../.." && pwd)"
PIXIE="$ARGUS_ROOT/.pixiewood/pixie"
PIXIEWOOD="$ARGUS_ROOT/.android-tools/gtk-android-builder/pixiewood"
MESON="$("$ARGUS_ROOT/scripts/android/ensure-meson.sh")"
SDK="${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}"
STUDIO="/home/alan/git/gtk-Knowles/mini-studio"
WRAPPER="$HERE/meson-pixie.sh"

export PIXIEWOOD_PIXIE="$PIXIE"
export PIXIEWOOD_USE_PIXIE=1
export PIXIEWOOD_REAL_MESON="$MESON"
export PATH="$(dirname "$MESON"):$PATH"
chmod +x "$WRAPPER"

if [ ! -f "$PIXIE/share/pixiewood/pixie.cross" ]; then
	echo "Pixie sysroot missing: $PIXIE" >&2
	exit 1
fi
if [ ! -x "$PIXIEWOOD" ]; then
	echo "pixiewood missing: $PIXIEWOOD" >&2
	exit 1
fi

cd "$HERE"
if [ ! -f .pixiewood/pixiewood.ini ]; then
	"$PIXIEWOOD" prepare \
		--sdk "$SDK" \
		--android-studio-dir "$STUDIO" \
		--meson "$WRAPPER" \
		"$HERE/pixiewood.xml"
fi

# Point generate at the Pixie GTK Java glue and keep the sysroot cross file.
python3 - "$HERE/.pixiewood/pixiewood.ini" "$HERE/pixiewood.xml" <<'PY'
from pathlib import Path
import sys
ini = Path(sys.argv[1])
text = ini.read_text()
lines = []
for line in text.splitlines():
    if line.startswith("manifest="):
        lines.append("manifest=" + sys.argv[2])
    else:
        lines.append(line)
ini.write_text("\n".join(lines) + "\n")
PY

"$PIXIEWOOD" generate
"$ARGUS_ROOT/.pixiewood/pixie-pkg/scripts/stage-runtime.sh" "$PIXIE" "$HERE/.pixiewood/root"
"$PIXIEWOOD" generate
"$PIXIEWOOD" build

echo "APK: $HERE/.pixiewood/android/app/build/outputs/apk/debug/"
ls -l "$HERE/.pixiewood/android/app/build/outputs/apk/debug/"*.apk
