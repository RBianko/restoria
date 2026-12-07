"""Read stock Warcraft III unit data from the installed game's CASC storage.

usage:
  python3 -I tools/stock_units.py units <id> [<id> ...]   attack / projectile / animation fields of stock units
  python3 -I tools/stock_units.py model <model path>      stock units whose model file is that path
  python3 -I tools/stock_units.py mana                    refresh tools/api/stock_unit_mana.txt (max, initial, regen)

Needs CascLib (`libcasc.dylib` / `CascLib.dll`); set CASCLIB to its path, default is the wc3-forge build.
WC3_INSTALL overrides the game folder. SD (classic graphics) values; `:hd` overrides are listed apart.
SLK tables come from the custom-map balance layer (`_balance/custom_v1`) where it has them, as a custom map sees them.
"""
import ctypes
import json
import os
import sys
from pathlib import Path

INSTALL = os.environ.get("WC3_INSTALL", "/Applications/Warcraft III")
CASCLIB = os.environ.get("CASCLIB", os.path.expanduser("~/DEV/wc3-forge/scripts/casclib/libcasc.dylib"))
MOUNTS = ["war3.w3mod:", "war3.w3mod:_locales\\enus.w3mod:"]
# Custom (non-melee) maps load this balance layer over the base tables.
CUSTOM_BALANCE = "war3.w3mod:_balance\\custom_v1.w3mod:"
SLKS = ["unitweapons", "unitui"]
INIS = ["unitskin", "unitweaponsskin", "unitweaponsfunc", "humanunitfunc", "orcunitfunc", "nightelfunitfunc",
        "undeadunitfunc", "neutralunitfunc", "campaignunitfunc"]
WEAPON = {"udp1": "dmgpt1", "ubs1": "backSw1", "ua1w": "weapTp1", "ucpt": "castpt", "ucbs": "castbsw"}
PROFILE = {"umdl": "file", "ua1m": "Missileart", "ua1z": "Missilespeed", "uma1": "Missilearc",
           "umh1": "MissileHoming", "ucs1": "weapType1", "ulpx": "launchX", "ulpy": "launchY", "ulpz": "launchZ",
           "ulsz": "launchSwimZ", "uimz": "impactZ", "uisz": "impactSwimZ", "uble": "blend", "uwal": "walk",
           "urun": "run", "ussc": "scale"}
LISTS = {"ua1m", "ua1z", "uma1", "umh1"}
MANA_SNAPSHOT = Path(__file__).resolve().parent / "api" / "stock_unit_mana.txt"


class Casc:
    def __init__(self):
        lib = ctypes.CDLL(CASCLIB)
        lib.CascOpenStorage.argtypes = [ctypes.c_char_p, ctypes.c_uint32, ctypes.POINTER(ctypes.c_void_p)]
        lib.CascOpenStorage.restype = ctypes.c_bool
        lib.CascOpenFile.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_uint32, ctypes.c_uint32,
                                     ctypes.POINTER(ctypes.c_void_p)]
        lib.CascOpenFile.restype = ctypes.c_bool
        lib.CascGetFileSize64.argtypes = [ctypes.c_void_p, ctypes.POINTER(ctypes.c_uint64)]
        lib.CascGetFileSize64.restype = ctypes.c_bool
        lib.CascReadFile.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_uint32, ctypes.POINTER(ctypes.c_uint32)]
        lib.CascReadFile.restype = ctypes.c_bool
        lib.CascCloseFile.argtypes = [ctypes.c_void_p]
        self.lib = lib
        self.handle = ctypes.c_void_p()
        if not lib.CascOpenStorage((INSTALL + "/:w3").encode(), 0xFFFFFFFF, ctypes.byref(self.handle)):
            sys.exit(f"cannot open CASC storage in {INSTALL}")

    def read(self, name, mounts=MOUNTS):
        for mount in mounts:
            f = ctypes.c_void_p()
            if not self.lib.CascOpenFile(self.handle, (mount + name).encode(), 0, 0, ctypes.byref(f)):
                continue
            size = ctypes.c_uint64()
            self.lib.CascGetFileSize64(f, ctypes.byref(size))
            buf = ctypes.create_string_buffer(max(1, size.value))
            got = ctypes.c_uint32()
            self.lib.CascReadFile(f, buf, size.value, ctypes.byref(got))
            self.lib.CascCloseFile(f)
            if got.value:
                return buf.raw[:got.value].decode("utf-8", errors="replace")
        sys.exit(f"{name} not found in CASC")


