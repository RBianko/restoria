# Tools

## Map archives (`tools/mpq.py`)

Reads and writes `.w3x` archives without wc3-forge or third-party packages (tests: `tests/mpq_test.py`).
- `pack <folder> <out.w3x>`: every file under the folder except `*.bak` and `.DS_Store` (`--exclude` adds patterns; test builds up to b008 carried a `.DS_Store`); MPQ v1, no 512-byte map header (as World Editor writes it), 4 KB sectors, zlib, sorted `(listfile)`, deterministic output. The game loads it (boot autotest, 2026-11-30); it does not load a map folder through `-loadfile` (drops to the menu).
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

## Autotest save folder (`tools/autotest.py`)

An autotest build never touches the player's `CustomMapData\RestoriaORPG` saves: `prepare` picks a random nonce, writes it to
`.autotest/save_nonce.txt` and prepends `AT_SaveRoot = "RestoriaORPG_autotest\\<nonce>"`; the harness sets `SaveSlots.ROOT`
to it at file root, so the boot read, every `-save` and the slot tests use `CustomMapData\RestoriaORPG_autotest\<nonce>\`.
`run` deletes that folder before launching the game and after stopping it (not with `--keep`), and the
`RestoriaORPG_autotest` parent once it is empty; `prepare` deletes the folder an earlier `run --keep` left (only an
8-hex-digit nonce this tool wrote). A harness built without the `prepare` header writes into
`RestoriaORPG_autotest\manual`, which no tool deletes: remove it by hand. A test may log
`INFO DISKCHECK <path under CustomMapData>|manual=<code>` (the joined `Manual load` lines of a slot file) or `|raw=<text>`
(all its Preload strings joined); `run` checks the file on disk before deleting the folder, prints `DISKCHECK ok` or
`DISKCHECK FAIL`, and a failure makes the exit code 1. Slot tests use a fresh sub-root per test (`SaveSlots.reload` on
`AT_SaveRoot .. "\\<tag>"`) because the engine serves the first read of a path for the whole game. A shown dialog pauses a
single-player game: a test that opens the saves menu must close it in the same frame (`SaveSlots.click`); the harness fails
a test that leaves it open and closes it. The harness also turns autosave off for the suite (`SaveSlots.AUTOSAVE = false`,
the map's value kept in `AT_AutosaveDefault`): an autosave binds the hero's items and writes a file on every level-up.
`slots_autosave` turns it on for itself and shortens `SaveSlots.AUTOSAVE_PERIOD` (`SaveSlots.startAutosaveTimer()`
restarts the timer with the current period); `slots_autosave_data` pins the production values.

## `tools/objedit.py`: object data editor

Object edits go through `tools/objedit.py`. It parses the 7 object files (`w3u w3t w3b w3d w3a w3h w3q`, format versions 1-3), keeps every value as its raw stored bytes and type, and re-serializes byte-exact; only the requested entries change.

World Editor 2.0 splits each kind into `war3map.<ext>` (gameplay fields) and `war3mapSkin.<ext>` (names, tooltips, art, sounds); both list every object and the fields do not overlap. Given `map/war3map.<ext>`, objedit reads the pair as one file and writes each field back to the file `SKIN_FIELDS` (in `objedit.py`, taken from World Editor's save of this map) names; a field outside the list goes to `war3map.<ext>`, and an edit is refused when the pair holds a field in the other file than the list says (update the list from the next World Editor save). New objects are written to both files. World Editor keeps object strings in `war3map.wts` (`TRIGSTR_n` values) and prunes fields equal to the base object's default, so a missing field means the stock value. Its save b020 (2026-12-09) moved `uimz ulpx ulpy ulpz` (projectile launch / impact) to `war3mapSkin.w3u`.

Effective values (`tools/stock_fields.py`, `objedit.fields`): code that reads object data from `map/` must not read the stored mods alone. `objedit.fields(f, o, texts)` returns an object's values as a dict (field id, or `(field id, level)` in `w3a/w3d/w3q`; `(field id, 0)` also works for the other files): stored values (with `TRIGSTR_n` resolved when `texts` from `wts_texts` is given) over the stock defaults of its base; a field of a known base that is neither stored nor a non-empty default reads as 0 / `''` (`get`, `in`, `[]`), iteration lists stored and non-empty values. `item_style`, `gen_item_values`, `vault_items`, `vault_world`, `autotest.py` (bench table) and the object tests use it, so they give the same result whether a field is stored or inherited (`tests/stock_fields_test.py` prunes every object the way World Editor does and compares). The defaults come from the committed snapshot `tools/api/stock_fields.txt` (`F` field types and level repeat, `B` bases with their level count, `D` non-empty defaults per base, field and level) for every base `map/` uses in `w3a w3h w3t w3u`; `python3 -I tools/stock_fields.py refresh` rebuilds it from the installed game (CASC, CascLib as for `stock_units.py`), `get <ext> <base> <field> [level]` prints one value. The plain tests fail when an object uses a base the snapshot lacks: refresh it after the owner adds an object on a new base. How the defaults are read: the metadata SLK (`abilitymetadata`, `abilitybuffmetadata`, `unitmetadata`) maps a field to its SLK column (`Data` + A..I by the data pointer, + level up to the `repeat` column count; a higher level repeats the last column) or profile key (case-insensitive, `index` picks a comma-separated element, leveled profile fields take one element per level); SLKs and profiles come from the custom-map balance layer first (World Editor's defaults are the custom ones: Blood Mage `castbsw` 2.4, melee 1); `-` / `_` / missing cells are 0 or `''`, except an unlisted tint (`uclr/g/b`, `iclr/g/b`), which is 255. Checked against World Editor's b020 save: all 241 fields it dropped as defaults equal the snapshot's value (the 242nd, `o001 ua1b` 20, was the owner's edit to the stock 15). World Editor does not drop every stored default in one save (`A05T Owk2`, `H00P ucbs` stayed), so a stored default is legal. `gen_buffs.py` and `gen_placed.py` keep their own stock snapshots for the fields they read (abilities, buffs, area, targets; building, way gate, team colour).

Run it with `python -I` from the repo root. The file kind comes from the extension (`--ext w3a` before the command overrides it).

| Command | Does |
| --- | --- |
| `dump <file>` | one line per modification: object, set, field, level, data pointer, type, value |
| `diff <old> <new>` | typed differences; exit 1 if any besides normalisation (below) |
| `diffgit <repo> <rev> [w3a,w3u]` | typed diff of `map/war3map.*` working copy against a git revision, with `TRIGSTR_n` values resolved through `war3map.wts` (a text edited with `--wts` shows as a change of the field that points to it) |

In `diff` and `diffgit` (and so in `we_sync`), a field stored with its stock default on one side and absent on the other (World Editor's pruning, or an ops file that sets a default) is not listed: one `normalisation: N fields ...` line per file counts them, and an absent side of a real change shows the inherited value (`int=20 -> (absent: stock 15)`). Files `stock_fields.py` does not cover (`w3b w3d w3q`) are diffed field by field as before.
| `get <file> <obj> [field] [level]` | an object's entries; `TRIGSTR_n` values also show the `war3map.wts` text |
| `set <file> <obj> <field> <level> <value>` | change one entry (preview unless `--write`) |
| `delete-field <file> <obj> <field> [level]` | remove one level, or every level when the level is omitted |
| `delete-object <file> <obj>` | remove one custom or original-modified object record |
| `copy-object <file> <obj> --ref <rev\|file\|rev:path>` | append one object record from a reference unchanged (restore a deleted object from git history); refused if the id exists |
| `new <file> <newid> <base> [--like <obj>]` | add a custom object with a stock base: empty (stock defaults) or with a copy of another object's fields from the same file; `<newid>` = `<base>` adds an empty record that modifies that original object (e.g. a stock buff's texts; World Editor makes one when a stock object is first modified); a first field gets the end marker its table mostly uses (own id in `w3u`/`w3h` originals, zeros in `w3a`); refused if the id exists |
| `apply <file> <ops.json>` | run a JSON list of `{"op": "new"\|"set"\|"delete-field"\|"delete-object"\|"rebase", ...}` (same keys as the commands: `obj`, `base`, `like`, `field`, `level`, `type`, `value`, `data`; `"level": null` deletes every level of a field) in one checked write; any failing op writes nothing; a `set` with `"wts": true` edits the `war3map.wts` text like `set --wts`, so string edits replay from an ops file too |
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
python -I tools/objedit.py set map/war3map.w3a A01K aret 0 "Learn Deception of Death [|cffffcc00Level %d|r]" --type string
custom:A01K<-ACdc aret lvl=0 data=0 set=0: (absent) -> string='Learn Deception of Death [|cffffcc00Level %d|r]'
(preview; pass --write to save)
```

