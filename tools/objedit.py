"""Type-preserving editor for WC3 object modification files (w3u w3t w3b w3d w3a w3h w3q).

  python -I tools/objedit.py dump <file>
  python -I tools/objedit.py diff <old> <new>
  python -I tools/objedit.py diffgit <repo> <rev> [w3a,w3u,...]
  python -I tools/objedit.py get <file> <objId> [field] [level]
  python -I tools/objedit.py set <file> <objId> <field> <level> <value> [--type T] [--data N] [--set N] [--wts] [--write]
  python -I tools/objedit.py delete-object <file> <objId> [--write]
  python -I tools/objedit.py delete-field <file> <objId> <field> [level] [--write]
  python -I tools/objedit.py copy-object <file> <objId> --ref <rev|file|rev:path> [--write]
  python -I tools/objedit.py repair <file> --ref <rev|file|rev:path> [--write]
  python -I tools/objedit.py new <file> <newId> <base> [--like <objId>] [--write]
  python -I tools/objedit.py apply <file> <ops.json> [--write]

Without --write the edit is only previewed as a typed diff. See ai_docs/tools.md.
"""
import argparse
import copy
import os
import re
import struct
import subprocess
import sys

LEVELED = {"w3a", "w3d", "w3q"}
OBJECT_EXTS = ["w3u", "w3t", "w3b", "w3d", "w3a", "w3h", "w3q"]
TYPES = {0: "int", 1: "real", 2: "unreal", 3: "string"}
TYPE_CODES = {v: k for k, v in TYPES.items()}
TABLES = ("orig", "custom")
ZERO_ID = b"\0\0\0\0"
TRIGSTR_RE = re.compile(r"^TRIGSTR_(\d+)$")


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
    def __init__(self, ver, ext, tables):
        self.ver, self.ext, self.tables = ver, ext, tables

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


def dump_lines(f):
    res = [f"version {f.ver}"]
    for k, mods in sorted(typed(f)):
        res.append(f"OBJ {k} nmods={len(mods)}")
        for e in mods:
            res.append(f"  {k} set={e[0]} {e[1]} lvl={e[2]} data={e[3]} {show_entry(e)}")
    return res


def diff_typed(a, b, label=""):
    out = []
    da, db = dict(a), dict(b)
    pre = f"{label} " if label else ""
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
                if ea != eb:
                    changed = True
                    where = f"{fk[1]} lvl={fk[2]} data={fk[3]} set={fk[0]}" + (f" #{fk[4]}" if fk[4] > 1 else "")
                    out.append(f"{pre}{k} {where}: {show_entry(ea) if ea else '(absent)'} -> {show_entry(eb) if eb else '(absent)'}")
            if not changed:
                out.append(f"{pre}{k}: field order changed only")
    if [k for k, _ in a if k in db] != [k for k, _ in b if k in da]:
        out.append(f"{pre}object order changed")
    return out


def load(path, ext=None):
    with open(path, "rb") as fh:
        data = fh.read()
    return data, parse(data, file_ext(path, ext))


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
    end = max(set(ends), key=ends.count) if ends else ZERO_ID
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
    ref = parse(read_ref(args.file, args.ref), f.ext)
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
    o = Obj("custom", to_id(args.base), nid, sets)
    f.tables["custom"].append(o)
    idx = list(f.objects()).index(o)
    exp.insert(idx, typed(ObjFile(f.ver, f.ext, {"orig": [], "custom": [o]}))[0])
    return exp


