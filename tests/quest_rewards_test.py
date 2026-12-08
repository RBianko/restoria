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
VP = {"Iatt": 3, "Istr": 4, "Iagi": 4, "Iint": 4, "Ilif": 0.3, "Iman": 0.4, "Ihpr": 5, "Imvb": 10, "Idef": 15}
PERCENT_VP = {"Isx1": 100 * item_style.PRICES["Attack Speed"], "Imrp": 100 * item_style.PRICES["Mana Regeneration"]}
BASE_DEFAULTS = {("AIbm", "Iman", 1): 250, ("AIl1", "Ilif", 1): 200}
POWER_VP = {key: 100 * item_style.PRICES[name] for name, key in item_style.STAT_KEYS.items()}
TEXTS = objedit.wts_texts((MAP / "war3map.wts").read_bytes())

REWARDS = {
    "I588": ("Roadwarden Bulwark", "Charged", 2),
    "I589": ("Highwayman's Dirk", "Charged", 1),
    "I58A": ("Exile's Prayer Orb", "Charged", 2),
    "I58B": ("Exile's Vestments", "Permanent", 1),
    "I58C": ("Highwayman's Gloves", "PowerUp", None),
    "I58D": ("Roadwarden Hauberk", "Permanent", 1),
}
CRAFTED = {
    "I590": ("Roadwarden Helm", "Permanent", 0, "Roadwarden"),
    "I591": ("Exile's Prayer Beads", "PowerUp", 2, "Exile's"),
    "I592": ("Highwayman's Softsteps", "Permanent", 2, "Highwayman's"),
}
SET_OF = {"I588": "Roadwarden", "I58D": "Roadwarden", "I58A": "Exile's", "I58B": "Exile's", "I589": "Highwayman's", "I58C": "Highwayman's"}
RECIPES = {"I593": ("I590", "Head", "Steel", 4), "I594": ("I591", "Neck", "Cloth", 3), "I595": ("I592", "Shoes", "Leather", 4)}
# Item move speed bonuses take the highest, so A598 counts only what it adds over the Softsteps' A078.
TIERS = {
    "Roadwarden": ("B590", {2: (["A590", "A591"], {}), 3: (["A592", "A593"], {})}),
    "Exile's": ("B593", {2: (["A594"], {"healPower": 0.04}), 3: ([], {"spellPower": 0.03, "healPower": 0.03})}),
    "Highwayman's": ("B596", {2: (["A595", "A596"], {}), 3: (["A597", "A598"], {})}),
}
MOVE_SPEED_OVERLAP = {"A598": 5}
ROLLS = {"bc_cospar": [("I588", 10), ("I589", 10), ("I58A", 10)], "bc_draenei": [("I58B", 15)],
         "bc_wanted": [("I58C", 15)], "bc_goods": [("I58D", 15)]}


def fields(f, obj):
    o = objedit.find_object(f, obj)
    base = objedit.show_id(o.oid)
    out = {(fid, lvl): v for (b, fid, lvl), v in BASE_DEFAULTS.items() if b == base}
    for _flag, mods in o.sets:
        for m in mods:
            n = objedit.trigstr_id(m.value) if m.type == 3 else None
            out[(objedit.show_id(m.fid), m.lvl or 0)] = TEXTS[n] if n is not None else m.value
    return out


def saved_items():
    text = (ROOT / "src/systems/save_load/save_load.lua").read_text(encoding="utf-8")
    return re.findall(r'"(\w{4})"', text[text.index("local ITEM_TYPES = {"):text.index("SaveLoad.ITEM_TYPES")])


def quest_rows():
    rows = {}
    for path in sorted((ROOT / "src/quests").glob("*.lua")):
        for body in re.findall(r"QuestKit\.define\{(.*?)\n\}", path.read_text(encoding="utf-8"), re.S):
            qid = re.search(r'id = "(\w+)"', body).group(1)
            items = re.search(r"\titems = \{(.*)\},\n", body)
            rows[qid] = [(c, float(n)) for c, n in re.findall(r'\{"(\w{4})", ([\d.]+)\}', items.group(1))] if items else []
    return rows


