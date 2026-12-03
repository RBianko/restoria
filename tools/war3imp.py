"""Read and extend war3map.imp, the list of imported files World Editor keeps in the map.

usage:
  python3 -I tools/war3imp.py list <war3map.imp>
  python3 -I tools/war3imp.py add <war3map.imp> <path> [<path> ...]   e.g. war3mapImported\\CastBar.mdx

Format 1: uint32 version, uint32 count, then per entry one flag byte and a NUL-terminated path.
Flag 8 (or 5) is a path under war3mapImported\\ (the prefix may be written or left out), 13 (or 10) a custom path.
"""
import struct
import sys

STANDARD = 8
CUSTOM = 13


def parse(data):
    version, count = struct.unpack_from("<2I", data, 0)
    if version != 1:
        raise ValueError(f"war3map.imp version {version}, expected 1")
    entries, pos = [], 8
    for _ in range(count):
        end = data.index(b"\0", pos + 1)
        entries.append((data[pos], data[pos + 1:end].decode("utf-8")))
        pos = end + 1
    if pos != len(data):
        raise ValueError("war3map.imp: trailing bytes after the entries")
    return version, entries


def write(version, entries):
    out = bytearray(struct.pack("<2I", version, len(entries)))
    for flag, path in entries:
        out.append(flag)
        out += path.encode("utf-8") + b"\0"
    return bytes(out)


def resolved(flag, path):
    lower = path.lower()
    if flag in (5, STANDARD) and not lower.startswith("war3mapimported\\"):
        lower = "war3mapimported\\" + lower
    return lower


def add(data, paths):
    version, entries = parse(data)
    have = {resolved(f, p) for f, p in entries}
    for path in paths:
        path = path.replace("/", "\\")
        flag = STANDARD if path.lower().startswith("war3mapimported\\") else CUSTOM
        if resolved(flag, path) not in have:
            entries.append((flag, path))
            have.add(resolved(flag, path))
    return write(version, entries)


def main(argv):
    if len(argv) < 3 or argv[1] not in ("list", "add") or (argv[1] == "add" and len(argv) < 4):
        sys.exit(__doc__)
    with open(argv[2], "rb") as f:
        data = f.read()
    if argv[1] == "list":
        for flag, path in parse(data)[1]:
            print(flag, path)
        return
    new = add(data, argv[3:])
    with open(argv[2], "wb") as f:
        f.write(new)
    print(f"{len(parse(data)[1])} -> {len(parse(new)[1])} entries")


if __name__ == "__main__":
    main(sys.argv)
