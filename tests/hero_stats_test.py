import math
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

STATS = ("STR", "AGI", "INT")
FIELDS = {"STR": ("ustr", "ustp"), "AGI": ("uagi", "uagp"), "INT": ("uint", "uinp")}
# Stock values World Editor prunes from the file when a field equals them.
STOCK = {
    "Hpal": {"ustr": 22, "ustp": 2.7, "uagi": 13, "uagp": 1.5, "uint": 17, "uinp": 1.8, "upra": "STR"},
    "Hblm": {"ustr": 18, "ustp": 2.0, "uagi": 14, "uagp": 1.0, "uint": 19, "uinp": 3.0, "upra": "INT"},
}
ORDER = {
    "STR": ("STR", "AGI", "INT"),
    "TANK": ("STR", "INT", "AGI"),
    "AGI": ("AGI", "STR", "INT"),
    "INT": ("INT", "STR", "AGI"),
    "PALADIN": ("STR", "INT", "AGI"),
}
ROLE = {
    "H00B": "STR", "H00F": "INT", "H00J": "INT", "H00A": "TANK", "H00D": "STR", "H00G": "INT",
    "H00H": "INT", "H00E": "INT", "H00I": "AGI", "H00L": "INT", "H00C": "INT",
    "H00N": "STR", "H00M": "TANK", "H000": "STR", "H00P": "PALADIN", "H003": "INT", "H2W0": "INT",
    "H00S": "INT", "H00X": "STR", "H00T": "INT", "H00U": "INT", "H00V": "INT", "H00W": "AGI",
    "H02L": "INT", "H00Q": "AGI",
}
# Owner 2026-12-07: the Wrath keeps the STR shape with INT as the primary attribute.
PRIMARY = {"H00X": "INT"}
BASE = (21, 14, 9)
GAINS = {1: (1.0, 0.75, 0.5), 2: (1.5, 0.9, 0.6)}
PALADIN_GAINS = (1.2, 1.2, 0.6)
# Stats the tier-2 role demotes below the parent's at the swap level.
ROLE_LOWERED = {("H000", "INT"), ("H00Q", "INT")}


def rows():
    text = (ROOT / "src/heroes/professions.lua").read_text(encoding="utf-8")
    found = re.findall(r'\{id = "(\w+)", tier = (\d), from = \{([^}]*)\}, to = "(\w{4})"[^\n]*minLevel = (\d+)', text)
    return [{"id": i, "tier": int(t), "from": re.findall(r'"(\w{4})"', f), "to": to, "minLevel": int(m)} for i, t, f, to, m in found]


class HeroStats(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, cls.units = objedit.load(str(ROOT / "map/war3map.w3u"))
        cls.rows = rows()

    def fields(self, code, explicit=False):
        o = objedit.find_object(self.units, code)
        out = {} if explicit else dict(STOCK.get(objedit.show_id(o.oid), {}))
        for _flag, mods in o.sets:
            for m in mods:
                out[objedit.show_id(m.fid)] = m.value
        return out

    def stats(self, code, level):
        f = self.fields(code)
        return {s: math.floor(f[FIELDS[s][0]] + f[FIELDS[s][1]] * (level - 1) + 1e-4) for s in STATS}

    def test_rows_read(self):
        self.assertEqual(len([r for r in self.rows if r["tier"] == 1]), 11)
        self.assertEqual(len([r for r in self.rows if r["tier"] == 2]), 14)
        self.assertEqual(sorted(r["to"] for r in self.rows), sorted(ROLE))

    def test_template(self):
        for row in self.rows:
            code, role = row["to"], ROLE[row["to"]]
            f = self.fields(code)
            order = ORDER[role]
            gains = PALADIN_GAINS if role == "PALADIN" else GAINS[row["tier"]]
            self.assertEqual(f.get("upra"), PRIMARY.get(code, order[0]), f"{code} primary")
            for rank, stat in enumerate(order):
                base, gain = FIELDS[stat]
                self.assertIn(base, f, f"{code} {base} missing")
                self.assertIn(gain, f, f"{code} {gain} missing")
                self.assertEqual(f[base], BASE[rank], f"{code} {base}")
                self.assertAlmostEqual(f[gain], gains[rank], places=5, msg=f"{code} {gain}")

    def test_primary_grows_fastest(self):
        for row in self.rows:
            code = row["to"]
            for level in (row["minLevel"], 60, 125):
                s = self.stats(code, level)
                lead = ORDER[ROLE[code]][0]
                self.assertEqual(max(s.values()), s[lead], f"{code} at {level}: {s}")

    def test_hp_and_food(self):
        for row in self.rows:
            f = self.fields(row["to"], explicit=True)
            self.assertEqual(f.get("uhpm"), 1, f"{row['to']} base HP")
            self.assertEqual(f.get("ufoo"), 0, f"{row['to']} food")

    def test_tier2_swap_keeps_or_raises(self):
        lowered = set()
        for row in self.rows:
            if row["tier"] != 2:
                continue
            for parent in row["from"]:
                old, new = self.stats(parent, row["minLevel"]), self.stats(row["to"], row["minLevel"])
                self.assertGreater(sum(new.values()), sum(old.values()), f"{row['id']} total")
                for stat in STATS:
                    if new[stat] < old[stat]:
                        lowered.add((row["to"], stat))
                        self.assertIn((row["to"], stat), ROLE_LOWERED, f"{row['id']} {stat} {old[stat]} -> {new[stat]}")
        self.assertEqual(lowered, ROLE_LOWERED)

    def test_tier1_swap_raises_primary_and_total(self):
        for row in self.rows:
            if row["tier"] != 1:
                continue
            for parent in row["from"]:
                old, new = self.stats(parent, row["minLevel"]), self.stats(row["to"], row["minLevel"])
                primary = ORDER[ROLE[row["to"]]][0]
                self.assertGreater(new[primary], old[primary], f"{row['id']} primary")
                self.assertGreater(sum(new.values()), sum(old.values()), f"{row['id']} total")

    def test_tier2_outgrows_tier1(self):
        for row in self.rows:
            if row["tier"] != 2:
                continue
            for parent in row["from"]:
                for level in (60, 125):
                    self.assertGreater(sum(self.stats(row["to"], level).values()), sum(self.stats(parent, level).values()))


if __name__ == "__main__":
    unittest.main()
