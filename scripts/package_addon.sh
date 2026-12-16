#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
api_version="$(tr -d '[:space:]' < "$repo_root/API_VERSION")"
output_path="${1:-$repo_root/dist/advanced-interaction-system-${api_version}.zip}"
output_dir="$(dirname "$output_path")"
mkdir -p "$output_dir"
output_abs="$(cd "$output_dir" && pwd)/$(basename "$output_path")"
stage_dir="$(mktemp -d)"
trap 'rm -rf "$stage_dir"' EXIT

if ! command -v zip >/dev/null 2>&1; then
	printf 'zip is required to package the addon\n' >&2
	exit 1
fi

mkdir -p "$stage_dir/addons"
cp -a "$repo_root/addons/advanced_interaction_system" "$stage_dir/addons/"
find "$stage_dir/addons/advanced_interaction_system" -type f -name '.gitkeep' -delete
(cd "$stage_dir" && zip -qr "$output_abs" addons/advanced_interaction_system)
printf 'Packaged API %s: %s\n' "$api_version" "$output_abs"
