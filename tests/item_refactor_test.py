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
DESIGN_2 = (ROOT / "ai_docs/design/item_refactor_2.md").read_text(encoding="utf-8")
TEXTS = objedit.wts_texts((MAP / "war3map.wts").read_bytes())
NAMES = {key: name for name, key in item_style.STAT_KEYS.items()}
NEW_ABILITIES = {"A3R0": ("AIx4", {"Strength": 2, "Agility": 2}), "A3R1": ("AIx4", {"Agility": 20}),
                 "A3R2": ("AIrm", {"Mana Regeneration": 300})}
NEW_ABILITIES_2 = ["A3V" + c for c in "0123456789ABCDEFG"]
SET_ABILITY_VALUES_2 = {"A5IL": ("AIx4", {"Intelligence": 10}), "A5IM": ("AIrm", {"Mana Regeneration": 150}),
                        "A5IK": ("AIl1", {"Health": 200})}
GAINS = {"Damage": ["attack"], "Strength": ["str"], "Agility": ["agi"], "Intelligence": ["int"],
         "All Stats": ["str", "agi", "int"], "Armor": ["armor"], "Health": ["life"], "Mana": ["mana"],
         "Movement Speed": ["moveSpeed"], "Health Regeneration": ["lifeRegen"]}
FRACTIONS = {"Mana Regeneration": "manaRegen", "Attack Speed": "attackSpeed"}


def parse_line(text, units=False):
    out = []
    for s in text.split(", "):
        n, pct, name = re.fullmatch(r"\+(\d+)(%?) (.+)", s.strip()).groups()
        out.append((name, float(n) * (100 if units and name == "Mana Regeneration" and not pct else 1)))
    return out


def catalogue():
    section = DESIGN[DESIGN.index("## 2. Catalogue"):DESIGN.index("## 3.")]
    items = {code: parse_line(new, units=True) for code, new in
             re.findall(r"^\| `(\w{4})` [^|]*? \([^|]*\) \| .*? → \*\*(.*?)\*\* \|", section, re.M)}
    tiers = {(name, int(tier)): parse_line(new, units=True) for name, tier, new in
             re.findall(r"^\| ([A-Z][\w' ]+) \| (\d) \| .*? → \*\*(.*?)\*\* \|", section, re.M)}
    return items, tiers


ROW_2 = re.compile(r"^\| `(\w{4})` \| ([^|]+) \| (\d+) \| ([^|]+) \| ([^|]+) \| ([^|]+) \| \*\*(.*?)\*\* \| ([\d.]+) → ([\d.]+) \| "
                   r"(even|signature: [\w ]+) \|$", re.M)
UNCHANGED_2 = re.compile(r"`(\w{4})` [^`(]+ \(([^()]*?), (\d+) VP, (even|signature: [\w ]+)\)")


def catalogue_2():
    section = DESIGN_2[DESIGN_2.index("## 3. Catalogue"):DESIGN_2.index("## 4. Set tiers")]
    items = {m[0]: parse_line(m[6]) for m in ROW_2.findall(section)}
    tags = {m[0]: (int(m[2]), float(m[8]), m[9]) for m in ROW_2.findall(section)}
    unchanged = {}
    for line in re.findall(r"^Unchanged: (.*)$", section, re.M):
        for code, text, vp, tag in UNCHANGED_2.findall(line):
            unchanged[code] = parse_line(text)
            tags[code] = (None, float(vp), tag)
    tiers_section = DESIGN_2[DESIGN_2.index("## 4. Set tiers"):DESIGN_2.index("## 5.")]
    tiers = {(name, int(tier)): parse_line(new) for name, tier, new in
             re.findall(r"^\| ([A-Z][\w' ]+) \| (\d) \| .*? → \*\*(.*?)\*\* \|", tiers_section, re.M)}
    return items, unchanged, tags, tiers


