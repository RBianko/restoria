import math
import struct
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import gen_placed  # noqa: E402

STOCK = {
    "hfoo": {"unit"}, "Hpal": {"unit"}, "halt": {"unit", "building"}, "nwgt": {"unit", "building", "waygate"},
    "nmer": {"unit", "building", "team=0"}, "ratc": {"item"}, "gold": {"item"}, "sloc": {"unit"},
}


def unit(type_, x, y, cid, player=0, **kw):
    u = {"type": type_, "x": x, "y": y, "angle": math.radians(kw.pop("facing", 270)), "player": player, "id": cid,
         "hp": -1, "mp": -1, "drops": [], "gold": 0, "acq": -1.0, "level": 1, "str": 0, "agi": 0, "int": 0,
         "items": [], "abilities": [], "color": -1, "waygate": -1}
    u.update(kw)
    return u


def pack_units(units):
    out = [b"W3do", struct.pack("<3I", 13, 11, len(units))]
    for u in units:
        t = u["type"].encode("latin1")
        out += [t, struct.pack("<I7f", 0, u["x"], u["y"], 0.0, u["angle"], 1.0, 1.0, 1.0), t, struct.pack("<i", -1)]
        out += [struct.pack("<BIH3i", 2, u["player"], 0, u["hp"], u["mp"], -1), struct.pack("<I", len(u["drops"]))]
        for entries in u["drops"]:
            out.append(struct.pack("<I", len(entries)))
            out += [i.encode("latin1") + struct.pack("<i", c) for i, c in entries]
        out.append(struct.pack("<If5i", u["gold"], u["acq"], u["level"], u["str"], u["agi"], u["int"], len(u["items"])))
        out += [struct.pack("<i", s) + i.encode("latin1") for s, i in u["items"]]
        out.append(struct.pack("<I", len(u["abilities"])))
        out += [a.encode("latin1") + struct.pack("<2i", on, lvl) for a, on, lvl in u["abilities"]]
        out += [struct.pack("<ii", 0, 1), struct.pack("<3i", u["color"], u["waygate"], u["id"]), bytes(12)]
    return b"".join(out)


def pack_regions(regions):
    out = [struct.pack("<2I", 7, len(regions))]
    for name, rect, rid, weather in regions:
        out += [struct.pack("<4f", *rect), name.encode("utf-8") + b"\0", struct.pack("<I", rid),
                weather.encode("latin1") if weather else bytes(4), b"\0", bytes(4), bytes(8)]
    return b"".join(out)


class Fixture:
    def __init__(self, tmp, units, regions, code="", handles="gg_trg_Foo = nil\ngg_rct_Old = nil\n"):
        self.root = Path(tmp)
        self.map = self.root / "map"
        self.map.mkdir()
        (self.map / "war3mapUnits.doo").write_bytes(pack_units(units))
        (self.map / "war3map.w3r").write_bytes(pack_regions(regions))
        (self.root / "src" / "generated").mkdir(parents=True)
        (self.root / "autotest").mkdir()
        (self.root / "src" / "generated" / "handle_variables.lua").write_text(handles, encoding="utf-8")
        (self.root / "src" / "code.lua").write_text(code, encoding="utf-8")

    def generate(self):
        return gen_placed.generate(self.map, self.root, STOCK, gone=set())


REGIONS = [("Spawn", (0.0, 0.0, 64.0, 64.0), 0, None), ("Rain Область 2", (-128.0, -96.0, 32.0, 160.0), 1, "RAhr")]


