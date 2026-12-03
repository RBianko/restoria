import argparse
import bz2
import fnmatch
import struct
import sys
import zlib
from pathlib import Path

MASK = 0xFFFFFFFF
HEADER_SIZE = 32
SECTOR_SHIFT = 3
EMPTY = 0xFFFFFFFF
DELETED = 0xFFFFFFFE

F_IMPLODE = 0x100
F_COMPRESS = 0x200
F_ENCRYPTED = 0x10000
F_FIX_KEY = 0x20000
F_SINGLE = 0x1000000
F_CRC = 0x4000000
F_EXISTS = 0x80000000

HASH_OFFSET, HASH_A, HASH_B, HASH_KEY = 0, 1, 2, 3
LISTFILE = "(listfile)"
DEFAULT_EXCLUDES = ("*.bak", ".DS_Store")


def _crypt_table():
    table = [0] * 0x500
    seed = 0x00100001
    for i in range(0x100):
        index = i
        for _ in range(5):
            seed = (seed * 125 + 3) % 0x2AAAAB
            high = (seed & 0xFFFF) << 16
            seed = (seed * 125 + 3) % 0x2AAAAB
            table[index] = high | (seed & 0xFFFF)
            index += 0x100
    return table


CRYPT = _crypt_table()


def archive_name(name):
    return name.replace("/", "\\")


def hash_string(name, kind):
    seed1, seed2 = 0x7FED7FED, 0xEEEEEEEE
    for ch in archive_name(name).encode("utf-8"):
        if 0x61 <= ch <= 0x7A:
            ch -= 0x20
        seed1 = CRYPT[(kind << 8) + ch] ^ ((seed1 + seed2) & MASK)
        seed2 = (ch + seed1 + seed2 + (seed2 << 5) + 3) & MASK
    return seed1


def _next_key(key):
    return (((~key << 0x15) + 0x11111111) | (key >> 0x0B)) & MASK


def decrypt(data, key):
    seed = 0xEEEEEEEE
    words = len(data) // 4
    out = bytearray(len(data))
    for i in range(words):
        seed = (seed + CRYPT[0x400 + (key & 0xFF)]) & MASK
        value = (struct.unpack_from("<I", data, i * 4)[0] ^ (key + seed)) & MASK
        struct.pack_into("<I", out, i * 4, value)
        key = _next_key(key)
        seed = (value + seed + (seed << 5) + 3) & MASK
    out[words * 4:] = data[words * 4:]
    return bytes(out)


def encrypt(data, key):
    seed = 0xEEEEEEEE
    words = len(data) // 4
    out = bytearray(len(data))
    for i in range(words):
        seed = (seed + CRYPT[0x400 + (key & 0xFF)]) & MASK
        value = struct.unpack_from("<I", data, i * 4)[0]
        struct.pack_into("<I", out, i * 4, (value ^ (key + seed)) & MASK)
        key = _next_key(key)
        seed = (value + seed + (seed << 5) + 3) & MASK
    out[words * 4:] = data[words * 4:]
    return bytes(out)


def _decompress(data, size):
    if len(data) >= size:
        return data
    kind, body = data[0], data[1:]
    if kind == 0x02:
        return zlib.decompress(body)
    if kind == 0x10:
        return bz2.decompress(body)
    raise NotImplementedError("compression 0x%02x" % kind)


class Archive:
    def __init__(self, path):
        self.path = Path(path)
        self.raw = self.path.read_bytes()
        self.base = self._find_header()
        (_, _, _, _, shift, hash_pos, block_pos, hash_count, block_count) = struct.unpack_from(
            "<4sIIHHIIII", self.raw, self.base)
        self.sector_size = 512 << shift
        table = decrypt(self.raw[self.base + hash_pos:self.base + hash_pos + hash_count * 16],
                        hash_string("(hash table)", HASH_KEY))
        self.hashes = [struct.unpack_from("<IIHHI", table, i * 16) for i in range(hash_count)]
        table = decrypt(self.raw[self.base + block_pos:self.base + block_pos + block_count * 16],
                        hash_string("(block table)", HASH_KEY))
        self.blocks = [struct.unpack_from("<IIII", table, i * 16) for i in range(block_count)]

    def _find_header(self):
        for offset in range(0, len(self.raw) - HEADER_SIZE, 512):
            if self.raw[offset:offset + 4] == b"MPQ\x1a":
                return offset
        raise ValueError(f"{self.path}: no MPQ header")

    def _block_index(self, name):
        mask = len(self.hashes) - 1
        a, b = hash_string(name, HASH_A), hash_string(name, HASH_B)
        start = i = hash_string(name, HASH_OFFSET) & mask
        while True:
            name1, name2, _, _, block = self.hashes[i]
            if block == EMPTY:
                return None
            if block != DELETED and name1 == a and name2 == b:
                return block
            i = (i + 1) & mask
            if i == start:
                return None

    def used_blocks(self):
        return sum(1 for _, _, _, flags in self.blocks if flags & F_EXISTS)

    def read(self, name):
        index = self._block_index(name)
        if index is None:
            return None
        offset, csize, size, flags = self.blocks[index]
        if not flags & F_EXISTS:
            return None
        if size == 0:
            return b""
        if flags & F_IMPLODE:
            raise NotImplementedError(f"{name}: imploded")
        start = self.base + offset
        data = self.raw[start:start + csize]
        key = None
        if flags & F_ENCRYPTED:
            key = hash_string(archive_name(name).split("\\")[-1], HASH_KEY)
            if flags & F_FIX_KEY:
                key = ((key + offset) ^ size) & MASK
        if flags & F_SINGLE:
            if key is not None:
                data = decrypt(data, key)
            return _decompress(data, size) if flags & F_COMPRESS else data
        sectors = (size + self.sector_size - 1) // self.sector_size
        if not flags & F_COMPRESS:
            out = bytearray()
            for i in range(sectors):
                piece = data[i * self.sector_size:(i + 1) * self.sector_size]
                out += decrypt(piece, (key + i) & MASK) if key is not None else piece
            return bytes(out[:size])
        count = sectors + 1 + (1 if flags & F_CRC else 0)
        table = data[:count * 4]
        if key is not None:
            table = decrypt(table, (key - 1) & MASK)
        offsets = struct.unpack("<%dI" % count, table)
        out = bytearray()
        left = size
        for i in range(sectors):
            piece = data[offsets[i]:offsets[i + 1]]
            if key is not None:
                piece = decrypt(piece, (key + i) & MASK)
            piece = _decompress(piece, min(self.sector_size, left))
            out += piece
            left -= len(piece)
        return bytes(out)

    def listfile(self):
        data = self.read(LISTFILE) or b""
        names = data.decode("utf-8", "replace").replace("\r", "").split("\n")
        return [n for n in names if n and n != LISTFILE]

    def files(self):
        out = {}
        for name in self.listfile():
            data = self.read(name)
            if data is None:
                raise ValueError(f"{self.path}: {name} is listed but not in the archive")
            out[name] = data
        return out


