import math
import os
import re

import item_style
import objedit as oe
import vault_common
from vault_common import GEN_START, ROOT, VAULT, link, md_table, safe_name, strip_colors, tooltip_lines, write_note

MAP = os.path.join(ROOT, "map")
ITEMS_DIR = "3 Предметы/Предметы"
SETS_DIR = "3 Предметы/Сеты"
SHOPS_DIR = "3 Предметы/Магазины"

VP_COST = {("%" if name in item_style.PERCENT else "") + name.lower(): cost for name, cost in item_style.PRICES.items()}

TOWNS = [
    ("The Great Forest", -900, -7900, 3500),
    ("Middlestone", -700, 3000, 3500),
    ("Город Frozen Valley", -19500, -9000, 2500),
    ("Gravewatch", -8800, 900, 2000),
]
ZONES = [
    ("Bandit Camps", -19300, -10650, -7612, -1343),
    ("Frozen Valley", -18040, -10770, -18180, -8570),
]


def _texts():
    with open(os.path.join(MAP, "war3map.wts"), "rb") as f:
        return oe.wts_texts(f.read())


def _objects(ext, texts):
    _, f = oe.load(os.path.join(MAP, "war3map." + ext))
    out = {}
    for o in f.objects():
        if o.table != "custom":
            continue
        fields = oe.fields(f, o, texts)
        fields["_base"] = oe.show_id(o.oid)
        out[o.user_id] = fields
    return out