def parse_slk(text):
    cells, x, y = {}, None, None
    for line in text.splitlines():
        if not line.startswith("C;"):
            continue
        value = None
        for part in line.split(";")[1:]:
            if part[:1] == "X":
                x = int(part[1:])
            elif part[:1] == "Y":
                y = int(part[1:])
            elif part[:1] == "K":
                value = part[1:].strip('"')
        if value is not None:
            cells.setdefault(y, {})[x] = value
    header = cells.pop(1)
    return {r[1]: {header[c]: v for c, v in r.items() if c in header} for r in cells.values() if 1 in r}


def parse_ini(text, into):
    section = None
    for line in text.splitlines():
        line = line.strip()
        if line.startswith("[") and line.endswith("]"):
            section = into.setdefault(line[1:-1], {})
        elif section is not None and "=" in line and not line.startswith("//"):
            key, value = line.split("=", 1)
            section[key] = value


def load():
    casc = Casc()
    slk = {name: parse_slk(casc.read(f"units\\{name}.slk", [CUSTOM_BALANCE] + MOUNTS)) for name in SLKS}
    profile = {}
    for name in INIS:
        parse_ini(casc.read(f"units\\{name}.txt"), profile)
    return slk, profile


def norm(path):
    path = path.lower().replace("/", "\\")
    return path[:-4] if path.endswith((".mdl", ".mdx")) else path


def unit(slk, profile, uid):
    weapons, kv = slk["unitweapons"].get(uid, {}), profile.get(uid, {})
    out = {f: (None if weapons.get(col) in (None, "-", "_") else weapons[col]) for f, col in WEAPON.items()}
    for f, key in PROFILE.items():
        value = kv.get(key + ":sd", kv.get(key))
        out[f] = value.split(",")[0] if value is not None and f in LISTS else value
    out["weapsOn"] = weapons.get("weapsOn")
    out["fileVerFlags"] = kv.get("fileVerFlags")
    out["campaign"] = kv.get("campaign")
    out["special"] = kv.get("special")
    out["hd"] = {k: v for k, v in kv.items() if k.endswith(":hd") and k[:-3] in PROFILE.values()}
    return out


def number(value):
    try:
        return float(value)
    except (TypeError, ValueError):
        return 0.0


def refresh_mana():
    balance = parse_slk(Casc().read("units\\unitbalance.slk", [CUSTOM_BALANCE] + MOUNTS))
    lines = ["# Stock unit mana with any non-zero value: id, max (umpm), initial (umpi), regeneration (umpr). "
             "Refresh: python3 -I tools/stock_units.py mana"]
    for uid in sorted(balance):
        row = balance[uid]
        top, start, regen = number(row.get("manaN")), number(row.get("mana0")), number(row.get("regenMana"))
        if top or start or regen:
            lines.append(f"{uid}\t{top:g}\t{start:g}\t{regen:g}")
    MANA_SNAPSHOT.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"wrote {MANA_SNAPSHOT.name}: {len(lines) - 1} units")


def load_mana(path=MANA_SNAPSHOT):
    out = {}
    for raw in path.read_text(encoding="utf-8").splitlines():
        if raw and not raw.startswith("#"):
            uid, top, start, regen = raw.split("\t")
            out[uid] = (float(top), float(start), float(regen))
    return out


def main(argv):
    if argv[1:] == ["mana"]:
        refresh_mana()
        return
    if len(argv) < 3 or argv[1] not in ("units", "model"):
        sys.exit(__doc__)
    slk, profile = load()
    if argv[1] == "units":
        for uid in argv[2:]:
            print(uid, json.dumps(unit(slk, profile, uid)))
        return
    want = norm(argv[2])
    # fileVerFlags > 0: the expansion model is the file name + "_V1".
    for uid, kv in sorted(profile.items()):
        f = kv.get("file")
        if f and (norm(f) == want or (kv.get("fileVerFlags", "0") != "0" and norm(f) + "_v1" == want)):
            u = unit(slk, profile, uid)
            print(uid, "campaign", u["campaign"], "special", u["special"], "weapon", u["ua1w"], "weapsOn", u["weapsOn"])


if __name__ == "__main__":
    main(sys.argv)
