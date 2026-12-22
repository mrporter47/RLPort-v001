#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Experimental source build of the Wine Linux core's dependencies; not an IPA.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(cd "$root/.." && pwd)"
fork="$work/madeira-linux"
voile="$work/voile"
build="$work/linux-build"
hello="$fork/obelisk/obelisk-ios/ios/ObeliskHello"
patches="$fork/obelisk/patches/2026-12-05"
jobs="${JOBS:-3}"
ios=(-DCMAKE_SYSTEM_NAME=iOS -DCMAKE_SYSTEM_PROCESSOR=arm64
     -DCMAKE_OSX_SYSROOT=iphoneos -DCMAKE_OSX_ARCHITECTURES=arm64
     -DCMAKE_OSX_DEPLOYMENT_TARGET=17.4 -DCMAKE_BUILD_TYPE=Release)
pin() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))[sys.argv[2]]["commit"])' "$root/wine-linux-lock.json" "$1"; }
archive() { test -s "$1"; test "$(xcrun lipo -archs "$1")" = arm64; }
verify_fex() {
  for path in FEXCore/Source/libFEXCore.a FEXCore/Source/libFEXCore_Base.a FEXCore/Source/libJemallocDummy.a External/fmt/libfmt.a External/xxhash/cmake_unofficial/libxxhash.a External/cephes/libcephes_128bit.a External/SoftFloat-3e/libsoftfloat_3e.a; do
    archive "$build/fex-ios/$path"
  done
}
case "${1:-}" in
  prepare)
    test "$(git -C "$fork" rev-parse HEAD)" = "$(pin madeira_linux)"
    test "$(git -C "$voile" rev-parse HEAD)" = "$(pin voile_lkd)"
    git -C "$voile" submodule update --init fex
    test "$(git -C "$voile/fex" rev-parse HEAD)" = "$(pin fex_linux)"
    git -C "$voile/fex" submodule update --init External/{fmt,range-v3,unordered_dense,xxhash,tracy,rpmalloc}
    bash "$patches/apply-2a17283.sh" "$voile"
    test -d "$hello/compat"
    test -f "$hello/engine/CMakeLists.txt"
    test -f "$fork/integration/ObeliskCore/CMakeLists.txt"
    ;;
  fex)
    mkdir -p "$build"
    cmake -G Ninja -S "$voile/fex" -B "$build/fex-ios" "${ios[@]}" \
      -DCMAKE_CXX_FLAGS=-DLKD_MONO_PROCESS=1 -DLKD_MONO_PROCESS:BOOL=ON \
      -DTUNE_CPU=none -DENABLE_LTO=OFF -DENABLE_FEX_ALLOCATOR=OFF \
      -DENABLE_JEMALLOC_GLIBC_ALLOC=OFF -DBUILD_TESTING=OFF -DBUILD_THUNKS=OFF \
      -DBUILD_FEXCONFIG=OFF -DENABLE_CCACHE=OFF -DENABLE_GDB_SYMBOLS=OFF \
      -DENABLE_OFFLINE_TELEMETRY=OFF -DOVERRIDE_VERSION=FEX-2a17283-ios \
      "-DOVERRIDE_HASH=$(pin fex_linux)"
    cmake --build "$build/fex-ios" --parallel "$jobs" --target FEXCore FEXCore_Base JemallocDummy fmt xxhash cephes_128bit softfloat_3e
    verify_fex
    ;;
  verify-fex) verify_fex ;;
  lkd)
    cmake -G Ninja -S "$voile/lkd" -B "$build/lkd-ios" "${ios[@]}" \
      -DLKD_MONO_PROCESS=ON "-DCMAKE_C_FLAGS=-I$hello/compat"
    cmake --build "$build/lkd-ios" --parallel "$jobs" --target lkd
    archive "$build/lkd-ios/lib/liblkd.a"
    ;;
  verify-lkd) archive "$build/lkd-ios/lib/liblkd.a" ;;
  bridge)
    verify_fex
    archive "$build/lkd-ios/lib/liblkd.a"
    cmake -G Ninja -S "$hello/engine" -B "$build/fexdarwin-ios" "${ios[@]}" \
      "-DVOILE_DIR=$voile" "-DFEX_BUILD_DIR=$build/fex-ios"
    cmake --build "$build/fexdarwin-ios" --parallel "$jobs"
    archive "$build/fexdarwin-ios/libfexdarwin_ios.a"
    ;;
  verify-bridge) archive "$build/fexdarwin-ios/libfexdarwin_ios.a" ;;
  *) echo "Use prepare, fex, lkd, bridge or verify-*." >&2; exit 2 ;;
esac
