import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

# Stock values World Editor prunes from the file when a field equals them.
STOCK = {
    "Hpal": {"udp1": 0.433, "ubs1": 0.567, "ua1w": "normal", "ua1m": "", "ua1z": 0},
    "Hblm": {"udp1": 0.55, "ubs1": 0.85, "ua1w": "missile", "umh1": 1,
             "ua1m": "Abilities\\Weapons\\BloodElfMissile\\BloodElfMissile.mdl", "ua1z": 900},
    "Hjai": {"udp1": 0.55, "ubs1": 0.4, "ua1w": "missile", "umh1": 1,
             "ua1m": "Abilities\\Weapons\\FireBallMissile\\FireBallMissile.mdl", "ua1z": 900},
}
# Damage point, backswing point, ranged; taken from the stock unit that owns each hero's model.
ATTACK = {
    "H001": (0.433, 0.567, False),
    "H004": (0.5, 0.5, False),
    "H002": (0.5, 0.5, False),
    "H00K": (0.55, 0.85, True),
    "H00B": (0.33, 0.64, False),
    "H00F": (0.43, 0.74, True),
    "H00J": (0.4, 0.5, True),
    "H00E": (0.75, 0.78, True),
    "H00A": (0.39, 0.44, False),
    "H00D": (0.433, 0.567, False),
    "H00G": (0.5, 0.67, True),
    "H00H": (0.59, 0.58, True),
    "H00I": (0.72, 0.28, True),
    "H00L": (0.33, 0.64, True),
    "H00C": (0.433, 0.567, False),
    "H00N": (0.5, 0.5, False),
    "H00U": (0.6, 0.49, True),
    "H00V": (0.55, 0.4, True),
    "H00M": (0.5, 0.5, False),
    "H000": (0.39, 0.44, False),
    "H00P": (0.433, 0.567, False),
    "H003": (0.53, 0.47, True),
    "H2W0": (0.43, 0.74, True),
    "H00S": (0.3, 0.5, True),
    "H00X": (0.33, 0.53, False),
    "H00T": (0.4, 0.77, True),
    "H00Q": (0.33, 0.64, False),
    "H00W": (0.72, 0.28, True),
    "H02L": (0.33, 0.64, True),
}


def heroes():
    text = (ROOT / "src/heroes/professions.lua").read_text(encoding="utf-8")
    return sorted(set(re.findall(r'\bto = "(\w{4})"', text)) | set(re.findall(r'\{hero = "(\w{4})"', text)))


class HeroAttackData(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, cls.units = objedit.load(str(ROOT / "map/war3map.w3u"))

    def fields(self, code):
        o = objedit.find_object(self.units, code)
        base = objedit.show_id(o.oid)
        self.assertIn(base, STOCK, f"{code} base {base}")
        explicit = {}
        for _flag, mods in o.sets:
            for m in mods:
                explicit[objedit.show_id(m.fid)] = m.value
        return {**STOCK[base], **explicit}, explicit, STOCK[base]

    def test_every_profession_hero_listed(self):
        self.assertEqual(heroes(), sorted(ATTACK))

    def test_attack_points(self):
        for code, (point, backswing, _ranged) in ATTACK.items():
            f, explicit, stock = self.fields(code)
            for field, want in (("udp1", point), ("ubs1", backswing)):
                if field not in explicit:
                    self.assertAlmostEqual(stock[field], want, places=3, msg=f"{code} {field} missing")
                self.assertAlmostEqual(f[field], want, places=3, msg=f"{code} {field}")

    def test_projectile_matches_reach(self):
        for code, (_point, _backswing, ranged) in ATTACK.items():
            f, _explicit, _stock = self.fields(code)
            if ranged:
                self.assertEqual(f["ua1w"], "missile", code)
                self.assertTrue(f["ua1m"], f"{code} has no missile art")
                self.assertGreater(f["ua1z"], 0, f"{code} missile speed")
                self.assertEqual(f["umh1"], 1, f"{code} projectile not homing")
            else:
                self.assertEqual(f["ua1w"], "normal", code)
                self.assertFalse(f["ua1m"], f"{code} melee hero with missile art")


if __name__ == "__main__":
    unittest.main()
