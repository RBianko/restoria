import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import item_style  # noqa: E402
import objedit  # noqa: E402
import vault_items  # noqa: E402

MAP = ROOT / "map"
TEXTS = objedit.wts_texts((MAP / "war3map.wts").read_bytes())
CRAFTED_CREEP_MAX = 0.5


def objects(ext, originals=False):
    _, f = objedit.load(str(MAP / f"war3map.{ext}"))
    out = {}
    for o in f.objects():
        if o.table != "custom" and not originals:
            continue
        row = {"_base": objedit.show_id(o.oid)}
        for _flag, mods in o.sets:
            for m in mods:
                n = objedit.trigstr_id(m.value) if m.type == 3 else None
                row[objedit.show_id(m.fid)] = TEXTS[n] if n is not None else m.value
        out[o.user_id] = row
    return out


def lua(path):
    return (ROOT / path).read_text(encoding="utf-8")


def drop_rows():
    return item_style.drop_tables(lua("src/systems/drops.lua"))


def recipes():
    return {r: [(c, int(n)) for c, n in re.findall(r'\{"(\w+)", (\d+)\}', body)]
            for r, body in re.findall(r'\{result = "(\w+)", needs = \{(.*?)\}\},', lua("src/systems/craft.lua"))}


def quest_rewards():
    out = set()
    for path in sorted((ROOT / "src/quests").glob("*.lua")):
        for body in re.findall(r"\titems = \{(.*)\},\n", path.read_text(encoding="utf-8")):
            out |= set(re.findall(r'\{"(\w{4})", [\d.]+\}', body))
    return out


def set_items():
    out = []
    for body in re.findall(r'items = \{([^}]*)\}', lua("src/systems/item_sets.lua")):
        out += re.findall(r'"(\w+)"', body)
    return out


ITEMS = objects("w3t")
CREEPS, BOSSES = drop_rows()
RECIPES = recipes()
SETS = set_items()
RESOURCES = {code for code, o in ITEMS.items() if o["_base"] == "rat3"}


class Drops(unittest.TestCase):
    def test_rows_parsed(self):
        self.assertEqual(len(CREEPS), 21)
        zones, bosses = lua("src/systems/drops.lua").split("local BOSSES")
        self.assertEqual(sum(len(row) for row in CREEPS.values()), zones.count('{name = "'))
        self.assertTrue(all(items for row in CREEPS.values() for _, _, items in row))
        self.assertEqual(len(BOSSES), 10)
        self.assertEqual(sum(len(row) for row in BOSSES.values()), bosses.split("Chain.STEPS")[0].count('{name = "'))
        self.assertTrue(all(items for row in BOSSES.values() for *_, items in row))
        self.assertEqual(len(SETS), 39)

    def test_crafted_items_from_creeps_only_at_a_very_low_chance(self):
        for unit, row in CREEPS.items():
            for name, chance, items in row:
                for code, _ in items:
                    if code in RECIPES and code not in RESOURCES:
                        self.assertLessEqual(chance, CRAFTED_CREEP_MAX, f"{unit} drops crafted {code} in group {name} at {chance} %")

    def test_creep_groups_hold_one_kind_of_item(self):
        scrolls = {c for needs in RECIPES.values() for c, _ in needs if ITEMS[c]["_base"] == "iwbr"}

        def kind(code):
            if code in scrolls:
                return "recipes"
            if code in RECIPES and code not in RESOURCES:
                return "crafted"
            return "materials" if code in RESOURCES else "gear"
        for unit, row in CREEPS.items():
            for name, _, items in row:
                for code, _ in items:
                    want = {"resources": "materials", "elixirs": "gear"}.get(name, name)
                    self.assertEqual(kind(code), want, f"{unit} {code} sits in group {name}")

    def test_set_items_on_creeps_are_crafted_and_their_recipe_drops_too(self):
        dropped = {code for row in CREEPS.values() for _, _, items in row for code, _ in items}
        for unit, row in CREEPS.items():
            for code in {c for _, _, items in row for c, _ in items}:
                if code in SETS:
                    self.assertIn(code, RECIPES, f"{unit} drops set item {code} that has no recipe")
                    scroll = [c for c, _ in RECIPES[code] if ITEMS[c]["_base"] == "iwbr"]
                    self.assertTrue(set(scroll) & dropped, f"recipe of {code} drops from no creep")

    def test_every_dropped_item_exists_in_the_map(self):
        for unit, row in CREEPS.items():
            for _, _, items in row:
                for code, _ in items:
                    self.assertIn(code, ITEMS, f"{unit} drops {code}, not an item of war3map.w3t")
        for boss, row in BOSSES.items():
            for *_, items in row:
                for code, _, _ in items:
                    self.assertIn(code, ITEMS, f"{boss} drops {code}, not an item of war3map.w3t")

    def test_boss_groups_hold_one_kind_of_item(self):
        def kind(code):
            o = ITEMS[code]
            if "Unique" in STYLE.tooltip_lines(code):
                return "unique"
            if STYLE.is_equipment(code):
                return "gear"
            if o["_base"] == "iwbr":
                return "recipes"
            if o["_base"] == "texp" or item_style.bare_name(o["unam"]).startswith("Book of Profession"):
                return "books"
            return "materials" if code in RESOURCES else None
        for boss, row in BOSSES.items():
            names = [name for name, *_ in row]
            self.assertEqual(names[1:4], ["gear", "recipes", "books"], boss)
            for name, group_kind, _, scaled, items in row:
                self.assertEqual(scaled, name in ("always", "materials"), f"{boss} {name} scaled")
                if name == "gear":
                    self.assertGreaterEqual(len(items), 3, boss)
                for code, _, _ in items:
                    if name in ("gear", "recipes", "books", "materials", "unique"):
                        self.assertEqual(kind(code), name, f"{boss} {code} sits in group {name}")

    def test_no_boss_entry_above_the_boss_level(self):
        levels = {}
        for path in sorted((ROOT / "src/bosses").glob("*.lua")):
            for boss, level in re.findall(r'id = "(\w+)",.*?level = (\d+),', path.read_text(encoding="utf-8"), re.S):
                levels.setdefault(boss, int(level))
        # Scout's Staff became level 15 (the level in its name) after Taro's table was built on its old level 10.
        # Profession books need level 10 to carry; Vulfern (5) drops three, which the pet (hero level + 5) can pick up.
        above = {"askara": {"I03Q", "I03R", "I03S"}, "taro": {"I02G"}, "vulfern": {"I001", "I002", "I00Y"}}
        for boss, row in BOSSES.items():
            for *_, items in row:
                for code, _, _ in items:
                    if code in above.get(boss, set()):
                        continue
                    self.assertLessEqual(ITEMS[code].get("ihtp", 1), levels[boss], f"{boss} (level {levels[boss]}) drops {code}")

    def test_every_set_item_comes_from_a_boss_a_recipe_or_a_quest(self):
        boss_loot = {code for row in BOSSES.values() for *_, items in row for code, _, _ in items}
        rewards = quest_rewards()
        self.assertIn("I58D", rewards)
        for code in SETS:
            self.assertTrue(code in boss_loot or code in RECIPES or code in rewards, f"set item {code} has no source")


