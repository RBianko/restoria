import struct
import sys

ours, theirs, dst = sys.argv[1], sys.argv[2], sys.argv[3]
x0, x1, y0, y1 = [float(v) for v in sys.argv[4:8]]
a = bytearray(open(ours, "rb").read())
b = open(theirs, "rb").read()
assert a[:16] == b[:16] and len(a) == len(b)
w, h = struct.unpack_from("<2I", a, 8)
ox = oy = -(w * 32) / 2
inside = outside = 0
spots = {}
for i in range(w * h):
    if a[16 + i] == b[16 + i]:
        continue
    wx, wy = ox + (i % w) * 32, oy + (i // w) * 32
    if x0 <= wx <= x1 and y0 <= wy <= y1:
        inside += 1
        a[16 + i] = b[16 + i]
    else:
        outside += 1
        key = (round(wx / 256) * 256, round(wy / 256) * 256)
        spots[key] = spots.get(key, 0) + 1
open(dst, "wb").write(a)
print("size", w, h, "origin", ox, oy, "taken inside:", inside, "left outside:", outside)
for k in sorted(spots):
    print("  outside near", k, spots[k])
