"""In-game autotests.

prepare: build war3map.lua plus autotest/ modules into .autotest/map (a copy of map/) and pack it into .autotest/restoria_autotest.w3x.
         --bench builds the balance bench (autotest/bench_order.txt) instead of the tests.
run:     launch Warcraft III on the packaged .w3x, wait for the result file the harness writes, stop the game, print results;
         BENCH rows also go to .autotest/bench_results.csv and .autotest/bench_<kind>.csv.
"""
import argparse
import ctypes
import os
import re
import secrets
import shutil
import subprocess
import sys
import time
from pathlib import Path

import mpq
import objedit
from build import build, check_sources, luac_check, read_order
from lint import find_problems

ROOT = Path(__file__).resolve().parent.parent
AUTOTEST = ROOT / "autotest"
WORK = ROOT / ".autotest"
MAP_COPY = WORK / "map"
DEFAULT_W3X = WORK / "restoria_autotest.w3x"
DEFAULT_GAME = (
    "/Applications/Warcraft III/_retail_/x86_64/Warcraft III.app/Contents/MacOS/Warcraft III"
    if sys.platform == "darwin"
    else r"C:\Games\Warcraft III\_retail_\x86_64\Warcraft III.exe"
)
RESULT_NAME = "restoria_autotest.txt"
SAVE_ROOT = "RestoriaORPG_autotest"
SAVE_NONCE = WORK / "save_nonce.txt"


def documents_dir():
    if os.name == "nt":
        buf = ctypes.create_unicode_buffer(260)
        ctypes.windll.shell32.SHGetFolderPathW(None, 5, None, 0, buf)
        return Path(buf.value)
    return Path.home() / "Documents"


def custom_map_data():
    if sys.platform == "darwin":
        return Path.home() / "Library" / "Application Support" / "Blizzard" / "Warcraft III" / "CustomMapData"
    return documents_dir() / "Warcraft III" / "CustomMapData"


def result_file():
    return custom_map_data() / RESULT_NAME


def clear_save_folder():
    """Remove this build's own save folder (never the player's RestoriaORPG saves) and the parent once empty."""
    if not SAVE_NONCE.exists():
        return
    nonce = SAVE_NONCE.read_text(encoding="utf-8").strip()
    if not re.fullmatch(r"[0-9a-f]{8}", nonce):
        return
    parent = custom_map_data() / SAVE_ROOT
    folder = parent / nonce
    if folder.parent == parent and folder.exists():
        shutil.rmtree(folder)
    if parent.exists() and not any(parent.iterdir()):
        parent.rmdir()


def read_autotest_order(name="build_order.txt"):
    entries = []
    for raw in (AUTOTEST / name).read_text(encoding="utf-8").splitlines():
        line = raw.split("#", 1)[0].strip()
        if line:
            entries.append(line)
    return entries


def selection_header(args, nonce):
    lines = [f'AT_SaveRoot = "{SAVE_ROOT}\\\\{nonce}"']
    if args.only:
        names = [n.strip() for n in args.only.split(",") if n.strip()]
        lines.append("AT_Only = {" + ", ".join(f'["{n}"] = true' for n in names) + "}")
    if args.fast:
        lines.append("AT_SkipSlow = true")
    if args.players:
        if not args.bench:
            sys.exit("--players needs --bench")
        lines.append(f"AT_Players = {args.players}")
    for flag, name in ((args.boss_hp, "AT_BossHp"), (args.hostile_damage, "AT_HostileDamage")):
        if flag:
            if not args.bench:
                sys.exit("--boss-hp and --hostile-damage need --bench")
            lines.append(f"{name} = {flag}")
    return "".join(line + "\n" for line in lines)


