import contextlib
import io
import os
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

MAP = ROOT / "map"


def run(*argv):
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = objedit.main([str(a) for a in argv])
    return code, out.getvalue(), err.getvalue()


def change_lines(text):
    return [l for l in text.splitlines() if not l.startswith(("(preview", "written", "note:"))]


class RoundTrip(unittest.TestCase):
    def test_all_object_files_round_trip_byte_exact(self):
        for ext in objedit.OBJECT_EXTS:
            with self.subTest(ext=ext):
                data = (MAP / f"war3map.{ext}").read_bytes()
                self.assertEqual(objedit.serialize(objedit.parse(data, ext)), data)

    def test_wts_spans_cover_every_string_block(self):
        data = (MAP / "war3map.wts").read_bytes()
        self.assertEqual(len(objedit.parse_wts(data)), data.count(b"STRING "))


class Edits(unittest.TestCase):
    def setUp(self):
        self.dir = Path(tempfile.mkdtemp(prefix="objedit_test_"))
        for name in [f"war3map.{e}" for e in objedit.OBJECT_EXTS] + ["war3map.wts"]:
            shutil.copy(MAP / name, self.dir / name)

    def tearDown(self):
        shutil.rmtree(self.dir)

    def edit(self, *argv):
        code, out, err = run(*argv, "--write")
        self.assertEqual(code, 0, err)
        return change_lines(out)

    def typed_diff(self, name):
        ext = name.rsplit(".", 1)[-1]
        old = objedit.typed(objedit.parse((MAP / name).read_bytes(), ext))
        new = objedit.typed(objedit.parse((self.dir / name).read_bytes(), ext))
        return objedit.diff_typed(old, new)

    def test_set_existing_keeps_type_and_data(self):
        f = self.dir / "war3map.w3a"
        self.edit("set", f, "A01K", "Udc1", 2, "210")
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         ["custom:A01K<-ACdc Udc1 lvl=2 data=1 set=0: unreal=200.0 -> unreal=210.0"])

    def test_set_new_field_needs_type(self):
        f = self.dir / "war3map.w3a"
        code, _, err = run("set", f, "A01K", "aret", 0, "x", "--write")
        self.assertEqual(code, 2)
        self.assertIn("--type", err)
        self.assertEqual((MAP / "war3map.w3a").read_bytes(), f.read_bytes())
        self.edit("set", f, "A01K", "aret", 0, "Learn", "--type", "string")
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         ["custom:A01K<-ACdc aret lvl=0 data=0 set=0: (absent) -> string='Learn'"])

    def test_type_mismatch_is_refused(self):
        code, _, err = run("set", self.dir / "war3map.w3a", "A01K", "Udc1", 2, "5", "--type", "int", "--write")
        self.assertEqual(code, 2)
        self.assertEqual(self.typed_diff("war3map.w3a"), [])

    def test_new_level_copies_data_pointer(self):
        self.edit("set", self.dir / "war3map.w3a", "A01K", "Udc1", 4, "300", "--type", "unreal")
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         ["custom:A01K<-ACdc Udc1 lvl=4 data=1 set=0: (absent) -> unreal=300.0"])

    def test_preview_does_not_write(self):
        f = self.dir / "war3map.w3u"
        before = f.read_bytes()
        code, out, _ = run("delete-object", f, objedit.parse(before, "w3u").tables["custom"][0].user_id)
        self.assertEqual(code, 0)
        self.assertIn("(preview", out)
        self.assertEqual(f.read_bytes(), before)

    def test_delete_field_one_level(self):
        self.edit("delete-field", self.dir / "war3map.w3a", "A01K", "acdn", 2)
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         ["custom:A01K<-ACdc acdn lvl=2 data=0 set=0: unreal=12.0 -> (absent)"])

    def test_delete_object(self):
        self.edit("delete-object", self.dir / "war3map.w3a", "A01K")
        self.assertEqual(self.typed_diff("war3map.w3a"), ["- object custom:A01K<-ACdc (39 mods)"])

    def test_wts_edit_changes_one_string_only(self):
        wts = self.dir / "war3map.wts"
        old = wts.read_bytes()
        n = objedit.trigstr_id(next(m.value for m in objedit.find_object(
            objedit.parse((MAP / "war3map.w3t").read_bytes(), "w3t"), "I000").sets[0][1]
            if m.fid == b"unam"))
        self.edit("set", self.dir / "war3map.w3t", "I000", "unam", 0, "Renamed\nsecond line", "--wts")
        self.assertEqual(self.typed_diff("war3map.w3t"), [])
        before, after = objedit.wts_texts(old), objedit.wts_texts(wts.read_bytes())
        self.assertEqual(after[n], "Renamed\r\nsecond line")
        del before[n], after[n]
        self.assertEqual(before, after)
        start, end = objedit.parse_wts(old)[n]
        new = wts.read_bytes()
        self.assertEqual(new[:start], old[:start])
        self.assertEqual(new[-(len(old) - end):], old[end:])


if __name__ == "__main__":
    unittest.main(verbosity=1)
