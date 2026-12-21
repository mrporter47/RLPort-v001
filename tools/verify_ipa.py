#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Fail closed on corrupt/wrong-identity device IPA; emit detached SHA-256."""
import argparse
import hashlib
import json
import pathlib
import plistlib
import struct
import zipfile

APP = "Payload/Madeira.app/"
LOCK = pathlib.Path(__file__).resolve().parents[1] / "upstream-lock.json"

def verify(path):
    app = json.loads(LOCK.read_text())["app"]
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        if len(names) != len(set(names)):
            raise ValueError("Duplicate ZIP member names")
        if any(n.startswith("/") or ".." in pathlib.PurePosixPath(n).parts for n in names):
            raise ValueError("Invalid member path")
        if z.testzip() is not None:
            raise ValueError("Corrupt ZIP")
        roots = {n.split("/")[1] for n in names if n.startswith("Payload/") and "/" in n.rstrip("/")}
        if roots != {"Madeira.app"}:
            raise ValueError(f"Unexpected payload roots: {roots}")
        info = plistlib.loads(z.read(APP + "Info.plist"))
        expected = {
            "CFBundleDisplayName": app["display_name"],
            "CFBundleIdentifier": app["bundle_identifier"],
            "CFBundleShortVersionString": app["marketing_version"],
            "CFBundleVersion": app["build_number"],
            "CFBundleExecutable": "Madeira",
            "CFBundlePackageType": "APPL",
        }
        for key, val in expected.items():
            if info.get(key) != val:
                raise ValueError(f"{key}: expected {val}, got {info.get(key)}")
        if info.get("CFBundleSupportedPlatforms") != ["iPhoneOS"]:
            raise ValueError("IPA is not a device build")
        with z.open(APP + "Madeira") as f:
            header = f.read(12)
        if len(header) != 12:
            raise ValueError("Truncated Mach-O")
        magic, cpu, _ = struct.unpack("<III", header)
        if (magic, cpu) != (0xFEEDFACF, 0x0100000C):
            raise ValueError("Expected thin 64-bit ARM64 Mach-O")
        for item in ("prefix-template.tar.gz", "arm64ec-windows/xtajit64.dll", "x86_64-vcruntime/vcruntime140.dll"):
            if z.getinfo(APP + item).file_size == 0:
                raise ValueError(f"Empty required file: {item}")
        for item in names:
            lower = pathlib.PurePosixPath(item).name.lower()
            if lower in ("rocketleague.exe", "easyanticheat_eos.exe", "epicgameslauncher.exe"):
                raise ValueError(f"Unexpected proprietary game or launcher in IPA: {item}")
        for path_in_zip in [n for n in names if n.startswith(APP + "PlugIns/") and n.endswith(".appex/Info.plist")]:
            embedded = plistlib.loads(z.read(path_in_zip))
            if not embedded.get("CFBundleIdentifier", "").startswith(app["bundle_identifier"] + "."):
                raise ValueError(f"Extension bundle identifier mismatch: {path_in_zip}")
    return app

def sha256(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def main():
    p = argparse.ArgumentParser()
    p.add_argument("ipa", type=pathlib.Path)
    p.add_argument("--sha256", type=pathlib.Path)
    args = p.parse_args()
    app = verify(args.ipa)
    digest = sha256(args.ipa)
    if args.sha256:
        args.sha256.write_text(f"{digest}  {args.ipa.name}\n", encoding="ascii")
    print(f"Validated {app['display_name']} {app['marketing_version']} ARM64 device bundle; SHA-256: {digest}")

if __name__ == "__main__":
    main()
