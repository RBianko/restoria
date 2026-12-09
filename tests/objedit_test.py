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
A01K_MODS = len(dict(objedit.typed(objedit.load(str(MAP / "war3map.w3a"))[1]))["custom:A01K<-ACdc"])


def run(*argv):
    out, err = io.StringIO(), io.StringIO()
    with contextlib.redirect_stdout(out), contextlib.redirect_stderr(err):
        code = objedit.main([str(a) for a in argv])
    return code, out.getvalue(), err.getvalue()


def change_lines(text):
    return [l for l in text.splitlines() if not l.startswith(("(preview", "written", "note:"))]


def merged(path):
    return objedit.load(str(path))[1]


def fields_in(path, ext, obj):
    f = objedit.parse(Path(path).read_bytes(), ext)
    return {objedit.show_id(m.fid) for _, ms in objedit.find_object(f, obj).sets for m in ms}


class RoundTrip(unittest.TestCase):
    def test_all_object_files_round_trip_byte_exact(self):
        for ext in objedit.OBJECT_EXTS:
            for name in (f"war3map.{ext}", f"war3mapSkin.{ext}"):
                with self.subTest(name=name):
                    data = (MAP / name).read_bytes()
                    self.assertEqual(objedit.serialize(objedit.parse(data, ext)), data)

    def test_pairs_split_back_byte_exact(self):
        for ext in objedit.OBJECT_EXTS:
            with self.subTest(ext=ext):
                data, f = objedit.load(str(MAP / f"war3map.{ext}"))
                self.assertTrue(f.skin)
                self.assertEqual(objedit.encode(f), data)

    def test_wts_spans_cover_every_string_block(self):
        data = (MAP / "war3map.wts").read_bytes()
        self.assertEqual(len(objedit.parse_wts(data)), data.count(b"STRING "))


