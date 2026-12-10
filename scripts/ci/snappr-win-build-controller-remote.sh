#!/usr/bin/env bash
# snappr-win only: compile controller if needed, then always build the NSIS installer.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "${ROOT}"
export PATH="/ucrt64/bin:/usr/bin:${PATH}"
export MSYSTEM_PREFIX=/ucrt64

if [[ ! -d build-windows ]]; then
	meson setup build-windows --prefix=/ucrt64 --buildtype=release -Ddocs=false
elif [[ "${ARGUS_CONTROLLER_MESON_RECONFIGURE:-0}" == 1 ]]; then
	meson setup build-windows --reconfigure --prefix=/ucrt64 --buildtype=release -Ddocs=false
fi

# MSVC/gcc-ar races when linking large static libs if ninja runs wide.
ninja -C build-windows -j"${ARGUS_WINDOWS_NINJA_JOBS:-1}" controller/argusrm-controller.exe

chmod +x scripts/release/changelog.sh scripts/ci/copy-windows-runtime.sh scripts/ci/windows-package-controller-nsis.sh
BUILD_DIR=build-windows scripts/ci/windows-package-controller-nsis.sh