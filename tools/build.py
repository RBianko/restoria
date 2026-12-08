import argparse
import re
import shutil
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_buffs
import gen_item_values
import gen_placed
from lint import find_problems

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
ORDER = SRC / "build_order.txt"
OUT = ROOT / "map" / "war3map.lua"
PRESERVE_MARKER = "-- WC3FORGE_PRESERVE_SCRIPT"


def read_order():
    entries = []
    for raw in ORDER.read_text(encoding="utf-8").splitlines():
        line = raw.split("#", 1)[0].strip()
        if line:
            entries.append(line)
    return entries


def check_sources(entries):
    errors = []
    listed = Counter(entries)
    errors += [f"listed twice in build_order.txt: {p}" for p, n in listed.items() if n > 1]
    on_disk = {p.relative_to(SRC).as_posix() for p in SRC.rglob("*.lua")}
    errors += [f"missing file: {p}" for p in listed if p not in on_disk]
    errors += [f"not in build_order.txt: {p}" for p in sorted(on_disk - set(listed))]
    defined = {}
    for p in entries:
        if p not in on_disk:
            continue
        for m in re.finditer(r"^function ([\w.:]+)\s*\(", (SRC / p).read_text(encoding="utf-8"), re.M):
            name = m.group(1)
            if name in defined:
                errors.append(f"function {name} defined in both {defined[name]} and {p}")
            defined[name] = p
    return errors


def build(entries):
    parts = [PRESERVE_MARKER + "\n"]
    for p in entries:
        text = (SRC / p).read_text(encoding="utf-8")
        if not text.endswith("\n"):
            text += "\n"
        parts.append(text)
    return "".join(parts)


def luac_check(text):
    luac = next(filter(None, (shutil.which(name) for name in ("luac", "luac5.4", "luac54", "luac5.3", "luac53"))), None)
    if not luac:
        print("warning: luac not found, syntax not checked (brew install lua)", file=sys.stderr)
        return True
    with tempfile.NamedTemporaryFile("w", suffix=".lua", encoding="utf-8", delete=False) as f:
        f.write(text)
        tmp = f.name
    result = subprocess.run([luac, "-p", tmp], capture_output=True, text=True)
    Path(tmp).unlink()
    if result.returncode != 0:
        print(result.stderr.replace(tmp, "war3map.lua"), file=sys.stderr)
        return False
    return True


def main():
    parser = argparse.ArgumentParser(description="Build map/war3map.lua from src/ in src/build_order.txt order.")
    parser.add_argument("--check", action="store_true", help="fail if map/war3map.lua differs from a fresh build")
    args = parser.parse_args()

    warnings = []
    try:
        placed = gen_placed.generate(warnings=warnings)
        placed.update(gen_buffs.generate())
        placed.update(gen_item_values.generate())
    except (gen_placed.PlacedError, gen_buffs.BuffError) as e:
        sys.exit(str(e))
    for line in warnings:
        print(line, file=sys.stderr)
    if args.check:
        stale = gen_placed.stale(placed)
        if stale:
            sys.exit("stale against map/: " + ", ".join(stale) + " (run python3 tools/build.py)")
    else:
        for rel in gen_placed.write(placed):
            print(f"generated {rel} from map/")

    entries = read_order()
    errors = check_sources(entries)
    if errors:
        print("\n".join(errors), file=sys.stderr)
        sys.exit(1)
    text = build(entries)
    if not luac_check(text):
        sys.exit(1)
    problems = find_problems(text)
    if problems:
        print("\n".join(problems), file=sys.stderr)
        sys.exit(1)

    if args.check:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != text:
            print("map/war3map.lua is out of date: run python3 tools/build.py", file=sys.stderr)
            sys.exit(1)
        print("map/war3map.lua is up to date")
        return

    OUT.write_text(text, encoding="utf-8", newline="\n")
    print(f"built map/war3map.lua from {len(entries)} files, {text.count(chr(10))} lines")


if __name__ == "__main__":
    main()
