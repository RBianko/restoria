"""Bring an owner's World Editor save into map/ and regenerate the script side.

usage: python3 -I tools/we_sync.py <owner_save.w3x> [--dry-run]

Copies every file of the save except war3map.lua over map/ (files the save no longer has are removed), runs
tools/build.py (which regenerates src/generated/ from map/) and the plain tests, then prints the typed diffs
against HEAD. --dry-run writes nothing to map/ or src/ and prints the same diffs against the current map/.
Refuses a dirty map/ or src/generated/; exits non-zero on a file World Editor does not write or a failing step,
and then prints how to roll map/ back.
"""
import argparse
import fnmatch
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_buffs
import gen_item_values
import gen_placed
import mpq

ROOT = Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
SCRIPT = "war3map.lua"
OBJECT_EXTS = ("w3a", "w3b", "w3d", "w3h", "w3q", "w3t", "w3u")
WE_FILES = {f"war3map.{ext}" for ext in OBJECT_EXTS + (
    "w3e", "w3i", "wtg", "wct", "wts", "lua", "shd", "mmp", "wpm", "doo", "w3r", "w3c", "w3s", "imp", "w3grp", "w3l")}
WE_FILES |= {f"war3mapskin.{ext}" for ext in OBJECT_EXTS}
WE_FILES |= {"war3mapunits.doo", "war3mapmisc.txt", "war3mapskin.txt", "war3mapextra.txt", "war3mappreview.tga",
             "war3mapmap.blp", "war3mapmap.tga", "conversation.json"}
ARCHIVE_META = ("(listfile)", "(attributes)", "(signature)")
TYPED = {"war3mapunits.doo": "units_diff.py", "war3map.doo": "doodads_diff.py", "war3map.w3r": "regions_diff.py",
         "war3map.w3e": "terrain_diff.py"}
ORIGINALS = "restoria_orpg_v0.9_alfa*.w3x"


class SyncError(Exception):
    pass


def git(root, *args):
    return subprocess.run(["git", "-C", str(root), *args], capture_output=True, check=True).stdout


def imported_paths(imp):
    if len(imp) < 8:
        return set()
    _version, count = struct.unpack_from("<2I", imp, 0)
    p, out = 8, set()
    for _ in range(count):
        end = imp.index(b"\0", p + 1)
        path = imp[p + 1:end].decode("utf-8", "replace").replace("\\", "/")
        if imp[p] in (5, 8) and not path.lower().startswith("war3mapimported/"):
            path = "war3mapImported/" + path
        out.add(path.lower())
        p = end + 1
    return out


def safe_name(name):
    parts = name.replace("\\", "/").split("/")
    return name and ":" not in name and all(part not in ("", ".", "..") for part in parts)


def read_save(path):
    archive = mpq.Archive(str(path))
    files = archive.files()
    meta = sum(1 for name in ARCHIVE_META if archive.read(name) is not None and name not in files)
    unlisted = archive.used_blocks() - len(files) - meta
    if unlisted > 0:
        raise SyncError(f"{path.name}: {unlisted} file(s) are not in the archive's listfile")
    out = {}
    for name, data in files.items():
        if name in ARCHIVE_META:
            continue
        if not safe_name(name):
            raise SyncError(f"{path.name}: unsafe file name {name!r}")
        out[name.replace("\\", "/")] = data
    return out


def tracked_map_files(root):
    return [name[len("map/"):] for name in git(root, "ls-files", "-z", "map").decode("utf-8").split("\0") if name]


def plan(save, root=ROOT):
    expected = WE_FILES | imported_paths(save.get("war3map.imp", b""))
    unexpected = sorted(name for name in save if name.lower() not in expected)
    tracked = {name.lower(): name for name in tracked_map_files(root)}
    added, changed, same = [], [], []
    for name in sorted(save):
        if name.lower() == SCRIPT or name in unexpected:
            continue
        current = tracked.get(name.lower())
        if current is None:
            added.append(name)
        elif (root / "map" / current).read_bytes() != save[name]:
            changed.append((name, current))
        else:
            same.append((name, current))
    in_save = {n.lower() for n in save}
    removed = sorted(name for low, name in tracked.items() if low != SCRIPT and low not in in_save)
    return unexpected, added, changed, removed, same


def run_step(root, title, cmd, ok_codes=(0,)):
    print(f"\n== {title}")
    r = subprocess.run(cmd, cwd=root, capture_output=True, text=True, encoding="utf-8", errors="replace")
    out = (r.stdout + r.stderr).rstrip()
    if out:
        print(out)
    if r.returncode not in ok_codes or "Traceback (most recent call last)" in r.stderr:
        print(f"FAILED: {' '.join(cmd)} (exit {r.returncode})")
        return False
    return True


def typed_diffs(root, old_dir, new_dir, names, objects_cmd):
    ok = True
    py = [sys.executable, "-I"]
    exts = sorted({e for e in OBJECT_EXTS for n in names if n.lower() in (f"war3map.{e}", f"war3mapskin.{e}")})
    if exts:
        ok &= objects_cmd(exts)
    for name in names:
        script = TYPED.get(name.lower())
        if script and (old_dir / name).exists() and (new_dir / name).exists():
            ok &= run_step(root, f"{name}: {script}", py + [str(TOOLS / "we_import" / script), str(old_dir / name),
                                                             str(new_dir / name)])
    return ok


