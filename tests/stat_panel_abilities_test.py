import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

LISTS = {"LIFE_REGEN": ("Arel",), "MANA_REGEN": ("AIrm",), "ATTACK_SPEED": ("AIsx", "AIs2")}
CUSTOM_STATS_PREFIX = "Zx"


def lua_list(text, name):
    return re.findall(r'"(\w{4})"', re.search(name + r" = \{(.*?)\}", text, re.S).group(1))


class StatPanelAbilities(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, cls.abilities = objedit.load(str(ROOT / "map" / "war3map.w3a"))
        cls.text = (ROOT / "src" / "systems" / "stat_panel.lua").read_text(encoding="utf-8")

    def test_lists_hold_every_custom_ability_of_their_base(self):
        for name, bases in LISTS.items():
            customs = sorted(
                o.user_id for o in self.abilities.objects()
                if o.table != "orig" and objedit.show_id(o.oid) in bases and not o.user_id.startswith(CUSTOM_STATS_PREFIX)
            )
            listed = lua_list(self.text, name)
            self.assertEqual(tuple(listed[:len(bases)]), bases, name + " starts with the stock abilities")
            self.assertEqual(sorted(listed[len(bases):]), customs, name)
            self.assertEqual(len(set(listed)), len(listed), name + " has duplicates")


if __name__ == "__main__":
    result = unittest.main(exit=False, verbosity=0).result
    print("STAT_PANEL_ABILITIES_OK" if result.wasSuccessful() else "STAT_PANEL_ABILITIES_FAILED")
    sys.exit(0 if result.wasSuccessful() else 1)
