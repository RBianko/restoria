import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import item_style  # noqa: E402
import objedit  # noqa: E402

MAP = ROOT / "map"
OPS = ROOT / "tools" / "objops"

# Value points of the item budget (systems/game_systems.md): per point; attack speed and mana regeneration per %.
VP = {"Iatt": 3, "Istr": 4, "Iagi": 4, "Iint": 4, "Ilif": 0.3, "Iman": 0.4, "Ihpr": 5, "Imvb": 10, "Idef": 15}
PERCENT_VP = {"Isx1": 100 * item_style.PRICES["Attack Speed"], "Imrp": 100 * item_style.PRICES["Mana Regeneration"]}


def ops_of(ext):
    return json.loads((OPS / f"deadly_way_items_{ext}.json").read_text(encoding="utf-8"))


def created(ext):
    return [op["obj"] for op in ops_of(ext) if op["op"] == "new"]


POWER_VP = {key: 100 * item_style.PRICES[name] for name, key in item_style.STAT_KEYS.items()}
TEXTS = objedit.wts_texts((MAP / "war3map.wts").read_bytes())
# Base values World Editor prunes from the files as defaults, taken from the objects before its first save.
BASE_DEFAULTS = {("AIbm", "Iman", 1): 250, ("AIl1", "Ilif", 1): 200, ("phlt", "ilev", 0): 0, ("stwa", "ilev", 0): 0}


def fields(f, obj):
    o = objedit.find_object(f, obj)
    base = objedit.show_id(o.oid)
    out = {(fid, lvl): v for (b, fid, lvl), v in BASE_DEFAULTS.items() if b == base}
    for _flag, mods in o.sets:
        for m in mods:
            n = objedit.trigstr_id(m.value) if m.type == 3 else None
            out[(objedit.show_id(m.fid), m.lvl or 0)] = TEXTS[n] if n is not None else m.value
    return out


class QuartermasterOps(unittest.TestCase):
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
        for ability in filter(None, item.get(("iabi", 0), "").split(",")):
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
                elif fid in PERCENT_VP:
                    total += PERCENT_VP[fid] * v
                    numbers.append(f"{round(v * 100)}%")
        for stat, v in self.power.get(code, {}).items():
            total += POWER_VP[stat] * v
            numbers.append(f"{round(v * 100)}%")
        return total, armor, numbers

    def test_items_fit_the_value_point_window(self):
        checked = 0
        for code in created("w3t"):
            item = fields(self.items, code)
            if not item.get(("iabi", 0)) and code not in self.power:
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
