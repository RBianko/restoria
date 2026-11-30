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
                         ["custom:A01K<-ACdc Udc1 lvl=2 data=1 set=0: unreal=0.0 -> unreal=210.0"])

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
        self.edit("set", self.dir / "war3map.w3a", "A01K", "Udc1", 6, "400", "--type", "unreal")
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         ["custom:A01K<-ACdc Udc1 lvl=6 data=1 set=0: (absent) -> unreal=400.0"])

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
        self.assertEqual(self.typed_diff("war3map.w3a"), ["- object custom:A01K<-ACdc (53 mods)"])

    def test_copy_object_restores_a_deleted_record(self):
        f = self.dir / "war3map.w3a"
        original = f.read_bytes()
        ref = self.dir / "ref.w3a"
        ref.write_bytes(original)
        self.edit("delete-object", f, "A01K")
        code, _, err = run("copy-object", f, "A01X", "--ref", ref, "--write")
        self.assertEqual(code, 2)
        self.assertIn("not found", err)
        self.edit("copy-object", f, "A01K", "--ref", ref)
        self.assertIn(self.typed_diff("war3map.w3a"), ([], ["object order changed"]))
        mods = dict(objedit.typed(objedit.parse(f.read_bytes(), "w3a")))["custom:A01K<-ACdc"]
        self.assertEqual(mods, dict(objedit.typed(objedit.parse(original, "w3a")))["custom:A01K<-ACdc"])
        code, _, err = run("copy-object", f, "A01K", "--ref", ref, "--write")
        self.assertEqual(code, 2)
        self.assertIn("already exists", err)

    def test_new_object_empty_or_like(self):
        f = self.dir / "war3map.w3a"
        self.edit("new", f, "Az91", "AEev")
        self.edit("new", f, "Az92", "ACdc", "--like", "A01K")
        diff = self.typed_diff("war3map.w3a")
        self.assertEqual(diff, ["+ object custom:Az91<-AEev (0 mods)", "+ object custom:Az92<-ACdc (53 mods)"])
        objs = dict(objedit.typed(objedit.parse(f.read_bytes(), "w3a")))
        self.assertEqual(objs["custom:Az92<-ACdc"], objs["custom:A01K<-ACdc"])
        code, _, err = run("new", f, "A01K", "ACdc", "--write")
        self.assertEqual(code, 2)
        self.assertIn("already exists", err)

    def test_apply_runs_ops_in_one_write(self):
        f = self.dir / "war3map.w3a"
        ops = self.dir / "ops.json"
        ops.write_text('[{"op": "new", "obj": "Az93", "base": "AEev"},'
                       ' {"op": "set", "obj": "Az93", "field": "Eev1", "level": 1, "type": "unreal", "value": 0, "data": 1},'
                       ' {"op": "set", "obj": "Az93", "field": "Eev1", "level": 2, "type": "unreal", "value": 0},'
                       ' {"op": "set", "obj": "A01K", "field": "Udc1", "level": 2, "value": 210}]', encoding="utf-8")
        self.edit("apply", f, ops)
        self.assertEqual(self.typed_diff("war3map.w3a"), [
            "custom:A01K<-ACdc Udc1 lvl=2 data=1 set=0: unreal=0.0 -> unreal=210.0",
            "+ object custom:Az93<-AEev (2 mods)",
        ])
        ops.write_text('[{"op": "set", "obj": "Az99", "field": "Eev1", "level": 1, "value": 0}]', encoding="utf-8")
        before = f.read_bytes()
        code, _, err = run("apply", f, ops, "--write")
        self.assertEqual(code, 2)
        self.assertIn("not found", err)
        self.assertEqual(f.read_bytes(), before)

    def test_rebase_changes_only_the_base(self):
        f = self.dir / "war3map.w3a"
        original = dict(objedit.typed(objedit.parse(f.read_bytes(), "w3a")))["custom:A01K<-ACdc"]
        self.edit("rebase", f, "A01K", "AEsh")
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         ["- object custom:A01K<-ACdc (53 mods)", "+ object custom:A01K<-AEsh (53 mods)"])
        self.assertEqual(dict(objedit.typed(objedit.parse(f.read_bytes(), "w3a")))["custom:A01K<-AEsh"], original)
        code, _, err = run("rebase", f, "A01K", "AEsh", "--write")
        self.assertEqual(code, 2)
        self.assertIn("already has base", err)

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


FIXTURES = ROOT / "tests" / "fixtures"


def forge_mangle(f):
    """Mimic wc3-forge's first save: guessed numeric types and reversed field order."""
    for o in f.objects():
        for _flag, mods in o.sets:
            for m in mods:
                if m.type == 2:
                    v = objedit.decode_value(2, m.raw)
                    m.type, m.raw = (0, objedit.struct.pack("<i", int(v))) if v == int(v) else (1, m.raw)
                elif m.type == 3 and objedit.parse_number(m.value) is not None:
                    n = objedit.parse_number(m.value)
                    m.type, m.raw = (0, objedit.struct.pack("<i", n)) if isinstance(n, int) else (1, objedit.f32(n))
            mods.reverse()


