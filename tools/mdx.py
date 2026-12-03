"""Minimal MDX (Warcraft III binary model) reader and chunk writer.

usage:
  python3 -I tools/mdx.py <file.mdx>    print version, sequences, textures, materials, geosets, nodes

Reads the chunks a simple model uses (VERS MODL SEQS GLBS TEXS MTLS GEOS GEOA BONE HELP PIVT) and lists the
others by tag; full geoset and material records are decoded for version 800 only.
"""
import struct
import sys

NODE_FLAGS = {8: "billboarded", 256: "bone"}


def cstr(raw):
    return raw.split(b"\0", 1)[0].decode("latin-1")


def chunks(data):
    if data[:4] != b"MDLX":
        raise ValueError("not an MDX file")
    pos = 4
    while pos < len(data):
        tag, size = data[pos:pos + 4].decode("latin-1"), struct.unpack_from("<I", data, pos + 4)[0]
        yield tag, data[pos + 8:pos + 8 + size]
        pos += 8 + size
    if pos != len(data):
        raise ValueError("chunk runs past the end of the file")


def read_tracks(body, pos, end, size_of):
    tracks = {}
    while pos < end:
        tag = body[pos:pos + 4].decode("latin-1")
        count, interp, global_id = struct.unpack_from("<IIi", body, pos + 4)
        pos += 16
        keys = []
        value_size = size_of(tag)
        for _ in range(count):
            frame = struct.unpack_from("<i", body, pos)[0]
            value = struct.unpack_from(f"<{value_size // 4}f", body, pos + 4)
            pos += 4 + value_size * (3 if interp > 1 else 1)
            keys.append((frame, value))
        tracks[tag] = {"interp": interp, "global": global_id, "keys": keys}
    return tracks


def node_track_size(tag):
    return 16 if tag == "KGRT" else 12


def read_node(body, pos):
    size = struct.unpack_from("<I", body, pos)[0]
    name = cstr(body[pos + 4:pos + 84])
    object_id, parent, flags = struct.unpack_from("<IiI", body, pos + 84)
    tracks = read_tracks(body, pos + 96, pos + size, node_track_size)
    return {"name": name, "id": object_id, "parent": parent, "flags": flags, "tracks": tracks}, pos + size


def read_geoset_800(g):
    out, pos = {}, 0

    def block(tag, fmt):
        nonlocal pos
        if g[pos:pos + 4].decode("latin-1") != tag:
            raise ValueError(f"geoset: expected {tag} at {pos}")
        count = struct.unpack_from("<I", g, pos + 4)[0]
        pos += 8
        item = struct.calcsize("<" + fmt)
        values = [struct.unpack_from("<" + fmt, g, pos + i * item) for i in range(count)]
        pos += count * item
        return values

    out["vertices"] = block("VRTX", "3f")
    out["normals"] = block("NRMS", "3f")
    out["face_types"] = [v[0] for v in block("PTYP", "I")]
    out["face_counts"] = [v[0] for v in block("PCNT", "I")]
    out["faces"] = [v[0] for v in block("PVTX", "H")]
    out["groups"] = [v[0] for v in block("GNDX", "B")]
    out["matrix_sizes"] = [v[0] for v in block("MTGC", "I")]
    out["matrices"] = [v[0] for v in block("MATS", "I")]
    out["material"], out["selection_group"], out["selection_flags"] = struct.unpack_from("<3I", g, pos)
    pos += 12 + 28
    extents = struct.unpack_from("<I", g, pos)[0]
    pos += 4 + 28 * extents
    if g[pos:pos + 4] != b"UVAS":
        raise ValueError("geoset: expected UVAS")
    sets = struct.unpack_from("<I", g, pos + 4)[0]
    pos += 8
    out["uvs"] = []
    for _ in range(sets):
        if g[pos:pos + 4] != b"UVBS":
            raise ValueError("geoset: expected UVBS")
        count = struct.unpack_from("<I", g, pos + 4)[0]
        out["uvs"].append([struct.unpack_from("<2f", g, pos + 8 + i * 8) for i in range(count)])
        pos += 8 + count * 8
    if pos != len(g):
        raise ValueError("geoset: trailing bytes")
    return out


