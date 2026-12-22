#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Prepare the pinned app with existing, verified Linux engine products.
# This script does not download or package the full Voile runtime, Microsoft
# redistributables, Epic credentials or game files.
set -euo pipefail
if [[ $# != 4 ]]; then
  echo "Usage: $0 MADEIRA_LINUX CORE_FRAMEWORK DXMT_FRAMEWORK DIAGNOSTIC_GUEST_SOURCE" >&2
  exit 2
fi
here="$(cd "$(dirname "$0")/.." && pwd)"
root="$(cd "$1" && pwd)"
core="$(cd "$2" && pwd)"
dxmt="$(cd "$3" && pwd)"
guest="$(cd "$4" && pwd)"
test "$(git -C "$root" rev-parse HEAD)" = ade4a2ab3a6f6caa4a3a563815a3f1bc5d7213c7
test -f "$guest/PROVENANCE.txt"
for framework in "$core/ObeliskCore" "$dxmt/DXMTNative"; do
  test -s "$framework"
  test "$(xcrun lipo -archs "$framework")" = arm64
  xcrun vtool -show-build "$framework" | grep -E 'platform IOS$'
done
plutil -lint "$core/Info.plist" "$dxmt/Info.plist"
# Verify exact exported core ABI before modifying identity or staging.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
awk 'NF {print $1}' "$root/integration/ObeliskCore/exports.txt" | LC_ALL=C sort > "$tmp/expected"
xcrun nm -gjU "$core/ObeliskCore" | LC_ALL=C sort > "$tmp/actual"
test -s "$tmp/expected"
diff -u "$tmp/expected" "$tmp/actual"
python3 "$here/tools/overlay-linux.py" "$root"
python3 "$root/tools/obelisk/stage-guest.py" --source "$guest"
test -s "$root/app/Madeira/obelisk-guestfiles/runtime-id.txt"
test -f "$root/app/Madeira/obelisk-guestfiles/wine/bin/wine"
# Xcode's real upstream bundle phase consumes these build settings.
# Print shell-safe assignments for use in a subsequent explicit build.
printf 'MADEIRA_OBELISK_CORE_FRAMEWORK=%q\n' "$core"
printf 'MADEIRA_OBELISK_DXMT_FRAMEWORK=%q\n' "$dxmt"
printf 'MADEIRA_OBELISK_GUESTFILES=%q\n' "$root/app/Madeira/obelisk-guestfiles"
# Do not create stubs to fool the linker. The app retains its upstream
# dependencies until a genuine Linux-only UI/link target is validated.
missing=0
for path in FEX/build-ios/FEXCore/Source/libFEXCore.a FEX/build-ios/FEXCore/Source/libFEXCore_Base.a FEX/build-ios/External/fmt/libfmt.a FEX/build-ios/External/cephes/libcephes_128bit.a app/Madeira/libwineserver.a app/Madeira/libntdll_unix.a app/Madeira/libwin32u_unix.a app/Madeira/libdxmt_combined.a app/Madeira/libmadeira_rppairing.a; do
  if [[ ! -s "$root/$path" ]]; then
    echo "Missing linked app dependency: $path" >&2
    missing=1
  fi
done
if (( missing )); then
  echo "Framework/guest staging prepared, but the app link is not ready." >&2
  exit 3
fi
echo "Initial native link input check passed; Xcode build and IPA validation are still required."