class BanditRewardItems(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, cls.items = objedit.load(str(MAP / "war3map.w3t"))
        _, cls.abilities = objedit.load(str(MAP / "war3map.w3a"))
        cls.power = {}
        for code, body in re.findall(r'Stats\.define\("(\w{4})", \{([^}]*)\}\)', (ROOT / "src/systems/item_stats.lua").read_text()):
            cls.power[code] = {k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", body)}

    def value_points(self, code, item):
        total, armor, numbers = 0.0, 0.0, []
        for ability in filter(None, item[("iabi", 0)].split(",")):
            a = fields(self.abilities, ability)
            for (fid, _lvl), v in a.items():
                if fid in VP and v:
                    total += VP[fid] * v
                    numbers.append(v)
                    armor += v if fid == "Idef" else 0
                elif fid in PERCENT_VP:
                    total += PERCENT_VP[fid] * v
                    numbers.append(f"{round(v * 100)}%")
        for stat, v in self.power.get(code, {}).items():
            total += POWER_VP[stat] * v
            numbers.append(f"{round(v * 100)}%")
        return total, armor, numbers

    def test_level_30_budget_slot_and_tooltip(self):
        for code, (name, cls_, slot) in REWARDS.items():
            item = fields(self.items, code)
            with self.subTest(item=code):
                self.assertEqual(item[("ihtp", 0)], 30)
                self.assertEqual(item[("unam", 0)], f"|cff0070dd{name}|r (30th level)")
                self.assertEqual(item[("utip", 0)], item[("unam", 0)])
                self.assertEqual(item[("icla", 0)], cls_)
                if slot is not None:
                    self.assertEqual(item[("ilev", 0)], slot)
                total, armor, numbers = self.value_points(code, item)
                self.assertGreaterEqual(total, 130 * 0.9 - 1e-6, f"{code} {total} VP")
                self.assertLessEqual(total, 130 * 1.1 + 1e-6, f"{code} {total} VP")
                self.assertLessEqual(armor, 30 // 5 + 2, f"{code} armor cap")
                for n in numbers:
                    shown = n if isinstance(n, str) else objedit.format_real(n) if isinstance(n, float) else str(n)
                    self.assertIn(f"+{shown}|r", item[("ides", 0)], f"{code} tooltip lacks +{shown}")
                self.assertEqual(item[("utub", 0)], item[("ides", 0)])

    def test_set_pieces(self):
        pieces = dict(SET_OF)
        for code, (_name, _cls, _slot, set_name) in CRAFTED.items():
            pieces[code] = set_name
        for code, set_name in pieces.items():
            item = fields(self.items, code)
            with self.subTest(item=code):
                self.assertTrue(item[("unam", 0)].startswith("|cff0070dd"), f"{code} is not rare")
                self.assertTrue(item[("ides", 0)].endswith(f"|n|cff999999Set: {set_name}|r"), f"{code} lacks its set line")
                self.assertEqual(item[("utub", 0)], item[("ides", 0)])
                self.assertEqual(item[("igol", 0)], 2200)

    def test_crafted_pieces_budget_slot_and_tooltip(self):
        for code, (name, cls_, slot, _set) in CRAFTED.items():
            item = fields(self.items, code)
            with self.subTest(item=code):
                self.assertEqual(item[("ihtp", 0)], 30)
                self.assertEqual(item[("unam", 0)], f"|cff0070dd{name}|r (30th level)")
                self.assertEqual(item[("utip", 0)], item[("unam", 0)])
                self.assertEqual(item[("icla", 0)], cls_)
                self.assertEqual(item[("ilev", 0)], slot)
                self.assertEqual(item[("ilvo", 0)], slot)
                total, armor, numbers = self.value_points(code, item)
                self.assertGreaterEqual(total, 130 * 0.9 - 1e-6, f"{code} {total} VP")
                self.assertLessEqual(total, 130 * 1.1 + 1e-6, f"{code} {total} VP")
                self.assertLessEqual(armor, 30 // 5 + 2, f"{code} armor cap")
                for n in numbers:
                    shown = n if isinstance(n, str) else objedit.format_real(n) if isinstance(n, float) else str(n)
                    self.assertIn(f"+{shown}|r", item[("ides", 0)], f"{code} tooltip lacks +{shown}")

    def test_recipes_and_seal(self):
        for code, (result, slot, material, count) in RECIPES.items():
            item = fields(self.items, code)
            name = CRAFTED[result][0]
            with self.subTest(item=code):
                self.assertEqual(objedit.show_id(objedit.find_object(self.items, code).oid), "iwbr")
                self.assertEqual(item[("unam", 0)], f"|cff66ccff[Recipe] {name}|r (30th level)")
                self.assertEqual(item[("igol", 0)], 1300)
                self.assertEqual(item[("ihtp", 0)], 1)
                text = item[("ides", 0)]
                self.assertTrue(text.startswith(f"|cff77bbff{slot}|r|n|cff999999Bounded|r"), text)
                self.assertIn("|cff4fad00Cospar's Seal|r - 1 pc.", text)
                self.assertIn(f"{material} - {count} pcs.", text)
        seal = fields(self.items, "I596")
        self.assertEqual(objedit.show_id(objedit.find_object(self.items, "I596").oid), "rat3")
        self.assertEqual(seal[("unam", 0)], "|cFF4FAD00Cospar's Seal|r")
        self.assertEqual((seal[("iuse", 0)], seal[("iper", 0)], seal[("igol", 0)]), (1, 1, 0))

    def test_set_tiers_budget_and_buff_text(self):
        _, buffs = objedit.load(str(MAP / "war3map.w3h"))
        for set_name, (first_buff, tiers) in TIERS.items():
            text = fields(buffs, first_buff)[("fube", 0)]
            for pieces, (abilities, power) in tiers.items():
                with self.subTest(set=set_name, pieces=pieces):
                    total = sum(POWER_VP[stat] * v for stat, v in power.items())
                    for ability in abilities:
                        for (fid, _lvl), v in fields(self.abilities, ability).items():
                            if fid in VP and v:
                                v -= MOVE_SPEED_OVERLAP.get(ability, 0) if fid == "Imvb" else 0
                                total += VP[fid] * v
                                self.assertIn(f"+{objedit.format_real(v) if isinstance(v, float) else v}|r", text, f"{ability} not in the set text")
                            elif fid == "Isx1":
                                total += 1000 * v
                                self.assertIn(f"+{round(v * 100)}%|r Attack Speed", text)
                    for stat, v in power.items():
                        self.assertIn(f"+{round(v * 100)}%|r {'Spell' if stat == 'spellPower' else 'Heal'} Power", text)
                    self.assertGreaterEqual(total, 65 * 0.9 - 1e-6, f"{set_name} {pieces} pieces {total} VP")
                    self.assertLessEqual(total, 65 * 1.1 + 1e-6, f"{set_name} {pieces} pieces {total} VP")

    def test_save_numbers(self):
        items = saved_items()
        for offset, code in enumerate(REWARDS):
            self.assertEqual(items.index(code) + 1, 190 + offset, code)
        for offset, code in enumerate(("I590", "I591", "I592", "I593", "I594", "I595", "I596")):
            self.assertEqual(items.index(code) + 1, 196 + offset, code)

    def test_quest_rolls(self):
        rows = quest_rows()
        for qid, want in ROLLS.items():
            self.assertEqual(rows[qid], [(c, float(n)) for c, n in want], qid)

    def test_every_quest_reward_exists_and_is_saved(self):
        saved = set(saved_items())
        exists = {o.user_id or o.key for o in self.items.objects()}
        for qid, entries in quest_rows().items():
            for code, _chance in entries:
                self.assertIn(code, exists, f"{qid} rolls missing {code}")
                self.assertIn(code, saved, f"{qid} rolls {code}, which save codes drop")


if __name__ == "__main__":
    unittest.main(verbosity=0)
