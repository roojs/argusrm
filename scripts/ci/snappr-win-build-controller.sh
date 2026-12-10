#!/usr/bin/env bash
# Build the Windows controller installer on snappr-win and copy it back here.
#
# Run this from the Linux repo. It builds on snappr-win under /tmp/argusrm
# and copies ArgusController-{version}-Setup.exe into this repo's dist-windows/.
# On snappr-win itself it only builds, into /tmp/argusrm/dist-windows.
#
# Steps are wrapped in `timeout` so a stuck compile, icon copy, or NSIS run
# fails instead of hanging SSH. Override limits with ARGUS_SNAPPR_WIN_* env vars.
#
# Default: do not run `meson setup --reconfigure` (that forces ~159 ninja steps).
# Set ARGUS_CONTROLLER_MESON_RECONFIGURE=1 when meson files or options changed.
# This script always compiles (if needed) and runs NSIS. It does not stop at a
# bare .exe. Diagnose steps only with ARGUS_CONTROLLER_BUILD_DIAGNOSE=1.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

SSH_OPTS=(
	-o BatchMode=yes
	-o ConnectTimeout=60
	-o ServerAliveInterval=30
	-o ServerAliveCountMax=10
)

run_with_timeout() {
	local limit="$1"
	shift
	if ! timeout --foreground "${limit}" "$@"; then
		local st=$?
		if [[ "${st}" -eq 124 ]]; then
			echo "timed out after ${limit}s: $*" >&2
		fi
		exit "${st}"
	fi
}

if [[ ! -d /ucrt64 ]]; then
	version="$("${ROOT}/scripts/release/changelog.sh" packaging-version)"
	exe="ArgusController-${version}-Setup.exe"
	remote_limit="${ARGUS_SNAPPR_WIN_CONTROLLER_REMOTE_TIMEOUT:-1200}"
	scp_limit="${ARGUS_SNAPPR_WIN_CONTROLLER_SCP_TIMEOUT:-300}"
	run_with_timeout "${remote_limit}" ssh "${SSH_OPTS[@]}" snappr-win \
		"C:\\msys64\\usr\\bin\\bash.exe -lc \"cd /tmp/argusrm && ./scripts/ci/snappr-win-build-controller.sh\""
	mkdir -p "${ROOT}/dist-windows"
	run_with_timeout "${scp_limit}" scp "${SSH_OPTS[@]}" \
		"snappr-win:C:/msys64/tmp/argusrm/dist-windows/${exe}" "${ROOT}/dist-windows/${exe}"
	ls -la "${ROOT}/dist-windows/${exe}"
	exit 0
fi

cd /tmp/argusrm
export PATH="/ucrt64/bin:/usr/bin:${PATH}"
if [[ -d /ucrt64 ]]; then
	export MSYSTEM_PREFIX=/ucrt64
fi
export ARGUS_CONTROLLER_MESON_RECONFIGURE="${ARGUS_CONTROLLER_MESON_RECONFIGURE:-0}"
whole_limit="${ARGUS_SNAPPR_WIN_CONTROLLER_REMOTE_TIMEOUT:-1200}"
if [[ "${ARGUS_CONTROLLER_BUILD_DIAGNOSE:-0}" == 1 ]]; then
	export ARGUS_CONTROLLER_BUILD_PHASE="${ARGUS_CONTROLLER_BUILD_PHASE:-all}"
	run_with_timeout "${whole_limit}" scripts/ci/windows-controller-build-phases.sh
else
	run_with_timeout "${whole_limit}" scripts/ci/snappr-win-build-controller-remote.sh
fi
version="$(scripts/release/changelog.sh packaging-version)"
installer="dist-windows/ArgusController-${version}-Setup.exe"
[[ -f "${installer}" ]] || {
	echo "missing ${installer}" >&2
	exit 1
}
ls -la "${installer}"