def _pack_file(data, sector_size):
    if not data:
        return b"", F_EXISTS
    sectors = (len(data) + sector_size - 1) // sector_size
    pieces = []
    for i in range(sectors):
        chunk = data[i * sector_size:(i + 1) * sector_size]
        packed = zlib.compress(chunk, 9)
        pieces.append(b"\x02" + packed if len(packed) + 1 < len(chunk) else chunk)
    offsets = [(sectors + 1) * 4]
    for piece in pieces:
        offsets.append(offsets[-1] + len(piece))
    return struct.pack("<%dI" % len(offsets), *offsets) + b"".join(pieces), F_EXISTS | F_COMPRESS


def build(files):
    names = sorted((archive_name(n) for n in files if archive_name(n) != LISTFILE), key=str.lower)
    entries = [(n, files[n] if n in files else files[n.replace("\\", "/")]) for n in names]
    entries.append((LISTFILE, "".join(n + "\r\n" for n in names).encode("utf-8")))
    sector_size = 512 << SECTOR_SHIFT
    body = bytearray()
    blocks = []
    for name, data in entries:
        packed, flags = _pack_file(data, sector_size)
        blocks.append((HEADER_SIZE + len(body), len(packed), len(data), flags))
        body += packed
    hash_count = 16
    while hash_count <= len(entries):
        hash_count *= 2
    slots = [None] * hash_count
    for index, (name, _) in enumerate(entries):
        i = hash_string(name, HASH_OFFSET) & (hash_count - 1)
        while slots[i] is not None:
            i = (i + 1) & (hash_count - 1)
        slots[i] = (hash_string(name, HASH_A), hash_string(name, HASH_B), 0, 0, index)
    empty = (EMPTY, EMPTY, 0xFFFF, 0xFFFF, EMPTY)
    hash_table = b"".join(struct.pack("<IIHHI", *(s or empty)) for s in slots)
    block_table = b"".join(struct.pack("<IIII", *b) for b in blocks)
    hash_pos = HEADER_SIZE + len(body)
    block_pos = hash_pos + len(hash_table)
    total = block_pos + len(block_table)
    header = struct.pack("<4sIIHHIIII", b"MPQ\x1a", HEADER_SIZE, total, 0, SECTOR_SHIFT,
                         hash_pos, block_pos, hash_count, len(blocks))
    return (header + bytes(body) + encrypt(hash_table, hash_string("(hash table)", HASH_KEY))
            + encrypt(block_table, hash_string("(block table)", HASH_KEY)))


def folder_files(folder, excludes=DEFAULT_EXCLUDES):
    folder = Path(folder)
    out = {}
    for path in sorted(folder.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(folder).as_posix()
        if any(fnmatch.fnmatch(path.name, pattern) for pattern in excludes):
            continue
        out[archive_name(rel)] = path.read_bytes()
    return out


def pack(folder, archive, excludes=DEFAULT_EXCLUDES):
    files = folder_files(folder, excludes)
    Path(archive).write_bytes(build(files))
    return files


def extract(archive, folder):
    source = Archive(archive)
    files = source.files()
    folder = Path(folder)
    for name, data in files.items():
        out = folder.joinpath(*name.split("\\"))
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_bytes(data)
    return source, files


def main(argv=None):
    parser = argparse.ArgumentParser(description="Read and write Warcraft III map archives (MPQ v1).")
    sub = parser.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("pack", help="pack a map folder into a .w3x")
    p.add_argument("folder")
    p.add_argument("archive")
    p.add_argument("--exclude", action="append", default=list(DEFAULT_EXCLUDES), help="file name pattern to skip")
    p = sub.add_parser("extract", help="write every listed file of an archive into a folder")
    p.add_argument("archive")
    p.add_argument("folder")
    p = sub.add_parser("list", help="print the listed files with their sizes")
    p.add_argument("archive")
    args = parser.parse_args(argv)
    if args.cmd == "pack":
        files = pack(args.folder, args.archive, args.exclude)
        print(f"packed {len(files)} files into {args.archive} ({Path(args.archive).stat().st_size} bytes)")
    elif args.cmd == "extract":
        source, files = extract(args.archive, args.folder)
        unlisted = source.used_blocks() - len(files) - (1 if source.read(LISTFILE) is not None else 0)
        print(f"extracted {len(files)} files into {args.folder}; blocks not in the listfile: {unlisted}")
    else:
        source = Archive(args.archive)
        for name in source.listfile():
            print(f"{len(source.read(name) or b''):10d}  {name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
