#!/usr/bin/env python3
"""Apply to a fresh checkout of the pinned BCD source; never to an IPA."""
import argparse, hashlib, json, pathlib, shutil, subprocess
HERE = pathlib.Path(__file__).resolve().parent
MANIFEST = json.loads((HERE / "manifest.json").read_text())
def digest(path): return hashlib.sha256(path.read_bytes()).hexdigest()
def run(root, *args):
    subprocess.run(args, cwd=root, check=True)
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("source", type=pathlib.Path)
    p.add_argument("--check", action="store_true")
    a=p.parse_args()
    root=a.source.resolve()
    for name, hashes in MANIFEST["files"].items():
        path=root/name
        if not path.is_file() or digest(path)!=hashes["before"]:
            raise SystemExit(f"Wrong or already modified source: {name}")
    assets=root/"app/Madeira/Assets.xcassets/AppIcon.appiconset"
    names={x["filename"] for x in json.loads((assets/"Contents.json").read_text())["images"]}
    icons=list((HERE/"icons").glob("*.png"))
    assert {x.name for x in icons}==names
    for x in icons:
        assert digest(x)==MANIFEST["icons"][x.name]
    patch=str(HERE/"RLPort-0.0.2.patch")
    run(root,"git","apply","--check",patch)
    if a.check:
        print("Patch applicable; source and icon hashes verified.")
        return
    run(root,"git","apply",patch)
    for name, hashes in MANIFEST["files"].items():
        assert digest(root/name)==hashes["after"], name
    for icon in icons: shutil.copyfile(icon,assets/icon.name)
    for icon in icons: assert digest(assets/icon.name)==MANIFEST["icons"][icon.name]
    print("RLPort 0.0.2 source patch applied; iOS compilation still required.")
if __name__=="__main__": main()
