import json
import re
import sys
import unittest
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import item_style  # noqa: E402
import objedit  # noqa: E402

MAP = ROOT / "map"
OPS = ROOT / "tools" / "objops"
DESIGN = (ROOT / "ai_docs/design/item_refactor.md").read_text(encoding="utf-8")
TEXTS = objedit.wts_texts((MAP / "war3map.wts").read_bytes())
BASE_DEFAULTS = {("AIbm", "Iman"): 250, ("AIl1", "Ilif"): 200, ("AId5", "Idef"): 5}
POINTS = {"Iatt": "Damage", "Idef": "Armor", "Ilif": "Health", "Iman": "Mana", "Ihpr": "Health Regeneration",
          "Imrp": "Mana Regeneration", "Imvb": "Movement Speed"}
ATTRIBUTES = {"Istr": "Strength", "Iagi": "Agility", "Iint": "Intelligence"}
BASES = {"AItc": ["Iatt"], "AIx4": list(ATTRIBUTES), "AId5": ["Idef"], "AIl1": ["Ilif"], "AIbm": ["Iman"], "Arel": ["Ihpr"],
         "AIrm": ["Imrp"], "AIsx": ["Isx1"], "AIs2": ["Isx1"], "AIms": ["Imvb"]}
NAMES = {key: name for name, key in item_style.STAT_KEYS.items()}
NEW_ABILITIES = {"A3R0": ("AIx4", {"Strength": 2, "Agility": 2}), "A3R1": ("AIx4", {"Agility": 20}),
                 "A3R2": ("AIrm", {"Mana Regeneration": 3})}


def parse_line(text):
    return [(name, float(n)) for n, name in (re.fullmatch(r"\+(\d+)%? (.+)", s.strip()).groups() for s in text.split(", "))]


def catalogue():
    section = DESIGN[DESIGN.index("## 2. Catalogue"):DESIGN.index("## 3.")]
    items = {code: parse_line(new) for code, new in
             re.findall(r"^\| `(\w{4})` [^|]*? \([^|]*\) \| .*? → \*\*(.*?)\*\* \|", section, re.M)}
    tiers = {(name, int(tier)): parse_line(new) for name, tier, new in
             re.findall(r"^\| ([A-Z][\w' ]+) \| (\d) \| .*? → \*\*(.*?)\*\* \|", section, re.M)}
    return items, tiers


CATALOGUE, TIERS = catalogue()
CHANGED_BY_BOSS_UNIQUES = {"I03W", "I522"}
UNIQUE_ROWS = set(re.findall(r'"(\w{4})"', re.search(r"local UNIQUE_ITEMS = \{(.*?)\}",
                                                         (ROOT / "src/systems/items.lua").read_text(encoding="utf-8")).group(1)))
for code in CHANGED_BY_BOSS_UNIQUES:
    CATALOGUE.pop(code)


def fields(f, obj):
    o = objedit.find_object(f, obj)
    out = {"_base": objedit.show_id(o.oid)}
    for _flag, mods in o.sets:
        for m in mods:
            n = objedit.trigstr_id(m.value) if m.type == 3 else None
            out[(objedit.show_id(m.fid), m.lvl or 0)] = TEXTS[n] if n is not None else m.value
    return out


def item_stat_rows():
    return item_style.item_stat_rows((ROOT / "src/systems/item_stats.lua").read_text(encoding="utf-8"))


class Stack:
    _, w3t = objedit.load(str(MAP / "war3map.w3t"))
    _, w3a = objedit.load(str(MAP / "war3map.w3a"))
    rows = item_stat_rows()

    @classmethod
    def ability(cls, code):
        a = fields(cls.w3a, code)
        base = a["_base"]
        if base not in BASES:
            raise AssertionError(f"{code}: base {base} is not an item bonus")
        values = {fid: a.get((fid, 1), BASE_DEFAULTS.get((base, fid), 0)) for fid in BASES[base]}
        if base == "AIx4":
            if len(set(values.values())) == 1 and values["Istr"]:
                return [("All Stats", float(values["Istr"]))]
            return [(ATTRIBUTES[fid], float(v)) for fid, v in values.items() if v]
        if base in ("AIsx", "AIs2"):
            return [("Attack Speed", float(round(values["Isx1"] * 100)))]
        return [(POINTS[fid], float(v)) for fid, v in values.items() if v]

    @classmethod
    def given(cls, code):
        item = fields(cls.w3t, code)
        out = []
        for ability in filter(None, item.get(("iabi", 0), "").split(",")):
            out += cls.ability(ability)
        out += [(NAMES[key], round(v * 100, 6)) for key, v in cls.rows.get(code, {}).items()]
        return out


