"""Derive the overhead cast bar model from ProgressCastingBar.mdx (Hive Workshop thread 227064, model by raivor,
idea by dhguardianes; credited in the map's quest log).

usage:
  python3 -I tools/make_bar_model.py <ProgressCastingBar.mdx from Hive> <out.mdx> [--depth]

The original draws its fill (material 0) and its black plate (material 1) on the same priority plane, so the engine
sometimes draws the plate over the fill. The derived model puts the fill on plane 1 and, unless --depth is given,
turns off depth test and depth writes on both layers so the bar is never hidden inside the unit model it hangs over.
Everything else stays byte for byte.
"""
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mdx  # noqa: E402

NO_DEPTH = 0x40 | 0x80


def derive(data, depth=False):
    model = mdx.parse(data)
    if model.get("version") != 800 or len(model["materials"]) != 2:
        raise ValueError("expected the version 800 ProgressCastingBar with two materials")
    out = bytearray(data)
    pos = 4
    while pos < len(out):
        tag, size = out[pos:pos + 4], struct.unpack_from("<I", out, pos + 4)[0]
        if tag == b"MTLS":
            m = pos + 8
            for index in range(2):
                m_size = struct.unpack_from("<I", out, m)[0]
                struct.pack_into("<i", out, m + 4, 1 if index == 0 else 0)
                layer = m + 20
                if not depth:
                    shading = struct.unpack_from("<I", out, layer + 8)[0]
                    struct.pack_into("<I", out, layer + 8, shading | NO_DEPTH)
                m += m_size
        pos += 8 + size
    return bytes(out)


def main(argv):
    args = [a for a in argv[1:] if not a.startswith("--")]
    if len(args) != 2:
        sys.exit(__doc__)
    with open(args[0], "rb") as f:
        data = f.read()
    new = derive(data, depth="--depth" in argv)
    with open(args[1], "wb") as f:
        f.write(new)
    model = mdx.parse(new)
    for i, m in enumerate(model["materials"]):
        print(f"material {i}: priority {m['priority']} shading {m['layers'][0]['shading']:#x}")


if __name__ == "__main__":
    main(sys.argv)