def _lua(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as f:
        return f.read()


def _sets():
    rows = []
    for m in re.finditer(r'\{name = "([^"]+)", tooltip = "(\w+)", buffs = \{([^}]*)\}, items = \{([^}]*)\}', _lua("src/systems/item_sets.lua")):
        rows.append({
            "name": m.group(1),
            "buffs": re.findall(r'"(\w+)"', m.group(3)),
            "items": re.findall(r'"(\w+)"', m.group(4)),
        })
    return rows


def _recipes():
    out = {}
    for m in re.finditer(r'\{result = "(\w+)", needs = \{(.*?)\}\},', _lua("src/systems/craft.lua")):
        out[m.group(1)] = [(code, int(n)) for code, n in re.findall(r'\{"(\w+)", (\d+)\}', m.group(2))]
    return out


def _placed():
    pat = re.compile(r'CreateUnit\(\s*\w+\s*,\s*FourCC\("(\w{4})"\)\s*,\s*(-?[\d.]+)\s*,\s*(-?[\d.]+)')
    out = {}
    for m in pat.finditer(_lua("src/generated/units.lua")):
        out.setdefault(m.group(1), []).append((float(m.group(2)), float(m.group(3))))
    return out


def _place(x, y):
    for name, tx, ty, r in TOWNS:
        if math.hypot(x - tx, y - ty) <= r:
            return name
    for name, x0, x1, y0, y1 in ZONES:
        if x0 <= x <= x1 and y0 <= y <= y1:
            return name
    return None


def _item_kind(code, f, title, lines):
    base = f["_base"]
    if base == "iwbr" or title.startswith("[Recipe]"):
        return "recipe"
    if "Quest item" in " ".join(lines) or "Quest Item" in " ".join(lines) or base in ("kymn", "schl", "rsps", "pnvl", "totw"):
        return "quest"
    if f.get("icla") == "Artifact" and "[Stats]" not in lines:
        return "quest"
    if base == "rat3" or title.startswith("(Resource)"):
        return "material"
    if base in ("texp", "tgxp") or title.lower().startswith("book of profession"):
        return "book"
    if base in ("pghe", "pgma"):
        return "potion"
    if any(l in ("[Stats]", "Unique") for l in lines[:3]):
        return "equipment"
    return "other"


def _display_name(title):
    name = re.sub(r"\s*\(\d+(st|nd|rd|th) level\)\s*$", "", title)
    name = re.sub(r"^\(Resource\)\s*", "", name)
    m = re.match(r"^\[Recipe\]\s*(.*)$", name)
    if m:
        name = m.group(1) + " Recipe"
    return safe_name(name)


def _level(title, lines):
    m = re.search(r"\((\d+)(st|nd|rd|th) level\)", title)
    if m:
        return int(m.group(1))
    for l in lines:
        m = re.match(r"Required: (\d+) Level", l)
        if m:
            return int(m.group(1))
    return None


def _stats(lines):
    stats, effects, vp, known = [], [], 0.0, True
    for l in lines:
        m = re.match(r"^\+\s*([\d.]+)\s*(%?)\s*(.+)$", l)
        if m:
            stats.append(l)
            key = (m.group(2) + m.group(3)).strip().lower()
            cost = VP_COST.get(key)
            if cost is None:
                known = False
            else:
                vp += float(m.group(1)) * cost
        elif l.startswith("[") and l not in ("[Stats]",):
            effects.append(l)
    if not stats:
        return stats, effects, None
    return stats, effects, (round(vp, 1) if known else None)


def _tag(f, lines):
    m = item_style.LEVEL_SUFFIX.search(strip_colors(f.get("unam", "")))
    level = int(m.group(1)) if m else f.get("ihtp") or 0
    return item_style.item_tag(level, item_style.SLOT_OF.get((f.get("icla"), f.get("ilev", 0))), lines)


def _is_hand_note(path):
    if not os.path.exists(path):
        return False
    with open(path, encoding="utf-8") as f:
        return GEN_START not in f.read()


BASE_DROPS = """```base
filters:
  and:
    - or:
        - file.inFolder("4 Локации/Мобы")
        - file.inFolder("4 Локации/Боссы")
    - file.hasLink(this.file)
views:
  - type: table
    name: Падает с
    order:
      - file.name
      - level
```"""

BASE_SOLD = """```base
filters:
  and:
    - file.inFolder("3 Предметы/Магазины")
    - file.hasLink(this.file)
views:
  - type: table
    name: Продаётся
    order:
      - file.name
      - location
```"""

BASE_QUESTS = """```base
filters:
  and:
    - file.inFolder("4 Локации/Квесты")
    - file.hasLink(this.file)
views:
  - type: table
    name: Награда за квест
    order:
      - file.name
      - location
```"""

BASE_USED_IN = """```base
filters:
  and:
    - file.inFolder("3 Предметы/Предметы")
    - file.hasLink(this.file)
views:
  - type: table
    name: Используется в рецептах
    order:
      - file.name
      - level
```"""

BASE_SET_ITEMS = """```base
filters:
  and:
    - file.inFolder("3 Предметы/Предметы")
    - file.hasLink(this.file)
views:
  - type: table
    name: Предметы сета
    order:
      - file.name
      - level
      - slot
      - stats
      - vp
```"""


def item_backrefs(kind):
    parts = ["### Откуда", BASE_DROPS, BASE_SOLD, BASE_QUESTS]
    if kind in ("material", "recipe", "equipment", "quest", "other"):
        parts.append(BASE_USED_IN)
    return "\n\n".join(parts)


# Test items the owner does not want in the docs; they stay in the map.
HIDDEN_ITEMS = {"I00M", "I00R", "I00T"}


def _drop_hidden(names):
    for name in names:
        rel = os.path.join(ITEMS_DIR, name + ".md")
        path = os.path.join(VAULT, rel)
        if os.path.exists(path) and not _is_hand_note(path):
            os.remove(path)
        vault_common.load_state().pop(rel, None)


def move_renamed(names, folder=ITEMS_DIR):
    path = os.path.join(vault_common.VAULT, folder)
    if not os.path.isdir(path):
        return {}
    moves = {}
    for fn in sorted(os.listdir(path)):
        if not fn.endswith(".md") or _is_hand_note(os.path.join(path, fn)):
            continue
        old = fn[:-3]
        new = names.get(vault_common.prop(vault_common.read_props(os.path.join(folder, fn)), "rawcode"))
        if new is not None and new != old and vault_common.move_note(os.path.join(folder, fn), os.path.join(folder, new + ".md")):
            moves[old] = new
    if moves:
        vault_common.rewrite_links(moves)
    return moves


def export():
    texts = _texts()
    items = _objects("w3t", texts)
    hidden = {code: items.pop(code) for code in HIDDEN_ITEMS if code in items}
    units = _objects("w3u", texts)
    buffs = _objects("w3h", texts)
    sets = _sets()
    recipes = _recipes()
    placed = _placed()

    titles = {code: strip_colors(f.get("unam", "")) for code, f in items.items()}
    names = {code: _display_name(t) for code, t in titles.items() if _display_name(t)}
    counts = {}
    for n in names.values():
        counts[n] = counts.get(n, 0) + 1
    names = {code: (n if counts[n] == 1 else "%s (%s)" % (n, code)) for code, n in names.items()}

    set_of = {}
    for s in sets:
        for code in s["items"]:
            set_of[code] = s["name"] + " Set"

    _drop_hidden("%s (%s)" % (_display_name(strip_colors(f.get("unam", ""))), code) for code, f in hidden.items())
    _drop_hidden(_display_name(strip_colors(f.get("unam", ""))) for f in hidden.values())

    move_renamed(names)

    for code, f in sorted(items.items()):
        if code not in names:
            continue
        name = names[code]
        path = os.path.join(VAULT, ITEMS_DIR, name + ".md")
        if _is_hand_note(path):
            continue
        tip = f.get("utub") or f.get("ides") or ""
        lines = tooltip_lines(tip)
        kind = _item_kind(code, f, titles[code], lines)
        stats, effects, vp = _stats(lines) if kind == "equipment" else ([], [], None)
        slot = lines[0] if kind in ("equipment", "recipe") and lines and lines[0] not in ("Composition:",) else None
        recipe = recipes.get(code)
        props = {
            "type": kind,
            "rawcode": code,
            "level": (f.get("ihtp") or None) if kind == "equipment" and f.get("ihtp") else _level(titles[code], lines),
            "slot": slot,
            "set": link(set_of[code]) if code in set_of else None,
            "stats": stats or None,
            "effects": effects or None,
            "vp": vp,
            "tag": _tag(f, lines) if kind == "equipment" else None,
            "gold": f.get("igol") or None,
            "unique": True if kind == "equipment" and "Unique" in lines[:3] else None,
            "recipe": [link(names[c]) for c, _ in recipe if c in names] if recipe else None,
            "status": "in_map",
        }
        body = ["**%s** `%s`" % (titles[code], code), "", "```", "\n".join(lines) if lines else "(нет тултипа)", "```"]
        if recipe:
            body += ["", "### Рецепт", "", md_table(["Компонент", "Шт."], [[link(names.get(c, c)), n] for c, n in recipe])]
        body += ["", item_backrefs(kind)]
        write_note(os.path.join(ITEMS_DIR, name + ".md"), props, "\n".join(body))

    for s in sets:
        set_name = s["name"] + " Set"
        path = os.path.join(VAULT, SETS_DIR, set_name + ".md")
        if _is_hand_note(path):
            continue
        last = buffs.get(s["buffs"][-1], {})
        bonus = tooltip_lines(last.get("fube", ""))
        props = {
            "type": "set",
            "items": [link(names[c]) for c in s["items"] if c in names],
            "pieces": len(s["items"]),
            "bonuses": bonus or None,
            "status": "in_map",
        }
        body = ["**%s**" % strip_colors(last.get("ftip", set_name)), "", "### Бонусы", ""]
        body += ["- %s" % b for b in bonus] or ["- (нет)"]
        body += ["", BASE_SET_ITEMS]
        write_note(os.path.join(SETS_DIR, set_name + ".md"), props, "\n".join(body))

    shops = set()
    for code, f in sorted(units.items()):
        goods = [c for c in (f.get("usei") or "").split(",") if c]
        if not goods:
            continue
        name = safe_name(f.get("unam", code))
        path = os.path.join(VAULT, SHOPS_DIR, name + ".md")
        if _is_hand_note(path):
            continue
        spots = placed.get(code, [])
        where = _place(*spots[0]) if spots else None
        if code == "n016":
            where = "Bandit Camps"
        props = {
            "type": "shop",
            "rawcode": code,
            "location": link(where) if where else None,
            "sells": [link(names[c]) for c in goods if c in names],
            "status": "in_map",
        }
        rows = []
        for c in goods:
            it = items.get(c, {})
            rows.append([link(names[c]) if c in names else c, _level(titles.get(c, ""), tooltip_lines(it.get("utub", ""))) or "", it.get("igol") or ""])
        body = ["**%s** `%s`" % (strip_colors(f.get("unam", code)), code), ""]
        if spots:
            body.append("Стоит в (%d, %d)%s." % (spots[0][0], spots[0][1], "" if where else ", зона не определена"))
        else:
            body.append("На карте не размещён.")
        body += ["", "### Товары", "", md_table(["Товар", "Ур.", "Цена"], rows)]
        write_note(os.path.join(SHOPS_DIR, name + ".md"), props, "\n".join(body))
        shops.add(name + ".md")

    retire_shops(shops, units, placed)


# A shop note whose unit sells nothing any more keeps its hand-written text; its goods leave the properties and the block.
def retire_shops(shops, units, placed):
    folder = os.path.join(vault_common.VAULT, SHOPS_DIR)
    if not os.path.isdir(folder):
        return
    for fn in sorted(os.listdir(folder)):
        rel = os.path.join(SHOPS_DIR, fn)
        if not fn.endswith(".md") or fn in shops or _is_hand_note(os.path.join(folder, fn)):
            continue
        code = vault_common.prop(vault_common.read_props(rel), "rawcode")
        if code is None:
            continue
        unit = units.get(code)
        spots = placed.get(code, []) if unit is not None else []
        where = _place(*spots[0]) if spots else None
        props = {
            "type": "shop",
            "rawcode": code,
            "location": link(where) if where else None,
            "sells": None,
            "status": "not_selling" if unit is not None else "not_in_map",
        }
        title = strip_colors(unit.get("unam", code)) if unit is not None else fn[:-3]
        body = ["**%s** `%s`" % (title, code), ""]
        if spots:
            body.append("Стоит в (%d, %d)%s." % (spots[0][0], spots[0][1], "" if where else ", зона не определена"))
            body.append("")
        body.append("Ничего не продаёт: у юнита в карте нет товаров." if unit is not None else "Юнита больше нет в карте.")
        write_note(rel, props, "\n".join(body))


if __name__ == "__main__":
    export()