def run_ops(path, args):
    """Applies a JSON list of new/set/delete-field operations to one file in a single checked write."""
    import json
    with open(args.ops, encoding="utf-8") as fh:
        ops = json.load(fh)
    data, f = load(path, args.ext)
    before = typed(f)
    if serialize(f) != data:
        raise EditError(f"{path} does not round-trip byte-exact; refusing to edit")
    expected = before
    for i, spec in enumerate(ops):
        ns = argparse.Namespace(obj=spec.get("obj"), base=spec.get("base"), like=spec.get("like"),
                                field=spec.get("field"), level=spec.get("level", 0), type=spec.get("type"),
                                value=None if spec.get("value") is None else str(spec["value"]),
                                data=spec.get("data"), set=spec.get("set"), ext=args.ext)
        try:
            if spec["op"] == "new":
                expected = op_new(f, ns)
            elif spec["op"] == "set":
                expected = op_set(f, ns)
            elif spec["op"] == "delete-field":
                expected = op_delete_field(f, ns)
            else:
                raise EditError(f"unknown op {spec['op']!r}")
        except EditError as e:
            raise EditError(f"op {i} {spec}: {e}")
    out = serialize(f)
    after = typed(parse(out, f.ext))
    if after != expected:
        raise EditError("re-parsed output differs from the intended edit; nothing written:\n"
                        + "\n".join(diff_typed(expected, after, "unexpected")))
    changes = diff_typed(before, after)
    print(f"{len(ops)} ops, {len(changes)} changed entries")
    if args.write and changes:
        write_checked(path, data, out)
        print(f"written {path}")
    elif not args.write:
        print("\n".join(changes[:200]))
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


def write_checked(path, original, new_bytes):
    with open(path, "rb") as fh:
        if fh.read() != original:
            raise EditError(f"{path} changed on disk while editing; nothing written")
    tmp = path + ".objedit.tmp"
    with open(tmp, "wb") as fh:
        fh.write(new_bytes)
    os.replace(tmp, path)


def run_object_edit(path, args, op):
    data, f = load(path, args.ext)
    before = typed(f)
    if serialize(f) != data:
        raise EditError(f"{path} does not round-trip byte-exact; refusing to edit")
    expected = op(f, args)
    out = serialize(f)
    after = typed(parse(out, f.ext))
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
        print(f"written {path}")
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


def run_wts_edit(obj_path, args):
    data, f = load(obj_path, args.ext)
    o = find_object(f, args.obj)
    hits = find_mods(f, o, args.field, args.level if f.leveled else None, args.data, args.set)
    if len(hits) != 1:
        raise EditError(f"--wts needs exactly one existing entry, found {len(hits)}")
    n = trigstr_id(hits[0][2].value) if hits[0][2].type == 3 else None
    if n is None:
        raise EditError(f"{args.field} does not hold a TRIGSTR reference: {hits[0][2].value!r}")
    wpath = wts_path_for(obj_path, args.wts_file)
    with open(wpath, "rb") as fh:
        wdata = fh.read()
    spans = parse_wts(wdata)
    if n not in spans:
        raise EditError(f"STRING {n} not found in {wpath}")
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
    if before == after:
        print("no change")
        return
    print(f"{os.path.basename(wpath)} STRING {n} (via {o.key} {args.field} lvl={args.level}): {before[n]!r} -> {after[n]!r}")
    if args.write:
        write_checked(wpath, wdata, out)
        print(f"written {wpath}")
    else:
        print("(preview; pass --write to save)")


def parse_number(text):
    s = text.strip()
    if not s or "_" in s:
        return None
    try:
        return int(s, 10)
    except ValueError:
        pass
    try:
        v = float(s)
    except ValueError:
        return None
    return v if v == v and abs(v) != float("inf") else None


def f32(v):
    return struct.pack("<f", v)


def format_real(v):
    for p in range(10):
        s = f"{v:.{p}f}"
        if "." in s:
            s = s.rstrip("0").rstrip(".")
        if f32(float(s)) == f32(v):
            return s
    return repr(v)


def same_value(t1, raw1, t2, raw2):
    if t1 == t2 and raw1 == raw2:
        return True
    if t1 == 3 and t2 == 3:
        return False
    if t1 == 3 or t2 == 3:
        text, nt, nraw = (raw1, t2, raw2) if t1 == 3 else (raw2, t1, raw1)
        n = parse_number(text.decode("utf-8", "replace"))
        if n is None:
            return False
        if nt == 0:
            return n == decode_value(0, nraw)
        try:
            return f32(n) == nraw or float(n) == decode_value(nt, nraw)
        except OverflowError:
            return False
    return decode_value(t1, raw1) == decode_value(t2, raw2)


