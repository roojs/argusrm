#!/usr/bin/env bash
# Build the Windows installer on snappr-win and copy it back here.
#
# Run this from the Linux repo. It builds on snappr-win under /tmp/argusrm
# and copies ArgusAgent-{version}-Setup.exe into this repo's dist-windows/.
# On snappr-win itself it only builds, into /tmp/argusrm/dist-windows.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

if [[ ! -d /ucrt64 ]]; then
	version="$("${ROOT}/scripts/release/changelog.sh" packaging-version)"
	exe="ArgusAgent-${version}-Setup.exe"
	ssh -o BatchMode=yes snappr-win "C:\\msys64\\usr\\bin\\bash.exe -lc \"cd /tmp/argusrm && ./scripts/ci/snappr-win-build-installer.sh\""
	mkdir -p "${ROOT}/dist-windows"
	scp -o BatchMode=yes "snappr-win:C:/msys64/tmp/argusrm/dist-windows/${exe}" "${ROOT}/dist-windows/${exe}"
	ls -la "${ROOT}/dist-windows/${exe}"
	exit 0
fi

cd /tmp/argusrm
export PATH="/ucrt64/bin:/usr/bin:${PATH}"
export MSYSTEM_PREFIX=/ucrt64
if [[ ! -d build-windows ]]; then
	meson setup build-windows --prefix=/ucrt64 --buildtype=release -Ddocs=false
else
	meson setup build-windows --reconfigure --prefix=/ucrt64 --buildtype=release -Ddocs=false
fi
meson compile -C build-windows ./agent/argus-agent:executable
chmod +x scripts/release/changelog.sh scripts/ci/copy-windows-runtime.sh scripts/ci/windows-package-nsis.sh
BUILD_DIR=build-windows scripts/ci/windows-package-nsis.sh
ls -la dist-windows/*.exe
