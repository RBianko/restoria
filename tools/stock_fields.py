"""Stock defaults of object data fields: the value a field of a custom object has when its file does not store it.

  python3 -I tools/stock_fields.py refresh   rewrite tools/api/stock_fields.txt from the installed game (CASC)
  python3 -I tools/stock_fields.py get <ext> <base> <field> [level]

World Editor 2.0 drops every field whose value equals the default of the object's base, so a reader of map/ must fall
back to these defaults (objedit.fields). The snapshot covers the bases map/ uses in w3a, w3h, w3t and w3u; the
plain tests fail when a base is missing (refresh it after the owner adds an object on a new base).
Defaults are what World Editor shows for a new object: SLK cells of the custom-map balance layer and the profile
(.txt) entries; a level past the last SLK column repeats that column, an empty cell ('-', '_') is 0 or ''.
"""
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
ROOT = Path(__file__).resolve().parent.parent
SNAPSHOT = ROOT / "tools" / "api" / "stock_fields.txt"
EXTS = ("w3a", "w3h", "w3t", "w3u")
META = {"w3a": "abilitymetadata", "w3h": "abilitybuffmetadata", "w3t": "unitmetadata", "w3u": "unitmetadata"}
DATA = {"w3a": {"AbilityData": "abilitydata"}, "w3h": {"AbilityBuffData": "abilitybuffdata"},
        "w3t": {"ItemData": "itemdata"},
        "w3u": {"UnitBalance": "unitbalance", "UnitData": "unitdata", "UnitUI": "unitui", "UnitWeapons": "unitweapons",
                "UnitAbilities": "unitabilities"}}
RACES = ("campaign", "common", "human", "item", "neutral", "nightelf", "orc", "undead")
PROFILES = {
    "w3a": [f"{r}abilityfunc" for r in RACES] + [f"{r}abilitystrings" for r in RACES] + ["abilityskin", "abilityskinstrings"],
    "w3t": ["itemfunc", "itemstrings", "itemskin"],
    "w3u": [f"{r}unitfunc" for r in RACES] + [f"{r}unitstrings" for r in RACES]
           + ["unitskin", "unitweaponsfunc", "unitweaponsskin"],
}
PROFILES["w3h"] = PROFILES["w3a"]
INT_TYPES = {"int", "bool", "attackBits", "channelFlags", "channelType", "deathType", "fullFlags", "spellDetail",
             "teamColor", "versionFlags", "interactionFlags", "morphFlags", "pickFlags", "silenceFlags", "stackFlags",
             "detectionType", "targetType", "defenseTypeInt"}
LEVELED = {"w3a"}
EMPTY = ("", "-", "_")
# A tint the profile does not list is white.
UNLISTED = {(ext, fid): "255" for ext, fids in (("w3u", "uclr uclg uclb"), ("w3t", "iclr iclg iclb")) for fid in fids.split()}


def object_type(meta_type):
    if meta_type in ("real", "unreal"):
        return meta_type
    return "int" if meta_type in INT_TYPES else "string"


def split_list(text):
    out, cur, quoted = [], [], False
    for ch in text:
        if ch == '"':
            quoted = not quoted
        elif ch == "," and not quoted:
            out.append("".join(cur))
            cur = []
        else:
            cur.append(ch)
    out.append("".join(cur))
    return out


def unquote(text):
    return text[1:-1] if len(text) >= 2 and text[0] == text[-1] == '"' else text


def wanted(ext, row):
    if ext == "w3t":
        return row.get("useItem") == "1"
    if ext == "w3u":
        return any(row.get(k) == "1" for k in ("useUnit", "useHero", "useBuilding"))
    return True


def applies(ext, row, base):
    if ext == "w3a":
        specific = [s for s in (row.get("useSpecific") or "").split(",") if s]
        if specific:
            return base in specific
        return base not in (row.get("notSpecific") or "").split(",")
    return wanted(ext, row)


def cell(ext, meta, data, profile, base, level):
    field, slk = meta["field"], meta["slk"]
    repeat = int(meta.get("repeat") or 0)
    if slk == "Profile":
        raw = profile.get(base, {})
        value = raw.get(field.lower())
        if value is None:
            return None
        index = int(meta.get("index") or -1)
        if index < 0 and not repeat:
            return unquote(value)
        parts = split_list(value)
        i = max(index, 0) + (level - 1 if repeat else 0)
        return parts[min(i, len(parts) - 1)]
    row = data.get(slk, {}).get(base)
    if row is None:
        return None
    name = field
    if field == "Data":
        name += chr(64 + int(meta["data"]))
    if repeat:
        name += str(min(level, repeat))
    value = row.get(name)
    if value is not None and int(meta.get("index") or -1) >= 0:
        value = split_list(value)[int(meta["index"])] if int(meta["index"]) < len(split_list(value)) else None
    return value


def normal(t, value):
    if value is None or value.strip() in EMPTY:
        return None
    value = value.strip()
    if t == "int":
        try:
            return str(int(float(value)))
        except ValueError:
            return None
    if t in ("real", "unreal"):
        try:
            return repr(float(value))
        except ValueError:
            return None
    return value


def map_bases(map_dir):
    import objedit
    bases, types = {}, {}
    for ext in EXTS:
        path = map_dir / f"war3map.{ext}"
        if not path.exists():
            continue
        _, f = objedit.load(str(path))
        bases[ext] = sorted({objedit.show_id(o.oid) for o in f.objects()})
        for o in f.objects():
            for _flag, mods in o.sets:
                for m in mods:
                    types.setdefault((ext, objedit.show_id(m.fid)), objedit.TYPES[m.type])
    return bases, types


