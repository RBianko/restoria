"""Item name quality colors and tooltip stat glossary: rules, lint and ops generation.

python3 -I tools/item_style.py quality    ops that recolor equipment names by quality (w3t)
python3 -I tools/item_style.py glossary   ops that rename stats in item tooltips (w3t) or, with w3h, set buff texts
python3 -I tools/item_style.py names      ops that apply the name rules (w3t: Title Case, recipe pattern, utip = unam) or, with w3h, set buff names
python3 -I tools/item_style.py lint       names and stat words that break the rules (exit 1 if any)
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

MAP = ROOT / "map"

QUALITY_COLORS = {
    "common": None,
    "uncommon": "|cff00f000",
    "rare": "|cff0070dd",
    "legendary": "|cffff8000",
}
COLOR = re.compile(r"\|c[0-9a-fA-F]{8}|\|r")
LEVEL_SUFFIX = re.compile(r"\s*\((\d+)(?:st|nd|rd|th) level\)\s*$")
TRASH_LEVEL = 5

RECIPE_COLOR = "|cff66ccff"
RECIPE_TAG = "[Recipe] "
RESOURCE_TAG = "(Resource) "
SMALL_WORDS = {"a", "an", "the", "and", "or", "of", "in", "on", "to", "for", "with", "from", "by", "at"}
LEADING_ARTICLE = re.compile(r"^(The|A|An) ")

GLOSSARY = [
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


def strip_colors(text):
    return COLOR.sub("", text or "")


def _objects(ext, texts):
    _, f = objedit.load(str(MAP / f"war3map.{ext}"))
    out = {}
    for o in f.objects():
        if o.table != "custom":
            continue
        row = {"_base": objedit.show_id(o.oid)}
        for _flag, mods in o.sets:
            for m in mods:
                n = objedit.trigstr_id(m.value) if m.type == 3 else None
                row[objedit.show_id(m.fid)] = texts[n] if n is not None else m.value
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


def lint(data):
    problems = []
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
    if argv[1:2] == ["glossary"]:
        sys.stdout.write(write_ops(glossary_ops(data, argv[2] if len(argv) > 2 else "w3t")))
        return 0
    if argv[1:2] == ["names"]:
        ops = set_name_ops(data) if argv[2:] == ["w3h"] else names_ops(data)[0]
        sys.stdout.write(write_ops(ops))
        return 0
    if argv[1:] == ["lint"]:
        problems = lint(data)
        print("\n".join(problems) or "ok")
        return 1 if problems else 0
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