def read_material_800(m):
    priority, flags = struct.unpack_from("<iI", m, 0)
    if m[8:12] != b"LAYS":
        raise ValueError("material: expected LAYS")
    count = struct.unpack_from("<I", m, 12)[0]
    pos, layers = 16, []
    for _ in range(count):
        size, mode, shading, texture, tex_anim, coord, alpha = struct.unpack_from("<6If", m, pos)
        tracks = read_tracks(m, pos + 28, pos + size, lambda tag: 4)
        layers.append({"filter": mode, "shading": shading, "texture": texture, "alpha": alpha, "tracks": tracks})
        pos += size
    return {"priority": priority, "flags": flags, "layers": layers}


def parse(data):
    model = {"chunks": [], "sequences": [], "textures": [], "materials": [], "geosets": [], "geoset_anims": [],
             "nodes": [], "pivots": [], "globals": []}
    for tag, body in chunks(data):
        model["chunks"].append(tag)
        if tag == "VERS":
            model["version"] = struct.unpack_from("<I", body)[0]
        elif tag == "MODL":
            model["name"] = cstr(body[:80])
            model["extent"] = struct.unpack_from("<7f", body, 340)
        elif tag == "SEQS":
            for pos in range(0, len(body), 132):
                start, end, speed, flags = struct.unpack_from("<IIfI", body, pos + 80)
                model["sequences"].append({"name": cstr(body[pos:pos + 80]), "start": start, "end": end,
                                           "looping": flags == 0})
        elif tag == "GLBS":
            model["globals"] = list(struct.unpack_from(f"<{len(body) // 4}I", body))
        elif tag == "TEXS":
            for pos in range(0, len(body), 268):
                rid, = struct.unpack_from("<I", body, pos)
                model["textures"].append({"replaceable": rid, "path": cstr(body[pos + 4:pos + 264]),
                                          "flags": struct.unpack_from("<I", body, pos + 264)[0]})
        elif tag == "MTLS" and model.get("version") == 800:
            pos = 0
            while pos < len(body):
                size = struct.unpack_from("<I", body, pos)[0]
                model["materials"].append(read_material_800(body[pos + 4:pos + size]))
                pos += size
        elif tag == "GEOS" and model.get("version") == 800:
            pos = 0
            while pos < len(body):
                size = struct.unpack_from("<I", body, pos)[0]
                model["geosets"].append(read_geoset_800(body[pos + 4:pos + size]))
                pos += size
        elif tag == "GEOA":
            pos = 0
            while pos < len(body):
                size, alpha, flags, r, g, b, geoset = struct.unpack_from("<IfI3fI", body, pos)
                tracks = read_tracks(body, pos + 28, pos + size, lambda t: 12 if t == "KGAC" else 4)
                model["geoset_anims"].append({"alpha": alpha, "flags": flags, "color": (r, g, b), "geoset": geoset,
                                              "tracks": tracks})
                pos += size
        elif tag in ("BONE", "HELP"):
            pos = 0
            while pos < len(body):
                node, pos = read_node(body, pos)
                node["kind"] = tag
                if tag == "BONE":
                    node["geoset"], node["geoset_anim"] = struct.unpack_from("<ii", body, pos)
                    pos += 8
                model["nodes"].append(node)
        elif tag == "PIVT":
            model["pivots"] = [struct.unpack_from("<3f", body, p) for p in range(0, len(body), 12)]
    return model


def main(argv):
    if len(argv) != 2:
        sys.exit(__doc__)
    with open(argv[1], "rb") as f:
        model = parse(f.read())
    print("version", model.get("version"), "name", model.get("name"), "extent", model.get("extent"))
    print("chunks", " ".join(model["chunks"]))
    for s in model["sequences"]:
        print("sequence", s)
    for t in model["textures"]:
        print("texture", t)
    for m in model["materials"]:
        print("material", m)
    for g in model["geosets"]:
        xs = [v[i] for v in g["vertices"] for i in range(3)]
        print("geoset", len(g["vertices"]), "vertices, material", g["material"],
              "bounds", [(min(v[i] for v in g["vertices"]), max(v[i] for v in g["vertices"])) for i in range(3)] if xs else None)
    for a in model["geoset_anims"]:
        print("geoset anim", a)
    for n in model["nodes"]:
        print("node", n["kind"], n["id"], n["name"], "parent", n["parent"],
              [name for bit, name in NODE_FLAGS.items() if n["flags"] & bit], n["tracks"])
    print("pivots", model["pivots"])


if __name__ == "__main__":
    main(sys.argv)
