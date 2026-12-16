#!/usr/bin/env bash
# Checks out Bloodborne-Android at its pin (upstream/PINS.txt) into <dir> with the submodules the build needs, then makes the v0.4 tree
# (tools/ci/apply_bb_android.sh). Usage: tools/ci/prepare_bb_android.sh <dir>
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
dir=${1:?usage: prepare_bb_android.sh <dir>}
pin=$(awk '$1 == "ducvd89/Bloodborne-Android" {print $2}' "$here/upstream/PINS.txt")
if [[ ! -d $dir/.git ]]; then
  git init -q "$dir"
  git -C "$dir" remote add origin https://github.com/ducvd89/Bloodborne-Android.git
fi
git -C "$dir" fetch -q --depth 1 origin "$pin"
git -C "$dir" -c advice.detachedHead=false checkout -q -f FETCH_HEAD
git -C "$dir" clean -fdq -e .local-deps -e out
git -C "$dir" submodule update --init gpu/third_party/fsr-vulkan gpu/third_party/imgui third_party/LibAtrac9
bash "$here/tools/ci/apply_bb_android.sh" "$dir"