# Base ability -> (order string, how the bench casts it); passive bases are never ordered.
BENCH_ORDERS = {
    "AHtb": ("thunderbolt", "enemy"), "ANab": ("acidbomb", "enemy"), "AOcl": ("chainlightning", "enemy"),
    "ACdc": ("deathcoil", "enemy"), "Acri": ("cripple", "enemy"), "AEer": ("entanglingroots", "enemy"),
    "ANso": ("soulburn", "enemy"), "AEsh": ("shadowstrike", "enemy"),
    "Acht": ("howlofterror", "self"), "ANht": ("howlofterror", "self"), "Absk": ("berserk", "self"),
    "Aroa": ("roar", "self"), "AOws": ("stomp", "self"), "AOwk": ("windwalk", "self"), "AEfk": ("fanofknives", "self"),
    "AHhb": ("holybolt", "heal"), "AOhw": ("healingwave", "heal"), "Arej": ("rejuvination", "heal"),
    "Ainf": ("innerfire", "buff"), "ANmr": ("mindrot", "buff"),
    "AHad": (None, "passive"), "AOcr": (None, "passive"), "Ansk": (None, "passive"), "Aamk": (None, "passive"),
    "AHab": (None, "passive"), "AOae": (None, "passive"), "ACac": (None, "passive"),
}


def first_value(fields, field):
    return fields.get((field, 1))


def bench_skill_table():
    """BenchSkills from map/war3map.w3a: order and cast kind per custom ability, from its base ability."""
    _, f = objedit.load(str(ROOT / "map" / "war3map.w3a"))
    rows = []
    for o in f.objects():
        if o.table == "orig":
            continue
        base = objedit.show_id(o.oid)
        fs = objedit.fields(f, o)
        if base == "ANcl" and first_value(fs, "Ncl2") == 1 and first_value(fs, "Ncl6"):
            targets = first_value(fs, "atar") or ""
            friendly = "enemies" not in targets and ("friend" in targets or "allies" in targets)
            order, kind = first_value(fs, "Ncl6"), "heal" if friendly else "enemy"
        elif base in BENCH_ORDERS:
            order, kind = BENCH_ORDERS[base]
        else:
            continue
        # Negative Rejuvenation burns an enemy; negative Mind Rot gives mana to an ally.
        if base == "Arej" and (first_value(fs, "Rej1") or 0) < 0:
            kind = "enemy"
        if base == "ANmr" and (first_value(fs, "Nmr1") or 0) >= 0:
            kind = "enemy"
        order_text = f'"{order}"' if order else "nil"
        rows.append(f'\t["{objedit.show_id(o.nid)}"] = {{order = {order_text}, kind = "{kind}", base = "{base}"}},')
    return "BenchSkills = {\n" + "\n".join(rows) + "\n}\n"


def prepare(args):
    entries = read_order()
    errors = check_sources(entries)
    if errors:
        sys.exit("\n".join(errors))
    clear_save_folder()
    nonce = secrets.token_hex(4)
    text = build(entries) + selection_header(args, nonce)
    if args.bench:
        text += bench_skill_table()
    for p in read_autotest_order("bench_order.txt" if args.bench else "build_order.txt"):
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
    files = mpq.pack(MAP_COPY, DEFAULT_W3X)
    SAVE_NONCE.write_text(nonce, encoding="utf-8")
    print(f"prepared {MAP_COPY} and packed {len(files)} files into {DEFAULT_W3X}")
    print("next: python -u tools/autotest.py run")


def game_window(pid):
    if os.name != "nt":
        return None
    user32 = ctypes.windll.user32
    found = []
    proto = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)

    def callback(hwnd, _):
        owner = ctypes.c_ulong()
        user32.GetWindowThreadProcessId(ctypes.c_void_p(hwnd), ctypes.byref(owner))
        if owner.value == pid and user32.IsWindowVisible(ctypes.c_void_p(hwnd)):
            found.append(hwnd)
        return True

    user32.EnumWindows(proto(callback), 0)
    return found[0] if found else None


