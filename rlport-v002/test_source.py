"""Static regression checks (not Swift compilation or an iPhone test)."""
import pathlib, json, plistlib, sys, hashlib, unittest
ROOT=pathlib.Path(sys.argv.pop(1)).resolve()
HERE=pathlib.Path(__file__).resolve().parent
class SourceTests(unittest.TestCase):
    def read(self,name):return (ROOT/"app/Madeira"/name).read_text()
    def test_exact_files(self):
        for p,h in json.loads((HERE/"manifest.json").read_text())["files"].items():
            self.assertEqual(hashlib.sha256((ROOT/p).read_bytes()).hexdigest(),h["after"])
    def test_epic_route(self):
        s=self.read("ObeliskLinuxBCD.swift")
        self.assertIn('record(forEntry: entry.id)?.app == "Sugar" { return true }',s)
        self.assertIn('["Sugar": "Binaries/Win64/RocketLeague_EAC.exe"]',s)
        self.assertIn('api.credentials(namespace: namespace, catalogItemId: catalogItem, needsOwnership: needsToken)',s)
    def test_touch_default(self):
        s=self.read("ObeliskLinuxBCD.swift")
        self.assertIn("if touch.controls.isEmpty",s)
        self.assertIn('reason: "rlport-linux-start"',s)
        self.assertIn('Button("Charger la manette Xbox"',s)
        self.assertIn(".onChange(of: layoutRequest)",s)
        self.assertIn("GamepadInput.shared.configureTouch(controls: Set(ids), acceptingInput: accepting)",s)
    def test_setup(self):
        s=self.read("BCDLiveFrontEnd.swift")
        self.assertIn("rlportRuntime.install()",s)
        self.assertIn("rlportEpic.signIn()",s)
        self.assertIn('rlportEpic.installs["Sugar"]?.hostFolder',s)
        self.assertIn("!rlportSetupReady",s)
    def test_metadata(self):
        p=plistlib.loads((ROOT/"app/Madeira/Info.plist").read_bytes())
        self.assertEqual(p["CFBundleDisplayName"],"RLPort")
        self.assertEqual(p["CFBundleShortVersionString"],"0.0.2")
        self.assertEqual(p["CFBundleVersion"],"1009")
        self.assertEqual(p["CFBundleIdentifier"],"$(PRODUCT_BUNDLE_IDENTIFIER)")
    def test_thermal_and_limits(self):
        s=self.read("ObeliskLinuxBCD.swift")
        self.assertIn("loaded.setThermal(Int32(thermal.rawValue))",s)
        for text in ['("LKD_RAM_BUDGET_MB", "4500")','("OBH_FEX_CONFIG", "MULTIBLOCK=1")','loaded.setCodeCacheMax(192 << 20)','arenaMB: 768']:
            self.assertIn(text,s)
if __name__=="__main__":unittest.main()
