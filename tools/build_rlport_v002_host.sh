#!/bin/bash
# Compile the iOS host only, using matching prebuilt archives. No dependency build or signing.
set -euo pipefail
test "$#" = 2 || { echo "usage: $0 patched-upstream-checkout output-xcarchive"; exit 2; }
ROOT="$(cd "$1" && pwd)"
OUT="$(python3 -c 'import os,sys;print(os.path.abspath(sys.argv[1]))' "$2")"
SELF="$(cd "$(dirname "$0")" && pwd)"
test ! -e "$OUT"
test "$(git -C "$ROOT" rev-parse HEAD)" = 14952bb1a83d10d1e9853070aa4fe62d3d8b24e3
python3 "$SELF/../rlport-v002/test_source.py" "$ROOT"
test "$(uname -s)" = Darwin
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-version
cd "$ROOT"
missing=()
for f in libgmp libgnutls libhogweed libnettle libntdll_unix libwin32u_unix libwineserver libdxmt_combined libmadeira_rppairing libavformat libavcodec libswresample libavutil; do
  [[ -s "app/Madeira/$f.a" ]] || missing+=("app/Madeira/$f.a")
done
for f in FEXCore/Source/libFEXCore.a FEXCore/Source/libFEXCore_Base.a FEXCore/Source/libJemallocLibs.a External/cephes/libcephes_128bit.a External/fmt/libfmt.a External/SoftFloat-3e/libsoftfloat_3e.a External/xxhash/cmake_unofficial/libxxhash.a; do
  [[ -s "FEX/build-ios/$f" ]] || missing+=("FEX/build-ios/$f")
done
if ((${#missing[@]})); then printf 'Missing matching archives: %s\n' "${missing[@]}"; exit 3; fi
# Presence alone does not establish ABI or provenance: caller must validate
# that these are built using the pinned source/submodules and upstream options.
bash build/stage-licenses.sh
python3 tools/stikjit-interface-compat.py app/Frameworks/StikJIT.xcframework
xcodebuild -project app/Madeira.xcodeproj -scheme Madeira -sdk iphoneos -configuration Debug   CODE_SIGNING_ALLOWED=NO archive -archivePath "$OUT"
test -f "$OUT/Products/Applications/Madeira.app/Madeira"
