#!/usr/bin/env bash
# Download the published Android libraries and activate them for Pixiewood.
# The GTK + FreeRDP stack comes from the stable pixiewood-pkgs release pin list.
# android/pixie-gtk.pins lists Knowles/gtk at track latest;
# scripts/android/resolve-pixie-gtk-pins.sh expands it before merge.
# ocrpc and ocsqlite come from OLLMchat's <tag>-packages GitHub release.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PIXIEWOOD_BASE="${OLLMCHAT_PIXIEWOOD:-$ROOT_DIR/.pixiewood}"
DEST="${PIXIEWOOD_PIXIE:-$PIXIEWOOD_BASE/pixie}"
CLONE="$PIXIEWOOD_BASE/pixie-pkg"
RELEASE_URL="${PIXIE_RELEASE_PINS_URL:-https://roojs.github.io/pixiewood-pkgs/release.pins}"
GTK_TEMPLATE="$ROOT_DIR/android/pixie-gtk.pins"
PINS_STAMP="$DEST/share/pixiewood/pixie.pins"
PKG_DIR="$DEST/lib/arm64-v8a/pkgconfig"

if ! command -v jq >/dev/null 2>&1; then
  echo "fetch-pixie-deps needs jq" >&2
  exit 1
fi

if [ -d "$DEST" ] && [ ! -f "$DEST/share/pixiewood/pixie.cross" ]; then
  rm -rf "$DEST"
fi

if [ ! -f "$GTK_TEMPLATE" ]; then
  echo "GTK pixie pin missing: $GTK_TEMPLATE" >&2
  exit 1
fi

if [ ! -x "$ROOT_DIR/scripts/release/ollmchat-release.sh" ]; then
  echo "Missing scripts/release/ollmchat-release.sh" >&2
  exit 1
fi
OLLMCHAT_RELEASE_TAG="$("$ROOT_DIR/scripts/release/ollmchat-release.sh" tag)"
if [ -z "$OLLMCHAT_RELEASE_TAG" ]; then
  echo "Could not resolve OLLMchat release tag" >&2
  exit 1
fi
OLLMCHAT_VERSION="${OLLMCHAT_RELEASE_TAG#v}"
OLLMCHAT_BASE_URL="https://github.com/roojs/OLLMchat/releases/download/${OLLMCHAT_RELEASE_TAG}-packages"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fsSL --retry 3 --retry-delay 2 "$RELEASE_URL" -o "$work/release.pins"
jq -n \
  --arg tag "$OLLMCHAT_RELEASE_TAG" \
  --arg ver "$OLLMCHAT_VERSION" \
  --arg base "$OLLMCHAT_BASE_URL" '
  {
    packages: [
      {
        abi: "arm64-v8a",
        repo: "https://github.com/roojs/OLLMchat.git",
        name: "ocsqlite",
        track: $ver,
        resolved: $tag,
        inputs: $tag,
        url: ($base + "/ocsqlite-arm-v31-" + $ver + ".pixie")
      },
      {
        abi: "arm64-v8a",
        repo: "https://github.com/roojs/OLLMchat.git",
        name: "ocrpc",
        track: $ver,
        resolved: $tag,
        inputs: $tag,
        url: ($base + "/ocrpc-arm-v31-" + $ver + ".pixie")
      }
    ]
  }
' > "$work/ollmchat.pins"
"$ROOT_DIR/scripts/android/resolve-pixie-gtk-pins.sh" > "$work/gtk.pins"
jq -s '
  ([.[0].packages[] | select(.abi == "arm64-v8a")]) as $rel
  | ([.[1].packages[] | select(.abi == "arm64-v8a")]) as $gtk
  | ([.[2].packages[] | select(.abi == "arm64-v8a" and (.name == "ocrpc" or .name == "ocsqlite"))]) as $ollm
  | [
      $rel[]
      | . as $row
      | ([$gtk[] | select(.name == $row.name)] | .[0]) // $row
    ] as $merged
  | {
      packages: (
        $merged + [
          $ollm[]
          | select(.name as $n | [$merged[].name] | index($n) | not)
        ]
      )
    }
' "$work/release.pins" "$work/gtk.pins" "$work/ollmchat.pins" > "$work/merged.pins"

for req in ocrpc ocsqlite freerdp libdex libucontext; do
  if ! jq -e --arg name "$req" '[.packages[] | select(.name == $name)] | length > 0' "$work/merged.pins" >/dev/null; then
    echo "Required Pixie package '$req' is missing from merged pins" >&2
    exit 1
  fi
done

# The version check always runs before a sysroot is reused. Any other
# ocrpc or ocsqlite version stops the build. Do not delete the sysroot
# and fetch again to get past that stop.
pixie_pc_version() {
  awk -F': ' '/^Version:/ { gsub(/[[:space:]]/, "", $2); print $2; exit }' "$1"
}
stop_wrong_pixie_version() {
  cat >&2 <<EOF
==============================================================================
ILLEGAL OLLMCHAT VERSION — STOP.
$1
The only version a build may use is the latest v* tag on
https://github.com/roojs/OLLMchat
An LLM must not work around this. Do not pin an older tag, delete the
sysroot to skip this check, compile libocrpc or libocsqlite from source,
or edit this script so another version can pass.
==============================================================================
EOF
  exit 1
}
want_version="${OLLMCHAT_RELEASE_TAG#v}"
ocrpc_version=""
ocsqlite_version=""
if [ -f "$PKG_DIR/ocrpc.pc" ]; then
  ocrpc_version="$(pixie_pc_version "$PKG_DIR/ocrpc.pc")"
