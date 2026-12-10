import re
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import gen_buffs  # noqa: E402
import objedit  # noqa: E402

STOCK = {
    "abilities": {
        "ACsw": {"levels": 1, "buffs": ["Bslo"], "area": False, "targets": {"air", "ground", "enemy"}},
        "Absk": {"levels": 3, "buffs": ["Bbsk"], "area": False, "targets": set()},
        "AEim": {"levels": 3, "buffs": ["BEim", "XEim"], "area": True, "targets": {"ground", "enemy"}},
        "AHad": {"levels": 3, "buffs": ["BHad"], "area": True, "targets": {"friend", "self"}},
        "AUsl": {"levels": 3, "buffs": ["BUsl", "Bust"], "area": False, "targets": {"enemy"}},
        "AInv": {"levels": 1, "buffs": [], "area": False, "targets": set()},
    },
    "buffs": {"Bslo": "BTNSlow.blp", "Bbsk": "BTNBerserk.blp", "BEim": "BTNImmolationOn.blp", "BHad": "BTNDevotion.blp",
              "BUsl": "BTNSleep.blp"},
    "effects": {"XEim"},
    "units": {"hfoo": ["AInv"], "Hpal": ["AInv", "AHad"]},
    "items": {"ratc": ["AUsl"]},
}


def reg(buffs=(), abilities=(), units=(), items=(), literals=()):
    used = gen_buffs.used_abilities(list(abilities), list(units), list(items), set(literals), STOCK)
    return gen_buffs.registry(list(buffs), list(abilities), used, STOCK, {}), used


class RulesTest(unittest.TestCase):
    def test_pruned_buff_field_reads_the_stock_base(self):
        r, _ = reg(abilities=[("A2N4", "ACsw", {"ahdu": {1: 2.0}})])
        self.assertEqual(r["links"][0], {"ability": "A2N4", "buffs": ["Bslo"], "area": False})
        self.assertEqual([b["id"] for b in r["buffs"]], ["Bslo"])
        self.assertTrue(r["buffs"][0]["harmful"])
        self.assertEqual(r["buffs"][0]["icon"], "BTNSlow.blp")

    def test_levels_without_the_field_keep_the_stock_buff(self):
        r, _ = reg(buffs=[("B001", "Bbsk", {"ftip": {0: "Rage"}})],
                   abilities=[("A013", "Absk", {"abuf": {2: "B001", 3: "B001"}})])
        self.assertEqual(r["links"][0]["buffs"], ["Bbsk", "B001"])

    def test_empty_field_means_no_buff_and_effects_are_skipped(self):
        r, _ = reg(abilities=[("A04Y", "Absk", {"abuf": {1: ""}, "alev": {0: 1}}), ("A2F2", "AEim", {})])
        self.assertEqual(r["links"], [{"ability": "A2F2", "buffs": ["BEim"], "area": True}])
        self.assertEqual(r["missing"], [])

    def test_missing_custom_buff_is_reported(self):
        r, _ = reg(abilities=[("A001", "Absk", {"abuf": {1: "B0ZZ", 2: "B0ZZ", 3: "B0ZZ"}})])
        self.assertEqual(r["missing"], [("A001", "B0ZZ")])

    def test_stock_only_buff_named_by_a_stock_ability_is_kept(self):
        r, _ = reg(items=[("I000", "ratc", {})])
        self.assertIn("Bust", [b["id"] for b in r["buffs"]])
        self.assertEqual(r["missing"], [])

    def test_side_from_targets_and_overrides(self):
        r, _ = reg(buffs=[("B2F1", "BEim", {}), ("B00R", "BEim", {}), ("B005", "BHad", {})],
                   abilities=[("A2F2", "AEim", {"abuf": {1: "B2F1", 2: "B2F1", 3: "B2F1"}}), ("A01R", "AHad", {"abuf": {1: "B005"}})])
        side = {b["id"]: b["harmful"] for b in r["buffs"]}
        self.assertFalse(side["B2F1"])
        self.assertFalse(side["B00R"])
        self.assertFalse(side["B005"])

    def test_side_per_applying_ability_with_own_buffs(self):
        levels = lambda v: {1: v, 2: v, 3: v}
        r, _ = reg(buffs=[("B3M0", "BEim", {}), ("B3M1", "BEia", {}), ("B2F1", "BEim", {})],
                   abilities=[("A042", "AEim", {"abuf": levels("B3M0,B3M1"), "atar": levels("enemies,ground,organic")}),
                              ("A2F2", "AEim", {"abuf": levels("B2F1")})],
                   literals={"AEim"})
        side = {b["id"]: b["harmful"] for b in r["buffs"]}
        self.assertEqual(side, {"B3M0": True, "B3M1": True, "B2F1": False, "BEim": False})

    def test_used_abilities_from_units_items_and_code(self):
        _, used = reg(units=[("H001", "Hpal", {"uabi": {0: "AInv"}}), ("h000", "hfoo", {})],
                      items=[("I001", "ratc", {"iabi": {0: "ACsw"}})], literals={"Absk", "Hpal", "zzzz"})
        self.assertEqual(used, ["AInv", "ACsw", "Absk", "AHad"])

    def test_missing_object_file_fails(self):
        with tempfile.TemporaryDirectory() as d:
            with self.assertRaises(gen_buffs.BuffError):
                gen_buffs.collect(Path(d), ROOT, STOCK)

    def test_lua_strings_escape(self):
        self.assertEqual(gen_buffs.lua_string('a"b\\c\r\nd'), '"a\\"b\\\\c\\nd"')