class Recipes(unittest.TestCase):
    def test_every_recipe_has_exactly_one_scroll(self):
        for result, needs in RECIPES.items():
            scrolls = [c for c, _ in needs if ITEMS[c]["_base"] == "iwbr"]
            self.assertEqual(len(scrolls), 1, f"{result} scrolls {scrolls}")
            name = ITEMS[scrolls[0]]["unam"]
            self.assertIn("[Recipe]", name, scrolls[0])

    def test_every_needed_item_exists(self):
        for result, needs in RECIPES.items():
            self.assertIn(result, ITEMS)
            for code, _ in needs:
                self.assertIn(code, ITEMS, f"{result} needs missing {code}")

    def test_scroll_text_lists_every_ingredient_count(self):
        for result in ("I03N", "I03R", "I03U", "I510", "I513", "I516", "I590", "I591", "I592"):
            needs = RECIPES[result]
            scroll = needs[0][0]
            text = re.sub(r"\|c\w{8}|\|r", "", ITEMS[scroll]["ides"])
            self.assertIn(re.sub(r"\|c\w{8}|\|r", "", ITEMS[result]["unam"]).split(" (")[0], ITEMS[scroll]["unam"])
            for code, count in needs[1:]:
                name = re.sub(r"^\(Resource\) ", "", re.sub(r"\|c\w{8}|\|r", "", ITEMS[code]["unam"])).strip()
                self.assertIn(f"{name} - {count} p", text, f"{scroll} lists {name}")


STYLE = item_style.Data()


class Quality(unittest.TestCase):
    def test_names_and_stat_words_follow_the_rules(self):
        self.assertEqual(item_style.lint(STYLE), [])

    def test_rule(self):
        self.assertEqual({STYLE.quality(c) for c in SETS}, {"rare"})
        for shop, goods in STYLE.shops.items():
            for code in goods:
                if STYLE.is_equipment(code) and "Unique" not in STYLE.tooltip_lines(code) and code not in SETS:
                    self.assertEqual(STYLE.quality(code), "common", f"{code} sold by {shop}")
        self.assertEqual(STYLE.quality("I03W"), "legendary")
        self.assertEqual(STYLE.quality("I502"), "uncommon")
        self.assertEqual(STYLE.quality("I00A"), "common")
        self.assertIsNone(STYLE.quality("I03I"))


class Glossary(unittest.TestCase):
    def test_stat_lines(self):
        cases = {
            "|cff00f000+5|r damage|n|cff00f000+3|r armor": "|cff00f000+5|r Damage|n|cff00f000+3|r Armor",
            "|cff00f000+5%|r attack speed|n+20 Attack|n+1 HP/s|n+75 MP": "|cff00f000+5%|r Attack Speed|n+20 Damage|n+1 Health Regeneration|n+75 Mana",
            "+3 Stats|n+10 running speed|n+5% of the attack rate|n+6% Spell power": "+3 All Stats|n+10 Movement Speed|n+5% Attack Speed|n+6% Spell Power",
            "Restores |cffffcc00300|r HP.": "Restores |cffffcc00300|r Health.",
            "|cffffcc00[Barkskin]|r Falling below |cffffcc0035%|r HP grants |cffffcc00+8|r armor": "|cffffcc00[Barkskin]|r Falling below |cffffcc0035%|r HP grants |cffffcc00+8|r armor",
            "Attacks slow the target's movement and attack speed.": "Attacks slow the target's movement and attack speed.",
            "|cff00f000+5%|r spell critical damage|n|cff00f000+4%|r critical damage|n|cff00f000+20|r damage":
                "|cff00f000+5%|r Spell Critical Damage|n|cff00f000+4%|r Critical Damage|n|cff00f000+20|r Damage",
            "+3% critical chance|n+3% Spell critical chance|n+10% casting speed|n+4% dodge|n+5% parry":
                "+3% Critical Chance|n+3% Spell Critical Chance|n+10% Casting Speed|n+4% Dodge|n+5% Parry",
            "|cffffcc00[Parry]|r 10% chance to avoid an attack.": "|cffffcc00[Parry]|r 10% chance to avoid an attack.",
        }
        for text, want in cases.items():
            self.assertEqual(item_style.glossary_text(text), want)
            self.assertEqual(item_style.glossary_problems(want), [])

    def test_glossary_doc_lists_every_name(self):
        doc = lua("ai_docs/style.md")
        for name, _ in item_style.GLOSSARY:
            self.assertIn(f"| {name} |", doc)


def stat_problems(lines, level=35, slot="one-hand", row=None):
    return item_style.item_stat_problems("TEST", level, slot, ["Weapons", "[Stats]", *lines], row or {})


