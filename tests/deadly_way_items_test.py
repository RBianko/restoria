import contextlib
import io
import json
import re
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402

MAP = ROOT / "map"
OPS = ROOT / "tools" / "objops"
APPLIED = ["w3t", "w3a", "w3h"]

# Value points of the item budget (systems/game_systems.md): per point, attack speed per %.
VP = {"Iatt": 3, "Istr": 4, "Iagi": 4, "Iint": 4, "Ilif": 0.3, "Iman": 0.4, "Ihpr": 5, "Imrp": 15, "Imvb": 10, "Idef": 15}


def ops_of(ext):
    return json.loads((OPS / f"deadly_way_items_{ext}.json").read_text(encoding="utf-8"))


def created(ext):
    return [op["obj"] for op in ops_of(ext) if op["op"] == "new"]


def fields(f, obj):
    o = objedit.find_object(f, obj)
    out = {}
    for _flag, mods in o.sets:
        for m in mods:
            out[(objedit.show_id(m.fid), m.lvl or 0)] = m.value
    return out


class OpsReplay(unittest.TestCase):
    def test_ops_rebuild_the_objects_on_a_base_without_them(self):
        for ext in APPLIED:
            with self.subTest(ext=ext):
                path = MAP / f"war3map.{ext}"
                data = path.read_bytes()
                f = objedit.parse(data, ext)
                ids = set(created(ext))
                f.tables["custom"] = [o for o in f.tables["custom"] if o.user_id not in ids]
                with tempfile.TemporaryDirectory() as tmp:
                    base = Path(tmp) / f"war3map.{ext}"
                    base.write_bytes(objedit.serialize(f))
                    with contextlib.redirect_stdout(io.StringIO()):
                        code = objedit.main(["apply", str(base), str(OPS / f"deadly_way_items_{ext}.json"), "--write"])
                    self.assertEqual(code, 0)
                    # Objects merged in later sit after these, so compare with the created ones moved to the end.
                    want = objedit.parse(data, ext)
                    custom = want.tables["custom"]
                    want.tables["custom"] = [o for o in custom if o.user_id not in ids] + [o for o in custom if o.user_id in ids]
                    self.assertEqual(base.read_bytes(), objedit.serialize(want), f"{ext}: the ops do not reproduce the committed objects")

    def test_post_file_sells_existing_items_only(self):
        ops = json.loads((OPS / "deadly_way_items_post_w3u.json").read_text(encoding="utf-8"))
        self.assertEqual([(op["op"], op["obj"], op["field"]) for op in ops], [("set", "n5Q0", "usei")])
        _, items = objedit.load(str(MAP / "war3map.w3t"))
        sold = ops[0]["value"].split(",")
        self.assertLessEqual(len(sold), 12)
        for code in sold:
            objedit.find_object(items, code)


class Budget(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        _, cls.items = objedit.load(str(MAP / "war3map.w3t"))
        _, cls.abilities = objedit.load(str(MAP / "war3map.w3a"))
        cls.power = {}
        for code, body in re.findall(r'Stats\.define\("(\w{4})", \{([^}]*)\}\)', (ROOT / "src/systems/item_stats.lua").read_text()):
            cls.power[code] = {k: float(v) for k, v in re.findall(r"(\w+) = ([\d.]+)", body)}

    def value_points(self, code, item):
        total, armor, numbers = 0.0, 0.0, []
        for ability in filter(None, item[("iabi", 0)].split(",")):
            a = fields(self.abilities, ability)
            stats = [a.get((k, 1), 0) for k in ("Istr", "Iagi", "Iint")]
            if all(stats) and len(set(stats)) == 1:
                total += 10 * stats[0]
                numbers.append(stats[0])
                continue
            for (fid, _lvl), v in a.items():
                if fid in VP and v:
                    total += VP[fid] * v
                    numbers.append(v)
                    armor += v if fid == "Idef" else 0
                elif fid == "Isx1":
                    total += 1000 * v
                    numbers.append(f"{round(v * 100)}%")
        for v in self.power.get(code, {}).values():
            total += 1000 * v
            numbers.append(f"{round(v * 100)}%")
        return total, armor, numbers

    def test_items_fit_the_value_point_window(self):
        checked = 0
        for code in created("w3t"):
            item = fields(self.items, code)
            if ("iabi", 0) not in item or not item[("iabi", 0)]:
                continue
            level = item[("ihtp", 0)]
            unique = "ff8000" in item[("unam", 0)]
            budget = 10 + 4 * (level + 5 if unique else level)
            if item[("icla", 0)] == "Charged" and item[("ilev", 0)] == 3:
                budget *= 1.8
            total, armor, numbers = self.value_points(code, item)
            with self.subTest(item=code):
                self.assertGreaterEqual(total, budget * 0.9 - 1e-6, f"{code} {total} VP below {budget}")
                self.assertLessEqual(total, budget * 1.1 + 1e-6, f"{code} {total} VP above {budget}")
                self.assertLessEqual(armor, level // 5 + 2, f"{code} armor cap")
                for n in numbers:
                    shown = n if isinstance(n, str) else objedit.format_real(n) if isinstance(n, float) else str(n)
                    self.assertIn(f"+{shown}|r", item[("ides", 0)], f"{code} tooltip lacks +{shown}")
            checked += 1
        self.assertEqual(checked, 22)


if __name__ == "__main__":
    unittest.main(verbosity=0)
