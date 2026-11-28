"""In-game autotests.

prepare: build war3map.lua plus autotest/ modules into .autotest/map (a copy of map/), ready for wc3-forge map_save_as.
run:     launch Warcraft III on the packaged .w3x, wait for the result file the harness writes, stop the game, print results.
"""
import argparse
import ctypes
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

from build import build, check_sources, luac_check, read_order
from lint import find_problems

ROOT = Path(__file__).resolve().parent.parent
AUTOTEST = ROOT / "autotest"
WORK = ROOT / ".autotest"
MAP_COPY = WORK / "map"
DEFAULT_W3X = WORK / "restoria_autotest.w3x"
DEFAULT_GAME = r"C:\Games\Warcraft III\_retail_\x86_64\Warcraft III.exe"
RESULT_NAME = "restoria_autotest.txt"


def documents_dir():
    if os.name == "nt":
        buf = ctypes.create_unicode_buffer(260)
        ctypes.windll.shell32.SHGetFolderPathW(None, 5, None, 0, buf)
        return Path(buf.value)
    return Path.home() / "Documents"


def result_file():
    return documents_dir() / "Warcraft III" / "CustomMapData" / RESULT_NAME


def read_autotest_order():
    entries = []
    for raw in (AUTOTEST / "build_order.txt").read_text(encoding="utf-8").splitlines():
        line = raw.split("#", 1)[0].strip()
        if line:
            entries.append(line)
    return entries


def prepare(_args):
    entries = read_order()
    errors = check_sources(entries)
    if errors:
        sys.exit("\n".join(errors))
    text = build(entries)
    for p in read_autotest_order():
        part = (AUTOTEST / p).read_text(encoding="utf-8")
        text += part if part.endswith("\n") else part + "\n"
    if not luac_check(text):
        sys.exit(1)
    problems = find_problems(text)
    if problems:
        sys.exit("\n".join(problems))
    if MAP_COPY.exists():
        shutil.rmtree(MAP_COPY)
    shutil.copytree(ROOT / "map", MAP_COPY)
    (MAP_COPY / "war3map.lua").write_text(text, encoding="utf-8", newline="\n")
    print(f"prepared {MAP_COPY}")
    print(f"next: wc3-forge map_open {MAP_COPY}, map_save_as {DEFAULT_W3X}, map_open {ROOT / 'map'}")


def parse_results(path):
    raw = path.read_text(encoding="utf-8", errors="replace")
    return re.findall(r'call Preload\( "(.*)" \)', raw)


def run(args):
    w3x = Path(args.w3x).resolve()
    if not w3x.exists():
        sys.exit(f"missing {w3x}")
    out = result_file()
    if out.exists():
        out.unlink()
    game = os.environ.get("RESTORIA_WC3", DEFAULT_GAME)
    proc = subprocess.Popen([game, "-launch", "-windowmode", "windowed", "-loadfile", str(w3x)])
    print(f"started game pid={proc.pid}", flush=True)
    deadline = time.time() + args.timeout
    lines = []
    shown = 0
    try:
        while time.time() < deadline:
            if proc.poll() is not None:
                print(f"game exited with code {proc.returncode}")
                break
            if out.exists():
                try:
                    lines = parse_results(out)
                except OSError:
                    pass
                for line in lines[shown:]:
                    print(line, flush=True)
                shown = len(lines)
                if any(l.startswith("DONE ") for l in lines):
                    break
            time.sleep(1)
        else:
            print(f"timeout after {args.timeout}s")
    finally:
        if not args.keep and proc.poll() is None:
            proc.kill()
            proc.wait()
            print("game stopped")
    done = [l for l in lines if l.startswith("DONE ")]
    if not done:
        sys.exit(2)
    ok = re.search(r"failed=0 luaerrors=0", done[-1]) is not None
    sys.exit(0 if ok else 1)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="cmd", required=True)
    sub.add_parser("prepare").set_defaults(func=prepare)
    p = sub.add_parser("run")
    p.add_argument("w3x", nargs="?", default=str(DEFAULT_W3X))
    p.add_argument("--timeout", type=int, default=300)
    p.add_argument("--keep", action="store_true", help="leave the game running after the results")
    p.set_defaults(func=run)
    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