class Catalogue(unittest.TestCase):
    def test_design_tables_parsed(self):
        self.assertEqual(len(CATALOGUE) + len(CHANGED_BY_BOSS_UNIQUES), 54)
        self.assertEqual(set(TIERS), {("Ghoulhide", 2), ("Gravewatch Bulwark", 3)})
        counts = re.search(r"\| Total \| (\d+) \| (\d+) \| (\d+) \|", DESIGN).groups()
        self.assertEqual(int(counts[1]), len(CATALOGUE) + len(CHANGED_BY_BOSS_UNIQUES))

    def test_every_item_gives_its_new_line(self):
        for code, line in CATALOGUE.items():
            with self.subTest(item=code):
                self.assertEqual(Counter(Stack.given(code)), Counter(line))

    def test_tooltips_show_the_new_line_in_order(self):
        for code, line in CATALOGUE.items():
            item = fields(Stack.w3t, code)
            with self.subTest(item=code):
                lines = [item_style.strip_colors(l).strip() for l in item[("ides", 0)].split("|n")]
                self.assertEqual([(name, value) for name, value, _ in item_style.stat_lines(lines)], line)
                self.assertEqual(item[("utub", 0)], item[("ides", 0)])
                self.assertEqual(item[("utip", 0)], item[("unam", 0)])
                for name, _ in line:
                    self.assertNotIn(name, item_style.strip_colors(item[("unam", 0)]))

    def test_new_abilities(self):
        for code, (base, want) in NEW_ABILITIES.items():
            with self.subTest(ability=code):
                self.assertEqual(fields(Stack.w3a, code)["_base"], base)
                self.assertEqual(Counter(Stack.ability(code)), Counter({(k, float(v)): 1 for k, v in want.items()}))

    def test_ops_touch_only_the_catalogue(self):
        ops = json.loads((OPS / "feat-item-refactor_w3t.json").read_text(encoding="utf-8"))
        self.assertEqual({op["obj"] for op in ops}, set(CATALOGUE) | CHANGED_BY_BOSS_UNIQUES)
        self.assertEqual({(op["op"], op["field"]) for op in ops}, {("set", "iabi"), ("set", "ides"), ("set", "utub")})
        created = [op["obj"] for op in json.loads((OPS / "feat-item-refactor_w3a.json").read_text(encoding="utf-8")) if op["op"] == "new"]
        self.assertEqual(created, list(NEW_ABILITIES))

    def test_scripted_rows_follow_the_catalogue(self):
        kept = {"I000", "I00B", "I00H", "I02G", "I02M", "I514"} | UNIQUE_ROWS
        for code, row in Stack.rows.items():
            with self.subTest(item=code):
                if code in CATALOGUE:
                    want = {item_style.STAT_KEYS[name]: v / 100 for name, v in CATALOGUE[code] if name in item_style.STAT_KEYS}
                    self.assertEqual(row, want)
                else:
                    self.assertIn(code, kept)


class AutotestTable(unittest.TestCase):
    def test_in_game_table_equals_the_map(self):
        text = (ROOT / "autotest/tests/item_refactor.lua").read_text(encoding="utf-8")
        rows = re.findall(r'\{code = "(\w{4})", level = (\d+), abilities = \{([^}]*)\}, stats = \{([^}]*)\}\}', text)
        self.assertEqual([code for code, *_ in rows if code not in CHANGED_BY_BOSS_UNIQUES], list(CATALOGUE))
        for code, level, abilities, stats in rows:
            item = fields(Stack.w3t, code)
            with self.subTest(item=code):
                self.assertEqual(int(level), item[("ihtp", 0)])
                self.assertEqual(re.findall(r'"(\w{4})"', abilities), [a for a in item.get(("iabi", 0), "").split(",") if a])
                self.assertEqual({k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", stats)}, Stack.rows.get(code, {}))


def set_rows():
    text = (ROOT / "src/systems/item_sets.lua").read_text(encoding="utf-8")
    out = {}
    for name, body in re.findall(r'\{name = "([^"]+)", (.*?)\}\},?\n', text, re.S):
        tiers = {}
        for n, codes in re.findall(r'\[(\d)\] = (\{[^}]*\}|"\w+")', re.search(r"tiers = \{(.*?\})\}", body + "}}").group(1)):
            tiers[int(n)] = re.findall(r'"(\w+)"', codes)
        stats = {int(n): item_style.item_stat_rows(f'Stats.define("XXXX", {{{values}}})')["XXXX"]
                 for n, values in re.findall(r"\[(\d)\] = \{([^}]*)\}", (re.search(r"stats = \{(.*)", body) or [None, ""])[1])}
        out[name] = {"buffs": re.findall(r'"(\w+)"', re.search(r"buffs = \{([^}]*)\}", body).group(1)), "tiers": tiers, "stats": stats}
    return out


class SetTiers(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = set_rows()
        _, cls.w3h = objedit.load(str(MAP / "war3map.w3h"))

    def test_rows_parsed(self):
        self.assertEqual(len(self.rows), 13)
        self.assertEqual(self.rows["Ghoulhide"]["tiers"], {2: ["A5IN"], 3: ["A5IP", "A5IQ"]})

    def test_changed_tiers_give_the_new_line(self):
        for (name, pieces), line in TIERS.items():
            row = self.rows[name]
            with self.subTest(set=name, pieces=pieces):
                given = [s for code in row["tiers"].get(pieces, []) for s in Stack.ability(code)]
                given += [(NAMES[key], round(v * 100, 6)) for key, v in row["stats"].get(pieces, {}).items()]
                self.assertEqual(Counter(given), Counter(line))
                vp = sum(item_style.PRICES[stat] * v for stat, v in line)
                self.assertTrue(95 <= vp <= 115, f"{name} {pieces}: {vp} VP")

    def test_buff_texts_show_the_new_line(self):
        for (name, pieces), line in TIERS.items():
            want = ", ".join(f"|cff00f000+{v:g}{'%' if stat in item_style.PERCENT else ''}|r {stat}" for stat, v in line)
            for buff in self.rows[name]["buffs"]:
                text = fields(self.w3h, buff)[("fube", 0)]
                with self.subTest(buff=buff):
                    segment = [s for s in text.split("|n") if f"{pieces} items:" in s]
                    self.assertEqual(len(segment), 1)
                    self.assertTrue(segment[0].endswith("|r " + want), segment[0])

    def test_ops_touch_only_the_changed_tiers(self):
        ops = json.loads((OPS / "feat-item-refactor_w3h.json").read_text(encoding="utf-8"))
        want = {b for name, _ in TIERS for b in self.rows[name]["buffs"]}
        self.assertEqual({op["obj"] for op in ops}, want)
        self.assertEqual({op["field"] for op in ops}, {"fube"})


if __name__ == "__main__":
    unittest.main(verbosity=0)
