# Tools

## Map archives (`tools/mpq.py`)

Reads and writes `.w3x` archives without wc3-forge or third-party packages (tests: `tests/mpq_test.py`).
- `pack <folder> <out.w3x>`: every file under the folder except `*.bak` (`--exclude` adds patterns); MPQ v1, no 512-byte map header (as World Editor writes it), 4 KB sectors, zlib, sorted `(listfile)`, deterministic output. The game loads it (boot autotest, 2026-11-30); it does not load a map folder through `-loadfile` (drops to the menu).
- `extract <archive> <folder>`: every file named in the `(listfile)`, including World Editor's encrypted one; prints how many used blocks the listfile does not name (World Editor's `(attributes)`).
- `list <archive>`: names and sizes.

## Balance bench (`autotest/bench/`)

In-game measurement of time to kill, time to die, heal output and boss fights, built only into the autotest build (never into `map/war3map.lua`).

Run (Windows, game installed; same device rules as the autotests, ~7 min per run, do not touch the PC):
1. `python tools/autotest.py prepare --bench --players N` (`--only bench_pads` or `--only bench_bosses` for one half). `--players` makes `Difficulty.players()` return N from map init on (hostile damage, creep HP on the pads, boss HP); without it the build plays as the 1 real user. `--boss-hp X` and `--hostile-damage Y` replace the Difficulty factors of that player count for a what-if run.
2. `python -u tools/autotest.py run --timeout 2400` (`prepare` already packed `.autotest/restoria_autotest.w3x`). Rows land in `.autotest/bench_results.csv` (all rows, kind first) and `.autotest/bench_<kind>.csv` with headers (`loadout`, `ttk`, `ttd`, `heal`, `boss`, `bossseries`, `bosscasts`, `skill`, `pad`).

