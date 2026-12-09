import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

# Quest items stay out of save codes: quest progress is not saved either.
QUEST_ITEMS = {"I019"}


def saved_items():
    text = (ROOT / "src/systems/save_load/save_load.lua").read_text(encoding="utf-8")
    block = text[text.index("local ITEM_TYPES = {"):text.index("SaveLoad.ITEM_TYPES")]
    return re.findall(r'"(\w{4})"', block)


class SavedItemTypes(unittest.TestCase):
    def test_every_sold_item_is_saved(self):
        _, units = objedit.load(str(ROOT / "map/war3map.w3u"))
        _, items = objedit.load(str(ROOT / "map/war3map.w3t"))
        exists = {o.user_id or o.key for o in items.objects()}
        saved = set(saved_items())
        for o in units.objects():
            for _flag, mods in o.sets:
                for m in mods:
                    if objedit.show_id(m.fid) == "usei" and m.value:
                        for code in set(m.value.split(",")) & exists:
                            self.assertIn(code, saved, f"{o.key} sells {code}, which save codes drop")

    def test_every_dropped_or_crafted_item_is_saved(self):
        saved = set(saved_items())
        for path in ("src/systems/drops.lua", "src/systems/craft.lua"):
            for code in set(re.findall(r'"(I\w{3})"', (ROOT / path).read_text(encoding="utf-8"))) - QUEST_ITEMS:
                self.assertIn(code, saved, f"{path} gives {code}, which save codes drop")

    def test_append_only_numbers(self):
        items = saved_items()
        self.assertEqual(len(items), len(set(items)))
        self.assertEqual(items.index("I048") + 1, 176)
        self.assertEqual(items.index("I017") + 1, 177)
        self.assertEqual(items.index("I560") + 1, 178)
        self.assertEqual(items.index("I56B") + 1, 189)
        self.assertEqual(items.index("I588") + 1, 190)
        self.assertEqual(items.index("I58D") + 1, 195)
        for number, code in enumerate(("I590", "I591", "I592", "I593", "I594", "I595", "I596"), 196):
            self.assertEqual(items.index(code) + 1, number, code)
        self.assertEqual(items.index("I597") + 1, 203)
        for number, code in enumerate(("I598", "I599", "I59A", "I59B"), 204):
            self.assertEqual(items.index(code) + 1, number, code)
        self.assertEqual(items.index("I5E2") + 1, 208)
        self.assertEqual(items.index("I5E3") + 1, 209)
        self.assertEqual(len(items), 209)


if __name__ == "__main__":
    unittest.main()
