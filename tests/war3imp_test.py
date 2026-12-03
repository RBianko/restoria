import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import war3imp as imports  # noqa: E402


class ImportList(unittest.TestCase):
    def setUp(self):
        self.data = (ROOT / "map" / "war3map.imp").read_bytes()

    def test_round_trip_is_byte_identical(self):
        version, entries = imports.parse(self.data)
        self.assertEqual(imports.write(version, entries), self.data)

    def test_add_appends_once(self):
        new = imports.add(self.data, ["war3mapImported/Probe.mdx", "Textures\\Probe.blp"])
        _, before = imports.parse(self.data)
        _, after = imports.parse(new)
        self.assertEqual(after[:len(before)], before)
        self.assertEqual(after[len(before):], [(8, "war3mapImported\\Probe.mdx"), (13, "Textures\\Probe.blp")])
        self.assertEqual(imports.add(new, ["WAR3MAPIMPORTED\\probe.mdx"]), new)

    def test_bare_standard_name_counts_as_war3mapimported(self):
        data = imports.write(1, [(8, "a.mdx")])
        self.assertEqual(imports.add(data, ["war3mapImported\\A.mdx"]), data)


if __name__ == "__main__":
    unittest.main()