How it works:
- `prepare --bench` appends `autotest/bench_order.txt` (harness + `bench/data.lua` + `bench/bench.lua`) and a generated `BenchSkills` table: order string and cast kind (`enemy`, `self`, `heal`, `buff`, `passive`) of every custom ability, from its base ability in `war3map.w3a` (`BENCH_ORDERS` in `tools/autotest.py`).
- Pads: up to 32 spots in the empty areas of `BenchData.AREAS`, kept when walkable, treeless and with no unit within 1600; fights run in parallel, one per pad.
- Heroes: Player 0 units at the scenario level (XP suspended), base skills learned with skill points, profession skills at `BenchData.professionSkillLevel`, items from `BenchData.LOADOUTS` added through the `Items` dispatcher while the hero stands in as `udg_HeroPlayer[1]` (level and slot rules, item sets); `Stats.get` is wrapped the same way, so spell/heal power apply as for the player's hero.
- Rotation: every 0.1 s cast each allowed skill that is off cooldown with mana (by order id on the target, the hero or the healed ally), else attack. Casts are counted on spell effect; the test fails if an eligible skill was never cast.
- Scenarios: `bench_pads` (TTK with skills and auto only vs the zone creep of each level, the creep standing at the hero's attack range so ranged heroes open first, TTD vs 1 and 3 creeps with the hero unable to attack, Knight also with its defensive skills, heal output on a damaged Knight), `bench_bosses` (each `Boss.define` boss at home vs the parties of `BenchData.PARTIES[players]` one after another, at the boss level: three solo heroes for 1 player, tank Knight + Berserk + Enchantress for 3; other Neutral Hostile units within 1800 of the boss and in its arena are removed first; `BenchData.FOCUS` names the add the damage dealers kill first, e.g. Noaru's bird, while a party's tank stays on the boss). Owner 2026-11-30: the boss rows are not a balance reference (the bots cast on cooldown and ignore phases); balance by `--only bench_pads` for 3 players, the player count the map is designed around (3 to 7), and tune bosses after play tests.
- Damage and heal events carry no ability id, so a hero's non-attack damage and scripted heals go to its last cast skill (set on `SPELL_CAST`; a DoT tick after another cast is misattributed); `other_dmg` is creep life lost outside damage events (negative = creep regeneration). Heal HPS comes from the patient's life inflow minus its measured regeneration, so object-data heals count too.
- `BenchData.KNOWN_UNCASTABLE` (empty now) lists skills logged with zero casts instead of failing the bench. `bench_map` prints a whole-map pad survey (`MAP <y> <letters>`: P usable, w unwalkable, t trees, u units) for choosing `BenchData.AREAS`.

## `tools/objedit.py`: object data editor

wc3-forge 1.0.7 rewrites a whole object file on save and guesses value types (unreal → int/real, string → int), so object edits go through `tools/objedit.py`, or through wc3-forge followed by `objedit repair` (below). It parses the 7 object files (`w3u w3t w3b w3d w3a w3h w3q`, format versions 1–3), keeps every value as its raw stored bytes and type, and re-serializes byte-exact; only the requested entries change.

Run it with `python -I` from the repo root. The file kind comes from the extension (`--ext w3a` before the command overrides it).

| Command | Does |
| --- | --- |
| `dump <file>` | one line per modification: object, set, field, level, data pointer, type, value |
| `diff <old> <new>` | typed differences; exit 1 if any |
| `diffgit <repo> <rev> [w3a,w3u]` | typed diff of `map/war3map.*` working copy against a git revision |
| `get <file> <obj> [field] [level]` | an object's entries; `TRIGSTR_n` values also show the `war3map.wts` text |
| `set <file> <obj> <field> <level> <value>` | change one entry (preview unless `--write`) |
| `delete-field <file> <obj> <field> [level]` | remove one level, or every level when the level is omitted |
| `delete-object <file> <obj>` | remove one custom or original-modified object record |
| `copy-object <file> <obj> --ref <rev\|file\|rev:path>` | append one object record from a reference unchanged (restore a deleted object from git history); refused if the id exists |
| `new <file> <newid> <base> [--like <obj>]` | add a custom object with a stock base: empty (stock defaults) or with a copy of another object's fields from the same file; refused if the id exists |
| `apply <file> <ops.json>` | run a JSON list of `{"op": "new"\|"set"\|"delete-field", ...}` (same keys as the commands: `obj`, `base`, `like`, `field`, `level`, `type`, `value`, `data`) in one checked write; any failing op writes nothing |
| `rebase <file> <obj> <base>` | change the base (original id) of a custom object, fields untouched; delete the old base's data fields and set the new base's with `set --type --data` (A01M → `AEsh`, A00R → `Ainf`) |

Rules of `set`:
- An existing entry keeps its stored type and data pointer; `--type` that disagrees is refused (delete the field first to change its type).
- A new entry needs `--type int|real|unreal|string`. In `w3a/w3d/w3q` a new level > 0 copies the data pointer of the field's other levels, else needs `--data N`; level 0 uses data 0. Non-leveled files take level `0`.
- `--wts` edits the `war3map.wts` text a `TRIGSTR_n` value points to (the object file stays untouched; `\n` becomes the file's line ending). `--wts-file` overrides the default `war3map.wts` next to the object file.
- `--value-file <path>` reads a long value from a UTF-8 file. `--set N` / `--data N` disambiguate when several entries match.
- `<obj>` is the 4-letter id (custom new id or original id) or the full key from `dump` (`custom:A01K<-ACdc`) when the id is ambiguous.

Safety: every edit re-parses its output and compares it with the input plus exactly the intended change; any other difference aborts without writing. The input must round-trip byte-exact before it is edited, and the write is atomic (temp file + rename) and refused if the file changed on disk meanwhile.

Example:
```
python -I tools/objedit.py set map/war3map.w3a A01K aret 0 "Learn Deception of Death [|cffffcc00Level %d|r] (|cffffcc00E|r)" --type string
custom:A01K<-ACdc aret lvl=0 data=0 set=0: (absent) -> string='Learn Deception of Death [|cffffcc00Level %d|r] (|cffffcc00E|r)'
(preview; pass --write to save)
```

Ops files: `tools/objops/<block>_<ext>.json` (one op per line) are the source of truth for objects made without wc3-forge. They are applied in file order with `objedit apply map/war3map.<ext> <file> --write` and committed together with the binaries; at a merge the binaries are taken from the target branch and the ops re-applied. A `*_post_*.json` file touches objects of another branch and is applied only after that branch is merged (The Deadly Way: `deadly_way_items_post_w3u.json`, the Quartermaster `n5Q0` sell list). `tests/deadly_way_items_test.py` proves the zone's ops rebuild the committed objects on a base without them.

New objects (since 2026-11-30, tier-2 slice): `new` + `set`/`apply` build them without wc3-forge, so no type guessing and no `repair`; data pointers of ability data fields are the digit of the field id (`Eim2` data 2), as on existing objects. wc3-forge is then only needed to place units: `map_open map/` again first (it keeps object data in memory and would write its stale copy back), snapshot the object files, `units_create`, `map_save`, and check that only `war3mapUnits.doo` changed. The Lua map script creates preplaced units itself (`src/generated/units.lua`, `CreateAllUnits`), so a unit placed only in the .doo does not exist in game: add the same `CreateUnit` line to the matching player function there (facing in degrees).

Ops files as the source of truth (tier-2 batch B): `tools/objops/<name>_<ext>.json` hold every op for one object file
(`new` with an explicit `base`, then typed `set`s with data pointers, `delete-field`); a branch commits them with the
binaries, and a merge takes the binaries of the target branch and re-applies the ops in their documented order. An ops
file may only reference objects that exist on the target branch (`like`) or that earlier ops create.

Not supported: changing an entry's type or data pointer in place, and field-name/metadata lookups (fields are raw 4-letter ids such as `aret`, `atp1`, `Udc1`). Tests: `tests/objedit_test.py` (run by `python3 tools/test.py`, or alone with `python -I tests/objedit_test.py`); `tests/fixtures/forge_base.w3a` + `forge_save2.w3a` are a real wc3-forge save (two tooltip edits) and its base.

### `repair`: object edits made in wc3-forge

`repair <file> --ref <rev|file|rev:path> [--write]` undoes wc3-forge's type guessing against a reference (usually `HEAD`; a bare revision reads the same path from git):
- An entry present in both files with the same set, field, level and data pointer gets the reference's type and raw bytes back when the value is semantically equal (`int 12` = `unreal 12.0`, `int 12` = `string "12"`, `real 1.5` = `string "1.5"`, `int 5` = `string "+5"`).
- A genuinely changed value is kept but re-encoded in the reference's type (`int 210` → `unreal 210.0`, `int 13` → `string "13"`); a value the type cannot hold (`2.5` as int, `"fast"` as a number) aborts without writing.
- Objects, sets and fields are put back in the reference's order; new objects and fields go after them in wc3-forge's order. The file version is restored when the sets allow it.
- New objects and new fields take the most common type of that field id across the reference file. Field ids the reference never uses are left as wc3-forge wrote them and listed as `unknown field type`; fix those with `delete-field` + `set --type` (no WC3 metadata SLKs are readable locally).

It prints the notes, the remaining typed differences against the reference and counts (restored types/encodings, reordered, kept changes, new fields retyped, unknown fields). It is idempotent; after it `diff <ref> <file>` shows only the real edits.

Workflow for an object edit or a new object in wc3-forge:
1. Edit or create in wc3-forge, then `map_save`.
2. For each object file the save touched (the first object save rewrites all of them):
   ```
   python -I tools/objedit.py repair map/war3map.w3a --ref HEAD --write
   ```
   or all at once in PowerShell: `foreach ($e in 'w3u','w3t','w3b','w3d','w3a','w3h','w3q') { python -I tools/objedit.py repair map/war3map.$e --ref HEAD --write }`.
3. `python -I tools/objedit.py diffgit . HEAD` must show only the intended changes; fix any `unknown field type` entry by hand.
   - wc3-forge 1.0.7 writes the name, tint, scale and art fields of a new custom unit into a new `map/war3mapSkin.w3u` (and `missileart` as `ua2m`, attack 2), not into `war3map.w3u`. Create the unit in wc3-forge with no field edits, save, repair, set every field with `objedit set --type`, delete `war3mapSkin.w3u`, then `map_open map/` again so wc3-forge does not write it back.
4. Check the change in game.

New items and abilities (Frozen Valley items block, 2026-11-30): create bare objects in wc3-forge (`objects_*_create_custom` with an explicit `id` and a **stock** `base_id`; a custom id as base is stored as the base and breaks the object), no field edits, one `map_save`, `repair`, then set every field with `objedit set --type` (data pointers of ability data fields as on existing objects of the same base, e.g. `AIx4` Iagi 1 / Iint 2 / Istr 3). New objects start from the stock base's defaults: always set `iabi` (stock bases carry abilities such as `AItj`), `ipaw`, `isel`, `ilev`/`ilvo`, `icla`, and `iuse` 1 for stackable materials. The item create call returns the full field map inline (~12k tokens each); run long series from a helper agent.

## World Editor round trip (`tools/we_import/`)

The owner may edit a COPY of the map in World Editor; `map/` itself is never opened or saved there. Tried once on 2026-11-30 (terrain paint, 20 units deleted, Grif moved, one stat).

What a World Editor save does to the copy (measured):
- Every file moves to the current formats: `w3e` 11 → 12, `war3map.doo` / `war3mapUnits.doo` 8 → 13, `w3r` 5 → 7, `w3i` 28 → 39. wc3-forge 1.0.7 cannot open the result (`w3i` parse error), so nothing is copied back wholesale.
- `war3map.lua` is regenerated from the empty triggers, `wtg`/`wct`/`w3i` rewritten, `wts` renumbered and grown: never taken.
- Object files are split into `war3map.<ext>` (gameplay fields) and `war3mapSkin.<ext>` (names, tooltips, art); inline strings become `TRIGSTR_n`; fields equal to the base object's default are pruned (533 entries on the first try, all noise).
- Neutral players are renumbered (12 → 24 hostile, 15 → 27 passive), HP/mana 0 → -1, rects snap to a 32 grid, placed doodads of unknown types are dropped (19 `ASbl`), `wpm` is rebaked (it also changed in two places the owner did not touch).

Layouts found by comparing the two versions (not from documentation):
- `w3e` 12: a tile point is 8 bytes; bytes 4-5 are a 16-bit word with the ground texture in the low 6 bits and the old flag nibble (ramp, blight, water, boundary) above it; the rest is unchanged.
- Units 13: `skin id` (4) + `-1` (4) after the scale, 12 zero bytes after the creation number.
- Doodads 13: `skin id` (4) + `-1` (4) after the scale, `-1` (4) before the id, then 8 zero bytes, a count and count x 36 bytes.
- `w3r` 7: 8 zero bytes after each region's colour.
- The `.w3x` World Editor writes has no 512-byte map header and an encrypted `(listfile)`.

Procedure:
1. Package a fresh copy from a clean `map/` (wc3-forge `map_save_as`), extract it as the baseline (`map_extract_to_folder`), `map_open map/` again. The owner edits and saves the copy. Do not change map data in `map/` meanwhile.
2. `python tools/mpq.py extract <copy.w3x> <after folder>`.
3. Report the real edits, baseline against the saved copy: `objects_diff.py <baseline> <after>` (merges the Skin files, resolves `TRIGSTR`; `REMOVED` rows are default pruning unless the owner reset a field), `units_diff.py`, `doodads_diff.py`, `regions_diff.py`, `terrain_diff.py` (each takes the two files).
4. Apply only those edits to `map/` in its own formats: terrain with `terrain_down.py <after w3e> map/war3map.w3e <out>` (12 → 11, refuses more than 16 ground textures); pathing with `wpm_merge.py <ours> <theirs> <out> x0 x1 y0 y1` (cells inside the edited box only); object fields with `objedit set`; units and rects with the wc3-forge tools plus `src/generated/units.lua` / `regions.lua`.
5. Build, plain tests, `objedit diffgit . HEAD`, and compare `map/war3mapUnits.doo` with the copy's through `units_diff.py` (only creation numbers of re-placed units may differ).
