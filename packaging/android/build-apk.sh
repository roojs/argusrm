#!/usr/bin/env bash
# Build the Argus APK with OLLMchat's Pixiewood sequence.
# scripts/android/build-pixiewood-apk.sh is copied from OLLMchat at build time.
# This runs the same steps as its run_pixiewood_build, and installs Argus's
# application classes where that function installs OllmApplication.
set -euo pipefail

ARGUS_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
src="$ARGUS_ROOT/scripts/android/build-pixiewood-apk.sh"

if [ ! -f "$src" ]; then
  echo "OLLMchat Android build script missing: $src" >&2
  exit 1
fi

export PIXIEWOOD_MANIFEST="${PIXIEWOOD_MANIFEST:-$ARGUS_ROOT/packaging/android/pixiewood-argus.xml}"
export PIXIEWOOD_USE_PIXIE="${PIXIEWOOD_USE_PIXIE:-1}"

bash "$ARGUS_ROOT/packaging/android/stamp-play-version.sh"
bash "$ARGUS_ROOT/packaging/android/stage-ollmchat-android-pins.sh"
bash "$ARGUS_ROOT/packaging/android/check-pixie-only.sh" prebuild

runner="$(mktemp -p "$ARGUS_ROOT/scripts/android" argus-pixiewood-build.XXXXXX.sh)"
trap 'rm -f "$runner"' EXIT

# Keep the helper next to the copied script so its ROOT_DIR is the Argus tree.
# Drop the phase dispatcher; that path installs OLLMchat's chat classes.
sed '/^case "\$PIXIEWOOD_PHASE"/,$d' "$src" > "$runner"
if grep -q '^case "\$PIXIEWOOD_PHASE"' "$runner"; then
  echo "Failed to strip the OLLMchat phase dispatcher from $src" >&2
  exit 1
fi

cat >> "$runner" << 'EOF'
install_argus_java() {
  local dest_dir="$ROOT_DIR/.pixiewood/android/app/src/main/java/org/roojs/argus"
  local app_src="$ROOT_DIR/shared/android/ArgusApplication.java"
  local browse_src="$ROOT_DIR/shared/android/PairBrowse.java"
  local orientation_src="$ROOT_DIR/shared/android/Orientation.java"
  local activity_src="$ROOT_DIR/shared/android/ControllerActivity.java"

  if [ ! -f "$app_src" ]; then
    echo "ArgusApplication.java missing: $app_src" >&2
    exit 1
  fi
  if [ ! -f "$browse_src" ]; then
    echo "PairBrowse.java missing: $browse_src" >&2
    exit 1
  fi
  if [ ! -f "$orientation_src" ]; then
    echo "Orientation.java missing: $orientation_src" >&2
    exit 1
  fi
  if [ ! -f "$activity_src" ]; then
    echo "ControllerActivity.java missing: $activity_src" >&2
    exit 1
  fi
  mkdir -p "$dest_dir"
  cp -a "$app_src" "$dest_dir/ArgusApplication.java"
  cp -a "$browse_src" "$dest_dir/PairBrowse.java"
  cp -a "$orientation_src" "$dest_dir/Orientation.java"
  cp -a "$activity_src" "$dest_dir/ControllerActivity.java"
}

install_argus_icons() {
  local manifest="$ROOT_DIR/packaging/android/icons/manifest"
  local assets_icons="$ROOT_DIR/.pixiewood/android/app/src/main/assets/share/icons/Adwaita"
  local dest_relpath source_theme source_relpath src dest_file line

  if [ ! -f "$manifest" ]; then
    echo "Argus Android icon manifest missing: $manifest" >&2
    exit 1
  fi
  rm -rf "$assets_icons"
  mkdir -p "$assets_icons"
  if [ -f /usr/share/icons/Adwaita/index.theme ]; then
    cp -a /usr/share/icons/Adwaita/index.theme "$assets_icons/index.theme"
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="${line#"${line%%[![:space:]]*}"}"
    [ -z "$line" ] && continue
    dest_relpath="${line%%$'\t'*}"
    line="${line#*$'\t'}"
    source_theme="${line%%$'\t'*}"
    source_relpath="${line#*$'\t'}"
    src="/usr/share/icons/$source_theme/$source_relpath"
    if [ ! -f "$src" ]; then
      echo "Icon source missing: $src" >&2
      exit 1
    fi
    dest_file="$assets_icons/$dest_relpath"
    mkdir -p "$(dirname "$dest_file")"
    cp -rL "$src" "$dest_file"
  done < "$manifest"
  # Pixiewood writes assets/afpr before this copy. Android recopies files/
  # only when those 128 bytes change, so a new icon has to change them.
  local fingerprint="$ROOT_DIR/.pixiewood/android/app/src/main/assets/afpr"
  if [ -f "$fingerprint" ]; then
    dd if=/dev/urandom of="$fingerprint" bs=128 count=1 status=none
  fi
}

