import os
import re
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BASE, AFTER = sys.argv[1], sys.argv[2]
LINE = re.compile(r"^\s+(\S+) set=(\S+) (\S+) lvl=(\S+) data=(\S+) (\w+)=(.*)$")


def wts(path):
    with open(path, "rb") as f:
        text = f.read().decode("utf-8-sig", "replace").replace("\r\n", "\n")
    out = {}
    for m in re.finditer(r"STRING (\d+)\n(?://[^\n]*\n)?\{\n(.*?)\n\}", text, re.S):
        out[int(m.group(1))] = m.group(2)
    return out


def dump(path, ext):
    if not os.path.exists(path):
        return []
    r = subprocess.run([sys.executable, "-I", os.path.join(REPO, "tools", "objedit.py"), "--ext", ext, "dump", path],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    return r.stdout.splitlines()


def unquote(v):
    if len(v) >= 2 and v[0] in "'\"" and v[-1] == v[0]:
        try:
            return eval(v)
        except Exception:
            return v[1:-1]
    return v


def load(lines, strings, objs, mods):
    for line in lines:
        if line.startswith("OBJ "):
            objs.add(line.split()[1])
            continue
        m = LINE.match(line)
        if not m:
            continue
        key, _set, field, lvl, data, typ, val = m.groups()
        if lvl in ("None", "0"):
            lvl = "0"
        if typ == "string":
            val = unquote(val)
            t = re.fullmatch(r"TRIGSTR_(\d+)", val)
            if t:
                val = strings.get(int(t.group(1)), "<missing %s>" % val)
            val = val.replace("\r\n", "\n")
        elif typ in ("real", "unreal"):
            typ = "num"
            val = "%.4f" % float(val)
        elif typ == "int":
            pass
        mods[(key, field, lvl)] = (typ, val)


total = 0
for ext in ("w3u", "w3t", "w3a", "w3h", "w3b", "w3d", "w3q"):
    bo, bm, ao, am = set(), {}, set(), {}
    load(dump(os.path.join(BASE, "war3map." + ext), ext), wts(os.path.join(BASE, "war3map.wts")), bo, bm)
    aw = wts(os.path.join(AFTER, "war3map.wts"))
    load(dump(os.path.join(AFTER, "war3map." + ext), ext), aw, ao, am)
    load(dump(os.path.join(AFTER, "war3mapSkin." + ext), ext), aw, ao, am)
    lines = []
    for o in sorted(bo - ao):
        lines.append("OBJECT GONE   " + o)
    for o in sorted(ao - bo):
        lines.append("OBJECT NEW    " + o)
    for k in sorted(set(bm) | set(am)):
        x, y = bm.get(k), am.get(k)
        if x == y:
            continue
        if x and y and x[1] == y[1]:
            continue
        if x and y and x[0] != y[0]:
            try:
                if abs(float(x[1]) - float(y[1])) < 1e-4:
                    continue
            except ValueError:
                pass
        lines.append("%-8s %s %s lvl=%s: %r -> %r" % ("CHANGED" if x and y else ("REMOVED" if x else "ADDED"), k[0], k[1], k[2],
                                                      x[1][:70] if x else None, y[1][:70] if y else None))
    print("== %s: objects %d -> %d, mods %d -> %d, differences %d" % (ext, len(bo), len(ao), len(bm), len(am), len(lines)))
    kinds = {}
    for l in lines:
        kinds[l.split()[0]] = kinds.get(l.split()[0], 0) + 1
    print("   ", kinds)
    for l in lines[:int(sys.argv[3]) if len(sys.argv) > 3 else 25]:
        print("   " + l)
    total += len(lines)
print("total differences:", total)
