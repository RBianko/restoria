import bz2
import os
import struct
import sys
import zlib

import mpyq

F_IMPLODE, F_COMPRESS, F_ENCRYPTED, F_FIX_KEY = 0x100, 0x200, 0x10000, 0x20000
F_SINGLE, F_CRC, F_EXISTS = 0x1000000, 0x4000000, 0x80000000


def decrypt(table, data, key):
    seed = 0xEEEEEEEE
    words = len(data) // 4
    out = bytearray()
    for i in range(words):
        seed = (seed + table[0x400 + (key & 0xFF)]) & 0xFFFFFFFF
        value = struct.unpack_from("<I", data, i * 4)[0]
        value = (value ^ (key + seed)) & 0xFFFFFFFF
        key = ((~key << 0x15) + 0x11111111 | key >> 0x0B) & 0xFFFFFFFF
        seed = (value + seed + (seed << 5) + 3) & 0xFFFFFFFF
        out += struct.pack("<I", value)
    out += data[words * 4:]
    return bytes(out)


def unpack(data, size):
    if len(data) >= size:
        return data
    kind = data[0]
    body = data[1:]
    if kind == 0x02:
        return zlib.decompress(body, 15)
    if kind == 0x10:
        return bz2.decompress(body)
    raise NotImplementedError("compression 0x%02x" % kind)


def read(archive, raw, name):
    entry = archive.get_hash_table_entry(name)
    if entry is None:
        return None
    block = archive.block_table[entry.block_table_index]
    if not block.flags & F_EXISTS:
        return None
    if block.archived_size == 0:
        return b""
    if block.flags & F_IMPLODE:
        raise NotImplementedError("imploded")
    start = archive.header["offset"] + block.offset
    data = raw[start:start + block.archived_size]
    key = None
    if block.flags & F_ENCRYPTED:
        key = archive._hash(name.replace("/", "\\").split("\\")[-1], "TABLE")
        if block.flags & F_FIX_KEY:
            key = ((key + block.offset) ^ block.size) & 0xFFFFFFFF
    if block.flags & F_SINGLE:
        if key is not None:
            data = decrypt(archive.encryption_table, data, key)
        if block.flags & F_COMPRESS and block.size > block.archived_size:
            data = unpack(data, block.size)
        return data
    sector_size = 512 << archive.header["sector_size_shift"]
    sectors = (block.size + sector_size - 1) // sector_size
    if not block.flags & F_COMPRESS:
        out = bytearray()
        for i in range(sectors):
            piece = data[i * sector_size:(i + 1) * sector_size]
            if key is not None:
                piece = decrypt(archive.encryption_table, piece, (key + i) & 0xFFFFFFFF)
            out += piece
        return bytes(out[:block.size])
    count = sectors + 1 + (1 if block.flags & F_CRC else 0)
    table = data[:count * 4]
    if key is not None:
        table = decrypt(archive.encryption_table, table, (key - 1) & 0xFFFFFFFF)
    offsets = struct.unpack("<%dI" % count, table)
    out = bytearray()
    left = block.size
    for i in range(sectors):
        piece = data[offsets[i]:offsets[i + 1]]
        if key is not None:
            piece = decrypt(archive.encryption_table, piece, (key + i) & 0xFFFFFFFF)
        want = min(sector_size, left)
        piece = unpack(piece, want)
        out += piece
        left -= len(piece)
    return bytes(out)


src, dst = sys.argv[1], sys.argv[2]
extra = sys.argv[3:]
archive = mpyq.MPQArchive(src, listfile=False)
with open(src, "rb") as f:
    raw = f.read()
listing = read(archive, raw, "(listfile)")
names = [n for n in listing.decode("utf-8", "replace").replace("\r", "").split("\n") if n]
for name in extra:
    if name not in names:
        names.append(name)
used = sum(1 for b in archive.block_table if b.flags & F_EXISTS)
print("blocks in use:", used, "listfile entries:", len(names))
ok, failed = 0, []
for name in names:
    try:
        data = read(archive, raw, name)
    except Exception as e:
        failed.append((name, repr(e)))
        continue
    if data is None:
        failed.append((name, "not in archive"))
        continue
    out = os.path.join(dst, name.replace("\\", os.sep))
    os.makedirs(os.path.dirname(out) or dst, exist_ok=True)
    with open(out, "wb") as f:
        f.write(data)
    ok += 1
print("extracted:", ok, "failed:", len(failed))
for item in failed[:20]:
    print("FAILED", item)
