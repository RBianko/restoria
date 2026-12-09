"""Type-preserving editor for WC3 object modification files (w3u w3t w3b w3d w3a w3h w3q).

  python -I tools/objedit.py dump <file>
  python -I tools/objedit.py diff <old> <new>
  python -I tools/objedit.py diffgit <repo> <rev> [w3a,w3u,...]
  python -I tools/objedit.py get <file> <objId> [field] [level]
  python -I tools/objedit.py set <file> <objId> <field> <level> <value> [--type T] [--data N] [--set N] [--wts] [--write]
  python -I tools/objedit.py delete-object <file> <objId> [--write]
  python -I tools/objedit.py delete-field <file> <objId> <field> [level] [--write]
  python -I tools/objedit.py copy-object <file> <objId> --ref <rev|file|rev:path> [--write]
  python -I tools/objedit.py new <file> <newId> <base> [--like <objId>] [--write]
  python -I tools/objedit.py apply <file> <ops.json> [--write]

Without --write the edit is only previewed as a typed diff. See ai_docs/tools.md.
A map's war3map.<ext> is read together with its war3mapSkin.<ext> as one file; edits go back to the file
World Editor keeps each field in (SKIN_FIELDS).
"""
import argparse
import copy
import os
import re
import struct
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
LEVELED = {"w3a", "w3d", "w3q"}
OBJECT_EXTS = ["w3u", "w3t", "w3b", "w3d", "w3a", "w3h", "w3q"]
TYPES = {0: "int", 1: "real", 2: "unreal", 3: "string"}
TYPE_CODES = {v: k for k, v in TYPES.items()}
TABLES = ("orig", "custom")
ZERO_ID = b"\0\0\0\0"
TRIGSTR_RE = re.compile(r"^TRIGSTR_(\d+)$")
# Fields World Editor 2.0 writes to war3mapSkin.<ext>, taken from its save of this map; anything else stays in war3map.<ext>.
SKIN_FIELDS = {
    "w3u": set("ua1m uaap uabs ualp uani uawt ubpr uclb uclg uclr ucun ucut uerd uhas uhot uico uma1 umdl umxp umxr unam "
               "unsf upor upro upru usca uscb ushb ushh ushr ushu ushw ushx ushy uslz usnd uspa ussc ussi utip uubs uuch "
               "uver uimz ulpx ulpy ulpz".split()),
    "w3t": set("iclb iclg iclr ides ifil iico isca uhot unam utip utub".split()),
    "w3a": set("aani aart abpx abpy acap acat aeat aefs ahky alig amac amat anam ansf arar aret arhk arpx arpy arut asat "
               "aspt ata0 ata1 atac atat atp1 auar aub1 auhk aut1 auu1".split()),
    "w3h": set("fart feat fnam fnsf fsat fspd fspt fta0 fta1 ftac ftat ftip fube".split()),
    "w3b": set("bfil bfxr bgsc bmas bmis bnam bptx bshd btxf bvcb bvcg bvcr".split()),
    "w3d": set(),
    "w3q": set("gar1 ghk1 gnam".split()),
}


class EditError(Exception):
    pass


class Mod:
    __slots__ = ("fid", "type", "lvl", "dat", "raw", "end")

    def __init__(self, fid, type_, lvl, dat, raw, end):
        self.fid, self.type, self.lvl, self.dat, self.raw, self.end = fid, type_, lvl, dat, raw, end

    @property
    def value(self):
        return decode_value(self.type, self.raw)


class Obj:
    def __init__(self, table, oid, nid, sets):
        self.table, self.oid, self.nid, self.sets = table, oid, nid, sets

    @property
    def key(self):
        if self.table == "orig":
            return f"orig:{show_id(self.oid)}"
        return f"custom:{show_id(self.nid)}<-{show_id(self.oid)}"

    @property
    def user_id(self):
        return show_id(self.oid if self.table == "orig" else self.nid)


class ObjFile:
    def __init__(self, ver, ext, tables, skin=False):
        self.ver, self.ext, self.tables, self.skin = ver, ext, tables, skin

    @property
    def leveled(self):
        return self.ext in LEVELED

    def objects(self):
        for table in TABLES:
            yield from self.tables[table]


def show_id(b):
    return b.decode("latin1") if b != ZERO_ID else "----"


def to_id(s):
    b = s.encode("latin1")
    if len(b) != 4:
        raise EditError(f"id must be 4 characters: {s!r}")
    return b


def decode_value(t, raw):
    if t == 0:
        return struct.unpack("<i", raw)[0]
    if t in (1, 2):
        return struct.unpack("<f", raw)[0]
    return raw.decode("utf-8", "replace")


def encode_value(t, text):
    try:
        if t == 0:
            return struct.pack("<i", int(text))
        if t in (1, 2):
            return struct.pack("<f", float(text))
    except (ValueError, struct.error) as e:
        raise EditError(f"bad {TYPES[t]} value {text!r}: {e}")
    raw = text.encode("utf-8")
    if b"\0" in raw:
        raise EditError("string value must not contain NUL")
    return raw


