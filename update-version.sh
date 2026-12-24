#!/usr/bin/env bash
# Updates package.nix to a BitChord Desktop Revived release and regenerates deps.json.
# Usage: update-version [version]   (defaults to the latest GitHub release)

set -euo pipefail

upstream_repo="Bntagaaa/BitChord-Desktop-Revived"

usage() {
  echo "Usage: update-version [version]"
  echo ""
  echo "  version   Optional. The release to update to (e.g., 1.11.0)."
  echo "            If omitted, the latest GitHub release is used."
  exit 1
}

latest_release_version() {
  curl -fsSL "https://api.github.com/repos/${upstream_repo}/releases/latest" \
    | jq -r '.tag_name' \
    | sed 's/^v//'
}

current_package_version() {
  grep -oP 'version = "\K[^"]+' package.nix
}

source_hash_for_version() {
  local version="$1"
  nix flake prefetch --json "github:${upstream_repo}/v${version}" | jq -r '.hash'
}

regenerate_gradle_dependencies() {
  local update_script
  update_script=$(nix build .#bitchord-desktop-revived.mitmCache.updateScript --no-link --print-out-paths)
  "$update_script"
}

# The deps update script writes deps.json relative to the working directory.
cd "$(git rev-parse --show-toplevel)"

target_version=""
case "${1:-}" in
  --help | -h) usage ;;
  "") target_version=$(latest_release_version) ;;
  *) target_version="${1#v}" ;;
esac

if [[ -z "$target_version" || "$target_version" == "null" ]]; then
  echo "Error: could not determine the version to update to."
  exit 1
fi

previous_version=$(current_package_version)
if [[ "$target_version" == "$previous_version" ]]; then
  echo "Already at version $target_version."
  exit 0
fi

echo "Updating $previous_version -> $target_version"

echo "Prefetching source..."
source_hash=$(source_hash_for_version "$target_version")
echo "  Hash: $source_hash"

sed -i \
  -e "s|version = \".*\";|version = \"$target_version\";|" \
  -e "s|hash = \"sha256-.*\";|hash = \"$source_hash\";|" \
  package.nix

echo "Regenerating deps.json (runs the Gradle build once)..."
regenerate_gradle_dependencies

echo "Updated to version $target_version"
