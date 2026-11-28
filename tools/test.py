import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main():
    lua = next(filter(None, (shutil.which(name) for name in ("lua", "lua5.4", "lua54", "lua5.3", "lua53"))), None)
    if lua is None:
        sys.exit("lua not found: brew install lua (macOS) or scoop install lua (Windows)")
    failed = 0
    for test in sorted((ROOT / "tests").glob("*_test.lua")):
        result = subprocess.run([lua, str(test), str(ROOT)], capture_output=True, text=True)
        last = (result.stdout.strip().splitlines() or [""])[-1]
        if result.returncode == 0:
            print(f"ok   {test.name}: {last}")
        else:
            failed += 1
            print(f"FAIL {test.name}\n{result.stdout}{result.stderr}")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
