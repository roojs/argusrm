#!/usr/bin/env bash
# Package argusrm-controller.exe. DLLs come from the MSYS prefix.
# GTK data (schemas, pixbuf loaders, icons) is copied beside bin/
# so GLib treats that directory as the installation prefix.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "${ROOT}"

build_dir="${BUILD_DIR:-build-windows}"
prefix="${MSYSTEM_PREFIX:-/ucrt64}"
stage="${ROOT}/dist-windows/ArgusController"
bin="${stage}/bin"
out_dir="${ROOT}/dist-windows"
version="$(scripts/release/changelog.sh packaging-version)"
out_name="ArgusController-${version}-Setup.exe"
out_path="${out_dir}/${out_name}"
if [[ -f "${out_path}" ]]; then
	echo "${out_name} already exists." >&2
	echo "Bump the first version in CHANGELOG.md and meson.build, reconfigure, rebuild argusrm-controller.exe, then package again." >&2
	exit 1
fi
exe="${build_dir}/controller/argusrm-controller.exe"
icon="${ROOT}/packaging/windows/argusrm.ico"

[[ -f "${exe}" ]] || {
	echo "missing ${exe}" >&2
	exit 1
}
meson_version="$(awk -F"'" '/^[[:space:]]*version:[[:space:]]*'\''/ { print $2; exit }' meson.build)"
[[ -n "${meson_version}" ]] || {
	echo "meson.build has no project version" >&2
	exit 1
}
if [[ "${meson_version}" != "${version}" ]]; then
	echo "meson.build is ${meson_version}, but CHANGELOG.md is ${version}." >&2
	exit 1
fi
if ! grep -a -q -F "${version}" "${exe}"; then
	echo "argusrm-controller.exe has no compiled ${version} string." >&2
	echo "Reconfigure and rebuild after the version bump." >&2
	exit 1
fi
[[ -f "${icon}" ]] || {
	echo "missing ${icon}" >&2
	exit 1
}
[[ -d "${prefix}/share/glib-2.0/schemas" ]] || {
	echo "missing ${prefix}/share/glib-2.0/schemas" >&2
	exit 1
}
command -v makensis >/dev/null || {
	echo "NSIS is not installed" >&2
	exit 1
}

lock_dir="${out_dir}/.controller-packaging.lock"
if ! mkdir "${lock_dir}" 2>/dev/null; then
	echo "controller packaging is already running (lock ${lock_dir})" >&2
	exit 1
fi
trap 'rmdir "${lock_dir}"' EXIT

stamp() {
	printf 'package: %s\n' "$*"
}

rm -rf "${stage}"
mkdir -p "${bin}" "${out_dir}"
stamp "copy argusrm-controller.exe"
cp -f "${exe}" "${bin}/argusrm-controller.exe"
stamp "copy runtime DLLs (ldd walk)"
scripts/ci/copy-windows-runtime.sh "${bin}/argusrm-controller.exe" "${bin}"

stamp "glib schemas"
schema_dir="${stage}/share/glib-2.0/schemas"
mkdir -p "${schema_dir}"
cp -f "${prefix}/share/glib-2.0/schemas/"*.xml "${schema_dir}/"
glib-compile-schemas "${schema_dir}"

loader_src=""
if [[ -d "${prefix}/lib/gdk-pixbuf-2.0" ]]; then
	loader_src="$(find "${prefix}/lib/gdk-pixbuf-2.0" -type d -name loaders | head -n 1)"
fi
if [[ -z "${loader_src}" ]]; then
	echo "missing gdk-pixbuf loaders under ${prefix}/lib/gdk-pixbuf-2.0" >&2
	exit 1
fi
loader_rel="${loader_src#${prefix}/}"
stamp "gdk-pixbuf loaders"
mkdir -p "${stage}/${loader_rel}"
cp -f "${loader_src}/"*.dll "${stage}/${loader_rel}/"
# Runtime DLLs for GTK are already beside bin/ from the main exe ldd walk.
# Re-running copy-windows-runtime on every loader multiplies that cost (minutes).
if ! command -v gdk-pixbuf-query-loaders >/dev/null; then
	echo "gdk-pixbuf-query-loaders is not installed" >&2
	exit 1
fi
stamp "gdk-pixbuf loaders cache"
gdk-pixbuf-query-loaders "${stage}/${loader_rel}/"*.dll > "${stage}/${loader_rel}.cache"
sed -i "s|${stage}/${loader_rel}/||g" "${stage}/${loader_rel}.cache"

stamp "icon theme (Adwaita symbolic only)"
adwaita_src="${prefix}/share/icons/Adwaita"
if [[ -d "${adwaita_src}/symbolic" ]]; then
	adwaita_dst="${stage}/share/icons/Adwaita"
	mkdir -p "${adwaita_dst}/symbolic"
	cp -f "${adwaita_src}/index.theme" "${adwaita_dst}/"
	cp -a "${adwaita_src}/symbolic/." "${adwaita_dst}/symbolic/"
fi
hicolor_app="${prefix}/share/icons/hicolor/scalable/apps/org.roojs.ArgusController.svg"
if [[ -f "${hicolor_app}" ]]; then
	hicolor_dst="${stage}/share/icons/hicolor/scalable/apps"
	mkdir -p "${hicolor_dst}"
	cp -f "${hicolor_app}" "${hicolor_dst}/"
fi

stamp "makensis ${out_name}"
win_icon="$(cygpath -aw "${icon}")"
makensis \
	-DINST_SRC="$(cygpath -aw "${stage}")" \
	-DPRODUCT_VERSION="${version}" \
	-DOUTFILE="$(cygpath -aw "${out_path}")" \
	-DMUI_ICON="${win_icon}" \
	-DMUI_UNICON="${win_icon}" \
	packaging/windows/argusrm-controller.nsi

ls -lh "${out_path}"
