import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

MAP = ROOT / "map"
COLOR = re.compile(r"\|c[0-9a-fA-F]{8}|\|r")
BOOKS = {
    "I02Y": ("Level 2 Spellbook I (15th level)", 1, "1st"),
    "I035": ("Level 3 Spellbook I (20th level)", 2, "1st"),
    "I037": ("Level 4 Spellbook I (25th level)", 3, "1st"),
    "I038": ("Level 5 Spellbook I (30th level)", 4, "1st"),
    "I2B1": ("Level 2 Spellbook II (45th level)", 1, "2nd"),
    "I2B2": ("Level 3 Spellbook II (50th level)", 2, "2nd"),
    "I2B3": ("Level 4 Spellbook II (55th level)", 3, "2nd"),
    "I2B4": ("Level 5 Spellbook II (60th level)", 4, "2nd"),
}


def books():
    texts = objedit.wts_texts((MAP / "war3map.wts").read_bytes())
    _, f = objedit.load(str(MAP / "war3map.w3t"))
    return {o.user_id: objedit.fields(f, o, texts) for o in f.objects() if o.user_id in BOOKS}


class SkillBookNames(unittest.TestCase):
    def test_names_and_texts(self):
        found = books()
        self.assertEqual(sorted(found), sorted(BOOKS))
        for code, (name, level, profession) in BOOKS.items():
            row = found[code]
            self.assertEqual(COLOR.sub("", row["unam"]), name, code)
            self.assertEqual(row["utip"], row["unam"], code)
            self.assertEqual(row["ihtp"], int(re.search(r"\((\d+)th level\)", name).group(1)), f"{code} name level vs ihtp")
            text = f"Use and select |cffffcc00Level {level}|r skill to upgrade.|n|cff999999Only {profession} profession classes|r"
            self.assertEqual(row["ides"], text, code)
            self.assertEqual(row["utub"], text, code)
            for field in ("unam", "utip", "ides", "utub"):
                self.assertNotIn("tier", row[field].lower(), f"{code} {field}")


if __name__ == "__main__":
    unittest.main(verbosity=1)
