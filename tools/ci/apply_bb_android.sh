#!/usr/bin/env bash
# Turns a checkout of Bloodborne-Android at its pin (upstream/PINS.txt) into the v0.4 tree: build_bb_android.sh's edits (no taskset, a
# debuggable app, the activity over the lock screen), then every patch of tools/ci/v04_patches.txt in its order. Fails on the first patch
# that does not apply. Usage: tools/ci/apply_bb_android.sh <bloodborne-android tree>
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
tree=${1:?usage: apply_bb_android.sh <tree>}
cd "$tree"
sed -i 's/taskset -c 2-23 nice -n 19/nice -n 19/' tools/android/build_bionic.sh tools/android/build_bloodframe.sh \
  tools/android/build_prepare.sh tools/android/build_pkg_tool.sh tools/android/build_bionic_deps.sh tools/android/build_turnip_android.sh
grep -q 'android:debuggable' tools/android/frontend/AndroidManifest.xml ||
  sed -i 's/<application /<application android:debuggable="true" /' tools/android/frontend/AndroidManifest.xml
grep -q 'android:showWhenLocked' tools/android/frontend/AndroidManifest.xml ||
  sed -i 's|<activity android:name="com.ducvd89.bloodborne.MainActivity" |<activity android:name="com.ducvd89.bloodborne.MainActivity" android:showWhenLocked="true" android:turnScreenOn="true" |' tools/android/frontend/AndroidManifest.xml
n=0
while read -r p; do
  [[ -z $p || $p == \#* ]] && continue
  git apply "$here/patches/bb-android/$p" || { echo "::error::$p does not apply" >&2; exit 1; }
  n=$((n + 1))
done < "$here/tools/ci/v04_patches.txt"
echo "applied $n patches"
