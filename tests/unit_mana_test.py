import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import gen_buffs  # noqa: E402
import gen_placed  # noqa: E402
import objedit  # noqa: E402
import stock_units  # noqa: E402

# Stock abilities a unit casts by an order (target, point or no target, toggles and autocasts included).
# A custom ability counts as its base. A unit keeps mana only with at least one of these.
ACTIVE = {
    "Ablo", "ACbb", "ACbl", "ACbf", "ACca", "ACch", "ACcl", "ACcr", "ACcs", "ACcy", "ACd2", "ACdm", "ACf2", "ACfb",
    "ACfd", "ACfl", "ACfn", "ACif", "ACim", "ACmf", "ACpu", "ACpy", "ACr2", "ACrd", "ACrf", "ACrg", "ACro", "ACsl",
    "ACsm", "ACss", "ACsw", "ACtb", "ACtc", "ACtn", "ACam", "Aams", "Absk", "Acrs", "Adis", "Adsm", "Aenr", "Aenw",
    "Ahea", "Ainf", "Aivs", "Alsh", "Ambb", "Ambt", "Amnb", "Amrf", "ANcl", "Anh1", "Anh2", "ANwk", "AOsf", "Aply",
    "Apos", "Aprg", "Aslo", "Awrs", "AChv",
}
# Passives, auras, inventories, shops and markers: no reason to keep mana.
PASSIVE = {
    "ACac", "ACat", "ACav", "ACba", "ACbh", "ACce", "ACct", "ACev", "ACmi", "ACrk", "ACsk", "ACvs", "AHab", "Aien",
    "Aihn", "AInv", "Aion", "Aiun", "Aloc", "Amin", "Amnx", "Aneu", "Ane2", "Apit", "Arsk", "Asid", "Avul", "Awrp",
}
BOSSES = {"n004", "n00G", "n00N", "n000", "ndqp", "nsw3", "nfov", "n5G0", "n00E", "n008", "n00I"}
# The objects this branch started from: experience keeps the max mana a type had there.
BEFORE = "da94c50"
# Dummy casters (DummyCast's h01T and its kin) carry this pool so a spell is never refused.
DUMMY_MANA = 999999
LOST = {
    "n001": "Forest wolf", "n002": "Big wolf", "n005": "Old Wolf", "n009": "Beorn", "n00C": "Spider",
    "n014": "Spider (Amatista add)", "n015": "Poisonous spider (Amatista add)", "n00X": "Sphere of the Spirit",
    "n5C6": "Wailing Banshee", "efon": "The Sentinel", "h021": "Assistant Teleport", "h02J": "Pack Horse",
    "h5M0": "Sister Maelin",
}


def first(fields, fid):
    values = fields.get(fid)
    return None if not values else values[min(values)]


