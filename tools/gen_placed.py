"""Generate the script side of placed units, items and rects from the World Editor files in map/.

usage:
  python3 tools/gen_placed.py [--check]   write (or check) src/generated/{units,items,unit_item_tables,regions}.lua
                                          and the gg_unit_* / gg_rct_* lines of src/generated/handle_variables.lua
  python3 -I tools/gen_placed.py stock    refresh tools/api/stock_objects.txt from the installed game (CASC)

tools/build.py runs the generator first, so a plain build is enough after a World Editor save lands in map/.
"""
import math
import re
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import objedit

ROOT = Path(__file__).resolve().parent.parent
MAP = ROOT / "map"
GENERATED = ROOT / "src" / "generated"
STOCK = ROOT / "tools" / "api" / "stock_objects.txt"
CODE_DIRS = ("src", "autotest")

NEUTRAL = {24: "PLAYER_NEUTRAL_AGGRESSIVE", 27: "PLAYER_NEUTRAL_PASSIVE"}
# The doo only says an ability is on autocast; the order that switches it on comes from ability data.
AUTOCAST_ORDERS = {
    "ACbl": ["bloodluston"],
    "Aro1": ["root"],
    "A02O": [""],
    "A02P": [""],
    "A02S": [""],
}
# Boss loot moved to Drops rows in Lua; the preplaced boss keeps no World Editor item table.
NO_DROP_TABLE_TYPES = {"n004", "n00G", "n00N"}
# Code still names these units; the owner removed them in World Editor, so they stay nil.
GONE_UNITS = {"gg_unit_nina_0795", "gg_unit_n00I_0434"}
# Kept until the owner decides: the old doo set 0 mana on these casters and World Editor read it back as default.
START_MANA_ZERO_TYPES = {"ngh2", "n019"}
# Bit 16 of the owner field marks an ancient placed uprooted.
UPROOTED = 0x10000
ITEM_DEFAULTS = {"player": 27, "hp": -1, "mp": -1, "table": -1, "drops": [], "gold": 0, "acq": 0.0, "level": 0, "str": 0,
                 "agi": 0, "int": 0, "items": [], "abilities": [], "color": -1, "waygate": -1}
HANDLE_LINE = re.compile(r"^gg_(?:rct|unit)_\w+ = nil$")
UNIT_NAME = re.compile(r"\bgg_unit_([A-Za-z0-9]{4})_(\d{4,})\b")


class PlacedError(Exception):
    pass


def fourcc(b):
    return b.decode("latin1")


def parse_units(data):
    if data[:4] != b"W3do":
        raise PlacedError("war3mapUnits.doo: bad header")
    version, sub, count = struct.unpack_from("<3I", data, 4)
    if version != 13:
        raise PlacedError(f"war3mapUnits.doo: version {version}, only World Editor 2.0 saves (13) are supported")
    p = 16
    units = []
    for _ in range(count):
        u = {"type": fourcc(data[p:p + 4]), "variation": struct.unpack_from("<I", data, p + 4)[0]}
        u["x"], u["y"], u["z"], u["angle"], u["sx"], u["sy"], u["sz"] = struct.unpack_from("<7f", data, p + 8)
        p += 36
        u["skin"] = fourcc(data[p:p + 4])
        p += 8
        u["flags"] = data[p]
        u["player"] = struct.unpack_from("<I", data, p + 1)[0]
        u["hp"], u["mp"], u["table"] = struct.unpack_from("<3i", data, p + 7)
        p += 19
        sets = []
        nsets = struct.unpack_from("<I", data, p)[0]
        p += 4
        for _s in range(nsets):
            n = struct.unpack_from("<I", data, p)[0]
            p += 4
            sets.append([(fourcc(data[p + 8 * i:p + 8 * i + 4]), struct.unpack_from("<i", data, p + 8 * i + 4)[0])
                         for i in range(n)])
            p += n * 8
        u["drops"] = sets
        u["gold"] = struct.unpack_from("<I", data, p)[0]
        u["acq"] = struct.unpack_from("<f", data, p + 4)[0]
        u["level"], u["str"], u["agi"], u["int"] = struct.unpack_from("<4i", data, p + 8)
        p += 24
        n = struct.unpack_from("<I", data, p)[0]
        u["items"] = [(struct.unpack_from("<i", data, p + 4 + 8 * i)[0], fourcc(data[p + 8 + 8 * i:p + 12 + 8 * i]))
                      for i in range(n)]
        p += 4 + n * 8
        n = struct.unpack_from("<I", data, p)[0]
        u["abilities"] = [(fourcc(data[p + 4 + 12 * i:p + 8 + 12 * i]),) + struct.unpack_from("<2i", data, p + 8 + 12 * i)
                          for i in range(n)]
        p += 4 + n * 12
        u["random"] = struct.unpack_from("<i", data, p)[0]
        p += 4
        if u["random"] == 0:
            p += 4
        elif u["random"] == 1:
            p += 8
        else:
            p += 4 + 8 * struct.unpack_from("<I", data, p)[0]
        u["color"], u["waygate"], u["id"] = struct.unpack_from("<3i", data, p)
        p += 24
        units.append(u)
    if p != len(data):
        raise PlacedError(f"war3mapUnits.doo: parsed {p} of {len(data)} bytes")
    return units


