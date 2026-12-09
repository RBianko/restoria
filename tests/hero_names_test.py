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


def default_names():
    text = (ROOT / "src/systems/save_load/slot_format.lua").read_text(encoding="utf-8")
    block = re.search(r"DEFAULT_NAMES = \{(.*?)\n\t\}", text, re.S).group(1)
    return dict(re.findall(r'(\w{4}) = "([^"]*)"', block))


class HeroNames(unittest.TestCase):
    def test_saved_heroes_have_names(self):
        # Slot choice uses DEFAULT_NAMES only; unam may be stored, in wts or the stock one.
        _, units = objedit.load(str(ROOT / "map/war3map.w3u"))
        texts = objedit.wts_texts((ROOT / "map/war3map.wts").read_bytes())
        names = default_names()
        codes = hero_types()
        self.assertGreaterEqual(len(codes), 30)
        for code in codes:
            obj = objedit.find_object(units, code)
            self.assertIsNotNone(obj, code)
            unam = objedit.fields(units, obj).get("unam")
            if isinstance(unam, str):
                n = objedit.trigstr_id(unam)
                shown = texts.get(n, "") if n is not None else unam
                self.assertRegex(shown, r"^[ -~]+$", f"{code}: English unam")
            self.assertRegex(names.get(code, ""), r"^[a-z0-9_]{1,12}$", f"{code}: DEFAULT_NAMES row")


if __name__ == "__main__":
    unittest.main()
