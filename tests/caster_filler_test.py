import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

# Caster fillers: mana per level; the object cooldown is the row's cast time (the script restarts it per cast).
FILLERS = {
    "A01G": [7, 8, 10, 12, 13],
    "A01J": [5, 6, 7, 8, 9],
    "A00T": [7, 8, 10, 12, 13],
    "A01H": [8, 9, 10, 12, 14],
    "A016": [7, 9, 11, 14, 16],
}
ROW = re.compile(r'\{code = "(A[0-9A-Z]{3})",[^\n]*?castTime = ([0-9.]+)[^\n]*?filler = true')


def rows():
    text = (ROOT / "src" / "heroes" / "skill_scaling.lua").read_text(encoding="utf-8")
    return {code: float(t) for code, t in ROW.findall(text)}


class CasterFillers(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, cls.f = objedit.load(str(ROOT / "map" / "war3map.w3a"))
        cls.rows = rows()

    def fields(self, code):
        o = objedit.find_object(self.f, code)
        return o, objedit.fields(self.f, o)

    def test_rows_flag_the_fillers(self):
        for code in FILLERS:
            self.assertIn(code, self.rows, f"{code} row has no castTime with filler = true")

    def test_cooldown_is_the_cast_time_and_mana_is_small(self):
        for code, mana in FILLERS.items():
            o, fs = self.fields(code)
            self.assertEqual(objedit.show_id(o.oid), "ANcl", code)
            for lv in range(1, 6):
                self.assertAlmostEqual(fs[("acdn", lv)], self.rows[code], 4, f"{code} cooldown at {lv}")
                self.assertEqual(fs[("amcs", lv)], mana[lv - 1], f"{code} mana at {lv}")
                self.assertEqual(fs[("Ncl5", lv)], 0, f"{code} Ncl5 at {lv}: orders must break the hold")


if __name__ == "__main__":
    unittest.main(verbosity=1)