CATALOGUE_1, TIERS_1 = catalogue()
CATALOGUE_2, UNCHANGED_2_LINES, TAGS_2, TIERS_2 = catalogue_2()
CHANGED_BY_BOSS_UNIQUES = {"I03W", "I522"}
UNIQUE_ROWS = set(re.findall(r'"(\w{4})"', re.search(r"local UNIQUE_ITEMS = \{(.*?)\}",
                                                         (ROOT / "src/systems/items.lua").read_text(encoding="utf-8")).group(1)))
CATALOGUE = {code: line for code, line in CATALOGUE_1.items() if code not in CHANGED_BY_BOSS_UNIQUES}
CATALOGUE.update(CATALOGUE_2)
TIERS = dict(TIERS_1)
TIERS.update(TIERS_2)
RETIRED_BY_ROUND_2 = {code for code in CATALOGUE_1 if code in CATALOGUE_2}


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


def gains_of(line):
    out = {}
    for name, value in line:
        if name in GAINS:
            for key in GAINS[name]:
                out[key] = out.get(key, 0) + value
        elif name in FRACTIONS:
            out[FRACTIONS[name]] = round(value / 100, 6)
    return out


class Stack:
    _, w3t = objedit.load(str(MAP / "war3map.w3t"))
    _, w3a = objedit.load(str(MAP / "war3map.w3a"))
    rows = item_stat_rows()
    bonuses = item_style.bonus_abilities()

    @classmethod
    def ability(cls, code):
        if code not in cls.bonuses:
            raise AssertionError(f"{code}: base {fields(cls.w3a, code)['_base']} is not an item bonus")
        return item_style.bonus_lines(*cls.bonuses[code])

    @classmethod
    def given(cls, code):
        item = fields(cls.w3t, code)
        out = []
        for ability in filter(None, item.get(("iabi", 0), "").split(",")):
            if ability != "A03H":
                out += cls.ability(ability)
        out += [(NAMES[key], round(v * 100, 6)) for key, v in cls.rows.get(code, {}).items()]
        return out


def tooltip_lines(code):
    return [item_style.strip_colors(l).strip() for l in fields(Stack.w3t, code)[("ides", 0)].split("|n")]