def file_ext(path, ext=None):
    return (ext or path.rsplit(".", 1)[-1]).lower()


def parse(data, ext):
    pos = 0

    def take(n):
        nonlocal pos
        if pos + n > len(data):
            raise ValueError(f"unexpected end of file at {pos}")
        b = data[pos:pos + n]
        pos += n
        return b

    def i32():
        return struct.unpack("<i", take(4))[0]

    lev = ext in LEVELED
    ver = i32()
    if ver not in (1, 2, 3):
        raise ValueError(f"unsupported version {ver}")
    tables = {}
    for table in TABLES:
        objs = []
        for _ in range(i32()):
            oid, nid = take(4), take(4)
            nsets = i32() if ver >= 3 else 1
            sets = []
            for _s in range(nsets):
                flag = i32() if ver >= 3 else 0
                mods = []
                for _m in range(i32()):
                    fid = take(4)
                    t = i32()
                    lvl = dat = None
                    if lev:
                        lvl, dat = i32(), i32()
                    if t in (0, 1, 2):
                        raw = take(4)
                    elif t == 3:
                        end = data.index(b"\0", pos)
                        raw = take(end - pos)
                        take(1)
                    else:
                        raise ValueError(f"bad type {t} at {pos} in {show_id(nid)}/{show_id(fid)}")
                    mods.append(Mod(fid, t, lvl, dat, raw, take(4)))
                sets.append([flag, mods])
            objs.append(Obj(table, oid, nid, sets))
        tables[table] = objs
    if pos != len(data):
        raise ValueError(f"trailing {len(data) - pos} bytes")
    return ObjFile(ver, ext, tables)


def serialize(f):
    p = lambda v: struct.pack("<i", v)
    out = [p(f.ver)]
    for table in TABLES:
        out.append(p(len(f.tables[table])))
        for o in f.tables[table]:
            out += [o.oid, o.nid]
            if f.ver >= 3:
                out.append(p(len(o.sets)))
            elif len(o.sets) != 1:
                raise EditError(f"version {f.ver} object {o.key} must have exactly one set")
            for flag, mods in o.sets:
                if f.ver >= 3:
                    out.append(p(flag))
                out.append(p(len(mods)))
                for m in mods:
                    out += [m.fid, p(m.type)]
                    if f.leveled:
                        out += [p(m.lvl), p(m.dat)]
                    out.append(m.raw + b"\0" if m.type == 3 else m.raw)
                    out.append(m.end)
    return b"".join(out)


def typed(f):
    """Ordered [(objkey, [(set, fid, lvl, data, type, raw), ...]), ...]."""
    res = []
    seen = set()
    for o in f.objects():
        k = o.key
        while k in seen:
            k += "#dup"
        seen.add(k)
        mods = [(flag, show_id(m.fid), m.lvl, m.dat, TYPES[m.type], m.raw) for flag, ms in o.sets for m in ms]
        res.append((k, mods))
    return res


def show_entry(e):
    return f"{e[4]}={decode_value(TYPE_CODES[e[4]], e[5])!r}"


def base_of(key):
    return key.split("<-")[-1] if key.startswith("custom:") else key.split(":", 1)[1]


class Fields(dict):
    """Field values of one object: the stored ones over the stock defaults of its base.

    Keys are field ids, (field id, level) in a leveled file ((field id, 0) also reads a field of a file without levels).
    Stored and non-empty stock values are items; any other field of a base the snapshot knows reads as 0 or ''.
    """

    def __init__(self, ext, base, stock):
        super().__init__()
        self.ext, self.base, self.stock = ext, base, stock

    def __missing__(self, key):
        fid, level = key if isinstance(key, tuple) else (key, 0)
        if isinstance(key, tuple) and level == 0 and self.ext not in LEVELED and dict.__contains__(self, fid):
            return dict.__getitem__(self, fid)
        value = self.stock.default(self.ext, self.base, fid, level) if self.stock else None
        if value is None:
            raise KeyError(key)
        return value

    def __contains__(self, key):
        try:
            self[key]
        except KeyError:
            return False
        return True

    def get(self, key, default=None):
        try:
            return self[key]
        except KeyError:
            return default


def fields(f, o, texts=None, stock=None):
    """The effective field values of object o of file f (Fields); TRIGSTR strings resolved when texts are given.

    World Editor drops a field whose value equals its base's default, so readers of map/ use this, not the stored mods.
    """
    import stock_fields
    stock = stock or stock_fields.stock()
    base = show_id(o.oid)
    out = Fields(f.ext, base, stock)
    stored = {}
    for _flag, mods in o.sets:
        for m in mods:
            value = m.value
            n = trigstr_id(value) if m.type == 3 and texts is not None else None
            if n is not None and n in texts:
                value = texts[n]
            stored[(show_id(m.fid), m.lvl or 0) if f.leveled else show_id(m.fid)] = value
    if stock.has_base(f.ext, base):
        levels = int(stored.get(("alev", 0)) or stock.levels.get((f.ext, base)) or 1) if f.leveled else 0
        for fid in sorted({fid for fid, _level in stock.explicit(f.ext, base)}):
            if not f.leveled:
                out[fid] = out[fid]
                continue
            for lvl in (range(1, levels + 1) if stock.repeat.get((f.ext, fid)) else [0]):
                value = out[(fid, lvl)]
                if value not in (0, ""):
                    out[(fid, lvl)] = value
    out.update(stored)
    return out


