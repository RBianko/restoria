"""Item name quality colors and tooltip stat glossary: rules, lint and ops generation.

python3 -I tools/item_style.py quality    ops that recolor equipment names by quality (w3t)
python3 -I tools/item_style.py glossary   ops that rename stats in item tooltips (w3t) or, with w3h, set buff texts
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


def _entries(body):
    return [(code, float(chance)) for code, chance in re.findall(r'\{"(\w{4})", ([\d.]+)', body)]


class Data:
    def __init__(self):
        texts = objedit.wts_texts((MAP / "war3map.wts").read_bytes())
        self.items = _objects("w3t", texts)
        self.units = _objects("w3u", texts)
        zones, bosses = _lua("src/systems/drops.lua").split("local BOSSES")
        self.creeps = {u: _entries(b) for u, b in re.findall(r'\{unit = "(\w{4})", items = \{(.*)\}\},\n', zones)}
        self.bosses = {n: _entries(b) for n, b in re.findall(r'\{boss = "(\w+)", items = \{(.*?)\n\t\t\}\},', bosses, re.S)}
        self.recipes = {r: [(c, int(n)) for c, n in re.findall(r'\{"(\w+)", (\d+)\}', b)]
                        for r, b in re.findall(r'\{result = "(\w+)", needs = \{(.*?)\}\},', _lua("src/systems/craft.lua"))}
        self.sets = [c for b in re.findall(r'items = \{([^}]*)\}', _lua("src/systems/item_sets.lua")) for c in re.findall(r'"(\w+)"', b)]
        self.shops = {u: [c for c in (o.get("usei") or "").split(",") if c] for u, o in self.units.items() if o.get("usei")}
        self.sold = {c for goods in self.shops.values() for c in goods}
        self.creep_loot = {c for row in self.creeps.values() for c, _ in row}
        self.boss_loot = {c for row in self.bosses.values() for c, _ in row}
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
    return problems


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
