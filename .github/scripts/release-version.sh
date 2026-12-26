#!/usr/bin/env bash
set -euo pipefail

GRADLE_FILE="${GRADLE_FILE:-app/build.gradle.kts}"

upstream_version() {
    local version
    version=$(sed -nE 's/^[[:space:]]*versionCode[[:space:]]*=[[:space:]]*([0-9]+).*$/\1/p' "$GRADLE_FILE" | head -n 1)
    if [[ ! "$version" =~ ^[0-9]+$ ]]; then
        echo "Unable to determine upstream versionCode from $GRADLE_FILE" >&2
        exit 1
    fi
    printf '%s\n' "$version"
}

mod_version() {
    local version
    version=$(sed -nE 's/^[[:space:]]*val modVersion[[:space:]]*=[[:space:]]*([0-9]+).*$/\1/p' "$GRADLE_FILE" | head -n 1)
    if [[ ! "$version" =~ ^[0-9]+$ ]]; then
        echo "Unable to determine modVersion from $GRADLE_FILE" >&2
        exit 1
    fi
    printf '%s\n' "$version"
}

set_mod_version() {
    local new_version=$1
    if [[ ! "$new_version" =~ ^[0-9]+$ ]] || [ "$new_version" -lt 1 ] || [ "$new_version" -gt 99 ]; then
        echo "Invalid modVersion: $new_version (expected 1-99)" >&2
        exit 1
    fi
    if [ "$(grep -cE '^[[:space:]]*val modVersion[[:space:]]*=' "$GRADLE_FILE")" -ne 1 ]; then
        echo "Expected exactly one modVersion declaration in $GRADLE_FILE" >&2
        exit 1
    fi
    sed -i -E "s/^([[:space:]]*val modVersion[[:space:]]*=[[:space:]]*)[0-9]+/\1${new_version}/" "$GRADLE_FILE"
    if [ "$(mod_version)" != "$new_version" ]; then
        echo "Failed to update modVersion in $GRADLE_FILE" >&2
        exit 1
    fi
}

latest_tag_for_upstream() {
    local upstream=$1
    git tag -l "v${upstream}-it.*" \
        | sed -nE "s/^v${upstream}-it\.([0-9]+)$/\1/p" \
        | sort -n \
        | tail -n 1
}

next_mod_version() {
    local upstream=$1 latest next
    latest=$(latest_tag_for_upstream "$upstream")
    next=$(( ${latest:-0} + 1 ))
    if [ "$next" -gt 99 ]; then
        echo "modVersion would exceed 99 for upstream version $upstream" >&2
        exit 1
    fi
    printf '%s\n' "$next"
}

expected_tag() {
    printf 'v%s-it.%s\n' "$(upstream_version)" "$(mod_version)"
}

case "${1:-}" in
    upstream-version)
        upstream_version
        ;;
    mod-version)
        mod_version
        ;;
    set-mod-version)
        set_mod_version "${2:?missing modVersion}"
        ;;
    latest-tag-for-upstream)
        latest_tag_for_upstream "${2:?missing upstream version}"
        ;;
    next-mod-version)
        next_mod_version "${2:?missing upstream version}"
        ;;
    expected-tag)
        expected_tag
        ;;
    *)
        echo "Usage: $0 {upstream-version|mod-version|set-mod-version <n>|latest-tag-for-upstream <upstream>|next-mod-version <upstream>|expected-tag}" >&2
        exit 2
        ;;
esac