Ops files: `tools/objops/*.json` record how the objects of earlier blocks were built (`new` with an explicit `base`, typed `set`s with data pointers, `delete-field`; data pointers of ability data fields are the digit of the field id, `Eim2` data 2). Since World Editor's first save (2026-11-30) they no longer replay byte-exact against `map/` (pruned defaults, strings moved to `wts`). Keep building new objects as an ops file and `apply` it; the next World Editor save prunes and moves strings the same way. New objects start from the stock base's defaults: always set `iabi` (stock bases carry abilities such as `AItj`), `ipaw`, `isel`, `ilev`/`ilvo`, `icla`, and `iuse` 1 for stackable materials.

Not supported: changing an entry's type or data pointer in place, and field-name/metadata lookups (fields are raw 4-letter ids such as `aret`, `atp1`, `Udc1`). Tests: `tests/objedit_test.py` (run by `python3 tools/test.py`, or alone with `python -I tests/objedit_test.py`).

## `tools/item_style.py`: item quality, stat glossary and names
Rules from `ai_docs/systems/game_systems.md` ("Item quality") and `ai_docs/style.md` ("Item tooltips", "Item names").
`quality`, `tints`, `glossary [w3h]`, `names [w3h]`, `slots` and `levels` print an objedit ops list for the items (or set buffs) that break the rule (save it under `tools/objops/` and `apply` it; `tints` sets the model tint `iclr` / `iclg` / `iclb` of every equipment item to its quality's entry in `QUALITY_TINTS`, deleting a channel that should be the default 255; `slots` sets the first line of `ides` and `utub` of every equipment item to its slot label `item_style.slot_label`, as `"wts": true` sets; `levels` sets the life `ihtp` (required level) of every item but recipes to the `(Nth level)` of its name, or, without one, to the N of a tooltip line "Required: N Level"),
`lint` prints violations (quality, model tint, glossary, names, slot labels, required levels, and the stat lines of every equipment item: prices, limits, slots, VP window,
tooltip percents equal to `item_stats.lua`; for a unique: its budget, a signature stat (`unique_signature`), exactly one
`[Name]` effect line; the signature-item rules R1-R10 of item refactor 2; `systems/game_systems.md` "Item Value
Points"), `report` lists every equipment item with its quality, `tags` with its level, slot, VP and tag (`even`,
`signature: <stat>`, `unique`). `tests/item_rules_test.py` runs the lint; `tests/item_tint_test.py` covers the tint check.

## World Editor round trip

Since 2026-11-30 `map/` holds the files exactly as World Editor 2.0 saves them. World Editor opens only archives, not folders.

Cycle:
1. `python tools/mpq.py pack map <Downloads>/claude/restoria/<name>.w3x` from a clean `map/`; the owner edits and saves that file. Do not change map data in `map/` meanwhile.
2. `python3 -I tools/we_sync.py <saved.w3x> --dry-run`: what the save changes, without writing anything (files new / changed / gone, typed diffs against the current `map/`, which `src/generated/` files the generator would rewrite or why it cannot).
3. `python3 -I tools/we_sync.py <saved.w3x>`: copies every file of the save except `war3map.lua` over `map/` and removes the files the save no longer has, runs `tools/build.py` (regenerates `src/generated/`, rebuilds `war3map.lua`) and the plain tests, then prints the typed diffs against `HEAD` (`objedit diffgit`, `we_import/units_diff.py`, `doodads_diff.py`, `regions_diff.py`, `terrain_diff.py`). Exit 0 = everything passed.
4. Review `git diff` (the typed diffs say what the owner changed; `src/generated/` follows), run the autotests the change touches, commit `map/`, `src/generated/` and `map/war3map.lua` together.

`we_sync` refuses to run when `map/` or `src/generated/` has uncommitted changes, never syncs `Restoria_Orpg_v0.9_alfa*.w3x`, and stops before writing when the save holds a file World Editor does not write (not a known map file and not listed in `war3map.imp`) or a name that would leave the folder. World Editor regenerates `war3map.lua` from the empty trigger tree; ours is always built from `src/`.

### Imported files (`tools/war3imp.py`, `tools/mdx.py`, `tools/make_bar_model.py`)

A file added to `map/war3mapImported/` must also be listed in `war3map.imp`, or World Editor drops it on the next save: `python3 -I tools/war3imp.py add map/war3map.imp 'war3mapImported\<name>'` (`list` prints the entries; the round trip is pinned by `tests/war3imp_test.py`). `python3 -I tools/mdx.py <file.mdx>` prints a model's sequences, textures, materials, geosets and bones (version 800 fully, later versions without geosets and materials); read downloaded models only this way. Third-party imports:
- `war3mapImported/ProgressCastingBar.mdx`: Hive Workshop thread 227064 "ProgressCastingBar", model by raivor, idea by dhguardianes (submitted by dhguardianes, 2012-12-15; "please give credit me and my friend", credited in the quest log entry "Restoria ORPG"). The map holds a copy derived with `python3 -I tools/make_bar_model.py <original.mdx> map/war3mapImported/ProgressCastingBar.mdx` (fill on priority plane 1, no depth test); the original is not in the repo (owner's copy: `~/Downloads/claude/restoria/models/hive_progresscastingbar/`).
- `war3mapImported/RestoriaBuffIcon.fdf`, `RestoriaBuffTooltip.fdf`, `RestoriaBuffBar.toc`: the buff bar frame definitions of Hive Workshop "Buff Bot v1.3.2" by Antares (https://www.hiveworkshop.com/threads/buff-bot-v1-3-2.358523/, "Don't forget to credit the author"; credited in the quest log entry "Restoria ORPG"). Only `BuffIcon.fdf` and `BuffIconTooltip.fdf` of its test map are used, every frame name prefixed `Restoria`; none of its Lua (the bar code is ours, `systems/game_systems.md` "Buff bar"). The owner's copy: `~/Downloads/claude/restoria/models/hive_buffbot/`.

### Buff registry (`tools/gen_buffs.py`)

`python3 -I tools/stock_units.py mana` refreshes `tools/api/stock_unit_mana.txt` (max, initial mana and regeneration of every stock unit with a non-zero value, custom-map balance layer applied); `tests/unit_mana_test.py` reads it for the mana a type inherits from its stock base.

`tools/build.py` also writes `src/generated/buff_registry.lua` (`BuffRegistry.buffs`: id, side, name, description, icon; `BuffRegistry.links`: ability, buffs, area) for the buff bar; `build.py --check` and `tests/buff_registry_test.py` fail when it is stale. Sources: `war3map.w3h` (every buff), `w3a` (every ability), the abilities of every `w3u` unit and `w3t` item (own field or the stock base's list), 4-letter strings in `src/` naming stock abilities, units or items, and the stock snapshot `tools/api/stock_buffs.txt` (per stock ability: levels, buffs, area, targets; stock buff icons; which ids are effects; stock unit and item ability lists). `python3 -I tools/gen_buffs.py stock` refreshes the snapshot from the installed game's CASC (CascLib as for `stock_units.py`); the installed game's locale strings are not read, so stock buff names come from the game at run time. `python3 tools/gen_buffs.py report` prints each buff with its side and linking abilities; wrong side guesses go in `HARMFUL_OVERRIDES`. The build fails, naming the ability, when an ability names a buff that is neither in `w3h` nor stock.

### Item values (`tools/gen_item_values.py`)

`tools/build.py` also writes `src/generated/item_values.lua` (`ItemValues`: item code -> Value Points, every equipment item of
`tools/item_style.py`, value as its `tags` command prints it, rounded half up to a whole number) from `map/war3map.w3t` and
`war3map.wts`; the player board's GS sums it by item type, so the game never parses tooltips. The generator reuses
`item_style.Data`'s equipment test, tooltip lines and prices, loading only the item objects. `build.py --check`, the
`we_sync` dry run and `tests/item_values_test.py` (committed table = generator output, its codes = the `tags` equipment,
each value = the `tags` VP) fail when it is stale.

### Placed units, items and rects (`tools/gen_placed.py`)

The game creates units, items and rects from the script, not from the placement files, so `tools/build.py` first generates `src/generated/units.lua`, `unit_item_tables.lua`, `items.lua`, `regions.lua` and the `gg_unit_*` / `gg_rct_*` lines of `handle_variables.lua` from `map/war3mapUnits.doo` and `map/war3map.w3r` (the rest of `handle_variables.lua` is kept). `build.py --check` fails when they are stale against `map/`. Doodads and destructables are created by the game from `war3map.doo`; the script finds the ones it needs (`src/generated/destructables.lua`, hand-written).
- Output follows World Editor's own `CreateAllUnits` / `CreateRegions`: per owner buildings then units, neutral aggressive / passive, units in `war3mapUnits.doo` order; facing in degrees; hero level and stats, life %, colour (the doo's, else the unit type's team colour `utco`), camp acquisition range 200, inventory, hero skills, autocast orders, an ancient placed uprooted (`unroot`; bit 16 of the owner field), Way Gate destination (a Way Gate without one is inactive), per-unit item sets (`UnitNNNNNN_DropItems`). Start locations are skipped; items on the ground go to `CreateAllItems`. Only World Editor 2.0 files (doo version 13) are read.
- A unit gets the global `gg_unit_<type>_<creation number>` only when hand-written code (`src/` outside `generated/`, `autotest/`) uses that name; every other unit is a local. To reference a placed unit, read its creation number with `we_import/units_diff.py` or the generated file and use the name: the next build declares it.
- Building, item, Way Gate and team colour flags of stock ids come from `tools/api/stock_objects.txt` (`python3 -I tools/gen_placed.py stock` refreshes it from the installed game); custom ids follow their base plus `ubdg` / `uabi` / `utco` in `war3map.w3u`.
- Kept from Lua on purpose (tables at the top of `gen_placed.py`): `NO_DROP_TABLE_TYPES` (Vulfern, Bernaoz, Taro'zulag loot lives in `Drops` rows), `GONE_UNITS` (names the code still uses for units the owner removed; they stay `nil`), `AUTOCAST_ORDERS` (the order string of each autocast ability placed on).
- The doo's start mana is not used (owner rule 2026-12-07): a placed unit starts with its type's initial mana, which object data keeps equal to the maximum (`systems/game_systems.md` "Unit mana").
- The build fails, naming the unit, on anything it cannot express: an unknown or random unit / item type, an owner that is not a player or neutral aggressive / passive, a map item table, a non-hero ability level, an autocast ability missing from `AUTOCAST_ORDERS`, a Way Gate pointing at no region, a region with an ambient sound, code naming a unit that is not placed, a level or hero stat on a non-hero, any field of a placed item other than type and position (life, mana, owner, item sets, ...).
- Fields the game ignores for a placed unit or item even in World Editor's own script (per-instance scale, variation, editor flags: its `CreateUnit` / `CreateItem` take none of them, and the original map's `war3map.j` has no `SetUnitScale`) do not fail: the build and `we_sync` print one `warning:` line per entry. Scale a unit type with Art - Scaling Value (`usca`) in object data, as the owner did for Grif.

What World Editor does on save (measured on its first save of the old `map/`, commit `9c91053`):
- Two saves in a row without edits are byte-identical archives.
- Strings in `wts` that no map data references are dropped, so strings the Lua code shows are literals in the code, never `TRIGSTR_n`.
- A destructable the old triggers referenced was stored as created by script (flags 0); without triggers World Editor stores it as an ordinary placed one (flags 2), so the game places it and the script must not create a second one.
- Object fields equal to the base default are pruned (readers use `objedit.fields`, `diffgit` counts them as normalisation), inline object strings move to `wts` and `wts` strings nothing references are dropped (b020: 970 added, 579 dropped, no text changed), rects snap to a 32 grid, placed doodads of types the editor does not know are dropped (19 `ASbl`), `wpm` is rebaked (92 cells near (-5300, -2000) became shallow water), a unit facing of 1.0 rad came back as 1 degree (`h2M1`), an explicit 0 mana of the old (version 8) `war3mapUnits.doo` came back as default (90 units; since 2026-12-07 the generator ignores the doo's mana).

Layouts (from comparing the versions): `w3e` 12 tile points are 8 bytes, bytes 4-5 a 16-bit word with the ground texture in the low 6 bits; units 13 add `skin id` + `-1` after the scale and 12 zero bytes after the creation number; doodads 13 add `skin id` + `-1` after the scale, `-1` before the id, 8 zero bytes, a count and count x 36 bytes; `w3r` 7 adds 8 zero bytes after each region's colour.

## Design vault (Obsidian)
- `Restoria ORPG/` is the owner's design documentation (Obsidian vault, Russian prose, English entity names): overview, classes, items, locations, balance, changelog. The notes are not in git since 2026-12-03 (last snapshot: commit `ceaa325`): Obsidian Sync moves them between the owner's Mac and Windows machines and holds their version history; git tracks only `.generated.json` (Sync skips dot-files, so the state travels with the map commits) and `.obsidian/plugins/claude-notes/`. The notes exist only in the main checkout, so the export runs there, never in a worktree. One note per entity; facts live once and other notes link to it, reverse views are embedded Bases. `1 Обзор/` is the owner's desk: `Обзор.md` (hub and his FIX / FEATURES / RESEARCH inbox), `Проверить в игре.md` (open in-game checks only, grouped alone / two players / Windows; a closed line is removed), `Решения.md` (accepted decisions by topic, open ones on top), research notes. No dated report notes; superseded notes go to `~/Downloads/claude/restoria/vault-archive/<date>/`.
- `python3 tools/vault_export.py [world] [items]` regenerates the notes of what is in the map (items, sets, shops from `map/war3map.w3t`/`w3u`; mobs, bosses, drops, quests from `map/` and `src/`). It rewrites only the frontmatter keys it owns and the block between `%% generated:start %%` and `%% generated:end %%`; hand-written text and extra keys survive. Notes with `status: draft` are hand-written and skipped. Run it after changing items, drops, creeps, bosses or quests.
- A renamed item keeps its note: a generated item note whose `rawcode` now has another name moves to the new name (same
  content, a case-only rename included), its `.generated.json` state follows, and every `[[Old name]]`
  wikilink in the vault (folder prefix, `#heading`, `|alias`, `![[embed]]`) is rewritten; the export prints `moved note:`
  lines. If a note with the new name already exists, nothing moves and it prints `rename skipped`. Test:
  `tests/vault_rename_test.py`. The rename rewrites the same links in `.generated.json`, so a property whose link the
  export itself rewrote is not taken for an owner edit and the map's value wins on the same run (`tests/vault_state_test.py`).
- A generated shop note whose unit no longer sells anything (no `usei`) stays: `sells` and the goods table leave it,
  `status` becomes `not_selling` (`not_in_map` when the unit is gone from `w3u`), the location and the hand-written
  "Заметки" stay. A shop that sells again gets `status: in_map` and its goods back on the next export.
