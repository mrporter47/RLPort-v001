#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Validate pinned Madeira and apply RLPort identity, without changing runtime ABI."""
import argparse
import json
import pathlib
import plistlib
import subprocess

LOCK = pathlib.Path(__file__).resolve().parents[1] / "upstream-lock.json"

def git(root, *args):
    return subprocess.check_output(["git", "-C", str(root), *args], text=True).strip()

def check_sources(root, lock, require_checkout=False):
    expect = lock["madeira"]["commit"]
    if git(root, "rev-parse", "HEAD") != expect:
        raise ValueError(f"Madeira HEAD must equal {expect}")
    for path, sub in lock["submodules"].items():
        actual = git(root, "rev-parse", f"HEAD:{path}")
        if actual != sub["commit"]:
            raise ValueError(f"Gitlink {path}: wanted {sub['commit']}, got {actual}")
        url = git(root, "config", "-f", ".gitmodules", "--get", f"submodule.{path}.url")
        if url != sub["repository"]:
            raise ValueError(f"Unexpected submodule URL for {path}: {url}")
        if require_checkout and git(root / path, "rev-parse", "HEAD") != actual:
            raise ValueError(f"Checked-out submodule {path} is not at the pinned commit")

def replace_exact(text, original, replacement, count):
    # Accept an already-correct overlay (e.g. after a retry), but nothing partial.
    a, b = text.count(original), text.count(replacement)
    if (a, b) == (count, 0):
        return text.replace(original, replacement)
    if (a, b) == (0, count):
        return text
    raise ValueError(f"Unexpected settings: {original!r}: old={a}, new={b}; expected {count}")

def apply(root, app):
    project = root / "app/Madeira.xcodeproj/project.pbxproj"
    plist = root / "app/Madeira/Info.plist"
    contents = project.read_text(encoding="utf-8")
    for old, new, n in [
        ("MADEIRA_BUNDLE_IDENTIFIER = com.willfaust.madeora;", f"MADEIRA_BUNDLE_IDENTIFIER = {app['bundle_identifier']};", 2),
        ("MARKETING_VERSION = 0.2.0;", f"MARKETING_VERSION = {app['marketing_version']};", 4),
        ("CURRENT_PROJECT_VERSION = 5;", f"CURRENT_PROJECT_VERSION = {app['build_number']};", 4),
    ]:
        contents = replace_exact(contents, old, new, n)
    info = plistlib.loads(plist.read_bytes())
    if info.get("CFBundleDisplayName") not in ("Madeira", app["display_name"]):
        raise ValueError("Unexpected display name")
    if info.get("CFBundleIdentifier") != "$(PRODUCT_BUNDLE_IDENTIFIER)":
        raise ValueError("Unexpected bundle identifier expansion")
    if info.get("CFBundleVersion") != "$(CURRENT_PROJECT_VERSION)":
        raise ValueError("Unexpected build number expansion")
    if info.get("CFBundleShortVersionString") != "$(MARKETING_VERSION)":
        raise ValueError("Unexpected marketing version expansion")
    # Do not change Madeira's URL scheme, executable, product/target names,
    # file types, permissions, entitlements, or embedded-target suffixes.
    info["CFBundleDisplayName"] = app["display_name"]
    project.write_text(contents, encoding="utf-8")
    plist.write_bytes(plistlib.dumps(info, sort_keys=False))

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("root", type=pathlib.Path)
    parser.add_argument("--verify-only", action="store_true")
    parser.add_argument("--require-checkout", action="store_true")
    args = parser.parse_args()
    lock = json.loads(LOCK.read_text())
    root = args.root.resolve()
    check_sources(root, lock, args.require_checkout)
    if not args.verify_only:
        apply(root, lock["app"])
    print("Pinned upstream verified" + ("" if args.verify_only else "; RLPort identity applied"))

if __name__ == "__main__":
    main()
