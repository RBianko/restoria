import os
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import mpq  # noqa: E402


class Hashing(unittest.TestCase):
    def test_table_keys_match_stormlib(self):
        self.assertEqual(mpq.hash_string("(hash table)", mpq.HASH_KEY), 0xC3AF3770)
        self.assertEqual(mpq.hash_string("(block table)", mpq.HASH_KEY), 0xEC83B3A3)

    def test_names_ignore_case_and_slash_direction(self):
        for kind in (mpq.HASH_OFFSET, mpq.HASH_A, mpq.HASH_B):
            self.assertEqual(mpq.hash_string("war3mapImported/a.blp", kind),
                             mpq.hash_string("WAR3MAPIMPORTED\\A.BLP", kind))

    def test_encrypt_round_trip(self):
        data = bytes(range(256)) * 3 + b"xy"
        packed = mpq.encrypt(data, 0x12345678)
        self.assertNotEqual(packed[:16], data[:16])
        self.assertEqual(mpq.decrypt(packed, 0x12345678), data)


class PackExtract(unittest.TestCase):
    def test_folder_round_trip(self):
        sector = 512 << mpq.SECTOR_SHIFT
        files = {
            "war3map.lua": b"print('x')\n" * 3000,
            "war3map.w3c": b"",
            "war3mapImported/noise.blp": os.urandom(sector * 2 + 17),
            "textures/exact.blp": b"\x01" * sector,
            "war3map.w3u.bak": b"skipped",
        }
        with tempfile.TemporaryDirectory() as tmp:
            src, out = Path(tmp, "src"), Path(tmp, "out")
            for name, data in files.items():
                Path(src, name).parent.mkdir(parents=True, exist_ok=True)
                Path(src, name).write_bytes(data)
            archive = Path(tmp, "map.w3x")
            mpq.pack(src, archive)
            source, extracted = mpq.extract(archive, out)
            self.assertEqual(sorted(extracted), sorted(mpq.archive_name(n) for n in files if not n.endswith(".bak")))
            for name, data in files.items():
                if name.endswith(".bak"):
                    self.assertFalse(Path(out, name).exists())
                else:
                    self.assertEqual(Path(out, name).read_bytes(), data, name)
            self.assertEqual(source.used_blocks(), len(extracted) + 1)
            self.assertIsNone(source.read("missing.txt"))

    def test_build_is_deterministic(self):
        files = {"b.txt": b"b" * 9000, "a.txt": b"a"}
        self.assertEqual(mpq.build(files), mpq.build(dict(reversed(list(files.items())))))


if __name__ == "__main__":
    unittest.main()