class Edits(unittest.TestCase):
    def setUp(self):
        self.dir = Path(tempfile.mkdtemp(prefix="objedit_test_"))
        for name in [f"war3map{s}.{e}" for e in objedit.OBJECT_EXTS for s in ("", "Skin")] + ["war3map.wts"]:
            shutil.copy(MAP / name, self.dir / name)

    def tearDown(self):
        shutil.rmtree(self.dir)

    def edit(self, *argv):
        code, out, err = run(*argv, "--write")
        self.assertEqual(code, 0, err)
        return change_lines(out)

    def typed_diff(self, name):
        ext = name.rsplit(".", 1)[-1]
        old = objedit.canon(objedit.typed(merged(MAP / name)), ext)
        new = objedit.canon(objedit.typed(merged(self.dir / name)), ext)
        return objedit.diff_typed(old, new)

    def unchanged(self, name):
        return (self.dir / name).read_bytes() == (MAP / name).read_bytes()

    def test_set_existing_keeps_type_and_data(self):
        f = self.dir / "war3map.w3a"
        self.edit("set", f, "A01K", "Udc1", 1, "210")
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         ["custom:A01K<-ACdc Udc1 lvl=1 data=1 set=0: unreal=0.0 -> unreal=210.0"])

    def test_set_new_field_needs_type(self):
        f = self.dir / "war3map.w3a"
        code, _, err = run("set", f, "A01K", "aret", 0, "x", "--write")
        self.assertEqual(code, 2)
        self.assertIn("--type", err)
        self.assertEqual((MAP / "war3map.w3a").read_bytes(), f.read_bytes())
        self.edit("set", f, "A01K", "aret", 0, "Learn", "--type", "string")
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         ["custom:A01K<-ACdc aret lvl=0 data=0 set=0: (absent) -> string='Learn'"])
        self.assertTrue(self.unchanged("war3map.w3a"))
        self.assertIn("aret", fields_in(self.dir / "war3mapSkin.w3a", "w3a", "A01K"))

    def test_main_field_goes_to_the_main_file(self):
        self.edit("set", self.dir / "war3map.w3a", "A01K", "Udc1", 1, "210")
        self.assertTrue(self.unchanged("war3mapSkin.w3a"))
        self.assertFalse(self.unchanged("war3map.w3a"))

    def test_type_mismatch_is_refused(self):
        code, _, err = run("set", self.dir / "war3map.w3a", "A01K", "Udc1", 1, "5", "--type", "int", "--write")
        self.assertEqual(code, 2)
        self.assertEqual(self.typed_diff("war3map.w3a"), [])

    def test_new_level_copies_data_pointer(self):
        self.edit("set", self.dir / "war3map.w3a", "A01K", "Udc1", 6, "400", "--type", "unreal")
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         ["custom:A01K<-ACdc Udc1 lvl=6 data=1 set=0: (absent) -> unreal=400.0"])

    def test_preview_does_not_write(self):
        f = self.dir / "war3map.w3u"
        before = f.read_bytes()
        code, out, _ = run("delete-object", f, merged(f).tables["custom"][0].user_id)
        self.assertEqual(code, 0)
        self.assertIn("(preview", out)
        self.assertEqual(f.read_bytes(), before)

    def test_delete_field_one_level(self):
        self.edit("delete-field", self.dir / "war3map.w3a", "A01K", "acdn", 2)
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         ["custom:A01K<-ACdc acdn lvl=2 data=0 set=0: unreal=12.0 -> (absent)"])

    def test_delete_object(self):
        self.edit("delete-object", self.dir / "war3map.w3a", "A01K")
        self.assertEqual(self.typed_diff("war3map.w3a"), [f"- object custom:A01K<-ACdc ({A01K_MODS} mods)"])

    def test_copy_object_restores_a_deleted_record(self):
        f = self.dir / "war3map.w3a"
        (self.dir / "ref").mkdir()
        ref = self.dir / "ref" / "war3map.w3a"
        shutil.copy(f, ref)
        shutil.copy(self.dir / "war3mapSkin.w3a", self.dir / "ref" / "war3mapSkin.w3a")
        self.edit("delete-object", f, "A01K")
        code, _, err = run("copy-object", f, "A01X", "--ref", ref, "--write")
        self.assertEqual(code, 2)
        self.assertIn("not found", err)
        self.edit("copy-object", f, "A01K", "--ref", ref)
        self.assertIn(self.typed_diff("war3map.w3a"), ([], ["object order changed"]))
        key = "custom:A01K<-ACdc"
        self.assertEqual(dict(objedit.typed(merged(f)))[key], dict(objedit.typed(merged(ref)))[key])
        code, _, err = run("copy-object", f, "A01K", "--ref", ref, "--write")
        self.assertEqual(code, 2)
        self.assertIn("already exists", err)

    def test_new_object_empty_or_like(self):
        f = self.dir / "war3map.w3a"
        self.edit("new", f, "Az91", "AEev")
        self.edit("new", f, "Az92", "ACdc", "--like", "A01K")
        diff = self.typed_diff("war3map.w3a")
        self.assertEqual(diff, ["+ object custom:Az91<-AEev (0 mods)", f"+ object custom:Az92<-ACdc ({A01K_MODS} mods)"])
        objs = dict(objedit.typed(merged(f)))
        self.assertIn("Az91", {o.user_id for o in objedit.parse((self.dir / "war3mapSkin.w3a").read_bytes(), "w3a").objects()})
        self.assertEqual(objs["custom:Az92<-ACdc"], objs["custom:A01K<-ACdc"])
        code, _, err = run("new", f, "A01K", "ACdc", "--write")
        self.assertEqual(code, 2)
        self.assertIn("already exists", err)

    def test_a_field_stored_with_its_stock_default_is_normalisation(self):
        f = self.dir / "war3map.w3a"
        self.edit("set", f, "A000", "aare", "1", "0", "--type", "unreal", "--data", "0")
        self.edit("set", f, "A000", "acdn", "1", "9")
        ext = "w3a"
        old = objedit.canon(objedit.typed(merged(MAP / "war3map.w3a")), ext)
        new = objedit.canon(objedit.typed(merged(f)), ext)
        self.assertEqual(len(objedit.diff_typed(old, new)), 2)
        self.assertEqual(objedit.diff_typed(old, new, inherited=objedit.inherited_for(ext)), [
            "custom:A000<-ANcl acdn lvl=1 data=0 set=0: unreal=8.0 -> unreal=9.0",
            "normalisation: 1 fields stored with the stock default <-> inherited, 0 objects with only their field order changed",
        ])
        self.edit("set", f, "A000", "acdn", "1", "8")
        code, out, _ = run("diff", MAP / "war3map.w3a", f)
        self.assertEqual((code, out.strip().splitlines()[-1][:16]), (0, "normalisation: 1"))

    def test_new_record_of_a_stock_object(self):
        f = self.dir / "war3map.w3u"
        self.assertNotIn("hkni", {o.user_id for o in merged(f).objects()})
        self.edit("new", f, "hkni", "hkni")
        self.edit("set", f, "hkni", "umpi", "0", "200", "--type", "int")
        self.assertEqual(self.typed_diff("war3map.w3u"), ["+ object orig:hkni (1 mods)"])
        o = objedit.find_object(merged(f), "hkni")
        self.assertEqual((o.table, o.sets[0][1][0].end), ("orig", b"hkni"))
        self.assertIn("hkni", {o.user_id for o in objedit.parse((self.dir / "war3mapSkin.w3u").read_bytes(), "w3u").objects()})
        code, _, err = run("new", f, "hfoo", "hfoo", "--like", "h005", "--write")
        self.assertEqual(code, 2)
        self.assertIn("--like is for custom objects", err)
        a = self.dir / "war3map.w3a"
        self.edit("new", a, "AHbz", "AHbz")
        self.edit("set", a, "AHbz", "acdn", "1", "5", "--type", "unreal", "--data", "0")
        self.assertEqual(objedit.find_object(merged(a), "AHbz").sets[0][1][0].end, objedit.ZERO_ID)

    def test_new_original_record(self):
        f = self.dir / "war3map.w3h"
        self.edit("new", f, "BNpi", "BNpi")
        self.edit("set", f, "BNpi", "ftip", 0, "Burning", "--type", "string")
        self.assertEqual(self.typed_diff("war3map.w3h"), ["+ object orig:BNpi (1 mods)"])
        o = objedit.find_object(merged(f), "BNpi")
        self.assertEqual([m.end for _, ms in o.sets for m in ms], [b"BNpi"])
        self.assertIn("ftip", fields_in(self.dir / "war3mapSkin.w3h", "w3h", "BNpi"))
        code, _, err = run("new", f, "BNab", "BNab", "--write")
        self.assertEqual(code, 2)
        self.assertIn("already exists", err)

    def test_apply_runs_ops_in_one_write(self):
        f = self.dir / "war3map.w3a"
        ops = self.dir / "ops.json"
        ops.write_text('[{"op": "new", "obj": "Az93", "base": "AEev"},'
                       ' {"op": "set", "obj": "Az93", "field": "Eev1", "level": 1, "type": "unreal", "value": 0, "data": 1},'
                       ' {"op": "set", "obj": "Az93", "field": "Eev1", "level": 2, "type": "unreal", "value": 0},'
                       ' {"op": "set", "obj": "A01K", "field": "Udc1", "level": 1, "value": 210}]', encoding="utf-8")
        self.edit("apply", f, ops)
        self.assertEqual(self.typed_diff("war3map.w3a"), [
            "custom:A01K<-ACdc Udc1 lvl=1 data=1 set=0: unreal=0.0 -> unreal=210.0",
            "+ object custom:Az93<-AEev (2 mods)",
        ])
        ops.write_text('[{"op": "delete-object", "obj": "Az93"}]', encoding="utf-8")
        self.edit("apply", f, ops)
        self.assertEqual(self.typed_diff("war3map.w3a"), ["custom:A01K<-ACdc Udc1 lvl=1 data=1 set=0: unreal=0.0 -> unreal=210.0"])
        ops.write_text('[{"op": "set", "obj": "Az99", "field": "Eev1", "level": 1, "value": 0}]', encoding="utf-8")
        before = f.read_bytes()
        code, _, err = run("apply", f, ops, "--write")
        self.assertEqual(code, 2)
        self.assertIn("not found", err)
        self.assertEqual(f.read_bytes(), before)

    def test_rebase_changes_only_the_base(self):
        f = self.dir / "war3map.w3a"
        original = dict(objedit.typed(merged(f)))["custom:A01K<-ACdc"]
        self.edit("rebase", f, "A01K", "AEsh")
        self.assertEqual(self.typed_diff("war3map.w3a"),
                         [f"- object custom:A01K<-ACdc ({A01K_MODS} mods)", f"+ object custom:A01K<-AEsh ({A01K_MODS} mods)"])
        self.assertEqual(dict(objedit.typed(merged(f)))["custom:A01K<-AEsh"], original)
        code, _, err = run("rebase", f, "A01K", "AEsh", "--write")
        self.assertEqual(code, 2)
        self.assertIn("already has base", err)

    def test_apply_rebase_op(self):
        f = self.dir / "war3map.w3a"
        ops = self.dir / "ops.json"
        ops.write_text('[{"op": "rebase", "obj": "A01K", "base": "ANcl"},'
                       ' {"op": "delete-field", "obj": "A01K", "field": "Udc1", "level": null}]', encoding="utf-8")
        self.edit("apply", f, ops)
        diff = self.typed_diff("war3map.w3a")
        self.assertIn(f"- object custom:A01K<-ACdc ({A01K_MODS} mods)", diff)
        self.assertIn("+ object custom:A01K<-ANcl", diff[-1])
        self.assertNotIn("Udc1", "".join(objedit.dump_lines(merged(f))).split("custom:A01K<-ANcl", 1)[1].split("custom:", 1)[0])

    def test_wts_edit_changes_one_string_only(self):
        wts = self.dir / "war3map.wts"
        old = wts.read_bytes()
        n = objedit.trigstr_id(next(m.value for m in objedit.find_object(
            merged(MAP / "war3map.w3t"), "I00M").sets[0][1]
            if m.fid == b"unam"))
        self.edit("set", self.dir / "war3map.w3t", "I00M", "unam", 0, "Renamed\nsecond line", "--wts")
        self.assertEqual(self.typed_diff("war3map.w3t"), [])
        before, after = objedit.wts_texts(old), objedit.wts_texts(wts.read_bytes())
        self.assertEqual(after[n], "Renamed\r\nsecond line")
        del before[n], after[n]
        self.assertEqual(before, after)
        start, end = objedit.parse_wts(old)[n]
        new = wts.read_bytes()
        self.assertEqual(new[:start], old[:start])
        self.assertEqual(new[-(len(old) - end):], old[end:])

    def test_apply_wts_ops(self):
        wts = self.dir / "war3map.wts"
        f = self.dir / "war3map.w3t"
        old, old_objects = wts.read_bytes(), (f.read_bytes(), (self.dir / "war3mapSkin.w3t").read_bytes())
        o = objedit.find_object(merged(MAP / "war3map.w3t"), "I00M")
        n = {m.fid: objedit.trigstr_id(m.value) for m in o.sets[0][1] if m.fid in (b"unam", b"utip")}
        ops = self.dir / "ops.json"
        ops.write_text('[{"op": "set", "obj": "I00M", "field": "unam", "value": "Renamed", "wts": true},'
                       ' {"op": "set", "obj": "I00M", "field": "utip", "value": "Renamed tip", "wts": true}]', encoding="utf-8")
        self.edit("apply", f, ops)
        self.assertEqual((f.read_bytes(), (self.dir / "war3mapSkin.w3t").read_bytes()), old_objects)
        before, after = objedit.wts_texts(old), objedit.wts_texts(wts.read_bytes())
        self.assertEqual((after[n[b"unam"]], after[n[b"utip"]]), ("Renamed", "Renamed tip"))
        for k in n.values():
            del before[k], after[k]
        self.assertEqual(before, after)
        ops.write_text('[{"op": "set", "obj": "I00M", "field": "unam", "value": "Again", "wts": true},'
                       ' {"op": "set", "obj": "I00M", "field": "iabi", "value": "x", "wts": true}]', encoding="utf-8")
        current = wts.read_bytes()
        code, _, err = run("apply", f, ops, "--write")
        self.assertEqual(code, 2)
        self.assertEqual(wts.read_bytes(), current)


if __name__ == "__main__":
    unittest.main(verbosity=1)