def mac_activate(pid, keystroke=False):
    script = f'tell application "System Events" to set frontmost of (first process whose unix id is {pid}) to true'
    if keystroke:
        script += '\ndelay 0.3\ntell application "System Events" to key code 49'
    subprocess.run(["osascript", "-e", script], capture_output=True)


def keep_focus(pid):
    if sys.platform == "darwin":
        mac_activate(pid)
        return
    hwnd = game_window(pid)
    if hwnd is None:
        return
    user32 = ctypes.windll.user32
    if user32.GetForegroundWindow() != hwnd:
        if user32.IsIconic(ctypes.c_void_p(hwnd)):
            user32.ShowWindow(ctypes.c_void_p(hwnd), 9)
        user32.SetForegroundWindow(ctypes.c_void_p(hwnd))


def press_space(pid):
    """The loading screen waits for a key press; send Space to the game's window."""
    if sys.platform == "darwin":
        mac_activate(pid, keystroke=True)
        return
    hwnd = game_window(pid)
    if hwnd is None:
        return
    user32 = ctypes.windll.user32
    user32.SetForegroundWindow(ctypes.c_void_p(hwnd))
    time.sleep(0.3)
    user32.keybd_event(0x20, 0, 0, 0)
    time.sleep(0.08)
    user32.keybd_event(0x20, 0, 2, 0)


def parse_results(path):
    raw = path.read_text(encoding="utf-8", errors="replace")
    return re.findall(r'call Preload\( "(.*)" \)', raw)


def joined(lines):
    """AT_Log splits lines over 200 characters into a line plus "  "-prefixed continuations."""
    out = []
    for line in lines:
        if line.startswith("  ") and out:
            out[-1] += line[2:]
        else:
            out.append(line)
    return out


def write_bench(lines):
    rows = [l[len("BENCH,"):] for l in joined(lines) if l.startswith("BENCH,")]
    if not rows:
        return
    heads = {}
    for l in joined(lines):
        if l.startswith("BENCHHEAD,"):
            kind, cols = l[len("BENCHHEAD,"):].split(",", 1)
            heads[kind] = cols
    (WORK / "bench_results.csv").write_text("".join(r + "\n" for r in rows), encoding="utf-8")
    by_kind = {}
    for r in rows:
        kind, rest = r.split(",", 1)
        by_kind.setdefault(kind, []).append(rest)
    for kind, kind_rows in by_kind.items():
        head = heads.get(kind)
        body = ([head] if head else []) + kind_rows
        (WORK / f"bench_{kind}.csv").write_text("".join(r + "\n" for r in body), encoding="utf-8")
    print(f"bench: {len(rows)} rows -> {WORK / 'bench_results.csv'}")


def preload_strings(path):
    return re.findall(r'^\tcall Preload\( "(.*)" \)$', path.read_text(encoding="utf-8", errors="replace"), re.M)


def disk_checks(lines):
    """INFO DISKCHECK <path under CustomMapData>|manual=<code> or |raw=<text>: check a file a test wrote, before the folder goes."""
    failed = 0
    for line in joined(lines):
        m = re.match(r"INFO DISKCHECK (.+?)\|(manual|raw)=(.*)$", line)
        if not m:
            continue
        rel, kind, expected = m.groups()
        # Preload doubles backslashes in the result file.
        rel = rel.replace("\\\\", "\\")
        path = custom_map_data().joinpath(*rel.split("\\"))
        if not path.exists():
            print(f"DISKCHECK FAIL {rel}: no file")
            failed += 1
            continue
        strings = preload_strings(path)
        if kind == "manual":
            got, on = [], False
            for text in strings:
                if text.startswith("Manual load: -load "):
                    got, on = [text[len("Manual load: -load "):]], True
                elif on and text.startswith("  "):
                    got.append(text[2:])
                else:
                    on = False
            value = "".join(got)
        else:
            value = "".join(strings)
        longest = max((len(t) for t in strings), default=0)
        if value == expected:
            print(f"DISKCHECK ok {rel} ({kind}, longest Preload string {longest})")
        else:
            print(f"DISKCHECK FAIL {rel} ({kind}): expected {expected!r}, got {value!r}")
            failed += 1
    return failed


