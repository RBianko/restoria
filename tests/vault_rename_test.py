import contextlib
import io
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import vault_common  # noqa: E402
import vault_items  # noqa: E402

ITEMS = vault_items.ITEMS_DIR
GENERATED = """---
type: "equipment"
rawcode: "%s"
status: "in_map"
---

%%%% generated:start %%%%
**%s** `%s`
%%%% generated:end %%%%

## Заметки

%s
"""


def generated(code, title, notes=""):
    return GENERATED % (code, title, code, notes)


class Rename(unittest.TestCase):
    def setUp(self):
        self.dir = Path(tempfile.mkdtemp())
        self.old_vault, vault_common.VAULT = vault_common.VAULT, str(self.dir)
        vault_common._state = None
        vault_common.moved_notes.clear()
        (self.dir / ITEMS).mkdir(parents=True)
        self.write(f"{ITEMS}/Bandit's axe.md", generated("I028", "Bandit's axe (20th level)", "Owner: buff it."))
        self.write(f"{ITEMS}/The Wolfern Trophy.md", generated("I02L", "The Wolfern Trophy"))
        self.write(f"{ITEMS}/Outlaw Boots Recipe.md", generated("I01M", "[Recipe] Outlaw Boots (10th level)"))
        self.write(f"{ITEMS}/Wooden Shield.md", generated("I009", "Wooden Shield (5th level)"))
        self.write(f"{ITEMS}/Old Draft.md", "---\nrawcode: \"I02B\"\nstatus: draft\n---\n\nhand text\n")
        self.write(f"{ITEMS}/Taken.md", generated("I00A", "Lost Ring"))
        self.write(f"{ITEMS}/The Lost Ring.md", generated("I00A", "The Lost Ring"))
        self.write("1 Обзор/Overview.md", "See [[Bandit's axe]], [[bandit's axe|топор]], ![[3 Предметы/Предметы/Bandit's axe#Рецепт]],\n"
                   "[[The Wolfern Trophy]] and [[The Wolfern Trophy Extra]], [[Outlaw Boots Recipe.md|scroll]].\n")
        self.write(".obsidian/workspace.md", "[[Bandit's axe]]")
        self.write(".generated.json", json.dumps({f"{ITEMS}/Bandit's axe.md": {"level": "20"}}))
        self.names = {"I028": "Bandit's Axe", "I02L": "Wolfern Trophy", "I01M": "Robber's Boots Recipe",
                      "I009": "Wooden Shield", "I02B": "Warlord's Breastplate", "I00A": "Taken"}

    def tearDown(self):
        vault_common.VAULT = self.old_vault
        vault_common._state = None
        vault_common.moved_notes.clear()
        shutil.rmtree(self.dir)

    def write(self, rel, text):
        path = self.dir / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def read(self, rel):
        return (self.dir / rel).read_text(encoding="utf-8")

    def move(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            moves = vault_items.move_renamed(self.names)
        self.assertIn("rename skipped, both notes exist", out.getvalue())
        return moves

    def notes(self):
        return sorted(os.listdir(self.dir / ITEMS))

    def check_moved(self):
        self.assertEqual(self.notes(), ["Bandit's Axe.md", "Old Draft.md", "Robber's Boots Recipe.md", "Taken.md",
                                        "The Lost Ring.md", "Wolfern Trophy.md", "Wooden Shield.md"])
        self.assertEqual(self.read(f"{ITEMS}/Bandit's Axe.md"), generated("I028", "Bandit's axe (20th level)", "Owner: buff it."))
        self.assertEqual(self.read("1 Обзор/Overview.md"),
                         "See [[Bandit's Axe]], [[Bandit's Axe|топор]], ![[3 Предметы/Предметы/Bandit's Axe#Рецепт]],\n"
                         "[[Wolfern Trophy]] and [[The Wolfern Trophy Extra]], [[Robber's Boots Recipe|scroll]].\n")
        self.assertEqual(self.read(".obsidian/workspace.md"), "[[Bandit's axe]]")
        self.assertEqual(vault_common.load_state(), {f"{ITEMS}/Bandit's Axe.md": {"level": "20"}})

    def test_renamed_notes_move_with_their_text_and_links(self):
        moves = self.move()
        self.assertEqual(moves, {"Bandit's axe": "Bandit's Axe", "The Wolfern Trophy": "Wolfern Trophy",
                                 "Outlaw Boots Recipe": "Robber's Boots Recipe"})
        self.check_moved()

    def test_tracked_notes_move_in_git(self):
        if shutil.which("git") is None:
            self.skipTest("git not found")
        git = ["git", "-c", "user.name=t", "-c", "user.email=t@t", "-c", "core.ignorecase=true"]
        subprocess.run(["git", "init", "-q"], cwd=self.dir, check=True)
        subprocess.run(git + ["add", "."], cwd=self.dir, check=True)
        subprocess.run(git + ["commit", "-qm", "init"], cwd=self.dir, check=True)
        self.move()
        self.check_moved()
        tracked = subprocess.run(["git", "-c", "core.quotepath=false", "ls-files", ITEMS], cwd=self.dir, capture_output=True, text=True).stdout
        self.assertIn(f"{ITEMS}/Bandit's Axe.md", tracked)
        self.assertNotIn(f"{ITEMS}/Bandit's axe.md", tracked)
        self.assertIn(f"{ITEMS}/Wolfern Trophy.md", tracked)

    def test_second_run_moves_nothing(self):
        self.move()
        self.assertEqual(self.move(), {})


if __name__ == "__main__":
    unittest.main(verbosity=1)
