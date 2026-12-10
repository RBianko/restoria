"""Generate src/generated/buff_registry.lua: the buffs the buff bar polls on heroes and the abilities that apply them.

usage:
  python3 tools/gen_buffs.py [--check]   write (or check) src/generated/buff_registry.lua from map/
  python3 tools/gen_buffs.py report      print the registry: buff, side, linking abilities
  python3 -I tools/gen_buffs.py stock    refresh tools/api/stock_buffs.txt from the installed game (CASC)

Registry = every buff in war3map.w3h plus every stock buff an ability used in the map applies. Used abilities: all of
war3map.w3a, the abilities of every unit and item in war3map.w3u / w3t (their own field or the stock base's list), and
every 4-letter string in src/ that names a stock ability, unit or item. Fields World Editor pruned fall back to stock.
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import objedit

ROOT = Path(__file__).resolve().parent.parent
MAP = ROOT / "map"
STOCK = ROOT / "tools" / "api" / "stock_buffs.txt"
OUT = "src/generated/buff_registry.lua"
LITERAL = re.compile(r"[\"']([A-Za-z0-9]{4})[\"']")
HOSTILE = {"enemy", "enemies"}
FRIENDLY = {"friend", "friendly", "allies", "ally", "self", "player"}

# Side guesses from targets that are wrong (a custom buff without links of its own follows its base's entry).
HARMFUL_OVERRIDES = {
    "BEim": False, "B2F1": False, "BNpi": False, "Bpig": False, "BOww": False, "BOwk": False,
    "Bdcb": False, "Bdcl": False, "Bdcm": False, "B01C": False,
    "BHtc": True, "BHbd": True, "BHbz": True, "Bpoi": True, "Bpsd": True, "Bprg": True,
}


class BuffError(Exception):
    pass


def split(value):
    if value is None:
        return []
    return [v.strip() for v in str(value).split(",") if v.strip() and v.strip() not in ("_", "-")]


def load_stock(path=STOCK):
    stock = {"abilities": {}, "buffs": {}, "effects": set(), "units": {}, "items": {}}
    for raw in path.read_text(encoding="utf-8").splitlines():
        if not raw or raw.startswith("#"):
            continue
        parts = raw.split("\t")
        kind, oid = parts[0], parts[1]
        if kind == "A":
            stock["abilities"][oid] = {"levels": int(parts[2]), "buffs": split(parts[3]), "area": parts[4] == "1",
                                       "targets": set(split(parts[5]))}
        elif kind == "B":
            stock["buffs"][oid] = parts[2] if len(parts) > 2 else ""
        elif kind == "E":
            stock["effects"].add(oid)
        elif kind == "U":
            stock["units"][oid] = split(parts[2] if len(parts) > 2 else "")
        elif kind == "I":
            stock["items"][oid] = split(parts[2] if len(parts) > 2 else "")
    return stock


def fields_of(o):
    out = {}
    for _flag, mods in o.sets:
        for m in mods:
            out.setdefault(objedit.show_id(m.fid), {})[m.lvl or 0] = m.value
    return out


def read_objects(path):
    if not path.exists():
        raise BuffError(f"{path.name} not found: the buff registry needs war3map.w3h, w3a, w3u and w3t")
    _, f = objedit.load(str(path))
    return [(o.user_id, objedit.show_id(o.oid), fields_of(o)) for o in f.objects()]


def wts_texts(map_dir):
    path = map_dir / "war3map.wts"
    return objedit.wts_texts(path.read_bytes()) if path.exists() else {}


def text(value, texts):
    n = objedit.trigstr_id(value)
    if n is not None:
        return texts.get(n, "")
    return value if isinstance(value, str) else None


def first(fields, fid):
    values = fields.get(fid)
    if not values:
        return None
    return values[min(values)]


def ability_info(base, fields, stock):
    """Buffs, area flag and target flags of an ability over all its levels; pruned levels read the stock base."""
    st = stock["abilities"].get(base, {"levels": 1, "buffs": [], "area": False, "targets": set()})
    levels = first(fields, "alev") or st["levels"] or 1
    buffs, targets, area = [], set(), False
    for lvl in range(1, max(1, int(levels)) + 1):
        own = fields.get("abuf", {})
        for b in (split(own[lvl]) if lvl in own else st["buffs"]):
            if b not in buffs:
                buffs.append(b)
        tars = fields.get("atar", {})
        targets |= set(split(tars[lvl])) if lvl in tars else st["targets"]
        areas = fields.get("aare", {})
        area = area or ((areas[lvl] or 0) > 0 if lvl in areas else st["area"])
    return {"buffs": buffs, "area": area, "targets": targets}


def code_literals(root):
    found = set()
    for path in sorted((root / "src").rglob("*.lua")):
        if path.relative_to(root).as_posix() == OUT:
            continue
        found.update(LITERAL.findall(path.read_text(encoding="utf-8")))
    return found


def used_abilities(abilities, units, items, literals, stock):
    used = [oid for oid, _base, _f in abilities]
    custom_units = {oid: (base, f) for oid, base, f in units}
    custom_items = {oid: (base, f) for oid, base, f in items}

    def unit_list(uid):
        if uid in custom_units:
            base, f = custom_units[uid]
            stock_list = stock["units"].get(base, [])
            own = split(first(f, "uabi")) if "uabi" in f else None
            hero = split(first(f, "uhab")) if "uhab" in f else None
            if own is None and hero is None:
                return stock_list
            return (own if own is not None else []) + (hero if hero is not None else [])
        return stock["units"].get(uid, [])

    def item_list(iid):
        if iid in custom_items:
            base, f = custom_items[iid]
            return split(first(f, "iabi")) if "iabi" in f else stock["items"].get(base, [])
        return stock["items"].get(iid, [])

    names = [oid for oid, _b, _f in units] + [oid for oid, _b, _f in items] + sorted(literals)
    for name in names:
        for a in unit_list(name) + item_list(name):
            used.append(a)
        if name in stock["abilities"]:
            used.append(name)
    seen, out = set(), []
    for a in used:
        if a not in seen:
            seen.add(a)
            out.append(a)
    return out


def side(target_sets):
    hostile = sum(1 for t in target_sets if t & HOSTILE and not t & FRIENDLY)
    friendly = sum(1 for t in target_sets if t & FRIENDLY and not t & HOSTILE)
    return hostile > friendly


def registry(custom_buffs, abilities, used, stock, texts):
    """custom_buffs / abilities: [(user id, base id, fields)]; used: ability ids in order."""
    w3a = {oid: (base, f) for oid, base, f in abilities}
    w3h = {oid: (base, f) for oid, base, f in custom_buffs}
    named = {b for st in stock["abilities"].values() for b in st["buffs"]}
    known = (set(stock["buffs"]) | named) - stock["effects"]
    links, missing, targets_of = [], [], {}
    for a in used:
        if a in w3a:
            info = ability_info(w3a[a][0], w3a[a][1], stock)
        elif a in stock["abilities"]:
            info = ability_info(a, {}, stock)
        else:
            continue
        buffs = []
        for b in info["buffs"]:
            if b in w3h or b in known:
                buffs.append(b)
                targets_of.setdefault(b, []).append(info["targets"])
            elif b not in stock["effects"]:
                missing.append((a, b))
        if buffs:
            links.append({"ability": a, "buffs": buffs, "area": info["area"]})
    stock_targets = {}
    for a, st in sorted(stock["abilities"].items()):
        for b in st["buffs"]:
            stock_targets.setdefault(b, []).append(st["targets"])
    ids = sorted(set(w3h) | set(targets_of))
    rows = []
    for b in ids:
        base, f = w3h.get(b, (b, {}))
        own = targets_of.get(b)
        if b in HARMFUL_OVERRIDES:
            harmful = HARMFUL_OVERRIDES[b]
        elif not own and base in HARMFUL_OVERRIDES:
            harmful = HARMFUL_OVERRIDES[base]
        else:
            harmful = side(own or stock_targets.get(base) or stock_targets.get(b) or [])
        icon = text(first(f, "fart"), texts) or stock["buffs"].get(base) or stock["buffs"].get(b) or ""
        rows.append({"id": b, "harmful": harmful, "name": text(first(f, "ftip"), texts), "tip": text(first(f, "fube"), texts),
                     "icon": icon.split(",")[0], "custom": b in w3h})
    return {"buffs": rows, "links": links, "missing": missing}


def lua_string(s):
    out = s.replace("\\", "\\\\").replace('"', '\\"').replace("\r\n", "\\n").replace("\n", "\\n").replace("\r", "\\n")
    return '"' + out + '"'


def render(reg):
    lines = ["-- Generated by tools/gen_buffs.py from map/war3map.w3h, w3a, w3u, w3t and src/: edit the map, not this file.",
             "BuffRegistry = {", "\tbuffs = {"]
    for r in reg["buffs"]:
        parts = [lua_string(r["id"]), f"harmful = {'true' if r['harmful'] else 'false'}"]
        for key in ("name", "tip"):
            if r[key]:
                parts.append(f"{key} = {lua_string(r[key])}")
        if r["icon"]:
            parts.append(f"icon = {lua_string(r['icon'])}")
        lines.append("\t\t{" + ", ".join(parts) + "},")
    lines += ["\t},", "\tlinks = {"]
    for link in reg["links"]:
        buffs = ", ".join(lua_string(b) for b in link["buffs"])
        lines.append(f"\t\t{{{lua_string(link['ability'])}, buffs = {{{buffs}}}, area = {'true' if link['area'] else 'false'}}},")
    lines += ["\t},", "}"]
    return "\n".join(lines) + "\n"


def collect(map_dir=MAP, root=ROOT, stock=None):
    stock = stock or load_stock()
    texts = wts_texts(map_dir)
    buffs = read_objects(map_dir / "war3map.w3h")
    abilities = read_objects(map_dir / "war3map.w3a")
    units = read_objects(map_dir / "war3map.w3u")
    items = read_objects(map_dir / "war3map.w3t")
    used = used_abilities(abilities, units, items, code_literals(root), stock)
    return registry(buffs, abilities, used, stock, texts)


def generate(map_dir=MAP, root=ROOT, stock=None):
    reg = collect(map_dir, root, stock)
    if reg["missing"]:
        raise BuffError("abilities name buffs that exist nowhere: " + ", ".join(f"{a} -> {b}" for a, b in reg["missing"]))
    return {OUT: render(reg)}


def stale(out, root=ROOT):
    return [rel for rel, body in out.items() if not (root / rel).exists() or (root / rel).read_text(encoding="utf-8") != body]


def write(out, root=ROOT):
    changed = stale(out, root)
    for rel in changed:
        (root / rel).write_text(out[rel], encoding="utf-8", newline="\n")
    return changed


def refresh_stock():
    import stock_units
    casc = stock_units.Casc()
    layers = [stock_units.CUSTOM_BALANCE] + stock_units.MOUNTS
    abilities = stock_units.parse_slk(casc.read("units\\abilitydata.slk", layers))
    buffdata = stock_units.parse_slk(casc.read("units\\abilitybuffdata.slk", layers))
    units = stock_units.parse_slk(casc.read("units\\unitabilities.slk", layers))
    items = stock_units.parse_slk(casc.read("units\\itemdata.slk", layers))
    skin = {}
    stock_units.parse_ini(casc.read("units\\abilityskin.txt"), skin)
    lines = ["# Stock ability buffs (A id levels buffs area targets), buff icons (B), effects (E), unit (U) and item (I) "
             "ability lists. Refresh: python3 -I tools/gen_buffs.py stock"]
    for aid in sorted(abilities):
        row = abilities[aid]
        buffs, targets, area = [], [], False
        for lvl in range(1, 5):
            for b in split(row.get(f"BuffID{lvl}")):
                if b not in buffs:
                    buffs.append(b)
            for t in split(row.get(f"targs{lvl}")):
                if t not in targets:
                    targets.append(t)
            try:
                area = area or float(row.get(f"Area{lvl}") or 0) > 0
            except ValueError:
                pass
        levels = row.get("levels") or "1"
        lines.append("\t".join(["A", aid, levels.strip(), ",".join(buffs), "1" if area else "0", ",".join(targets)]))
    for bid in sorted(buffdata):
        if buffdata[bid].get("isEffect", "0").strip() == "1":
            lines.append(f"E\t{bid}")
        else:
            lines.append(f"B\t{bid}\t{skin.get(bid, {}).get('Buffart', '')}")
    for uid in sorted(units):
        abil = split(units[uid].get("abilList")) + split(units[uid].get("heroAbilList"))
        lines.append(f"U\t{uid}\t{','.join(abil)}")
    for iid in sorted(items):
        lines.append(f"I\t{iid}\t{','.join(split(items[iid].get('abilList')))}")
    STOCK.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"wrote {STOCK.relative_to(ROOT)}: {len(abilities)} abilities, {len(buffdata)} buffs, {len(units)} units, {len(items)} items")


def report():
    reg = collect()
    by_buff = {}
    for link in reg["links"]:
        for b in link["buffs"]:
            by_buff.setdefault(b, []).append(link["ability"])
    for r in reg["buffs"]:
        print(f"{r['id']}\t{'debuff' if r['harmful'] else 'buff'}\t{'custom' if r['custom'] else 'stock'}\t{r['name'] or '-'}\t"
              f"{','.join(by_buff.get(r['id'], []))}")
    custom = sum(1 for r in reg["buffs"] if r["custom"])
    print(f"{len(reg['buffs'])} buffs ({custom} custom, {len(reg['buffs']) - custom} stock), {len(reg['links'])} linking abilities")
    for a, b in reg["missing"]:
        print(f"missing: {a} -> {b}")


def main(argv):
    if argv[1:] == ["stock"]:
        refresh_stock()
        return
    if argv[1:] == ["report"]:
        report()
        return
    if argv[1:] not in ([], ["--check"]):
        sys.exit(__doc__)
    try:
        out = generate()
    except BuffError as e:
        sys.exit(str(e))
    if argv[1:] == ["--check"]:
        bad = stale(out)
        if bad:
            sys.exit("stale against map/: " + ", ".join(bad) + " (run python3 tools/build.py)")
        print("buff registry up to date")
        return
    changed = write(out)
    print("generated " + (", ".join(changed) if changed else "nothing new"))


if __name__ == "__main__":
    main(sys.argv)
