import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402
import stock_fields  # noqa: E402

STOCK = stock_fields.stock()

# Tier-1 and beginner cast-time skills rebased onto Channel: order string, dummy copy keeping the old stock effect.
SKILLS = {
    "A000": ("charm", None),
    "A001": ("manaburn", None),
    "A003": ("drunkenhaze", ("A3E1", "AHtb")),
    "A00T": ("possession", None),
    "A01J": ("hex", ("A3E2", "AHtb")),
    "A016": ("controlmagic", None),
    "A01O": ("transmute", None),
    "A01H": ("sleep", ("A3E3", "AHtb")),
    "A01G": ("magicleash", ("A3E4", "ANab")),
    "A01M": ("darkconversion", ("A3E5", "AEsh")),
}
UI_FIELDS = ("anam", "aart", "abpx", "abpy", "ahky")


def fields(f, code):
    o = objedit.find_object(f, code)
    return o, objedit.fields(f, o)


def stored(o):
    return {objedit.show_id(m.fid) for _flag, mods in o.sets for m in mods}


class CastT1Objects(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, cls.f = objedit.load(str(ROOT / "map" / "war3map.w3a"))

    def test_skills_are_channel_holds(self):
        for code, (order, _dummy) in SKILLS.items():
            o, fs = fields(self.f, code)
            self.assertEqual(objedit.show_id(o.oid), "ANcl", code)
            for lv in range(1, 6):
                self.assertEqual(fs[("Ncl2", lv)], 1, f"{code} unit target at {lv}")
                self.assertEqual(fs[("Ncl5", lv)], 0, f"{code} Ncl5 at {lv}: orders must break the hold")
                self.assertEqual(fs[("Ncl6", lv)], order, f"{code} order at {lv}")
                self.assertEqual(fs[("acas", lv)], 0.0, f"{code} native casting time at {lv}")
            for art in ("acat", "atat", "aeat"):
                self.assertEqual(fs[(art, 0)], "", f"{code} {art}: Channel's stock art is the Death Pact spiral")
            for old in ("Htb1", "Hhb1", "Nab4", "Ocl1", "Esh1", "abuf", "amat"):
                self.assertNotIn(old, stored(o), f"{code} keeps the old base field {old}")
            for ui in UI_FIELDS:
                self.assertIn((ui, 0), fs, f"{code} lost {ui}")
            for ui in ("anam", "aart"):
                self.assertNotEqual(fs[(ui, 0)], STOCK.default("w3a", "ANcl", ui), f"{code} shows Channel's {ui}")

    def test_orders_unique_among_channel_copies(self):
        seen = {}
        for o in self.f.objects():
            if o.table != "custom" or objedit.show_id(o.oid) != "ANcl":
                continue
            for _flag, mods in o.sets:
                for m in mods:
                    if objedit.show_id(m.fid) == "Ncl6" and m.lvl == 1:
                        seen.setdefault(m.value, []).append(objedit.show_id(o.nid))
        for code, (order, _dummy) in SKILLS.items():
            self.assertEqual(seen.get(order), [code], f"order {order} used by {seen.get(order)}")

    def test_dummies_keep_the_old_stock_effect_for_free(self):
        for code, (_order, dummy) in SKILLS.items():
            if dummy is None:
                continue
            d, base = dummy
            o, fs = fields(self.f, d)
            self.assertEqual(objedit.show_id(o.oid), base, d)
            self.assertEqual(fs[("aher", 0)], 0, f"{d} is a unit ability")
            for lv in range(1, 6):
                self.assertEqual(fs[("amcs", lv)], 0, f"{d} mana at {lv}")
                self.assertEqual(fs[("acdn", lv)], 0.0, f"{d} cooldown at {lv}")
                self.assertEqual(fs[("acas", lv)], 0.0, f"{d} casting time at {lv}")
            for damage in ("Htb1", "Nab4", "Nab5", "Esh1", "Esh5"):
                for lv in range(1, fs[("alev", 0)] + 1):
                    self.assertEqual(fs.get((damage, lv), 0.0), 0.0, f"{d} {damage} at {lv}: the script deals the damage")


if __name__ == "__main__":
    unittest.main(verbosity=1)