patch_argus_manifest() {
  local manifest="$ROOT_DIR/.pixiewood/android/app/src/main/AndroidManifest.xml"

  if [ ! -f "$manifest" ]; then
    echo "AndroidManifest missing: $manifest" >&2
    exit 1
  fi
  sed -i 's/android:name="org.gtk.android.RuntimeApplication"/android:name="org.roojs.argus.ArgusApplication"/' "$manifest"
  sed -i 's/android:name="org.gtk.android.ToplevelActivity"/android:name="org.roojs.argus.ControllerActivity"/' "$manifest"
  if ! grep -q 'android.permission.ACCESS_NETWORK_STATE' "$manifest"; then
    sed -i '/android.permission.INTERNET/a\  <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>' "$manifest"
  fi
  if ! grep -q 'android.permission.ACCESS_WIFI_STATE' "$manifest"; then
    sed -i '/android.permission.INTERNET/a\  <uses-permission android:name="android.permission.ACCESS_WIFI_STATE"/>' "$manifest"
  fi
  if ! grep -q 'android.permission.CHANGE_WIFI_MULTICAST_STATE' "$manifest"; then
    sed -i '/android.permission.INTERNET/a\  <uses-permission android:name="android.permission.CHANGE_WIFI_MULTICAST_STATE"/>' "$manifest"
  fi
  if ! grep -q 'android.permission.NEARBY_WIFI_DEVICES' "$manifest"; then
    sed -i '/android.permission.INTERNET/a\  <uses-permission android:name="android.permission.NEARBY_WIFI_DEVICES" android:usesPermissionFlags="neverForLocation"/>' "$manifest"
  fi
  if grep -q 'android:launchMode="standard"' "$manifest"; then
    sed -i 's/android:launchMode="standard"/android:launchMode="singleTask"/' "$manifest"
  fi
}

# Same order as OLLMchat run_pixiewood_build. generate's org/gtk/android
# symlink stays. Only jniLibs is copied off its symlink.
run_argus_pixiewood_build() {
  init_pixiewood_env
  bash "$ROOT_DIR/packaging/android/check-pixie-only.sh" post-init
  maybe_download_meson_subprojects "$MESON_FOR_ANDROID"

  echo "Reconfiguring Pixiewood Meson build."
  maybe_reconfigure_pixiewood_build "$MESON_FOR_ANDROID" "${PIXIEWOOD_CONFIGURE_OPTIONS[@]}"

  rm -rf "$ROOT_DIR/.pixiewood/android/app/src/main/jniLibs"
  if [ "$PIXIEWOOD_USE_PIXIE" = 1 ]; then
    local base clone
    base="$(dirname "$PIXIEWOOD_BUILD_DIR")"
    clone="$base/pixie-pkg/scripts/stage-runtime.sh"
    if [ ! -x "$clone" ]; then
      echo "pixie-pkg stage-runtime missing: $clone" >&2
      exit 1
    fi
    "$clone" "$PIXIEWOOD_PIXIE" "$base/root"
  fi
  sync_pixiewood_ini_manifest
  run_pixiewood generate
  patch_pixiewood_gradle_native_libs
  run_pixiewood build --skip-gradle
  bash "$ROOT_DIR/packaging/android/check-pixie-only.sh" post-meson
  materialize_pixiewood_jni_libs
  install_ca_certificates_to_assets
  install_argus_icons
  install_shared_mime_to_assets
  install_argus_java
  patch_argus_manifest
  bash "$ROOT_DIR/packaging/android/check-pixie-only.sh" jnilibs
  run_pixiewood_gradle_assemble
}

run_argus_pixiewood_build
EOF

bash "$runner"
