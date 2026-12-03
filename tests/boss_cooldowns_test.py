import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

# ability: (boss unit, base, cooldown, kind)
REVIEWED = {
    "A02P": ("n004", "Aroa", 15.0, "buff"),
    "A3K0": ("n00N", "ACbl", 15.0, "buff"),
    "A3K1": ("n000", "ACif", 80.0, "buff"),
    "A3K2": ("n008", "ACcl", 20.0, "nuke"),
    "A3K3": ("n008", "Aenr", 15.0, "disable"),
    "A3K4": ("n008", "Ambd", 15.0, "nuke"),
    "A3K5": ("ndqp", "ACdr", 60.0, "nuke"),
    "A3K6": ("ndqp", "ACss", 60.0, "nuke"),
    "A3K7": ("nsw3", "Ambb", 30.0, "nuke"),
    "A3K8": ("nfov", "Acht", 60.0, "buff"),
}
# Stock level-1 values World Editor prunes from the file when a field equals them.
STOCK = {
    "ACif": {"adur": 60.0, "acdn": 5.0, "amcs": 75},
    "Acht": {"adur": 10.0, "acdn": 12.0, "amcs": 100},
    "ACdr": {"adur": 8.0, "acdn": 8.0, "amcs": 75},
    "ACss": {"adur": 15.1, "acdn": 8.0, "amcs": 65},
    "Ambb": {"acdn": 9.0, "amcs": 50},
}
# Creeps and adds keep the shared objects as they were.
SHARED = {"ACbl": 12.0, "ACcl": 11.0, "Aenr": 12.0, "Ambd": 10.0, "ACif": None, "Acht": None,
          "ACdr": None, "ACss": None, "Ambb": None}
UNITS = {
    "n004": "ACct,A02O,A02P,A02S",
    "n00N": "ACct,A3K0,SCae,ACat,ACen",
    "n000": "ACac,A3K1",
    "n008": "AInv,A3K2,A3K3,ACbh,A3K4",
    "ndqp": "A3K5,A3K6",
    "nsw3": "Afbb,A3K7",
    "nfov": "A3K8,ACce,ACvp",
}


class BossCooldowns(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, cls.abilities = objedit.load(str(ROOT / "map/war3map.w3a"))
        _, cls.units = objedit.load(str(ROOT / "map/war3map.w3u"))

    def ability(self, code):
        hits = [o for o in self.abilities.objects() if o.user_id == code]
        return hits[0] if hits else None

    def level1(self, code, field):
        o = self.ability(code)
        if o is not None:
            for _flag, mods in o.sets:
                for m in mods:
                    if objedit.show_id(m.fid) == field and m.lvl == 1:
                        return m.value
        base = REVIEWED.get(code, (None, code))[1]
        return STOCK.get(base, {}).get(field)

    def uabi(self, code):
        o = objedit.find_object(self.units, code)
        for _flag, mods in o.sets:
            for m in mods:
                if objedit.show_id(m.fid) == "uabi":
                    return m.value
        return None

    def test_cooldowns_pinned(self):
        for code, (_unit, base, cooldown, _kind) in REVIEWED.items():
            o = self.ability(code)
            self.assertIsNotNone(o, code)
            self.assertEqual(objedit.show_id(o.oid), base, f"{code} base")
            self.assertAlmostEqual(self.level1(code, "acdn"), cooldown, places=3, msg=f"{code} cooldown")
            self.assertEqual(self.level1(code, "amcs"), 0, f"{code} mana cost")

    def test_buffs_leave_a_gap(self):
        for code, (_unit, _base, _cooldown, kind) in REVIEWED.items():
            if kind != "buff":
                continue
            cooldown, duration = self.level1(code, "acdn"), self.level1(code, "adur")
            self.assertIsNotNone(duration, f"{code} duration")
            self.assertGreater(cooldown, duration, code)
            self.assertGreaterEqual(cooldown, duration * 4 / 3, f"{code}: cooldown {cooldown} for duration {duration}")

    def test_nukes_at_most_one_per_8s(self):
        for code, (_unit, _base, _cooldown, kind) in REVIEWED.items():
            if kind == "nuke":
                self.assertGreaterEqual(self.level1(code, "acdn"), 8.0, code)

    def test_boss_units_carry_the_copies(self):
        for unit, abilities in UNITS.items():
            self.assertEqual(self.uabi(unit), abilities, unit)
            listed = set(abilities.split(","))
            for shared in SHARED:
                self.assertNotIn(shared, listed, f"{unit} carries the shared {shared}")

    def test_copies_are_boss_only(self):
        copies = {code for code in REVIEWED if code.startswith("A3K")}
        for o in self.units.objects():
            abilities = None
            for _flag, mods in o.sets:
                for m in mods:
                    if objedit.show_id(m.fid) == "uabi":
                        abilities = m.value
            for code in set((abilities or "").split(",")) & copies:
                self.assertEqual(o.user_id, REVIEWED[code][0], f"{code} on {o.user_id}")

    def test_shared_objects_untouched(self):
        for code, cooldown in SHARED.items():
            o = self.ability(code)
            value = None
            for _flag, mods in (o.sets if o else []):
                for m in mods:
                    if objedit.show_id(m.fid) == "acdn" and m.lvl == 1:
                        value = m.value
            if cooldown is None:
                self.assertIsNone(value, f"{code} cooldown changed")
            else:
                self.assertAlmostEqual(value, cooldown, places=3, msg=f"{code} cooldown")


if __name__ == "__main__":
    unittest.main()
