import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402


def hero_types():
    text = (ROOT / "src/systems/save_load/save_load.lua").read_text(encoding="utf-8")
    block = re.search(r"local HERO_TYPES = \{(.*?)\n\t\}", text, re.S).group(1)
    return re.findall(r'"(\w{4})"', block)


class HeroNames(unittest.TestCase):
    def test_every_saved_hero_has_its_own_name(self):
        # A missing unam falls back to the stock hero's name in each client's language.
        _, units = objedit.load(str(ROOT / "map/war3map.w3u"))
        codes = hero_types()
        self.assertGreaterEqual(len(codes), 30)
        missing = []
        for code in codes:
            obj = objedit.find_object(units, code)
            self.assertIsNotNone(obj, code)
            if "unam" not in objedit.fields(units, obj):
                missing.append(code)
        self.assertEqual(missing, [])


if __name__ == "__main__":
    unittest.main()