class StatLines(unittest.TestCase):
    def test_real_data_passes(self):
        self.assertEqual(item_style.stats_lint(STYLE), [])

    def test_prices_and_limits(self):
        self.assertEqual({n: item_style.PRICES[n] for n in item_style.NEW_STATS},
                         {"Critical Chance": 8, "Critical Damage": 2, "Spell Critical Chance": 6, "Spell Critical Damage": 1.5,
                          "Casting Speed": 2, "Dodge": 5, "Parry": 5})
        cases = {("Critical Chance", 25): 4, ("Spell Critical Chance", 55): 7, ("Dodge", 39): 5, ("Parry", 40): 6,
                 ("Critical Damage", 25): 22, ("Spell Critical Damage", 55): 37, ("Casting Speed", 25): 10,
                 ("Casting Speed", 55): 16, ("Damage", 55): None}
        for (stat, level), want in cases.items():
            self.assertEqual(item_style.limit(stat, level), want, (stat, level))
        self.assertEqual(item_style.budget(35, "one-hand", True), 168)
        self.assertEqual(item_style.budget(55, "two-hand", True), 450)
        self.assertEqual(item_style.budget(25, "two-hand", False), 198)
        self.assertEqual(item_style.window(110), (99, 121))
        self.assertEqual(item_style.window(270), (250, 290))

    def test_a_good_line_passes(self):
        good = ["+30 Damage", "+4% Critical Chance", "+15% Critical Damage"]
        self.assertEqual(stat_problems(good, row={"critChance": 0.04, "critDamage": 0.15}), [])

    def test_violations_fail(self):
        row = {"critChance": 0.04, "critDamage": 0.15}
        cases = {
            "below level": (["+5 Damage", "+2% Critical Chance"], dict(level=20, row={"critChance": 0.02})),
            "stat lines": (["+50 Damage"], {}),
            "more than": (["+20 Damage", "+2% Critical Chance", "+10% Critical Damage", "+5% Parry"],
                          dict(row={"critChance": 0.02, "critDamage": 0.10, "parry": 0.05})),
            "not allowed": (["+30 Damage", "+4% Critical Chance", "+5% Dodge"], dict(row={"critChance": 0.04, "dodge": 0.05})),
            "above the signature limit": (["+30 Damage", "+11% Critical Chance"], dict(row={"critChance": 0.11})),
            "VP outside": (["+30 Damage", "+4% Critical Chance", "+30% Critical Damage"],
                           dict(row={"critChance": 0.04, "critDamage": 0.30})),
            "item_stats.lua gives": (["+30 Damage", "+4% Critical Chance", "+15% Critical Damage"], dict(row={"critChance": 0.04})),
            "percent sign": (["+30 Damage", "+4 Critical Chance", "+15% Critical Damage"], dict(row=row)),
            "Armor": (["+8 Armor", "+20 Damage"], dict(level=25, slot="shield slot")),
        }
        for want, (lines, kw) in cases.items():
            with self.subTest(want):
                problems = stat_problems(lines, **kw)
                self.assertTrue(any(want in p for p in problems), problems)

    def test_parry_only_on_shields_and_chests(self):
        self.assertEqual(stat_problems(["+4 Armor", "+100 Health", "+4% Parry"], level=25, slot="shield slot", row={"parry": 0.04}), [])
        chest = item_style.item_stat_problems("TEST", 30, "chest", ["Breast", "[Stats]", "+3 Armor", "+200 Health", "+5% Parry"], {"parry": 0.05})
        self.assertEqual(chest, [])
        bow = item_style.item_stat_problems("TEST", 35, "shield slot", ["Left Hand", "[Stats]", "+30 Damage", "+20 Agility", "+5% Parry"], {"parry": 0.05})
        self.assertTrue(any("not allowed" in p for p in bow), bow)
        arrows = item_style.item_stat_problems("TEST", 35, "main hand", ["Main Hand", "[Stats]", "+30 Damage", "+20 Agility", "+5% Parry"], {"parry": 0.05})
        self.assertTrue(any("not allowed" in p for p in arrows), arrows)
        gloves = stat_problems(["+20 Agility", "+5% Attack Speed", "+5% Parry"], slot="gloves", row={"parry": 0.05})
        self.assertTrue(any("not allowed" in p for p in gloves), gloves)
        for slot, head, lines in (("one-hand", "Weapons", ["+30 Damage", "+10 Strength", "+5% Parry"]),
                                  ("head", "Head", ["+5 Armor", "+8 Strength", "+5% Parry"]),
                                  ("belt", "Belt", ["+10 Strength", "+250 Health", "+4% Parry"])):
            problems = item_style.item_stat_problems("TEST", 35, slot, [head, "[Stats]", *lines], {"parry": 0.05})
            self.assertTrue(any("R6 Parry is not allowed" in p for p in problems), (slot, problems))

    def test_effect_stat_line_on_a_normal_item_keeps_the_limit(self):
        plain = stat_problems(["+30 Damage", "+12 Strength", "+3% Attack Speed", "[Parry] 10% chance to avoid an attack."], row={"parry": 0.10})
        self.assertTrue(any("outside a unique effect" in p for p in plain), plain)

    def test_unique_budget_floor(self):
        table = {5: 33, 10: 55, 12: 63.8, 20: 99, 27: 129.8, 35: 168, 37: 180, 41: 204, 45: 228, 55: 250}
        for level, want in table.items():
            self.assertAlmostEqual(item_style.budget(level, "neck", True), want, places=6, msg=level)
        self.assertAlmostEqual(item_style.budget(55, "two-hand", True), 450)
        for level in range(1, 50):
            self.assertAlmostEqual(item_style.budget(level, "ring", True),
                                   max(6 * level - 42, 1.1 * item_style.budget(level, "ring", False)), places=6)

    def unique(self, level, slot, head, lines, row=None, effect="[Duel] Challenge target enemy."):
        tooltip = [head, "Unique", "[Stats]", *lines] + ([effect] if effect else [])
        return item_style.item_stat_problems("TEST", level, slot, tooltip, row or {})

    def test_unique_signature_over_the_limit(self):
        cases = {
            "below level": (5, "neck", ["+4 Strength", "+2% Critical Chance"]),
            "above the limit": (35, "one-hand", ["+30 Damage", "+10 Strength", "+6% Critical Chance"]),
            "above the cap": (20, "chest", ["+7 Armor", "+20 Strength"]),
            "combat stats": (55, "ring", ["+10 Strength", "+5% Critical Chance", "+20% Critical Damage", "+5% Spell Critical Chance"]),
        }
        for want, (level, slot, lines) in cases.items():
            with self.subTest(want):
                reasons = item_style.unique_signature(level, slot, ["Neck", "Unique", "[Stats]", *lines])
                self.assertTrue(any(r.startswith("S1") and want in r for r in reasons), reasons)

    def test_unique_signature_off_slot(self):
        cases = [
            (37, "ring", ["+10% Casting Speed", "+12 Intelligence"], "Casting Speed on ring"),
            (41, "neck", ["+15 Agility", "+6% Attack Speed"], "Attack Speed on neck"),
            (45, "one-hand", ["+40 Damage", "+3 Armor"], "Armor on one-hand physical"),
            (55, "shield slot", ["+10% Heal Power", "+100 Health"], "Health on orb"),
            (20, "neck", ["+10 Damage", "+12 Agility"], "Damage on neck"),
            (30, "belt", ["+10 Strength", "+5% Parry"], "Parry on belt"),
            (30, "one-hand", ["+20 Damage", "+50 Mana"], "Mana on one-hand physical"),
            (30, "gloves", ["+10 Agility", "+10 Movement Speed"], "Movement Speed on gloves"),
        ]
        for level, slot, lines, want in cases:
            with self.subTest(want):
                self.assertIn("S2 " + want, item_style.unique_signature(level, slot, ["Neck", "Unique", "[Stats]", *lines]))
        self.assertEqual(item_style.unique_signature(35, "chest", ["Breast", "Unique", "[Stats]", "+4 Armor", "+5% Parry"]), [])

    def test_unique_needs_a_signature_and_one_named_effect(self):
        sabre = ["+30 Damage", "+10 Strength", "+6% Critical Chance"]
        self.assertEqual(self.unique(35, "one-hand", "Weapons", sabre, {"critChance": 0.06}), [])
        plain = self.unique(35, "one-hand", "Weapons", ["+30 Damage", "+12 Strength", "+3% Attack Speed"])
        self.assertTrue(any("without a signature" in p for p in plain), plain)
        none = self.unique(35, "one-hand", "Weapons", sabre, {"critChance": 0.06}, effect=None)
        self.assertTrue(any("0 effect lines" in p for p in none), none)
        two = self.unique(35, "one-hand", "Weapons", sabre + ["[Duel] One."], {"critChance": 0.06}, effect="[Rage] Two.")
        self.assertTrue(any("2 effect lines" in p for p in two), two)
        named = self.unique(35, "one-hand", "Weapons", sabre, {"critChance": 0.06, "parry": 0.10},
                            effect="[Parry] 10% chance to avoid an attack.")
        self.assertTrue(any("stat with a name" in p for p in named), named)

    def test_unique_keeps_the_budget_and_line_count(self):
        rich = self.unique(35, "one-hand", "Weapons", ["+60 Damage", "+10 Strength", "+6% Critical Chance"], {"critChance": 0.06})
        self.assertTrue(any("VP outside" in p for p in rich), rich)
        poor = self.unique(5, "neck", "Neck", ["+2% Critical Chance"], {"critChance": 0.02})
        self.assertTrue(any("1 stat lines" in p for p in poor), poor)

    def test_no_parry_on_a_unique_weapon(self):
        sword = self.unique(35, "one-hand", "Weapons", ["+30 Damage", "+6 Strength", "+6% Parry"], {"parry": 0.06})
        self.assertTrue(any("Parry on a unique weapon" in p for p in sword), sword)

    def test_normal_items_keep_their_slots_at_every_level(self):
        neck = stat_problems(["+20 Agility", "+5% Attack Speed", "+4% Critical Chance"], level=40, slot="neck", row={"critChance": 0.04})
        self.assertTrue(any("R6 Attack Speed is not allowed on ['neck']" in p for p in neck), neck)
        low = stat_problems(["+10 Damage", "+12 Agility"], level=20, slot="neck")
        self.assertTrue(any("R6 Damage is not allowed on ['neck']" in p for p in low), low)


