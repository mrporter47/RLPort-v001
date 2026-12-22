#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Experimental app ABI recovery. The Linux engine is not replaced.
set -euo pipefail
workspace="$(cd "$(dirname "$0")/../.." && pwd)"
export ROOT="$workspace/madeira-linux"
export JOBS="${JOBS:-3}"
cd "$ROOT"
test "$(git rev-parse HEAD)" = ade4a2ab3a6f6caa4a3a563815a3f1bc5d7213c7
test "$(uname -m)" = x86_64
app="$ROOT/app/Madeira"
support=(libgnutls.a libhogweed.a libnettle.a libgmp.a libavformat.a libavcodec.a libswresample.a libavutil.a libmadeira_rppairing.a)
wine=(libwineserver.a libntdll_unix.a libwin32u_unix.a)
verify_archives() {
    for lib in "$@"; do
        test -s "$lib"
        test "$(xcrun lipo -archs "$lib")" = arm64
        echo "Verified ARM64: $lib"
    done
}
verify_group() {
    for name in "$@"; do verify_archives "$app/$name"; done
}
case "$1" in
prepare)
    for binary in "$workspace/linux-core/ObeliskCore.framework/ObeliskCore" "$workspace/linux-dxmt/DXMTNative.framework/DXMTNative"; do
        verify_archives "$binary"
        xcrun vtool -show-build "$binary" | grep -E 'platform IOS$'
    done
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    awk 'NF {print $1}' integration/ObeliskCore/exports.txt | LC_ALL=C sort > "$tmp/expected"
    xcrun nm -gjU "$workspace/linux-core/ObeliskCore.framework/ObeliskCore" | LC_ALL=C sort > "$tmp/actual"
    diff -u "$tmp/expected" "$tmp/actual"
    # Unavailable gitlinks are intentionally NOT treated as exact equivalents.
    python3 - "$workspace/rlport/upstream-lock.json" <<'PY'
import json, pathlib, subprocess, sys
lock=json.load(open(sys.argv[1]))
for name in ("FEX","wine","dxmt","madeira-dock"):
    metadata=lock["submodules"][name]
    assert metadata["repository"] == f"https://github.com/willfaust/{name}.git"
    path=pathlib.Path(name)
    path.mkdir(exist_ok=True)
    if any(path.iterdir()):
        raise SystemExit(f"Unexpected pre-existing files in {path}")
    subprocess.run(["git","init",str(path)],check=True)
    subprocess.run(["git","-C",str(path),"remote","add","origin",metadata["repository"]],check=True)
    subprocess.run(["git","-C",str(path),"fetch","--depth","1","origin",metadata["commit"]],check=True)
    subprocess.run(["git","-C",str(path),"checkout","--detach","FETCH_HEAD"],check=True)
    assert subprocess.check_output(["git","-C",str(path),"rev-parse","HEAD"],text=True).strip()==metadata["commit"]
    subprocess.run(["git","-C",str(path),"submodule","update","--init","--recursive","--depth","1"],check=True)
    print("Candidate source",name,metadata["commit"],flush=True)
PY
    mkdir -p "$ROOT/toolchains"
    cp -R "$workspace/madeira/FEX/build-ios" "$ROOT/FEX/"
    cp -R "$workspace/madeira/toolchains/llvm-ios-build" "$ROOT/toolchains/"
    mkdir -p "$ROOT/toolchains/llvm-project/llvm"
    cp -R "$workspace/madeira/toolchains/llvm-project/llvm/include" "$ROOT/toolchains/llvm-project/llvm/"
    verify_archives \
      FEX/build-ios/FEXCore/Source/libFEXCore.a \
      FEX/build-ios/FEXCore/Source/libFEXCore_Base.a \
      FEX/build-ios/FEXCore/Source/libJemallocLibs.a \
      FEX/build-ios/External/fmt/libfmt.a \
      FEX/build-ios/External/cephes/libcephes_128bit.a \
      FEX/build-ios/External/xxhash/cmake_unofficial/libxxhash.a \
      FEX/build-ios/External/SoftFloat-3e/libsoftfloat_3e.a \
      toolchains/llvm-ios-build/lib/libLLVM*.a
    test -s toolchains/llvm-ios-build/.madeira-cache.sha256
    (cd toolchains/llvm-ios-build && shasum -a 256 -c .madeira-cache.sha256)
    ;;
support)
    for name in "${support[@]}"; do rm -f "$app/$name"; done
    bash build/rppairing-ios/build.sh
    bash tools/build/build-freetype-ios.sh
    bash build/gnutls-ios/build.sh
    bash tools/build/sync-gnutls-libs.sh
    bash build/ffmpeg/build.sh
    ;;
verify-support) verify_archives build/freetype-ios/build/libfreetype.a; verify_group "${support[@]}";;
wine)
    for name in "${wine[@]}"; do rm -f "$app/$name"; done
    bash tools/build/setup-llvm-mingw.sh
    bash tools/build/build-wine.sh
    bash build/wineserver/build.sh
    bash build/ntdll-unix/build.sh
    bash build/win32u-unix/build.sh
    ;;
verify-wine) verify_group "${wine[@]}";;
legacydxmt)
    rm -f "$app/libdxmt_combined.a"
    xcodebuild -downloadComponent MetalToolchain
    bash tools/build/build-shader-headers.sh
    bash tools/build/build-dxmt-ios.sh
    ;;
verify-legacydxmt) verify_group libdxmt_combined.a;;
link)
    verify_group "${support[@]}" "${wine[@]}" libdxmt_combined.a
    python3 "$workspace/rlport/tools/overlay-linux.py" "$ROOT"
    bash build/stage-licenses.sh
    # Genuine upstream app link test only; no unverified package is distributed.
    xcodebuild -project app/Madeira.xcodeproj -scheme Madeira \
      -configuration Debug -sdk iphoneos -destination 'generic/platform=iOS' \
      -derivedDataPath app/DerivedData ARCHS=arm64 IPHONEOS_DEPLOYMENT_TARGET=18.0 \
      CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' build
    binary=app/DerivedData/Build/Products/Debug-iphoneos/Madeira.app/Madeira
    verify_archives "$binary"
    xcrun vtool -show-build "$binary" | grep -E 'platform IOS$'
    ;;
*) echo "Unknown native build step: $1" >&2; exit 2;;
esac
