import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import war3imp as imports  # noqa: E402
import make_bar_model  # noqa: E402
import mdx  # noqa: E402


def map_file(path):
    return ROOT / "map" / path.replace("\\", "/")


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


class CastBarModel(unittest.TestCase):
    def test_model_is_imported_and_has_the_fill_sequence(self):
        source = (ROOT / "src" / "core" / "cast_bar.lua").read_text()
        path = re.search(r'path = "([^"]+\.mdx)"', source).group(1).replace("\\\\", "\\")
        self.assertTrue(map_file(path).is_file(), path)
        _, entries = imports.parse((ROOT / "map" / "war3map.imp").read_bytes())
        self.assertIn(path.lower(), {imports.resolved(f, p) for f, p in entries})
        model = mdx.parse(map_file(path).read_bytes())
        birth = [s for s in model["sequences"] if s["name"] == "Birth"]
        self.assertEqual([(s["start"], s["end"]) for s in birth], [(1000, 2000)])
        for texture in model["textures"]:
            self.assertFalse(map_file(texture["path"]).exists(), "the bar uses stock textures only")
        self.assertTrue(any(n["flags"] & 8 for n in model["nodes"]), "billboarded")
        fill, plate = model["materials"]
        self.assertGreater(fill["priority"], plate["priority"], "the fill draws over its black plate")
        for m in (fill, plate):
            self.assertEqual(m["layers"][0]["shading"] & make_bar_model.NO_DEPTH, make_bar_model.NO_DEPTH)
        data = map_file(path).read_bytes()
        self.assertEqual(make_bar_model.derive(data), data, "derived model is stable")


if __name__ == "__main__":
    unittest.main()
