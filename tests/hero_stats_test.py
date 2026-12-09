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
# code: (upra, base S / A / I, gain S / A / I, armour, move speed, umpm)
HEROES = {
    "H004": ("STR", (13, 9, 3), (1, 1, 0.25), 2, 250, 20),
    "H001": ("STR", (12, 5, 8), (1, 0.5, 0.75), 2, 250, 20),
    "H002": ("INT", (9, 9, 9), (0.75, 0.75, 0.75), 2, 250, 20),
    "H00K": ("INT", (9, 6, 13), (0.75, 0.5, 1), 0, 250, 20),
    "H00A": ("STR", (19, 4, 12), (1.25, 0.3, 0.7), 5, 240, 0),
    "H00B": ("STR", (22, 17, 6), (1, 1, 0.25), 1, 260, 0),
    "H00D": ("STR", (19, 13, 8), (1, 0.8, 0.45), 3, 250, 0),
    "H00I": ("AGI", (13, 21, 10), (0.7, 1.2, 0.35), 0, 250, 0),
    "H00F": ("INT", (12, 4, 17), (0.8, 0.3, 1.15), 3, 250, 0),
    "H00J": ("INT", (11, 4, 19), (0.75, 0.3, 1.2), 0, 250, 100),
    "H00H": ("INT", (12, 8, 24), (0.65, 0.35, 1.25), 0, 250, 0),
    "H00G": ("INT", (14, 7, 19), (0.85, 0.45, 0.95), 0, 265, 0),
    "H00E": ("INT", (13, 5, 20), (0.85, 0.3, 1.1), 0, 260, 40),
    "H00L": ("INT", (18, 5, 21), (1, 0.25, 1), 0, 250, 0),
    "H00C": ("INT", (13, 8, 16), (0.8, 0.45, 1), 2, 280, 0),
    "H00M": ("STR", (19, 5, 10), (1.75, 0.35, 0.9), 6, 230, 0),
    "H000": ("STR", (24, 11, 9), (1.8, 0.65, 0.55), 2, 250, 0),
    "H00P": ("STR", (20, 7, 13), (1.3, 0.4, 1.3), 4, 235, 0),
    "H00N": ("STR", (11, 16, 9), (1.4, 1.05, 0.55), 2, 280, 0),
    "H00X": ("INT", (14, 11, 9), (1.4, 1, 0.6), 3, 250, 60),
    "H00Q": ("AGI", (13, 21, 9), (1, 1.45, 0.55), 1, 270, 0),
    "H00W": ("AGI", (12, 19, 9), (0.75, 1.7, 0.55), 0, 265, 0),
    "H003": ("INT", (12, 4, 18), (0.9, 0.35, 1.75), 0, 250, 100),
    "H00U": ("INT", (11, 8, 25), (0.8, 0.4, 1.8), 0, 250, 0),
    "H00S": ("INT", (13, 4, 16), (0.9, 0.4, 1.7), 3, 250, 0),
    "H2W0": ("INT", (13, 5, 15), (1.15, 0.45, 1.4), 3, 250, 0),
    "H00T": ("INT", (14, 7, 19), (1, 0.6, 1.4), 0, 265, 0),
    "H00V": ("INT", (13, 5, 19), (1.1, 0.3, 1.6), 0, 260, 40),
    "H02L": ("INT", (16, 5, 18), (1.25, 0.3, 1.45), 0, 270, 0),
}
# Owner 2026-12-07: the Wrath's shape leads with STR while its primary attribute is INT; its skills read max(STR, AGI).
LEAD = {"H00X": "STR"}
SKILL_STAT = {"H00X": ("STR", "AGI")}
GAIN_BUDGET = {0: 2.25, 1: 2.25, 2: 3.0}
FLAT_BUDGET = {0: (128, 3), 1: (176, 4), 2: (176, 4)}
PRIMARY_AT_40 = {1: 60, 2: 79.5}
NEIGHBOUR_DISTANCE = 0.15
# Stats the tier-2 role demotes below the parent's at the swap level.
ROLE_LOWERED = {("H000", "INT"), ("H00Q", "INT")}


def rows():
    text = (ROOT / "src/heroes/professions.lua").read_text(encoding="utf-8")
    found = re.findall(r'\{id = "(\w+)", tier = (\d), from = \{([^}]*)\}, to = "(\w{4})"[^\n]*minLevel = (\d+)', text)
    return [{"id": i, "tier": int(t), "from": re.findall(r'"(\w{4})"', f), "to": to, "minLevel": int(m)} for i, t, f, to, m in found]


def relative(a, b):
    top = max(abs(a), abs(b))
    return 0.0 if top == 0 else abs(a - b) / top


