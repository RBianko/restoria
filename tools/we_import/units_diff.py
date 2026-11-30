import struct
import sys

FIELDS = ("type", "variation", "x", "y", "angle", "sx", "sy", "sz", "flags", "player", "hp", "mp", "table",
          "drops", "gold", "acq", "level", "str", "agi", "int", "items", "abilities", "random", "color", "waygate")
NEUTRAL = {12: 24, 13: 25, 14: 26, 15: 27}


def parse(path):
    with open(path, "rb") as f:
        d = f.read()
    assert d[:4] == b"W3do"
    version, _sub, count = struct.unpack_from("<3I", d, 4)
    new = version >= 13
    p = 16
    units = []
    for _ in range(count):
        u = {"type": d[p:p + 4].decode("latin1"), "variation": struct.unpack_from("<I", d, p + 4)[0]}
        u["x"], u["y"], u["z"], u["angle"], u["sx"], u["sy"], u["sz"] = struct.unpack_from("<7f", d, p + 8)
        p += 36
        if new:
            u["skin"] = d[p:p + 4].decode("latin1")
            p += 8
        u["flags"] = d[p]
        u["player"] = struct.unpack_from("<I", d, p + 1)[0]
        u["hp"], u["mp"], u["table"] = struct.unpack_from("<3i", d, p + 7)
        p += 19
        sets = struct.unpack_from("<I", d, p)[0]
        p += 4
        drops = []
        for _s in range(sets):
            n = struct.unpack_from("<I", d, p)[0]
            p += 4
            drops.append(d[p:p + n * 8].hex())
            p += n * 8
        u["drops"] = drops
        u["gold"] = struct.unpack_from("<I", d, p)[0]
        u["acq"] = struct.unpack_from("<f", d, p + 4)[0]
        u["level"], u["str"], u["agi"], u["int"] = struct.unpack_from("<4i", d, p + 8)
        p += 24
        n = struct.unpack_from("<I", d, p)[0]
        u["items"] = d[p + 4:p + 4 + n * 8].hex()
        p += 4 + n * 8
        n = struct.unpack_from("<I", d, p)[0]
        u["abilities"] = d[p + 4:p + 4 + n * 12].hex()
        p += 4 + n * 12
        flag = struct.unpack_from("<I", d, p)[0]
        p += 4
        if flag == 0:
            u["random"] = d[p:p + 4].hex()
            p += 4
        elif flag == 1:
            u["random"] = d[p:p + 8].hex()
            p += 8
        else:
            n = struct.unpack_from("<I", d, p)[0]
            u["random"] = d[p:p + 4 + n * 8].hex()
            p += 4 + n * 8
        u["color"], u["waygate"], u["id"] = struct.unpack_from("<3i", d, p)
        p += 12
        if new:
            p += 12
        units.append(u)
    assert p == len(d), (p, len(d))
    return version, units


def normal(u, version):
    v = dict(u)
    if version < 13:
        v["player"] = NEUTRAL.get(u["player"], u["player"])
        # wc3-forge writes scale 128 for units it creates; World Editor stores 1.
        if (u["sx"], u["sy"], u["sz"]) == (128.0, 128.0, 128.0):
            v["sx"] = v["sy"] = v["sz"] = 1.0
        for k in ("hp", "mp"):
            if u[k] == 0:
                v[k] = -1
    return v


if __name__ == "__main__":
    va, a = parse(sys.argv[1])
    vb, b = parse(sys.argv[2])
    ia = {u["id"]: normal(u, va) for u in a}
    ib = {u["id"]: normal(u, vb) for u in b}
    print("versions", va, vb, "counts", len(a), len(b))
    for i in sorted(set(ia) - set(ib)):
        u = ia[i]
        print("GONE    id=%d %s player=%d (%.1f, %.1f)" % (i, u["type"], u["player"], u["x"], u["y"]))
    for i in sorted(set(ib) - set(ia)):
        u = ib[i]
        print("ADDED   id=%d %s player=%d (%.3f, %.3f, %.2f) angle=%.5f rad" % (i, u["type"], u["player"], u["x"], u["y"], u["z"], u["angle"]))
    changed = 0
    for i in sorted(set(ia) & set(ib)):
        x, y = ia[i], ib[i]
        diffs = []
        for k in FIELDS:
            vx, vy = x[k], y[k]
            if isinstance(vx, float):
                if abs(vx - vy) > 0.01:
                    diffs.append("%s %.3f -> %.3f" % (k, vx, vy))
            elif vx != vy:
                diffs.append("%s %r -> %r" % (k, vx, vy))
        if diffs:
            changed += 1
            print("CHANGED id=%d %s (%.0f, %.0f): %s" % (i, x["type"], x["x"], x["y"], "; ".join(diffs)))
    print("changed:", changed)
