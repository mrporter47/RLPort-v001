#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Build only the iOS rendering and core archives. No game or guest files.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(cd "$root/.." && pwd)"
fork="$work/madeira-linux"
render="$work/linux-render"
ios="$fork/obelisk/obelisk-ios/ios"
jobs="${JOBS:-3}"
prefix="$render/prefix-ios"
npt="$render/neptune-ios"
export PKG_CONFIG_PATH=""
export PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig"
export PATH="$work/render-venv/bin:$PATH"
inputs=(
  "$prefix/lib/libepoxy.a"
  "$npt/src/libvirglrenderer.a"
  "$npt/src/libvirgl.a"
  "$npt/src/gallium/libgallium.a"
  "$npt/src/mesa/libmesa.a"
  "$npt/vtest/libvtest.a"
  "$npt/vtest/virgl_test_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o"
)
verify_render() {
  for f in "${inputs[@]}"; do
    test -s "$f"
    test "$(xcrun lipo -archs "$f")" = arm64
  done
  xcrun vtool -show-build "${inputs[6]}" | grep -E 'platform IOS$'
}
case "${1:-}" in
  render)
    test "$(git -C "$work/neptune" rev-parse HEAD)" = 265be8af17861c31f0f121f660d429a47fd3adce
    test "$(git -C "$work/libepoxy" rev-parse HEAD)" = c84bc9459357a40e46e2fec0408d04fbdde2c973
    git -C "$work/neptune" apply --check "$fork/obelisk/patches/neptune-embedded.patch"
    git -C "$work/neptune" apply "$fork/obelisk/patches/neptune-embedded.patch"
    mkdir -p "$render"
    # Neptune expects Meson's darwin platform, but clang must target the iOS device.
    cat > "$render/ios.cross" <<'CROSS'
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
c_args = ['-target', 'arm64-apple-ios17.4']
c_link_args = ['-target', 'arm64-apple-ios17.4']
cpp_args = ['-target', 'arm64-apple-ios17.4']
cpp_link_args = ['-target', 'arm64-apple-ios17.4']
objc_args = ['-target', 'arm64-apple-ios17.4']
objc_link_args = ['-target', 'arm64-apple-ios17.4']
CROSS
    python3 -m venv "$work/render-venv"
    python3="$work/render-venv/bin/python"
    "$python3" -m pip install meson==1.9.1 Mako==1.3.10 PyYAML==6.0.3
    "$python3" -c 'import yaml, mako'
    meson setup "$render/epoxy-ios" "$work/libepoxy" --cross-file "$render/ios.cross" --prefix "$prefix" --libdir lib --buildtype release --default-library static --wrap-mode nodownload -Dglx=no -Degl=no -Dx11=false -Dtests=false
    meson compile -C "$render/epoxy-ios" -j "$jobs"
    meson install -C "$render/epoxy-ios" --no-rebuild
    meson setup "$npt" "$work/neptune/virglrenderer" --cross-file "$render/ios.cross" --prefix "$prefix" --libdir lib --buildtype release --default-library static --wrap-mode nodownload -Dplatforms=[] -Dneptune=true -Dvenus=false -Dvtest=true -Drender-server-mode=thread -Drender-server-worker=thread -Dtests=false
    # Build the same static libraries and generated object used by upstream CMake.
    ninja -C "$npt" -j "$jobs" src/libvirglrenderer.a src/libvirgl.a src/gallium/libgallium.a src/mesa/libmesa.a vtest/libvtest.a 'vtest/virgl_test_server.p/meson-generated_.._.._src_gallium_u_format_table.c.o'
    verify_render
    ;;
  verify-render) verify_render ;;
  core)
    verify_render
    for part in fex lkd bridge; do bash "$root/tools/build-wine-linux.sh" "verify-$part"; done
    cmake -G Ninja -S "$fork/integration/ObeliskCore" -B "$work/linux-core" \
      -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_SYSTEM_PROCESSOR=arm64 \
      -DCMAKE_OSX_SYSROOT=iphoneos -DCMAKE_OSX_ARCHITECTURES=arm64 \
      -DCMAKE_OSX_DEPLOYMENT_TARGET=17.4 -DCMAKE_BUILD_TYPE=Release \
      "-DOBELISK_IOS_DIR=$ios" "-DOBELISK_BUILD_DIR=$work/linux-build" \
      "-DOBELISK_VOILE_DIR=$work/voile" "-DOBELISK_DISPLAY_DIR=$ios/ObeliskHello/App" \
      "-DOBELISK_RENDER_DIR=$render"
    cmake --build "$work/linux-core" --parallel "$jobs"
    ;;
  verify-core)
    binary="$work/linux-core/ObeliskCore.framework/ObeliskCore"
    test -s "$binary"
    test "$(xcrun lipo -archs "$binary")" = arm64
    xcrun vtool -show-build "$binary" | grep -E 'platform IOS$'
    diff -u <(LC_ALL=C sort "$fork/integration/ObeliskCore/exports.txt") <(xcrun nm -gjU "$binary" | LC_ALL=C sort)
    ;;
  *) echo "Usage: $0 render|verify-render|core|verify-core" >&2; exit 2 ;;
esac