def dump_lines(f):
    res = [f"version {f.ver}"]
    for k, mods in sorted(typed(f)):
        res.append(f"OBJ {k} nmods={len(mods)}")
        for e in mods:
            res.append(f"  {k} set={e[0]} {e[1]} lvl={e[2]} data={e[3]} {show_entry(e)}")
    return res


def stock_default(ext):
    """inherited(objkey, entry) -> the stock default that entry's field has on that object, or None."""
    import stock_fields
    stock = stock_fields.stock()

    def inherited(key, e):
        return stock.default(ext, base_of(key.split("#")[0]), e[1], e[2] or 0)
    return inherited


def inherited_for(ext):
    import stock_fields
    return stock_default(ext) if ext in stock_fields.EXTS else None


def same_value(e, value):
    v = decode_value(TYPE_CODES[e[4]], e[5])
    if isinstance(v, float) and isinstance(value, (int, float)):
        return struct.pack("<f", v) == struct.pack("<f", float(value))
    return v == value


def diff_typed(a, b, label="", inherited=None):
    """Typed differences; with inherited, a field stored with its stock default on one side and absent on the other
    (World Editor drops such fields) is counted in one normalisation line instead of listed."""
    out = []
    da, db = dict(a), dict(b)
    pre = f"{label} " if label else ""
    moved = reordered = 0
    for k in sorted(set(da) | set(db)):
        if k not in da:
            out.append(f"{pre}+ object {k} ({len(db[k])} mods)")
        elif k not in db:
            out.append(f"{pre}- object {k} ({len(da[k])} mods)")
        elif da[k] != db[k]:
            def keyed(mods):
                res, count = {}, {}
                for e in mods:
                    base = e[:4]
                    n = count[base] = count.get(base, 0) + 1
                    res[base + (n,)] = e
                return res
            ka, kb = keyed(da[k]), keyed(db[k])
            changed = False
            for fk in sorted(set(ka) | set(kb), key=str):
                ea, eb = ka.get(fk), kb.get(fk)
                if ea == eb:
                    continue
                default = inherited(k, ea or eb) if inherited and (ea is None or eb is None) else None
                if default is not None and same_value(ea or eb, default):
                    moved += 1
                    continue
                changed = True
                where = f"{fk[1]} lvl={fk[2]} data={fk[3]} set={fk[0]}" + (f" #{fk[4]}" if fk[4] > 1 else "")
                show = lambda e: show_entry(e) if e else "(absent)" if default is None else f"(absent: stock {default!r})"
                out.append(f"{pre}{k} {where}: {show(ea)} -> {show(eb)}")
            if not changed and not inherited:
                out.append(f"{pre}{k}: field order changed only")
            elif not changed and [e for e in da[k] if e in db[k]] != [e for e in db[k] if e in da[k]]:
                reordered += 1
    if [k for k, _ in a if k in db] != [k for k, _ in b if k in da]:
        out.append(f"{pre}object order changed")
    if moved or reordered:
        out.append(f"{pre}normalisation: {moved} fields stored with the stock default <-> inherited, "
                   f"{reordered} objects with only their field order changed")
    return out


def skin_path(path, ext):
    folder, name = os.path.split(str(path))
    if name.lower() != f"war3map.{ext}":
        return None
    return os.path.join(folder, f"war3mapSkin.{ext}")


def is_skin(ext, fid):
    return show_id(fid) in SKIN_FIELDS[ext]


def merge(main, skin):
    if [o.key for o in main.objects()] != [o.key for o in skin.objects()]:
        raise EditError("war3map and war3mapSkin files list different objects")
    for o, s in zip(main.objects(), skin.objects()):
        if [flag for flag, _ in o.sets] != [flag for flag, _ in s.sets]:
            raise EditError(f"{o.key}: war3map and war3mapSkin sets differ")
        for (_, mods), (_, extra) in zip(o.sets, s.sets):
            mods.extend(extra)
    main.skin = True
    return main


def split(f):
    def part(want):
        tables = {t: [Obj(o.table, o.oid, o.nid, [[flag, [m for m in mods if is_skin(f.ext, m.fid) == want]]
                                                   for flag, mods in o.sets]) for o in f.tables[t]] for t in TABLES}
        return ObjFile(f.ver, f.ext, tables)
    return part(False), part(True)


def encode(f):
    if not f.skin:
        return serialize(f)
    main, skin = split(f)
    return serialize(main), serialize(skin)