HEADS = {slot: label for slot, label in item_style.SLOT_LABELS.items()}


def tooltip(slot, lines, head=None):
    return [head or HEADS[slot], "[Stats]", *lines]


def normal(level, slot, lines, head=None):
    text = tooltip(slot, lines, head)
    row = {item_style.STAT_KEYS[n]: v / 100 for n, v, _ in item_style.stat_lines(text) if n in item_style.STAT_KEYS}
    return item_style.item_stat_problems("TEST", level, slot, text, row)


def tag(level, slot, lines, head=None):
    return item_style.item_tag(level, slot, tooltip(slot, lines, head))


class SignatureRules(unittest.TestCase):
    def passes(self, level, slot, lines, want_tag="even", head=None):
        self.assertEqual(normal(level, slot, lines, head), [], (level, slot, lines))
        self.assertEqual(tag(level, slot, lines, head), want_tag, (level, slot, lines))

    def fails(self, rule, level, slot, lines, head=None):
        problems = normal(level, slot, lines, head)
        self.assertTrue(any(rule in p for p in problems), (rule, problems))

    def test_mana_regeneration_is_a_percent_at_0_4_value_points(self):
        self.assertEqual(item_style.PRICES["Mana Regeneration"], 0.4)
        self.assertIn("Mana Regeneration", item_style.PERCENT)
        self.assertEqual(item_style.value_points(item_style.stat_lines(["+150% Mana Regeneration"])), 60)
        self.passes(30, "chest", ["+150% Mana Regeneration", "+10 Intelligence", "+100 Health"], "signature: Mana Regeneration")
        self.fails("Mana Regeneration needs a percent sign", 30, "chest", ["+2 Mana Regeneration", "+10 Intelligence", "+100 Health"])

    def test_regeneration_limits_follow_the_band_table(self):
        table = {5: (1, 3, 22, 45), 10: (3, 6, 37, 75), 15: (4, 8, 52, 105), 20: (5, 10, 67, 135), 25: (6, 13, 82, 165),
                 30: (7, 15, 97, 195), 35: (9, 18, 112, 225), 40: (10, 20, 127, 255), 45: (11, 22, 142, 285), 50: (12, 25, 157, 315)}
        for level, want in table.items():
            total = item_style.budget(level, "neck", False)
            got = []
            for stat in ("Health Regeneration", "Mana Regeneration"):
                got.append(int(item_style.normal_limit(stat, level, {"neck"}, total) + 1e-9))
                got.append(int(item_style.signature_limit(stat, level, total) + 1e-9))
            self.assertEqual(tuple(got), want, level)

    def test_limits(self):
        words = {"one-hand", "physical weapon", "melee weapon"}
        self.assertEqual(item_style.normal_limit("Critical Chance", 35, words, 150), 5)
        self.assertEqual(item_style.signature_limit("Critical Chance", 35, 150), 10)
        self.assertEqual(item_style.signature_limit("Casting Speed", 40, 170), 39)
        self.assertAlmostEqual(item_style.normal_limit("Damage", 35, words, 150), 35)
        self.assertAlmostEqual(item_style.normal_limit("Damage", 35, {"neck"}, 150), 27.5)
        self.assertAlmostEqual(item_style.signature_limit("Strength", 20, 90), 19.125)
        self.assertEqual(item_style.normal_limit("Armor", 30, {"chest"}, 130), 8)
        for stat in ("Armor", "Dodge", "Parry"):
            self.assertIsNone(item_style.signature_limit(stat, 50, 210))

    def test_r1_lines(self):
        self.passes(5, "ring", ["+4 Intelligence", "+40 Mana"])
        self.fails("R1 1 stat lines, not 2-4", 5, "ring", ["+30 Mana"])
        self.fails("R1 5 stat lines", 50, "chest", ["+6 Armor", "+5 Strength", "+5 Agility", "+5 Intelligence", "+100 Health"])
        self.fails("R1 4 stat lines, not 2-3 on a signature item", 50, "belt",
                   ["+25 Health Regeneration", "+6 Strength", "+80 Health", "+6 Agility"])
        self.fails("R1 negative line -5% Attack Speed", 5, "one-hand", ["+8 Damage", "+2 Strength", "-5% Attack Speed"])

    def test_r1_no_hidden_ability(self):
        abilities = {"AX01": ("AItc", {"Iatt": 5}), "AX02": ("AIl1", {"Ilif": 50}), "AX03": ("AIrm", {"Imrp": 0.4})}
        self.assertEqual(item_style.ability_problems("TEST", "AX01,AX02", ["Weapons", "[Stats]", "+5 Damage", "+50 Health"], abilities), [])
        hidden = item_style.ability_problems("TEST", "AX01,AX02", ["Weapons", "[Stats]", "+5 Damage"], abilities)
        self.assertTrue(any("R1 abilities give" in p for p in hidden), hidden)
        shown = item_style.ability_problems("TEST", "AX01", ["Weapons", "[Stats]", "+5 Damage", "+40% Mana Regeneration"], abilities)
        self.assertTrue(any("R1 abilities give" in p for p in shown), shown)
        self.assertEqual(item_style.bonus_lines(*abilities["AX03"]), [("Mana Regeneration", 40.0)])

    def test_r2_budget_window_and_armor_cap_from_level_5(self):
        self.passes(5, "ring", ["+1 Armor", "+50 Health"])
        self.fails("R2 57 VP outside 27-33", 5, "ring", ["+3 Armor", "+3 Strength"])
        self.fails("R2 Armor 5 above the level 10 cap 4", 10, "chest", ["+5 Armor", "+5 Agility"])

    def test_r3_every_line_counts(self):
        self.passes(30, "chest", ["+3 Armor", "+200 Health", "+5% Parry"])
        self.fails("R3 Health Regeneration 2 is 10 VP, under 10% of the budget 130", 30, "chest",
                   ["+4 Armor", "+200 Health", "+2 Health Regeneration"])
        self.fails("R3 Health Regeneration 12.5 is not a whole number", 25, "neck", ["+12.5 Health Regeneration", "+5 All Stats"])

    def test_r4_normal_limit(self):
        self.passes(45, "one-hand", ["+35 Damage", "+10 Strength", "+5% Critical Chance"])
        self.fails("R4 Critical Chance 11 above the signature limit 10", 35, "one-hand", ["+30 Damage", "+11% Critical Chance"])
        self.fails("R4 Armor 9 above the limit 8", 30, "chest", ["+9 Armor", "+20 Strength"])
        self.fails("R4 Dodge 6 above the limit 5", 35, "boots", ["+10 Movement Speed", "+6% Dodge", "+12 Agility"])

    def test_r5_one_signature_line(self):
        self.passes(35, "one-hand", ["+30 Damage", "+8% Critical Chance"], "signature: Critical Chance")
        self.passes(50, "belt", ["+20 Health Regeneration", "+15 Strength", "+200 Health"], "signature: Health Regeneration")
        self.passes(40, "one-hand", ["+8% Spell Power", "+35% Casting Speed", "+5 Intelligence"], "signature: Casting Speed")
        self.fails("R5 more than one signature line", 35, "one-hand", ["+30 Damage", "+8% Critical Chance", "+30% Critical Damage"])
        self.fails("R5 signature Critical Chance is 48 VP, under 40% of the budget 150", 35, "one-hand", ["+30 Damage", "+6% Critical Chance"])

    def test_r5_speed_on_a_ring_is_a_signature_line(self):
        self.passes(10, "ring", ["+4% Attack Speed", "+3 Strength"], "signature: Attack Speed")
        self.fails("R5 signature Attack Speed is 10 VP", 10, "ring", ["+1% Attack Speed", "+5 Strength", "+80 Health"])
        self.fails("R6 Movement Speed is not allowed on ['ring']", 10, "ring", ["+3 Movement Speed", "+5 Agility"])
        self.fails("R6 Attack Speed is not allowed on ['neck']", 10, "neck", ["+4% Attack Speed", "+3 Strength"])

    def test_r6_slots(self):
        self.passes(10, "shield slot", ["+3% Spell Power", "+50 Health"])
        self.passes(5, "shield slot", ["+1 Armor", "+50 Health"])
        self.fails("R6 Mana is not allowed", 5, "shield slot", ["+1 Armor", "+40 Mana"])
        self.fails("R6 Damage is not allowed on ['neck']", 5, "neck", ["+5 Damage", "+4 Strength"])
        self.fails("R6 Spell Power is not allowed", 25, "boots", ["+5 Movement Speed", "+6% Spell Power"])
        self.fails("R6 Health is not allowed", 25, "one-hand", ["+20 Damage", "+100 Health"])
        self.fails("R6 Armor is not allowed", 25, "shield slot", ["+3% Spell Power", "+5 Armor"])

    def test_r7_new_stats(self):
        self.fails("R7 Critical Chance below level 25", 20, "gloves", ["+12 Agility", "+2% Critical Chance"])
        self.fails("R7 more than 2 new stats", 50, "neck", ["+4% Critical Chance", "+20% Critical Damage", "+4% Spell Critical Chance"])

    def test_r8_dead_pairs(self):
        self.passes(25, "neck", ["+6% Spell Power", "+12 Strength"])
        self.fails("R8 dead pair ['Intelligence'] with ['Damage']", 15, "one-hand", ["+15 Damage", "+5 Intelligence"])
        self.fails("R8 dead pair ['Agility'] with ['Spell Power']", 25, "neck", ["+6% Spell Power", "+12 Agility"])

    def test_r9_signature_share_and_slot_kinds_per_band(self):
        even = (30, "chest", ["Breast", "[Stats]", "+3 Armor", "+200 Health", "+5% Parry"])
        helm = (30, "head", ["Head", "[Stats]", "+15 Health Regeneration", "+8 Strength", "+50 Health"])
        belt = (30, "belt", ["Belt", "[Stats]", "+15 Health Regeneration", "+8 Strength", "+50 Health"])
        neck = (30, "neck", ["Neck", "[Stats]", "+15 Health Regeneration", "+8 Strength", "+50 Health"])
        ring = (30, "ring", ["Ring", "[Stats]", "+15 Strength", "+200 Health"])
        cloak = (30, "cloak", ["Spine", "[Stats]", "+15 Strength", "+200 Health"])

        def rows(*items):
            return [(f"T{i:03d}", *item) for i, item in enumerate(items)]

        self.assertEqual(item_style.band_problems(rows(helm, belt, even, ring)), [])
        one = item_style.band_problems(rows(helm, even, ring, cloak))
        self.assertTrue(any("R9 1 signature items of 4" in p for p in one), one)
        many = item_style.band_problems(rows(helm, belt, neck, ring))
        self.assertTrue(any("R9 3 signature items of 4" in p for p in many), many)
        twins = item_style.band_problems(rows(helm, belt, ring, ring))
        self.assertTrue(any("carry the same stat kinds" in p for p in twins), twins)

    def test_r10_best_item_avoidance(self):
        self.assertEqual(item_style.MAX_AVOIDANCE, 0.40)
        items = [("C1", "chest", 0, 0.07, False), ("C2", "chest", 0, 0.06, False), ("R1", "ring", 0.05, 0, False),
                 ("U1", "ring", 0.08, 0, True), ("U2", "neck", 0.08, 0, True), ("S1", "shield slot", 0, 0.06, False),
                 ("B1", "boots", 0.07, 0, False)]
        value, kit = item_style.best_avoidance(items)
        self.assertAlmostEqual(value, item_style.avoidance(0.07 + 0.05 + 0.05 + 0.08, 0.07 + 0.06))
        self.assertEqual(kit, ("B1", "C1", "R1", "R1", "S1", "U2"))
        self.assertAlmostEqual(item_style.best_avoidance([("T", "one-hand", 0.1, 0, False)])[0], 0.2)
        self.assertGreaterEqual(item_style.best_avoidance([("B", "boots", 0.3, 0, False), ("C", "chest", 0, 0.2, False)])[0], 0.4)
        found = []
        for code in STYLE.items:
            if STYLE.is_equipment(code):
                lines = STYLE.tooltip_lines(code)
                shown = {n: v for n, v, _ in item_style.stat_lines(lines)}
                found.append((code, STYLE.slot(code), shown.get("Dodge", 0) / 100, shown.get("Parry", 0) / 100, "Unique" in lines))
        self.assertLess(item_style.best_avoidance(found)[0], item_style.MAX_AVOIDANCE)

    def test_slot_labels(self):
        self.assertEqual(item_style.slot_lint(STYLE), [])
        self.assertEqual(item_style.slots_ops(STYLE), [])
        self.assertEqual(set(item_style.SLOT_LABELS), set(item_style.SLOT_OF.values()))
        text = "|cFF77BBFFRight hand |r|n|cffffcc00[Stats]|r|n+10 Damage"
        bad = item_style.slot_label_problems("TEST", "main hand", "ides", text)
        self.assertTrue(any("is not the main hand label" in p for p in bad), bad)
        fixed = item_style.labeled(text, "main hand")
        self.assertEqual(fixed, "|cff77bbffMain Hand|r|n|cffffcc00[Stats]|r|n+10 Damage")
        self.assertEqual(item_style.slot_label_problems("TEST", "main hand", "ides", fixed), [])
        self.assertTrue(item_style.slot_label_problems("TEST", "one-hand", "ides", fixed))
        self.assertTrue(item_style.slot_label_problems("TEST", None, "ides", fixed))
        for code in STYLE.items:
            if STYLE.is_recipe(code):
                self.assertNotIn(STYLE.tooltip_lines(code)[0], ("Main Hand", "One-Hand", "Off Hand", "Two-Hand", "Chest", "Cloak"))

    def test_required_level_is_the_level_in_the_name(self):
        self.assertEqual(item_style.level_lint(STYLE), [])
        self.assertEqual(item_style.levels_ops(STYLE), [])
        self.assertEqual({c: STYLE.items[c]["ihtp"] for c in ("I00F", "I02G", "I013")}, {"I00F": 5, "I02G": 15, "I013": 20})
        self.assertIsNone(item_style.name_level(STYLE, "I01A"))
        self.assertEqual(STYLE.items["I01A"]["ihtp"], 1)
        named = [c for c in STYLE.items if item_style.name_level(STYLE, c) is not None]
        self.assertGreater(len(named), 100)

    def test_profession_books_need_the_profession_level(self):
        text = (ROOT / "src/heroes/professions.lua").read_text(encoding="utf-8")
        rows = re.findall(r'book = "(\w{4})", mentor = "\w{4}", minLevel = (\d+)', text)
        self.assertEqual(len(rows), 11)
        books = {code: int(level) for code, level in rows}
        self.assertEqual({c for c in STYLE.items if item_style.tooltip_level(STYLE, c) is not None}, set(books))
        for code, level in books.items():
            self.assertEqual(item_style.tooltip_level(STYLE, code), level, code)
            self.assertEqual(STYLE.items[code]["ihtp"], level, code)
        changed = dict(STYLE.items["I001"], ihtp=5)
        probe = type("Probe", (), {"items": {"I001": changed}, "is_recipe": lambda self, c: False})()
        self.assertEqual(item_style.level_lint(probe), ["I001 ihtp: required level 5 is not the level 10 in its name or tooltip"])

    def test_main_hand(self):
        main = {"I00H", "I02G", "I031", "I03B", "I03R", "I504", "I01P", "I01R", "I03U"}
        self.assertEqual({c for c in STYLE.items if STYLE.is_equipment(c) and STYLE.slot(c) == "main hand"}, main)
        for code in main:
            self.assertEqual((STYLE.items[code]["ilev"], STYLE.items[code]["ilvo"]), (4, 4), code)
        self.assertEqual(item_style.slot_words("main hand", ["Damage"]), {"main hand", "physical weapon"})
        self.assertEqual(item_style.slot_words("one-hand", ["Damage"]), {"one-hand", "physical weapon", "melee weapon"})
        self.assertEqual(item_style.slot_words("main hand", ["Spell Power"]), {"main hand", "magic weapon"})
        self.assertEqual(item_style.budget(40, "main hand", False), item_style.budget(40, "one-hand", False))
        self.assertEqual(item_style.slot_kind("main hand", ["Damage"]), "one-hand physical")
        self.assertEqual(item_style.slot_kind("main hand", ["Heal Power"]), "one-hand magic")
        self.assertAlmostEqual(item_style.best_avoidance([("M", "main hand", 0.1, 0, False)])[0], 0.1)
        kit = [("M", "main hand", 0.1, 0, False), ("S", "shield slot", 0, 0.1, False)]
        self.assertEqual(item_style.best_avoidance(kit)[1], ("M", "S"))

    def test_uniques_keep_their_rules(self):
        self.assertEqual(item_style.item_tag(27, "shield slot", STYLE.tooltip_lines("I59B")), "unique")
        for code, vp in item_style.UNIQUE_REPRICE.items():
            self.assertIn("Unique", STYLE.tooltip_lines(code))
            self.assertEqual(item_style.value_points(item_style.stat_lines(STYLE.tooltip_lines(code))), vp)
            high = item_style.window(item_style.budget(STYLE.level(code), STYLE.slot(code), True))[1]
            self.assertGreater(vp, high)


