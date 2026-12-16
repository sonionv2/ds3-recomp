#!/usr/bin/env bash
# Checks out the Rebuild Tool (Bloodborne-android-rebuild-tool) at its pin (upstream/PINS.txt) into <dir> and applies patches/rebuild-tool
# in file-name order. Usage: tools/ci/prepare_tool.sh <dir>
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
dir=${1:?usage: prepare_tool.sh <dir>}
pin=$(awk '$1 == "ducvd89/Bloodborne-android-rebuild-tool" {print $2}' "$here/upstream/PINS.txt")
if [[ ! -d $dir/.git ]]; then
  git init -q "$dir"
  git -C "$dir" remote add origin https://github.com/ducvd89/Bloodborne-android-rebuild-tool.git
fi
git -C "$dir" fetch -q --depth 1 origin "$pin"
git -C "$dir" -c advice.detachedHead=false checkout -q -f FETCH_HEAD
git -C "$dir" clean -fdq -e .local-deps -e out
for p in "$here"/patches/rebuild-tool/*.patch; do
  git -C "$dir" apply "$p" || { echo "::error::$(basename "$p") does not apply" >&2; exit 1; }
  echo "applied $(basename "$p")"
done
