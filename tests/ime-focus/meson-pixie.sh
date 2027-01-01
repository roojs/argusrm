#!/usr/bin/env bash
# Meson wrapper: compile this app against the Argus Pixie sysroot.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARGUS_ROOT="$(cd "$HERE/../.." && pwd)"
REAL_MESON="${PIXIEWOOD_REAL_MESON:?PIXIEWOOD_REAL_MESON must be set}"
PIXIE="${PIXIEWOOD_PIXIE:-$ARGUS_ROOT/.pixiewood/pixie}"
CROSS="$PIXIE/share/pixiewood/pixie.cross"

if [ ! -f "$CROSS" ]; then
	echo "Pixie cross file missing: $CROSS" >&2
	exit 1
fi

if [ "${1:-}" = setup ] || [ "${1:-}" = configure ]; then
	shift
	exec "$REAL_MESON" setup --cross-file "$CROSS" "$@"
fi

exec "$REAL_MESON" "$@"