class VaultItems(unittest.TestCase):
    def test_value_points_and_tag_follow_the_lint(self):
        lines = ["Breast", "[Stats]", "+150% Mana Regeneration", "+10 Intelligence", "+100 Health"]
        self.assertEqual(vault_items._stats(lines)[2], 130)
        item = {"unam": "Exile's Vestments (30th level)", "icla": "Permanent", "ilev": 1}
        self.assertEqual(vault_items._tag(item, lines), "signature: Mana Regeneration")
        for code in ("I00G", "I58B", "I59B"):
            with self.subTest(item=code):
                lines = STYLE.tooltip_lines(code)
                self.assertEqual(vault_items._tag(STYLE.items[code], lines), item_style.item_tag(STYLE.level(code), STYLE.slot(code), lines))


class Names(unittest.TestCase):
    def test_title_case(self):
        cases = {
            "Bandit's axe": "Bandit's Axe",
            "Book Of Profession: Berserk": "Book of Profession: Berserk",
            "Hoarfrost-bound treads": "Hoarfrost-Bound Treads",
            "key to the east gate": "Key to the East Gate",
            "Frostrage, Axe of Balar": "Frostrage, Axe of Balar",
            "Elixir of Health IV": "Elixir of Health IV",
            "Ring of the Withered Grove": "Ring of the Withered Grove",
            "Armor to Live by": "Armor to Live By",
        }
        for name, want in cases.items():
            self.assertEqual(item_style.title_case(name), want)

    def test_name_problems(self):
        self.assertEqual(item_style.name_problems("Wolfern Trophy"), [])
        self.assertEqual(item_style.name_problems("The Wolfern Trophy"), ["leading article"])
        self.assertEqual(item_style.name_problems("A Shard of Ice"), ["leading article"])
        self.assertTrue(item_style.name_problems("Hardened steel"))

    def test_bare_name(self):
        self.assertEqual(item_style.bare_name("|cFF999999(Resource)|r Hardened Steel"), "Hardened Steel")
        self.assertEqual(item_style.bare_name("|cff0070ddWarlord's Shield|r (20th level)"), "Warlord's Shield")

    def test_no_item_name_starts_with_an_article(self):
        for code, o in ITEMS.items():
            self.assertIsNone(item_style.LEADING_ARTICLE.match(item_style.bare_name(o["unam"])), code)

    def test_recipe_is_named_after_its_result(self):
        self.assertEqual(set(STYLE.scrolls), {s for needs in RECIPES.values() for s, _ in needs if ITEMS[s]["_base"] == "iwbr"})
        for scroll, result in STYLE.scrolls.items():
            plain = item_style.strip_colors(ITEMS[scroll]["unam"])
            want = item_style.strip_colors(ITEMS[result]["unam"]).replace(item_style.RESOURCE_TAG, "")
            self.assertEqual(plain, item_style.RECIPE_TAG + want, scroll)

    def test_every_recipe_has_the_one_recipe_color(self):
        recipes = [c for c, o in ITEMS.items() if o["_base"] == "iwbr"]
        self.assertGreaterEqual(len(recipes), 40)
        for code in recipes:
            name = ITEMS[code]["unam"]
            self.assertEqual(re.findall(r"\|c[0-9a-fA-F]{8}", name), [item_style.RECIPE_COLOR], code)
            self.assertTrue(name.startswith(item_style.RECIPE_COLOR + item_style.RECIPE_TAG), code)
            self.assertEqual(ITEMS[code]["utip"], name, code)

    def test_names_generator_is_idempotent(self):
        self.assertEqual(item_style.names_ops(item_style.Data())[0], [])
        self.assertEqual(item_style.set_name_ops(STYLE), [])


