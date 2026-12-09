import copy
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402
import stock_fields  # noqa: E402

MAP = ROOT / "map"
STOCK = stock_fields.stock()


def objects(ext):
    return objedit.load(str(MAP / f"war3map.{ext}"))[1]


def pruned(f, o):
    """The object as World Editor saves it: every field equal to its stock default dropped."""
    out = copy.deepcopy(o)
    base = objedit.show_id(o.oid)
    for _flag, mods in out.sets:
        mods[:] = [m for m in mods if not same(STOCK.default(f.ext, base, objedit.show_id(m.fid), m.lvl or 0), m.value)]
    return out


def same(default, value):
    if default is None:
        return False
    if isinstance(value, float):
        return stock_fields.f32(value) == stock_fields.f32(float(default))
    return default == value


class Snapshot(unittest.TestCase):
    def test_every_base_of_the_map_is_in_the_snapshot(self):
        for ext in stock_fields.EXTS:
            missing = sorted({objedit.show_id(o.oid) for o in objects(ext).objects()
                              if not STOCK.has_base(ext, objedit.show_id(o.oid))})
            self.assertEqual(missing, [], f"{ext}: run python3 -I tools/stock_fields.py refresh")

    def test_stock_values(self):
        self.assertEqual(STOCK.default("w3a", "ANcl", "aran", 1), 500.0)
        self.assertEqual(STOCK.default("w3a", "ANcl", "aran", 9), 500.0)
        self.assertEqual(STOCK.default("w3a", "ANcl", "Ncl6", 1), "channel")
        self.assertEqual(STOCK.default("w3a", "ANcl", "acas", 1), 0.0)
        self.assertEqual(STOCK.default("w3a", "AIx4", "Istr", 1), 4)
        self.assertEqual(STOCK.default("w3u", "Hpal", "upra", 0), "STR")
        self.assertEqual(STOCK.default("w3u", "Hblm", "ucbs", 0), stock_fields.f32(2.4))
        self.assertEqual(STOCK.default("w3t", "stwa", "ilev", 0), 0)
        self.assertIsNone(STOCK.default("w3a", "Zzzz", "aran", 1))


class Effective(unittest.TestCase):
    def test_stored_values_win_and_missing_ones_are_inherited(self):
        f = objects("w3a")
        o = objedit.find_object(f, "A000")
        fs = objedit.fields(f, o)
        self.assertEqual(fs[("aran", 5)], 500.0)
        self.assertEqual(fs[("amcs", 1)], fs.get(("amcs", 1)))
        self.assertIn(("acas", 1), fs)
        self.assertNotIn(("Zzzz", 1), fs)
        stored = {(objedit.show_id(m.fid), m.lvl or 0): m.value for _flag, mods in o.sets for m in mods}
        for key, value in stored.items():
            self.assertEqual(fs[key], value, key)

    def test_unit_fields_read_by_id_or_with_level_0(self):
        f = objects("w3u")
        fs = objedit.fields(f, objedit.find_object(f, "H02L"))
        self.assertEqual((fs["upra"], fs[("upra", 0)], fs["ufoo"]), ("INT", "INT", 0))

    def test_effective_values_do_not_depend_on_the_stored_form(self):
        for ext in stock_fields.EXTS:
            f = objects(ext)
            for o in f.objects():
                full, saved = objedit.fields(f, o), objedit.fields(f, pruned(f, o))
                for key in set(full) | set(saved):
                    with self.subTest(ext=ext, obj=o.key, key=key):
                        self.assertTrue(same(full[key], saved[key]) or full[key] == saved[key])


if __name__ == "__main__":
    unittest.main(verbosity=1)
