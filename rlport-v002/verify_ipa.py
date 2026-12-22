#!/usr/bin/env python3
"""Check a future RLPort 0.0.2 IPA against the known working 0.0.1."""
import hashlib, pathlib, plistlib, struct, sys, zipfile
prefix="Payload/Madeira.app/"
if len(sys.argv)!=3: raise SystemExit("Usage: verify_ipa.py working-0.0.1.ipa candidate-0.0.2.ipa")
base,new=map(pathlib.Path,sys.argv[1:])
def h(data):return hashlib.sha256(data).hexdigest()
with zipfile.ZipFile(base) as old, zipfile.ZipFile(new) as z:
    assert z.testzip() is None,"CRC failure"
    assert len(z.namelist())==len(set(z.namelist())),"Duplicate ZIP entries"
    p=plistlib.loads(z.read(prefix+"Info.plist"))
    q=plistlib.loads(old.read(prefix+"Info.plist"))
    for key in ["CFBundleIdentifier","CFBundleExecutable","CFBundleURLTypes"]:
        assert p[key]==q[key],f"Identity changed: {key}"
    assert p["CFBundleShortVersionString"]=="0.0.2"
    assert p["CFBundleDisplayName"]=="RLPort"
    assert p["CFBundleVersion"]=="1009"
    binary=z.read(prefix+"Madeira")
    # The original is a thin 64-bit ARM Mach-O.
    assert struct.unpack("<II",binary[:8])==(0xfeedfacf,0x0100000c),"Not thin arm64 Mach-O"
    assert h(binary)!=h(old.read(prefix+"Madeira")),"Old executable reused: source patch not compiled."
    for mark in [b"rlport-linux-start",b"rlport-linux-manual"]:
        assert mark in binary,f"Missing compiled source marker: {mark!r}"
    for name in ["Frameworks/ObeliskCore.framework/ObeliskCore","Frameworks/DXMTNative.framework/DXMTNative"]:
        assert h(z.read(prefix+name))==h(old.read(prefix+name)),f"Linux engine changed: {name}"
    for name in old.namelist():
        if name.startswith(prefix+"obelisk-guestfiles/") and not name.endswith("/"):
            assert h(z.read(name))==h(old.read(name)),f"Guest diagnostic file changed: {name}"
    for sub in ["MadeiraJITHelper","MadeiraMemoryHost"]:
        name=prefix+f"PlugIns/{sub}.appex/Info.plist"
        assert plistlib.loads(z.read(name))["CFBundleIdentifier"]==plistlib.loads(old.read(name))["CFBundleIdentifier"]
    assert h(z.read(prefix+"Assets.car"))!=h(old.read(prefix+"Assets.car")),"Icon catalog unchanged."
with new.open("rb") as f:sha=hashlib.file_digest(f,"sha256").hexdigest()
new.with_name(new.name+".sha256").write_text(f"{sha}  {new.name}\n")
print("IPA static checks successful. SHA256",sha)