def rollback_hint(added):
    print("\nto undo the sync:")
    print("  git checkout -- map src/generated")
    for name in added:
        print(f'  rm "map/{name}"')


def dry_run(root, scratch, changed):
    names = [m for _, m in changed]
    ok = typed_diffs(root, root / "map", scratch, names, lambda exts: all([
        run_step(root, f"objects: objedit diff {ext}", [sys.executable, "-I", str(TOOLS / "objedit.py"), "diff",
                                                       str(root / "map" / f"war3map.{ext}"),
                                                       str(scratch / f"war3map.{ext}")], ok_codes=(0, 1))
        for ext in exts if (root / "map" / f"war3map.{ext}").exists() and (scratch / f"war3map.{ext}").exists()]))
    print("\n== generated script side (src/generated/)")
    try:
        warnings = []
        out = gen_placed.generate(map_dir=scratch, root=root, warnings=warnings)
        out.update(gen_buffs.generate(map_dir=scratch, root=root))
        out.update(gen_item_values.generate(map_dir=scratch))
        stale = gen_placed.stale(out, root)
        for line in warnings:
            print(line)
        print("would regenerate: " + (", ".join(stale) if stale else "nothing"))
    except (gen_placed.PlacedError, gen_buffs.BuffError) as e:
        print(f"FAILED: {e}")
        ok = False
    return ok


def main(argv=None, root=ROOT):
    ap = argparse.ArgumentParser(description="Bring a World Editor save into map/ and regenerate the script side.")
    ap.add_argument("save")
    ap.add_argument("--dry-run", action="store_true", help="print what would change; write nothing")
    args = ap.parse_args(argv)
    save_path = Path(args.save).resolve()
    if fnmatch.fnmatch(save_path.name.lower(), ORIGINALS):
        sys.exit(f"refusing {save_path.name}: the untouched originals are never synced")
    if not save_path.is_file():
        sys.exit(f"{save_path}: no such file")
    dirty = git(root, "status", "--porcelain", "--", "map", "src/generated").decode()
    if dirty:
        sys.exit("map/ or src/generated/ has uncommitted changes; commit or reset them first:\n" + dirty.rstrip())

    try:
        save = read_save(save_path)
    except (SyncError, ValueError, NotImplementedError) as e:
        sys.exit(f"cannot read {save_path.name}: {e}")
    unexpected, added, changed, removed, same = plan(save, root)
    print(f"{save_path.name}: {len(save)} files; {len(changed)} changed, {len(added)} new, {len(removed)} gone, "
          f"{len(same)} unchanged (war3map.lua is ours and is skipped)")
    for label, names in (("NEW", added), ("CHANGED", [m for _, m in changed]), ("GONE", removed)):
        for name in names:
            print(f"  {label:8}{name}")
    for s, m in changed + same:
        if s != m:
            print(f"  note: the save spells {m} as {s}; map/ keeps {m}")
    ok = True
    if unexpected:
        print("\nfiles World Editor does not write (not a map file and not in war3map.imp):")
        for name in unexpected:
            print(f"  {name}")
        if not args.dry_run:
            sys.exit(1)
        ok = False

    with tempfile.TemporaryDirectory(prefix="we_sync_") as tmp:
        scratch = Path(tmp) / "save"
        for name, data in save.items():
            out = scratch.joinpath(*name.split("/"))
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_bytes(data)

        if args.dry_run:
            ok &= dry_run(root, scratch, changed)
            print("\ndry run: map/ and src/ untouched")
            sys.exit(0 if ok else 1)

        try:
            for save_name, map_name in [(n, n) for n in added] + changed:
                target = root / "map" / map_name
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(scratch / save_name, target)
            for name in removed:
                (root / "map" / name).unlink()
        except OSError as e:
            print(f"\nFAILED while writing map/: {e}")
            rollback_hint(added)
            sys.exit(1)

        ok &= run_step(root, "build (regenerates src/generated/ from map/)", [sys.executable, str(root / "tools" / "build.py")])
        ok &= run_step(root, "plain tests", [sys.executable, str(root / "tools" / "test.py")])

        head = Path(tmp) / "head"
        names = [m for _, m in changed]
        try:
            for name in names:
                if name.lower() in TYPED:
                    (head / name).parent.mkdir(parents=True, exist_ok=True)
                    (head / name).write_bytes(git(root, "show", f"HEAD:map/{name}"))
            ok &= typed_diffs(root, head, root / "map", names, lambda exts: run_step(
                root, "objects: objedit diffgit . HEAD",
                [sys.executable, "-I", str(TOOLS / "objedit.py"), "diffgit", ".", "HEAD", ",".join(exts)],
                ok_codes=(0, 1)))
        except (OSError, subprocess.CalledProcessError) as e:
            print(f"\nFAILED while diffing: {e}")
            ok = False
    if ok:
        print("\nsynced: review git diff, then commit")
        sys.exit(0)
    print("\nsync finished with failures (see above); map/ holds the save")
    rollback_hint(added)
    sys.exit(1)


if __name__ == "__main__":
    main()
