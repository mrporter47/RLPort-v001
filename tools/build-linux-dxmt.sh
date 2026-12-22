#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Native DXMT for the Linux Wine/Neptune renderer; no game or proprietary runtime.
set -euo pipefail
work="$(pwd)"
src="$work/dxmt-native"
fork="$work/madeira-linux"
llvm="$work/madeira/toolchains/llvm-ios-build"
llvm_src="$work/madeira/toolchains/llvm-project/llvm/include"
out="$work/linux-dxmt"
frame="$out/DXMTNative.framework"
export PATH="$work/dxmt-venv/bin:$PATH"
verify() {
  local binary="$frame/DXMTNative"
  test -s "$binary"
  test "$(xcrun lipo -archs "$binary")" = arm64
  xcrun vtool -show-build "$binary" | grep -E 'platform IOS$'
  xcrun otool -D "$binary" | grep -Fx '@rpath/DXMTNative.framework/DXMTNative'
  plutil -lint "$frame/Info.plist"
  local temp
  temp="$(mktemp -d)"
  awk 'NF && $1 !~ /^#/ {print $1}' "$src/src/dxmt-native/dxmt_native.exports" | LC_ALL=C sort > "$temp/expected"
  xcrun nm -gjU "$binary" | awk 'NF {print $1}' | LC_ALL=C sort > "$temp/actual"
  test -s "$temp/expected"
  diff -u "$temp/expected" "$temp/actual"
  rm -rf "$temp"
  xcrun otool -L "$binary"
}
case "${1:-}" in
  build)
    test "$(git -C "$src" rev-parse HEAD)" = a69fd3e089b53b664111543e73e9b3ad3d99c045
    test "$(git -C "$fork" rev-parse HEAD)" = ade4a2ab3a6f6caa4a3a563815a3f1bc5d7213c7
    git -C "$src" submodule status --recursive | awk 'substr($0,1,1) != " " {bad=1} END{exit bad}'
    test -s "$llvm/.madeira-cache.sha256"
    (cd "$llvm" && shasum -a 256 -c .madeira-cache.sha256)
    grep -E '^#define LLVM_VERSION_MAJOR 15$' "$llvm/include/llvm/Config/llvm-config.h"
    test -s "$llvm_src/llvm/IR/Module.h"
    mkdir -p "$out/llvm/include"
    cp -R "$llvm_src/." "$out/llvm/include/"
    cp -R "$llvm/include/." "$out/llvm/include/"
    ln -s "$llvm/lib" "$out/llvm/lib"
    for lib in "$llvm"/lib/libLLVM*.a; do test "$(xcrun lipo -archs "$lib")" = arm64; done
    git -C "$src" apply --check "$fork/obelisk/patches/dxmt-ios-native.patch"
    git -C "$src" apply "$fork/obelisk/patches/dxmt-ios-native.patch"
    for patch in "$fork"/obelisk/patches/2026-12-04/dxmt/*.patch; do
      test -f "$patch"
      git -C "$src" apply --check "$patch"
      git -C "$src" apply "$patch"
    done
    # Same compiler/host convention as upstream obelisk/build/ios.cross.
    # Cached LLVM targets iOS 18, so keep the final deployment target at 18.
    cat > "$out/ios.cross" <<'CROSS'
[binaries]
c = ['xcrun', '--sdk', 'iphoneos', 'clang']
cpp = ['xcrun', '--sdk', 'iphoneos', 'clang++']
objc = ['xcrun', '--sdk', 'iphoneos', 'clang']
ar = ['xcrun', '--sdk', 'iphoneos', 'ar']
strip = ['xcrun', '--sdk', 'iphoneos', 'strip']
pkg-config = 'pkg-config'
[host_machine]
system = 'darwin'
cpu_family = 'aarch64'
cpu = 'arm64'
endian = 'little'
[properties]
needs_exe_wrapper = true
[built-in options]
c_args = ['-target', 'arm64-apple-ios18.0']
c_link_args = ['-target', 'arm64-apple-ios18.0']
cpp_args = ['-target', 'arm64-apple-ios18.0']
cpp_link_args = ['-target', 'arm64-apple-ios18.0', '-Wl,-headerpad_max_install_names']
objc_args = ['-target', 'arm64-apple-ios18.0']
objc_link_args = ['-target', 'arm64-apple-ios18.0']
CROSS
    if ! xcrun --sdk iphoneos -find metal; then
      xcodebuild -downloadComponent MetalToolchain
    fi
    xcrun --sdk iphoneos -find metal
    xcrun --sdk iphoneos -find metallib
    python3 -m venv "$work/dxmt-venv"
    "$work/dxmt-venv/bin/python" -m pip install meson==1.9.1
    hash -r
    export PKG_CONFIG_PATH=""
    export PKG_CONFIG_LIBDIR="$out/empty-pkgconfig"
    mkdir -p "$PKG_CONFIG_LIBDIR"
    # Meson treats a path within the build workspace as absolute and uses its
    # headers/libs; do not select a macOS Homebrew LLVM.
    meson setup "$out/build" "$src" --cross-file "$out/ios.cross" --buildtype release --wrap-mode nodownload "-Dnative_llvm_path=$out/llvm" -Denable_d3d12=false -Denable_tests=false -Denable_nvapi=false -Denable_nvngx=false
    ninja -C "$out/build" -j "${JOBS:-3}" src/dxmt-native/libdxmt-native.dylib
    mkdir -p "$frame"
    cp "$out/build/src/dxmt-native/libdxmt-native.dylib" "$frame/DXMTNative"
    xcrun install_name_tool -id '@rpath/DXMTNative.framework/DXMTNative' "$frame/DXMTNative"
    python3 - "$frame/Info.plist" <<'PY'
import plistlib, sys
with open(sys.argv[1], "wb") as f:
    plistlib.dump(dict(CFBundleExecutable="DXMTNative", CFBundleIdentifier="com.jvs.rlport.DXMTNative",
        CFBundleName="DXMTNative", CFBundlePackageType="FMWK", CFBundleInfoDictionaryVersion="6.0",
        CFBundleShortVersionString="0.0.1", CFBundleVersion="1",
        CFBundleSupportedPlatforms=["iPhoneOS"], MinimumOSVersion="18.0"), f)
PY
    verify
    ;;
  verify) verify ;;
  *) exit 2 ;;
esac