class MapTest(unittest.TestCase):
    def test_registry_is_current_and_complete(self):
        out = gen_buffs.generate()
        self.assertEqual(gen_buffs.stale(out), [], "src/generated/buff_registry.lua is stale: run python3 tools/build.py")
        body = out[gen_buffs.OUT]
        ids = re.findall(r'^\t\t\{"(\w{4})", harmful', body, re.M)
        _, f = objedit.load(str(ROOT / "map" / "war3map.w3h"))
        for o in f.objects():
            self.assertIn(o.user_id, ids, f"{o.user_id} from war3map.w3h is not in the registry")
        _, a = objedit.load(str(ROOT / "map" / "war3map.w3a"))
        for o in a.objects():
            for _flag, mods in o.sets:
                for m in mods:
                    if objedit.show_id(m.fid) == "abuf":
                        for b in gen_buffs.split(m.value):
                            self.assertTrue(b in ids or b in gen_buffs.load_stock()["effects"],
                                            f"{o.user_id} names buff {b}, which is not in the registry")
        self.assertGreater(len(ids), 150)

    def test_boss_area_buffs_are_debuffs_and_hero_stances_buffs(self):
        reg = gen_buffs.collect()
        rows = {b["id"]: b for b in reg["buffs"]}
        links = {l["ability"]: l["buffs"] for l in reg["links"]}
        self.assertEqual(links["A042"], ["B3M0", "B3M1"])
        for b in links["A042"]:
            self.assertTrue(rows[b]["harmful"], b)
            self.assertEqual(rows[b]["name"], "Toxic Cloud")
            self.assertTrue(rows[b]["tip"] and rows[b]["icon"], b)
        self.assertFalse(rows["B2F1"]["harmful"])
        self.assertFalse(rows["BEim"]["harmful"])
        self.assertIsNone(rows["BEim"]["name"])
        self.assertEqual(links["A02T"], ["AEsd"])
        self.assertTrue(rows["AEsd"]["harmful"])
        self.assertEqual(rows["AEsd"]["name"], "Starfall")
        self.assertTrue(rows["AEsd"]["tip"] and rows["AEsd"]["icon"])

    def test_purge_is_a_debuff(self):
        reg = gen_buffs.collect()
        rows = {b["id"]: b for b in reg["buffs"]}
        links = {l["ability"]: l["buffs"] for l in reg["links"]}
        self.assertTrue(rows["Bprg"]["harmful"])
        for a in ("ACpu", "Aprg", "A00S"):
            self.assertIn("Bprg", links[a], a)
        _, u = objedit.load(str(ROOT / "map" / "war3map.w3u"))
        uabi = {}
        for o in u.objects():
            for _flag, mods in o.sets:
                for m in mods:
                    if objedit.show_id(m.fid) == "uabi":
                        uabi[o.user_id] = gen_buffs.split(m.value)
        self.assertIn("ACpu", uabi["n006"], "Sowuh, a Noaru wave add, casts Purge on heroes")


if __name__ == "__main__":
    unittest.main(verbosity=0)
