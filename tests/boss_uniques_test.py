import json
import re
import sys
import unittest
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import item_style  # noqa: E402
import objedit  # noqa: E402
from item_refactor_test import Stack, fields  # noqa: E402

MAP = ROOT / "map"
OPS = ROOT / "tools" / "objops"
ICONS = "ReplaceableTextures\\CommandButtons\\"
LUA = (ROOT / "src/systems/unique_items.lua").read_text(encoding="utf-8")
SLOTS = {"Neck": ("PowerUp", 2), "Ring": ("PowerUp", 1), "Breast": ("Permanent", 1), "Left Hand": ("Charged", 2),
         "Weapons": ("Charged", 1), "Two-Handed": ("Charged", 3)}

# The design's line per unique: slot, level, gold, icon, stat lines, effect, the active (Lua table, target type, range).
UNIQUES = {
    "I598": dict(name="Fang of the Predator", slot="Neck", level=5, gold=800, icon=ICONS + "BTNNecklace.blp",
                 lines=["+4 Strength", "+2% Critical Chance"], effect="Go for the Throat", boss="vulfern"),
    "I599": dict(name="Bernaoz's Ancient Hide", slot="Breast", level=10, gold=1100, icon=ICONS + "BTNImprovedReinforcedHides.blp",
                 lines=["+2 Armor", "+50 Health", "+3% Parry"], effect="Ancient Roar", boss="bernaoz",
                 active=dict(table="ROAR", ability="A3U4", target=0, cooldown=30, order="stampede")),
    "I59A": dict(name="Taro'zulag's Voodoo Fetish", slot="Left Hand", level=12, gold=1200, icon=ICONS + "BTNBigBadVoodooSpell.blp",
                 lines=["+5% Heal Power", "+2% Spell Critical Chance"], effect="Bloodlust", boss="taro"),
    "I02P": dict(name="Sting of Amatista", slot="Neck", level=20, gold=1300, icon=ICONS + "BTNEnvenomedSpear.blp",
                 lines=["+10 Damage", "+12 Agility", "+3% Critical Chance"], effect="Queen's Web", boss="amatista",
                 active=dict(table="WEB", ability="A3U5", target=1, range=600, cooldown=20, order="web")),
    "I59B": dict(name="Noaru's Singing Orb", slot="Left Hand", level=27, gold=3000, icon=ICONS + "BTNEnchantedGemstone.blp",
                 lines=["+7% Spell Power", "+6 Intelligence", "+12% Casting Speed", "+100% Mana Regeneration"], effect="Arcane Step", boss="noaru",
                 active=dict(table="STEP", ability="A3U6", target=2, range=500, cooldown=25, order="volcano")),
    "I597": dict(name="Cospar's Gilded Sabre", slot="Weapons", level=35, gold=4000, icon=ICONS + "BTNBladeoftheCrimsonHeart.blp",
                 lines=["+30 Damage", "+10 Strength", "+6% Critical Chance"], effect="Duel", boss="cospar",
                 active=dict(table="DUEL", ability="A3U0", target=1, range=600, cooldown=30, order="devour")),
    "I03W": dict(name="Seal of the Demoness", slot="Ring", level=37, gold=4000, icon=ICONS + "BTNRingVioletSpider.blp",
                 lines=["+8% Spell Power", "+12 Intelligence", "+5% Spell Critical Chance", "+10% Casting Speed"], effect="Hush",
                 boss="askara"),
    "I03X": dict(name="Collar of the Hound", slot="Neck", level=41, gold=4000, icon=ICONS + "BTNAmuletOftheWild.blp",
                 lines=["+15 Agility", "+250 Health", "+6% Attack Speed"], effect="Call of the Pack", boss="cronk"),
    "I03Y": dict(name="Frostrage, Axe of Balar", slot="Weapons", level=45, gold=4000, icon=ICONS + "BTNFrostMourne.blp",
                 lines=["+40 Damage", "+15 Strength", "+3 Armor"], effect="Frostbite", boss="balar"),
    "I520": dict(name="Heartwood of Grif", slot="Left Hand", level=55, gold=5000, icon=ICONS + "BTNNatureTouchGrow.blp",
                 lines=["+10% Heal Power", "+15 Intelligence", "+7% Spell Critical Chance", "+100 Health"], effect="Living Sap",
                 boss="grif"),
    "I521": dict(name="Ring of the Withered Grove", slot="Ring", level=55, gold=5000, icon=ICONS + "BTNRingGreen.blp",
                 lines=["+10 All Stats", "+300 Health", "+8% Dodge"], effect="Barkskin", boss="grif"),
    "I522": dict(name="Rootrender, Grif's Splinter", slot="Two-Handed", level=55, gold=5000, icon="war3mapImported\\BTNskillicon_bigstrike.blp",
                 lines=["+80 Damage", "+20 Strength", "+9% Critical Chance", "+30% Critical Damage"], effect="Splinter", boss="grif"),
}
UNIQUE_CHANCES = {"balar": 8.0, "grif": 22.4}
FRESH_ICONS =["I598", "I599", "I59A", "I59B", "I597", "I02P"]
NEW_ABILITIES = {"A3U1": ("AIx4", [("Strength", 4.0)]), "A3U2": ("AItc", [("Damage", 10.0)]), "A3U3": ("AIx4", [("Intelligence", 6.0)])}
STOCK_ORDER_BASES = {"devour": "Adev", "stampede": "ANst", "web": "Aweb", "volcano": "ANvc"}