class HeroStats(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, cls.units = objedit.load(str(ROOT / "map/war3map.w3u"))
        cls.rows = rows()
        cls.tier = {code: 0 for row in cls.rows if row["tier"] == 1 for code in row["from"]}
        cls.tier.update({row["to"]: row["tier"] for row in cls.rows})

    def fields(self, code):
        return objedit.fields(self.units, objedit.find_object(self.units, code))

    def stats(self, code, level):
        f = self.fields(code)
        return {s: math.floor(f[FIELDS[s][0]] + f[FIELDS[s][1]] * (level - 1) + 1e-4) for s in STATS}

    def lead(self, code):
        return LEAD.get(code, HEROES[code][0])

    def skill_stat(self, code, s):
        return max(s[stat] for stat in SKILL_STAT.get(code, (HEROES[code][0],)))

    def derived(self, code, level):
        f, s = self.fields(code), self.stats(code, level)
        return {"life": f["uhpm"] + 15 * s["STR"], "mana": 5 * s["INT"] + f["umpm"], "armour": f["udef"],
                "attack speed": s["AGI"], "primary": self.skill_stat(code, s), "move": f["umvs"]}

    def test_rows_read(self):
        self.assertEqual(len([r for r in self.rows if r["tier"] == 1]), 11)
        self.assertEqual(len([r for r in self.rows if r["tier"] == 2]), 14)
        self.assertEqual(sorted(self.tier), sorted(HEROES))
        self.assertEqual(len([c for c, t in self.tier.items() if t == 0]), 4)

    def test_table(self):
        for code, (primary, base, gain, armour, move, mana) in HEROES.items():
            f = self.fields(code)
            self.assertEqual(f.get("upra"), primary, f"{code} primary")
            for i, stat in enumerate(STATS):
                self.assertEqual(f[FIELDS[stat][0]], base[i], f"{code} {FIELDS[stat][0]}")
                self.assertAlmostEqual(f[FIELDS[stat][1]], gain[i], places=5, msg=f"{code} {FIELDS[stat][1]}")
            self.assertAlmostEqual(f["udef"], armour, places=5, msg=f"{code} udef")
            self.assertEqual(f["umvs"], move, f"{code} umvs")
            self.assertEqual(f["umpm"], mana, f"{code} umpm")

    def test_autotest_table(self):
        text = (ROOT / "autotest/tests/hero_stats.lua").read_text(encoding="utf-8")
        found = re.findall(r'(\w{4}) = \{"(\w+)", \{([^}]*)\}, \{([^}]*)\}, ([\d.]+), (\d+), (\d+)\}', text)
        table = {code: (primary, tuple(float(v) for v in base.split(",")), tuple(float(v) for v in gain.split(",")),
                        float(armour), int(move), int(mana))
                 for code, primary, base, gain, armour, move, mana in found}
        self.assertEqual(table, {code: (row[0], tuple(map(float, row[1])), tuple(map(float, row[2])), *row[3:])
                                 for code, row in HEROES.items()})

    def test_gain_budget(self):
        for code, tier in self.tier.items():
            f = self.fields(code)
            total = sum(f[FIELDS[s][1]] for s in STATS)
            self.assertAlmostEqual(total, GAIN_BUDGET[tier], places=4, msg=f"{code} gain sum")

    def test_flat_budget(self):
        for code, tier in self.tier.items():
            f = self.fields(code)
            melee = f["ua1w"] == "normal"
            vp = (4 * sum(f[FIELDS[s][0]] for s in STATS) + 15 * (f["udef"] - (2 if melee else 0)) + (f["umvs"] - 250)
                  + 0.4 * f["umpm"] + 0.3 * (f["uhpm"] - 1))
            centre, spread = FLAT_BUDGET[tier]
            self.assertLessEqual(abs(vp - centre), spread + 1e-4, f"{code} flat VP {vp:.1f}, budget {centre} +- {spread}")

    def test_floors(self):
        for code, tier in self.tier.items():
            f = self.fields(code)
            for stat in STATS:
                # The Orc keeps its INT 3 from before the floor.
                self.assertGreaterEqual(f[FIELDS[stat][0]], 4 if tier else 3, f"{code} {FIELDS[stat][0]}")
                self.assertGreaterEqual(f[FIELDS[stat][1]], 0.25 - 1e-6, f"{code} {FIELDS[stat][1]}")

    def test_primary_at_40(self):
        for row in self.rows:
            code = row["to"]
            value, target = self.skill_stat(code, self.stats(code, 40)), PRIMARY_AT_40[row["tier"]]
            self.assertLessEqual(abs(value - target), 0.2 * target + 1e-6, f"{code} skill stat {value} at 40, target {target}")

    def test_no_copies(self):
        seen = {}
        for code, tier in self.tier.items():
            key = (tier, HEROES[code][1:])
            self.assertNotIn(key, seen, f"{code} has the stat line of {seen.get(key)}")
            seen[key] = code

    def test_nearest_neighbour(self):
        for tier in (1, 2):
            codes = [c for c, t in self.tier.items() if t == tier]
            values = {c: self.derived(c, 40) for c in codes}
            for code in codes:
                distance, nearest = min((max(relative(values[code][k], values[other][k]) for k in values[code]), other)
                                        for other in codes if other != code)
                self.assertGreaterEqual(distance, NEIGHBOUR_DISTANCE, f"{code} vs {nearest} at 40: {distance:.2f}")

    def test_lead_grows_fastest(self):
        for row in self.rows:
            code = row["to"]
            for level in (row["minLevel"], 60, 125):
                s = self.stats(code, level)
                self.assertEqual(max(s.values()), s[self.lead(code)], f"{code} at {level}: {s}")

    def test_hp_and_food(self):
        for row in self.rows:
            f = self.fields(row["to"])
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
                lead = self.lead(row["to"])
                self.assertGreater(new[lead], old[lead], f"{row['id']} primary")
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