def _cstr(data, p):
    end = data.index(b"\0", p)
    return data[p:end].decode("utf-8"), end + 1


def parse_regions(data):
    version, count = struct.unpack_from("<2I", data, 0)
    if version not in (5, 7):
        raise PlacedError(f"war3map.w3r: unsupported version {version}")
    p = 8
    regions = []
    for _ in range(count):
        rect = struct.unpack_from("<4f", data, p)
        name, p = _cstr(data, p + 16)
        rid = struct.unpack_from("<I", data, p)[0]
        weather = data[p + 4:p + 8]
        sound, p = _cstr(data, p + 8)
        p += 4
        if version >= 7:
            p += 8
        regions.append({"name": name, "rect": rect, "id": rid, "sound": sound,
                        "weather": fourcc(weather) if weather != bytes(4) else None})
    if p != len(data):
        raise PlacedError(f"war3map.w3r: parsed {p} of {len(data)} bytes")
    return regions


def region_var(name):
    return "gg_rct_" + "".join(c if c.isascii() and (c.isalnum() or c == "_") else "_" * len(c.encode()) for c in name)


def read_stock(path=STOCK):
    kinds = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if line and not line.startswith("#"):
            oid, *flags = line.split()
            kinds[oid] = set(flags)
    return kinds


def object_kinds(map_dir, stock):
    kinds = {k: set(v) for k, v in stock.items()}
    for ext, kind in (("w3u", "unit"), ("w3t", "item")):
        path = map_dir / f"war3map.{ext}"
        if not path.exists():
            continue
        _, f = objedit.load(str(path))
        for o in f.objects():
            base = objedit.show_id(o.oid)
            uid = o.user_id
            if base not in kinds or kind not in kinds[base]:
                raise PlacedError(f"war3map.{ext}: {uid} is based on {base}, which is not a stock {kind}")
            flags = set(kinds[base])
            for _flag, mods in o.sets:
                for m in mods:
                    fid = objedit.show_id(m.fid)
                    if fid == "ubdg":
                        flags.discard("building")
                        if m.value:
                            flags.add("building")
                    elif fid == "uabi":
                        flags.discard("waygate")
                        if "Awrp" in str(m.value).split(","):
                            flags.add("waygate")
                    elif fid == "utco":
                        flags = {fl for fl in flags if not fl.startswith("team=")}
                        if m.value != -1:
                            flags.add(f"team={m.value}")
            kinds[uid] = flags
    return kinds


def code_unit_names(root=ROOT):
    names = set()
    for d in CODE_DIRS:
        for path in sorted((root / d).rglob("*.lua")):
            if path.parent == root / "src" / "generated":
                continue
            names.update(m.group(0) for m in UNIT_NAME.finditer(path.read_text(encoding="utf-8")))
    return names