def timing_report(lines, wall):
    times = []
    for line in joined(lines):
        m = re.match(r"(?:PASS|FAIL) (\S+) \((\d+\.\d) s\)", line)
        if m:
            times.append((float(m.group(2)), m.group(1)))
    if not times:
        return
    total = sum(t for t, _ in times)
    ratio = f", {wall:.0f} s wall (game time x{total / wall:.2f})" if wall else ""
    print(f"timing: {len(times)} tests, {total:.0f} s game{ratio}; slowest:")
    for t, name in sorted(times, reverse=True)[:15]:
        print(f"  {t:6.1f}  {name}")


def run(args):
    w3x = Path(args.w3x).resolve()
    if not w3x.exists():
        sys.exit(f"missing {w3x}")
    out = result_file()
    if out.exists():
        out.unlink()
    clear_save_folder()
    game = os.environ.get("RESTORIA_WC3", DEFAULT_GAME)
    proc = subprocess.Popen([game, "-launch", "-windowmode", "windowed", "-loadfile", str(w3x)])
    print(f"started game pid={proc.pid}", flush=True)
    started = time.time()
    deadline = started + args.timeout
    last_press = 0.0
    last_focus = 0.0
    lines = []
    shown = 0
    begun = ended = None
    try:
        while time.time() < deadline:
            if proc.poll() is not None:
                print(f"game exited with code {proc.returncode}")
                break
            now = time.time()
            if not out.exists() and now - started > 30 and now - last_press > 10:
                press_space(proc.pid)
                last_press = now
            # A single-player game pauses whenever its window loses focus, so take it back.
            if out.exists() and now - last_focus > 3:
                keep_focus(proc.pid)
                last_focus = now
            if out.exists():
                try:
                    lines = parse_results(out)
                except OSError:
                    pass
                for line in lines[shown:]:
                    print(line, flush=True)
                shown = len(lines)
                if begun is None and any(l.startswith("BEGIN ") for l in lines):
                    begun = now
                if any(l.startswith("DONE ") for l in lines):
                    ended = now
                    break
            time.sleep(1)
        else:
            print(f"timeout after {args.timeout}s")
    finally:
        if not args.keep and proc.poll() is None:
            proc.kill()
            proc.wait()
            print("game stopped")
        disk_failed = disk_checks(lines)
        if not args.keep:
            clear_save_folder()
    write_bench(lines)
    timing_report(lines, ended - begun if begun and ended else None)
    done =[l for l in lines if l.startswith("DONE ")]
    if not done:
        sys.exit(2)
    ok = re.search(r"failed=0 luaerrors=0", done[-1]) is not None and not disk_failed
    sys.exit(0 if ok else 1)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="cmd", required=True)
    prep = sub.add_parser("prepare")
    prep.add_argument("--only", help="comma-separated test names (boot and pick_human always run)")
    prep.add_argument("--fast", action="store_true", help="skip tests marked {slow = true}")
    prep.add_argument("--bench", action="store_true", help="build the balance bench instead of the tests (run it with --timeout 2400)")
    prep.add_argument("--players", type=int, choices=range(1, 8), help="with --bench: Difficulty and boss HP as for N playing users")
    prep.add_argument("--boss-hp", type=float, help="with --bench: what-if Difficulty boss HP factor for the benched player count")
    prep.add_argument("--hostile-damage", type=float, help="with --bench: what-if Difficulty hostile damage factor for the benched player count")
    prep.set_defaults(func=prepare)
    p = sub.add_parser("run")
    p.add_argument("w3x", nargs="?", default=str(DEFAULT_W3X))
    p.add_argument("--timeout", type=int, default=900)
    p.add_argument("--keep", action="store_true", help="leave the game running after the results")
    p.set_defaults(func=run)
    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
