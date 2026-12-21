import copy
import json
import pathlib
import plistlib
import struct
import sys
import tempfile
import unittest
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import overlay
import verify_ipa
LOCK = json.loads((ROOT / "upstream-lock.json").read_text())

class OverlayTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = pathlib.Path(self.tmp.name)
        self.project = self.root / "app/Madeira.xcodeproj/project.pbxproj"
        self.plist = self.root / "app/Madeira/Info.plist"
        for p in (self.project, self.plist): p.parent.mkdir(parents=True, exist_ok=True)
        self.project.write_text(
            "MADEIRA_BUNDLE_IDENTIFIER = com.willfaust.madeora;\n" * 2 +
            "MARKETING_VERSION = 0.2.0;\n" * 4 +
            "CURRENT_PROJECT_VERSION = 5;\n" * 4 +
            'PRODUCT_BUNDLE_IDENTIFIER = "$(MADEIRA_BUNDLE_IDENTIFIER).JITHelper";\n'
        )
        self.original = {
            "CFBundleDisplayName": "Madeira",
            "CFBundleIdentifier": "$(PRODUCT_BUNDLE_IDENTIFIER)",
            "CFBundleShortVersionString": "$(MARKETING_VERSION)",
            "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
            "CFBundleURLTypes": [{"CFBundleURLSchemes": ["madeira"]}],
            "CFBundleExecutable": "$(EXECUTABLE_NAME)"
        }
        self.plist.write_bytes(plistlib.dumps(self.original))

    def test_identity_only_and_idempotent(self):
        overlay.apply(self.root, LOCK["app"])
        result = plistlib.loads(self.plist.read_bytes())
        expected = copy.deepcopy(self.original)
        expected["CFBundleDisplayName"] = "RLPort"
        self.assertEqual(result, expected)
        project = self.project.read_text()
        self.assertEqual(project.count("MADEIRA_BUNDLE_IDENTIFIER = com.jvs.rlport;"), 2)
        self.assertEqual(project.count("CURRENT_PROJECT_VERSION = 1;"), 4)
        self.assertIn("$(MADEIRA_BUNDLE_IDENTIFIER).JITHelper", project)
        overlay.apply(self.root, LOCK["app"])
        self.assertEqual(project, self.project.read_text())

    def test_reject_changed_upstream_without_writes(self):
        before = self.project.read_text().replace("MARKETING_VERSION = 0.2.0;", "MARKETING_VERSION = 0.3.0;", 1)
        self.project.write_text(before)
        p = self.plist.read_bytes()
        with self.assertRaises(ValueError): overlay.apply(self.root, LOCK["app"])
        self.assertEqual(before, self.project.read_text())
        self.assertEqual(p, self.plist.read_bytes())

class IPATests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.path = pathlib.Path(self.tmp.name) / "RLPort-0.0.1.ipa"
    def fixture(self, **overrides):
        info = {
            "CFBundleDisplayName": "RLPort", "CFBundleIdentifier": "com.jvs.rlport",
            "CFBundleShortVersionString": "0.0.1", "CFBundleVersion": "1",
            "CFBundleExecutable": "Madeira", "CFBundlePackageType": "APPL",
            "CFBundleSupportedPlatforms": ["iPhoneOS"]
        }
        info.update(overrides)
        with zipfile.ZipFile(self.path, "w") as z:
            z.writestr(verify_ipa.APP + "Info.plist", plistlib.dumps(info))
            z.writestr(verify_ipa.APP + "Madeira", struct.pack("<III", 0xFEEDFACF, 0x0100000C, 0))
            for p in ("prefix-template.tar.gz", "arm64ec-windows/xtajit64.dll", "x86_64-vcruntime/vcruntime140.dll"):
                z.writestr(verify_ipa.APP + p, b"fixture")
    def test_valid(self):
        self.fixture()
        self.assertEqual(verify_ipa.verify(self.path)["display_name"], "RLPort")
        self.assertEqual(len(verify_ipa.sha256(self.path)), 64)
    def test_wrong_bundle(self):
        self.fixture(CFBundleIdentifier="com.example.wrong")
        with self.assertRaises(ValueError): verify_ipa.verify(self.path)
    def test_wrong_version(self):
        self.fixture(CFBundleVersion="5")
        with self.assertRaises(ValueError): verify_ipa.verify(self.path)
    def test_simulator(self):
        self.fixture(CFBundleSupportedPlatforms=["iPhoneSimulator"])
        with self.assertRaises(ValueError): verify_ipa.verify(self.path)
    def test_proprietary_game(self):
        self.fixture()
        with zipfile.ZipFile(self.path, "a") as z:
            z.writestr(verify_ipa.APP + "RocketLeague.exe", b"fixture")
        with self.assertRaises(ValueError): verify_ipa.verify(self.path)

if __name__ == "__main__":
    unittest.main()
