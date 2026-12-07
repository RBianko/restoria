import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import item_style  # noqa: E402
import objedit  # noqa: E402

MAP = ROOT / "map"
OPS = ROOT / "tools" / "objops"
TEXTS = objedit.wts_texts((MAP / "war3map.wts").read_bytes())
SABRE = "I597"
VP = {"Iatt": 3, "Istr": 4, "Iagi": 4, "Iint": 4}
ABILITIES = {
    "A05V": ("AItc", {"Iatt": 30}),
    "A05W": ("AIx4", {"Istr": 12, "Iagi": 0, "Iint": 0}),
    "A060": ("AIsx", {"Isx1": 0.03}),
}
TOOLTIP = ["Weapons", "Unique", "[Stats]", "+30 Damage", "+12 Strength", "+3% Attack Speed",
           "[Parry] 10% chance to avoid an attack."]


def fields(f, obj):
    o = objedit.find_object(f, obj)
    out = {"_base": objedit.show_id(o.oid)}
    for _flag, mods in o.sets:
        for m in mods:
            n = objedit.trigstr_id(m.value) if m.type == 3 else None
            out[(objedit.show_id(m.fid), m.lvl or 0)] = TEXTS[n] if n is not None else m.value
    return out


def unique_items():
    text = (ROOT / "src/systems/items.lua").read_text(encoding="utf-8")
    return re.findall(r'"(\w{4})"', re.search(r"local UNIQUE_ITEMS = \{(.*?)\}", text).group(1))


class Sabre(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, items = objedit.load(str(MAP / "war3map.w3t"))
        _, abilities = objedit.load(str(MAP / "war3map.w3a"))
        cls.item = fields(items, SABRE)
        cls.like = fields(items, "I03Y")
        cls.abilities = {code: fields(abilities, code) for code in ABILITIES}

    def test_item_fields(self):
        item = self.item
        self.assertEqual(item["_base"], "stwa")
        self.assertEqual(item[("unam", 0)], "|cffff8000Cospar's Gilded Sabre|r (35th level)")
        self.assertEqual(item[("utip", 0)], item[("unam", 0)])
        self.assertEqual(item[("ihtp", 0)], 35)
        self.assertEqual(item[("igol", 0)], 4000)
        for field in ("icla", "ilev", "ilvo", "ipaw", "isel"):
            self.assertEqual(item[(field, 0)], self.like[(field, 0)], f"{field} as on Frostrage")
        self.assertEqual((item[("icla", 0)], item[("ilev", 0)]), ("Charged", 1), "one-hand weapon slot")
        self.assertEqual(item[("iico", 0)], "ReplaceableTextures\\CommandButtons\\BTNBladeoftheCrimsonHeart.blp")
        self.assertNotIn(("ifil", 0), item, "the ground model is the stock one, as on the other uniques")

    def test_tooltip(self):
        for field in ("ides", "utub"):
            lines = [item_style.strip_colors(l).strip() for l in self.item[(field, 0)].split("|n")]
            self.assertEqual(lines, TOOLTIP, field)

    def test_parry_is_the_stat(self):
        _, abilities = objedit.load(str(MAP / "war3map.w3a"))
        with self.assertRaises(objedit.EditError):
            objedit.find_object(abilities, "A59L")
        rows = re.findall(r'Stats\.define\("I597", \{(.*?)\}\)', (ROOT / "src/systems/item_stats.lua").read_text(encoding="utf-8"))
        self.assertEqual(rows, ["parry = 0.10"], "the Parry line is the parry stat, not the engine's item evasion")

    def test_abilities_give_exactly_the_three_stat_effects(self):
        self.assertEqual(self.item[("iabi", 0)].split(","), list(ABILITIES))
        for code, (base, values) in ABILITIES.items():
            a = self.abilities[code]
            self.assertEqual(a["_base"], base, code)
            data = {key for key in a if key != "_base" and key[0] not in ("anam", "ansf")}
            self.assertEqual(data, {(f, 1) for f in values}, f"{code} fields")
            for fid, want in values.items():
                self.assertAlmostEqual(a[(fid, 1)], want, places=5, msg=f"{code} {fid}")

    def test_value_points(self):
        total = 0.0
        for code, (_, values) in ABILITIES.items():
            for fid, v in values.items():
                total += VP.get(fid, 0) * v + (1000 * v if fid == "Isx1" else 0)
        self.assertAlmostEqual(total, 168, places=3)
        budget = 10 + 4 * (35 + 5)
        self.assertTrue(budget * 0.9 <= total <= budget * 1.1, f"{total} VP outside the unique window of {budget}")
        self.assertTrue(151 <= total <= 185, f"{total} VP outside the design window")

    def test_style(self):
        data = item_style.Data()
        self.assertEqual(data.quality(SABRE), "legendary")
        problems = [p for p in item_style.lint(data) if p.startswith(SABRE)]
        self.assertEqual(problems, [])

    def test_unique_and_saved(self):
        self.assertIn(SABRE, unique_items())
        text = (ROOT / "src/systems/save_load/save_load.lua").read_text(encoding="utf-8")
        saved = re.findall(r'"(\w{4})"', text[text.index("local ITEM_TYPES = {"):text.index("SaveLoad.ITEM_TYPES")])
        self.assertEqual(saved.index(SABRE) + 1, 203)

    def test_cospar_unique_group(self):
        _, bosses = item_style.drop_tables((ROOT / "src/systems/drops.lua").read_text(encoding="utf-8"))
        groups = {name: rest for name, *rest in bosses["cospar"]}
        self.assertEqual(groups["unique"], ["chance", 12.0, False, [(SABRE, 1.0, 1)]])
        dropped_by = [boss for boss, row in bosses.items() for *_, items in row for code, _, _ in items if code == SABRE]
        self.assertEqual(dropped_by, ["cospar"])

    def test_ops_files_create_only_the_sabre_objects(self):
        created = {ext: [op["obj"] for op in json.loads((OPS / f"feat-cospar-sabre_{ext}.json").read_text(encoding="utf-8"))
                         if op["op"] == "new"] for ext in ("w3a", "w3t")}
        self.assertEqual(created, {"w3a": ["A59L"], "w3t": [SABRE]})
        for ext in ("w3a", "w3t"):
            touched = {op["obj"] for op in json.loads((OPS / f"feat-cospar-sabre_{ext}.json").read_text(encoding="utf-8"))}
            self.assertEqual(touched, set(created[ext]), ext)


if __name__ == "__main__":
    unittest.main(verbosity=0)