class Catalogue(unittest.TestCase):
    def test_design_tables_parsed(self):
        self.assertEqual(len(CATALOGUE_1), 54)
        self.assertEqual(set(TIERS_1), {("Ghoulhide", 2), ("Gravewatch Bulwark", 3)})
        counts = re.search(r"\| Total \| (\d+) \| (\d+) \| (\d+) \|", DESIGN).groups()
        self.assertEqual(int(counts[1]), len(CATALOGUE_1))
        changed, signature, scope = map(int, re.search(r"\*\*Changed: (\d+) items\. Signature: (\d+) of (\d+)\*\*", DESIGN_2).groups())
        self.assertEqual(len(CATALOGUE_2), changed)
        self.assertEqual(len(TAGS_2), scope)
        self.assertEqual(sum(1 for *_, tag in TAGS_2.values() if tag != "even"), signature)
        self.assertEqual(set(TIERS_2), {("Gravewatch Bulwark", 3), ("Mourning Weave", 3)})
        self.assertFalse(set(TAGS_2) & UNIQUE_ROWS)

    def test_every_item_gives_its_new_line(self):
        for code, line in CATALOGUE.items():
            with self.subTest(item=code):
                self.assertEqual(Counter(Stack.given(code)), Counter(line))

    def test_tooltips_show_the_new_line_in_order(self):
        for code, line in CATALOGUE.items():
            item = fields(Stack.w3t, code)
            with self.subTest(item=code):
                lines = tooltip_lines(code)
                self.assertEqual([(name, value) for name, value, _ in item_style.stat_lines(lines)], line)
                self.assertEqual([l for l in lines if item_style.NEGATIVE_LINE.match(l)], [])
                self.assertEqual(item[("utub", 0)], item[("ides", 0)])
                self.assertEqual(item[("utip", 0)], item[("unam", 0)])
                for name, _ in line:
                    self.assertNotIn(name, item_style.strip_colors(item[("unam", 0)]))

    def test_unchanged_items_keep_their_line(self):
        for code, line in UNCHANGED_2_LINES.items():
            with self.subTest(item=code):
                self.assertNotIn(code, CATALOGUE_2)
                self.assertEqual([(name, value) for name, value, _ in item_style.stat_lines(tooltip_lines(code))], line)

    def test_the_lint_derives_the_design_tags_and_value_points(self):
        style = item_style.Data()
        for code, (level, vp, tag) in TAGS_2.items():
            lines = style.tooltip_lines(code)
            with self.subTest(item=code):
                if level is not None:
                    self.assertEqual(style.level(code), level)
                self.assertEqual(item_style.item_tag(style.level(code), style.slot(code), lines), tag)
                self.assertAlmostEqual(item_style.value_points(item_style.stat_lines(lines)), vp)

    def test_mana_regeneration_is_a_percent_everywhere(self):
        style = item_style.Data()
        for code in sorted(style.items):
            for field in ("ides", "utub"):
                text = item_style.strip_colors(style.items[code].get(field) or "")
                with self.subTest(item=code, field=field):
                    self.assertEqual(re.findall(r"\+\d+(?:\.\d+)? Mana Regeneration", text), [])

    def test_new_abilities(self):
        for code, (base, want) in NEW_ABILITIES.items():
            with self.subTest(ability=code):
                self.assertEqual(fields(Stack.w3a, code)["_base"], base)
                self.assertEqual(Counter(Stack.ability(code)), Counter({(k, float(v)): 1 for k, v in want.items()}))

    def test_round_2_abilities_follow_the_design_table(self):
        section = DESIGN_2[DESIGN_2.index("### 6.1"):DESIGN_2.index("### 6.2")]
        table = re.findall(r"^\| (NEW-[\w]+) \| `(\w{4})` \((\w{4})\) \| (.*?) \| (.*?) \|$", section, re.M)
        self.assertEqual(len(table), len(NEW_ABILITIES_2))
        ids = {}
        for code, (placeholder, base, like, values, items) in zip(NEW_ABILITIES_2, table):
            ids[placeholder] = code
            with self.subTest(ability=code, placeholder=placeholder):
                a = fields(Stack.w3a, code)
                self.assertEqual(a["_base"], base)
                for fid, value in re.findall(r"`(\w{4})` ([\d.]+)", values):
                    self.assertAlmostEqual(a[(fid, 1)], float(value), places=5)
                for item in re.findall(r"I\w{3}", items):
                    self.assertIn(code, fields(Stack.w3t, item)[("iabi", 0)].split(","))
        for code, (base, want) in SET_ABILITY_VALUES_2.items():
            with self.subTest(ability=code):
                self.assertEqual(fields(Stack.w3a, code)["_base"], base)
                self.assertEqual(Counter(Stack.ability(code)), Counter({(k, float(v)): 1 for k, v in want.items()}))
        plan = DESIGN_2[DESIGN_2.index("### 6.2"):DESIGN_2.index("`src/systems/item_stats.lua` loses")]
        for code, iabi in re.findall(r"^\| `(\w{4})` \| ([^|]+?) \|", plan, re.M):
            want = sorted(ids.get(a.strip(), a.strip()) for a in re.sub(r"\(.*?\)", "", iabi).split(","))
            with self.subTest(item=code):
                self.assertEqual(sorted(fields(Stack.w3t, code)[("iabi", 0)].split(",")), want)

    def test_ops_touch_only_the_catalogue(self):
        ops = json.loads((OPS / "feat-item-refactor_w3t.json").read_text(encoding="utf-8"))
        self.assertEqual({op["obj"] for op in ops}, set(CATALOGUE_1))
        self.assertEqual({(op["op"], op["field"]) for op in ops}, {("set", "iabi"), ("set", "ides"), ("set", "utub")})
        created = [op["obj"] for op in json.loads((OPS / "feat-item-refactor_w3a.json").read_text(encoding="utf-8")) if op["op"] == "new"]
        self.assertEqual(created, list(NEW_ABILITIES))

    def test_round_2_ops_touch_only_its_catalogue(self):
        ops = json.loads((OPS / "feat-item-refactor-2_w3t.json").read_text(encoding="utf-8"))
        self.assertEqual({op["obj"] for op in ops}, set(CATALOGUE_2) | {"I59B"})
        self.assertEqual({(op["op"], op["field"]) for op in ops if op["obj"] != "I59B"}, {("set", "iabi"), ("set", "ides"), ("set", "utub")})
        self.assertEqual({op["field"] for op in ops if op["obj"] == "I59B"}, {"ides", "utub"})
        ops = json.loads((OPS / "feat-item-refactor-2_w3a.json").read_text(encoding="utf-8"))
        self.assertEqual([op["obj"] for op in ops if op["op"] == "new"], NEW_ABILITIES_2)
        self.assertEqual({op["obj"] for op in ops} - set(NEW_ABILITIES_2), set(SET_ABILITY_VALUES_2))

    def test_scripted_rows_follow_the_catalogue(self):
        kept = {"I02M"} | UNIQUE_ROWS
        for code, row in Stack.rows.items():
            with self.subTest(item=code):
                if code not in CATALOGUE:
                    self.assertIn(code, kept)
        for code, line in CATALOGUE.items():
            with self.subTest(item=code):
                want = {item_style.STAT_KEYS[name]: v / 100 for name, v in line if name in item_style.STAT_KEYS}
                self.assertEqual(Stack.rows.get(code, {}), want)


