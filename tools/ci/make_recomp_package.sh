#!/usr/bin/env bash
# The app's Rebuild Tool package, as tools/wsl/make_ds3_recomp_package.sh makes it, for CI: the Android build of the patched tool
# (arm64/package-android.sh's out/dist/bb-recomp-android-aarch64.tar.xz) with DS3's catalogs, extra entries and dispatch guards, and the
# other builds of data/builds (01.03 = game 1.15). No PGO profiles: they are not in this repository (a phone build then has none).
# Usage: tools/ci/make_recomp_package.sh <bb-recomp-android-aarch64.tar.xz> <output folder>
# Output: <output folder>/ds3-recomp-android-aarch64.tar.xz (+ .sha256)
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")/../.." && pwd)
src=${1:?usage: make_recomp_package.sh <tool tarball> <out>}; out=${2:?}
D=$here/data
st=$(mktemp -d); trap 'rm -rf "$st"' EXIT
tar -xJf "$src" -C "$st"
pkg=$st/android
[[ -x $pkg/libbbrecomp.so ]] || { echo "no android/libbbrecomp.so in $src" >&2; exit 1; }
rm -rf "$pkg/variants" "$pkg/manifest"; mkdir -p "$pkg/variants" "$pkg/ds3"
cp "$D"/ds3_patches/*.txt "$pkg/variants/"
cp "$D/ds3_patches_pending/hooks-ds3-fe.txt" "$D/ds3_patches_pending/ds3-aspect.txt" "$D/ds3_patches_pending/hooks-ds3-cloth.txt" "$pkg/variants/"
cat=$(python3 "$here/tools/ci/catalog_hash.py" "$pkg/variants")
[[ $cat == "${CATALOG_EXPECT:-f00297dedaabdb0a}" ]] || { echo "catalog hash $cat, expected ${CATALOG_EXPECT:-f00297dedaabdb0a}" >&2; exit 1; }
echo "$cat" > "$pkg/variants/CATALOG_HASH"
cp "$D/ds3_extra_entries.txt" "$pkg/ds3/extra_entries.txt"
cp "$D/dispatch_guards_v1.tsv" "$pkg/ds3/dispatch_guards.tsv"
builds=""
for bd in "$D"/builds/*/; do
  [[ -s $bd/IMAGE_SHA256 && -s $bd/runtime.map ]] || continue
  sha=$(tr -d '\r\n ' < "$bd/IMAGE_SHA256"); b="$pkg/builds/$sha"
  mkdir -p "$b/variants" "$b/ds3"
  cp "$bd"/variants/*.txt "$b/variants/"
  { python3 "$here/tools/ci/catalog_hash.py" "$b/variants"; } > "$b/variants/CATALOG_HASH"
  cp "$bd/extra_entries.txt" "$b/ds3/extra_entries.txt"; cp "$bd/dispatch_guards.tsv" "$b/ds3/dispatch_guards.tsv"
  cp "$bd/runtime.map" "$b/runtime.map"
  builds="$builds $(basename "$bd"):$(head -c 12 "$b/variants/CATALOG_HASH")"
  echo "build $(basename "$bd"): image $sha, catalog $(cat "$b/variants/CATALOG_HASH")"
done
printf 'ds3 catalog %s profile none guards %s entries %s\n' "$cat" "$(sha256sum "$D/dispatch_guards_v1.tsv" | cut -c1-12)" \
  "$(sha256sum "$D/ds3_extra_entries.txt" | cut -c1-12)" >> "$pkg/VERSION"
[[ -z $builds ]] || printf 'ds3 builds%s\n' "$builds" >> "$pkg/VERSION"
mkdir -p "$out"
tar -C "$st" -cJf "$out/ds3-recomp-android-aarch64.tar.xz" android
(cd "$out" && sha256sum ds3-recomp-android-aarch64.tar.xz | tee ds3-recomp-android-aarch64.tar.xz.sha256)
cat "$pkg/VERSION"