def ignored_fields(u, where):
    notes = []
    if (u["sx"], u["sy"], u["sz"]) != (1.0, 1.0, 1.0):
        notes.append(f"scale {u['sx']:g} / {u['sy']:g} / {u['sz']:g} has no effect in game "
                     "(scale a type with Art - Scaling Value in object data)")
    if u["variation"] and u["type"] != "sloc":
        notes.append(f"variation {u['variation']} has no effect in game")
    if u["flags"] != 2:
        notes.append(f"editor flags {u['flags']} have no effect in game")
    return [f"warning: {where}: {n}" for n in notes]


def is_hero(type_id):
    return "A" <= type_id[0] <= "Z"


def fmt(v, digits=1):
    s = f"{v:.{digits}f}"
    return s[1:] if s.startswith("-") and float(s) == 0 else s


def unit_lines(u, var, kinds, regions_by_id, drop_funcs, errors):
    where = f"unit {u['id']} {u['type']} at ({u['x']:.0f}, {u['y']:.0f})"
    facing = math.degrees(u["angle"]) % 360
    if u["skin"] != u["type"]:
        create = (f'BlzCreateUnitWithSkin(p, FourCC("{u["type"]}"), {fmt(u["x"])}, {fmt(u["y"])}, {fmt(facing, 3)}, '
                  f'FourCC("{u["skin"]}"))')
    else:
        create = f'CreateUnit(p, FourCC("{u["type"]}"), {fmt(u["x"])}, {fmt(u["y"])}, {fmt(facing, 3)})'
    out = [f"{var} = {create}"]
    if u["player"] & UPROOTED:
        out.append(f'IssueImmediateOrder({var}, "unroot")')
    hero = is_hero(u["type"])
    if hero and u["level"] > 1:
        out.append(f"SetHeroLevel({var}, {u['level']}, false)")
    elif not hero and u["level"] != 1:
        errors.append(f"{where}: level {u['level']} on a non-hero")
    for stat, fn in (("str", "SetHeroStr"), ("agi", "SetHeroAgi"), ("int", "SetHeroInt")):
        if u[stat] > 0 and hero:
            out.append(f"{fn}({var}, {u[stat]}, true)")
        elif u[stat] != 0:
            errors.append(f"{where}: {stat} {u[stat]} (hero stats need a hero and a positive value)")
    if u["hp"] != -1:
        out.append(f"life = GetUnitState({var}, UNIT_STATE_LIFE)")
        out.append(f"SetUnitState({var}, UNIT_STATE_LIFE, {u['hp'] / 100:.2f} * life)")
    mana = 0 if u["mp"] == -1 and u["type"] in START_MANA_ZERO_TYPES else u["mp"]
    if mana != -1:
        out.append(f"SetUnitState({var}, UNIT_STATE_MANA, {mana})")
    if u["gold"] not in (0, 12500):
        out.append(f"SetResourceAmount({var}, {u['gold']})")
    color = u["color"]
    if color == -1:
        color = next((int(fl[5:]) for fl in kinds.get(u["type"], ()) if fl.startswith("team=")), -1)
    if color != -1:
        out.append(f"SetUnitColor({var}, ConvertPlayerColor({color}))")
    if u["acq"] == -2:
        out.append(f"SetUnitAcquireRange({var}, 200.0)")
    elif u["acq"] >= 0:
        out.append(f"SetUnitAcquireRange({var}, {fmt(u['acq'])})")
    elif u["acq"] != -1:
        errors.append(f"{where}: acquisition range {u['acq']}")
    for slot, item in u["items"]:
        if "item" not in kinds.get(item, ()):
            errors.append(f"{where}: inventory item {item} is not an item")
        out.append(f'UnitAddItemToSlotById({var}, FourCC("{item}"), {slot})')
    for ability, autocast, level in u["abilities"]:
        if hero:
            out += [f'SelectHeroSkill({var}, FourCC("{ability}"))'] * level
        elif level > 0:
            errors.append(f"{where}: ability {ability} at level {level} on a non-hero")
        if autocast:
            if ability not in AUTOCAST_ORDERS:
                errors.append(f"{where}: autocast ability {ability} has no order in AUTOCAST_ORDERS")
            out += [f'IssueImmediateOrder({var}, "{order}")' for order in AUTOCAST_ORDERS.get(ability, [])]
    if u["waygate"] != -1:
        r = regions_by_id.get(u["waygate"])
        if r is None:
            errors.append(f"{where}: waygate destination region {u['waygate']} does not exist")
        else:
            rv = region_var(r["name"])
            out.append(f"WaygateSetDestination({var}, GetRectCenterX({rv}), GetRectCenterY({rv}))")
            out.append(f"WaygateActivate({var}, true)")
    elif "waygate" in kinds.get(u["type"], ()):
        out.append(f"WaygateActivate({var}, false)")
    if u["table"] != -1:
        errors.append(f"{where}: map item table {u['table']} (only per-unit item sets are supported)")
    if u["drops"] and u["type"] not in NO_DROP_TABLE_TYPES:
        fn = f"Unit{u['id']:06d}_DropItems"
        drop_funcs.append((fn, u, where))
        out += ["t = CreateTrigger()",
                f"TriggerRegisterUnitEvent(t, {var}, EVENT_UNIT_DEATH)",
                f"TriggerRegisterUnitEvent(t, {var}, EVENT_UNIT_CHANGE_OWNER)",
                f"TriggerAddAction(t, {fn})"]
    return out