TOWNS = {"The Great Forest": (-900, -7900, 3500), "Middlestone": (-700, 3000, 3500),
         "Icy Hills": (-19500, -9000, 2500), "Gravewatch": (-8800, 900, 2000)}


def placed():
    out = {}
    for code, x, y in re.findall(r'CreateUnit\(\s*\w+\s*,\s*FourCC\("(\w{4})"\)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)',
                                 lua("src/generated/units.lua")):
        out.setdefault(code, []).append((float(x), float(y)))
    return out


PLACED = placed()


def town_of(shop):
    (x, y), = PLACED[shop]
    for name, (tx, ty, r) in TOWNS.items():
        if (x - tx) ** 2 + (y - ty) ** 2 <= r * r:
            return name
    return None


def sellers(code):
    return {shop for shop, goods in STYLE.shops.items() if code in goods}


class Shops(unittest.TestCase):
    def test_every_sold_item_exists_and_lists_fit(self):
        for shop, goods in STYLE.shops.items():
            self.assertLessEqual(len(goods), 12, shop)
            for code in goods:
                self.assertIn(code, ITEMS, f"{shop} sells missing {code}")

    def test_skill_books_by_town(self):
        for code, town in (("I02Y", "Middlestone"), ("I035", "Middlestone"), ("I037", "Icy Hills"), ("I038", "Icy Hills")):
            shops = sellers(code)
            self.assertTrue(shops, f"nobody sells {code}")
            for shop in shops:
                self.assertEqual(town_of(shop), town, f"{code} sold by {shop}")


    def test_tier2_books_only_at_the_gravewatch_vendor(self):
        for code in ("I2B1", "I2B2", "I2B3", "I2B4"):
            self.assertEqual(sellers(code), {"n5B0"}, code)
        units = objects("w3u")
        mentors = sorted(u for u in units if re.fullmatch(r"h2M[1-9A-E]", u))
        self.assertEqual(len(mentors), 14)
        for mentor in mentors:
            self.assertEqual(units[mentor].get("uabi"), "Avul", f"{mentor} keeps a shop ability")
            self.assertNotIn("usei", units[mentor], mentor)

    def test_elixir_tiers_by_town(self):
        tiers = {"The Great Forest": ("I017", "I018"), "Middlestone": ("I566", "I567"),
                 "Icy Hills": ("I568", "I569"), "Gravewatch": ("I56A", "I56B")}
        for town, codes in tiers.items():
            for code in codes:
                shops = sellers(code)
                self.assertTrue(shops, f"nobody sells {code}")
                for shop in shops - {"n00T"}:
                    self.assertEqual(town_of(shop), town, f"{code} sold by {shop}")


