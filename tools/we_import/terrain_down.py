import struct
import sys

import terrain_diff as T

src, ours, dst = sys.argv[1], sys.argv[2], sys.argv[3]
d = open(src, "rb").read()
o = open(ours, "rb").read()
h, ho = T.header(d), T.header(o)
assert h["version"] == 12 and ho["version"] == 11
for k in ("tileset", "custom", "ground", "cliff", "w", "h", "ox", "oy"):
    assert h[k] == ho[k], k
assert len(h["ground"]) <= 16
out = bytearray(o[:ho["data"]])
assert d[8:h["data"]] == o[8:ho["data"]]
n = h["w"] * h["h"]
changed = 0
for i in range(n):
    q = h["data"] + i * 8
    tf = struct.unpack_from("<H", d, q + 4)[0]
    tex, flags = tf & 0x3F, tf >> 6
    assert tex < 16 and flags < 16, (i, tex, flags)
    rec = d[q:q + 4] + bytes([tex | (flags << 4)]) + d[q + 6:q + 8]
    if rec != o[ho["data"] + i * 7:ho["data"] + i * 7 + 7]:
        changed += 1
    out += rec
assert len(out) == len(o)
open(dst, "wb").write(out)
print("written", dst, len(out), "tiles changed vs ours:", changed)
