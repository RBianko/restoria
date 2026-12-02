import os
import re
import sys

import vault_common

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
VAULT = os.path.join(ROOT, "Restoria ORPG")

COMMENT = re.compile(r"%%\s*claude:\s*(.*?)\s*%%", re.S | re.I)
CODE = re.compile(r"```.*?```|`[^`\n]*`", re.S)
ATTRS = r'((?:[A-Za-z][\w-]*="[^"{}\n]*"[ \t]*)*)'
CRITIC_COMMENT = re.compile(r"\{" + ATTRS + r">>(.*?)<<\}", re.S)
SUGGESTION = re.compile(r"\{" + ATTRS + r"(\+\+|--|~~)")
CLAUDE_AUTHOR = re.compile(r'author="claude"', re.I)
TASK = re.compile(r"^\s*[-*] \[( |/)\] (.*#claude\b.*)$", re.I)


def scan():
    found = []
    for folder, dirs, files in os.walk(VAULT):
        dirs[:] = [d for d in dirs if not d.startswith(".")]
        for name in sorted(files):
            if not name.endswith(".md"):
                continue
            path = os.path.join(folder, name)
            rel = os.path.relpath(path, VAULT)
            with open(path, encoding="utf-8") as f:
                text = CODE.sub(lambda m: re.sub(r"[^\n]", " ", m.group(0)), f.read())
            for m in COMMENT.finditer(text):
                if not m.group(1).strip():
                    continue
                line = text.count("\n", 0, m.start()) + 1
                found.append((rel, line, "comment", " ".join(m.group(1).split())))
            for m in CRITIC_COMMENT.finditer(text):
                body = " ".join(m.group(2).split())
                if body and not CLAUDE_AUTHOR.search(m.group(1)):
                    line = text.count("\n", 0, m.start()) + 1
                    found.append((rel, line, "comment", body))
            pending = len(SUGGESTION.findall(text))
            if pending:
                found.append((rel, 0, "pending suggestions", "%d not yet accepted or rejected" % pending))
            for i, row in enumerate(text.split("\n"), 1):
                m = TASK.match(row)
                if m:
                    kind = "in progress" if m.group(1) == "/" else "task"
                    found.append((rel, i, kind, m.group(2).strip()))
    for rel, key, from_map, current in vault_common.find_owner_edits():
        found.append((rel, 0, "edit of map data", "%s: map %s -> wanted %s" % (key, from_map, current)))
    return found


def main():
    found = scan()
    if not found:
        return
    out = ["Open notes for Claude in the Obsidian vault (Restoria ORPG/), %d:" % len(found)]
    for rel, line, kind, text in found:
        out.append("- [%s] %s:%d — %s" % (kind, rel, line, text))
    out.append("Rules: CLAUDE.md, section \"Vault notes for Claude\".")
    sys.stdout.write("\n".join(out) + "\n")


if __name__ == "__main__":
    main()
