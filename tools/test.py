import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def report(test, result):
    last = (result.stdout.strip().splitlines() or result.stderr.strip().splitlines() or [""])[-1]
    if result.returncode == 0:
        print(f"ok   {test.name}: {last}")
        return 0
    print(f"FAIL {test.name}\n{result.stdout}{result.stderr}")
    return 1


def main():
    failed = 0
    for test in sorted((ROOT / "tests").glob("*_test.py")):
        failed += report(test, subprocess.run([sys.executable, "-I", str(test)], capture_output=True, text=True))
    lua = next(filter(None, (shutil.which(name) for name in ("lua", "lua5.4", "lua54", "lua5.3", "lua53"))), None)
    if lua is None:
        sys.exit("lua not found: brew install lua (macOS) or scoop install lua (Windows)")
    for test in sorted((ROOT / "tests").glob("*_test.lua")):
        failed += report(test, subprocess.run([lua, str(test), str(ROOT)], capture_output=True, text=True))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