def decode(data, ext):
    if isinstance(data, tuple):
        return merge(parse(data[0], ext), parse(data[1], ext))
    return parse(data, ext)


def canon(entries, ext):
    """Typed entries with each set's war3map fields before its war3mapSkin fields, the order a pair re-reads in."""
    out = []
    for k, mods in entries:
        flags = list(dict.fromkeys(e[0] for e in mods))
        out.append((k, sorted(mods, key=lambda e: (flags.index(e[0]), e[1] in SKIN_FIELDS[ext]))))
    return out


def load(path, ext=None):
    ext = file_ext(str(path), ext)
    with open(path, "rb") as fh:
        data = fh.read()
    sp = skin_path(path, ext)
    if sp is None or not os.path.exists(sp):
        return data, parse(data, ext)
    with open(sp, "rb") as fh:
        skin = fh.read()
    return (data, skin), merge(parse(data, ext), parse(skin, ext))


def find_object(f, obj_id):
    hits = [o for o in f.objects() if obj_id in (o.user_id, o.key)]
    if not hits:
        raise EditError(f"object {obj_id} not found")
    if len(hits) > 1:
        raise EditError(f"object {obj_id} is ambiguous: " + ", ".join(o.key for o in hits) + " (pass the full key)")
    return hits[0]


def find_mods(f, o, field, level=None, data=None, set_flag=None):
    if not f.leveled and level not in (None, 0):
        raise EditError(f".{f.ext} fields have no levels; pass level 0")
    fid = to_id(field)
    res = []
    for si, (flag, mods) in enumerate(o.sets):
        for mi, m in enumerate(mods):
            if m.fid != fid or (set_flag is not None and flag != set_flag):
                continue
            if f.leveled and level is not None and m.lvl != level:
                continue
            if data is not None and m.dat != data:
                continue
            res.append((si, mi, m))
    return res


def entry_index(o, si, mi):
    return sum(len(o.sets[j][1]) for j in range(si)) + mi


def default_end(f, o):
    # World Editor's end marker: own id or zeros, whichever the table mostly uses.
    own = lambda x: x.oid if x.table == "orig" else x.nid
    marks = [m.end == own(x) for x in f.tables[o.table] for _, ms in x.sets for m in ms]
    return own(o) if marks and sum(marks) * 2 > len(marks) else ZERO_ID


def op_set(f, args):
    o = find_object(f, args.obj)
    level = args.level if f.leveled else None
    hits = find_mods(f, o, args.field, level, args.data, args.set)
    if len(hits) > 1:
        raise EditError(f"{len(hits)} entries match {args.field} lvl={args.level}; disambiguate with --data/--set")
    exp = typed(f)
    k_index = [o2 for o2 in f.objects()].index(o)
    exp_mods = exp[k_index][1]
    if hits:
        si, mi, m = hits[0]
        if args.type and TYPE_CODES[args.type] != m.type:
            raise EditError(f"{args.field} is stored as {TYPES[m.type]}, not {args.type}; delete-field first to change its type")
        if m.type == 3 and trigstr_id(m.value) is not None:
            print(f"note: replaces the reference {m.value}; pass --wts to edit its text instead", file=sys.stderr)
        m.raw = encode_value(m.type, args.value)
        idx = entry_index(o, si, mi)
        e = exp_mods[idx]
        exp_mods[idx] = e[:5] + (m.raw,)
        return exp
    if not args.type:
        raise EditError(f"{args.field} lvl={args.level} is not set on {o.key}; adding a field needs --type int|real|unreal|string")
    t = TYPE_CODES[args.type]
    dat = args.data
    if f.leveled and dat is None:
        if args.level == 0:
            dat = 0
        else:
            ptrs = {m.dat for _si, _mi, m in find_mods(f, o, args.field)}
            if len(ptrs) != 1:
                raise EditError(f"no single data pointer for {args.field} on {o.key}; pass --data")
            dat = ptrs.pop()
    if not o.sets:
        if f.ver >= 3 and args.set not in (None, 0):
            raise EditError("object has no sets")
        o.sets.append([0, []])
    flags = [flag for flag, _ in o.sets]
    si = flags.index(args.set) if args.set in flags else (0 if args.set is None else None)
    if si is None:
        raise EditError(f"object has no set {args.set}")
    ends = [m.end for _, ms in o.sets for m in ms]
    end = max(set(ends), key=ends.count) if ends else default_end(f, o)
    m = Mod(to_id(args.field), t, args.level if f.leveled else None, dat if f.leveled else None,
            encode_value(t, args.value), end)
    o.sets[si][1].append(m)
    idx = entry_index(o, si, len(o.sets[si][1]) - 1)
    exp_mods.insert(idx, (o.sets[si][0], args.field, m.lvl, m.dat, TYPES[t], m.raw))
    return exp


def op_delete_object(f, args):
    o = find_object(f, args.obj)
    exp = typed(f)
    idx = list(f.objects()).index(o)
    f.tables[o.table].remove(o)
    del exp[idx]
    return exp