def drop_function(fn, u, where, kinds, errors):
    lines = [f"function {fn}()",
             "\tlocal trigWidget = nil",
             "\tlocal trigUnit = nil",
             "\tlocal itemID = 0",
             "\tlocal canDrop = true",
             "\ttrigWidget = bj_lastDyingWidget",
             "\tif trigWidget == nil then",
             "\t\ttrigUnit = GetTriggerUnit()",
             "\tend",
             "\tif trigUnit ~= nil then",
             "\t\tcanDrop = not IsUnitHidden(trigUnit)",
             "\t\tif canDrop and (GetChangingUnit() ~= nil) then",
             "\t\t\tcanDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)",
             "\t\tend",
             "\tend",
             "\tif canDrop then"]
    for i, entries in enumerate(u["drops"]):
        lines += [f"\t\t-- Item set {i}", "\t\tRandomDistReset()"]
        total = 0
        for item, chance in entries:
            if "item" not in kinds.get(item, ()):
                errors.append(f"{where}: dropped item {item} is not an item (random item classes are not supported)")
            lines.append(f'\t\tRandomDistAddItem(FourCC("{item}"), {chance})')
            total += chance
        if total < 100:
            lines.append(f"\t\tRandomDistAddItem(-1, {100 - total})")
        lines += ["\t\titemID = RandomDistChoose()",
                  "\t\tif trigUnit ~= nil then",
                  "\t\t\tUnitDropItem(trigUnit, itemID)",
                  "\t\telse",
                  "\t\t\tWidgetDropItem(trigWidget, itemID)",
                  "\t\tend"]
    lines += ["\tend", "\tbj_lastDyingWidget = nil", "\tDestroyTrigger(GetTriggeringTrigger())", "end"]
    return "\n".join(lines) + "\n"


def player_ref(player):
    if player in NEUTRAL:
        return f"Player({NEUTRAL[player]})"
    return f"Player({player})"


def group_function(name, player, units, render):
    body = [f"function {name}()",
            f"\tlocal p = {player_ref(player)}",
            "\tlocal u = nil",
            "\tlocal unitID = 0",
            "\tlocal t = nil",
            "\tlocal life = 0.0"]
    for u in units:
        body += ["\t" + line for line in render(u)]
    return "\n".join(body + ["end"]) + "\n"


