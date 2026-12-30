# Building

This repository holds the complete set of changes as patch series against pinned upstream commits, plus the build scripts the project uses. It is a developer's setup, not yet a one-command build: the scripts assume the paths of the original build machine. A cleaner build guide will follow.

## What is where

| Path | What |
|---|---|
| `upstream/PINS.txt`, `upstream/clone_refs.sh` | The upstream repositories and the exact commits the patches apply to. |
| `patches/bb-android/` | The app, runtime and renderer changes, applied in file-name order to Bloodborne-Android at its pin. |
| `patches/rebuild-tool/` | The recompiler changes, applied in order to Bloodborne-android-rebuild-tool at its pin. |
| `data/` | DS3 inputs to the recompiler: extra function entries, the hot-code order, and the variant catalogs (small byte patches such as the render-resolution site, with no game code). |
| `tools/wsl/` | Build scripts, run in WSL2 Ubuntu 24.04. |

## Outline

1. On a Linux or WSL2 (Ubuntu 24.04) machine with the Android NDK and SDK, clone the upstream repositories at their pins (`upstream/clone_refs.sh`).
2. `tools/wsl/build_bb_android.sh` builds the base app and Turnip. `tools/wsl/bb_apk_rebuild.sh` applies the `patches/bb-android` series and builds the APK.
3. `tools/wsl/build_rebuild_tool_android.sh` builds the recompiler for Android, and `tools/wsl/make_ds3_recomp_package.sh` packs it with `data/` into the APK. With that, the app builds the game's native code on the phone from the player's own dump.
4. `tools/wsl/build_test_1229f.sh` is the script for the latest release build (v0.5.3) and shows the complete sequence; `tools/release/neutral_build_paths.sh` then takes the build machine's user name out of the APK and signs it. Game 1.15 (the 01.03 update) comes from `data/builds/cusa07439-0103/` (its address map, moved catalogs and guard list: offsets and hashes only, made by `tools/sig/`); its moved PGO profile is not in this repository (`make_ds3_recomp_package.sh` takes it from `out/pgo/` when present, else that build has none).
5. The release APK also carries shader recipes for the AYN Thor and the Galaxy S10 (`RECIPES`, patches 0500, 0501 and 0505): pipeline keys and masked shader inputs recorded from the game on those phones, with no shader code. It is made from the game's files, so it is not in this repository. Build with `RECIPES=` (empty) to leave it out; the app then compiles shaders as they are first needed, as before.

The scripts expect the project at `/mnt/c/Personal Project/DS3 Recomp` (also reachable as `/mnt/c/ds3`) and a work tree in `~/ds3w`. Override `PROJ`, `WORK` or `WT` where a script offers it, or edit the paths.

Never commit game files, recompiled output, translated shaders or caches.

## GitHub Actions (this fork)

`.github/workflows/build.yml` builds the fork on every push to `main` or `actions` (or by hand: Actions → Build → Run workflow; the APK job is .github/workflows/apk.yml, called from build.yml: early, next to a tool build, as ds3-recomp-apk-early, and after the release as ds3-recomp-apk):

- **APK** (artifact `ds3-recomp-apk`): Bloodborne-Android at its pin, `tools/ci/prepare_bb_android.sh` (build_bb_android.sh's edits + the
  v0.4 patch set in `tools/ci/v04_patches.txt`: every patch up to 0379 but 0340 and 0375, then build_play_1211k.sh's list), built as
  bb_apk_rebuild.sh does. Application ID `com.sonionv2.ds3` (label "DS3 fork"), so it installs next to the official app. No shader recipes
  (made from the game) and no game icon. Signing: secrets `DS3_KEYSTORE_BASE64`, `DS3_KEYSTORE_PASSWORD`, `DS3_KEY_ALIAS` (default
  `ds3-native`); versionCode stays 42.
- **Rebuild Tool** (only when the tool key changes: the pin, `patches/rebuild-tool`, `data/`, `tools/ci/`): Windows (artifact
  `ds3-recomp-rebuild-tool-windows`: `bb-recomp.exe` + `Build DS3 library.bat`, which builds the library on a PC the way the app does on
  the phone, keeps a cache in `output\.bbwork` and writes `output\logs\`) and Android (the app's package, `tools/ci/make_recomp_package.sh`;
  no PGO profiles). Both are published as the release `ds3-recomp-tool`, which the APK job bundles.
- Caches: LLVM for mingw and Android (the first run builds them: hours), the app's third-party libraries, header packages and a compiler
  cache (ccache), so later builds only compile what changed.
- `patches/rebuild-tool/0011-player-opt-level-and-cache.patch` (this fork): `-O0..-O3` and `--cache` for the PC front end.
