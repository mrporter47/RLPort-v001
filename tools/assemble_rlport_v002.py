#!/usr/bin/env python3
"""Assemble a locally supplied, actually compiled patched app with the audited IPA.
Never substitutes the old executable or the old asset catalog for a new build.
No networking, no signing, no upload. The output must be signed before installation.
"""
import argparse
import hashlib
import pathlib
import plistlib
import struct
import subprocess
import sys
import zipfile

EXPECTED = "f2bca19d6e89129a3f861b09a36c851115a26b86bfe63d984365985cafd89b2e"
PREFIX = "Payload/Madeira.app/"
COMMIT = "14952bb1a83d10d1e9853070aa4fe62d3d8b24e3"

def sha(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()

def require(ok, message):
    if not ok:
        raise SystemExit(message)

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("base", type=pathlib.Path)
    p.add_argument("compiled_app", type=pathlib.Path)
    p.add_argument("output", type=pathlib.Path)
    a = p.parse_args()
    require(not a.output.exists() and a.output.name == "RLPort-0.0.2.ipa", "New output named RLPort-0.0.2.ipa required")
    require(not a.output.with_name(a.output.name+".sha256").exists(), "Checksum destination already exists")
    require(sha(a.base)==EXPECTED, "Base IPA hash mismatch")
    info = plistlib.loads((a.compiled_app/"Info.plist").read_bytes())
    binary = (a.compiled_app/"Madeira").read_bytes()
    require(len(binary)>8 and struct.unpack("<II",binary[:8])==(0xfeedfacf,0x0100000c), "Compiled executable is not thin ARM64")
    require(all(mark in binary for mark in (b"rlport-linux-start",b"rlport-linux-manual")), "Compiled patch markers missing")
    require(info.get("CFBundleShortVersionString")=="0.0.2", "Compiled version mismatch")
    require(info.get("CFBundleVersion")=="1009", "Compiled build mismatch")
    require(info.get("CFBundleDisplayName")=="RLPort", "Compiled display name mismatch")
    partial=a.output.with_suffix(".partial")
    require(not partial.exists(), "Partial output already exists")
    try:
        with zipfile.ZipFile(a.base) as old:
            require(old.testzip() is None, "Base archive corrupt")
            orig=plistlib.loads(old.read(PREFIX+"Info.plist"))
            require(orig.get("MadeiraCommit")==COMMIT, "Base provenance mismatch")
            for k in ("CFBundleIdentifier","CFBundleURLTypes","CFBundleExecutable"):
                require(info.get(k)==orig.get(k), "App identity mismatch: "+k)
            orig["CFBundleShortVersionString"]="0.0.2"
            for k in ("DTPlatformVersion","DTPlatformBuild","DTSDKBuild","DTSDKName","DTXcode","DTXcodeBuild","BuildMachineOSBuild"):
                if k in info: orig[k]=info[k]
            assets=(a.compiled_app/"Assets.car").read_bytes()
            require(assets != old.read(PREFIX+"Assets.car"), "Old asset catalog")
            require(binary != old.read(PREFIX+"Madeira"), "Old executable")
            edits={PREFIX+"Info.plist":plistlib.dumps(orig,fmt=plistlib.FMT_BINARY,sort_keys=False),
                   PREFIX+"Madeira":binary,PREFIX+"Assets.car":assets}
            for path in old.namelist():
                if path.startswith(PREFIX+"AppIcon") and path.endswith(".png"):
                    name=path.removeprefix(PREFIX)
                    icon=(a.compiled_app/name).read_bytes()
                    require(icon.startswith(b"\x89PNG\r\n\x1a\n") and icon!=old.read(path),"Missing new icon: "+name)
                    edits[path]=icon
            with zipfile.ZipFile(partial,"x",allowZip64=True) as new:
                for entry in old.infolist():
                    if entry.filename.startswith(PREFIX+"_CodeSignature/"):
                        continue # stale root resource seal; signer must re-sign
                    payload=edits.get(entry.filename)
                    new.writestr(entry,old.read(entry) if payload is None else payload)
                new.comment=old.comment
            with zipfile.ZipFile(partial) as new:
                require(new.testzip() is None, "Output ZIP failed CRC")
                for name in new.namelist():
                    if name not in edits:
                        require(new.read(name)==old.read(name),"Unexpected change: "+name)
        partial.rename(a.output)
        verifier=pathlib.Path(__file__).resolve().parent.parent/"rlport-v002"/"verify_ipa.py"
        subprocess.run([sys.executable,str(verifier),str(a.base),str(a.output)],check=True)
    except BaseException:
        partial.unlink(missing_ok=True)
        if a.output.exists(): a.output.unlink()
        a.output.with_name(a.output.name+".sha256").unlink(missing_ok=True)
        raise
    print("Verified unsigned IPA:",a.output)

if __name__=="__main__":
    main()