class Repair(unittest.TestCase):
    def setUp(self):
        self.dir = Path(tempfile.mkdtemp(prefix="objedit_repair_"))

    def tearDown(self):
        shutil.rmtree(self.dir)

    def repair(self, path, ref):
        code, out, err = run("repair", path, "--ref", ref, "--write")
        self.assertEqual(code, 0, err)
        return out

    def test_forge_save_repairs_to_the_two_tooltip_edits(self):
        f = self.dir / "war3map.w3a"
        shutil.copy(FIXTURES / "forge_save2.w3a", f)
        base = FIXTURES / "forge_base.w3a"
        out = self.repair(f, base)
        self.assertIn("kept changes 2,", out)
        diff = objedit.diff_typed(objedit.typed(objedit.parse(base.read_bytes(), "w3a")),
                                  objedit.typed(objedit.parse(f.read_bytes(), "w3a")))
        self.assertEqual(len(diff), 2)
        self.assertTrue(diff[0].startswith("custom:A01K<-ACdc atp1 lvl=1") and diff[0].endswith("[t1]'"))
        self.assertTrue(diff[1].startswith("custom:A01L<-ACac atp1 lvl=1") and diff[1].endswith("[t2]'"))
        expected = self.dir / "expected.w3a"
        shutil.copy(base, expected)
        for obj, text in (("A01K", "Deception of Death [|cffffcc00Level 1 of 3|r] (|cffffcc00E|r) [t1]"),
                          ("A01L", "Archery [|cffffcc00Level 1 of 4|r] [t2]")):
            self.assertEqual(run("set", expected, obj, "atp1", 1, text, "--write")[0], 0)
        self.assertEqual(f.read_bytes(), expected.read_bytes())
        before = f.read_bytes()
        self.assertIn("no change", self.repair(f, base))
        self.assertEqual(f.read_bytes(), before)

    def test_all_kinds_restore_byte_exact(self):
        for ext in objedit.OBJECT_EXTS:
            with self.subTest(ext=ext):
                data = (MAP / f"war3map.{ext}").read_bytes()
                f = objedit.parse(data, ext)
                forge_mangle(f)
                path = self.dir / f"war3map.{ext}"
                path.write_bytes(objedit.serialize(f))
                self.repair(path, MAP / f"war3map.{ext}")
                self.assertEqual(path.read_bytes(), data)

    def test_changed_values_keep_reference_type(self):
        data = (MAP / "war3map.w3a").read_bytes()
        f = objedit.parse(data, "w3a")
        o = objedit.find_object(f, "A01K")
        m = objedit.find_mods(f, o, "Udc1", 2)[0][2]
        m.type, m.raw = 0, objedit.struct.pack("<i", 210)
        path = self.dir / "war3map.w3a"
        path.write_bytes(objedit.serialize(f))
        self.repair(path, MAP / "war3map.w3a")
        self.assertEqual(objedit.diff_typed(objedit.typed(objedit.parse(data, "w3a")),
                                            objedit.typed(objedit.parse(path.read_bytes(), "w3a"))),
                         ["custom:A01K<-ACdc Udc1 lvl=2 data=1 set=0: unreal=0.0 -> unreal=210.0"])

    def test_new_object_fields_take_table_types(self):
        data = (MAP / "war3map.w3a").read_bytes()
        f = objedit.parse(data, "w3a")
        src = objedit.find_object(f, "A01K")
        new = objedit.copy.deepcopy(src)
        new.nid = b"Zq00"
        f.tables["custom"].append(new)
        forge_mangle(f)
        new.sets[0][1].append(objedit.Mod(b"zzzz", 0, 0, 0, objedit.struct.pack("<i", 7), objedit.ZERO_ID))
        path = self.dir / "war3map.w3a"
        path.write_bytes(objedit.serialize(f))
        out = self.repair(path, MAP / "war3map.w3a")
        self.assertIn("unknown fields 1", out)
        self.assertIn("unknown field type, left as int: custom:Zq00<-ACdc zzzz", out)
        got = objedit.parse(path.read_bytes(), "w3a")
        self.assertEqual(objedit.serialize(objedit.parse(data, "w3a")),
                         objedit.serialize(objedit.ObjFile(got.ver, "w3a", {
                             "orig": got.tables["orig"], "custom": got.tables["custom"][:-1]})))
        table = objedit.type_table(objedit.parse(data, "w3a"))
        added = objedit.find_object(got, "Zq00")
        for m in added.sets[0][1]:
            if m.fid != b"zzzz":
                self.assertEqual(m.type, table[m.fid], objedit.show_id(m.fid))

    def test_unrepresentable_change_is_an_error(self):
        data = (MAP / "war3map.w3a").read_bytes()
        f = objedit.parse(data, "w3a")
        o = objedit.find_object(f, "A01K")
        m = objedit.find_mods(f, o, "acdn", 2)[0][2]
        m.type, m.raw = 3, b"fast"
        path = self.dir / "war3map.w3a"
        path.write_bytes(objedit.serialize(f))
        code, _, err = run("repair", path, "--ref", MAP / "war3map.w3a", "--write")
        self.assertEqual(code, 2)
        self.assertIn("acdn", err)


if __name__ == "__main__":
    unittest.main(verbosity=1)
