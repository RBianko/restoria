import contextlib
import io
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tests"))
import gen_buffs  # noqa: E402
import gen_item_values  # noqa: E402
import gen_placed  # noqa: E402
import mpq  # noqa: E402
import we_sync  # noqa: E402
from gen_placed_test import pack_regions, pack_units, unit  # noqa: E402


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


class FixtureRepo(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name, "repo")
        self.map = self.root / "map"
        self.map.mkdir(parents=True)
        (self.root / "src" / "generated").mkdir(parents=True)
        (self.root / "autotest").mkdir()
        self.files = {"war3mapUnits.doo": pack_units([unit("hfoo", 0.0, 0.0, 1)]), "war3map.w3r": pack_regions([]),
                      "war3map.imp": imp([(8, "Bag.mdx")]), "war3map.w3c": b"cameras",
                      "war3mapImported/Bag.mdx": b"bag", "war3map.lua": b"-- ours\n"}
        for ext in ("w3h", "w3a", "w3u", "w3t"):
            self.files[f"war3map.{ext}"] = struct.pack("<3i", 2, 0, 0)
        for name, data in self.files.items():
            (self.map / name).parent.mkdir(parents=True, exist_ok=True)
            (self.map / name).write_bytes(data)
        (self.root / "src" / "generated" / "handle_variables.lua").write_text("gg_trg_Foo = nil\n", encoding="utf-8")
        (self.root / "src" / "code.lua").write_text(" ".join(sorted(gen_placed.GONE_UNITS)), encoding="utf-8")
        gen_placed.write(gen_placed.generate(self.map, self.root), self.root)
        gen_buffs.write(gen_buffs.generate(self.map, self.root), self.root)
        gen_placed.write(gen_item_values.generate(self.map), self.root)
        self.git("init", "-q")
        self.git("add", ".")
        self.git("-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "-m", "fixture")

    def tearDown(self):
        self.tmp.cleanup()

    def git(self, *args):
        return subprocess.run(["git", "-C", str(self.root), *args], capture_output=True, check=True).stdout.decode()

    def save(self, files):
        path = Path(self.tmp.name, "save.w3x")
        path.write_bytes(mpq.build({name.replace("/", "\\"): data for name, data in files.items()}))
        return path

    def sync(self, *args):
        out = io.StringIO()
        with contextlib.redirect_stdout(out), self.assertRaises(SystemExit) as e:
            we_sync.main([str(a) for a in args], root=self.root)
        return e.exception.code, out.getvalue()

    def test_plan_removes_what_the_save_lost(self):
        files = dict(self.files)
        del files["war3map.w3c"], files["war3map.lua"]
        files["war3map.w3r"] = pack_regions([("Spawn", (0.0, 0.0, 64.0, 64.0), 0, None)])
        files["war3mapimported/bag.mdx"] = files.pop("war3mapImported/Bag.mdx")
        files["war3map.wts"] = b"STRING 1\n{\nx\n}\n"
        unexpected, added, changed, removed, same = we_sync.plan(files, self.root)
        self.assertEqual(unexpected, [])
        self.assertEqual(added, ["war3map.wts"])
        self.assertEqual(changed, [("war3map.w3r", "war3map.w3r")])
        self.assertEqual(removed, ["war3map.w3c"])
        self.assertIn(("war3mapimported/bag.mdx", "war3mapImported/Bag.mdx"), same)

    def test_refuses_a_dirty_tree(self):
        (self.map / "extra.txt").write_text("x")
        code, _ = self.sync(self.save(self.files), "--dry-run")
        self.assertIn("uncommitted changes", str(code))

    def test_refuses_a_file_world_editor_does_not_write(self):
        files = dict(self.files, **{"notes.txt": b"x", "war3map.w3c": b"changed"})
        code, out = self.sync(self.save(files))
        self.assertEqual(code, 1)
        self.assertIn("notes.txt", out)
        self.assertEqual((self.map / "war3map.w3c").read_bytes(), b"cameras")
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_dry_run_writes_nothing(self):
        files = dict(self.files, **{"war3mapUnits.doo": pack_units([unit("hfoo", 64.0, 0.0, 1)]), "war3map.wts": b"s"})
        del files["war3map.w3c"]
        code, out = self.sync(self.save(files), "--dry-run")
        self.assertEqual(code, 0, out)
        self.assertIn("CHANGED id=1 hfoo", out)
        self.assertIn("would regenerate: src/generated/units.lua", out)
        self.assertEqual(self.git("status", "--porcelain"), "")

    def test_failed_step_prints_the_rollback(self):
        files = dict(self.files, **{"war3map.w3c": b"changed", "war3map.wts": b"s"})
        code, out = self.sync(self.save(files))
        self.assertEqual(code, 1)
        self.assertIn("FAILED", out)
        self.assertIn('to undo the sync:\n  git checkout -- map src/generated\n  rm "map/war3map.wts"', out)
        self.assertEqual((self.map / "war3map.w3c").read_bytes(), b"changed")


if __name__ == "__main__":
    unittest.main()
