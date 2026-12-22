#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Apply RLPort identity to the pinned Wine Linux Madeira app checkout.

Do not change internal executable names, URL schemes, entitlements or login routes.
This is a preparation step, not an IPA builder.
"""
import argparse
import pathlib
import plistlib
import subprocess

PIN = "ade4a2ab3a6f6caa4a3a563815a3f1bc5d7213c7"
SETTINGS = (
    ("MADEIRA_BUNDLE_IDENTIFIER = com.willfaust.madeora;",
     "MADEIRA_BUNDLE_IDENTIFIER = com.jvs.rlport;", 2),
    ("MARKETING_VERSION = 0.2.183;", "MARKETING_VERSION = 0.0.1;", 4),
    ("CURRENT_PROJECT_VERSION = 183;", "CURRENT_PROJECT_VERSION = 1;", 4),
)

def replace_exact(value, old, new, count):
    found = (value.count(old), value.count(new))
    if found == (count, 0):
        return value.replace(old, new)
    if found == (0, count):
        return value
    raise ValueError(f"Unexpected upstream settings: {old!r}: {found}")

def overlay(project, plist):
    for old, new, count in SETTINGS:
        project = replace_exact(project, old, new, count)
    info = plistlib.loads(plist)
    if info.get("CFBundleDisplayName") not in ("Madeira", "RLPort"):
        raise ValueError("Unexpected display name")
    if info["CFBundleDisplayName"] == "Madeira":
        plist = replace_exact(plist.decode("utf-8"),
            "<key>CFBundleDisplayName</key>\n\t<string>Madeira</string>",
            "<key>CFBundleDisplayName</key>\n\t<string>RLPort</string>", 1).encode("utf-8")
    expected = dict(info, CFBundleDisplayName="RLPort")
    if plistlib.loads(plist) != expected:
        raise ValueError("Unexpected plist change")
    return project, plist

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("checkout", type=pathlib.Path)
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()
    root = args.checkout.resolve()
    head = subprocess.check_output(["git", "-C", str(root), "rev-parse", "HEAD"], text=True).strip()
    if head != PIN:
        raise SystemExit(f"Wrong Madeira Linux revision: {head}")
    project = root / "app/Madeira.xcodeproj/project.pbxproj"
    plist = root / "app/Madeira/Info.plist"
    new_project, new_plist = overlay(project.read_text(), plist.read_bytes())
    if not args.verify_only:
        project.write_text(new_project)
        plist.write_bytes(new_plist)
    print("RLPort 0.0.1 identity validated; runtime internals unchanged.")

if __name__ == "__main__":
    main()
