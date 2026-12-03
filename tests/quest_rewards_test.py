import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

MAP = ROOT / "map"
VP = {"Iatt": 3, "Istr": 4, "Iagi": 4, "Iint": 4, "Ilif": 0.3, "Iman": 0.4, "Ihpr": 5, "Imrp": 15, "Imvb": 10, "Idef": 15}
BASE_DEFAULTS = {("AIbm", "Iman", 1): 250, ("AIl1", "Ilif", 1): 200}
TEXTS = objedit.wts_texts((MAP / "war3map.wts").read_bytes())

REWARDS = {
    "I588": ("Roadwarden Bulwark", "Charged", 2),
    "I589": ("Highwayman's Dirk", "Charged", 1),
    "I58A": ("Exile's Prayer Orb", "Charged", 2),
    "I58B": ("Exile's Vestments", "Permanent", 1),
    "I58C": ("Highwayman's Gloves", "PowerUp", None),
    "I58D": ("Roadwarden Hauberk", "Permanent", 1),
}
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
                elif fid == "Isx1":
                    total += 1000 * v
                    numbers.append(f"{round(v * 100)}%")
        for v in self.power.get(code, {}).values():
            total += 1000 * v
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

    def test_save_numbers(self):
        items = saved_items()
        for offset, code in enumerate(REWARDS):
            self.assertEqual(items.index(code) + 1, 190 + offset, code)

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
