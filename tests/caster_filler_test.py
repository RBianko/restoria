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
    "A2S3": [17, 19, 22, 24, 26],
    "A2E1": [11, 12, 13, 14, 15],
    "A2K3": [14, 16, 17, 18, 20],
}
# Base hero fillers are registered in their spell files, not in the rows: cast time 1.0 s.
BASE_FILLERS = {
    "A000": [1, 1, 1, 2, 2],
    "A001": [1, 1, 1, 2, 2],
    "A003": [3, 3, 3, 4, 4],
}
# Soul Siphon is a channel, not a Cast skill: its cooldown is 8 pulses of 0.5 s.
SIPHON = (4.0, [32, 36, 40, 44, 48])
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

    def test_base_hero_fillers(self):
        for code, mana in BASE_FILLERS.items():
            o, fs = self.fields(code)
            self.assertEqual(objedit.show_id(o.oid), "ANcl", code)
            for lv in range(1, 6):
                self.assertAlmostEqual(fs[("acdn", lv)], 1.0, 4, f"{code} cooldown at {lv}")
                self.assertEqual(fs[("amcs", lv)], mana[lv - 1], f"{code} mana at {lv}")
                self.assertEqual(fs[("Ncl5", lv)], 0, f"{code} Ncl5 at {lv}: orders must break the hold")

    def test_soul_siphon(self):
        o, fs = self.fields("A2O1")
        self.assertEqual(objedit.show_id(o.oid), "ANdr")
        for lv in range(1, 6):
            self.assertAlmostEqual(fs[("acdn", lv)], SIPHON[0], 4, f"cooldown at {lv}")
            self.assertEqual(fs[("amcs", lv)], SIPHON[1][lv - 1], f"mana at {lv}")
            self.assertGreaterEqual(fs[("adur", lv)], 4.0, f"the stock channel outlasts 8 pulses at {lv}")

    def test_frost_nova_on_channel_keeps_its_button(self):
        o, fs = self.fields("A2S3")
        self.assertEqual(objedit.show_id(o.oid), "ANcl")
        self.assertEqual(fs[("aart", 0)], "ReplaceableTextures\\CommandButtons\\BTNGlacier.blp")
        self.assertEqual((fs[("abpx", 0)], fs[("abpy", 0)]), (2, 2))
        self.assertEqual(fs[("alev", 0)], 5)
        self.assertIn(("ahky", 0), fs)
        for lv in range(1, 6):
            self.assertEqual(fs[("Ncl2", lv)], 1, f"unit target at {lv}")
            self.assertEqual(fs[("Ncl6", lv)], "frostnova", f"order at {lv}")
            self.assertAlmostEqual(fs[("aare", lv)], 250.0, 3)
            self.assertAlmostEqual(fs[("aran", lv)], 700.0, 3)
            self.assertIn("enemies", fs[("atar", lv)])
        for art in ("acat", "atat", "aeat"):
            self.assertEqual(fs[(art, 0)], "", art)

    def test_frost_nova_slow_dummy(self):
        o, fs = self.fields("A3E6")
        self.assertEqual(objedit.show_id(o.oid), "AUfn")
        self.assertEqual(fs[("aher", 0)], 0)
        self.assertEqual(fs[("alev", 0)], 5)
        for lv in range(1, 6):
            self.assertEqual(fs[("Ufn1", lv)], 0.0, f"nova damage at {lv}")
            self.assertEqual(fs[("Ufn2", lv)], 0.0, f"target damage at {lv}")
            self.assertEqual(fs[("amcs", lv)], 0, f"mana at {lv}")
            self.assertEqual(fs[("acdn", lv)], 0.0, f"cooldown at {lv}")
            self.assertAlmostEqual(fs[("aran", lv)], 2000.0, 3)
            self.assertAlmostEqual(fs[("adur", lv)], 3.0, 3)
            self.assertAlmostEqual(fs[("ahdu", lv)], 3.0, 3)
            self.assertAlmostEqual(fs[("aare", lv)], 250.0, 3)


if __name__ == "__main__":
    unittest.main(verbosity=1)