def generate(map_dir=MAP, root=ROOT, stock=None, gone=GONE_UNITS, warnings=None):
    warnings = [] if warnings is None else warnings
    kinds = object_kinds(map_dir, read_stock() if stock is None else stock)
    units = parse_units((map_dir / "war3mapUnits.doo").read_bytes())
    regions = parse_regions((map_dir / "war3map.w3r").read_bytes())
    errors = []

    regions_by_id = {}
    rect_vars = []
    for r in regions:
        var = region_var(r["name"])
        if var in rect_vars:
            errors.append(f"region {r['id']} {r['name']!r}: variable {var} is used by two regions")
        if r["sound"]:
            errors.append(f"region {r['id']} {r['name']!r}: ambient sound {r['sound']!r} is not supported")
        regions_by_id[r["id"]] = r
        rect_vars.append(var)

    referenced = code_unit_names(root)
    placed, items = [], []
    named = {}
    for u in units:
        where = f"unit {u['id']} {u['type']} at ({u['x']:.0f}, {u['y']:.0f})"
        flags = kinds.get(u["type"])
        if u["type"] == "sloc":
            continue
        if flags is not None and "item" in flags:
            where = "item" + where[4:]
        warnings += ignored_fields(u, where)
        if flags is None:
            errors.append(f"{where}: unknown type (random units and items are not supported)")
        elif "item" in flags:
            errors += [f"{where}: {field} {value!r} cannot be set on a placed item" for field, value, default in (
                (k, u[k], v) for k, v in ITEM_DEFAULTS.items()) if value != default]
            items.append(u)
        else:
            owner = u["player"] & ~UPROOTED
            if owner not in NEUTRAL and not 0 <= owner < 24:
                errors.append(f"{where}: owner {u['player']} is not a player or neutral aggressive / passive")
            name = f"gg_unit_{u['type']}_{u['id']:04d}"
            if name in referenced:
                named[id(u)] = name
            placed.append((owner, "building" in flags, u))
    used = set(named.values())
    for name in sorted(referenced - used - gone):
        errors.append(f"code uses {name}, but war3mapUnits.doo has no such unit: drop the reference or add it to GONE_UNITS")
    for name in sorted(gone & used):
        errors.append(f"{name} is placed again: remove it from GONE_UNITS")
    for name in sorted(gone - referenced):
        errors.append(f"{name} is not used by the code any more: remove it from GONE_UNITS")

    drop_funcs = []

    def render(u):
        return unit_lines(u, named.get(id(u), "u"), kinds, regions_by_id, drop_funcs, errors)

    funcs, player_buildings, player_units, calls = [], [], [], []
    for owner in list(range(24)):
        b = [u for o, bl, u in placed if o == owner and bl]
        n = [u for o, bl, u in placed if o == owner and not bl]
        if b:
            funcs.append(group_function(f"CreateBuildingsForPlayer{owner}", owner, b, render))
            player_buildings.append(f"CreateBuildingsForPlayer{owner}")
        if n:
            funcs.append(group_function(f"CreateUnitsForPlayer{owner}", owner, n, render))
            player_units.append(f"CreateUnitsForPlayer{owner}")
    for owner, label in ((24, "NeutralHostile"), (27, "NeutralPassive")):
        b = [u for o, bl, u in placed if o == owner and bl]
        n = [u for o, bl, u in placed if o == owner and not bl]
        if b:
            funcs.append(group_function(f"Create{label}Buildings", owner, b, render))
            calls.append((0, f"Create{label}Buildings"))
        if n:
            funcs.append(group_function(f"Create{label}", owner, n, render))
            calls.append((1, f"Create{label}"))
    for name, parts in (("CreatePlayerBuildings", player_buildings), ("CreatePlayerUnits", player_units)):
        if parts:
            funcs.append("\n".join([f"function {name}()"] + ["\t" + p + "()" for p in parts] + ["end"]) + "\n")
    order = [c for k, c in calls if k == 0]
    if player_buildings:
        order.append("CreatePlayerBuildings")
    order += [c for k, c in calls if k == 1]
    if player_units:
        order.append("CreatePlayerUnits")
    funcs.append("\n".join(["function CreateAllUnits()"] + ["\t" + c + "()" for c in order] + ["end"]) + "\n")

    header = "-- Generated by tools/gen_placed.py from map/{}: edit the map in World Editor, not this file.\n"
    out = {}
    out["src/generated/units.lua"] = header.format("war3mapUnits.doo") + "\n".join(funcs)
    out["src/generated/unit_item_tables.lua"] = header.format("war3mapUnits.doo") + "\n".join(
        drop_function(fn, u, where, kinds, errors) for fn, u, where in drop_funcs)
    item_lines = [f'\tCreateItem(FourCC("{u["type"]}"), {fmt(u["x"])}, {fmt(u["y"])})' for u in items]
    out["src/generated/items.lua"] = header.format("war3mapUnits.doo") + "\n".join(
        ["function CreateAllItems()", "\tlocal itemID = 0"] + item_lines + ["end"]) + "\n"
    rlines = ["function CreateRegions()", "\tlocal we = nil"]
    for r, var in zip(regions, rect_vars):
        rlines.append(f"\t{var} = Rect({', '.join(fmt(v) for v in r['rect'])})")
        if r["weather"]:
            rlines += [f'\twe = AddWeatherEffect({var}, FourCC("{r["weather"]}"))', "\tEnableWeatherEffect(we, true)"]
    out["src/generated/regions.lua"] = header.format("war3map.w3r") + "\n".join(rlines + ["end"]) + "\n"

    hv_path = root / "src" / "generated" / "handle_variables.lua"
    rest = [line for line in hv_path.read_text(encoding="utf-8").splitlines() if not HANDLE_LINE.match(line)]
    unit_vars = sorted(used | gone, key=lambda n: (int(n.rsplit("_", 1)[1]), n))
    out["src/generated/handle_variables.lua"] = "\n".join(
        [f"{v} = nil" for v in rect_vars] + [f"{v} = nil" for v in unit_vars] + rest) + "\n"

    if errors:
        raise PlacedError("cannot generate placed objects from map/:\n  " + "\n  ".join(errors))
    return out