def refresh(map_dir=ROOT / "map"):
    import stock_units
    casc = stock_units.Casc()
    layers = [stock_units.CUSTOM_BALANCE] + stock_units.MOUNTS
    bases, seen_types = map_bases(map_dir)
    slks, profiles = {}, {}
    lines = ["# Stock defaults of object fields for the bases map/ uses: F ext field type levels(0 = not leveled), "
             "D ext base field level value (non-empty defaults only; any other field of a listed base is 0 or ''), "
             "B ext base levels. Refresh: python3 -I tools/stock_fields.py refresh"]
    for ext in EXTS:
        meta = stock_units.parse_slk(casc.read(f"units\\{META[ext]}.slk", layers))
        data = {}
        for slk, name in DATA[ext].items():
            data[slk] = slks.setdefault(name, None) or stock_units.parse_slk(casc.read(f"units\\{name}.slk", layers))
            slks[name] = data[slk]
        key = tuple(PROFILES[ext])
        if key not in profiles:
            profile = {}
            for name in PROFILES[ext]:
                try:
                    text = casc.read(f"units\\{name}.txt", layers)
                except SystemExit:
                    continue
                stock_units.parse_ini(text, profile)
            profiles[key] = {sec: {k.lower(): v for k, v in kv.items()} for sec, kv in profile.items()}
        profile = profiles[key]
        for fid in sorted(meta):
            row = meta[fid]
            if not wanted(ext, row):
                continue
            t = seen_types.get((ext, fid)) or object_type(row.get("type", ""))
            rep = int(row.get("repeat") or 0) if ext in LEVELED else 0
            lines.append(f"F\t{ext}\t{fid}\t{t}\t{rep}")
        for base in bases.get(ext, []):
            levels = 0
            if ext == "w3a":
                levels = int(normal("int", data["AbilityData"].get(base, {}).get("levels")) or 1)
            known = any(base in table for table in data.values()) or base in profile
            if not known:
                continue
            lines.append(f"B\t{ext}\t{base}\t{levels}")
            for fid in sorted(meta):
                row = meta[fid]
                if not applies(ext, row, base):
                    continue
                t = seen_types.get((ext, fid)) or object_type(row.get("type", ""))
                rep = int(row.get("repeat") or 0) if ext in LEVELED else 0
                for level in (range(1, rep + 1) if rep else [0]):
                    raw = cell(ext, row, data, profile, base, level or 1)
                    value = normal(t, UNLISTED.get((ext, fid)) if raw is None else raw)
                    if value is not None and not (t != "string" and float(value) == 0):
                        lines.append(f"D\t{ext}\t{base}\t{fid}\t{level}\t{value}")
    SNAPSHOT.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"wrote {SNAPSHOT.relative_to(ROOT)}: {sum(len(b) for b in bases.values())} bases, {len(lines) - 1} lines")


def f32(v):
    return struct.unpack("<f", struct.pack("<f", v))[0]


class Stock:
    def __init__(self, path=SNAPSHOT):
        self.types, self.repeat, self.levels, self.values = {}, {}, {}, {}
        for raw in Path(path).read_text(encoding="utf-8").splitlines():
            if not raw or raw.startswith("#"):
                continue
            parts = raw.split("\t")
            if parts[0] == "F":
                self.types[(parts[1], parts[2])] = parts[3]
                self.repeat[(parts[1], parts[2])] = int(parts[4])
            elif parts[0] == "B":
                self.levels[(parts[1], parts[2])] = int(parts[3])
            elif parts[0] == "D":
                ext, base, fid, level = parts[1], parts[2], parts[3], int(parts[4])
                self.values.setdefault((ext, base, fid), {})[level] = self.typed(ext, fid, parts[5] if len(parts) > 5 else "")

    def typed(self, ext, fid, text):
        t = self.types.get((ext, fid), "string")
        if t == "int":
            return int(text)
        if t in ("real", "unreal"):
            return f32(float(text))
        return text

    def has_base(self, ext, base):
        return (ext, base) in self.levels

    def default(self, ext, base, fid, level=0):
        """The stock value of a field, or None when the base or the field is not in the snapshot."""
        if (ext, base) not in self.levels or (ext, fid) not in self.types:
            return None
        values = self.values.get((ext, base, fid), {})
        rep = self.repeat.get((ext, fid), 0)
        level = min(level, rep) if rep and level else 0
        if level in values:
            return values[level]
        t = self.types[(ext, fid)]
        return 0 if t == "int" else 0.0 if t in ("real", "unreal") else ""

    def explicit(self, ext, base):
        """{(field, level): value} of the non-empty stock defaults of a base."""
        return {(fid, level): v for (e, b, fid), levels in self.values.items() if e == ext and b == base
                for level, v in levels.items()}


_STOCK = None


def stock():
    global _STOCK
    if _STOCK is None:
        _STOCK = Stock()
    return _STOCK


def main(argv):
    if argv[1:] == ["refresh"]:
        refresh()
        return
    if len(argv) in (5, 6) and argv[1] == "get":
        level = int(argv[5]) if len(argv) == 6 else 0
        print(repr(stock().default(argv[2], argv[3], argv[4], level)))
        return
    sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
