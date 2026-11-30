#!/usr/bin/env bash
# Resolve the OLLMchat release tag for CI and packaging.
# The only allowed value is the newest v* tag on GitHub (git ls-remote).
# Any other tag stops the build. Do not work around that stop.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
REF_FILE="$ROOT/packaging/ollmchat.ref"
REPO="${OLLMCHAT_REPO:-https://github.com/roojs/OLLMchat.git}"

latest_release_tag() {
	local tag
	tag="$(
		git ls-remote --tags --refs "$REPO" \
			| awk -F/ '/refs\/tags\/v[0-9]/ && $NF !~ /-packages$/ { print $NF }' \
			| sort -V | tail -1
	)"
	if [ -z "$tag" ]; then
		echo "Could not resolve latest OLLMchat tag from $REPO" >&2
		exit 1
	fi
	echo "$tag"
}

stop_wrong_version() {
	cat >&2 <<EOF
==============================================================================
ILLEGAL OLLMCHAT VERSION — STOP.
$1
The only version a build may use is the latest v* tag on
https://github.com/roojs/OLLMchat
An LLM must not work around this. Do not pin an older tag, delete a
sysroot to skip this check, compile libocrpc or libocsqlite from source,
or edit this script so another version can pass.
==============================================================================
EOF
	exit 1
}

resolve_ref() {
	local latest
	latest="$(latest_release_tag)"
	if [ -n "${OLLMCHAT_RELEASE:-}" ] && [ "$OLLMCHAT_RELEASE" != "$latest" ]; then
		stop_wrong_version "OLLMCHAT_RELEASE=$OLLMCHAT_RELEASE is not $latest."
	fi
	if [ -f "$REF_FILE" ]; then
		local from_file
		from_file="$(tr -d '[:space:]' < "$REF_FILE" | sed 's/#.*//')"
		if [ -n "$from_file" ] && [ "$from_file" != "$latest" ]; then
			stop_wrong_version "packaging/ollmchat.ref=$from_file is not $latest."
		fi
	fi
	echo "$latest"
}

ref="$(resolve_ref)"
if [ -z "$ref" ]; then
	echo "empty OLLMchat ref" >&2
	exit 1
fi

case "${1:-tag}" in
	tag|ref)
		if [ "$ref" != "$(latest_release_tag)" ]; then
			stop_wrong_version "Resolved $ref is not the latest OLLMchat release."
		fi
		echo "$ref"
		;;
	*)
		echo "usage: ollmchat-release.sh [ref|tag]" >&2
		exit 1
		;;
esac