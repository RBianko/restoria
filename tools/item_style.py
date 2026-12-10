"""Item name quality colors and tooltip stat glossary: rules, lint and ops generation.

python3 -I tools/item_style.py quality    ops that recolor equipment names by quality (w3t)
python3 -I tools/item_style.py tints      ops that tint equipment models by quality (w3t)
python3 -I tools/item_style.py glossary   ops that rename stats in item tooltips (w3t) or, with w3h, set buff texts
python3 -I tools/item_style.py names      ops that apply the name rules (w3t: Title Case, recipe pattern, utip = unam) or, with w3h, set buff names
python3 -I tools/item_style.py slots      ops that set the first tooltip line of every equipment item to its slot label (w3t, wts strings)
python3 -I tools/item_style.py levels     ops that set the required level (life) of every item to the level in its name or its "Required: N Level" line (w3t)
python3 -I tools/item_style.py lint       names, stat words and stat lines that break the rules (exit 1 if any)
python3 -I tools/item_style.py tags       code, level, slot, value points and tag (even, signature: stat, unique) of every equipment item
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402
import stock_fields  # noqa: E402

MAP = ROOT / "map"

QUALITY_COLORS = {
    "common": None,
    "uncommon": "|cff00f000",
    "rare": "|cff0070dd",
    "legendary": "|cffff8000",
}
COLOR = re.compile(r"\|c[0-9a-fA-F]{8}|\|r")
LEVEL_SUFFIX = re.compile(r"\s*\((\d+)(?:st|nd|rd|th) level\)\s*$")
TOOLTIP_LEVEL = re.compile(r"(?:^|\|n)Required: (\d+) Level(?:\||$)")
TRASH_LEVEL = 5

RECIPE_COLOR = "|cff66ccff"
RECIPE_TAG = "[Recipe] "
RESOURCE_TAG = "(Resource) "
SMALL_WORDS = {"a", "an", "the", "and", "or", "of", "in", "on", "to", "for", "with", "from", "by", "at"}
LEADING_ARTICLE = re.compile(r"^(The|A|An) ")

GLOSSARY = [
    ("Spell Critical Chance", ["spell critical chance"]),
    ("Spell Critical Damage", ["spell critical damage"]),
    ("Critical Chance", ["critical chance"]),
    ("Critical Damage", ["critical damage"]),
    ("Casting Speed", ["casting speed"]),
    ("Dodge", ["dodge"]),
    ("Parry", ["parry"]),
    ("Attack Speed", ["of the attack rate", "attack speed"]),
    ("Movement Speed", ["movement speed", "running speed", "move speed"]),
    ("Spell Power", ["spell power", "spell strength"]),
    ("Heal Power", ["heal power"]),
    ("Health Regeneration", ["hp/s", "health regeneration"]),
    ("Mana Regeneration", ["mp/s", "mana regeneration"]),
    ("All Stats", ["all stats", "stats"]),
    ("Strength", ["strength"]),
    ("Agility", ["agility"]),
    ("Intelligence", ["intelligence"]),
    ("Armor", ["armor"]),
    ("Damage", ["damage", "attack"]),
    ("Health", ["health", "hp"]),
    ("Mana", ["mana", "mp"]),
]
UNSIGNED_OK = {"Health", "Mana"}
_TERMS = sorted(((alias, name) for name, aliases in GLOSSARY for alias in aliases), key=lambda t: -len(t[0]))
_NUMBER = r"(?P<num>(?P<sign>[+-]\s*)?\d+(?:\.\d+)?\s*%?)(?P<close>(?:\|r)?\s*)"
STAT = re.compile(_NUMBER + "(?P<term>" + "|".join(re.escape(a) for a, _ in _TERMS) + r")(?![\w/])", re.I)
_CANON = {alias: name for alias, name in _TERMS}

NEW_STATS = ["Critical Chance", "Critical Damage", "Spell Critical Chance", "Spell Critical Damage", "Casting Speed", "Dodge", "Parry"]
PRICES = {
    "Damage": 3, "Strength": 4, "Agility": 4, "Intelligence": 4, "All Stats": 10, "Armor": 15,
    "Health": 0.3, "Mana": 0.4, "Health Regeneration": 5, "Mana Regeneration": 0.4, "Movement Speed": 10,
    "Attack Speed": 10, "Spell Power": 10, "Heal Power": 10,
    "Critical Chance": 8, "Critical Damage": 2, "Spell Critical Chance": 6, "Spell Critical Damage": 1.5,
    "Casting Speed": 2, "Dodge": 5, "Parry": 5,
}
PERCENT = {"Attack Speed", "Spell Power", "Heal Power", "Mana Regeneration", *NEW_STATS}
STAT_KEYS = {
    "Spell Power": "spellPower", "Heal Power": "healPower", "Critical Chance": "critChance", "Critical Damage": "critDamage",
    "Spell Critical Chance": "spellCritChance", "Spell Critical Damage": "spellCritDamage", "Casting Speed": "castingSpeed",
    "Dodge": "dodge", "Parry": "parry",
}
NEW_STAT_LEVEL = 25
MAX_NEW_STATS = 2
STAT_COUNT = (2, 4)
SIGNATURE_COUNT = (2, 3)
NEW_STAT_SLOTS = {
    "Critical Chance": {"physical weapon", "gloves", "ring", "neck"},
    "Critical Damage": {"physical weapon", "ring", "neck"},
    "Spell Critical Chance": {"magic weapon", "orb", "ring", "neck"},
    "Spell Critical Damage": {"magic weapon", "orb", "neck"},
    "Casting Speed": {"magic weapon", "gloves"},
    "Dodge": {"boots", "cloak", "light armor"},
    "Parry": {"shield", "chest"},
}
NON_WEAPONS = {"head", "chest", "boots", "cloak", "gloves", "ring", "neck", "belt", "shield", "orb"}
CASTER_SLOTS = {"magic weapon", "orb", "ring", "neck", "head", "chest"}
SLOTS = {
    "Damage": {"physical weapon"},
    "Attack Speed": {"physical weapon", "gloves"},
    "Movement Speed": {"boots"},
    "Spell Power": CASTER_SLOTS,
    "Heal Power": CASTER_SLOTS,
    "Armor": NON_WEAPONS - {"orb"},
    "Health": NON_WEAPONS,
    "Health Regeneration": NON_WEAPONS,
    "Mana": NON_WEAPONS - {"shield"} | {"magic weapon"},
    "Mana Regeneration": NON_WEAPONS - {"shield"} | {"magic weapon"},
    **NEW_STAT_SLOTS,
}
SIGNATURE_SLOTS = {"Attack Speed": {"ring"}, "Casting Speed": {"ring"}}
NEVER_SIGNATURE = {"Armor", "Dodge", "Parry"}
REGENERATION = {"Health Regeneration", "Mana Regeneration"}
CORE_SLOTS = {"Damage": {"physical weapon"}, "Spell Power": {"magic weapon", "orb"}, "Heal Power": {"magic weapon", "orb"},
              "Movement Speed": {"boots"}}
NORMAL_SHARE, CORE_SHARE, REGENERATION_SHARE = 0.55, 0.70, 0.30
SIGNATURE_SHARE, SIGNATURE_REGENERATION_SHARE = 0.85, 0.60
SIGNATURE_FACTOR = {"Critical Chance": 2, "Spell Critical Chance": 2, "Critical Damage": 2, "Spell Critical Damage": 2,
                    "Casting Speed": 3}
SIGNATURE_MIN_SHARE = 0.40
LINE_MIN_SHARE = 0.10
DEAD_PAIRS = [
    ({"Agility"}, {"Spell Power", "Heal Power", "Spell Critical Chance", "Spell Critical Damage", "Casting Speed"}),
    ({"Intelligence", "Spell Power", "Heal Power", "Casting Speed", "Spell Critical Damage"},
     {"Damage", "Attack Speed", "Critical Chance", "Critical Damage"}),
]
MAX_AVOIDANCE = 0.40
KIT_LIMITS = {"head": 1, "chest": 1, "boots": 1, "cloak": 1, "gloves": 1, "ring": 2, "neck": 1, "belt": 1}
WEAPON_KITS = [(), ("one-hand",), ("one-hand", "one-hand"), ("shield slot",), ("one-hand", "shield slot"), ("two-hand",),
               ("main hand",), ("main hand", "one-hand"), ("main hand", "shield slot")]
KIT_SIZE = 6
# Priced by the uniques design at the old Mana Regeneration price (+1 = 15 VP); its re-price belongs to that design.
UNIQUE_REPRICE = {"I59B": 158}
WEAPON_KINDS = {"one-hand physical", "one-hand magic", "one-hand", "two-hand", "bow"}
PHYSICAL_KINDS = {"one-hand physical", "two-hand", "bow"}
ALL_KINDS = WEAPON_KINDS | {"head", "chest", "boots", "cloak", "shield", "orb", "gloves", "ring", "neck", "belt"}
# Unique signatures (S2): a classic stat off these kinds makes a unique; normal items follow SLOTS.
CLASSIC_SLOTS = {
    "Damage": PHYSICAL_KINDS,
    "Attack Speed": WEAPON_KINDS | {"gloves"},
    "Movement Speed": {"boots"},
    "Armor": ALL_KINDS - WEAPON_KINDS - {"orb"},
    "Health": ALL_KINDS - WEAPON_KINDS - {"orb"},
    "Health Regeneration": ALL_KINDS - WEAPON_KINDS - {"orb"},
    "Mana": ALL_KINDS - PHYSICAL_KINDS,
    "Mana Regeneration": ALL_KINDS - PHYSICAL_KINDS,
}
ATTACK_BONUS_BASES = ("AItg", "AIth", "AIti", "AItj", "AItk", "AItl", "AItn", "AItc", "AItf", "AIt6", "AIt9", "AItx")
BONUS_FIELDS = {**{base: ["Iatt"] for base in ATTACK_BONUS_BASES},
                "AIx4": ["Istr", "Iagi", "Iint"], "AId5": ["Idef"], "AIl1": ["Ilif"], "AIbm": ["Iman"],
                "Arel": ["Ihpr"], "AIrm": ["Imrp"], "AIsx": ["Isx1"], "AIs2": ["Isx1"], "AIms": ["Imvb"]}
BONUS_NAMES = {"Iatt": "Damage", "Idef": "Armor", "Ilif": "Health", "Iman": "Mana", "Ihpr": "Health Regeneration",
               "Imvb": "Movement Speed", "Istr": "Strength", "Iagi": "Agility", "Iint": "Intelligence"}
SLOT_OF = {
    ("Permanent", 0): "head", ("Permanent", 1): "chest", ("Permanent", 2): "boots",
    ("Charged", 0): "cloak", ("Charged", 1): "one-hand", ("Charged", 2): "shield slot", ("Charged", 3): "two-hand",
    ("Charged", 4): "main hand",
    ("PowerUp", 0): "gloves", ("PowerUp", 1): "ring", ("PowerUp", 2): "neck", ("PowerUp", 3): "belt",
}
SLOT_LABELS = {
    "head": "Head", "chest": "Chest", "boots": "Boots", "cloak": "Cloak", "main hand": "Main Hand", "one-hand": "One-Hand",
    "shield slot": "Off Hand", "two-hand": "Two-Hand", "gloves": "Gloves", "ring": "Ring", "neck": "Neck", "belt": "Belt",
}
LABEL_COLOR = "|cff77bbff"
TOOLTIP_FIELDS = ("ides", "utub")
NEGATIVE_LINE = re.compile(r"^-(?P<num>\d+(?:\.\d+)?)(?P<pct>%?) (?P<name>" + "|".join(re.escape(n) for n, _ in GLOSSARY) + r")$")
STAT_LINE = re.compile(r"^\+(?P<num>\d+(?:\.\d+)?)(?P<pct>%?) (?P<name>" + "|".join(re.escape(n) for n, _ in GLOSSARY) + r")$")
EFFECT_STAT = re.compile(r"^\[(?P<name>" + "|".join(re.escape(n) for n in NEW_STATS) + r")\] (?P<num>\d+(?:\.\d+)?)%")


def limit(stat, level):
    if stat in ("Critical Chance", "Spell Critical Chance", "Dodge", "Parry"):
        return (20 + level) // 10
    if stat in ("Critical Damage", "Spell Critical Damage"):
        return (20 + level) // 2
    if stat == "Casting Speed":
        return (25 + level) // 5
    return None


def budget(level, slot, unique):
    if unique:
        total = max(6 * level - 42, 1.1 * (10 + 4 * level)) if level < 50 else 10 + 4 * (level + 5)
    else:
        total = 10 + 4 * level
    return total * 1.8 if slot == "two-hand" else total


def window(total):
    margin = min(0.1 * total, 20)
    return total - margin, total + margin


def armor_cap(level):
    return level // 5 + 2


def stat_lines(lines):
    return [(m.group("name"), float(m.group("num")), bool(m.group("pct"))) for m in map(STAT_LINE.match, lines) if m]


def effect_stats(lines):
    return {m.group("name"): float(m.group("num")) for m in map(EFFECT_STAT.match, lines) if m}


def value_points(stats):
    return sum(PRICES[name] * value for name, value, _ in stats)


def slot_words(slot, names):
    words = {slot}
    physical = "Damage" in names
    magic = "Spell Power" in names or "Heal Power" in names
    if slot in ("one-hand", "main hand"):
        if physical:
            words.add("physical weapon")
            if slot == "one-hand":
                words.add("melee weapon")
        if magic:
            words.add("magic weapon")
    elif slot == "two-hand":
        words |= {"physical weapon", "melee weapon"}
    elif slot == "shield slot":
        words.add("physical weapon" if physical else "orb" if magic or "Intelligence" in names else "shield")
    elif slot in ("head", "chest", "belt"):
        if "Agility" in names and "Strength" not in names:
            words.add("light armor")
        elif "Strength" in names or "Armor" in names:
            words.add("heavy armor")
    return words


def slot_kind(slot, names):
    if slot in ("one-hand", "main hand"):
        if "Damage" in names:
            return "one-hand physical"
        return "one-hand magic" if "Spell Power" in names or "Heal Power" in names else "one-hand"
    if slot == "shield slot":
        words = slot_words(slot, names)
        return "bow" if "physical weapon" in words else "orb" if "orb" in words else "shield"
    return slot


def classic_off_slot(kind, names):
    return [f"{name} on {kind}" for name in names if name in CLASSIC_SLOTS and kind not in CLASSIC_SLOTS[name]]


def unique_signature(level, slot, lines):
    stats = stat_lines(lines)
    names = [name for name, _, _ in stats]
    kind = slot_kind(slot, names)
    words = slot_words(slot, names)
    combat = [name for name in names if name in NEW_STATS]
    reasons = []
    for name, value, _ in stats:
        if name in NEW_STATS:
            if level < NEW_STAT_LEVEL:
                reasons.append(f"S1 {name} below level {NEW_STAT_LEVEL}")
            elif value > limit(name, level):
                reasons.append(f"S1 {name} {value:g}% above the limit {limit(name, level)}%")
            if not NEW_STAT_SLOTS[name] & words:
                reasons.append(f"S2 {name} on {kind}")
    armor = sum(value for name, value, _ in stats if name == "Armor")
    if armor > armor_cap(level):
        reasons.append(f"S1 Armor {armor:g} above the cap {armor_cap(level)}")
    if len(combat) >= 3:
        reasons.append(f"S1 {len(combat)} combat stats")
    reasons += ["S2 " + r for r in classic_off_slot(kind, names)]
    return reasons


def effect_lines(lines):
    return [line for line in lines if PROSE.match(line)]


def strip_colors(text):
    return COLOR.sub("", text or "")


def _objects(ext, texts):
    _, f = objedit.load(str(MAP / f"war3map.{ext}"))
    out = {}
    for o in f.objects():
        if o.table != "custom":
            continue
        row = objedit.fields(f, o, texts)
        row["_base"] = objedit.show_id(o.oid)
        out[o.user_id] = row
    return out


def _lua(path):
    return (ROOT / path).read_text(encoding="utf-8")


def _boss_items(body):
    return [(code or bare, float(weight) if weight else 1.0, int(count) if count else 1)
            for code, weight, count, bare in re.findall(r'\{"(\w{4})"(?:, ([\d.]+))?(?:, count = (\d+))?\}|"(\w{4})"', body)]


def _boss_group(attrs):
    kind = "always" if "always = true" in attrs else "slot" if "slot = true" in attrs else "chance"
    chance = re.search(r"chance = ([\d.]+)", attrs)
    return kind, float(chance.group(1)) if chance else None, "scaled = true" in attrs


def _weighted(body):
    return [(code or bare, float(weight) if code else 1.0)
            for code, weight, bare in re.findall(r'\{"(\w{4})", ([\d.]+)\}|"(\w{4})"', body)]


def drop_tables(text):
    zones, bosses = text.split("local BOSSES")
    creeps = {}
    for unit, body in re.findall(r'\{unit = "(\w{4})", groups = \{\n(.*?)\n\t+\}\},', zones, re.S):
        creeps[unit] = [(name, float(chance), _weighted(items)) for name, chance, items in
                        re.findall(r'\{name = "(\w+)", chance = ([\d.]+), items = \{(.*)\}\},$', body, re.M)]
    boss = {}
    for name, body in re.findall(r'\{boss = "(\w+)", groups = \{\n(.*?)\n\t\t\}\},', bosses, re.S):
        boss[name] = [(group, *_boss_group(attrs), _boss_items(items)) for group, attrs, items in
                      re.findall(r'\{name = "(\w+)", (.*?)items = \{(.*)\}\},$', body, re.M)]
    return creeps, boss


def split_level(plain):
    m = LEVEL_SUFFIX.search(plain)
    return (plain[:m.start()], " " + m.group(0).strip()) if m else (plain, "")


def bare_name(unam):
    name = split_level(strip_colors(unam).strip())[0]
    for tag in (RECIPE_TAG, RESOURCE_TAG):
        if name.startswith(tag):
            name = name[len(tag):]
    return name


def title_case(text):
    words = text.split(" ")
    out = []
    for i, word in enumerate(words):
        edge = i == 0 or i == len(words) - 1 or out[-1].endswith(":")
        if not edge and "-" not in word and word.lower() in SMALL_WORDS:
            out.append(word.lower())
        else:
            out.append("-".join(p[:1].upper() + p[1:] for p in word.split("-")))
    return " ".join(out)


def name_problems(name):
    out = []
    if LEADING_ARTICLE.match(name):
        out.append("leading article")
    if title_case(name) != name:
        out.append(f"not Title Case ({title_case(name)!r})")
    if name != " ".join(name.split()):
        out.append("stray spaces")
    return out


class Data:
    def __init__(self):
        texts = objedit.wts_texts((MAP / "war3map.wts").read_bytes())
        self.items = _objects("w3t", texts)
        self.units = _objects("w3u", texts)
        self.creeps, self.bosses = drop_tables(_lua("src/systems/drops.lua"))
        self.recipes = {r: [(c, int(n)) for c, n in re.findall(r'\{"(\w+)", (\d+)\}', b)]
                        for r, b in re.findall(r'\{result = "(\w+)", needs = \{(.*?)\}\},', _lua("src/systems/craft.lua"))}
        self.scrolls = {s: r for r, needs in self.recipes.items() for s, _ in needs if self.items.get(s, {}).get("_base") == "iwbr"}
        self.sets = [c for b in re.findall(r'items = \{([^}]*)\}', _lua("src/systems/item_sets.lua")) for c in re.findall(r'"(\w+)"', b)]
        self.shops = {u: [c for c in (o.get("usei") or "").split(",") if c] for u, o in self.units.items() if o.get("usei")}
        self.sold = {c for goods in self.shops.values() for c in goods}
        self.creep_loot = {c for row in self.creeps.values() for _, _, items in row for c, _ in items}
        self.boss_loot = {c for row in self.bosses.values() for *_, items in row for c, _, _ in items}
        self.boss_loot |= set(re.findall(r'RandomDistAddItem\(FourCC\("(\w{4})"\)', _lua("src/generated/unit_item_tables.lua")))
        self.item_stats = item_stat_rows(_lua("src/systems/item_stats.lua"))

    def tooltip_lines(self, code):
        return [strip_colors(l).strip() for l in (self.items[code].get("ides") or "").split("|n")]

    def is_equipment(self, code):
        o = self.items.get(code)
        if o is None or o.get("icla") == "Artifact":
            return False
        lines = self.tooltip_lines(code)
        return "[Stats]" in lines or "Unique" in lines

    def level(self, code):
        m = LEVEL_SUFFIX.search(strip_colors(self.items[code].get("unam")))
        return int(m.group(1)) if m else self.items[code].get("ihtp")

    def quality(self, code):
        if not self.is_equipment(code):
            return None
        if "Unique" in self.tooltip_lines(code):
            return "legendary"
        if code in self.sets:
            return "rare"
        if code in self.sold:
            return "common"
        if code in self.creep_loot and (self.level(code) or 0) <= TRASH_LEVEL:
            return "common"
        return "uncommon"

    def quality_name(self, code, quality):
        plain = strip_colors(self.items[code]["unam"]).strip()
        m = LEVEL_SUFFIX.search(plain)
        name, suffix = (plain[:m.start()], plain[m.start():]) if m else (plain, "")
        color = QUALITY_COLORS[quality]
        return (f"{color}{name}|r" if color else name) + suffix

    def slot(self, code):
        o = self.items[code]
        return SLOT_OF.get((o.get("icla"), o.get("ilev", 0)))

    def is_recipe(self, code):
        return self.items[code]["_base"] == "iwbr"

    def recipe_text(self, code):
        result = self.scrolls.get(code)
        if result is None:
            return RECIPE_TAG + bare_name(self.items[code]["unam"]), split_level(strip_colors(self.items[code]["unam"]).strip())[1]
        plain = strip_colors(self.items[result]["unam"]).strip()
        if plain.startswith(RESOURCE_TAG):
            plain = plain[len(RESOURCE_TAG):]
        name, suffix = split_level(plain)
        return RECIPE_TAG + name, suffix

    def recipe_name(self, code):
        text, suffix = self.recipe_text(code)
        return f"{RECIPE_COLOR}{text}|r{suffix}"


PROSE = re.compile(r"^\[[^\]]+\]\s*[A-Za-z]")


def _stat_matches(line):
    if PROSE.match(strip_colors(line).strip()):
        return []
    out = []
    for m in STAT.finditer(line):
        name = _CANON[m.group("term").lower()]
        if m.group("sign") or (name in UNSIGNED_OK and "%" not in m.group("num")):
            out.append((m, name))
    return out


def glossary_text(text):
    lines = text.split("|n")
    for i, line in enumerate(lines):
        for m, name in reversed(_stat_matches(line)):
            line = line[:m.start("term")] + name + line[m.end("term"):]
        lines[i] = line
    return "|n".join(lines)


def glossary_problems(text):
    return [m.group("term") for line in (text or "").split("|n") for m, name in _stat_matches(line) if m.group("term") != name]


def glossary_targets(data, ext):
    if ext == "w3h":
        texts = objedit.wts_texts((MAP / "war3map.wts").read_bytes())
        buffs = _objects("w3h", texts)
        codes = re.findall(r'"(B\w{3})"', " ".join(re.findall(r"buffs = \{([^}]*)\}", _lua("src/systems/item_sets.lua"))))
        return [(c, f, buffs[c].get(f)) for c in codes for f in ("fube", "ftip")]
    return [(c, f, data.items[c].get(f)) for c in sorted(data.items) for f in ("ides", "utub")]


def glossary_ops(data, ext):
    ops = []
    for code, field, text in glossary_targets(data, ext):
        if text and glossary_text(text) != text:
            ops.append({"op": "set", "obj": code, "field": field, "level": 0, "value": glossary_text(text)})
    return ops


def quality_ops(data):
    ops = []
    for code in sorted(data.items):
        q = data.quality(code)
        if q is None:
            continue
        want = data.quality_name(code, q)
        for field in ("unam", "utip"):
            if data.items[code].get(field) != want:
                ops.append({"op": "set", "obj": code, "field": field, "level": 0, "value": want})
    return ops


# A tint multiplies the model texture: lighter than the name colours so the stock models keep their detail.
QUALITY_TINTS = {
    "common": (255, 255, 255),
    "uncommon": (110, 255, 110),
    "rare": (90, 160, 255),
    "legendary": (255, 150, 40),
}
TINT_FIELDS = ("iclr", "iclg", "iclb")
TINT_DEFAULT = 255


def tint(item):
    return tuple(item.get(field, TINT_DEFAULT) for field in TINT_FIELDS)


def tint_ops(data):
    ops = []
    for code in sorted(data.items):
        q = data.quality(code)
        if q is None:
            continue
        for field, want in zip(TINT_FIELDS, QUALITY_TINTS[q]):
            have = data.items[code].get(field)
            if have == want or (have is None and want == TINT_DEFAULT):
                continue
            if want == TINT_DEFAULT:
                ops.append({"op": "delete-field", "obj": code, "field": field, "level": 0})
            else:
                ops.append({"op": "set", "obj": code, "field": field, "level": 0, "type": "int", "value": want})
    return ops


def tint_lint(data):
    problems = []
    for code in sorted(data.items):
        q = data.quality(code)
        if q is not None and tint(data.items[code]) != QUALITY_TINTS[q]:
            problems.append(f"{code} tint: {tint(data.items[code])} is not the {q} tint {QUALITY_TINTS[q]}")
    return problems


def _recase(unam, plain):
    out, i = [], 0
    for part in re.split(r"(\|c[0-9a-fA-F]{8}|\|r)", unam):
        if COLOR.fullmatch(part):
            out.append(part)
        else:
            out.append(plain[i:i + len(part)])
            i += len(part)
    return "".join(out)


def ruled_name(data, code, unam):
    unam = re.sub(r"^((?:\|c[0-9a-fA-F]{8})?)(?:The|A|An) ", r"\1", unam)
    unam = re.sub(r"\s+((?:\|r)?)\s*$", r"\1", unam)
    if data.is_recipe(code):
        return data.recipe_name(code)
    plain = strip_colors(unam)
    name, rest = plain[:len(plain) - len(split_level(plain)[1])], split_level(plain)[1]
    head = RESOURCE_TAG if name.startswith(RESOURCE_TAG) else ""
    return _recase(unam, head + title_case(name[len(head):]) + rest)


def _replace_names(text, renames):
    parts = re.split(r"(\|c[0-9a-fA-F]{8}|\|r|\|n)", text)
    for i in range(0, len(parts), 2):
        for old, new in renames:
            parts[i] = re.sub(r"(?<![\w'])" + re.escape(old) + r"(?![\w'])", lambda _: new, parts[i])
    return "".join(parts)


def names_ops(data, overrides=None, text_fixes=()):
    old = {c: o.get("unam") or "" for c, o in data.items.items()}
    for code, unam in (overrides or {}).items():
        data.items[code]["unam"] = unam
    for recipes in (False, True):
        for code in sorted(data.items):
            if data.is_recipe(code) == recipes:
                data.items[code]["unam"] = ruled_name(data, code, data.items[code].get("unam") or "")
    renames = []
    for code in sorted(data.items):
        before, after = old[code], data.items[code]["unam"]
        if strip_colors(before) != strip_colors(after) and not data.is_recipe(code):
            for b, a in ((strip_colors(before).strip(), strip_colors(after).strip()), (bare_name(before), bare_name(after))):
                if b != a and (b, a) not in renames:
                    renames.append((b, a))
    renames = sorted(renames + list(text_fixes), key=lambda r: -len(r[0]))
    ops = []
    for code in sorted(data.items):
        o = data.items[code]
        if o["unam"] != old[code]:
            ops.append({"op": "set", "obj": code, "field": "unam", "level": 0, "value": o["unam"]})
        if "utip" in o and o["utip"] != o["unam"]:
            ops.append({"op": "set", "obj": code, "field": "utip", "level": 0, "value": o["unam"]})
            o["utip"] = o["unam"]
        for field in ("ides", "utub"):
            if o.get(field) and _replace_names(o[field], renames) != o[field]:
                o[field] = _replace_names(o[field], renames)
                ops.append({"op": "set", "obj": code, "field": field, "level": 0, "value": o[field]})
    return ops, renames


def set_name_ops(data):
    ops = []
    for code, field, text in glossary_targets(data, "w3h"):
        if field == "ftip" and text:
            want = title_case(LEADING_ARTICLE.sub("", text))
            if want != text:
                ops.append({"op": "set", "obj": code, "field": field, "level": 0, "value": want})
    return ops


def name_lint(data):
    problems = []
    for code, field, text in glossary_targets(data, "w3h"):
        if field == "ftip":
            for problem in name_problems(strip_colors(text)):
                problems.append(f"{code} ftip: set {text!r} {problem}")
    for code in sorted(data.items):
        o = data.items[code]
        unam, plain = o.get("unam") or "", strip_colors(o.get("unam"))
        for problem in name_problems(bare_name(unam)):
            problems.append(f"{code} unam: {plain!r} {problem}")
        if plain != " ".join(plain.split()):
            problems.append(f"{code} unam: {plain!r} stray spaces")
        if "utip" in o and o["utip"] != unam:
            problems.append(f"{code} utip: {o['utip']!r} is not the name {unam!r}")
        if data.is_recipe(code) and unam != data.recipe_name(code):
            problems.append(f"{code} unam: recipe {unam!r} is not {data.recipe_name(code)!r}")
    return problems


def slot_label(slot):
    return f"{LABEL_COLOR}{SLOT_LABELS[slot]}|r"


def labeled(text, slot):
    _, sep, rest = text.partition("|n")
    return slot_label(slot) + sep + rest


def slot_label_problems(code, slot, field, text):
    if slot not in SLOT_LABELS:
        return [f"{code}: equipment without a slot (item class and level)"]
    head = (text or "").split("|n")[0]
    if head != slot_label(slot):
        return [f"{code} {field}: first line {head!r} is not the {slot} label {slot_label(slot)!r}"]
    return []


def slots_ops(data):
    ops = []
    for code in sorted(data.items):
        if data.is_equipment(code):
            for field in TOOLTIP_FIELDS:
                text = data.items[code].get(field) or ""
                if not slot_label_problems(code, data.slot(code), field, text):
                    continue
                ops.append({"op": "set", "obj": code, "field": field, "level": 0, "value": labeled(text, data.slot(code)), "wts": True})
    return ops


def slot_lint(data):
    problems = []
    for code in sorted(data.items):
        if data.is_equipment(code):
            for field in TOOLTIP_FIELDS:
                problems += slot_label_problems(code, data.slot(code), field, data.items[code].get(field))
    return problems


def name_level(data, code):
    if data.is_recipe(code):
        return None
    m = LEVEL_SUFFIX.search(strip_colors(data.items[code].get("unam")))
    return int(m.group(1)) if m else None


def tooltip_level(data, code):
    m = TOOLTIP_LEVEL.search(strip_colors(data.items[code].get("ides") or ""))
    return int(m.group(1)) if m else None


def stated_level(data, code):
    level = name_level(data, code)
    return level if level is not None else tooltip_level(data, code)


def levels_ops(data):
    return [{"op": "set", "obj": code, "field": "ihtp", "level": 0, "value": stated_level(data, code)}
            for code in sorted(data.items)
            if stated_level(data, code) is not None and data.items[code].get("ihtp") != stated_level(data, code)]


def level_lint(data):
    return [f"{code} ihtp: required level {data.items[code].get('ihtp')} is not the level {stated_level(data, code)} in its name or tooltip"
            for code in sorted(data.items)
            if stated_level(data, code) is not None and data.items[code].get("ihtp") != stated_level(data, code)]


def item_stat_rows(text):
    return {code: {k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", body)}
            for code, body in re.findall(r'Stats\.define\("(\w{4})", \{([^}]*)\}\)', text)}


def bonus_abilities():
    _, f = objedit.load(str(MAP / "war3map.w3a"))
    stock = stock_fields.stock()
    out = {}
    for o in f.objects():
        base = objedit.show_id(o.oid)
        if o.table == "custom" and base in BONUS_FIELDS:
            values = objedit.fields(f, o, stock=stock)
            out[o.user_id] = (base, {fid: values[(fid, 1)] for fid in BONUS_FIELDS[base]})
    for base, fields in BONUS_FIELDS.items():
        out.setdefault(base, (base, {fid: stock.default("w3a", base, fid, 1) for fid in fields}))
    return out


def bonus_lines(base, values):
    if base == "AIx4":
        if len(set(values.values())) == 1 and values["Istr"]:
            return [("All Stats", float(values["Istr"]))]
        return [(BONUS_NAMES[fid], float(v)) for fid, v in values.items() if v]
    if base in ("AIsx", "AIs2"):
        return [("Attack Speed", round(values["Isx1"] * 100, 3))]
    if base == "AIrm":
        return [("Mana Regeneration", round(values["Imrp"] * 100, 3))]
    return [(BONUS_NAMES[fid], float(v)) for fid, v in values.items() if v]


def signed_lines(lines):
    out = [(name, value) for name, value, _ in stat_lines(lines)]
    return out + [(m.group("name"), -float(m.group("num"))) for m in map(NEGATIVE_LINE.match, lines) if m]


def normal_limit(stat, level, words, total):
    if stat in NEW_STATS:
        return limit(stat, level)
    if stat == "Armor":
        return armor_cap(level)
    if stat in REGENERATION:
        share = REGENERATION_SHARE
    else:
        share = CORE_SHARE if CORE_SLOTS.get(stat, set()) & words else NORMAL_SHARE
    return share * total / PRICES[stat]


def signature_limit(stat, level, total):
    if stat in NEVER_SIGNATURE:
        return None
    if stat in NEW_STATS:
        return SIGNATURE_FACTOR[stat] * limit(stat, level)
    return (SIGNATURE_REGENERATION_SHARE if stat in REGENERATION else SIGNATURE_SHARE) * total / PRICES[stat]


def normal_check(level, slot, lines):
    stats = stat_lines(lines)
    names = [name for name, _, _ in stats]
    words = slot_words(slot, names)
    total = budget(level, slot, False)
    problems, signature = [], []
    for m in map(NEGATIVE_LINE.match, lines):
        if m:
            problems.append(f"R1 negative line -{m.group('num')}{m.group('pct')} {m.group('name')}")
    if len(set(names)) != len(names):
        problems.append(f"R1 a stat twice {names}")
    for name, value, _ in stats:
        vp = PRICES[name] * value
        if vp < LINE_MIN_SHARE * total - 1e-6:
            problems.append(f"R3 {name} {value:g} is {vp:g} VP, under {LINE_MIN_SHARE:.0%} of the budget {total:g}")
        if name == "Health Regeneration" and value != int(value):
            problems.append(f"R3 Health Regeneration {value:g} is not a whole number")
        allowed = SLOTS.get(name)
        if allowed is not None and not allowed & words:
            if SIGNATURE_SLOTS.get(name, set()) & words:
                signature.append(name)
            else:
                problems.append(f"R6 {name} is not allowed on {sorted(words)}")
        if name in NEW_STATS and level < NEW_STAT_LEVEL:
            problems.append(f"R7 {name} below level {NEW_STAT_LEVEL}")
        normal, top = normal_limit(name, level, words, total), signature_limit(name, level, total)
        if value > normal + 1e-6:
            if top is None or value > top + 1e-6:
                what = f"the limit {normal:.4g}" if top is None else f"the signature limit {top:.4g}"
                problems.append(f"R4 {name} {value:g} above {what} at level {level}")
            elif name not in signature:
                signature.append(name)
    tag = "even"
    if len(signature) > 1:
        problems.append(f"R5 more than one signature line {sorted(signature)}")
    elif signature:
        name = signature[0]
        tag = f"signature: {name}"
        value = next(v for n, v, _ in stats if n == name)
        if PRICES[name] * value < SIGNATURE_MIN_SHARE * total - 1e-6:
            problems.append(f"R5 signature {name} is {PRICES[name] * value:g} VP, under {SIGNATURE_MIN_SHARE:.0%} of the budget {total:g}")
    low, high = SIGNATURE_COUNT if signature else STAT_COUNT
    if not low <= len(stats) <= high:
        problems.append(f"R1 {len(stats)} stat lines, not {low}-{high}" + (" on a signature item" if signature else ""))
    armor = sum(value for name, value, _ in stats if name == "Armor")
    if armor > armor_cap(level):
        problems.append(f"R2 Armor {armor:g} above the level {level} cap {armor_cap(level)}")
    for left, right in DEAD_PAIRS:
        if left & set(names) and right & set(names):
            problems.append(f"R8 dead pair {sorted(left & set(names))} with {sorted(right & set(names))}")
    return problems, tag


def item_tag(level, slot, lines):
    if "Unique" in lines:
        return "unique"
    return normal_check(level, slot, lines)[1]


def item_stat_problems(code, level, slot, lines, row):
    problems = []
    stats = stat_lines(lines)
    effects = effect_stats(lines)
    names = [name for name, _, _ in stats]
    unique = "Unique" in lines
    for name, value, pct in stats:
        if pct != (name in PERCENT):
            problems.append(f"{code}: {name} {'needs' if name in PERCENT else 'takes no'} a percent sign")
    shown = {STAT_KEYS[name]: value for name, value, _ in stats if name in STAT_KEYS}
    shown.update({STAT_KEYS[name]: value for name, value in effects.items()})
    for key in sorted(set(shown) | set(row)):
        if abs(shown.get(key, 0) - 100 * row.get(key, 0)) > 1e-6:
            problems.append(f"{code}: tooltip shows {key} {shown.get(key, 0):g}%, item_stats.lua gives {100 * row.get(key, 0):g}%")
    if unique:
        return problems + unique_problems(code, level, slot, lines)
    new = [name for name in names if name in NEW_STATS]
    if len(set(new) | set(effects)) > MAX_NEW_STATS:
        problems.append(f"{code}: R7 more than {MAX_NEW_STATS} new stats {sorted(set(new) | set(effects))}")
    for name, value in effects.items():
        if value > limit(name, level):
            problems.append(f"{code}: [{name}] {value:g}% above the limit outside a unique effect")
    problems += [f"{code}: {p}" for p in normal_check(level, slot, lines)[0]]
    return problems + _budget_problems(code, level, slot, stats, False)


def _budget_problems(code, level, slot, stats, unique):
    total = budget(level, slot, unique)
    low, high = window(total)
    vp = value_points(stats)
    if code in UNIQUE_REPRICE:
        high = max(high, UNIQUE_REPRICE[code])
    if not low - 1e-6 <= vp <= high + 1e-6:
        return [f"{code}: R2 {vp:g} VP outside {low:g}-{high:g} (budget {total:g})"]
    return []


def unique_problems(code, level, slot, lines):
    problems = []
    stats = stat_lines(lines)
    names = [name for name, _, _ in stats]
    if not STAT_COUNT[0] <= len(stats) <= STAT_COUNT[1]:
        problems.append(f"{code}: {len(stats)} stat lines, not {STAT_COUNT[0]}-{STAT_COUNT[1]}")
    if not unique_signature(level, slot, lines):
        problems.append(f"{code}: unique without a signature stat (over a limit or off-slot)")
    effects = effect_lines(lines)
    if len(effects) != 1:
        problems.append(f"{code}: unique with {len(effects)} effect lines, not one [Name] line")
    for line in lines:
        if EFFECT_STAT.match(line):
            problems.append(f"{code}: {line!r} is a stat with a name, not an effect")
    if "Parry" in names and slot_kind(slot, names) in WEAPON_KINDS:
        problems.append(f"{code}: Parry on a unique weapon")
    return problems + _budget_problems(code, level, slot, stats, True)


def ability_problems(code, iabi, lines, abilities):
    given = []
    for ability in filter(None, (iabi or "").split(",")):
        if ability in abilities:
            given += bonus_lines(*abilities[ability])
    given = sorted({name for name, _ in given})
    shown = sorted({name for name, _ in signed_lines(lines) if name not in STAT_KEYS})
    if given != shown:
        return [f"{code}: R1 abilities give {given}, the tooltip shows {shown}"]
    return []


def band(level):
    return 5 * (level // 5)


def band_problems(rows):
    problems = []
    bands, kinds = {}, {}
    for code, level, slot, lines in rows:
        bands.setdefault(band(level), []).append((code, item_tag(level, slot, lines)))
        key = (band(level), slot, frozenset(name for name, _, _ in stat_lines(lines)))
        kinds.setdefault(key, []).append(code)
    for b, items in sorted(bands.items()):
        signature = [code for code, tag in items if tag != "even"]
        if not 2 <= len(signature) <= len(items) // 2:
            problems.append(f"band {b}: R9 {len(signature)} signature items of {len(items)} (needs 2 to {len(items) // 2})")
    for (b, slot, _), codes in sorted(kinds.items(), key=lambda kv: kv[1]):
        if len(codes) > 1:
            problems.append(f"band {b}: R9 {', '.join(codes)} on {slot} carry the same stat kinds")
    return problems


def avoidance(dodge, parry):
    return 1 - (1 - dodge) * (1 - parry)


def best_avoidance(items):
    by_slot = {}
    for item in items:
        if item[2] or item[3]:
            by_slot.setdefault(item[1], []).append(item)

    def picks(slots):
        out = [()]
        for slot in slots:
            out = [p + (i,) for p in out for i in by_slot.get(slot, [])]
        return out

    groups = [[p for kit in WEAPON_KITS for p in picks(kit)]]
    for slot, count in KIT_LIMITS.items():
        groups.append([p for n in range(count + 1) for p in picks([slot] * n)])
    best = (0.0, ())
    states = {((), 0, 0): ()}
    for group in groups:
        nxt = {}
        for (kit, uniques, size), _ in states.items():
            for pick in group:
                u = uniques + sum(1 for i in pick if i[4])
                n = size + len(pick)
                if u <= 1 and n <= KIT_SIZE:
                    nxt[(kit + pick, u, n)] = ()
        states = nxt
    for kit, _, _ in states:
        value = avoidance(sum(i[2] for i in kit), sum(i[3] for i in kit))
        if value > best[0]:
            best = (value, tuple(sorted(i[0] for i in kit)))
    return best


def stats_lint(data):
    problems = []
    abilities = bonus_abilities()
    rows, avoiders = [], []
    for code in sorted(data.items):
        if not data.is_equipment(code):
            continue
        level, slot, lines = data.level(code) or 0, data.slot(code), data.tooltip_lines(code)
        problems += item_stat_problems(code, level, slot, lines, data.item_stats.get(code, {}))
        problems += ability_problems(code, data.items[code].get("iabi"), lines, abilities)
        unique = "Unique" in lines
        if not unique:
            rows.append((code, level, slot, lines))
        shown = dict((name, value) for name, value, _ in stat_lines(lines))
        shown.update(effect_stats(lines))
        avoiders.append((code, slot, shown.get("Dodge", 0) / 100, shown.get("Parry", 0) / 100, unique))
    problems += band_problems(rows)
    value, kit = best_avoidance(avoiders)
    if value >= MAX_AVOIDANCE:
        problems.append(f"R10 item avoidance {value:.1%} with {', '.join(kit)}, not under {MAX_AVOIDANCE:.0%}")
    for code in sorted(set(data.item_stats) - {c for c in data.items if data.is_equipment(c)}):
        problems.append(f"{code}: item_stats.lua row for an item that is not equipment")
    return problems


def lint(data):
    problems = stats_lint(data) + tint_lint(data) + slot_lint(data) + level_lint(data)
    for code in sorted(data.items):
        q = data.quality(code)
        if q is not None:
            want = data.quality_name(code, q)
            for field in ("unam", "utip"):
                if data.items[code].get(field) != want:
                    problems.append(f"{code} {field}: {data.items[code].get(field)!r} is not {q} {want!r}")
    for ext in ("w3t", "w3h"):
        for code, field, text in glossary_targets(data, ext):
            for term in glossary_problems(text):
                problems.append(f"{code} {field}: stat {term!r} is not in the glossary form")
    return problems + name_lint(data)


def write_ops(ops):
    return "[\n" + ",\n".join(json.dumps(o, ensure_ascii=False) for o in ops) + "\n]\n"


def main(argv):
    data = Data()
    if argv[1:] == ["quality"]:
        sys.stdout.write(write_ops(quality_ops(data)))
        return 0
    if argv[1:] == ["tints"]:
        sys.stdout.write(write_ops(tint_ops(data)))
        return 0
    if argv[1:2] == ["glossary"]:
        sys.stdout.write(write_ops(glossary_ops(data, argv[2] if len(argv) > 2 else "w3t")))
        return 0
    if argv[1:2] == ["names"]:
        ops = set_name_ops(data) if argv[2:] == ["w3h"] else names_ops(data)[0]
        sys.stdout.write(write_ops(ops))
        return 0
    if argv[1:] == ["levels"]:
        sys.stdout.write(write_ops(levels_ops(data)))
        return 0
    if argv[1:] == ["slots"]:
        sys.stdout.write(write_ops(slots_ops(data)))
        return 0
    if argv[1:] == ["lint"]:
        problems = lint(data)
        print("\n".join(problems) or "ok")
        return 1 if problems else 0
    if argv[1:] == ["tags"]:
        for code in sorted(data.items):
            if data.is_equipment(code):
                level, slot, lines = data.level(code), data.slot(code), data.tooltip_lines(code)
                print(code, level, slot, f"{value_points(stat_lines(lines)):g}", item_tag(level, slot, lines))
        return 0
    if argv[1:] == ["report"]:
        for code in sorted(data.items):
            q = data.quality(code)
            if q is not None:
                print(code, q, data.quality_name(code, q))
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
