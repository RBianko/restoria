import struct
import sys


def cstr(d, p):
    e = d.index(b"\0", p)
    return d[p:e].decode("utf-8", "replace"), e + 1


def parse(path):
    d = open(path, "rb").read()
    version, count = struct.unpack_from("<2I", d, 0)
    p = 8
    out = {}
    for _ in range(count):
        l, b, r, t = struct.unpack_from("<4f", d, p)
        name, p = cstr(d, p + 16)
        rid = struct.unpack_from("<I", d, p)[0]
        weather = d[p + 4:p + 8]
        sound, p = cstr(d, p + 8)
        color = d[p:p + 4].hex()
        p += 4
        extra = b""
        if version >= 7:
            extra = d[p:p + 8]
            p += 8
        out[rid] = {"name": name, "rect": (l, b, r, t), "weather": weather, "sound": sound, "color": color, "extra": extra.hex()}
    assert p == len(d), (p, len(d))
    return version, out


va, a = parse(sys.argv[1])
vb, b = parse(sys.argv[2])
print("versions", va, vb, "counts", len(a), len(b), "extras", sorted({r["extra"] for r in b.values()}))
for i in a:
    if i not in b:
        print("GONE", i, a[i]["name"], a[i]["rect"])
for i in b:
    if i not in a:
        print("ADDED", i, b[i]["name"], b[i]["rect"])
    else:
        for k in ("name", "rect", "weather", "sound", "color"):
            if a[i][k] != b[i][k]:
                print("CHANGED", i, a[i]["name"], k, a[i][k], "->", b[i][k])
for i in b:
    if "Grif" in b[i]["name"] or "Deadly" in b[i]["name"]:
        print("info", i, b[i]["name"], b[i]["rect"])
