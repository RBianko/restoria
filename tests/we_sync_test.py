import struct
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import mpq  # noqa: E402
import we_sync  # noqa: E402


def imp(entries):
    return struct.pack("<2I", 1, len(entries)) + b"".join(bytes([f]) + p.encode() + b"\0" for f, p in entries)


class Helpers(unittest.TestCase):
    def test_imported_paths(self):
        paths = we_sync.imported_paths(imp([(8, "Bag.mdx"), (8, "war3mapImported\\Old.MDX"), (13, "Textures\\a.blp")]))
        self.assertEqual(paths, {"war3mapimported/bag.mdx", "war3mapimported/old.mdx", "textures/a.blp"})

    def test_safe_names(self):
        for name in ("war3map.w3e", "war3mapImported\\x.mdx", "Textures/a b.blp"):
            self.assertTrue(we_sync.safe_name(name), name)
        for name in ("..\\x", "a\\..\\..\\b", "/etc/x", "C:\\x", "a\\\\b", ""):
            self.assertFalse(we_sync.safe_name(name), name)

    def test_read_save_rejects_escaping_names(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp, "bad.w3x")
            path.write_bytes(mpq.build({"war3map.w3e": b"x", "..\\evil.txt": b"y"}))
            with self.assertRaises(we_sync.SyncError):
                we_sync.read_save(path)

    def test_refuses_the_originals(self):
        with self.assertRaises(SystemExit) as e:
            we_sync.main(["Restoria_Orpg_v0.9_alfa_test.w3x", "--dry-run"])
        self.assertIn("originals", str(e.exception.code))


if __name__ == "__main__":
    unittest.main()