def op_copy_object(f, args):
    ref = load_ref(args.file, args.ref, f.ext)
    src = find_object(ref, args.obj)
    taken = [o.key for o in f.objects() if o.user_id == src.user_id]
    if taken:
        raise EditError(f"{src.user_id} already exists: {', '.join(taken)}")
    if f.ver < 3 and len(src.sets) != 1:
        raise EditError(f"{src.key} has {len(src.sets)} sets; a version {f.ver} file holds one")
    exp = typed(f)
    o = copy.deepcopy(src)
    f.tables[o.table].append(o)
    idx = list(f.objects()).index(o)
    exp.insert(idx, typed(ObjFile(f.ver, f.ext, {"orig": [], "custom": [o]}))[0])
    return exp


def op_new(f, args):
    nid = to_id(args.obj)
    taken = [o.key for o in f.objects() if o.user_id == args.obj]
    if taken:
        raise EditError(f"{args.obj} already exists: {', '.join(taken)}")
    table = "custom"
    if args.base == args.obj:
        if args.like:
            raise EditError("an original-object record starts empty; --like is for custom objects")
        table, nid = "orig", ZERO_ID
    sets = []
    if args.like:
        src = find_object(f, args.like)
        sets = copy.deepcopy(src.sets)
        for _flag, mods in sets:
            for m in mods:
                if m.end == src.nid and src.nid != ZERO_ID:
                    m.end = nid
    else:
        sets = [[0, []]]
    exp = typed(f)
    o = Obj(table, to_id(args.base), nid, sets)
    f.tables[table].append(o)
    idx = list(f.objects()).index(o)
    exp.insert(idx, typed(ObjFile(f.ver, f.ext, {"orig": [], "custom": [], table: [o]}))[0])
    return exp


def run_ops(path, args):
    """Applies a JSON list of new/set/delete-field/delete-object operations to one file in a single checked write."""
    import json
    with open(args.ops, encoding="utf-8") as fh:
        ops = json.load(fh)
    data, f = load(path, args.ext)
    check_round_trip(path, f, data)
    before = typed(f)
    expected = before
    wpath = wts_path_for(path, args.wts_file)
    wdata = wout = None
    wts_changes = []
    for i, spec in enumerate(ops):
        ns = argparse.Namespace(obj=spec.get("obj"), base=spec.get("base"), like=spec.get("like"),
                                field=spec.get("field"), level=spec.get("level", 0), type=spec.get("type"),
                                value=None if spec.get("value") is None else str(spec["value"]),
                                data=spec.get("data"), set=spec.get("set"), ext=args.ext)
        try:
            if spec["op"] == "set" and spec.get("wts"):
                if wdata is None:
                    with open(wpath, "rb") as fh:
                        wdata = wout = fh.read()
                wout, n, old, new, o = wts_edit(f, wout, ns)
                if old != new:
                    wts_changes.append(f"wts STRING {n} (via {o.key} {ns.field}): {old!r} -> {new!r}")
            elif spec["op"] == "new":
                expected = op_new(f, ns)
            elif spec["op"] == "set":
                expected = op_set(f, ns)
            elif spec["op"] == "delete-field":
                expected = op_delete_field(f, ns)
            elif spec["op"] == "delete-object":
                expected = op_delete_object(f, ns)
            elif spec["op"] == "rebase":
                expected = op_rebase(f, ns)
            else:
                raise EditError(f"unknown op {spec['op']!r}")
        except EditError as e:
            raise EditError(f"op {i} {spec}: {e}")
    expected = canon(expected, f.ext)
    out = encode(f)
    after = canon(typed(decode(out, f.ext)), f.ext)
    if after != expected:
        raise EditError("re-parsed output differs from the intended edit; nothing written:\n"
                        + "\n".join(diff_typed(expected, after, "unexpected")))
    changes = diff_typed(before, after)
    print(f"{len(ops)} ops, {len(changes)} changed entries, {len(wts_changes)} changed wts strings")
    if args.write:
        if changes:
            write_checked(path, data, out)
            print(f"written {written(path, data, out)}")
        if wts_changes:
            write_checked(wpath, wdata, wout)
            print(f"written {wpath}")
    else:
        print("\n".join(changes[:200] + wts_changes[:200]))
        print("(preview; pass --write to save)")


def op_rebase(f, args):
    o = find_object(f, args.obj)
    if o.table != "custom":
        raise EditError(f"{o.key} is not a custom object; only custom objects have a base")
    base = to_id(args.base)
    if base == o.oid:
        raise EditError(f"{o.key} already has base {args.base}")
    exp = typed(f)
    idx = list(f.objects()).index(o)
    o.oid = base
    exp[idx] = (o.key, exp[idx][1])
    return exp


def op_delete_field(f, args):
    o = find_object(f, args.obj)
    hits = find_mods(f, o, args.field, args.level if f.leveled else None, args.data, args.set)
    if not hits:
        raise EditError(f"{args.field} lvl={args.level} not found on {o.key}")
    exp = typed(f)
    exp_mods = exp[list(f.objects()).index(o)][1]
    for si, mi, m in sorted(hits, key=lambda h: (h[0], h[1]), reverse=True):
        del exp_mods[entry_index(o, si, mi)]
        del o.sets[si][1][mi]
    return exp


