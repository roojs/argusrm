#!/usr/bin/env bash
# Run on snappr-win (MSYS bash) under /tmp/argusrm.
set -euo pipefail
cd /tmp/argusrm
export PATH="/ucrt64/bin:/usr/bin:${PATH}"
if [ ! -d build-windows ]; then
	meson setup build-windows --prefix=/ucrt64 --buildtype=release -Ddocs=false
else
	meson setup build-windows --reconfigure --prefix=/ucrt64 --buildtype=release -Ddocs=false
fi
meson compile -C build-windows ./agent/argus-agent:executable
chmod +x scripts/release/changelog.sh scripts/ci/copy-windows-runtime.sh scripts/ci/windows-package-nsis.sh
BUILD_DIR=build-windows scripts/ci/windows-package-nsis.sh
ls -la dist-windows/*.exe