class UnitMana(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.stock = gen_buffs.load_stock()
        cls.stock_mana = stock_units.load_mana()
        cls.units = {oid: (base, f) for oid, base, f in gen_buffs.read_objects(ROOT / "map/war3map.w3u")}
        cls.abilities = {oid: base for oid, base, _f in gen_buffs.read_objects(ROOT / "map/war3map.w3a")}
        cls.placed_units = gen_placed.parse_units((ROOT / "map/war3mapUnits.doo").read_bytes())
        placed = {u["type"] for u in cls.placed_units}
        literals = set()
        for path in (ROOT / "src").rglob("*.lua"):
            literals.update(gen_buffs.LITERAL.findall(path.read_text(encoding="utf-8")))
        known = set(cls.units) | set(cls.stock["units"])
        cls.used = sorted((placed | literals) & known)

    def mana(self, uid):
        base, fields = self.units.get(uid, (uid, {}))
        stock = self.stock_mana.get(base, (0.0, 0.0, 0.0))
        return tuple(first(fields, fid) if fid in fields else value
                     for fid, value in zip(("umpm", "umpi", "umpr"), stock))

    def ability_list(self, uid):
        if uid in self.units:
            base, fields = self.units[uid]
            if "uabi" in fields:
                return gen_buffs.split(first(fields, "uabi"))
            return self.stock["units"].get(base, [])
        return self.stock["units"].get(uid, [])

    def checked(self):
        for uid in self.used:
            if uid[0].isupper() or uid in BOSSES or self.mana(uid)[0] >= DUMMY_MANA:
                continue
            yield uid

    def test_classification_is_disjoint(self):
        self.assertEqual(ACTIVE & PASSIVE, set())

    def test_used_types_found(self):
        for uid in ("ngh2", "n019", "n001", "h01T", "h5M0", "n00X", "n5C6"):
            self.assertIn(uid, self.used)

    def test_no_mana_without_an_active_skill(self):
        bad = []
        for uid in self.checked():
            if self.mana(uid)[0] <= 0:
                continue
            bases = [self.abilities.get(a, a) for a in self.ability_list(uid)]
            if any(b in ACTIVE for b in bases):
                continue
            unknown = sorted({b for b in bases if b not in PASSIVE})
            if unknown:
                bad.append(f"{uid}: classify {', '.join(unknown)} in ACTIVE or PASSIVE")
            else:
                bad.append(f"{uid}: max mana {self.mana(uid)[0]:g} and no active skill ({', '.join(bases) or 'none'})")
        self.assertEqual(bad, [])

    def test_mana_starts_full(self):
        short = [f"{uid}: initial {self.mana(uid)[1]:g} of {self.mana(uid)[0]:g}" for uid in self.checked()
                 if self.mana(uid)[1] < self.mana(uid)[0]]
        self.assertEqual(short, [])

    def test_lost_mana_pinned(self):
        for uid in LOST:
            self.assertIn(uid, self.used)
            self.assertEqual(self.mana(uid), (0, 0, 0), uid)

    def test_xp_counts_the_former_mana(self):
        ops = json.loads((ROOT / "tools/objops/fix-unit-mana_w3u.json").read_text(encoding="utf-8"))
        lost = {op["obj"] for op in ops if op.get("field") == "umpm" and op["value"] == 0}
        code = (ROOT / "src/systems/exp_gold.lua").read_text(encoding="utf-8")
        excluded = set(re.findall(r'"(\w{4})"', re.search(r"ipairs\(\{([^}]*)\}\) do\s+ExpGold\.exclude", code).group(1)))
        table = {k: int(v) for k, v in re.findall(r"(\w{4}) = (\d+)", re.search(r"ExpGold\.FORMER_MANA = \{([^}]*)\}", code).group(1))}
        hostile = {u["type"] for u in self.placed_units if u["player"] & 0xFFFF == 24}
        grants = (lost - excluded) & hostile
        for uid in lost - excluded - grants:
            self.assertIn(uid, {u["type"] for u in self.placed_units}, f"{uid} is neither placed nor XP-excluded")
        self.assertEqual(set(table), grants)
        try:
            before = objedit.load_ref(str(ROOT / "map/war3map.w3u"), f"{BEFORE}:map/war3map.w3u", "w3u")
        except objedit.EditError as e:
            self.fail(f"objects of {BEFORE} not readable: {e}")
        old = {o.user_id: (objedit.show_id(o.oid), {objedit.show_id(m.fid): m.value for _f, ms in o.sets for m in ms})
               for o in before.objects()}
        for uid, mana in table.items():
            base, fields = old[uid]
            self.assertEqual(mana, fields.get("umpm", self.stock_mana.get(base, (0, 0, 0))[0]), uid)
            life = first(self.units[uid][1], "uhpm")
            self.assertIsNotNone(life, uid)
            self.assertEqual((int(life) + int(self.mana(uid)[0] + mana)) // 15, (int(life) + int(mana)) // 15, uid)

    def test_bosses_without_mana(self):
        for uid in sorted(BOSSES):
            self.assertEqual(self.mana(uid), (0, 0, 0), uid)


if __name__ == "__main__":
    unittest.main()