class Generate(unittest.TestCase):
    def test_units_items_regions_and_handles(self):
        units = [
            unit("sloc", 0.0, 0.0, 0),
            unit("halt", 480.0, 18400.0, 1, player=3),
            unit("Hpal", 10.25, -20.0, 2, player=8, level=40, mp=35, color=12, facing=90,
                 abilities=[("AHhb", 0, 2)], items=[(0, "ratc")]),
            unit("hfoo", 1.0, 2.0, 3, player=24, acq=-2.0, abilities=[("ACbl", 1, 0)],
                 drops=[[("ratc", 30)], [("gold", 100)]]),
            unit("nwgt", 5.0, 6.0, 4, player=27, waygate=1),
            unit("nwgt", 7.0, 8.0, 5, player=27),
            unit("nmer", 9.0, 9.0, 6, player=27),
            unit("gold", -757.06, 1684.5, 7, player=27),
        ]
        with tempfile.TemporaryDirectory() as tmp:
            out = Fixture(tmp, units, REGIONS, code="KillUnit(gg_unit_Hpal_0002)\n").generate()
        u = out["src/generated/units.lua"]
        self.assertIn("function CreateBuildingsForPlayer3()\n\tlocal p = Player(3)", u)
        self.assertIn('\tgg_unit_Hpal_0002 = CreateUnit(p, FourCC("Hpal"), 10.2, -20.0, 90.000)\n'
                      "\tSetHeroLevel(gg_unit_Hpal_0002, 40, false)\n"
                      "\tSetUnitState(gg_unit_Hpal_0002, UNIT_STATE_MANA, 35)\n"
                      "\tSetUnitColor(gg_unit_Hpal_0002, ConvertPlayerColor(12))\n"
                      '\tUnitAddItemToSlotById(gg_unit_Hpal_0002, FourCC("ratc"), 0)\n'
                      '\tSelectHeroSkill(gg_unit_Hpal_0002, FourCC("AHhb"))\n'
                      '\tSelectHeroSkill(gg_unit_Hpal_0002, FourCC("AHhb"))\n', u)
        self.assertIn("function CreateNeutralHostile()\n\tlocal p = Player(PLAYER_NEUTRAL_AGGRESSIVE)", u)
        self.assertIn("\tSetUnitAcquireRange(u, 200.0)\n\tIssueImmediateOrder(u, \"bloodluston\")\n"
                      "\tt = CreateTrigger()\n", u)
        self.assertIn("TriggerAddAction(t, Unit000003_DropItems)", u)
        self.assertIn("\tWaygateSetDestination(u, GetRectCenterX(gg_rct_Rain________________2), "
                      "GetRectCenterY(gg_rct_Rain________________2))\n\tWaygateActivate(u, true)\n", u)
        self.assertIn('FourCC("nwgt"), 7.0, 8.0, 270.000)\n\tWaygateActivate(u, false)\n', u)
        self.assertIn('FourCC("nmer"), 9.0, 9.0, 270.000)\n\tSetUnitColor(u, ConvertPlayerColor(0))\n', u)
        self.assertNotIn("sloc", u)
        self.assertNotIn('"gold"', u)
        self.assertTrue(u.endswith("function CreateAllUnits()\n\tCreateNeutralPassiveBuildings()\n\tCreatePlayerBuildings()\n"
                                   "\tCreateNeutralHostile()\n\tCreatePlayerUnits()\nend\n"))
        drops = out["src/generated/unit_item_tables.lua"]
        self.assertIn("function Unit000003_DropItems()", drops)
        self.assertIn('RandomDistAddItem(FourCC("ratc"), 30)\n\t\tRandomDistAddItem(-1, 70)', drops)
        self.assertIn("-- Item set 1", drops)
        self.assertIn('\tCreateItem(FourCC("gold"), -757.1, 1684.5)\n', out["src/generated/items.lua"])
        regions = out["src/generated/regions.lua"]
        self.assertIn("\tgg_rct_Spawn = Rect(0.0, 0.0, 64.0, 64.0)\n", regions)
        self.assertIn('\twe = AddWeatherEffect(gg_rct_Rain________________2, FourCC("RAhr"))\n'
                      "\tEnableWeatherEffect(we, true)\n", regions)
        self.assertEqual(out["src/generated/handle_variables.lua"],
                         "gg_rct_Spawn = nil\ngg_rct_Rain________________2 = nil\ngg_unit_Hpal_0002 = nil\n"
                         "gg_trg_Foo = nil\n")

    def test_fails_loudly(self):
        cases = [
            ([unit("YYU0", 0.0, 0.0, 1)], "", "unknown type"),
            ([unit("hfoo", 0.0, 0.0, 1, player=25)], "", "is not a player"),
            ([unit("hfoo", 0.0, 0.0, 1, abilities=[("Axxx", 1, 0)])], "", "AUTOCAST_ORDERS"),
            ([unit("hfoo", 0.0, 0.0, 1, waygate=9)], "", "region 9 does not exist"),
            ([unit("hfoo", 0.0, 0.0, 1, drops=[[("Xxxx", 50)]])], "", "is not an item"),
            ([unit("hfoo", 0.0, 0.0, 1)], "gg_unit_hfoo_0007", "no such unit"),
        ]
        for units, code, message in cases:
            with self.subTest(message=message), tempfile.TemporaryDirectory() as tmp:
                with self.assertRaises(gen_placed.PlacedError) as e:
                    Fixture(tmp, units, REGIONS, code=code).generate()
                self.assertIn(message, str(e.exception))

    def test_stale_after_a_map_change(self):
        with tempfile.TemporaryDirectory() as tmp:
            f = Fixture(tmp, [unit("hfoo", 0.0, 0.0, 1)], REGIONS)
            gen_placed.write(f.generate(), f.root)
            self.assertEqual(gen_placed.stale(f.generate(), f.root), [])
            (f.map / "war3mapUnits.doo").write_bytes(pack_units([unit("hfoo", 64.0, 0.0, 1)]))
            self.assertEqual(gen_placed.stale(f.generate(), f.root), ["src/generated/units.lua"])

    def test_doo_parse_consumes_every_byte(self):
        data = pack_units([unit("hfoo", 1.0, 2.0, 1, drops=[[("ratc", 5), ("gold", 5)]], items=[(1, "ratc")])])
        with self.assertRaises(gen_placed.PlacedError):
            gen_placed.parse_units(data + b"\0")
        self.assertEqual(gen_placed.parse_units(data)[0]["drops"], [[("ratc", 5), ("gold", 5)]])


class Committed(unittest.TestCase):
    def test_generated_files_match_map(self):
        out = gen_placed.generate()
        self.assertEqual(gen_placed.stale(out), [], "run python3 tools/build.py")


if __name__ == "__main__":
    unittest.main()