def convert_raw(t, raw, to_t):
    """Re-encode a value in another type; EditError when it cannot be represented."""
    if t == to_t:
        return raw
    v = decode_value(t, raw)
    where = f"{TYPES[t]}={v!r} as {TYPES[to_t]}"
    if to_t == 3:
        return (str(v) if t == 0 else format_real(v)).encode("utf-8")
    if t == 3:
        n = parse_number(v)
        if n is None:
            raise EditError(f"cannot store {where}")
        v = n
    if to_t == 0:
        if float(v) != int(v):
            raise EditError(f"cannot store {where}: not an integer")
        try:
            return struct.pack("<i", int(v))
        except struct.error as e:
            raise EditError(f"cannot store {where}: {e}")
    try:
        return f32(float(v))
    except OverflowError as e:
        raise EditError(f"cannot store {where}: {e}")


def keyed_objects(f):
    res, count = {}, {}
    for o in f.objects():
        n = count[o.key] = count.get(o.key, 0) + 1
        res[(o.key, n)] = o
    return res


def keyed_mods(o):
    res, count = {}, {}
    for flag, mods in o.sets:
        for m in mods:
            base = (flag, m.fid, m.lvl, m.dat)
            n = count[base] = count.get(base, 0) + 1
            res[base + (n,)] = m
    return res


def type_table(f):
    counts = {}
    for o in f.objects():
        for _flag, mods in o.sets:
            for m in mods:
                c = counts.setdefault(m.fid, {})
                c[m.type] = c.get(m.type, 0) + 1
    return {fid: max(c, key=c.get) for fid, c in counts.items()}


def repair(cur, ref):
    """Rewrite cur in place with ref's types, encodings and order; return stats and notes."""
    if cur.ext != ref.ext:
        raise EditError(f"kinds differ: {cur.ext} vs {ref.ext}")
    types = type_table(ref)
    st = {"restored": 0, "reordered": 0, "kept": 0, "retyped_new": 0, "unknown": 0}
    notes = []
    ref_objs = keyed_objects(ref)
    ref_pos = {k: i for i, k in enumerate(ref_objs)}
    cur_objs = keyed_objects(cur)
    for (key, n), o in cur_objs.items():
        r = ref_objs.get((key, n))
        rmods = keyed_mods(r) if r else {}
        before_order = list(keyed_mods(o))
        fixed = {}
        for mk, m in keyed_mods(o).items():
            rm = rmods.get(mk)
            fid = show_id(m.fid)
            if rm is not None:
                if m.type == rm.type and m.raw == rm.raw:
                    fixed[mk] = Mod(m.fid, m.type, m.lvl, m.dat, m.raw, rm.end)
                elif same_value(m.type, m.raw, rm.type, rm.raw):
                    fixed[mk] = Mod(m.fid, rm.type, m.lvl, m.dat, rm.raw, rm.end)
                    st["restored"] += 1
                else:
                    try:
                        raw = convert_raw(m.type, m.raw, rm.type)
                    except EditError as e:
                        raise EditError(f"{key} {fid} lvl={m.lvl}: {e}")
                    fixed[mk] = Mod(m.fid, rm.type, m.lvl, m.dat, raw, rm.end)
                    st["kept"] += 1
                continue
            want = types.get(m.fid)
            if want is None:
                st["unknown"] += 1
                notes.append(f"unknown field type, left as {TYPES[m.type]}: {key} {fid} lvl={m.lvl} = {m.value!r}")
                fixed[mk] = m
            elif want != m.type:
                try:
                    raw = convert_raw(m.type, m.raw, want)
                except EditError as e:
                    raise EditError(f"{key} {fid} lvl={m.lvl} (new field): {e}")
                notes.append(f"new field retyped: {key} {fid} lvl={m.lvl} {TYPES[m.type]}={m.value!r}"
                             f" -> {TYPES[want]}={decode_value(want, raw)!r}")
                fixed[mk] = Mod(m.fid, want, m.lvl, m.dat, raw, m.end)
                st["retyped_new"] += 1
            else:
                fixed[mk] = m
        if r is not None:
            ref_flags = [flag for flag, _ in r.sets]
            ref_order = {mk: i for i, mk in enumerate(rmods)}
            cur_flags = [flag for flag, _ in o.sets]
            flags = [fl for fl in ref_flags if fl in cur_flags] + [fl for fl in cur_flags if fl not in ref_flags]
            new_sets = []
            for fl in flags:
                ks = [mk for mk in fixed if mk[0] == fl]
                ks.sort(key=lambda mk: (0, ref_order[mk]) if mk in ref_order else (1, 0))
                new_sets.append([fl, [fixed[mk] for mk in ks]])
            o.sets = new_sets
        else:
            o.sets = [[fl, [fixed[mk] for mk in fixed if mk[0] == fl]] for fl, _ in o.sets]
        if list(keyed_mods(o)) != before_order:
            st["reordered"] += 1
    for table in TABLES:
        objs = cur.tables[table]
        keys = {id(o): k for k, o in cur_objs.items()}
        order = sorted(range(len(objs)), key=lambda i: (ref_pos.get(keys[id(objs[i])], len(ref_pos)), i))
        if order != list(range(len(objs))):
            st["reordered"] += 1
            cur.tables[table] = [objs[i] for i in order]
    if cur.ver != ref.ver:
        if ref.ver >= 3 or all(len(o.sets) == 1 and o.sets[0][0] == 0 for o in cur.objects()):
            notes.append(f"file version restored: {cur.ver} -> {ref.ver}")
            cur.ver = ref.ver
        else:
            notes.append(f"file version kept at {cur.ver} (reference has {ref.ver}; sets do not fit)")
    return st, notes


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


