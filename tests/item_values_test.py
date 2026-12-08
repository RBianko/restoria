import re
import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import gen_item_values  # noqa: E402

ROW = re.compile(r"^\t(\w{4}) = (\d+),$")


def committed():
    text = (ROOT / gen_item_values.OUT).read_text(encoding="utf-8")
    return text, {m.group(1): int(m.group(2)) for m in map(ROW.match, text.splitlines()) if m}


def tags():
    out = subprocess.run([sys.executable, "-I", str(ROOT / "tools" / "item_style.py"), "tags"],
                         capture_output=True, text=True, check=True).stdout
    rows = {}
    for line in out.splitlines():
        code, _level, *rest = line.split(" ")
        rows[code] = {"line": line, "vp": float(next(w for w in rest if re.fullmatch(r"[\d.]+", w)))}
    return rows


class ItemValuesTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.text, cls.table = committed()
        cls.tags = tags()

    def test_committed_table_is_what_the_generator_writes(self):
        self.assertEqual(self.text, gen_item_values.generate()[gen_item_values.OUT],
                         "src/generated/item_values.lua is stale: run python3 tools/build.py")

    def test_every_row_parses(self):
        body = self.text.splitlines()[2:-1]
        self.assertEqual(len(body), len(self.table))
        self.assertGreater(len(self.table), 50)

    def test_covers_exactly_the_equipment_of_item_style(self):
        self.assertEqual(sorted(self.table), sorted(self.tags))

    def test_values_are_the_tags_value_points(self):
        for code, row in self.tags.items():
            self.assertEqual(self.table[code], gen_item_values.whole(row["vp"]), row["line"])
            self.assertGreater(self.table[code], 0, row["line"])

    def test_known_items(self):
        self.assertEqual(self.table["I03E"], 150)
        self.assertEqual(self.table["I501"], 330, "two-hand counts its own double budget")
        self.assertEqual(self.table["I522"], 452, "a unique counts its stat lines only")
        for code in ("I017", "I01B", "I02Y", "I005", "I019", "I016"):
            self.assertNotIn(code, self.table)

    def test_whole_rounds_half_up(self):
        self.assertEqual(gen_item_values.whole(30.0), 30)
        self.assertEqual(gen_item_values.whole(30.4), 30)
        self.assertEqual(gen_item_values.whole(30.5), 31)
        self.assertEqual(gen_item_values.whole(15.000000000000002), 15)

    def test_render_quotes_a_code_that_is_not_a_name(self):
        text = gen_item_values.render({"I000": 5, "1abc": 7})
        self.assertIn('\t["1abc"] = 7,', text)
        self.assertIn("\tI000 = 5,", text)


if __name__ == "__main__":
    unittest.main()
