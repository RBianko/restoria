import copy
import json
import sys
import unittest
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import item_style  # noqa: E402

DATA = item_style.Data()
OPS = ROOT / "tools" / "objops" / "fix-grif-name-item-tint_w3t.json"


def first(quality):
    return next(code for code in sorted(DATA.items) if DATA.quality(code) == quality)


class Tints(unittest.TestCase):
    def setUp(self):
        self.items = DATA.items
        DATA.items = copy.deepcopy(self.items)

    def tearDown(self):
        DATA.items = self.items

    def test_one_tint_per_quality(self):
        self.assertEqual(set(item_style.QUALITY_TINTS), set(item_style.QUALITY_COLORS))
        tints = list(item_style.QUALITY_TINTS.values())
        self.assertEqual(len(set(tints)), len(tints))
        self.assertTrue(all(0 <= c <= 255 for t in tints for c in t))
        self.assertEqual(item_style.QUALITY_TINTS["common"], (255, 255, 255))

    def test_every_equipment_item_has_its_tier_tint(self):
        tiers = Counter()
        for code in sorted(DATA.items):
            q = DATA.quality(code)
            if q is not None:
                tiers[q] += 1
                self.assertEqual(item_style.tint(DATA.items[code]), item_style.QUALITY_TINTS[q], f"{code} {q}")
        self.assertEqual(tiers, Counter(common=29, uncommon=27, rare=39, legendary=12))

    def test_map_passes_the_lint(self):
        self.assertEqual(item_style.tint_lint(DATA), [])
        self.assertEqual(item_style.tint_ops(DATA), [])

    def test_untinted_item_fails_the_lint(self):
        code = first("uncommon")
        for field in item_style.TINT_FIELDS:
            DATA.items[code].pop(field, None)
        problems = item_style.tint_lint(DATA)
        self.assertEqual(len(problems), 1)
        self.assertTrue(problems[0].startswith(f"{code} tint: (255, 255, 255) is not the uncommon tint"), problems[0])
        self.assertEqual(item_style.tint_ops(DATA), [
            {"op": "set", "obj": code, "field": "iclr", "level": 0, "type": "int", "value": 110},
            {"op": "set", "obj": code, "field": "iclb", "level": 0, "type": "int", "value": 110},
        ])

    def test_tinted_common_item_fails_and_its_fix_deletes_the_field(self):
        code = first("common")
        DATA.items[code]["iclg"] = 100
        self.assertEqual(len(item_style.tint_lint(DATA)), 1)
        self.assertEqual(item_style.tint_ops(DATA), [{"op": "delete-field", "obj": code, "field": "iclg", "level": 0}])

    def test_explicit_default_channel_passes(self):
        code = first("legendary")
        DATA.items[code]["iclr"] = 255
        self.assertEqual(item_style.tint_lint(DATA), [])
        self.assertEqual(item_style.tint_ops(DATA), [])

    def test_non_equipment_tints_are_not_checked(self):
        code = next(c for c in sorted(DATA.items) if DATA.quality(c) is None and "iclr" in DATA.items[c])
        DATA.items[code]["iclr"] = 7
        self.assertEqual(item_style.tint_lint(DATA), [])

    def test_ops_touch_only_equipment_tints(self):
        ops = json.loads(OPS.read_text(encoding="utf-8"))
        self.assertTrue(ops)
        for op in ops:
            self.assertIn(op["field"], item_style.TINT_FIELDS, op)
            self.assertIsNotNone(DATA.quality(op["obj"]), op)


if __name__ == "__main__":
    unittest.main()