def cmd_repair(args):
    data, cur = load(args.file, args.ext)
    ref_data = read_ref(args.file, args.ref)
    ref = parse(ref_data, cur.ext)
    st, notes = repair(cur, ref)
    out = serialize(cur)
    after = parse(out, cur.ext)
    if serialize(after) != out:
        raise EditError("repaired output does not round-trip; nothing written")
    for n in notes:
        print(n)
    remaining = diff_typed(typed(ref), typed(after))
    print("remaining differences vs reference:" if remaining else "remaining differences vs reference: none")
    for line in remaining:
        print("  " + line)
    print(f"restored types/encodings {st['restored']}, reordered {st['reordered']}, kept changes {st['kept']}, "
          f"new fields retyped {st['retyped_new']}, unknown fields {st['unknown']}")
    if out == data:
        print("no change")
        return
    if args.write:
        write_checked(args.file, data, out)
        print(f"written {args.file}")
    else:
        print("(preview; pass --write to save)")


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
    for ext in exts:
        rel = f"map/war3map.{ext}"
        path = os.path.join(args.repo, rel)
        old = subprocess.run(["git", "-C", args.repo, "show", f"{args.rev}:{rel}"], capture_output=True).stdout
        new = open(path, "rb").read() if os.path.exists(path) else b""
        if not old and not new:
            continue
        if old == new:
            print(f"{ext}: byte-identical")
            continue
        changes = diff_typed(typed(parse(old, ext)), typed(parse(new, ext)), ext)
        print("\n".join(changes))
        print(f"{ext}: {'typed-equal (bytes differ)' if not changes else f'{len(changes)} typed differences'}")
        total += len(changes)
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

    p = sub.add_parser("repair", help="undo wc3-forge type guessing against a reference")
    p.add_argument("file")
    p.add_argument("--ref", required=True, help="reference file, git revision (HEAD) or rev:path")
    p.add_argument("--write", action="store_true")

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

    p = sub.add_parser("new", help="add an empty custom object with a stock base, or a copy of another object's fields")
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
            changes = diff_typed(typed(load(args.old, ext)[1]), typed(load(args.new, ext)[1]))
            print("\n".join(changes) if changes else "typed-equal")
            return 1 if changes else 0
        elif args.cmd == "diffgit":
            return cmd_diffgit(args)
        elif args.cmd == "repair":
            cmd_repair(args)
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
