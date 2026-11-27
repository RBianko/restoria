import argparse
import re
import sys
from pathlib import Path

from build import SRC, read_order


def locate(line):
    current = 1
    for entry in read_order():
        count = (SRC / entry).read_text(encoding="utf-8").count("\n")
        if current < line <= current + count:
            return entry, line - current
        current += count
    return None


def main():
    parser = argparse.ArgumentParser(description="Map war3map.lua line numbers (e.g. from an in-game 'Lua error: war3map.lua:1234: ...') to src/ file:line.")
    parser.add_argument("lines", nargs="+", help="line numbers or whole error messages")
    args = parser.parse_args()
    for arg in args.lines:
        for number in re.findall(r"(?:war3map\.lua:)?(\d+)", arg) if not arg.isdigit() else [arg]:
            hit = locate(int(number))
            print(f"{number}: src/{hit[0]}:{hit[1]}" if hit else f"{number}: out of range")


if __name__ == "__main__":
    sys.exit(main())