def check_round_trip(path, f, data):
    if encode(f) == data:
        return
    if f.skin:
        fids = lambda raw: {show_id(m.fid) for o in parse(raw, f.ext).objects() for _, ms in o.sets for m in ms}
        moved = sorted(fids(data[0]) & SKIN_FIELDS[f.ext]) + sorted(fids(data[1]) - SKIN_FIELDS[f.ext])
        if moved:
            raise EditError(f"{path}: fields stored in the other file than SKIN_FIELDS says: {', '.join(moved)}; "
                            "update SKIN_FIELDS from the World Editor save")
    raise EditError(f"{path} does not round-trip byte-exact; refusing to edit")


def write_checked(path, original, new_bytes):
    path = str(path)
    if isinstance(original, tuple):
        paths = [path, skin_path(path, file_ext(path))]
        pairs = list(zip(paths, original, new_bytes))
    else:
        pairs = [(path, original, new_bytes)]
    for p, old, _ in pairs:
        with open(p, "rb") as fh:
            if fh.read() != old:
                raise EditError(f"{p} changed on disk while editing; nothing written")
    for p, old, new in pairs:
        if new == old:
            continue
        tmp = p + ".objedit.tmp"
        with open(tmp, "wb") as fh:
            fh.write(new)
        os.replace(tmp, p)


def written(path, original, new_bytes):
    if not isinstance(original, tuple):
        return str(path)
    names = [str(path), skin_path(str(path), file_ext(str(path)))]
    return ", ".join(n for n, old, new in zip(names, original, new_bytes) if old != new)


def run_object_edit(path, args, op):
    data, f = load(path, args.ext)
    check_round_trip(path, f, data)
    before = typed(f)
    expected = canon(op(f, args), f.ext)
    out = encode(f)
    after = canon(typed(decode(out, f.ext)), f.ext)
    changes = diff_typed(before, after)
    if after != expected:
        raise EditError("re-parsed output differs from the intended edit; nothing written:\n"
                        + "\n".join(diff_typed(expected, after, "unexpected")))
    if not changes:
        print("no change")
        return
    print("\n".join(changes))
    if args.write:
        write_checked(path, data, out)
        print(f"written {written(path, data, out)}")
    else:
        print("(preview; pass --write to save)")


def parse_wts(data):
    """{n: (start, end)} byte spans of each STRING block's content."""
    spans = {}
    for m in re.finditer(rb"(?m)^(?:\xef\xbb\xbf)?STRING (\d+)[ \t]*\r?\n(?://[^\n]*\n)*\{\r?\n", data):
        start = m.end()
        if data[start:start + 1] == b"}":
            end = start
        else:
            close = re.compile(rb"\r?\n\}").search(data, start)
            if not close:
                raise ValueError(f"STRING {m.group(1).decode()} is not closed")
            end = close.start()
        spans[int(m.group(1))] = (start, end)
    return spans


def wts_texts(data):
    return {n: data[s:e].decode("utf-8", "replace") for n, (s, e) in parse_wts(data).items()}


def wts_path_for(path, override=None):
    return override or os.path.join(os.path.dirname(os.path.abspath(path)), "war3map.wts")


def trigstr_id(value):
    m = TRIGSTR_RE.match(value) if isinstance(value, str) else None
    return int(m.group(1)) if m else None


def wts_edit(f, wdata, args):
    """Returns (new wts bytes, string number, old text, new text) for one --wts set; checks the re-parsed result."""
    o = find_object(f, args.obj)
    hits = find_mods(f, o, args.field, args.level if f.leveled else None, args.data, args.set)
    if len(hits) != 1:
        raise EditError(f"--wts needs exactly one existing entry, found {len(hits)}")
    n = trigstr_id(hits[0][2].value) if hits[0][2].type == 3 else None
    if n is None:
        raise EditError(f"{args.field} does not hold a TRIGSTR reference: {hits[0][2].value!r}")
    spans = parse_wts(wdata)
    if n not in spans:
        raise EditError(f"STRING {n} not found in war3map.wts")
    start, end = spans[n]
    nl = b"\r\n" if b"\r\n" in wdata else b"\n"
    new = args.value.replace("\r\n", "\n").replace("\n", nl.decode()).encode("utf-8")
    if re.search(rb"(^|\n)\}", new):
        raise EditError("wts text must not contain a line starting with '}'")
    if start == end and new:
        new += nl
    out = wdata[:start] + new + wdata[end:]
    before, after = wts_texts(wdata), wts_texts(out)
    expected = dict(before)
    expected[n] = new[:-len(nl)].decode("utf-8") if start == end and new else new.decode("utf-8")
    if after != expected or list(after) != list(before):
        raise EditError("re-parsed wts differs from the intended edit; nothing written")
    return out, n, before[n], after[n], o