IR_ROW = re.compile(r'\{code = "(\w{4})", level = (\d+), abilities = \{([^}]*)\}, stats = \{([^}]*)\}, gains = \{([^}]*)\}\}')


def lua_numbers(text):
    return {k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", text)}


class AutotestTable(unittest.TestCase):
    def test_in_game_table_equals_the_map(self):
        text = (ROOT / "autotest/tests/item_refactor.lua").read_text(encoding="utf-8")
        text = re.search(r"\tIR_ITEMS = \{\n(.*?)\n\t\}\n", text, re.S).group(1)
        rows = IR_ROW.findall(text)
        self.assertEqual(len(rows), len(re.findall(r'\{code = "', text)))
        self.assertEqual([code for code, *_ in rows if code not in CHANGED_BY_BOSS_UNIQUES], list(CATALOGUE))
        for code, level, abilities, stats, gains in rows:
            item = fields(Stack.w3t, code)
            line = CATALOGUE.get(code) or [(n, v) for n, v, _ in item_style.stat_lines(tooltip_lines(code))]
            with self.subTest(item=code):
                self.assertEqual(int(level), item[("ihtp", 0)])
                self.assertEqual(re.findall(r'"(\w{4})"', abilities), [a for a in item.get(("iabi", 0), "").split(",") if a])
                self.assertEqual(lua_numbers(stats), Stack.rows.get(code, {}))
                self.assertEqual(lua_numbers(gains), gains_of(line))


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
        self.assertEqual(self.rows["Gravewatch Bulwark"]["tiers"], {2: ["A5IG", "A5IH"], 3: ["A5II", "A5IK"]})
        self.assertEqual(self.rows["Gravewatch Bulwark"]["stats"], {})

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
        for path, tiers in (("feat-item-refactor_w3h.json", TIERS_1), ("feat-item-refactor-2_w3h.json", TIERS_2)):
            ops = json.loads((OPS / path).read_text(encoding="utf-8"))
            want = {b for name, _ in tiers for b in self.rows[name]["buffs"]}
            with self.subTest(ops=path):
                self.assertEqual({op["obj"] for op in ops}, want)
                self.assertEqual({op["field"] for op in ops}, {"fube"})


if __name__ == "__main__":
    unittest.main(verbosity=0)
