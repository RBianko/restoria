import os
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import objedit  # noqa: E402
import vault_world  # noqa: E402

MAP = ROOT / "map"
UNIT_NAME = re.compile(r"^\|c(?P<color>[0-9a-fA-F]{8})(?P<name>[^|]+)(?:\|r)?\|n(?:\|r)?\|c[fF]{2}999999(?P<title>[^|]*[^|\s])\s*(?:\|r)?$")
LUA_NAME = re.compile(r"^\|c(?P<color>[0-9a-fA-F]{8})(?P<name>[^|,]+)\|r$")


def unit_names():
    texts = objedit.wts_texts((MAP / "war3map.wts").read_bytes())
    _, f = objedit.load(str(MAP / "war3map.w3u"))
    out = {}
    for o in f.objects():
        for _flag, mods in o.sets:
            for m in mods:
                if objedit.show_id(m.fid) == "unam":
                    n = objedit.trigstr_id(m.value)
                    out[o.user_id] = texts[n] if n is not None else m.value
    return out


def boss_defs():
    files = sorted(os.path.join("src/bosses", f) for f in os.listdir(ROOT / "src" / "bosses") if f.endswith(".lua"))
    return vault_world.run_lua(files)["bosses"]


UNITS = unit_names()
BOSSES = boss_defs()


class BossNames(unittest.TestCase):
    def test_every_boss_is_read(self):
        self.assertEqual(sorted(b["id"] for b in BOSSES),
                         sorted(["vulfern", "bernaoz", "taro", "amatista", "noaru", "cospar", "askara", "cronk", "balar", "grif"]))

    def test_unit_name_is_colored_name_newline_grey_title(self):
        for boss in BOSSES:
            unam = UNITS.get(boss["type"])
            m = UNIT_NAME.match(unam or "")
            self.assertIsNotNone(m, f"{boss['id']} {boss['type']} unit name {unam!r}")

    def test_lua_name_is_the_colored_name_without_title(self):
        for boss in BOSSES:
            lua = LUA_NAME.match(boss["name"])
            self.assertIsNotNone(lua, f"{boss['id']} Boss.define name {boss['name']!r}")
            unit = UNIT_NAME.match(UNITS[boss["type"]])
            self.assertEqual(lua.group("name"), unit.group("name"), boss["id"])
            self.assertEqual(lua.group("color").lower(), unit.group("color").lower(), boss["id"])

    def test_grif(self):
        grif = next(b for b in BOSSES if b["id"] == "grif")
        self.assertEqual(UNITS["n5G0"], "|cFF6B8E23Grif|r|n|cff999999The Fallen Tree|r")
        self.assertEqual(grif["name"], "|cFF6B8E23Grif|r")


if __name__ == "__main__":
    unittest.main()