def run_wts_edit(obj_path, args):
    data, f = load(obj_path, args.ext)
    wpath = wts_path_for(obj_path, args.wts_file)
    with open(wpath, "rb") as fh:
        wdata = fh.read()
    out, n, old, new, o = wts_edit(f, wdata, args)
    if old == new:
        print("no change")
        return
    print(f"{os.path.basename(wpath)} STRING {n} (via {o.key} {args.field} lvl={args.level}): {old!r} -> {new!r}")
    if args.write:
        write_checked(wpath, wdata, out)
        print(f"written {wpath}")
    else:
        print("(preview; pass --write to save)")


def format_real(v):
    for p in range(10):
        s = f"{v:.{p}f}"
        if "." in s:
            s = s.rstrip("0").rstrip(".")
        if struct.pack("<f", float(s)) == struct.pack("<f", v):
            return s
    return repr(v)


def read_ref(path, spec):
    if os.path.isfile(spec):
        with open(spec, "rb") as fh:
            return fh.read()
    d = os.path.dirname(os.path.abspath(path))
    top = subprocess.run(["git", "-C", d, "rev-parse", "--show-toplevel"], capture_output=True, text=True)
    if ":" in spec:
        cwd = top.stdout.strip() if top.returncode == 0 else os.getcwd()
        obj = spec
    else:
        if top.returncode != 0:
            raise EditError(f"{path} is not in a git repository; pass --ref as a file")
        cwd = top.stdout.strip()
        rel = os.path.relpath(os.path.abspath(path), cwd).replace(os.sep, "/")
        obj = f"{spec}:{rel}"
    res = subprocess.run(["git", "-C", cwd, "show", obj], capture_output=True)
    if res.returncode != 0:
        raise EditError(f"git show {obj}: {res.stderr.decode(errors='replace').strip()}")
    return res.stdout


def load_ref(path, spec, ext):
    main = parse(read_ref(path, spec), ext)
    sp = skin_path(path, ext)
    if sp is None:
        return main
    if os.path.isfile(spec):
        ref_skin = skin_path(spec, ext)
        if ref_skin is None or not os.path.exists(ref_skin):
            return main
        sp, spec = ref_skin, ref_skin
    elif ":" in spec:
        rev, rel = spec.split(":", 1)
        folder, name = rel.rsplit("/", 1) if "/" in rel else ("", rel)
        if name.lower() != f"war3map.{ext}":
            return main
        spec = f"{rev}:{folder + '/' if folder else ''}war3mapSkin.{ext}"
    try:
        skin = read_ref(sp, spec)
    except EditError:
        return main
    return merge(main, parse(skin, ext))


def resolved(entries, texts):
    out = []
    for k, mods in entries:
        res = []
        for e in mods:
            n = trigstr_id(e[5].decode("utf-8", "replace")) if e[4] == "string" else None
            if n is not None and n in texts:
                e = e[:5] + (texts[n].replace("\r\n", "\n").encode("utf-8"),)
            res.append(e)
        out.append((k, res))
    return out


def git_show(repo, obj):
    res = subprocess.run(["git", "-C", repo, "show", obj], capture_output=True)
    return res.stdout if res.returncode == 0 else b""


def cmd_get(args):
    _, f = load(args.file, args.ext)
    o = find_object(f, args.obj)
    texts = None
    print(f"OBJ {o.key}")
    for flag, mods in o.sets:
        for m in mods:
            if args.field and show_id(m.fid) != args.field:
                continue
            if args.level is not None and f.leveled and m.lvl != args.level:
                continue
            line = f"  {show_id(m.fid)} lvl={m.lvl} data={m.dat} set={flag} {TYPES[m.type]}={m.value!r}"
            n = trigstr_id(m.value) if m.type == 3 else None
            if n is not None:
                if texts is None:
                    wpath = wts_path_for(args.file, args.wts_file)
                    texts = wts_texts(open(wpath, "rb").read()) if os.path.exists(wpath) else {}
                line += f"  wts={texts[n]!r}" if n in texts else "  wts=(missing)"
            print(line)


def cmd_diffgit(args):
    exts = args.exts.split(",") if args.exts else OBJECT_EXTS
    total = 0
    wts = os.path.join(args.repo, "map", "war3map.wts")
    old_texts = wts_texts(git_show(args.repo, f"{args.rev}:map/war3map.wts"))
    new_texts = wts_texts(open(wts, "rb").read()) if os.path.exists(wts) else {}
    for ext in exts:
        path = os.path.join(args.repo, "map", f"war3map.{ext}")
        old = (git_show(args.repo, f"{args.rev}:map/war3map.{ext}"), git_show(args.repo, f"{args.rev}:map/war3mapSkin.{ext}"))
        old = old if old[1] else old[0]
        new = load(path, ext)[0] if os.path.exists(path) else b""
        if not old and not new:
            continue
        if old == new and old_texts == new_texts:
            print(f"{ext}: byte-identical")
            continue
        changes = diff_typed(resolved(canon(typed(decode(old, ext)), ext), old_texts),
                             resolved(canon(typed(decode(new, ext)), ext), new_texts), ext, inherited_for(ext))
        real = [c for c in changes if not c.startswith(f"{ext} normalisation:")]
        if changes:
            print("\n".join(changes))
        same = "byte-identical" if old == new else "typed-equal (bytes differ)"
        print(f"{ext}: {same if not real else f'{len(real)} typed differences'}")
        total += len(real)
    return 1 if total else 0