class Elixirs(unittest.TestCase):
    def test_tooltip_ability_and_pet_amounts_agree(self):
        abilities = objects("w3a", originals=True)
        pet = {c: int(n) for c, n in re.findall(r'\[FourCC\("(\w{4})"\)\] = \{\w+ = (\d+)\}', lua("src/heroes/pet.lua"))}
        self.assertEqual(len(pet), 8)
        for code, amount in pet.items():
            shown = int(re.search(r"\|cffffcc00(\d+)\|r", ITEMS[code]["ides"]).group(1))
            self.assertEqual(shown, amount, code)
            ability = abilities[ITEMS[code]["iabi"]]
            self.assertEqual(ability.get("Ihpg", ability.get("Impg")), amount, code)
            self.assertEqual(ITEMS[code]["ihtp"], 1, f"{code}: a pet below the hero's level must carry it")
        self.assertEqual(pet["I017"], 125)


class CreepResourcesElixirsStones(unittest.TestCase):
    def test_creep_resources_are_low_or_mid_tier_and_never_repeat_materials(self):
        low, mid = {"I01F", "I01H", "I01G", "I01U", "I016"}, {"I01I", "I01J", "I01K", "I01V", "I023"}
        early = set(re.findall(r'unit = "(\w{4})"', lua("src/systems/drops.lua").split('{zone = "Bandit Camps"')[0]))
        rows = 0
        for unit, row in CREEPS.items():
            groups = {name: (chance, [c for c, _ in items]) for name, chance, items in row}
            if "resources" not in groups:
                continue
            rows += 1
            chance, codes = groups["resources"]
            self.assertEqual(chance, 2.5, unit)
            self.assertLessEqual(set(codes), low if unit in early else mid, unit)
            self.assertFalse(set(codes) & set(groups.get("materials", (0, []))[1]), unit)
        self.assertEqual(rows, 14)

    def test_every_creep_drops_the_elixirs_of_its_zone_town(self):
        tiers = {"Wolf Forest": "The Great Forest", "Deep Forest": "The Great Forest", "Poisonous Lands": "Middlestone",
                 "Magic Grove": "Middlestone", "Bandit Camps": "Middlestone", "Frozen Valley": "Icy Hills",
                 "The Deadly Way": "Gravewatch"}
        zones = {}
        for zone, body in re.findall(r'\{zone = "([^"]+)", creeps = \{(.*?)\n\t\t\}\},', lua("src/systems/drops.lua"), re.S):
            for unit in re.findall(r'unit = "(\w{4})"', body):
                zones[unit] = zone
        self.assertEqual(set(zones), set(CREEPS))
        for unit, row in CREEPS.items():
            groups = {name: (chance, items) for name, chance, items in row}
            chance, items = groups["elixirs"]
            self.assertEqual(chance, 2.5, unit)
            self.assertEqual(len(items), 2, unit)
            self.assertEqual(items[0][1], items[1][1], unit)
            for code, _ in items:
                self.assertEqual({town_of(shop) for shop in sellers(code) - {"n00T"}}, {tiers[zones[unit]]}, f"{unit} {code}")
            self.assertTrue(re.search(r"Health", ITEMS[items[0][0]]["unam"]) and re.search(r"Mana", ITEMS[items[1][0]]["unam"]), unit)

    STONES = {"I020": ("|cFF4FAD00Enhancement Stone|r", 75), "I5E2": ("|cff0070ddGreater Enhancement Stone|r", 150),
              "I5E3": ("|cffff8000Superior Enhancement Stone|r", 300)}

    def test_enhancement_stones(self):
        icons = set()
        stacks = dict(re.findall(r'FourCC\("(\w{4})"\), (\d+)\)', lua("src/libs/inventory/inventory.lua")))
        for code, (name, gold) in self.STONES.items():
            o = ITEMS[code]
            self.assertEqual((o["_base"], o["unam"], o["utip"], o["igol"]), ("rat3", name, name, gold), code)
            self.assertNotIn("tier", (o["ides"] + o["utub"]).lower(), code)
            self.assertEqual((o["iuse"], o["ihtp"], stacks[code]), (1, 1, "5"), code)
            icons.add(o["iico"])
        self.assertEqual(len(icons), 3)
        for code, o in ITEMS.items():
            for field in ("unam", "utip", "ides", "utub"):
                self.assertNotIn("Reinforcement", str(o.get(field, "")), f"{code} {field}")

    def test_recipes_take_the_stone_of_the_result_level(self):
        uses = 0
        for result, needs in RECIPES.items():
            level = ITEMS[result].get("ihtp", 1)
            stones = [code for code, _ in needs if code in self.STONES]
            if not stones:
                continue
            uses += 1
            want = "I020" if level <= 30 else "I5E2" if level <= 45 else "I5E3"
            self.assertEqual(stones, [want], f"{result} level {level}")
            scroll = [c for c, _ in needs if ITEMS[c]["_base"] == "iwbr"][0]
            plain = item_style.strip_colors(self.STONES[want][0])
            for field in ("ides", "utub"):
                self.assertIn(plain, ITEMS[scroll][field], f"{scroll} {field} names {plain}")
                for other, (name, _) in self.STONES.items():
                    if other != want:
                        self.assertNotIn(f"|n{item_style.strip_colors(name)}", ITEMS[scroll][field], f"{scroll} {field}")
        self.assertEqual(uses, 24)

    def test_boss_stones_by_tier(self):
        want = {"vulfern": "I020", "bernaoz": "I020", "taro": "I020", "amatista": "I020", "noaru": "I020",
                "cospar": "I5E2", "askara": "I5E2", "cronk": "I5E2", "balar": "I5E3", "grif": "I5E3"}
        for boss, row in BOSSES.items():
            stones = {code for *_, items in row for code, _, _ in items if code in self.STONES}
            self.assertEqual(stones, {want[boss]}, boss)
        for unit, row in CREEPS.items():
            self.assertFalse({code for *_, items in row for code, _ in items} & set(self.STONES), unit)


class BenchLoadouts(unittest.TestCase):
    HANDS = {"main hand", "one-hand", "shield slot", "two-hand"}

    def test_every_loadout_is_a_legal_kit(self):
        text = lua("autotest/bench/data.lua").split("BenchData.LOADOUTS = {")[1]
        rows = re.findall(r"\[(\d+)\] = \{([^}]*)\}", text.split("\n}\n")[0])
        self.assertGreater(len(rows), 30)
        kits = {tuple(sorted(kit)) for kit in item_style.WEAPON_KITS}
        for tier, body in rows:
            codes = re.findall(r'"(\w{4})"', body)
            with self.subTest(tier=tier, kit=codes):
                self.assertEqual(len(codes), item_style.KIT_SIZE)
                slots = [STYLE.slot(c) for c in codes]
                self.assertIn(tuple(sorted(s for s in slots if s in self.HANDS)), kits)
                for slot, count in item_style.KIT_LIMITS.items():
                    self.assertLessEqual(slots.count(slot), count, slot)


if __name__ == "__main__":
    unittest.main()
