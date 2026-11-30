import struct
import sys


def parse(path, verbose=False):
    with open(path, "rb") as f:
        d = f.read()
    assert d[:4] == b"W3do"
    version, sub, count = struct.unpack_from("<3I", d, 4)
    new = version >= 13
    p = 16
    out = []
    odd = 0
    for n in range(count):
        start = p
        o = {"type": d[p:p + 4].decode("latin1"), "variation": struct.unpack_from("<I", d, p + 4)[0]}
        o["x"], o["y"], o["z"], o["angle"], o["sx"], o["sy"], o["sz"] = struct.unpack_from("<7f", d, p + 8)
        p += 36
        if new:
            o["skin"] = d[p:p + 4].decode("latin1")
            o["e1"] = struct.unpack_from("<i", d, p + 4)[0]
            p += 8
        o["flags"], o["life"] = d[p], d[p + 1]
        o["table"], sets = struct.unpack_from("<iI", d, p + 2)
        p += 10
        drops = []
        for _ in range(sets):
            k = struct.unpack_from("<I", d, p)[0]
            p += 4
            drops.append(d[p:p + k * 8].hex())
            p += k * 8
        o["drops"] = drops
        if new:
            o["e2"] = struct.unpack_from("<i", d, p)[0]
            p += 4
        o["id"] = struct.unpack_from("<I", d, p)[0]
        p += 4
        if new:
            o["tail"] = d[p:p + 8]
            extra = struct.unpack_from("<I", d, p + 8)[0]
            p += 12
            o["extra"] = d[p:p + extra * 36]
            p += extra * 36
            if o["tail"] != b"\0" * 8 or o["e1"] != -1 or o["e2"] != -1:
                odd += 1
                if verbose and odd <= 12:
                    print("ODD #%d at %x: %s e1=%d e2=%d tail=%s size=%d" % (n, start, o["type"], o["e1"], o["e2"], o["tail"].hex(), p - start))
        out.append(o)
    sv, sc = struct.unpack_from("<2I", d, p)
    special = [(d[p + 8 + i * 16:p + 12 + i * 16].decode("latin1"),) + struct.unpack_from("<3i", d, p + 12 + i * 16) for i in range(sc)]
    p += 8 + sc * 16
    print(path[-40:], "version", version, "count", count, "odd", odd, "special", sc, "end", p, "of", len(d))
    return out, special


if __name__ == "__main__":
    a, sa = parse(sys.argv[1], True)
    b, sb = parse(sys.argv[2], True)
    ia = {o["id"]: o for o in a}
    ib = {o["id"]: o for o in b}
    print("unique ids", len(ia), len(ib), "special equal", sa == sb)
    gone = [ia[i] for i in ia if i not in ib]
    added = [ib[i] for i in ib if i not in ia]
    print("gone", len(gone), "added", len(added))
    for o in gone[:60]:
        print("GONE  id=%d %s (%.0f, %.0f)" % (o["id"], o["type"], o["x"], o["y"]))
    for o in added[:60]:
        print("ADDED id=%d %s var=%d (%.0f, %.0f, %.0f) angle=%.3f scale=%.2f" % (o["id"], o["type"], o["variation"], o["x"], o["y"], o["z"], o["angle"], o["sx"]))
    changed = {}
    shown = 0
    for i in ia:
        if i not in ib:
            continue
        x, y = ia[i], ib[i]
        diffs = []
        for k in ("type", "variation", "x", "y", "z", "angle", "sx", "sy", "sz", "flags", "life", "table", "drops"):
            vx, vy = x[k], y[k]
            if isinstance(vx, float):
                if abs(vx - vy) > 0.01:
                    diffs.append((k, "%.2f -> %.2f" % (vx, vy)))
            elif vx != vy:
                diffs.append((k, "%r -> %r" % (vx, vy)))
        if diffs:
            sig = ",".join(k for k, _ in diffs)
            changed[sig] = changed.get(sig, 0) + 1
            if shown < 25:
                shown += 1
                print("CHANGED id=%d %s (%.0f, %.0f): %s" % (i, x["type"], x["x"], x["y"], "; ".join("%s %s" % d for d in diffs)))
    print("changed by fields:", changed)