def main(argv=None):
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--ext", help="object file kind when the extension does not tell it (w3a, w3u, ...)")
    sub = ap.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("dump")
    p.add_argument("file")
    p = sub.add_parser("diff")
    p.add_argument("old")
    p.add_argument("new")
    p = sub.add_parser("diffgit")
    p.add_argument("repo")
    p.add_argument("rev")
    p.add_argument("exts", nargs="?")

    def common(p, write=True):
        p.add_argument("--data", type=int, help="ability data pointer")
        p.add_argument("--set", type=int, help="v3 modification set flag")
        p.add_argument("--wts-file", help="war3map.wts path (default: next to the object file)")
        if write:
            p.add_argument("--write", action="store_true", help="save the change (default: preview)")

    p = sub.add_parser("get")
    p.add_argument("file")
    p.add_argument("obj")
    p.add_argument("field", nargs="?")
    p.add_argument("level", nargs="?", type=int)
    common(p, write=False)

    p = sub.add_parser("set")
    p.add_argument("file")
    p.add_argument("obj")
    p.add_argument("field")
    p.add_argument("level", type=int)
    p.add_argument("value", nargs="?")
    p.add_argument("--value-file", help="read the value from a UTF-8 file (trailing newline stripped)")
    p.add_argument("--type", choices=list(TYPE_CODES), help="required only when adding a new field")
    p.add_argument("--wts", action="store_true", help="edit the war3map.wts text the TRIGSTR value points to")
    common(p)

    p = sub.add_parser("delete-object")
    p.add_argument("file")
    p.add_argument("obj")
    p.add_argument("--write", action="store_true")

    p = sub.add_parser("copy-object", help="copy one object record from a reference (e.g. a git revision)")
    p.add_argument("file")
    p.add_argument("obj")
    p.add_argument("--ref", required=True, help="reference file, git revision or rev:path")
    p.add_argument("--write", action="store_true")

    p = sub.add_parser("new", help="add an empty custom object with a stock base, or a copy of another object's fields; "
                                   "base = obj adds an empty record modifying that original object")
    p.add_argument("file")
    p.add_argument("obj")
    p.add_argument("base")
    p.add_argument("--like", help="copy the fields of this object of the same file")
    common(p)

    p = sub.add_parser("apply", help="apply a JSON list of new/set/delete-field operations in one checked write")
    p.add_argument("file")
    p.add_argument("ops")
    common(p)

    p = sub.add_parser("rebase", help="change the base (original id) of a custom object; its fields stay as they are")
    p.add_argument("file")
    p.add_argument("obj")
    p.add_argument("base")
    p.add_argument("--write", action="store_true")

    p = sub.add_parser("delete-field")
    p.add_argument("file")
    p.add_argument("obj")
    p.add_argument("field")
    p.add_argument("level", nargs="?", type=int)
    common(p)

    args = ap.parse_args(argv)
    try:
        if args.cmd == "dump":
            _, f = load(args.file, args.ext)
            print("\n".join(dump_lines(f)))
        elif args.cmd == "diff":
            ext = file_ext(args.new, args.ext)
            changes = diff_typed(canon(typed(load(args.old, ext)[1]), ext), canon(typed(load(args.new, ext)[1]), ext),
                                 inherited=inherited_for(ext))
            print("\n".join(changes) if changes else "typed-equal")
            return 1 if [c for c in changes if not c.startswith("normalisation:")] else 0
        elif args.cmd == "diffgit":
            return cmd_diffgit(args)
        elif args.cmd == "get":
            cmd_get(args)
        elif args.cmd == "set":
            if args.value_file:
                with open(args.value_file, encoding="utf-8") as fh:
                    args.value = fh.read().rstrip("\r\n")
            if args.value is None:
                raise EditError("set needs a value or --value-file")
            if args.wts:
                run_wts_edit(args.file, args)
            else:
                run_object_edit(args.file, args, op_set)
        elif args.cmd == "delete-object":
            run_object_edit(args.file, args, op_delete_object)
        elif args.cmd == "delete-field":
            run_object_edit(args.file, args, op_delete_field)
        elif args.cmd == "copy-object":
            run_object_edit(args.file, args, op_copy_object)
        elif args.cmd == "rebase":
            run_object_edit(args.file, args, op_rebase)
        elif args.cmd == "new":
            run_object_edit(args.file, args, op_new)
        elif args.cmd == "apply":
            run_ops(args.file, args)
    except EditError as e:
        print(f"error: {e}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
