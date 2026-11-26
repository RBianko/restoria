import re
import struct
import sys
from pathlib import Path

root = Path(sys.argv[1])
out = root / "source"
mapdir = root / "map"


def read_wct(path):
    b = path.read_bytes()
    p = 0

    def u32():
        nonlocal p
        v = struct.unpack_from("<I", b, p)[0]
        p += 4
        return v

    def sized():
        nonlocal p
        n = u32()
        s = b[p:p + n]
        p += n
        return s.rstrip(b"\0").decode("utf-8", "replace")

    if u32() != 1:
        raise SystemExit("unsupported wct version")
    p = b.index(b"\0", p) + 1
    header = sized()
    texts = [sized() for _ in range(u32())]
    return header, texts


def name_of(text, idx):
    m = re.search(r"^\s*library\s+(\w+)", text, re.M) or re.search(r"function\s+InitTrig_(\w+)", text)
    return m.group(1) if m else f"custom_{idx:03d}"


def safe(name):
    return re.sub(r"[^\w.-]", "_", name)[:80]


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text.replace("\r\n", "\n"), encoding="utf-8")


header, texts = read_wct(mapdir / "war3map.wct")
write(out / "custom" / "000_map_header.j", header)
for i, t in enumerate(texts):
    if t.strip():
        write(out / "custom" / f"{i + 1:03d}_{safe(name_of(t, i + 1))}.j", t)

script = (mapdir / "war3map.j").read_text(encoding="utf-8", errors="replace").replace("\r\n", "\n")
blocks = [(m.group(2), m.group(1)) for m in re.finditer(r"^(function (\w+).*?^endfunction\n)", script, re.M | re.S)]
names = sorted({f[len("InitTrig_"):] for f, _ in blocks if f.startswith("InitTrig_")}, key=len, reverse=True)
groups = {n: [] for n in names}
other = []
for fname, body in blocks:
    rest = fname[len("InitTrig_"):] if fname.startswith("InitTrig_") else fname[len("Trig_"):] if fname.startswith("Trig_") else None
    owner = next((n for n in names if rest is not None and rest.startswith(n)), None)
    (groups[owner] if owner else other).append(body)
for key, parts in groups.items():
    write(out / "triggers" / f"{safe(key)}.j", "\n".join(parts))
write(out / "war3map_other_functions.j", "\n".join(other))

print(f"custom texts: {sum(1 for t in texts if t.strip())}, trigger files: {len(groups)}, other functions: {len(other)}")
