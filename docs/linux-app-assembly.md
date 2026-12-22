# Wine Linux app assembly — RLPort 0.0.1

## Verified prerequisites

- Engine source: User-8753102/madeira-linux, ade4a2ab3a6f6caa4a3a563815a3f1bc5d7213c7.
- ObeliskCore/Neptune/FEX Linux/LKD/fexdarwin: GitHub Actions run 50948530232 (success); caches retained.
- LLVM 15.0.7 ARM64 iOS: main run 50924568167, reuse through the original exact cache key.
- DXMTNative: separate linux-dxmt stage; run 50950130494 started. Its success is not assumed.

## App integration

Run tools/overlay-linux.py on the exact pinned app checkout. It changes the display
name, package identifier and marketing/build version only. The app executable,
URL schemes, Apple/Epic authentication and launch paths stay unchanged.
tools/prepare-linux-app.sh validates the iOS frameworks, stages a legally sourced
diagnostic guest directory using the upstream stage-guest tool, and exposes the
three real Xcode build settings consumed by tools/obelisk/bundle-core.sh. It fails
with missing linked libraries rather than providing placeholders.

The full Voile v26.3.0-26 runtime remains a device-side download per
runtime/linux-runtime.json, verified by upstream SHA-256.
Do not include game data, accounts, game prefixes, or Microsoft runtime binaries.

## Current clean-build blockers

The pinned Madeira Linux app's native submodules differ from the original
Madeira revision. GitHub's commit endpoint returned HTTP 422 (no commit found)
for all four of these gitlinks on 2026-12-21/22:

| Repository | Exact gitlink |
| --- | --- |
| willfaust/FEX | d1b97f342b129e7e6a79e692b1319def1ff0b3e6 |
| willfaust/wine | 3b033950a25ceac0a8ea110a5c5576c1f2115783 |
| willfaust/dxmt | ff3956d4515c493fde301fa294c97be21283207c |
| willfaust/madeira-dock | 38ba9030b3a7a607787d14498cfa154a0fca6544 |

The corresponding older revisions in upstream-lock.json are available, but their
ABI compatibility with this newer app has not been established. Do not reuse the
older FEX cache for this target until that has been tested. LLVM's version and
target are independent and verified.

The existing Xcode project still links the original Wine iOS engine and other
native libraries. The upstream package-ipa.sh and runtime-components.py require,
among other items, Microsoft VCRuntime and a runtime manifest containing DXIL.
Those proprietary binaries are excluded from RLPort. A Linux-oriented app build
must make the relevant legacy resources optional with a verified link and
package contract, not fabricate them or silently skip validation.

The next clean-build attempt must validate either the exact missing revisions
from an authorized public source or a documented compatible set of available
revisions. Only then build the app with the Linux frameworks and stage the
diagnostic guest assets. Check all Mach-O device binaries, app identity, archive
integrity, dependency paths, licensing/provenance and absence of proprietary
files; produce an unsigned RLPort-0.0.1.ipa and SHA-256 only after actual success.
No assumption about device installation, JIT, EAC or Epic login compatibility
is made by a successful source build.
