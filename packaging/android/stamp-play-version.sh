#!/usr/bin/env bash
# Rewrite pixiewood-argus.xml version from CHANGELOG.md before Pixiewood generate.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
manifest="${ROOT}/packaging/android/pixiewood-argus.xml"
version="$(bash "${ROOT}/scripts/release/changelog.sh" packaging-version)"

if [[ ! "${version}" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
	echo "error: changelog version ${version} is not MAJOR.MINOR.PATCH" >&2
	exit 1
fi

major="${BASH_REMATCH[1]}"
minor="${BASH_REMATCH[2]}"
patch="${BASH_REMATCH[3]}"
if (( major > 4095 || minor > 1023 || patch > 1023 )); then
	echo "error: ${version} does not fit sem121010 (major 12 bits, minor 10, patch 10)" >&2
	exit 1
fi

today="$(date -u +%Y-%m-%d)"
python3 - "${manifest}" "${version}" "${today}" <<'PY'
import re
import sys

path, version, today = sys.argv[1:]
with open(path, encoding="utf-8") as fh:
    text = fh.read()
start = text.find("<meta:release ")
end = text.find("/>", start)
if start < 0 or end < 0:
    sys.exit("meta:release element missing")
element = text[start:end]
element = re.sub(r'version="[^"]*"', f'version="{version}"', element, count=1)
element = re.sub(r'date="[^"]*"', f'date="{today}"', element, count=1)
if f'version="{version}"' not in element or f'date="{today}"' not in element:
    sys.exit("failed to stamp meta:release")
with open(path, "w", encoding="utf-8") as fh:
    fh.write(text[:start] + element + text[end:])
PY

code=$(( (major << 20) | (minor << 10) | patch ))
echo "Android versionName ${version} versionCode ${code}"