def stale(out, root=ROOT):
    return [rel for rel, text in out.items()
            if not (root / rel).exists() or (root / rel).read_text(encoding="utf-8") != text]


def write(out, root=ROOT):
    changed = stale(out, root)
    for rel in changed:
        (root / rel).write_text(out[rel], encoding="utf-8", newline="\n")
    return changed


def refresh_stock():
    import stock_units
    casc = stock_units.Casc()
    layers = [stock_units.CUSTOM_BALANCE] + stock_units.MOUNTS
    balance = stock_units.parse_slk(casc.read("units\\unitbalance.slk", layers))
    abilities = stock_units.parse_slk(casc.read("units\\unitabilities.slk", layers))
    ui = stock_units.parse_slk(casc.read("units\\unitui.slk", layers))
    items = stock_units.parse_slk(casc.read("units\\itemdata.slk", layers))
    lines = ["# Stock placeable ids: unit / item, building, waygate (Awrp), team=<fixed team colour>. "
             "Refresh: python3 -I tools/gen_placed.py stock"]
    for uid in sorted(balance):
        flags = ["unit"]
        if balance[uid].get("isbldg") == "1":
            flags.append("building")
        if "Awrp" in abilities.get(uid, {}).get("abilList", "").split(","):
            flags.append("waygate")
        team = ui.get(uid, {}).get("teamColor", "-1").strip()
        if team not in ("-1", "", "-", "_"):
            flags.append(f"team={int(team)}")
        lines.append(" ".join([uid] + flags))
    lines += [f"{iid} item" for iid in sorted(items)]
    STOCK.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"wrote {STOCK.relative_to(ROOT)}: {len(balance)} units, {len(items)} items")


def main(argv):
    if argv[1:] == ["stock"]:
        refresh_stock()
        return
    if argv[1:] not in ([], ["--check"]):
        sys.exit(__doc__)
    warnings = []
    try:
        out = generate(warnings=warnings)
    except PlacedError as e:
        sys.exit(str(e))
    for line in warnings:
        print(line, file=sys.stderr)
    if argv[1:] == ["--check"]:
        bad = stale(out)
        if bad:
            sys.exit("stale against map/: " + ", ".join(bad) + " (run python3 tools/build.py)")
        print("placed objects up to date")
        return
    changed = write(out)
    print("generated " + (", ".join(changed) if changed else "nothing new"))


if __name__ == "__main__":
    main(sys.argv)