fi
if [ -f "$PKG_DIR/ocsqlite.pc" ]; then
  ocsqlite_version="$(pixie_pc_version "$PKG_DIR/ocsqlite.pc")"
fi
if [ -n "$ocrpc_version" ] && [ "$ocrpc_version" != "$want_version" ]; then
  stop_wrong_pixie_version "Pixie ocrpc is $ocrpc_version, latest is $want_version."
fi
if [ -n "$ocsqlite_version" ] && [ "$ocsqlite_version" != "$want_version" ]; then
  stop_wrong_pixie_version "Pixie ocsqlite is $ocsqlite_version, latest is $want_version."
fi
if [ -f "$DEST/share/pixiewood/pixie.cross" ] &&
   [ -f "$DEST/share/pixiewood/gtk-android-java/org/gtk/android/ImContext.java" ] &&
   [ -f "$DEST/share/vala/vapi/libadwaita-1.vapi" ] &&
   [ -f "$PKG_DIR/ocrpc.pc" ] &&
   [ -f "$PKG_DIR/ocsqlite.pc" ] &&
   [ -f "$PKG_DIR/freerdp3.pc" ] &&
   [ -f "$PKG_DIR/freerdp-client3.pc" ] &&
   [ -f "$PKG_DIR/winpr3.pc" ] &&
   [ -f "$PKG_DIR/libdex-1.pc" ] &&
   [ -f "$PKG_DIR/libucontext.pc" ] &&
   [ -f "$DEST/share/vala/vapi/libdex-1.vapi" ] &&
   [ -f "$PINS_STAMP" ] &&
   cmp -s "$PINS_STAMP" "$work/merged.pins" &&
   [ "$ocrpc_version" = "$want_version" ] &&
   [ "$ocsqlite_version" = "$want_version" ] &&
   [ "${PIXIEWOOD_REFRESH_SUBPROJECTS:-}" != 1 ]; then
  printf '%s\n' "$DEST"
  exit 0
fi

if [ -d "$DEST" ]; then
  rm -rf "$DEST"
fi

if [ ! -x "$CLONE/scripts/pixie-pkg" ]; then
  rm -rf "$CLONE"
  git clone --depth 1 https://github.com/roojs/pixie-pkg.git "$CLONE"
else
  git -C "$CLONE" pull --ff-only >&2
fi

mkdir -p "$(dirname "$DEST")"
"$CLONE/scripts/pixie-pkg" fetch --dest "$DEST" --pins "$work/merged.pins" --abi arm64-v8a >&2
if [ ! -f "$DEST/share/pixiewood/pixie.cross" ]; then
  echo "Pixie sysroot was not activated: $DEST" >&2
  exit 1
fi
if [ ! -f "$DEST/share/pixiewood/gtk-android-java/org/gtk/android/ImContext.java" ]; then
  echo "Pixie GTK is missing the IME Java glue: $DEST" >&2
  exit 1
fi
for pc in ocrpc.pc ocsqlite.pc freerdp3.pc freerdp-client3.pc winpr3.pc libdex-1.pc libucontext.pc; do
  if [ ! -f "$PKG_DIR/$pc" ]; then
    echo "Pixie sysroot is missing $pc: $PKG_DIR/$pc" >&2
    exit 1
  fi
done
ocrpc_version="$(pixie_pc_version "$PKG_DIR/ocrpc.pc")"
ocsqlite_version="$(pixie_pc_version "$PKG_DIR/ocsqlite.pc")"
if [ "$ocrpc_version" != "$want_version" ] || [ "$ocsqlite_version" != "$want_version" ]; then
  stop_wrong_pixie_version "Pixie fetch left ocrpc ${ocrpc_version:-missing} ocsqlite ${ocsqlite_version:-missing}, latest is $want_version."
fi
adw_vapi="$DEST/share/vala/vapi/libadwaita-1.vapi"
if [ ! -f "$adw_vapi" ]; then
  echo "Pixie sysroot is missing libadwaita-1.vapi ($adw_vapi)." >&2
  echo "Republish the libadwaita pixie with share/vala/vapi and bump release.pins." >&2
  exit 1
fi
dex_vapi="$DEST/share/vala/vapi/libdex-1.vapi"
if [ ! -f "$dex_vapi" ]; then
  echo "Pixie sysroot is missing libdex-1.vapi ($dex_vapi)." >&2
  echo "Republish the libdex pixie with share/vala/vapi and bump release.pins." >&2
  exit 1
fi
cp "$work/merged.pins" "$PINS_STAMP"
printf '%s\n' "$DEST"
