import struct
import sys


def header(d):
    assert d[:4] == b"W3E!"
    version = struct.unpack_from("<I", d, 4)[0]
    tileset = chr(d[8])
    custom = struct.unpack_from("<I", d, 9)[0]
    p = 13
    n = struct.unpack_from("<I", d, p)[0]
    ground = [d[p + 4 + i * 4:p + 8 + i * 4].decode("latin1") for i in range(n)]
    p += 4 + n * 4
    m = struct.unpack_from("<I", d, p)[0]
    cliff = [d[p + 4 + i * 4:p + 8 + i * 4].decode("latin1") for i in range(m)]
    p += 4 + m * 4
    w, h = struct.unpack_from("<2I", d, p)
    ox, oy = struct.unpack_from("<2f", d, p + 8)
    p += 16
    return {"version": version, "tileset": tileset, "custom": custom, "ground": ground, "cliff": cliff, "w": w, "h": h, "ox": ox, "oy": oy, "data": p}


def tiles(d, hd):
    size = 8 if hd["version"] >= 12 else 7
    p = hd["data"]
    assert len(d) - p == hd["w"] * hd["h"] * size, (len(d) - p, hd["w"] * hd["h"] * size)
    out = []
    for i in range(hd["w"] * hd["h"]):
        q = p + i * size
        height, water = struct.unpack_from("<2H", d, q)
        if size == 8:
            tf = struct.unpack_from("<H", d, q + 4)[0]
            tex, flags = tf & 0x3F, tf >> 6
            var, misc = d[q + 6], d[q + 7]
        else:
            b = d[q + 4]
            tex, flags = b & 0x0F, b >> 4
            var, misc = d[q + 5], d[q + 6]
        out.append((height, water, tex, flags, var, misc))
    return out


if __name__ == "__main__":
    da = open(sys.argv[1], "rb").read()
    db = open(sys.argv[2], "rb").read()
    ha, hb = header(da), header(db)
    for k in ("version", "tileset", "custom", "ground", "cliff", "w", "h", "ox", "oy"):
        print(k, ha[k], "|", hb[k])
    ta, tb = tiles(da, ha), tiles(db, hb)
    names = ("height", "water", "texture", "flags", "variation", "misc")
    counts = {n: 0 for n in names}
    cells = []
    for i, (x, y) in enumerate(zip(ta, tb)):
        if x != y:
            for n, vx, vy in zip(names, x, y):
                if vx != vy:
                    counts[n] += 1
            cells.append(i)
    print("tiles", len(ta), "different", len(cells), counts)
    if cells:
        w = ha["w"]
        xs = [i % w for i in cells]
        ys = [i // w for i in cells]
        print("tile bbox x %d..%d y %d..%d" % (min(xs), max(xs), min(ys), max(ys)))
        print("world bbox x %.0f..%.0f y %.0f..%.0f" % (ha["ox"] + min(xs) * 128, ha["ox"] + max(xs) * 128, ha["oy"] + min(ys) * 128, ha["oy"] + max(ys) * 128))
        for i in cells[:12]:
            print(" (%d,%d) world (%.0f, %.0f): %s -> %s" % (i % w, i // w, ha["ox"] + (i % w) * 128, ha["oy"] + (i // w) * 128, ta[i], tb[i]))