def parse_lines(lines):
    return [(name, value) for name, value, _ in item_style.stat_lines(lines)]


def unique_items():
    text = (ROOT / "src/systems/items.lua").read_text(encoding="utf-8")
    return re.findall(r'"(\w{4})"', re.search(r"local UNIQUE_ITEMS = \{(.*?)\}", text).group(1))


def saved_items():
    text = (ROOT / "src/systems/save_load/save_load.lua").read_text(encoding="utf-8")
    return re.findall(r'"(\w{4})"', text[text.index("local ITEM_TYPES = {"):text.index("SaveLoad.ITEM_TYPES")])


def lua_table(name):
    body = re.search(r"\t" + name + r" = \{(.*?)\},\n", LUA).group(1)
    return {k: (v.strip('"') if v.startswith('"') else float(v)) for k, v in re.findall(r'(\w+) = ("\w+"|[\d.]+)', body)}


class Uniques(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.style = item_style.Data()
        cls.items = {code: fields(Stack.w3t, code) for code in UNIQUES}

    def test_item_fields(self):
        for code, want in UNIQUES.items():
            item = self.items[code]
            with self.subTest(item=code):
                self.assertEqual(item["_base"], "stwa")
                suffix = "st" if want["level"] % 10 == 1 and want["level"] != 11 else "th"
                self.assertEqual(item_style.strip_colors(item[("unam", 0)]), f"{want['name']} ({want['level']}{suffix} level)")
                self.assertEqual(item[("utip", 0)], item[("unam", 0)])
                self.assertEqual(self.style.quality(code), "legendary")
                self.assertEqual(item[("ihtp", 0)], want["level"])
                self.assertEqual(item[("igol", 0)], want["gold"])
                self.assertEqual(item[("iico", 0)], want["icon"])
                self.assertEqual((item[("icla", 0)], item[("ilev", 0)]), SLOTS[want["slot"]])

    def test_tooltip(self):
        for code, want in UNIQUES.items():
            item = self.items[code]
            with self.subTest(item=code):
                self.assertEqual(item[("utub", 0)], item[("ides", 0)])
                lines = self.style.tooltip_lines(code)
                self.assertEqual(lines[:3], [want["slot"], "Unique", "[Stats]"])
                self.assertEqual(lines[3:3 + len(want["lines"])], want["lines"])
                effects = item_style.effect_lines(lines)
                self.assertEqual(len(effects), 1)
                self.assertTrue(effects[0].startswith(f"[{want['effect']}] "), effects)
                self.assertEqual([l for l in lines if item_style.EFFECT_STAT.match(l)], [])

    def test_abilities_and_rows_give_the_tooltip_lines(self):
        for code, want in UNIQUES.items():
            with self.subTest(item=code):
                effects = {want.get("active", {}).get("ability"), "A06J", "AIob"}
                given = []
                for ability in filter(None, self.items[code].get(("iabi", 0), "").split(",")):
                    if ability not in effects:
                        given += Stack.ability(ability)
                names = {key: name for name, key in item_style.STAT_KEYS.items()}
                given += [(names[key], round(value * 100, 6)) for key, value in Stack.rows.get(code, {}).items()]
                self.assertEqual(Counter(given), Counter(parse_lines(want["lines"])))

    def test_unique_rules(self):
        for code, want in UNIQUES.items():
            lines = self.style.tooltip_lines(code)
            with self.subTest(item=code):
                self.assertTrue(item_style.unique_signature(want["level"], self.style.slot(code), lines))
                total = item_style.budget(want["level"], self.style.slot(code), True)
                low, high = item_style.window(total)
                high = max(high, item_style.UNIQUE_REPRICE.get(code, 0))
                vp = item_style.value_points(item_style.stat_lines(lines))
                self.assertTrue(low - 1e-6 <= vp <= high + 1e-6, f"{vp} VP outside {low}-{high}")
                self.assertEqual([p for p in item_style.lint(self.style) if p.startswith(code)], [])

    def test_icons_of_the_boss_uniques_are_used_once(self):
        used = Counter(o.get("iico") for o in self.style.items.values())
        for code in FRESH_ICONS:
            self.assertEqual(used[UNIQUES[code]["icon"]], 1, code)

    def test_actives(self):
        _, w3a = objedit.load(str(MAP / "war3map.w3a"))
        orders = Counter()
        bases = set()
        for o in w3a.objects():
            bases.add(objedit.show_id(o.oid))
            for _flag, mods in o.sets:
                for m in mods:
                    if objedit.show_id(m.fid) == "Ncl6" and m.lvl == 1:
                        orders[m.value] += 1
        for code, want in UNIQUES.items():
            if "active" not in want:
                continue
            a = want["active"]
            item, ability = self.items[code], fields(w3a, a["ability"])
            with self.subTest(item=code):
                self.assertEqual((item[("iusa", 0)], item[("icid", 0)]), (1, a["ability"]))
                self.assertIn(a["ability"], item[("iabi", 0)].split(","))
                self.assertEqual(ability["_base"], "ANcl")
                self.assertEqual((ability[("aher", 0)], ability[("aite", 0)], ability[("alev", 0)]), (0, 1, 1))
                self.assertEqual([ability[(f, 0)] for f in ("acat", "atat", "aeat")], ["", "", ""])
                self.assertEqual([ability[(f"Ncl{i}", 1)] for i in range(1, 7)], [0.0, a["target"], 1, 0.0, 0, a["order"]])
                self.assertEqual(ability[("amcs", 1)], 0)
                self.assertEqual(ability[("acdn", 1)], a["cooldown"])
                if "range" in a:
                    self.assertEqual(ability[("aran", 1)], a["range"])
                self.assertEqual(orders[a["order"]], 1, "order string used by another ability")
                self.assertNotIn(STOCK_ORDER_BASES[a["order"]], bases)
                self.assertIn(f"Cooldown: {a['cooldown']} sec.", self.style.tooltip_lines(code))
                table = lua_table(a["table"])
                self.assertEqual((table["ability"], table["cooldown"]), (a["ability"], a["cooldown"]))
                if "range" in a:
                    self.assertEqual(table["range"], a["range"])

    def test_unique_and_saved(self):
        self.assertEqual(set(unique_items()), set(UNIQUES))
        saved = saved_items()
        for code in UNIQUES:
            self.assertIn(code, saved)
        self.assertEqual(saved.index("I597") + 1, 203)
        self.assertEqual(saved[203:207], ["I598", "I599", "I59A", "I59B"])

    def test_new_bonus_abilities(self):
        for code, (base, lines) in NEW_ABILITIES.items():
            with self.subTest(ability=code):
                self.assertEqual(fields(Stack.w3a, code)["_base"], base)
                self.assertEqual(Stack.ability(code), lines)
        stats = (ROOT / "src/core/stats.lua").read_text(encoding="utf-8")
        self.assertIn('"A3U2"', stats[stats.index("attackBonusAbilities"):stats.index("isAttackBonus")])

    def test_sting_left_the_normal_pool(self):
        _, bosses = item_style.drop_tables((ROOT / "src/systems/drops.lua").read_text(encoding="utf-8"))
        gear = {name: rest for name, *rest in bosses["amatista"]}["gear"]
        self.assertEqual([c for c, _, _ in gear[-1]], ["I02I", "I01E", "I024", "I026", "I02N"])
        self.assertEqual(Stack.ability("A046"), [("Health", -75.0)])
        self.assertNotIn("A046", self.items["I02P"][("iabi", 0)])

    def test_one_unique_group_per_boss(self):
        _, bosses = item_style.drop_tables((ROOT / "src/systems/drops.lua").read_text(encoding="utf-8"))
        by_boss = {}
        for code, want in UNIQUES.items():
            by_boss.setdefault(want["boss"], []).append(code)
        self.assertEqual(set(by_boss), set(bosses), "every boss has a unique")
        for boss, codes in by_boss.items():
            with self.subTest(boss=boss):
                groups = {name: rest for name, *rest in bosses[boss]}
                kind, chance, scaled, entries = groups["unique"]
                self.assertEqual((kind, scaled), ("chance", False))
                self.assertEqual(chance, UNIQUE_CHANCES.get(boss, 9.6))
                self.assertEqual(sorted(c for c, _, _ in entries), sorted(codes))
        for boss, row in bosses.items():
            for name, *_, entries in row:
                for c, _, _ in entries:
                    if c in UNIQUES:
                        self.assertEqual((boss, name), (UNIQUES[c]["boss"], "unique"), c)

    def test_ops_files_touch_only_these_objects(self):
        touched = {}
        for ext in ("w3a", "w3t"):
            touched[ext] = {op["obj"] for op in json.loads((OPS / f"feat-boss-uniques_{ext}.json").read_text(encoding="utf-8"))}
        self.assertLessEqual(touched["w3t"], set(UNIQUES))
        self.assertTrue(all(re.fullmatch(r"A3U[0-9A-F]", a) for a in touched["w3a"]), touched["w3a"])


if __name__ == "__main__":
    unittest.main(verbosity=0)
