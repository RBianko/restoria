import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import vault_common  # noqa: E402
import vault_items  # noqa: E402

ITEMS = vault_items.ITEMS_DIR
SHOPS = vault_items.SHOPS_DIR

ITEM = """---
type: "%s"
rawcode: "%s"
recipe:
%s
status: "in_map"
---

%%%% generated:start %%%%
**%s**
%%%% generated:end %%%%

## Заметки

%s
"""

MENTOR = """---
type: "shop"
rawcode: "h2ME"
sells:
  - "[[Level 2 Spellbook II]]"
  - "[[Level 3 Spellbook II]]"
status: "in_map"
---

%% generated:start %%
**Mentor of the Damned** `h2ME`

### Товары

| Товар | Ур. | Цена |
|---|---|---|
| [[Level 2 Spellbook II]] | 45 | 2500 |
%% generated:end %%

## Заметки

Owner: move him to the village.
"""


def item(kind, code, title, recipe, notes=""):
    return ITEM % (kind, code, "\n".join('  - "%s"' % r for r in recipe), title, notes)


class VaultState(unittest.TestCase):
    def setUp(self):
        self.dir = Path(tempfile.mkdtemp())
        self.old_vault, vault_common.VAULT = vault_common.VAULT, str(self.dir)
        vault_common._state = None
        vault_common.moved_notes.clear()
        vault_common.owner_edits.clear()

    def tearDown(self):
        vault_common.VAULT = self.old_vault
        vault_common._state = None
        vault_common.moved_notes.clear()
        vault_common.owner_edits.clear()
        shutil.rmtree(self.dir)

    def write(self, rel, text):
        path = self.dir / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def read(self, rel):
        return (self.dir / rel).read_text(encoding="utf-8")

    def state(self, data):
        self.write(".generated.json", json.dumps(data))

    def recipe_props(self, recipe):
        return {"type": "recipe", "rawcode": "I100", "recipe": recipe, "status": "in_map"}

    def test_link_rewritten_by_a_rename_is_not_an_owner_edit(self):
        self.write(f"{ITEMS}/Reinforcement Stone.md", item("material", "I020", "Reinforcement Stone", []))
        self.write(f"{ITEMS}/Cuirass Recipe.md", item("recipe", "I100", "Cuirass Recipe", ["[[Reinforcement Stone]]", "[[Leather]]"], "Owner text."))
        self.state({f"{ITEMS}/Cuirass Recipe.md": {"recipe": ["[[Reinforcement Stone]]", "[[Leather]]"]}})
        vault_items.move_renamed({"I020": "Enhancement Stone", "I100": "Cuirass Recipe"})
        self.assertIn("[[Enhancement Stone]]", self.read(f"{ITEMS}/Cuirass Recipe.md"))
        self.assertEqual(vault_common.find_owner_edits(), [])
        vault_common.write_note(f"{ITEMS}/Cuirass Recipe.md", self.recipe_props(["[[Greater Enhancement Stone]]", "[[Leather]]"]), "**Cuirass Recipe**")
        self.assertEqual(vault_common.owner_edits, [])
        text = self.read(f"{ITEMS}/Cuirass Recipe.md")
        self.assertIn('  - "[[Greater Enhancement Stone]]"', text)
        self.assertNotIn("[[Enhancement Stone]]", text)
        self.assertIn("Owner text.", text)
        self.assertEqual(vault_common.find_owner_edits(), [])

    def test_owner_edit_survives_a_rename(self):
        self.write(f"{ITEMS}/Reinforcement Stone.md", item("material", "I020", "Reinforcement Stone", []))
        self.write(f"{ITEMS}/Cuirass Recipe.md", item("recipe", "I100", "Cuirass Recipe", ["[[Reinforcement Stone]]", "[[Steel]]"]))
        self.state({f"{ITEMS}/Cuirass Recipe.md": {"recipe": ["[[Reinforcement Stone]]", "[[Leather]]"]}})
        vault_items.move_renamed({"I020": "Enhancement Stone", "I100": "Cuirass Recipe"})
        vault_common.write_note(f"{ITEMS}/Cuirass Recipe.md", self.recipe_props(["[[Greater Enhancement Stone]]", "[[Leather]]"]), "**Cuirass Recipe**")
        self.assertEqual(len(vault_common.owner_edits), 1)
        self.assertIn('  - "[[Enhancement Stone]]"\n  - "[[Steel]]"', self.read(f"{ITEMS}/Cuirass Recipe.md"))

    def test_shop_that_sells_nothing_keeps_its_note_text_without_goods(self):
        self.write(f"{SHOPS}/Mentor of the Damned.md", MENTOR)
        self.state({f"{SHOPS}/Mentor of the Damned.md": {"rawcode": "h2ME", "sells": ["[[Tier-2 Spellbook I]]", "[[Tier-2 Spellbook II]]"],
                                                          "status": "in_map", "type": "shop"}})
        units = {"h2ME": {"unam": "Mentor of the |cffffcc00Damned|r", "usei": ""}}
        vault_items.retire_shops(set(), units, {})
        text = self.read(f"{SHOPS}/Mentor of the Damned.md")
        self.assertNotIn("sells:", text)
        self.assertNotIn("Spellbook", text)
        self.assertIn('status: "not_selling"', text)
        self.assertIn("Ничего не продаёт", text)
        self.assertTrue(text.endswith("## Заметки\n\nOwner: move him to the village.\n"))
        self.assertEqual(vault_common.owner_edits, [])
        self.assertEqual(vault_common.find_owner_edits(), [])
        self.assertNotIn("sells", vault_common.load_state()[f"{SHOPS}/Mentor of the Damned.md"])

    def test_shop_kept_when_it_still_sells_and_gone_unit_is_marked(self):
        self.write(f"{SHOPS}/Mentor of the Damned.md", MENTOR)
        vault_items.retire_shops({"Mentor of the Damned.md"}, {}, {})
        self.assertEqual(self.read(f"{SHOPS}/Mentor of the Damned.md"), MENTOR)
        vault_items.retire_shops(set(), {}, {})
        self.assertIn('status: "not_in_map"', self.read(f"{SHOPS}/Mentor of the Damned.md"))


if __name__ == "__main__":
    unittest.main(verbosity=1)
