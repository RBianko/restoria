import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

PREFIX = "ReplaceableTextures\\CommandButtons\\"


def table():
    text = (ROOT / "src/game/multiboard_rules.lua").read_text(encoding="utf-8")
    block = re.search(r"HERO_ICONS = \{(.*?)\n\t\}", text, re.S).group(1)
    return dict(re.findall(r'(\w{4}) = "(\w+)"', block))


def player_heroes():
    text = (ROOT / "src/heroes/professions.lua").read_text(encoding="utf-8")
    heroes = set(re.findall(r'to = "(\w{4})"', text))
    heroes |= set(re.findall(r'\{hero = "(\w{4})"', text))
    return heroes


class PlayerBoardIcons(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, cls.units = objedit.load(str(ROOT / "map/war3map.w3u"))
        cls.table = table()

    def icon(self, code):
        o = objedit.find_object(self.units, code)
        for _flag, mods in o.sets:
            for m in mods:
                if objedit.show_id(m.fid) == "uico":
                    return m.value
        return None

    def test_every_player_hero_has_an_entry(self):
        heroes = player_heroes()
        self.assertGreaterEqual(len(heroes), 4 + 11)
        self.assertEqual(sorted(heroes - set(self.table)), [])

    def test_entries_match_object_data(self):
        for code, name in self.table.items():
            with self.subTest(code=code):
                self.assertEqual(self.icon(code), PREFIX + name + ".blp")


if __name__ == "__main__":
    unittest.main()
