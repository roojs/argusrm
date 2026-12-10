#!/usr/bin/env bash
# Run on snappr-win (or via snappr-win-build-controller.sh) to time each phase
# and show how much work ninja would do. Set ARGUS_CONTROLLER_BUILD_PHASE to
# one of: probe, setup, compile, package, all (default: all).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "${ROOT}"
export PATH="/ucrt64/bin:/usr/bin:${PATH}"
if [[ -d /ucrt64 ]]; then
	export MSYSTEM_PREFIX=/ucrt64
fi

phase="${ARGUS_CONTROLLER_BUILD_PHASE:-all}"

stamp() {
	printf '[%s] %s\n' "$(date '+%H:%M:%S')" "$*"
}

ninja_plan() {
	local target="${1:-controller/argusrm-controller.exe}"
	if [[ ! -d build-windows ]]; then
		echo "build-windows missing"
		return
	fi
	local lines
	lines="$(ninja -C build-windows -n "${target}" 2>&1 || true)"
	if grep -q 'no work to do' <<< "${lines}"; then
		echo "ninja ${target}: no work to do"
		return
	fi
	local count
	count="$(grep -c '^\[' <<< "${lines}" || true)"
	echo "ninja ${target}: ${count} step(s) planned"
	grep '^\[' <<< "${lines}" | head -n 8
	if [[ "${count}" -gt 8 ]]; then
		echo "  …"
	fi
}

run_probe() {
	stamp "probe"
	ninja_plan controller/argusrm-controller.exe
}

run_setup() {
	if [[ ! -d build-windows ]]; then
		stamp "meson setup (new build-windows)"
		meson setup build-windows --prefix=/ucrt64 --buildtype=release -Ddocs=false
		return
	fi
	if [[ "${ARGUS_CONTROLLER_MESON_RECONFIGURE:-0}" == 1 ]]; then
		stamp "meson setup --reconfigure (full rebuild likely)"
		meson setup build-windows --reconfigure --prefix=/ucrt64 --buildtype=release -Ddocs=false
	else
		stamp "meson setup skipped (use ARGUS_CONTROLLER_MESON_RECONFIGURE=1 to reconfigure)"
	fi
}

run_compile() {
	stamp "compile controller"
	ninja_plan controller/argusrm-controller.exe
	SECONDS=0
	ninja -C build-windows controller/argusrm-controller.exe
	stamp "compile done (${SECONDS}s)"
}

run_package() {
	stamp "package NSIS"
	chmod +x scripts/release/changelog.sh scripts/ci/copy-windows-runtime.sh scripts/ci/windows-package-controller-nsis.sh
	SECONDS=0
	BUILD_DIR=build-windows scripts/ci/windows-package-controller-nsis.sh
	stamp "package done (${SECONDS}s)"
}

case "${phase}" in
	probe) run_probe ;;
	setup) run_setup; run_probe ;;
	compile) run_compile ;;
	package) run_package ;;
	all)
		run_setup
		run_probe
		run_compile
		run_package
		;;
	*)
		echo "unknown ARGUS_CONTROLLER_BUILD_PHASE=${phase}" >&2
		exit 1
		;;
esac