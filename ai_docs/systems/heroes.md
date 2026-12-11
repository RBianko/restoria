# Heroes, pets, skills and chat commands

Scope: `src/heroes/**`, `src/commands/**`; attack damage helpers in `src/core/stats.lua`.
Names and tooltips come from `map/war3map.wts`; hero base abilities from `map/war3map.w3u`
(`uhab` field). Original JASS for each GUI trigger: `source/triggers/<Name>.j`.

Reading tips:
- `YDLOC` keys are GUI locals. Common keys in spell files:
  `0xC303079D` caster, `0x312C4181` target, `0xE151D648` ability level,
  `0x57259F3B` INT, `0x2D297D87` STR, `0x9ABDB814` AGI, `0x15534168` armor,
  `0x2D9B99E2` average attack, `0x9B34A336` power bonus, `0x9DF2862F` final amount.
- Every spell template computes `final = (base * mult + lvl * perLvl + flat) * (power + 1)`,
  where `flat = 0xD958862E`, `perLvl = 0x828322F5`, `mult = 0x3682E5FF`.
- Spell power and heal power come from `Stats.get(unit, "spellPower" | "healPower")` (`core/stats.lua`, item values in
  `systems/item_stats.lua`); only the player's hero has them. Heal power is applied inside `Heal.apply` (`core/heal.lua`), so heal spells pass the base amount.
- Player index everywhere is `GetConvertedPlayerId` (1-based). Playable slots: Player(0..6) = ids 1..7.

## Files at a glance

| File | Triggers |
|---|---|
| `src/heroes/pick.lua` | Spawn Souls, Pick Human / Orc / MageElf / Elf |
| `src/heroes/professions.lua` | `Professions` module (data table, swap flow, skill grant); no GUI triggers |
| `src/heroes/respawn.lua` | Respawn |
| `src/heroes/pet.lua` | PetToggleShow, PetTPNear, PetFollow, PetAfraidAttack, PetAfraidAttaced, PetAfraidCast, PetSyncHP, PetPotions, PetTPTown, PetLevel, PetHeroDead |
| `src/heroes/spells/*.lua` | `Spells.register` handlers for A005, A01S, A003, A001, A000; `profession_skills.lua`: the 18 scripted profession skills from `SkillScaling` rows |
| `src/heroes/skill_scaling.lua` | `SkillScaling` data rows, formula, tier-2 level curve (pure) |
| `src/heroes/passives.lua` | `HeroPassives`: stat-based passives recomputed from the hero (A01E, A008, A00Q fields); live `Stats` sources for A012 crit, A01B block, the Parry of A008 / A2D1 and A018 Casting Speed; Steel Armor's STR part is a `UnitDeltas` source; its refresh also runs Bulwark, the Fallen's speed deltas and Primal Balance |
| `src/core/{clock,targets,marks,unit_deltas,dash,zones,dummy_cast,channel}.lua` | Shared skill helpers for tier-2 kits (see "Skill helpers" below) |
| `src/commands/owner.lua` | ORPGamer, Gold, Heal, ms, fog, foggy |
| `src/commands/player.lua` | roll, delete item, clear, zoom, time loop, time, gameinfo, siucide |
| `src/commands/atk_debug.lua` | `InitAtkDebugCommand` (Lua-only, not a GUI trigger) |

All `InitTrig_*` calls are in `src/main/trigger_init.lua` (`Professions.init()` too). `Spawn Souls`
has no event; it runs once from `RunInitializationTriggers()`. `InitAtkDebugCommand()` is
called from `src/main/main.lua:22`.

## Hero pick flow

1. `Spawn Souls` (`pick.lua:2`): for players 1..7 that are `PLAYER_SLOT_STATE_PLAYING`, creates one
   `e000` "The soul of the character" (wisp) at the center of `gg_rct_WispSpawn` and selects it.
2. The player walks the soul into one of four rects (all near x=28k, y=28k). Each `Pick <Race>`
   trigger fires on enter-rect with condition `unit type == e000`.
3. Action (identical in all four, only the hero rawcode differs):
   - `RemoveUnit(soul)`; create hero at a random point in `gg_rct_HeroSpawn1stVillage`
     (Rect 160,-9664 .. 352,-9504); select it.
   - `udg_HeroPlayer[pid] = hero`, `udg_PetHero[pid] = hero`.
   - camera distance 2150, pan to hero.
   - create pet `U002` at center of `gg_rct_HeroSpawn1stVillage`; `udg_Pet[pid] = pet`, `PetSyncLevel(pet, hero)` (level 6);
     `udg_DPet = pet`, `s__Bag_setBagAmount(pet, 2)`,
     `udg_i = s__Bag_getCurrentBag(pet)`, `udg_PetShow[pid] = 1`.

| Trigger | Rect | Hero | Name (wts) | Base hero abilities (w3u `uhab`) |
|---|---|---|---|---|
| Pick Human | `gg_rct_PickHuman` | `H001` | Man | A005 Stunning strike, A006 Reinforced armour |
| Pick Orc | `gg_rct_PickOrc` | `H004` | Orc | A02Z Weakening Scream, A02U Speed warrior |
| Pick MageElf | `gg_rct_PickHightElf` | `H00K` | Elfie | A000 Weak healing, A001 Magical strike |
| Pick Elf | `gg_rct_PickElf` | `H002` | Elf | A01S Mana Strike, A003 Nature Strike |

Pet `U002` ("|cffffcc00Pet|r", base Ulic) has abilities A04X Teleport, A04W Calling a pet, Avul, AInv.

Hero-related globals: `udg_HeroPlayer[]` (the player's current hero, used by Respawn, `-suicide`,
quests), `udg_PetHero[]` (hero the pet follows; always set together with `udg_HeroPlayer`),
`udg_Pet[]`, `udg_DPet`, `udg_PetShow[]`.

## Professions (`professions.lua`, block 7)

A profession replaces the hero with a new hero unit. The change triggers when the player's hero comes within
`MENTOR_RANGE` (200, owner 2026-12-02; was 300) of the profession's mentor, a preplaced unit (owner decision 2026-11-28; the old trigger rects
100/102/103/104 are no longer used). `TriggerRegisterUnitInRange` may count the entering unit's collision size on top
(not measured); `profession_mentor_range_200` checks no swap at 260..340 and a swap at 100. Data: the `PROFESSIONS` table, one row per profession.

Validation, all at load:
- `Professions.compile` (file load, pure): ids unique, rawcodes well formed, unique target hero, skills not repeated,
  no `requirements` key (per-skill unlock levels are gone, 2026-11-29), tier n starts from a tier n - 1 profession hero and tier 1 from a base hero,
  no two rows with the same mentor + base hero + book.
- `Professions.verify` (pure, fed by `Professions.verifyInGame` probes from `Professions.init`): `to`/`from` are hero
  types (probe `CreateUnit` at rect 110, then removed), the book is an item type (`CreateItem`), every profession and
  `BASE_SKILLS` skill is an ability (`UnitAddAbility` on an `h01T` dummy), the mentor type is placed exactly once on
  the map (units of every player slot). Any problem is one `error` (shown in chat as `Lua error:`) and no profession
  triggers are registered.

| id | Tier | From | To | Book | Mentor | Min level | Skills (save order) |
|---|---|---|---|---|---|---|---|
| berserk | 1 | H004 Orc | H00B Berserk | I001 | `h01L` Mentor of the Combat Arts (-1289, 1427) | 10 | A012 Rage Strike, A00V Weakening Scream, A013 Rage of the Berserker |
| shaman | 1 | H004 Orc | H00F Shaman | I002 | `h007` Mentor of the Spirits (-68, -1819) | 10 | A00T Lightning Strike, A01R Combat Balance, A017 Inspiration |
| warlock | 1 | H001 Man | H00J Warlock | I003 | `h02G` Mentor of the Dark Arts (626, 4798) | 10 | A01I Curse, A01J Magic of Darkness, A01K Deception of Death |
| enchantress | 1 | H00K Elfie | H00E Enchantress | I00Z | `h01K` Mentor of the Prophecy Arts (-1754, 1410) | 10 | A016 Magic of Light, A01O Stream of Light, A01P Magical Gift |
| knight | 1 | H001 Man | H00A Knight | I004 | `h01L` Combat Arts (shared with berserk; legacy rect 100) | 10 | A009 Shield Strike, A008 Steel Armor, A00Q Call of Courage |
| battle_druid | 1 | H002 Elf | H00D Soul Warden (row id keeps the old name) | I00X Book of Profession: Soul Warden | `h01O` Mentor of the Warden (-8857, -10327; rect 108) | 10 | A01B Druid Armour, A01D Battle Fury, A01E Spirit of Struggle |
| druid | 1 | H002 Elf | H00G Druid | I00S | `h02F` Mentor of the Nature (-1636, -6659; rect 111) | 10 | A00R Regeneration, A01H Storm Magic, A00W Magic of the Forest |
| mage | 1 | H002 Elf | H00H Mage | I00V | `h006` Mentor of the Magical Arts (-1071, 5015; rect 109) | 10 | A01M Fire Magic, A01G Ice Magic, A018 Regeneration of Magic |
| archer | 1 | H00K Elfie | H00I Archer | I00U | `h02H` Mentor of the Archery (-2076, 4438; rect 106) | 10 | A01N Arrow Fan, A01L Archery, A01F Spiked Net |
| cursed | 1 | H00K Elfie | H00L Cursed | I00Y | `h01R` Necromancer Ker'Sul (3923, -12433; rect 107) | 10 | A01C Death Scream, A019 Scream of Terror, A01A Obsession |
| bard | 1 | H00K Elfie | H00C Bard | I00W | `h02E` Sentinels (809, 489; inside rect 105) | 10 | A015 Hiking Aura, A00S Cleansing Intelligence, A05T Wind Walk (5-level copy of stock `AOwk`) |

Rows and each `skills` list are append only: save v2 stores skill levels in this order. `mentor` is the unit type of
the mentor (the preplaced units have no `gg_unit_*` globals, and `src/generated/` stays machine output), found at init
by enumeration; `Professions.mentorOf(profession)` returns the unit. Several rows may share a mentor (the first one
whose checks pass wins). The 2026-11-29 rows took the mentor placed inside (or within 150 of) the legacy `Proff1_*`
trigger rect; `h01S` Mentor of the Unholy One is not placed on the map, so Cursed uses `h01R` (inside rect 107). Bard
(2026-11-29, second round) uses `h02E` (inside rect 105); its third skill was the stock Blademaster Wind Walk `AOwk`
(owner: default wind walk for now) and is now `A05T`, a 5-level copy (stock values for levels 1-3, extrapolated 4-5) in
the same position of the skills list (save v2 stores levels by position; Bard was never released with `AOwk`). Other mentor units on the
map: `uktg` Necromancers.

### Hero gallery
Player 8 units at x 22700..29200, y -26360..-27130 show the profession tree by position: base row y ≈ -26380, tier 1
≈ -26650, tier 2 ≈ -26880, tier 3 ≈ -27100. Names set 2026-11-29 with `objedit` (inline `unam`/`upro`, or the
`war3map.wts` text when the field was already a `TRIGSTR`). On 2026-12-01 the owner replaced the stock gallery units
(Harf, Ewrd, Umal, nchw, odkt) with custom ones (`H01D`, `E001`, `U005`, `H2W0`, `H02K`), renamed `H00D` Battle Druid
to Soul Warden, `H00X` Soul Warden to Wrath and `H023` Damned to Doomed, and added `H02L` Damned. Checked in game by
the `gallery_names` autotest.

| Tree | Tier | Unit | Name | Position |
|---|---|---|---|---|
| Human | 2 | `H000` | Fallen (restored, see below) | (23271, -26558) |
| Human | 2 | `H00M` / `H00P` / `H003` | Defender / Paladin / Overlord | x 23162 / 23553 / 23940 |
| Human | 3 | `H00O` | Guardian (was unnamed) | (23176, -27123) |
| Human | 3 | `H01D` | Crusader | (23436, -27102) |
| Human | 3 | `H010` / `H014` | Phoenix Knight / Doomcryer | x 23681 / 23943 |
| Orc | 2 | `H2W0` / `H00S` / `H00N` | Warcrafter / The Seer / Rider (was unnamed) | x 24700 / 24962 / 25349 |
| Orc | 3 | `H02K` / `H015` / `H011` | Archon / Stormcaster (was "3Lord of Spirits") / Destroyer (was unnamed) | x 24705 / 24962 / 25354 |
| Elf | 2 | `H00X` / `H00T` / `H00U` | Wrath / Keeper / Sorcerer | x 25977 / 26372 / 26883 |
| Elf | 3 | `H00Y` / `H01A` / `H018` / `H017` / `H016` | Fury / Summoner / Elder Druid (were unnamed) / Archwizard (was "Medium") / Elementalist (was "3Elementalist") | x 25976 .. 27009 |
| High Elf | 2 | `even` (stock) / `H00Q` / `H00V` / `H00W` / `H02L` | Avatar of Vengeance / Herald / Prophet / Sniper / Damned | x 27746 .. 29188 |
| High Elf | 3 | `espv` (stock) / `E001` / `H00Z` / `H012` / `H019` / `U004` / `H023` | Spirit of Vengeance / Vengeance / Hunter / High Priest / Hawkeye / Ghost Hunter / Doomed | x 27642 .. 29199 |

`U005` Dreadhunt ((23046, -26486)) far left of the Human tree is tier 3 under Fallen. `even`/`espv` stand left of Herald's children and were left alone.

Flow (`Professions.init` registers one `TriggerRegisterUnitInRange` trigger per distinct mentor):
1. Only the player's hero (`udg_HeroPlayer[pid]`) counts; pets and other units are ignored, and so is a hero that
   already has one of the mentor's professions (the swapped-in hero is created in range too). The event fires on
   coming into range, so a rejected hero has to step out and back in after fixing the cause.
2. `Professions.choose(candidates, heroType, level, hasItem)` runs `Professions.check` per candidate: base hero, then
   `minLevel`, then the book in the 6 slots. A failure prints one message to the owner (30 s): "<Profession> can only
   be learned by: <base heroes>.", "<Profession> requires hero level 10.", "<Profession> requires <book> in the hero's
   inventory." (replaces the old "No valid area" / "No valid unit/items", which went to Player(0); below level 10
   there used to be no message at all).
3. `Professions.swap(old, profession)`: removes the book, creates the new hero at the old position and facing, sets
   its level and exact XP **before** moving items (a level-1 hero would reject items that need a higher level),
   assigns `udg_HeroPlayer` / `udg_PetHero`, moves every item through the `Items` dispatcher keeping its slot (gaps
   stay gaps; the same item objects, so charges and `Items.bind` owners are kept), removes the old hero, calls
   `Items.refresh` (spell/heal power, set tiers), grants skills, orders a shown pet to follow, selects the hero, pans
   the owner's camera and plays the change: a Feral Spirit puff (`feralspirittarget.mdl`) on the spot, a Resurrect light
   column (`ResurrectTarget.mdl`) on the new hero for 2 s, and the new hero's `spell` animation, then `stand`. Base hero skills are not carried over (profession heroes have
   an empty `uhab`), as before.
4. `Professions.grantSkills(hero)` adds every granted skill of the row at level 1 (tier 1: every skill; owner decision 2026-11-29: all skills when
   the profession is taken, no unlock levels; skills already held keep their level). The old `R000` requirement on
   A012/A01R/A00V/A017 was removed from object data with `objedit`; `R000` itself stays (A049 and A02D require
   it; `SkillBooks` keeps it at the hero level). A049 (an `Ainf` copy named "test", Inner Fire) is no longer on any
   hero: it sat in Elfie's (H00K) `uabi` and was removed on 2026-12-02 (owner: stray Inner Fire); the object stays.
- `BASE_SKILLS` (same file, append only, validated by `Professions.compileBaseSkills`): the learnable `uhab` skills of each
  base hero in save order. `Professions.savedSkills(heroTypeId)` returns the list save v2 stores (profession `skills` or
  the base row, empty otherwise) and whether they are learned with skill points (base) or granted (profession).
- Other API: `Professions.of(heroTypeId)` (profession of a hero type or nil), `Professions.list`, `Professions.baseList`,
  `Professions.message(reason, profession)`,
  `Professions.skillLevels(hero)` (current skill levels in row order, 0 = not held; nil for a base hero).
- Skills grow only through skill books (`SkillBooks`, `systems/game_systems.md`, "Skill books"), up to level 5; every
  profession skill has 5 data levels, the numbers per level are in the owner's Claude Docs project page (https://claude.ai/artifact/1FVkXFUCaBWyuMiEZCENJb), tab "Скиллы по уровням".
- Other API: `Professions.MENTOR_RANGE`, `Professions.mentorOf(profession)`, `Professions.byMentor(list)` (rows grouped by
  mentor in table order), `Professions.verify(list, baseList, exists)`, `Professions.verifyInGame(list, baseList)`.
- Tests: `tests/professions_test.lua` (each compile and verify rule, choice, requirement split, swap order with stubbed
  natives, the case generator), `autotest/tests/professions.lua`, generated per row from
  `autotest/profession_cases.lua` (`ProfessionCases.build`, pure): `profession_<id>` (walk next to the mentor:
  level, XP, slots and gap, charges, binding, a level-5 item kept, spell/heal power, set abilities, all skills at
  level 1, pet, selection), `profession_<id>_rejections` (wrong base, level below `minLevel` without the book, no book; the
  expected message is what `Professions.choose` reports for the mentor's candidates), `profession_book_level`
  (a hero one level below `minLevel` cannot pick up the book, at `minLevel` he can), `profession_<id>_skills`
  (swap at `minLevel`: every skill at level 1 with at least 3 data levels, unchanged after a level-up); plus
  `save_load_v2_tier1_rows` (save/load of every row with a book level), `profession_verify_reports_missing_objects`,
  `profession_pet_near_mentor_ignored`, the A01K / A016 casts, `stats_profession_swap` / `sets_profession_swap`.

### How to add a profession
1. Mentor: place the mentor unit once on the map (World Editor is off limits for saving, so use wc3-forge `units_create`
   once its object-data corruption is fixed, see `backlog.md`). Use its own unit type: the type must be on the map
   exactly once. Several professions may share one mentor if their base heroes or books differ.
2. Book: an item type for the book (object data) whose life `ihtp` (pickup level) and tooltip "Required: N Level" are
   the row's `minLevel` (`item_style.py` lint), plus a way to get it (shop, drop); add it to `ITEM_TYPES` in
   `systems/save_load/save_load.lua` (append only) so it survives save/load.
3. Hero type: the profession hero unit (empty `uhab`; skills are granted by code; food cost `ufoo` 0, or `ReviveHero`
   fails and the hero never respawns; stats, `upra` and `uhpm` 1 by "Hero stats" below, plus its row in `HEROES` of
   `tests/hero_stats_test.py` and `autotest/tests/hero_stats.lua`); append it to `HERO_TYPES` in `save_load.lua`.
4. Row: append `{id, tier, from = {...}, to, book, mentor, minLevel, skills = {...}}` to
   `PROFESSIONS`. Tier 1 starts from base heroes (`BASE_SKILLS`), tier n from tier n - 1 profession heroes. Skills
   with a scripted effect also need a `Spells.register` handler (`heroes/spells/`).
5. Run `python3 tools/build.py`, `python3 tools/test.py`, then the autotests `profession_<id>`,
   `profession_<id>_rejections`, `profession_<id>_skills` plus
   `profession_verify_reports_missing_objects`. They exist for the new row without writing any test code; a cast test
   for a scripted skill is the only test to write by hand.

### Hero stats (a stat line per class, applied 2026-12-09; design `design/hero_stats_rebalance.md`)
Owner's request "ребаланс статов (сейчас у всех одно и то же)": the 2026-12-02 template (`design/profession_stats.md`,
superseded) gave every class of one role the same line. Now each hero (race, tier 1, tier 2) has its own line inside one
budget (the design's defaults: all 29 heroes, move speed is a budget stat, Rider 280, Wrath pays for its `umpm` 60, Knight
armour 5, Defender 6). Gameplay constants: STR = 15 HP, INT = 5 mana, AGI = 1 % attack speed and no armour, primary = 0.5
attack per point. A stat at level L = base + gain x (L - 1), truncated by the engine. Max HP = `uhpm` + 15 x STR, max mana =
`umpm` + 5 x INT, naked armour = `udef`, move speed = `umvs`. The swap creates the new hero and sets its level, so the new
hero has exactly its own formula at the old level; nothing of the old hero's stats carries over, item bonuses move with
the items, nothing permanent is ever added to a hero's attributes (no tomes, no `SetHeroStr` outside the PK test commands)
and save v2 stores hero type, level and XP, never attributes.

Rules (pinned by `tests/hero_stats_test.py`):
- Growth budget: gain STR + AGI + INT = **2.25** per level for race and tier-1 heroes, **3.0** for tier 2.
- Flat budget in item VP: `4 x (base STR + AGI + INT) + 15 x (armour - 2 melee / 0 ranged) + (move speed - 250) +
  0.4 x umpm + 0.3 x (uhpm - 1)` = **176 ± 4** for profession heroes, **128 ± 3** for race heroes. Melee = `ua1w` normal.
- Every gain ≥ 0.25 and every base ≥ 4 (the Orc keeps INT 3); `uhpm` 1 and `ufoo` 0 on profession heroes; `upra` is the
  table's, the Wrath `H00X` keeps INT (owner 2026-12-07) with a STR lead.
- The skill stat at 40 (the primary; the Wrath max(STR, AGI)) is within ±20 % of 60 (tier 1) / 79.5 (tier 2).
- No two heroes of a tier share a line, and each hero's nearest neighbour in its tier differs by ≥ 15 % at level 40 in HP,
  mana, armour, attack speed (AGI), skill stat or move speed (relative to the larger value).
- The lead stat (the primary, STR for the Wrath) is the highest from `minLevel` to 125; the tier-1 swap at 10 raises it
  and the total (a secondary may drop by up to 12: Orc → Shaman AGI 18 → 6); the tier-2 swap at 40 never lowers a stat
  except the role-demoted Fallen INT (Knight 39 → 30) and Herald INT (Bard 55 → 30, mana 275 → 150: Ambush 60 + Rallying
  Verse 70; the 120-mana ult unlocks at 50 with 175); tier 2 outgrows its parent at 60 and 125.

| Hero | Tier | Role | Primary | Base S / A / I | Gain S / A / I | Armour | Move | `umpm` | At 40 S / A / I | HP / mana at 40 |
|---|---|---|---|---|---|---|---|---|---|---|
| `H004` Orc | race | race hero | STR | 13 / 9 / 3 | 1 / 1 / 0.25 | 2 | 250 | 20 | - | - |
| `H001` Man | race | race hero | STR | 12 / 5 / 8 | 1 / 0.5 / 0.75 | 2 | 250 | 20 | - | - |
| `H002` Elf | race | race hero | INT | 9 / 9 / 9 | 0.75 / 0.75 / 0.75 | 2 | 250 | 20 | - | - |
| `H00K` Elfie | race | race hero | INT | 9 / 6 / 13 | 0.75 / 0.5 / 1 | 0 | 250 | 20 | - | - |
| `H00A` Knight | 1 | tank | STR | 19 / 4 / 12 | 1.25 / 0.3 / 0.7 | 5 | 240 | 0 | 67 / 15 / 39 | 1006 / 195 |
| `H00B` Berserk | 1 | melee DPS, attack speed | STR | 22 / 17 / 6 | 1 / 1 / 0.25 | 1 | 260 | 0 | 61 / 56 / 15 | 916 / 75 |
| `H00D` Soul Warden | 1 | bruiser, block | STR | 19 / 13 / 8 | 1 / 0.8 / 0.45 | 3 | 250 | 0 | 58 / 44 / 25 | 871 / 125 |
| `H00I` Archer | 1 | ranged physical | AGI | 13 / 21 / 10 | 0.7 / 1.2 / 0.35 | 0 | 250 | 0 | 40 / 67 / 23 | 601 / 115 |
| `H00F` Shaman | 1 | armoured battle caster | INT | 12 / 4 / 17 | 0.8 / 0.3 / 1.15 | 3 | 250 | 0 | 43 / 15 / 61 | 646 / 305 |
| `H00J` Warlock | 1 | deep-mana DoT caster | INT | 11 / 4 / 19 | 0.75 / 0.3 / 1.2 | 0 | 250 | 100 | 40 / 15 / 65 | 601 / 425 |
| `H00H` Mage | 1 | glass-cannon burst | INT | 12 / 8 / 24 | 0.65 / 0.35 / 1.25 | 0 | 250 | 0 | 37 / 21 / 72 | 556 / 360 |
| `H00G` Druid | 1 | mobile hybrid healer | INT | 14 / 7 / 19 | 0.85 / 0.45 / 0.95 | 0 | 265 | 0 | 47 / 24 / 56 | 706 / 280 |
| `H00E` Enchantress | 1 | mobile sturdy healer | INT | 13 / 5 / 20 | 0.85 / 0.3 / 1.1 | 0 | 260 | 40 | 46 / 16 / 62 | 691 / 350 |
| `H00L` Cursed | 1 | close-range screamer | INT | 18 / 5 / 21 | 1 / 0.25 / 1 | 0 | 250 | 0 | 57 / 14 / 60 | 856 / 300 |
| `H00C` Bard | 1 | fast melee support | INT | 13 / 8 / 16 | 0.8 / 0.45 / 1 | 2 | 280 | 0 | 44 / 25 / 55 | 661 / 275 |
| `H00M` Defender | 2 | tank | STR | 19 / 5 / 10 | 1.75 / 0.35 / 0.9 | 6 | 230 | 0 | 87 / 18 / 45 | 1306 / 225 |
| `H000` Fallen | 2 | HP bruiser | STR | 24 / 11 / 9 | 1.8 / 0.65 / 0.55 | 2 | 250 | 0 | 94 / 36 / 30 | 1411 / 150 |
| `H00P` Paladin | 2 | battle healer | STR | 20 / 7 / 13 | 1.3 / 0.4 / 1.3 | 4 | 235 | 0 | 70 / 22 / 63 | 1051 / 315 |
| `H00N` Rider | 2 | fast AoE cavalry | STR | 11 / 16 / 9 | 1.4 / 1.05 / 0.55 | 2 | 280 | 0 | 65 / 56 / 30 | 976 / 150 |
| `H00X` Wrath | 2 | off-tank shapeshifter | INT | 14 / 11 / 9 | 1.4 / 1 / 0.6 | 3 | 250 | 60 | 68 / 50 / 32 | 1021 / 220 |
| `H00Q` Herald | 2 | melee assassin | AGI | 13 / 21 / 9 | 1 / 1.45 / 0.55 | 1 | 270 | 0 | 52 / 77 / 30 | 781 / 150 |
| `H00W` Sniper | 2 | ranged kiter | AGI | 12 / 19 / 9 | 0.75 / 1.7 / 0.55 | 0 | 265 | 0 | 41 / 85 / 30 | 616 / 150 |
| `H003` Overlord | 2 | deep-mana DoT caster | INT | 12 / 4 / 18 | 0.9 / 0.35 / 1.75 | 0 | 250 | 100 | 47 / 17 / 86 | 706 / 530 |
| `H00U` Sorcerer | 2 | glass-cannon burst | INT | 11 / 8 / 25 | 0.8 / 0.4 / 1.8 | 0 | 250 | 0 | 42 / 23 / 95 | 631 / 475 |
| `H00S` The Seer | 2 | armoured control caster | INT | 13 / 4 / 16 | 0.9 / 0.4 / 1.7 | 3 | 250 | 0 | 48 / 19 / 82 | 721 / 410 |
| `H2W0` Warcrafter | 2 | war-banner support | INT | 13 / 5 / 15 | 1.15 / 0.45 / 1.4 | 3 | 250 | 0 | 57 / 22 / 69 | 856 / 345 |
| `H00T` Keeper | 2 | mobile HoT healer | INT | 14 / 7 / 19 | 1 / 0.6 / 1.4 | 0 | 265 | 0 | 53 / 30 / 73 | 796 / 365 |
| `H00V` Prophet | 2 | mobile sturdy healer | INT | 13 / 5 / 19 | 1.1 / 0.3 / 1.6 | 0 | 260 | 40 | 55 / 16 / 81 | 826 / 445 |
| `H02L` Damned | 2 | fast, high-HP debuff support | INT | 16 / 5 / 18 | 1.25 / 0.3 / 1.45 | 0 | 270 | 0 | 64 / 16 / 74 | 961 / 370 |

Race heroes have `uhpm` 65 / 70 / 50 / 30 (Orc / Man / Elf / Elfie); at 10 they stand at 22 / 18 / 5, 21 / 9 / 14,
15 / 15 / 15 and 15 / 10 / 22. Elf lost its stock speed 270 (now 250) and one point of each attribute; Elfie gained 5 base
points; Orc and Man are unchanged.

Ops `tools/objops/feat-hero-stat-identity_w3u.json` (161 ops on 27 heroes): 153 sets and 8 `delete-field`s where the new
value equals the stock base and was stored (Berserk `ustr` 22, Soul Warden `uagi` 13, Herald `umvs` 270 on `Hpal`;
Warlock, Druid, Keeper, Prophet `uint` 19 and Cursed `ustr` 18 on `Hblm`). Readers go through `objedit.fields` (stored
value, else the stock default), as World Editor prunes stock-equal values. The 2026-12-02 template ops
(`feat-t2-stats_w3u.json`) are history.

Tests: `tests/hero_stats_test.py` (reads `map/war3map.w3u` and the rows in `professions.lua`: the per-hero table `HEROES`
for all 29 heroes, the rules above, and that `autotest/tests/hero_stats.lua` carries the same table); autotests
(`hero_stats.lua`, table `HeroStatsTemplate`: `stats(code, tier, level)`, `primary`, `lead`, `armor`, `moveSpeed`,
`baseMana`) `hero_stats_race_heroes` (levels 1 / 10), `hero_stats_tier1_template`, `hero_stats_tier2_template` (every row's
hero at 10 / 40 and 40 / 60: attributes, primary, max HP = `uhpm` + 15 x STR, max mana = `umpm` + 5 x INT, naked armour =
`udef`, default move speed = `umvs`), `hero_stats_tier1_swap`, `hero_stats_tier2_swap` (real `Professions.swap` at
`minLevel`: table stats, no drop except the role-lowered ones, the I03E item bonus carried exactly once). A new
profession needs its hero in `HEROES` of both tests, inside the budgets.

### Tier 2 (design: `design/tier2_skills.md` sections 1, 2; live rows below in "Tier-2 professions")
Tier-2 rows live in `TIER2_PROFESSIONS` (same file, compiled together with `PROFESSIONS`). Row shape, example:

```lua
{id = "defender", tier = 2, from = {"H00A"}, to = "H00M", mentor = "h0xx", minLevel = 40,
	skills = {"A0x1", "A0x2", "A0x3", "A0x4"},     -- lineage skill first, then N1 (signature), N2, N3; append only (save v2)
	inherits = {A0x1 = "A008"},                     -- U: A0x1 replaces the parent's A008
	granted = {"A0x1", "A0x2"},                     -- optional, default every skill (live rows grant all four)
	questDone = function(hero) return true end}     -- optional; book = "I0xx" optional too
```

- **K (kept)**: a skill code that is also in the parent row (Paladin's A00Q). It keeps its rawcode, its level and its tier (1),
  so tier-1 books still raise it and tier-2 books never do; it must be granted. **U (upgrade)**: a key of `inherits`;
  the parent skill must be in every `from` row and the upgrade itself must not be. Compile errors cover each rule
  (`tests/professions_test.lua`). Each compiled skill carries `tier`, `granted`, `kept`, `parent`/`parentId`.
- Swap levels (`Professions.transitionLevels(profession, oldLevelOf)`, pure): K at its old level (at least 1), U at
  `UPGRADE_LEVEL` 2 when the old hero had the parent at `UPGRADE_FROM` 3 or more, else 1, any other granted skill 1,
  the rest 0. `Professions.swap` reads them from the old hero before removing it and applies them with
  `Professions.applyLevels(hero, levels)`; level, XP, items, binding and pet are handled as for tier 1. A tier-1 swap
  is unchanged (every skill granted at 1).
- Checks at the tier-2 mentor: base (the tier-1 hero), level, book (only if the row has one), then the quest hook
  (`Professions.check(..., questDone)`, reason `"quest"`, message "<Profession>: <mentor name> has a task for you
  first."). The quest hook is the only place the personal quests plug in: `Tier2Quests.install(Professions.list)`
  (`quests/tier2_transition.lua`, at load) sets `questDone` on every row of tier 2 or more that has none, by profession
  id, so new rows are gated without editing them; the hook starts the quest on the first visit, hands in collect
  objectives and finishes the quest when everything is done, so the swap happens on that same visit
  (`systems/quests_and_world.md` "Tier-2 transition quests", design `design/tier2_quests.md`). Tests that swap through a
  mentor call `AT_Tier2QuestDone(hero, profession)` (harness) first.
- Mentor chain: on reaching `minLevel` (hero level-up event, registered in `Professions.init`) the player's hero gets
  "You can become <tier 2>. Return to <tier-1 mentor name>." once per hero and row (`Professions.newlyReady`, pure).
  At its own tier-1 mentor a hero whose next tier is open gets "To become <tier 2>, find <tier-2 mentor name>." per
  row plus a minimap ping on that mentor; the tier-1 mentor never swaps. The tier-1 visit is guidance only, the
  tier-2 mentor does not require it (no state to save).
- `Professions.install(list, baseList)` makes compiled rows live (lookups by hero type, `Professions.nextOf(heroTypeId)`
  = next-tier rows from a profession hero); tests use it for fixture rows. `grantSkills` adds only granted skills.
- Adding a tier-2 profession: objects (hero with empty `uhab`, 4 abilities with 5 levels, mentor unit placed once),
  append the hero to `HERO_TYPES` (save/load), a row in `TIER2_PROFESSIONS`, `SkillScaling` rows for scripted skills,
  and a transition quest row with the same id in `Tier2Quests` (without one the mentor always refuses).
  The generated autotests (`profession_<id>`, `_rejections`, `_skills`) handle bookless rows and check the K/U levels;
  `tier2_swap_fixture`, `tier2_book_learn_fixture`, `tier2_level_notice_and_mentor_guide_fixture`
  (`autotest/tests/tier2.lua`) prove the flow on stand-in rows (real H00M/H00P and tier-1 abilities).

### Tier-2 professions (live rows, 2026-11-30)
Owner decision 2026-11-30: no live row sets `granted`, so the swap gives all four skills at level 1 (U at 2 by the rule
above, K at its level); Tier-2 Book I (level 45) raises a tier-2 skill 1 → 2, Book II (level 50) 2 → 3, Book III `I2B3`
(level 55, 4500) 3 → 4, Book IV `I2B4` (level 60, 5500) 4 → 5 (revision 2; all four sold only by the
Gravewatch Spellbooks Vendor `n5B0` since 2026-12-07, owner: the mentors no longer sell books). A row with an `ult` also gets its ultimate, locked (see "Tier-2 ultimates"). The partial
`granted` mechanism stays for fixtures (`autotest/tests/tier2.lua`).
Mentors are `hfoo` copies of the parent's tier-1 mentor with the tier-2 hero's model, owned by Neutral Passive, with
only `Avul` (no shop abilities, no `usei` since 2026-12-07, `tools/objops/fix-wrath-mentors_w3u.json`; the swap works by
range, `MENTOR_RANGE`; tests `tier2_mentors_placed_without_books`, `tests/item_rules_test.py`). Placed by the agent (the owner
may move them; code finds them by type): in `war3mapUnits.doo` and in `src/generated/units.lua` (`CreateNeutralPassive`;
the Lua map creates preplaced units from the script, not from the .doo). No row has a book and no row sets `questDone`;
`Tier2Quests` gates every one with its personal transition quest. Ability ids `A2<profession letter><n>`, buffs `B2..`, mentors `h2M<n>` (own id range, so other
branches' new `A0xx` objects cannot collide). The second batch (Soul Warden `U`, Keeper `K`, Herald `H`, Sniper `N`,
Damned `M`; mentors `h2MA`..`h2ME`, summons `n2K1` treant and `n2N1` hawk) is built only from ops files
`tools/objops/tier2_<id>_<w3a|w3h|w3u>.json`, applied in the order soul_warden, keeper, herald, sniper, damned with
`python -I tools/objedit.py apply map/war3map.<ext> <ops>`; on top of the first slice's objects they reproduce the
committed binaries byte for byte. Its mentors are in `war3mapUnits.doo` and `src/generated/units.lua` like the others;
merged into `alfa-bosses` and verified in game 2026-11-30 (`h2ME` moved off a spider camp to (3000, -12250)).

| id | From | To | Mentor (x, y) | Skills (save order) | Granted on the swap | K / U |
|---|---|---|---|---|---|---|
| rider | H00B Berserk | H00N Rider | `h2M1` Mentor of the Riders (-20208, -6135) | A013 Rage of the Berserker, A2R1 Momentum, A2R2 Trample, A2R3 Cleave; ult A2R4 Whirlwind | all four, ult locked | K A013 |
| sorcerer | H00H Mage | H00U Sorcerer | `h2M2` Mentor of the Sorcery (-6458, -18037) | A2S1 Flamestrike, A2S2 Elemental Burst, A2S3 Frost Nova, A2S4 Arcane Aura; ult A2S5 Meteor | all four, ult locked | U A2S1 ← A01M |
| prophet | H00E Enchantress | H00V Prophet | `h2M3` Mentor of the Prophets (18356, 18661) | A016 Magic of Light, A2P1 Sanctuary, A2P2 Wellspring, A2P4 Holy Nova; ult A2P3 Resurrection | all four, ult locked | K A016 |
| defender | H00A Knight | H00M Defender | `h2M4` Mentor of the Defenders (-103, 3755) | A2D1 Bulwark, A2D5 Shield Slam, A2D3 Shield Charge, A2D4 Retribution; ult A2D6 Shield Wall | all four, ult locked | U A2D1 ← A008 |
| fallen | H00A Knight | H000 Fallen | `h2M5` Mentor of the Fallen (-639, -13882) | A2F1 Dark Strike, A2F2 Wrath Stance, A2F3 Blood Pact, A2F4 Soul Harvest; ult A2F5 Deathless Rage | all four, ult locked | U A2F1 ← A009 |
| paladin | H00A Knight | H00P Paladin | `h2M6` Mentor of the Paladins (-268, 2471) | A00Q Call of Courage, A2L1 Holy Shock, A2L2 Seal, A2L3 Brand of Light; ult A2L4 Divine Aegis | all four, ult locked | K A00Q |
| overlord | H00J Warlock | H003 Overlord | `h2M7` Mentor of the Overlords (-13617, -18795) | A01I Curse, A2O1 Soul Siphon, A2O2 Hex of Decay, A2O3 Dread Radiance; ult A2O4 Plague Nova | all four, ult locked | K A01I |
| warcrafter | H00F Shaman | H2W0 Warcrafter (new) | `h2M8` Mentor of the Warcrafters (-6637, -1860) | A01R Combat Balance, A2W1 War Banner, A2W2 Thunder Cloud, A2W3 Spirit Link; ult A2W6 War Drums | all four, ult locked | K A01R |
| seer | H00F Shaman | H00S The Seer | `h2M9` Mentor of the Seers (-20020, -5835) | A2E1 Chain Lightning, A2E2 Earthsplitter, A2E3 Storm Shield, A2E4 Storm Totem; ult A2E5 Maelstrom | all four, ult locked | U A2E1 ← A00T |
| soul_warden | H00D Soul Warden (was Battle Druid) | H00X Wrath (was Soul Warden) | `h2MA` Mentor of the Wrath (-9893, -7108) | A2U4 Primal Balance, A2U1 Spirit Leap, A2U2 Maul, A2U3 Spirit Form; ult A2U5 Spirit Beast | all four, ult locked | U A2U4 ← A01B |
| keeper | H00G Druid | H00T Keeper | `h2MB` Mentor of the Keepers (-4018, -64) | A2K1 Lifebloom, A2K5 Insect Swarm, A2K3 Thornbind, A2K4 Barkskin; ult A2K2 Grove Guardian | all four, ult locked | U A2K1 ← A00R |
| herald | H00C Bard | H00Q Herald | `h2MC` Mentor of the Heralds (-20645, -8799) | A2H1 Ambush, A2H2 War Song, A2H3 Lethal Precision, A2H4 Rallying Verse; ult A2H6 Final Crescendo | all four, ult locked | U A2H1 ← A05T |
| sniper | H00I Archer | H00W Sniper | `h2MD` Mentor of the Snipers (-20637, -8508) | A01L Archery, A2N1 Piercing Shot, A2N2 Fall Back, A2N3 Hawk Companion; ult A2N5 Deadeye | all four, ult locked | K A01L |
| damned | H00L Cursed | H02L Damned | `h2ME` Mentor of the Damned (-571, -14270) | A019 Scream of Terror, A2M1 Doom Brand, A2M2 Drain Spirit, A2M3 Wail of the Damned; ult A2M4 Requiem | all four, ult locked | K A019 |

`H00N` and `H00M` had learnable `uhab` abilities in their data (`A000,A005,A002,A003,A006` / `A04A,A04E,A048,A04B`);
both lists are empty now, like every profession hero.

Object data rules for tier-2 skills (2026-11-30, owner review; ops `tools/objops/tier2_polish_w3a.json`):
- Command card (owner decision): a tier-2 kit's skills sit in Q W E R in the order of the row's `skills` (`abpx` = index,
  `abpy` 2), so a K skill is on Q; its tier-1 kit gives Q to the K skill and moves the skill that held Q to the freed
  slot (Knight A00Q/A009, Shaman A01R/A00T, Archer A01L/A01N, Cursed A019/A01C, ops `tools/objops/skills_slots_w3a.json`).
  Every row uses each slot once and the hotkey (`ahky`) and the `(Q)`.. in the title follow the slot (autotest
  `skill_command_card_slots`).
- Stock Channel `ANcl` puts the Death Pact spiral on the caster, the target and the effect point; every `ANcl` copy sets
  `acat`, `atat` and `aeat` (empty where the script draws the effect; Resurrection, Seal, Rallying Verse, Hawk Companion,
  Grove Guardian and Spirit Link get a stock cast effect).
- `Ainf` copies (A2K1 Lifebloom, A2P2 Wellspring, A00R Regeneration, the unused A049, like the owner's A01R) have
  autocast; empty `aoro`/`aorf` remove it, so
  the button no longer jumps to the stock turn-off slot (2, 2) with the turn-off tooltip.
- Tooltips (`aub1`) follow the owner's tier-1 style: one or two short sentences, every number highlighted
  (`|cffffcc00..|r`), formula as `flat + k x STAT` (the `balance` autotest looks for it), then the power line, the
  cooldown or "Passive ability", and "Upgraded with Spellbooks." on levels 1-4.

Kits as built (numbers L1 / L2; L3-L5 in `SkillScaling.ROWS` and the tooltips):
- **Rider** (`heroes/spells/rider.lua`, `Rider`): A2R1 Momentum (passive icon, `AEev` 0 %): each attack on an enemy adds a
  stack (max 5, lost 3 s after the last attack); the attack that finds 5 stacks is the Crushing Blow: a scripted
  physical hit of `40 + 0.4 x STR` / `45 + 0.45 x STR` (spell power applies) on the target and, with Cleave learned,
  `bonus x nca1` on every other enemy within the cleave radius of the target (stock cleave ignores `BlzSetEventDamage`);
  the stacks reset. A2R2 Trample (`AOws`, stock damage and terrain deformation 0, stun 0.01 s): enemies within 300 take
  `95 + 0.8 x STR` / `105 + 0.85 x STR` physical, x (1 + 0.1 per Momentum stack, all spent) and lose 4 / 5 armor for 6 s
  (`UnitDeltas.timed`). A2R3 Cleave (`ANca`, object data only): 25 / 30 % within 200. CD 10 / mana 50, 55.
- **Sorcerer** (`heroes/spells/sorcerer.lua`, `Sorcerer`; attunement per Sorcerer, `Sorcerer.attune` for tests): A2S1
  Flamestrike (`ANcl` point, order `flamestrike`, range 800, area cursor; a `Cast` skill, 1.5 s): 0.8 s after the cast
  finishes (a `FlameStrikeTarget` mark, then the pillar and 3 s of embers) enemies within 225 of the point take `140 + 1.2 x INT` /
  `155 + 1.25 x INT` and a 3-tick burn of `80 + 0.65 x INT` / `90 + 0.7 x INT` (row `second` set); sets Fire. A2S3 Frost
  Nova (filler since 2026-12-09: `ANcl` unit target, order `frostnova`, range 700, area 250; a `Cast` skill, 1.5 s, cooldown
  = the cast): `45 + 0.35 x INT` / `50 + 0.35 x INT` (L3-5 55 + 0.4, 60 + 0.4, 65 + 0.4) to the target (x 1.5,
  `Sorcerer.NOVA_MAIN`) and x 0.7 (`Sorcerer.NOVA_SPLASH`) to enemies within 250 of it; the 3 s frost slow and the nova
  art come from a `DummyCast` of `A3E6` (`AUfn` copy, damage 0, mana and cooldown 0, range 2000) at the finish; sets
  Frost. Thermal Shock x 1.3: Flamestrike on a target chilled by Frost Nova (mark
  `sorcerer_chill`, 4.5 s `Sorcerer.CHILL_TIME`, longer than the 3 s stock slow so that Flamestrike's cast point,
  1.5 s cast and 0.8 s delay right after Frost Nova land inside it; only a mark on the target at the landing counts),
  Frost Nova on a burning one (`sorcerer_burn`, 3 s, the burn's own length). A2S2 Elemental Burst (`AHtc`, stock damage
  and slow 0): enemies within 300 take `200 + 1.65 x INT` / `225 + 1.7 x INT`; Fire adds a 3-tick burn of 30 % of it,
  Frost stuns 1 s (one `DummyCast` of `A2S6`, an `ACtb` copy with 0 damage, per enemy), none x 1.25; the attunement is
  spent. A2S4 Arcane Aura (`AHab`, Hab1 0.75 / 1.0 mana/s absolute, r 900): +3 / 4 / 5 / 6 / 7 % Spell Critical Chance
  (`spellCritChance`, spell power until 2026-12-08, owner: same numbers, other stat) per allied player hero within 900,
  at most 4 (`Sorcerer.auraCrit`, a cached `Stats.addSource` refreshed every 1 s while the Sorcerer holds the aura and
  once more after it is gone). CD 10 / 14 / 1.5 (Frost Nova: the cast), mana 80, 90 / 90, 100 / 17, 19, 22, 24, 26.
- **Prophet** (`heroes/spells/prophet.lua`, `Prophet`): A2P1 Sanctuary (`ANcl` point, order `blizzard`, r 300, 6 s
  `Zones` zone tagged `sanctuary`): allies inside heal `20 + 0.2 x INT` / `22 + 0.22 x INT` per second (`Heal.apply`,
  6 ticks) and take 10 / 12 % less damage (`Damage.onBefore`, `Zones.covering`). A2P2 Wellspring (`Ainf`, all Inf fields
  0, requirement cleared, buff `B2P1`, 10 s on an ally or self): +3 / 4 mana per second (0.5 s ticks) and every spell
  the ally casts in that time gets its mana cost back until 150 / 200 mana in total are refunded (since 2026-12-09; it was
  the first spell only, which a 7-16 mana Magic of Light filler would have wasted; `spring.left`, `Prophet.spend`;
  `Spells.onCast`: at the effect for instant spells, at the finish for `Cast` skills, so an interrupted cast does not use
  it; Wellspring itself excluded).
  A2P4 Holy Nova (revision 2, `ANcl` no target, order `roar`, r 450 from `aare`, CD 9, mana 70, slot R where Resurrection
  was): injured allied units within 450 (the Prophet too) heal `120 + 1.0 x INT` (L2-5 by the curve: 135 + 1.05 ..
  180 + 1.2), enemies within 450 take `80 + 0.7 x INT` (90 + 0.75 .. 120 + 0.9) elemental. **Ultimate A2P3
  Resurrection** (same object, now 3 levels, `areq` `R2U0`, button (2, 1) key D; `ANcl` point, order `resurrection`, 3 s
  follow-through, Ncl5 0 so a move order cancels it; a `Cast` skill, cast time 3.0 s, `Prophet.CHANNEL_TIME`): when the cast
  finishes (any order, stun, silence or death before that interrupts it and gives mana and cooldown back), every dead allied player hero within 300 of the point is revived where it fell with 30 / 40 /
  50 % HP and mana (`Prophet.REVIVE_SHARE`) and its pending village respawn is cancelled (`Respawn.revived`).
  CD 20 / 25 / 9, mana 110 / 50 / 70; ult CD 150 / 120 / 90, mana 150.
- **Defender** (`heroes/spells/defender.lua`, `Defender`; pilot of the ultimates, revision 2): A2D1 Bulwark (copy of
  A008, Devotion Aura self only): Had1 holds the flat armor 4 / 5, `HeroPassives.refresh` adds `0.05 x STR` armor and
  +6 / 8 % max HP as `UnitDeltas` (the HP share is taken from the max HP without its own bonus); Parry 5 / 5.8 / 6.5 /
  7.3 / 8 % by rank (`Defender.bulwarkParry`, owner 2026-12-08: rank 1 equals Steel Armor 5, so a promotion never lowers
  it) through the same live source as Steel Armor (`HeroPassives.armorParry`: Bulwark alone when both are held). A2D5 Shield Slam
  (`ANcl` unit target, order `slow`, range 200, CD 10, mana 50, slot W where Shield Wall was): `120 + 3 x ARMOR` /
  `135 + 3 x ARMOR` physical (curve: 150 / 165 / 180), a stun of 1 / 1 / 1.25 / 1.25 / 1.5 s (`DummyCast` of `A2D7`, an
  `ACtb` copy with 5 levels and 0 damage) and the target deals 20 / 22 / 24 / 26 / 28 % less damage for 6 s (mark
  `shield_slam`, one per target, `Damage.onBefore` on every hit it deals). A2D3 Shield Charge (`ANcl` unit target, order
  `thunderbolt`, range 700): `Dash` slide 0.3 s to 90 short of the target, then the target and enemies within 250 of it
  take `160 + 3.5 x ARMOR` / `180 + 3.5 x ARMOR` physical and are ordered to attack the Defender every 1 s for 3 / 3.5 s
  (heroes and `Boss.isBoss` units are skipped). A2D4 Retribution (passive icon, `AEev` 0 %): an enemy's attack from
  within 250 deals `15 + 0.1 x STR` / `17 + 0.12 x STR` elemental back, once per 0.5 s per attacker. CD 12 / mana 60, 65
  for the charge. **Ultimate A2D6 Shield Wall** (`Absk`, bsk1-3 0, 3 levels, buff `B2D2` (a `Bbsk` copy, no art) as the
  visual, button (2, 1) key D, CD 90 / 80 / 70, mana 100): for 10 / 12 / 14 s (timed in Lua, `Defender.wallLeft`) the
  Defender takes 25 / 30 / 35 % less damage and his attacks deal x 0.75; a hit from an enemy on another allied player
  hero within 400 keeps 1 - 20 / 25 / 30 % and the share is dealt to the Defender as a physical hit from the same source
  (his armor and wall apply; a module flag keeps the nested hit from being shared again or weakened twice). All in
  `Damage.onBefore` registered at file load, so before `Difficulty`. The wall ends early on his death. The old toggle
  `A2D2` and its buff `B2D1` are deleted.
- **Soul Warden** (`heroes/spells/soul_warden.lua`, `SoulWarden`; revision 2; the hero is named Wrath). `H00X` has its own
  stat line since 2026-12-09 ("Hero stats"), primary attribute INT since 2026-12-07 (`upra`, was STR): STR 14 + 1.4, AGI 11 + 1.0, INT 9 + 0.6,
  armour 3, base HP `uhpm` 1, base mana `umpm` 60 (220 mana at 40, 250 at 50 for the 150-mana ult), base damage `ua1b` 0 and
  dice 1d1, so the whole white attack comes from the stats: at level 40 (STR 68, AGI 50, INT 32) the attack is 38 (the
  2026-12-02 template had STR 79, AGI 49, INT 32, attack 41, HP 1186; revision 2 had 36 with STR 12 + 0.5, AGI 6 + 0.25,
  INT 10 + 0.4, `uhpm` 301; HP at 40 is now 1021). **Mode** = Bear while STR >= AGI, else Wolf (`SoulWarden.mode`, read live); every
  skill scales from `S` = max(STR, AGI) (`SkillScaling` stat source `S`). **A2U4 Primal Balance** (lineage U ← A01B
  Druid Armour, passive icon `AEev` 0 %, slot Q): every STR, AGI and INT point is `SoulWarden.PRIMAL_SHARE` 0.25 attack
  (0.5 before the stat template; the tooltip says 0.25): `HeroPassives.refresh`
  (1 s tick, item changes, level-up) sets the base damage delta `floor(0.25 x (STR + AGI + INT)) - floor(0.5 x INT)` (the engine's bonus of the primary
  attribute, read live by `Stats.primaryAttributeDamage`, so the attack is the same with any primary) as
  `UnitDeltas` key `A2U4` (a hero's base damage getter and setter both include the primary bonus, `libs.md`). It shows
  the mode as a buff: hidden self auras `A2U6` (buff `B6U1` Bear Mode) / `A2U7` (`B6U2` Wolf Mode), off the card, plus
  a floating "Bear mode" / "Wolf mode" on a change. Its defence is a live `Stats` source (`SoulWarden.primalStats`,
  2026-12-08; test hook `CombatStats.random`): Bear: `blockChance` 25 / 27 / 29 / 31 / 33 % and `blockAmount`
  `20 + 0.25 x STR` (the Block rule: never below 3, "Block" tag). Wolf: +10..18 % attack speed (attack cooldown delta, key
  `A2U4`) and `dodge` 8..12 %, rolled by the avoid rule together with item dodge under the 50 % cap, before crit; a dodged
  attack floats the white "Dodge" and runs no hit handler (until 2026-12-08 a private roll after the stat avoidance, outside
  the cap, with a blue "dodge"). Both show in the stat panel. A2U1 Spirit Leap (`ANcl` point,
  order `earthquake`, range 700, r 200): `Dash` arc 0.35 s to the point, stopping before the first unwalkable point (no leaping over walls, gates or pathing blockers; `tier2_soul_warden_leap_stops_at_blockers`); enemies within 200 take `130 + 1.1 x S` /
  `145 + 1.15 x S` physical; Bear: Spirit Bound 6 s (mark `spirit_bound`: their damage to anyone but a Warden that bound
  them is x (1 - 20..40 %)); Wolf: Rent 6 s (mark `spirit_rend`: they take +15..23 % from that Warden, attacks and
  spells). A2U2 Maul (`ANcl` unit, order `parasite`, range 200): `130 + 1.05 x S` / `145 + 1.1 x S` physical; Bear: a
  0.5 s stun (`DummyCast` of `A2U8`, an `ACtb` copy, buff `BPSE`) and, in a Bear Spirit Form, 60 % to every other enemy
  within 300 he bound; Wolf: a bleed of 40 % of the computed hit in 4 ticks over 4 s, x 1.5 on a target he rent (the
  ticks also get the Rend bonus). A2U3 Spirit Form (`Absk`, order `berserk`, 15 s timed in Lua, mode taken at the cast):
  Bear: takes 20..40 % less, model x 1.3, block chance +15 points while the form lasts and he is in Bear mode (40 % at level 1); Wolf: +25 % attack speed, +15 %
  move speed (of the default speed, `UnitDeltas` key `A2U4`; test `tier2_soul_warden_leap_keeps_move_speed`), attacks heal him 15 / 17 / 19 / 21 / 23 % of their landed damage, no scale and no
  reduction. CD 14 / 7 / 45, mana 60 / 35, 40 / 100. **Ultimate A2U5 Spirit Beast** (`ANcl` no target, order
  `spiritwolf`, 3 levels, (2, 1) D, CD 120 / 105 / 90, mana 150): for 20 / 25 / 30 s (timed life); Bear: one spirit bear
  `n6U1` (`ngz1` copy) with `1500 + 15 x STR` HP and `30 + 0.3 x STR` attack, which orders non-hero, non-boss enemies
  within 300 to attack it at the cast and every 3 s; Wolf: two spirit wolves `n6U2` (`osw1` copies) with
  `600 + 6 x AGI` HP and `40 + 0.4 x AGI` attack each (base damage minus the 1d1 dice). The beasts come back toward the
  Warden (attack-move) beyond 700; a new cast kills the old ones. Bear attack and wolf HP are decisions (the spec gives
  only bear HP and wolf attack).
  Save: Primal Balance took Druid Armour's index 1 in `skills` (the Defender precedent), so a code from before loads
  Druid Armour's level onto Primal Balance and the ult locked; Druid Armour itself stays only on the Battle Druid.
- **Keeper** (`heroes/spells/keeper.lua`, `Keeper`): A2K1 Lifebloom (`Ainf`, Inf fields 0, requirement cleared, buff `B2K1`,
  8 s, range 600): one 1 s tick per target of `(105 + 0.85 x INT) / 8` / `(120 + 0.9 x INT) / 8` per stack, up to 3
  stacks (each cast adds one, restarts the 8 s and takes the latest numbers); it blooms for `50 + 0.4 x INT` /
  `55 + 0.45 x INT` per stack when the time runs out, or at once when a hit would leave the ally under 35 % of max HP
  (`Damage.onAfter`, before the hit lands, so a bloom can save him; that ends the Lifebloom). A2K5 Insect Swarm
  (revision 2, `ANcl` point, order `carrionswarm`, r 250 from `aare`, range 700, CD 12, mana 70, slot W where Grove
  Guardian was): enemies within 250 of the point get one `DummyCast` of `A2K6` (`ANsi` Silence copy, 1 level, r 250,
  2 s, buff `BNsi`) and a 6-tick DoT of `180 + 1.5 x INT` (L2-5 by the curve: 200 + 1.55 .. 265 + 1.7) elemental in
  total, read at the cast; one swarm per enemy, a new one replaces it. **Ultimate A2K2 Grove Guardian** (same object,
  now 3 levels, `areq` `R2U0`, button (2, 1) key D; `ANcl` point, order `forceofnature`, CD 90 / 80 / 70, mana 150; a `Cast` skill, 2.0 s):
  treant `n2K1` (`efon` copy) for 30 / 35 / 40 s with `600 / 700 / 800 + 8 x INT` HP and `24 / 26 / 28 + 0.25 x INT`
  base damage (`Zones.summon`; the attack is not in the design, these are the old L3-L5 values at hero 50-60); when it
  lands, injured allies within 400 of the point heal `150 + 1.5 x INT` (row `second`); a `Zones` zone following it heals
  injured allies within 400 by `10 + 0.10` / `12 + 0.12` / `14 + 0.14 x INT` per second; a new cast kills the old
  treant. A2K3 Thornbind (`ANcl`
  unit, order `entanglingroots`, range 600; a `Cast` skill, 1.5 s; the 2 s root is a `DummyCast` of `A3D1`, an `AEer`
  copy with Eer1 0 and buff `BEer`, at most once per target per 10 s, `Cast.takeControl`): the filler since 2026-12-09
  (cooldown = the cast, mana 14, 16, 17, 18, 20): `65 + 0.55 x INT` / `75 + 0.6 x INT` (L3-5 80 + 0.6, 90 + 0.6,
  100 + 0.65) elemental; 40 % (`Keeper.THORN_SHARE`, 50 % before) of what landed (`Damage.deal`'s second
  result) heals the allied player hero with the lowest HP share within 700 of the Keeper (`Targets.mostInjuredHero`).
  A2K4 Barkskin (`ANcl` ally target, order `antimagicshell`, range 600; an `Ainf` copy would share Lifebloom's
  `innerfire` order): 10 s, 15 / 18 % less damage taken, Lifebloom ticks and blooms on it x 1.25. CD 4 / 12 / 1.5 / 18,
  mana 40, 45 / 70 / 14, 16 / 50.
- **Herald** (`heroes/spells/herald.lua`, `Herald`; `H00Q` is AGI now: primary `AGI`,
  AGI 21 + 1.45, STR 13 + 1.0, INT 9 + 0.55, armour 1, speed 270, "Hero stats"; its old `uhab` `A000,A005,A002,A003,A006` is empty):
  A2H1 Ambush (`AOwk` copy of A05T, stock backstab 0, invisibility 20 / 25 s, +30 / 40 % speed): the first attack out
  of it (buff `BOwk` read on the attack event, bonus on its damage, 3 s window) deals `170 + 1.0 x AGI + 0.5 x ATK` /
  `190 + 1.05 x AGI + 0.5 x ATK` physical and Exposes the target 6 s (mark `exposed`): the Herald's attacks on it always
  crit, allied attacks deal x 1.1; it also starts Crescendo. A2H2 War Song (`AOae`, buff `B2H1`, r 600): +8 / 10 % move
  and +10 / 12 % attack speed; Crescendo adds the hidden `A2H5` (same aura, buff `B2H2`, button off the card) at the
  same level for 4 s (removed only if the add succeeded). A2H3 Lethal Precision (passive icon, `AEev` 0 %; since
  2026-12-07 a live `Stats` source, `Herald.critStats`): `critChance` 15 / 18 / 21 / 24 / 27 % and `critDamage`
  `0.10 + 0.003 x AGI`, so his attacks and physical skills crit for x (1.6 + 0.003 x AGI) plus any crit damage from items,
  yellow number ("Combat stats" in `game_systems.md`); his attacks on a target he Exposed are a sure crit at that multiplier
  (`Damage.critIf(Herald.forcesCrit)`). A2H4 Rallying Verse (`ANcl` no target, order `roar`):
  allies within 400 lose negative buffs (`UnitRemoveBuffs(u, false, true)`) and deal +15 / 20 % damage (attacks and
  spells, mark `rallied`) for 4 / 5 s. CD 10 / 18, mana 60 / 70.
- **Sniper** (`heroes/spells/sniper.lua`, `Sniper`; `H00W` was an `Hblm` copy with INT primary: now `AGI`,
  AGI 19 + 1.7, STR 12 + 0.75, INT 9 + 0.55, speed 265, "Hero stats"): A2N1 Piercing Shot (`AUcs`, stock damage 0, distance 1000, missile art Moon
  Priestess arrow; not Shockwave, which fells trees): enemies within 100 of the 1000 line toward the target point take
  `250 + 2.05 x AGI` / `280 + 2.1 x AGI` physical, the n-th along the line x 0.8^(n-1) (`Targets.line`). A2N2 Fall Back
  (`ANcl` point, order `rainoffire`, range 400): enemies within 250 of the start get a `DummyCast` of `A2N4` (`ACsw`
  copy, 40 % move slow, 2 s), then a 0.25 s `Dash` slide to the point; the next attack on an enemy within 4 s adds
  `190 + 1.55 x AGI` / `215 + 1.6 x AGI` physical. A2N3 Hawk Companion (`ANcl` no target, order `spiritwolf`): hawk
  `n2N1` (`hgry` copy, War Eagle model, `Avul`, attack every 1 s) for 45 s; every 0.5 s it is ordered onto the last unit
  the Sniper attacked, or back to him beyond 500; its own hits are zeroed and the Sniper deals `15 + 0.25 x AGI` /
  `17 + 0.27 x AGI` physical instead (kill credit, spell power), plus -1 armor per hit (mark `hawk_shred`, max 3 / 4,
  `UnitDeltas` key per Sniper, all back 6 s after the last hit); a new cast replaces the hawk and keeps the target. The
  remembered target lives only as long as a hawk: the Sniper's death (`EVENT_PLAYER_UNIT_DEATH`) dismisses the hawk at once
  and clears the target, the Fall Back empowerment and a Deadeye aim, as does the hawk's expiry, so a hawk summoned after
  a revive stays leashed until he attacks again. CD 9 / 12 / 50, mana 50,
  55 / 40 / 75.
- **Damned** (`heroes/spells/damned.lua`, `Damned`; `H02L` (was `H023`, now Doomed) is a stock Jaina copy: its default `uhab` is now empty and its
  base mana 12312 removed): A2M1 Doom Brand (`ANcl` unit, order `doom`, range 700): mark `doom_brand` for 10 s; the first
  hit (attack or spell, amount > 0, `Damage.onAfter`) from each distinct allied player hero (the Damned too) on it adds
  `50 + 0.45 x INT` / `55 + 0.5 x INT` elemental from the Damned (taken at the cast with his spell power; the nested hit
  never counts), for 4 / 5 heroes. A2M2 Drain Spirit (`ANcl` unit, order `soulburn`, range 600; not a channel, the
  Damned may move): `DRAL` tether moved every 0.1 s, 5 ticks of a fifth of `275 + 2.3 x INT` / `310 + 2.35 x INT`
  elemental, each healing `Targets.mostInjuredHero` within 600 of the Damned by what landed; ends beyond 750 or on a
  death; a new cast replaces the drain. A2M3 Wail of the Damned (`ANcl` no target, order `starfall`): enemies within 400
  take +12 / 15 % damage for 5 s (mark `wailed`), and the non-hero, non-boss ones flee for 1.5 / 1.75 s (a move order
  300 away from the Damned every 0.2 s, `stop` at the end; their attacks deal 0 meanwhile). CD 12 / 14 / 22, mana 40 /
  70 / 90.

Batch A (Fallen, Paladin, Overlord, Warcrafter, The Seer; built without the game, unverified in game until the
`tier2_skills_a` autotests have run): object data comes from ops files `tools/objops/tier2_<id>_<w3a|w3h|w3u>.json`
(`objedit apply`, in the order fallen, paladin, overlord, warcrafter, seer; each file only adds objects or changes this
batch's heroes). Their mentors exist only in `src/generated/units.lua` so far (the `war3mapUnits.doo` copy is for the
game lane). Save hero numbers: H000 20, H00P 21, H003 22, H2W0 23, H00S 24.
- **Fallen** (`heroes/spells/fallen.lua`, `Fallen`; H000 is a STR hero now: `upra` STR,
  STR 24 + 1.8, AGI 11 + 0.65, INT 9 + 0.55, "Hero stats"): A2F1 Dark Strike (`ANcl` unit target, order `thunderbolt`, range 200): physical `145 + 0.95 x ATK` /
  `165 + 0.95 x ATK` and a self-heal of `40 + 0.4 x STR` / `45 + 0.45 x STR` (`Heal.apply`); Wrath x 1.3 damage, Ward
  x 2 heal, each soul +15 % to both, the strike spends all souls. A2F2 Wrath Stance (`AEim` toggle copied from Shield
  Wall, buff `B2F1`, CD 2, no mana): on = Wrath, attacks +15 / 18 %; off = Ward, the Fallen takes 12 / 15 % less damage
  (`Damage.onBefore`). A2F3 Blood Pact (`Absk`, order `berserk`, buff `B2F2`, bsk2 +30 / 35 % attack speed, bsk1 and bsk3
  0, 8 / 9 s, CD 20, no mana): costs 15 % of the current life (`SetWidgetLife`, never below 1); attacks under the buff
  heal 20 / 25 % of the damage they deal. A2F4 Soul Harvest (passive icon, `AEev` 0 %): an enemy that dies within 3 s
  of any damage from the Fallen (whoever lands the kill) gives a soul (`SkillMarks` `fallen_soul`, at most 3..7, all
  fade 60 s after the last one), shown as floating text. CD 8 / mana 50, 55 for Dark Strike. The Padshii `A04*` objects
  stay untouched and unused.
  Revision 2: Wrath also gives +15 / 17 / 19 / 21 / 23 % attack speed and +10..18 % move speed (attack cooldown and
  move speed deltas, `UnitDeltas` key `A2F2`, recomputed 0.1 s after an `immolation` / `unimmolation` order, on a soul
  change and on the 1 s `HeroPassives` tick), the Fallen takes +12 % damage in Wrath, and each of his attacks costs him
  10..18 % of the damage it landed (`SetWidgetLife` after the hit, never below 1 HP, not damage). Ward also heals him
  10..18 % of every hit he takes, as landed after block and armor (`Damage.onAfter`, `Heal.apply`, heal power applies).
  Each soul gives +1 % attack speed, +1 % attack damage (attacks only, `Damage.onBefore`) and +1 % move speed (same
  deltas as Wrath). **Ultimate A2F5 Deathless Rage** (`ANcl` no target, order `roar`: an `Absk` copy would share
  Blood Pact's `berserk` order; 3 levels, (2, 1) D, CD 120 / 105 / 90, mana 100): for 8 / 9 / 10 s (timed in Lua,
  Unholy Frenzy art over his head) a hit can take him to 1 HP but not below (`Damage.onFinal`, after every
  `onBefore` handler incl. `Difficulty` and Spirit Link); when it ends he heals 30 / 40 / 50 % of the damage he would
  have taken during it (the amounts before the floor). Death by other means ends it.
- **Paladin** (`heroes/spells/paladin.lua`, `Paladin`; H00P `uhab` emptied, it held `A04I,A047,A04H,A04G`): A2L1 Holy
  Shock (`ANcl` unit target, order `holybolt`, range 700, friend/enemy/self): ally or self healed `125 + 1.75 x INT` /
  `140 + 1.8 x INT`, enemy takes `95 + 0.8 x STR` / `105 + 0.85 x STR` elemental; structures ignored. A2L2 Seal (`ANcl`
  unit target, order `innerfire`, range 600): 6 ticks over 6 s, enemy `125 + 1.05 x STR` / `140 + 1.1 x STR` elemental
  in total, ally `190 + 2.6 x INT` / `215 + 2.65 x INT` healed in total; one Seal per unit, a new one replaces the old.
  A2L3 Brand of Light (`Aamk` copied from A01E, no buff): the Paladin's attacks brand the target for 5 s at 20 / 22 %
  (`SkillMarks` `paladin_brand`, `Paladin.roll` is the test hook); the next attack on it by another allied player hero
  heals that hero `30 + 0.5 x INT` / `35 + 0.55 x INT` (the Paladin's INT and heal power); the Paladin's own attacks
  never use his brand. Its `Istr`/`Iint` get +4 / 5 % of base STR and INT through `HeroPassives` (rows keyed by code and
  field now). CD 6 / 12, mana 45, 50 / 55, 60. **Ultimate A2L4 Divine Aegis** (revision 2; `ANcl` unit target, order
  `antimagicshell`, range 700, targets `air,friend,ground,hero,self,vulnerable,invulnerable`, 3 levels, `areq` `R2U0`,
  button (2, 1) key D, CD 120 / 105 / 90, mana 150): an allied hero or the Paladin takes no damage for 3 / 3.5 / 4 s
  (`Damage.onBefore` sets every hit to 0, attacks and spells; `Paladin.aegisLeft`; Divine Shield model on the target),
  then heals `300 + 3.0` / `350 + 3.1` / `400 + 3.2 x INT` (the Paladin's INT and heal power when it ends; no heal if the
  target died or the Paladin was removed). A recast on the same target restarts it. Life lost outside `Damage` (Spirit
  Link's `SetWidgetLife` share, Blood Pact) is not blocked.
- **Overlord** (`heroes/spells/overlord.lua`, `Overlord`): A2O1 Soul Siphon (`ANdr` Life Drain, order `drain`, range 600,
  Ndr2/4/5 0, Ndr1 0.0001 (at 0 the engine refuses the order), duration 4.25 s so the 8th tick lands inside the channel): the Overlord's filler since 2026-12-09.
  `Channel.track` ticks every `Overlord.siphonStep` = 0.5 s / (1 + Casting Speed, read at the effect; never below `SIPHON_STEP_MIN` 0.05 s)
  while the order holds, 8 ticks of `(145 + 1.2 x INT) / 8` / `(160 + 1.2 x INT) / 8` (L3-5 180 + 1.25, 195 + 1.25,
  210 + 1.3) elemental, each healing the Overlord 40 % of the tick; the cooldown is restarted at the effect to 8 x the
  step (object `acdn` 4.0) and ended at the 8th tick, when the Overlord is ordered to stop; a target beyond 800 ends it
  too. A2O2 Hex of Decay (`AEsh` copied from A01M,
  stock damage 0, buff `B2O1`, 12 s): 12 ticks of `(275 + 2.3 x INT) / 12` / `(310 + 2.35 x INT) / 12` elemental; when the
  target dies the hex moves with its remaining ticks to the nearest enemy within 450 that has none of this Overlord's
  hexes, else it ends; a recast on the same target restarts it. A2O3 Dread Radiance (passive icon, `AEev` 0 %): every
  1 s each player hero with it deals `10 + 0.08 x INT` / `11 + 0.09 x INT` elemental to every enemy within 300 / 325.
  CD 4 (the channel) / 10, mana 32, 36, 40, 44, 48 / 60, 70.
- **Warcrafter** (`heroes/spells/warcrafter.lua`, `Warcrafter`; hero `H2W0` is new: a copy of H00S (`Hblm`, INT) with
  name Warcrafter and the fel orc warlock model `units\demon\ChaosWarlock\ChaosWarlock.mdl`; the gallery `nchw` stays
  as it is): A2W1 War Banner (`ANcl` point, order `healingward`, range 600): a `Zones` zone (tag `war_banner`, r 450,
  12 s) with ward `n2W1` (copy of the `h01T` dummy with a banner model, `Avul,Aloc,A2W4`); `A2W4` (`AHad` copy, not a
  hero ability, Had1 3..7 by level, allies, buff `B2W1`) gives the armor, set to the skill level on the ward; damage of
  any allied unit standing inside is x 1.10 / 1.12 (`Damage.onBefore`, attacks and spells). A2W2 Thunder Cloud (`ANcl`
  point, order `monsoon`, range 700): zone r 250, 6 s, ward `n2W2` with `A2W5` (`Aasl` copy, Slo1 -25 / -30 % move (signed: a positive factor speeds up), Slo2 -
  15 / 20 % attack speed, buff `B2W2`); every 1 s one random enemy inside takes `20 + 0.2 x INT` / `25 + 0.25 x INT`
  elemental (amount read at the cast) with a lightning; the cloud's end removes `B2W2` from enemies around it (an aura buff outlives its ward). A2W3 Spirit Link (`ANcl` no target, order `spiritlink`): links
  the Warcrafter and the nearest 4 allied player heroes within 600 for 6 / 8 s; damage from an enemy to a member is
  reduced by 0 / 10 % and split evenly between the living members by `SetWidgetLife` (registered in `Warcrafter.init`,
  after Difficulty; never below 1 HP, what a member cannot take stays on the target; a hero is in one link at a time).
  CD 25 / 16 / 40, mana 75 / 70 / 100.
- **The Seer** (`heroes/spells/seer.lua`, `Seer`; Static = `SkillMarks` `seer_static` owned by the Seer, at most 3, 8 s):
  A2E1 Chain Lightning (`ANcl` unit target, order `chainlightning`, range 700; a `Cast` skill, 1.5 s; the filler since
  2026-12-09, cooldown = the cast): `60 + 0.5 x INT` / `70 + 0.55 x INT` (L3-5 75, 85, 90 + 0.55)
  elemental, then 2 / 3 bounces (L3-5: 3, 4, 4) to the nearest enemy not hit yet within 500, each 30 % weaker
  (`Seer.FALLOFF`, 25 % before); every hit adds 1 Static. A2E2 Earthsplitter (`AUim` Impale, order `impale`, Uim3 damage 0, Uim1 800, stun 0.75 s from the stock
  wave): enemies within 125 of the 800 line from the Seer toward the target point take `170 + 1.4 x INT` /
  `190 + 1.45 x INT` elemental x (1 + 0.2 per Static of this Seer), the Static is spent (`Targets.line`). A2E3 Storm
  Shield (`Alsh`, order `lightningshield`, Lsh1 0, `areq` cleared, ally or self, buff `B2E1`, 8 s): a `Zones` zone following the ally
  (r 200) deals `10 + 0.08 x INT` / `11 + 0.09 x INT` elemental per second to enemies inside and adds 1 Static every
  2 s; a recast on the same ally replaces it. A2E4 Storm Totem (`ANcl` point, order `stasistrap`, range 700): ward
  `n2E1` (stock Stasis Ward `otot` model, `Avul,Aloc` only) for 15 s, every 1.5 s zaps the nearest enemy within 600 for
  `20 + 0.15 x INT` / `22 + 0.17 x INT`; while it stands within 800 of the Seer, each Chain Lightning also starts a 50 %
  copy from the totem when its cast finishes at the same target (it adds Static too); one totem per Seer, a new one replaces the old.
  CD 1.5 / 12 / 15 / 30, mana 11, 12 / 75, 85 / 60 / 90.

### Tier-2 ultimates (`heroes/ultimates.lua`, `Ultimates`; design `design/tier2_skills.md` 0.1)
A tier-2 row may name a fifth skill, its ultimate: `ult = "<ability>"`. Every tier-2 row has one: Defender `A2D6`
Shield Wall, Fallen `A2F5` Deathless Rage, Soul Warden `A2U5` Spirit Beast, Keeper `A2K2` Grove Guardian, Prophet `A2P3`
Resurrection, Paladin `A2L4` Divine Aegis, and the eight rows of "Ultimates of revision 2" below. Compiled into
`profession.ult = {code, id, tier, ultimate = true}`; `profession.saved` is `skills`
plus the ult last.
- Locked state: the swap (`Professions.applyLevels` via `transitionLevels`, ult level 0) and `grantSkills` put the ult on
  the hero at ability level 1, locked. Every ult object has `areq = R2U0` (upgrade "Ultimate Tome (level 50)", a `Rhgb`
  copy no unit uses, so it has no effect of its own): the button is dark with the stock "Requires" line and the order is
  refused until the player has the tech. `Ultimates.set(hero, level)` adds the ability, sets its level (at least 1),
  stores the level (0 = locked) and researches the tech for level > 0 or takes it back with
  `BlzDecPlayerTechResearched` for 0. The tech is per player: fine with one hero per player, and every swap or load
  calls `set` for the new hero. Engine facts in `libs.md` ("An ability with `areq` on an unresearched custom upgrade").
- Ultimate Tome `I2U1` (`texp` copy, not perishable, 0 charges, pick-up level 45, bound like any drop; save
  `ITEM_TYPES` 168): on use `Ultimates.plan(profession, level, heroLevel)` gives the next level when the hero is a tier-2
  profession hero with an ult and has hero level `Ultimates.LEVELS` = 50 / 55 / 60 for ult level 1 / 2 / 3; then the
  tome is removed. Otherwise a message ("Only 2nd profession heroes can use the Ultimate Tome.", "<hero> has no
  ultimate yet.", "<ult> needs hero level N for the next Ultimate Tome.", "<ult> is already at its highest level.") and
  the tome stays (it is never consumed by the engine).
- Sources: the `dw_grif` quest gives one to every hero it pays (`QuestKit` row key `heroItem`, bound to that player,
  into the inventory or at the hero's feet), and Grif drops one at 25 % per kill (`Drops` boss row).
- Save v2: the ult level is the last saved skill level (`Professions.levelOf` reads `Ultimates.level` for it). A code
  saved before the row had an ult has one level less, so the ult loads locked; a level above the ability's 3 data levels
  fails the load. Because the ult is saved after the skills, a row with an ult never gets a fifth regular skill.
  When a regular skill became the ult, the new regular skill took its position, so an old code gives the new skill the
  old one's level (books paid for that slot are kept): Shield Slam ← Shield Wall, Insect Swarm ← Grove Guardian, Holy
  Nova ← Resurrection (`save_load_v2_tier2_ult`, `save_load_v2_tier2_healers`).
- Command card: the ult sits at (2, 1), key D (`skill_command_card_slots` checks it).
- Tests: `tests/professions_test.lua` (compile rules, swap, plan), `tests/save_load_test.lua`, autotests
  `fact_ult_requirement_lock`, `tier2_ult_tome_refused_and_kept`, `tier2_ult_tome_learns_and_raises`,
  `save_load_v2_tier2_ult`, the generated `profession_<id>` / `_skills` (ult locked after the swap, 3 data levels),
  `dw_grif_loot_row`, `dw_quest_grif_ends_alpha`.

#### Ultimates of revision 2 (branch `tier2-rev2-ults`, 2026-11-30)
Objects from `tools/objops/tier2_rev2_ults_<w3a|w3h|w3u>.json`. Every ult: 3 levels, `areq` `R2U0`, button (2, 1) key D,
numbers L1 / L2 / L3; damage rows are in `SkillScaling.ROWS` with levels 4-5 repeating level 3 (row shape only).
Autotests `balance_skill_<code>_*` in `autotest/tests/tier2_rev2_ults.lua` plus `tier2_overlord_plague_death_heals`.
- **Overlord A2O4 Plague Nova** (`ANcl` no target, order `roar`, aare 500, CD 90 / 80 / 70, mana 200; a `Cast` skill, 2.0 s): enemies within 500
  get mark `plague` (10.5 s) and 10 ticks of 1 s of `(400 + 3 x INT) / 10` / `460 + 3.1` / `520 + 3.2` elemental (one timer
  per cast, amount read at the cast). A unit dying with the mark heals the mark's Overlord `Heal.apply` of 5 % of his max
  HP (death handler of `overlord.lua`, the mark is removed so a death pays once).
- **Warcrafter A2W6 War Drums** (`ANcl` no target, order `roar`, CD 90, mana 150): every allied unit within 900 (the
  Warcrafter too) gets a `DummyCast` of `A2W7` (`ACbl` creep Bloodlust copy, Blo1 attack speed 0.25 / 0.30 / 0.35, Blo2
  move speed 0.15 / 0.18 / 0.21, Blo3 0, 12 s, buff `B8W1`) and mark `war_drums` (12 s): its damage, attacks and spells,
  is x 1.10 / 1.12 / 1.14 (`Damage.onBefore`, registered at load).
- **The Seer A2E5 Maelstrom** (`ANcl` point, order `blizzard`, range 800, aare 400, CD 90, mana 175; a `Cast` skill, 2.0 s): a `Zones` zone (tag
  `maelstrom`, 6 s, ticks every 0.5 s) with ward `n8E1` (copy of the Thunder Cloud ward, `Avul,Aloc,A2E6`); `A2E6` is an
  `Aasl` copy, 1 level, Slo1 -0.30 move, Slo2 0, r 400, buff `B8E1`. Each tick zaps one random enemy inside (`GetRandomInt`)
  for `45 + 0.4 x INT` / `50 + 0.45` / `55 + 0.5` elemental (read at the cast) and adds 1 Static; 12 zaps in all. The end
  strips `B8E1` from enemies within r + 200. One Maelstrom per Seer (`Seer.maelstromOf`).
- **Rider A2R4 Whirlwind** (`ANcl` no target, order `roar`, aare 300, ahdu 5 / 6 / 7 s, CD 90 / 80 / 70, mana 120; not
  Bladestorm `AOww`, which makes the hero magic immune, `libs.md`): a Cyclone target effect on the Rider and a 0.5 s timer:
  `ahdu x 2` pulses of `50 + 0.45 x STR` / `56 + 0.5` / `62 + 0.55` physical on every enemy within 300; he moves and attacks
  freely meanwhile; stops early on his death.
- **Sorcerer A2S5 Meteor** (`ANcl` point, order `blizzard`, range 900, aare 350, CD 90 / 80 / 70, mana 200; a `Cast`
  skill, 2.0 s): sets Fire when the cast finishes; a ring of red effects (`BossFx.STYLES.red`, `BossGeo.ringPoints`) and the Infernal birth model mark the spot
  for 1.5 s; then enemies inside take `450 + 3.6 x INT` / `510 + 3.7` / `570 + 3.8` elemental and a 1.5 s stun (`DummyCast`
  of `A2S7`, `ACtb` copy of `A2S6` with 1.5 s), and a `Zones` zone (tag `meteor_fire`, 4 s, 1 s ticks) burns enemies inside
  for 25 % of the impact over the 4 ticks. Only who stands in the circle when it lands is hit.
- **Herald A2H6 Final Crescendo** (`Absk`, order `berserk`, bsk1-3 0, buff `B8H1` as the visual, 10 / 12 / 14 s timed in
  Lua, CD 90 / 80 / 70, mana 120): War Song x 3 = War Song, the Crescendo copy `A2H5` kept for the whole time (Crescendo
  now tracks its end, so a 4 s Crescendo inside the finale never cuts it short) and a third hidden copy `A2H7` (`AOae`
  copy of `A2H5`, buff `B8H2`), both at the War Song level; every attack of the Herald crits (`Herald.forcesCrit`, at the stat
  multiplier `1.5 + critDamage`, x `1.6 + 0.003 x AGI` with Lethal Precision; yellow number); Rallying Verse runs once at its level at the start (the Herald is rallied too). `Herald.finaleLeft`.
- **Sniper A2N5 Deadeye** (`ANcl` unit, order `thunderbolt`, range 1800, Ncl5 0, CD 60 / 50 / 40,
  mana 100; a `Cast` skill, cast time 1.5 s, `Sniper.AIM_TIME`): a red `SPLK` lightning (`SetLightningColor`) follows Sniper and target every 0.05 s
  from the cast's start to its end; when the cast finishes with both alive, the target takes `500 + 4 x AGI` / `575 + 4.1` / `650 + 4.2`
  **elemental**, which ignores armor (`libs.md`); a move order, the target's death or leaving 2100 range breaks the aim
  (mana and cooldown back) and nothing fires. `Sniper.aimOf`.
- **Damned A2M4 Requiem** (`ANcl` no target, order `roar`, CD 90 / 80 / 70, mana 175): enemies within 600 get mark `requiem`
  (8 s, damage taken x 1.20 / 1.25 / 1.30, stacks with Wail) and a `DummyCast` of `A2M5` (`ACsw` copy of `A2N4`, 30 % move
  slow, 8 s, buff `B8M1`); non-hero, non-boss ones flee 2 s with the Wail fear code.

#### How to add a tier-2 ultimate
1. Ability (ops file under `tools/objops/`, `objedit apply`): 3 levels; `areq` `R2U0`; button `abpx` 2, `abpy` 1, `ahky`
   D, title `<Name> [|cffffcc00Ultimate, Level n of 3|r]` (no hotkey in titles: the game shows it); the tooltips end with
   "|cffffcc00Upgraded with Ultimate Tome. |r" like the regular skills' Spellbooks line, and name no spell power
   (owner 2026-12-01; copy `A2D6`'s tooltips for the style). A base
   with its own stock requirement is fine, `areq` replaces it.
2. Row: add `ult = "<code>"` to the row in `TIER2_PROFESSIONS`. If an existing regular skill becomes the ult (Keeper's
   Grove Guardian, Prophet's Resurrection), put the new regular skill at that skill's position in `skills`, so old save
   codes give the new skill the old one's level, and give the new skill the freed button slot.
   An existing skill that becomes the ult may keep its rawcode (Grove Guardian `A2K2`, Resurrection `A2P3`): set `alev`
   3 and delete its level 4-5 fields; save codes store levels by position, not by rawcode.
3. Effect: `Spells.register("<code>", fn)` in the profession's spell file; read the level from the event (1-3). A
   `SkillScaling` row for an ult sets `levels = 3` and lists its three values (`flat`, `k`, and `second` if any).
4. Tests: the generated profession tests and `skill_command_card_slots` cover the lock, the slot and the tooltip lines
   for free; write a cast test for the effect with `Ultimates.set(hero, level)` before the cast (a plain
   `UnitAddAbility` leaves it locked), and update the row's line in `tests/professions_test.lua` (`ult = "<code>"`) and
   the hero's skill count in `tests/save_load_test.lua` / `save_load_v2_tier2_rows` if a list is hard-coded.
### Skill helpers (`src/core/`, for tier-2 kits)
Pure parts are covered by `tests/skill_helpers_test.lua`; in-game checks in `autotest/tests/skill_helpers.lua`.

| Module | API |
|---|---|
| `Clock` | `Clock.now()`: game seconds (one shared 1e6 s timer; timer reals are 32-bit, so it moves in 1/16 s steps). `Clock.fine()`: game seconds to well under a millisecond (a periodic 1024 s timer plus a wrap count), for anything that animates or measures below 0.1 s (the screen cast bar, crit pops). |
| `Targets` | `near(x, y, radius, keep)` and `line(x1, y1, x2, y2, halfWidth, keep)` return `{unit, d, n}` sorted by distance (along the line for `line`), ties in enumeration order; filters `enemiesOf(caster)` (alive, enemy, visible, not structure or magic immune), `alliesOf(caster)`; `mostInjuredHero(caster, radius)` (allied player hero, the caster included, with the lowest HP share under full); pure `segmentDistance2(px, py, ax, ay, bx, by) -> d2, t`, `sort(list)`, `pointBefore(ax, ay, bx, by, gap)`, `lowestShare(entries)`. |
| `SkillMarks` | `add(target, name, {owner, stacks, max, duration, data, onExpire})` (stacks add up to `max`, each add refreshes `duration`), `get(target, name, owner)` (owner nil: the oldest live mark of any owner), `stacks`, `consume -> stacks` (no onExpire), `remove`, `clear(target)`; expiries swept every 0.1 s while any wait, marks dropped on UnitDex deindex. `opts.show = {name, icon, tip, harmful}` puts the mark on the buff bar of the hero carrying it (`game_systems.md` "Buff bar"). `newStore(now)` is the pure store. |
| `UnitDeltas` | `set(unit, key, field, amount)` sets what source `key` adds to `field` (0 takes it back, only that amount): `"armor"` (`UNIT_RF_DEFENSE`), `"maxLife"` (keeps the life share), `"attackCooldown"` (attack 1), `"baseDamage"` (attack 1, integer; creeps only, the hero getter includes the primary attribute), `"moveSpeed"` (counted from `GetUnitDefaultMoveSpeed`: every change writes default + all deltas, and `base` is the default, never the live `GetUnitMoveSpeed`, which includes slows and items and would ratchet the speed when written back; a speed set by other code, such as the owner's `ms` command, is overwritten by the next change); `get`, `total`, `base(unit, field)` (value without tracked deltas), `timed(unit, field, amount, duration, show) -> undo` (`show` as for marks: a buff bar entry for the duration). `newLedger()` is the pure part. |
| `Dash` | `move(unit, x, y, {duration = 0.3, height, onLand(unit, x, y, stopped)})`: slide or arc (`height` > 0); both stop before the first unwalkable step (`Dash.walkable`: `IsTerrainPathable`, then an item probe that also sees closed gates and pathing blockers; checked every 16 along the path), an arc never crosses a wall or blocker (since 2026-12-07; it used to land on the last walkable point) and a shortened arc is re-laid over the full duration and height, unit paused with `BlzPauseUnitEx` meanwhile. Pure `path`, `arcHeight`, `stopIndex`. |
| `Zones` | `start({owner, x, y, radius, duration, interval, onTick(zone), onEnd, tag, ward = unit code, follow = unit, effect})`, `units(zone, keep)`, `covering(unit, tag, alliedOnly)`, `stop(zone)`, `summon(player, code, x, y, duration, {life, damage, armor})`; pure `tickCount`, `contains`. |
| `DummyCast` | `target(source, abilityCode, level, order, target)`, `point(..., x, y)`, `instant(..., x, y)` -> `ok, dummy`: an `h01T` dummy of the source's owner (invulnerable, locust, no model, 999999 mana, slow turn so it is created facing the target), timed life `DummyCast.LIFE` 3 s. The ability's cast range must cover the distance. |
| `Channel` | `track(caster, {interval, ticks, order, target, breakRange, onTick(n) -> false stops, onEnd(n, reason)})`: ticks while the caster's current order is the channel's (read at the call); reasons `done`, `died`, `interrupted`, `lost`, `range`, `stopped`. Pure `step(state)`. |
| `Cast` | Cast time (WoW style) for `ANcl` skills: `Spells.register(code, fn, {castTime = 1.5 \| {per level} \| function(level), label})`; the handler gets the target, level and point taken at the start and runs when the time is up. At `SPELL_CHANNEL` the hold (follow-through) of that unit's level is set to the cast time + `HOLD_SLACK` 1 s; at `SPELL_EFFECT` the cast starts (the bar starts here, after the hero's cast point). **Mana is charged on success**: the engine has taken the cost and the cooldown before `SPELL_EFFECT`; `begin` reads the cost once (`state.mana`, `BlzGetUnitAbilityManaCost` of the level) and gives it straight back (`state.owed`), so the mana bar does not drop; a 0.05 s tick checks the cast, including that the caster still has the cost (`MANA_SLACK` 0.01 forgives float error only); at the deadline the state is dropped, `stop` ends the hold, the cost is subtracted (clamped at 0, `state.charged`), the handler runs, `Spells.onCast` fires, then `"finish"`. Interrupt reasons: `cancel` (end-cast before the deadline: any order, stun, silence, potion use), `died`, `moved` (displaced over `DISPLACE` 50), `lost` (unit target dead, hidden or unseen), `range` (target beyond cast range + 300), `mana` (mana below the cost on a tick or at the deadline, e.g. a mana burn: the bar says "Not enough mana"), `script` (`Cast.interrupt(unit)`); none of them charges mana and all give the cooldown back (`removed` on deindex: neither). A cost of 0 and a cast made instant (`grantInstant`, time 0) skip the give-back: the engine's charge stands. Mana regenerated during the cast stays with the caster; at full mana there is nothing to regenerate. A caster interrupted while stunned gets a `stop` on a 0 s timer, or the engine would re-cast the spell (cooldown back, mana never left) when the stun ends. `Cast.active(unit)`, `Cast.definition(code)`, `Cast.on(fn(event, state, reason))` with `start` / `finish` / `interrupt`, `Cast.grantInstant(unit, {codes, charges = 1, duration, show})` (next matching cast is instant: handler at once, hold stopped on a 0 s timer; `show` puts the charges on the buff bar), `Cast.instantCharges(unit)`, `Cast.TIME_SCALE` (tests only), `Cast.PUSHBACK` seconds per enemy hit (0 = off, capped at `PUSHBACK_CAP` 0.8 s per cast). Pure `timeFor(def, level, {instant, factor, castingSpeed})` (a positive `castingSpeed`, no cap since 2026-12-10, divides the time by `1 + castingSpeed`; `begin` and the hold pass the caster's `Stats` value, so the bar shows the shortened time; cooldowns other than a filler's, channel ticks other than Soul Siphon's and boss windups never change). **Fillers** (`Spells.register(code, fn, {castTime, label, filler = true})`, 2026-12-09): `begin` restarts the skill's cooldown to the cast's own time (`fillerCooldown(def, time)`, `BlzStartUnitAbilityCooldown`, before the `start` event) and the finish ends it, so the next press is accepted the moment the cast lands; an interrupt ends it as for any skill. `takeControl(caster, target, store)` is the crowd-control lock of the fillers: true and a `filler_cc` mark (owner the caster, `FILLER_CC_LOCK` 10 s) when that caster's filler did not stun or root the target within the lock, else false, `step(facts)` (facts include `cost` and `mana`), `settle(reason)` (charge mana?, cooldown back?), `takeInstant(list, id, now)`, `pushed(state, seconds)`. The skill's object must have `Ncl5` 0 (else orders cannot break the hold; `cast_time_data`). |
| `CastBar` | View of `Cast`: a screen bar for the caster's owner only (a black plate `SIMPLESTATUSBAR` under `ConsoleUI`, a dark `human-bigbar-fill` track as its child and three child fills, yellow / green / red tints of the same texture, 0.2172 x 0.0149, under a `BACKDROP` `human-xpbar-border` 0.220 x 0.0185 at (0.40, 0.19), bottom centre above the console, and a `TEXT` frame "Label  0.7" above; created for every player at elapsed 0 s; inside `GetLocalPlayer()` only visibility, value and text change), yellow while casting, green on finish, red at the reached fill with "Interrupted" (`CastBar.FAILED[reason]` overrides it: `mana` → "Not enough mana"), hidden 0.6 s later. The screen bar is redrawn by its own periodic timer every `CastBar.FRAME` (1/60 s; the fill value every frame, the text only when its 0.1 s countdown changes), running only while a screen bar fills (`CastBar.drawCount()`), its fill timed on `Clock.fine()` from the cast's start (60 updates a second in game; on `Clock.now()` it was 16); the `Cast` rules keep their 0.05 s tick, so cast times do not depend on the draw rate. Nothing is drawn over a casting hero (owner 2026-12-03; the bar model over other players' heroes from `feat/cast-bar-model` is gone). `CastBar.overhead(unit, label, seconds, height)` (boss windups, any unit): the bar model `CastBar.BAR` (`ProgressCastingBar.mdx`, one special effect per bar, created and destroyed for everyone, frozen with time scale 0 and its time set to the fill each tick; red, `scale` 1.5; removed with alpha 0, then `DestroyEffect`) plus a label tag "Label  1.4" (warm yellow `|cffffdc78`, size 0.020), hung under the health bar: `height` is the unit's line height (a boss's `lineHeight`, default 300) plus its fly height, bar centre 16 left at `height - 44 - 43 k`, label centred under the bar (`Boss.lineWidth` scaled to its size and by k) at `height - 44 - 106 k` (`CastBar.overheadPos`); visible to every player who sees the unit. k = the local camera distance / 1650 (`CastBar.zoom`); the model scale is multiplied by k^0.56 (text tags keep their screen size, health bars shrink a little); only alpha, scale and position are local. Overhead bars stay on the `Cast` 0.05 s tick (`Cast.wake()` starts it, it pauses when no cast and no overhead bar is left). It returns a handle with `cancel()` (idempotent), ends by itself after `seconds` and when the unit dies or is removed; a second `overhead` on the same unit replaces the first. Bosses use the fight-owned `fight:castBar(label, seconds)` (`bosses.md`). Pure `fill`, `label`, `overheadPos`, `overheadText`; `frames()` (back, fill, text, done, failed, border), `overheadOf(unit)` (`{label, remaining, effect, labelTag, height}` or nil), `overheadCount()` and `barCount()` (live bar effects) for tests (`tests/cast_bar_test.lua`, `tests/cast_test.lua`, autotests `boss_cast_bar_*`, `cast_bar_local`, `cast_bar_draw_rate`, `cast_bar_no_hero_model`). |
| `Spells.onCast` | `fn(caster, abilityId, target, level, x, y)`: a spell went off, at `SPELL_EFFECT` for every instant spell (registered or not, items too) and at the finish for `Cast` skills; anything that grants mana or resets cooldowns when a spell goes off listens here (Wellspring refund, `PetAfraidCast`), so an interrupted cast collects nothing; at a `Cast` finish the cost is charged before the listeners run. |

`SkillScaling` for tier 2: stat sources `ATK` (`Stats.attackDamage`), `ARMOR` (`BlzGetUnitArmor`) and `S` (the higher of STR and AGI, Soul Warden); `terms = {{stat,
k}}` add more stat parts to one amount (Ambush: AGI + 0.5 ATK); `second = {kind, stat, flat, k}` is a second number
set read with `SkillScaling.amount(caster, row, level, "second")` (ally heal of Holy Shock, self-heal of Dark Strike,
burn of Flamestrike). A number instead of a 5-level list for `flat` or `k` is level 1 and the rest follows the
design's rule (`curveFlat`: +12 % of L1 per level, rounded to 5; `curveK`: +0.05 per level, +0.01 below 0.5, none for
ATK/ARMOR); `SkillScaling.linear(v1, v2)` extends percentages, durations and caps by the L1 → L2 step.
`SkillScaling.compile(rows)` validates rows (also fixtures in `tests/skill_scaling_test.lua`).
## Hero respawn

`Respawn` (`respawn.lua`), event: any unit death, condition dying unit == `udg_HeroPlayer[pid]`.
Starts `udg_ReviveHeroSeconds[pid]` (10 s), shows a timer dialog titled with the player name to that
player (`udg_DeathTimer[pid]`), `TriggerSleepAction(10)`, destroys the dialog, `ReviveHeroLoc` at the
center of `gg_rct_HeroSpawn1stVillage` with effect, pans camera and selects. Fixed 10 s, no level scaling.
Since the Prophet (2026-11-30) each death is a record per player: `Respawn.revived(hero)` (called by Resurrection)
destroys the dialog at once and the sleeping action then returns without moving the hero; a newer death replaces the
record, and a hero alive when the sleep ends is left alone. `Respawn.pending(hero)` tells whether the village respawn
is still to come.
`PetHeroDead` runs on the same death (see pet).
Every hero type has food cost 0: the players have no food supply, and a tier-2 hero with the stock 5 food never
revived (fixed 2026-12-02 on 11 tier-2 heroes; tests `profession_heroes_use_no_food`, `tier2_hero_respawns_after_swap`).

## Pet system (`pet.lua`)

`udg_PetShow[pid]`: 0 hidden, 1 following, 2 toggle cooldown (comment at `pet.lua:3`).
Hidden pets are parked in `gg_rct________________098` (x 27360..27968, y -20800..-20256);
on hero death in `gg_rct________________110` (NW map corner).

| Trigger | Event | Behaviour |
|---|---|---|
| PetToggleShow | Esc (`EndCinematic`) for Player(0..6) | needs `PetHero` alive and state != 2. 0 -> blink pet to hero, after 2 s state 1. 1 -> blink to rect 098, after 2 s state 0. |
| PetTPNear | every 2 s | for pid 1..7: state 1 and distance >= 650 -> teleport pet into 150x150 box around hero |
| PetFollow | every 2 s | state 1 and distance >= 300 -> `IssueTargetOrderById(pet, 851990, hero)` (851990 = `ORDER_patrol` in `libs/order_ids.lua`) |
| PetAfraidAttack | any unit attacked | attacker is Neutral Aggressive, victim is the owner's `PetHero` or pet, state 1 -> state 0, pet to rect 098, message "You can't use a pet during a battle" |
| PetAfraidAttaced | any unit attacked | same, when the owner's `PetHero` or pet attacks a Neutral Aggressive unit |
| PetAfraidCast | `Spells.onCast` (spell effect; the finish of a `Cast` skill) | `PetHero` casts on a Neutral Aggressive target -> same |
| PetSyncHP | every 0.5 s | if hero life >= 5 %: pet life % and mana % = hero's |
| PetPotions | unit uses item | pet uses I017 Elixir of Health -> hero +125 HP; I018 Elixir of Mana -> hero +50 mana |
| PetTPTown | spell effect (`EVENT_PLAYER_UNIT_SPELL_EFFECT`) A04X Teleport (`AHds` based, order `divineshield`, cooldown 45 s); a cancelled cast does nothing | 5 s channel (since 2026-12-02): `udg_HeroPlayer` is held with `BlzPauseUnitEx` under a MassTeleportTarget effect, polled every 0.1 s; the buff bar shows a scripted entry `pet_teleport` "Teleporting" (`BTNScrollUber`, the A04X button, 5 s, a buff) hidden when the channel ends either way (2026-12-07). The hero dying, being replaced (profession swap, load) or losing any life cancels it: hero released, A04X cooldown reset, `Teleport interrupted` to the owner. A second cast while channeling, or a cast with a dead hero (cooldown reset), does nothing. At 5 s `TeleportPlayerHeroes(owner, Respawn.spawnRect(hero x, y))`: the respawn rect the hero would revive at from where it stands (Gravewatch inside the Deadly Way, else the first village). Was an instant move to `gg_rct_TeleportT2T1` (Forest). Tooltip `aub1` from `tools/objops/fix-pet_w3a.json`. |
| PetLevel | hero level-up of `PetHero` | `PetSyncLevel(pet, hero)`: XP suspension lifted, pet level set (or stripped) to hero level + 5, XP suspended again. `SetHeroLevel` is taken to do nothing on a hero with suspended XP (probe `fact_set_hero_level_while_xp_suspended`), so the old order (suspend, set, resume) left the pet at its starting level (fixed 2026-12-02, autotest `pet_levels_with_hero`). Pick uses it too; load sets hero level + 5 before suspending. |
| PetHeroDead | death of `PetHero` | state 0, pet to rect 110 |

The pet is also a storage bag (`s__Bag_*`, `src/libs/inventory/bag.lua`), 2 bags.

## Hero skills and spells

All triggers below use `EVENT_PLAYER_UNIT_SPELL_EFFECT` unless stated. `lvl` = ability level,
`SP` = spell power, `HP` = heal power (see top). Damage spells are `Spells.register` handlers that call
`Damage.deal` (`src/core/damage.lua`, see `systems/libs.md`); physical = MELEE attack type, elemental =
NORMAL ("Spells") attack type with magic damage.

| Rawcode | Name (wts) | Owner | Trigger / file | Formula in code | Helper |
|---|---|---|---|---|---|
| A005 | Stunning strike | H001 Man | `spells/human.lua` | armor x 10 | `BlzGetUnitArmor`, `Damage.deal` physical |
| A01S | Mana Strike | H002 Elf | `spells/elf.lua` | avgATK x (1.75 + 0.25 lvl) | `Stats.attackDamage`, `Damage.deal` physical |
| A003 | Nature Strike | H002 Elf | `spells/elf.lua` | filler (cooldown = cast, mana 3 / 3 / 3 / 4 / 4); cast 1.0 s; (STR + AGI + INT) x (0.40 + 0.02 lvl) x (SP + 1), after distance / 800 s | `Damage.deal` elemental; missile and 0.1 s stun from dummy A3E1 (`AHtb`) once per `Cast.takeControl` lock (10 s per target); a locked cast has no missile and hits at once with the bolt art |
| A001 | Magical strike | H00K Elfie | `spells/high_elf.lua` | filler (cooldown = cast, mana 1 / 1 / 1 / 2 / 2); cast 1.0 s; (0.45 INT + lvl) x (SP + 1) | `Damage.deal` elemental; bolt art |
| A000 | Weak healing | H00K Elfie | `spells/high_elf.lua` | filler (cooldown = cast, mana 1 / 1 / 1 / 2 / 2); cast 1.0 s; (0.45 INT + lvl) x (HP + 1) | `Heal.apply`; healing wave art |

Profession skills: see "Profession skill formulas" below. Abilities with object data only (no script): A006, A02Z, A02U,
A013, A00V, A017, A01L, A01P, A019, A01A, A015, A00S (A012 is a `Stats` source since 2026-12-07, A018 since 2026-12-08). Profession skills are added by `Professions.grantSkills`.

### Profession skill formulas (balance, owner decision 2026-11-29)
Every damage or heal profession skill is scripted: `amount = (flat + k x stat) x (1 + spellPower)` for damage and
`(flat + k x stat)` passed to `Heal.apply` (which adds `x (1 + healPower)`) for heals. Rows live in `SkillScaling.ROWS`
(`heroes/skill_scaling.lua`, numbers from the balance proposal `proposal_skills.csv`; the caster and Archer damage rows are the proposal x 1.5 since the 2026-11-30 bench, the Mage's A01M and A01G x 2.2 (only two combat skills), flat rounded to 5 and k to 0.05), handlers by shape in
`heroes/spells/profession_skills.lua`. Stat = the caster's STR/AGI/INT with bonuses, read at cast (DoT/HoT amounts are
snapshot at cast). The stock damage/heal field of each ability is 0 (`objedit`), so only the script deals or heals; the stock
stun, slow, root, missile and buff visuals stay (for the cast-time skills they come from dummy copies, below). Tooltips (`aub1`) show the formula, e.g. "deals 35 + 0.75 x INT damage".

| Skill | Hero | Shape | Kind | Stat | L1 | L3 | L5 | CD | Stock field zeroed |
|---|---|---|---|---|---|---|---|---|---|
| A009 Shield Strike | Knight | nuke, stun 0.5/0.75/1/1.25/1.5 s | physical | STR | 50 + 1.15 | 85 + 1.4 | 120 + 1.45 | 10 | Htb1 |
| A01J Magic of Darkness | Warlock | filler nuke, **cast 1.75 s**; stun 1/1/1.25/1.25/1.5 s from dummy A3E2, once per target per 10 s | elemental | INT | 20 + 0.45 | 35 + 0.5 | 50 + 0.55 | = cast | ANcl `hex` (dummy A3E2 Htb1 0) |
| A01K Deception of Death | Warlock | enemy nuke + caster heal of half the base (no spell power, heal power applies) | elemental | INT | 70 + 1.45 | 120 + 1.75 | 175 + 1.8 | 12 | Udc1 |
| A01I Curse | Warlock | DoT 3 s, 3 ticks; stock slow | elemental | INT | 55 + 1.15 | 100 + 1.35 | 135 + 1.5 | 8 | Nab4 |
| A00T Lightning Strike | Shaman | filler nuke, **cast 1.5 s**; CLPB lightning + bolt art by script | elemental | INT | 25 + 0.5 | 45 + 0.6 | 60 + 0.7 | = cast | ANcl `possession` |
| A01H Storm Magic | Druid | filler nuke, **cast 1.5 s**; stun 1/1/1.5/1.5/1.5 s (owner) from dummy A3E3, once per target per 10 s | elemental | INT | 20 + 0.45 | 40 + 0.55 | 55 + 0.6 | = cast | ANcl `sleep` (dummy A3E3 Htb1 0) |
| A00W Magic of the Forest | Druid | DoT 5 s, 5 ticks | elemental | INT | 85 + 1.8 | 150 + 2.25 | 225 + 2.5 | 15 | Nab4 |
| A01M Fire Magic | Mage | DoT 3 s, 3 ticks, **cast 2.0 s**; fire missile and B00K fire buff from dummy A3E5 (`AEsh`), no slow | elemental | INT | 105 + 2.2 | 190 + 2.65 | 265 + 2.85 | 8 | ANcl `darkconversion` (dummy A3E5 Esh1..Esh5 0) |
| A01G Ice Magic | Mage | filler nuke, **cast 1.5 s**; Lich missile, 10 % slow 1.5 s (every cast), B00J from dummy A3E4 (`ANab`) | elemental | INT | 35 + 0.8 | 70 + 0.95 | 95 + 1 | = cast | ANcl `magicleash` (dummy A3E4 Nab4 0) |
| A01F Spiked Net | Archer | DoT 1.5 s, 3 ticks; stock root | physical | AGI | 70 + 1.75 | 130 + 2.2 | 180 + 2.5 | 12 | Eer1 |
| A01N Arrow Fan | Archer | AoE per target, nearest 3/4/5/6/7 enemies in the ability's area | physical | AGI | 30 + 0.7 | 55 + 0.9 | 75 + 1 | 7 | Efk1 |
| A01D Battle Fury | Battle Druid | AoE per target in the ability's area; stock stun 1 s | physical | STR | 35 + 0.7 | 70 + 0.85 | 100 + 0.85 | 15 | Wrs1 |
| A01C Death Scream | Cursed | AoE per target in the ability's area | elemental | INT | 40 + 0.85 | 75 + 1 | 105 + 1.05 | 10 | Efk1 |
| A05T Wind Walk | Bard | backstab: first attack started under `BOwk` gets a bonus hit | physical | INT | 60 + 1.45 | 115 + 1.75 | 160 + 1.9 | 8 | Owk3 |
| A016 Magic of Light | Enchantress, Prophet | filler heal, **cast 1.5 s**, friendly targets only; Holy Light art by script | heal | INT | 20 + 0.45 | 35 + 0.5 | 50 + 0.55 | = cast | ANcl `controlmagic` |
| A01O Stream of Light | Enchantress | chain heal, **cast 2.0 s**, total split 1 : 1.2 : 1.44 over the target and the 2 nearest injured allies (ability area 250); HWPB / HWSB lightning and art per bounce by script | heal | INT | 85 + 1.95 | 160 + 2.3 | 225 + 2.45 | 10 | ANcl `transmute` |
| A00R Regeneration | Druid | HoT 7 s, 7 ticks; Inner Fire base (`Ainf`, order `innerfire`, ally or self) | heal | INT | 90 + 1.9 | 155 + 2.3 | 225 + 2.45 | 12 | Inf1, Inf2, Inf4 |
| A01R Combat Balance | Shaman | HoT 10 s, 10 ticks | heal | INT | 65 + 1.45 | 125 + 1.75 | 180 + 1.95 | 15 | Inf4 |

Caster fillers (2026-12-09, `design/caster_rebalance.md`; owner: "small cooldowns + mana cost, small damage, a real
caster experience, Casting Speed that counts"): each caster class has one filler, a cast-time skill whose cooldown is its
own cast after Casting Speed, so it is pressed back to back: A01G Ice Magic (Mage), A01J Magic of Darkness (Warlock,
cast 2.0 -> 1.75 s), A00T Lightning Strike (Shaman), A01H Storm Magic (Druid), A016 Magic of Light (Enchantress and
Prophet, one row), A2S3 Frost Nova (Sorcerer), A2O1 Soul Siphon (Overlord, a channel), A2E1 Chain Lightning (The Seer),
A2K3 Thornbind (Keeper). Their rows carry `filler = true` and are today's row times one factor (rounded to 5 and 0.05);
mana per level (object `amcs`): A01G 7, 8, 10, 12, 13; A01J 5, 6, 7, 8, 9; A00T 7, 8, 10, 12, 13; A01H 8, 9, 10, 12, 14;
A016 7, 9, 11, 14, 16; A2S3 17, 19, 22, 24, 26; A2O1 32, 36, 40, 44, 48; A2E1 11, 12, 13, 14, 15; A2K3 14, 16, 17, 18, 20.
Object `acdn` is the base cast time (4.0 for Soul Siphon); `Cast.begin` restarts the cooldown to the cast's own time
(`Cast.fillerCooldown`, `BlzStartUnitAbilityCooldown`; probe F1) and ends it at the landing, so the button lights up as
the bar turns green; a press during the cast is refused by the engine and the cast goes on. Their stuns and the Thornbind
root land once per target per 10 s per caster (`Cast.takeControl`, mark `filler_cc`); the Ice Magic and Frost Nova slows
land every cast. Everything else (signatures, procs, ultimates) is unchanged. Tooltips say "Cooldown: equal to the cast
time." Tests: `tests/cast_test.lua` (cap, filler cooldown, press refused, lock), `tests/caster_filler_test.py` (object
data), `tests/skill_scaling_test.lua`, `tests/cast_t1_test.lua`, `tests/cast_tier2_test.lua`, the tier-2 plain tests;
in game `autotest/tests/caster_rebalance.lua` (`caster_filler_*`, `overlord_siphon_casting_speed`,
`wellspring_refunds_every_spell`), `cast_t1_*`, `cast_t2_*`, `balance_skill_*`, `fact_start_cooldown_override`.

Cast time (2026-12-03, `design/cast_time.md` step 5; owner: no compensation, numbers, mana and cooldowns unchanged):
the seven caster rows above carry `castTime` and `label`, and A000 / A001 / A003 register `castTime = 1.0`, so all ten
are `Cast` skills (bar, hold, mana charged only when the cast lands; see "Skill helpers"). Each was rebased in place onto Channel `ANcl`
(`tools/objops/feat-cast-t1_w3a.json`: same ids, so save v2 order, hotkeys, icons, button positions, levels, targets,
cooldowns and mana stay; every value the old base gave by default is now written out; `Ncl2` 1 unit target, `Ncl5` 0,
`acat`/`atat`/`aeat` empty, unique `Ncl6` orders `charm`, `manaburn`, `drunkenhaze`, `possession`, `hex`,
`controlmagic`, `transmute`, `sleep`, `magicleash`, `darkconversion`; native `acas` 0). What the old base did by itself
comes back at the finish: gameplay effects and missiles as `DummyCast` of a 0-damage copy of the old ability made
before the rebase (A3E1 Nature Strike `AHtb`, A3E2 Magic of Darkness `AHtb`, A3E3 Storm Magic `AHtb`, A3E4 Ice Magic
`ANab`, A3E5 Fire Magic `AEsh`; mana, cooldown, cast time 0, range 2000, unit ability), pure looks as script art and
lightning (`LOOKS` in `profession_skills.lua`, `high_elf.lua`). Tooltips gained "Cast time |cffffcc00X|r s." before
the cooldown line (`war3map.wts`). Tests: `tests/cast_t1_test.lua`, `tests/cast_t1_objects_test.py`, autotests
`cast_t1_*` (`cast_t1_data` pins production times and every old field value).

L2/L4 are in the rows. A01M and A00R were stock Rejuvenation (`Arej`) copies that no order could cast; on 2026-11-29 they were rebased in place with `objedit rebase` (same ids, so save v2 positions, hotkeys, icons, tooltips, cooldowns and mana stay), the `Rej*` fields deleted and the new base's damage, slow, armor and regen fields set to 0 for all 5 levels. AoE targets: alive enemies, not hidden, not structures, not magic immune. A05T: the bonus needs the
attack to start while the Wind Walk buff is on (`EVENT_PLAYER_UNIT_ATTACKED`) and land within 3 s.

Passives and buffs (same decision):
- A008 Steel Armor: armor `level + 0.04 x STR` and Parry 1 % per rank (owner 2026-12-08): a live `Stats` source
  (`HeroPassives.armorParry`, shared with Bulwark A2D1, which replaces it on promotion and alone counts when a hero holds
  both); the common avoid rule rolls it under the 50 % cap, the stat panel's Parry row shows it. The Devotion Aura base reads only object data (verified: a per-unit Had1,
  a level step and even re-adding the ability keep the object value), so Had1 holds the flat part (1..5) and the STR part goes
  into the hero's base defense (`UNIT_RF_DEFENSE`), tracking only what the script added (survives item and level changes,
  `balance_passive_steel_armor`). A00Q Call of Courage: `round(level + 1 + 0.02 x STR)` armor for 7 s (Roa2 per hero, read at
  cast; duration data 10 → 7 to match the tooltip; Roar does not affect invulnerable units). A01E Spirit of Struggle:
  `+8/10/12/14/16 %` of base STR (Istr, rounded; base STR so the bonus never feeds itself; applied by stepping the ability level
  away and back). `HeroPassives.refresh(hero)` recomputes all of them from the hero's current stats and skill level: on
  `Items.onChanged`, hero level-up and a 1 s tick over `udg_HeroPlayer`; nothing changes when value and level are the same.
- A01B Druid Armour (2026-12-08 on the Block stat): a live `Stats` source (`HeroPassives.druidArmour`) of `blockChance`
  0.25 (`HeroPassives.DRUID_BLOCK_CHANCE`) at every level and `blockAmount` `5/7.5/10/12.5/15 + 0.1 x STR`; the Block rule
  (`game_systems.md` "Combat stats") rolls it on attacks that were not dodged or parried, never below 3, and floats "Block".
  The stock Hardened Skin fields Ssk1/Ssk3 are 0. The stat panel's Block row reads the stat.
- A012 Rage Strike (Berserk, 2026-12-07): no longer the engine's crit (it would stack with the scripted one): its `AOcr`
  record keeps the icon, levels and hero slot with `Ocr1` 0 % and `Ocr2` 1.0 (`tools/objops/feat-combat-stats_w3a.json`),
  and the learnt level is a live `Stats` source (`HeroPassives.rageStrike`): `critChance` +20 %, `critDamage` +0 / 0.25 /
  0.5 / 0.75 / 1.0, i.e. x1.5 / 1.75 / 2 / 2.25 / 2.5 on attacks and physical skills; the tooltip (`aub1`) says so.
- A018 Regeneration of Magic (Mage, owner 2026-12-08): the Brilliance Aura (self only, Hab1 0.05..0.25 MP/s) stays
  object data; the learnt rank is also a live `Stats` source of `castingSpeed` 3 / 6 / 9 / 12 / 15 %
  (`HeroPassives.magicCastingSpeed`), so a `Cast` skill takes `time / (1 + castingSpeed)` (Ice Magic 1.5 s -> 1.30 s at
  rank 5); the stat panel's Casting Speed row shows it. In game (G9, 2026-12-08, `pns_*`): Ice Magic at rank 5 1.304 s by
  the bar, 1.312 s measured (1.500 / 1.500 without); Knight -> Defender gives Parry 0.05 after Steel Armor 2 and 0.058
  after Steel Armor 5 (Bulwark alone, never the sum); the forced parry and Arcane Aura spell crit rolls go through
  `CombatStats.random`.
- Object data only: A017 Inspiration +10..18 %
  damage taken by the target for 8 s, CD 16, A01L Archery +20/25/30/35/40 % (back to the pre-balance values on 2026-11-30: the Archer's attack killed a zone creep in 7 to 13 s for 3 players and lost to it at level 42), A00V Weakening Scream −3..−7 armor.
- Tests: `tests/skill_scaling_test.lua` (rows against the proposal, spell power stacking, chain shares, passive formulas);
  autotests `balance_skill_<code>` (each skill at level 3 on a dummy: formula amount, hit count, damage kind, no stock hit or
  heal), `balance_skill_spell_power`, `balance_skill_A05T_backstab`, `balance_aoe_only_enemies`, `balance_arrow_fan_target_cap`,
  `balance_passive_*`, `balance_call_of_courage`, `balance_skill_object_data`, `balance_skill_A00R_self`, `balance_skill_A01M_rejects_allies`.

Padshii (Fallen `H000`) was deleted in block 7 (owner decision): its 7 triggers, the preplaced level 35 unit and the
`udg_Skill_padshii*` globals; its object data went in a402957. On 2026-11-29 (owner: Fallen is the tier 2 after Knight)
the object data came back byte for byte from `a402957~1` with `objedit copy-object` (H000; A04C, A04J, A04K, A04M,
A04N, A04O–A04S, A04U; buffs B01D, B01E; `unam`/`upro` already read Fallen in `war3map.wts`) and one level 1 H000 stands
in the gallery. The Padshii Lua code is not restored and Fallen is no profession row yet (`backlog.md`).
B01B and B01C stay in any case (A04E on H00M and the unused A049 use them); A04L is an unreferenced default spellbook.

### Hero attack data (applied 2026-12-03; table `design/hero_attack_data.md`)
Each profession hero (base heroes too) carries the attack presentation of the stock unit that owns its model: damage and
backswing point, projectile art / speed / arc and launch point, weapon sound, impact Z, walk / run animation
speed, and cast point / cast backswing (`ucpt` / `ucbs`, an empty stock cast point is 0; Elfie and Bard take these
from their no-attack model units too); projectile homing stays on (the stock archers have it off; homing is gameplay).
Stock values are read from the game with `tools/stock_units.py`. Cooldown, range and damage are not part of it. The cast
point adds to every skill's felt time: a `Cast` skill's bar starts after it (Druid 0.7 s, Shaman / Cursed / Damned 0.6 s;
Defender, Fallen, Herald, Bard and Elfie 0). A ranged hero on a melee model (Warlock, Cursed) keeps its projectile; Soul
Warden (custom model) keeps the `Hpal` timing, Elfie and Bard keep the base hero's attack timing. A new profession hero: copy the same fields from its model's stock unit and add it to
`tests/hero_attack_data_test.py` and `autotest/tests/hero_attack_data.lua` (`hero_attack_data_matches_stock`,
`hero_attack_data_in_game`).

### Attack damage (`core/stats.lua`)
- `Stats.attackDamage(u)` = `BlzGetUnitBaseDamage` (already includes the primary attribute bonus) +
  dice x (sides + 1) / 2 + `Stats.attackBonus(u)`. Used by Mana Strike and `-atk`.
- `Stats.attackBonus(u)` sums `ABILITY_ILF_ATTACK_BONUS` over whitelisted attack-bonus abilities only
  (details and the list in `systems/libs.md`).
- `Stats.primaryAttributeDamage(u)` = primary stat (incl. bonus) x 0.5 (`StrAttackBonus`), 0 for
  non-heroes; primary attribute ids 1 STR, 2 INT, 3 AGI. Shown by `-atk` as part of base.

## Chat commands

"Enabled" = trigger is on after init. Registered players: Player(0..6) unless stated.

| Command | File / trigger | Who | Enabled | Effect |
|---|---|---|---|---|
| `-aloha` (exact) | owner.lua ORPGamer | Player(0) only, name must be `ORPGamer` | yes | `udg_ORPGamer = player`, shows "Owner" to all, calls `PK_TestCommandsActivate()` (no effect for this string) |
| `-gold` | owner.lua Gold | `udg_ORPGamer` | no (never enabled) | gold = 123123 |
| Esc | owner.lua Heal | Player(0), `udg_ORPGamer` | no | full HP/MP for all own units |
| `-ms` | owner.lua ms | Player(0), `udg_ORPGamer` | no | move speed 522 for all own units |
| `-fog` / `-foggy` | owner.lua fog / foggy | Player(0), `udg_ORPGamer` | no | fog and black mask off / on |
| `-roll` | player.lua roll | all | yes | broadcast "<name> rolled N / 100" |
| `-d<slot>` | player.lua delete item | all | yes | intended: remove item in slot from selected units (broken, see below) |
| `-clear` | player.lua clear | all | yes | `ClearTextMessagesBJ` for every player with the same controller |
| `-zm` | player.lua zoom | all | yes | camera distance 2200 |
| `-zoom <1000..2500>` | player.lua zoom | all | yes | camera distance; `-zoom 1` resets camera; message if `udg_VKSetup[4] >= 1` |
| `-time` | player.lua time | all | yes | "You played: N minutes" (`udg_TimeOfGame`, +1 per 60 s from `time loop`) |
| `-gameinfo` | player.lua gameinfo | all | yes | 12 help lines TRIGSTR_4818..4841 for 120 s |
| `-suicide` | player.lua siucide | all | yes | `KillUnit(udg_HeroPlayer[pid])` (then Respawn) |
| Esc | pet.lua PetToggleShow | all | yes | pet show/hide |
| `-atk` (exact) | atk_debug.lua | all `bj_MAX_PLAYERS` | yes | prints base/dice/primary/bonus/ATK/ARM of selected units |
| `-holdmove` (exact) | `systems/hold_move.lua` (`Events.onPlayerChat`) | human players | yes | toggles hold to move for the caller, prints `Hold to move: on/off` (`systems/game_systems.md`) |

Prefix triggers (`delete item`, `zoom`, `time`, `gameinfo`, `siucide`) register `"-"` with
non-exact match and filter with `SubStringBJ` (1-based, inclusive).

PK test commands (`src/libs/pk/test_commands.lua`, registered in `src/libs/pk/map_init.lua:151`)
are active for every human player from map start, same as the original map. They also run on every
chat line: `-c` shared control, `-ow #`, `-an #`, `-ls #`, `-r`, `-rs`, `-hp #`, `-mp #`, `-invul`,
`-vul`, `-p`, `-up`, `-g #` gold, `-l #` lumber, `-str/-agi/-int #`, `-b` blink, `-fog` full vision
toggle, `-ms`, `-clear`, `-k` kill, `-cam #`, `-setname`, `-getname`, `-ci/-cu/-aa/-ra <rawcode>`,
`-testlist 1/2`. Init also gives each player a full-vision fog modifier.

## Suspicious code

Bugs:
- `commands/player.lua:25` `-d<slot>`: `SubStringBJ(s, 2, 3)` returns two chars ("d1"), so it equals
  "d" only for bare `-d`, where the slot parses to 0. Item deletion never works. Same in original JASS.
- `commands/player.lua:45` `-clear` clears messages for all players sharing the controller type
  (all humans), not only the caller.
- PK `-g` (`test_commands.lua:272`) matches any line starting with `-g`: `-gameinfo` and `-gold` set
  the caller's gold to `S2I("ameinfo") = 0`. Overlaps with `-fog`, `-ms`, `-clear` too.
- ~~`heroes/professions.lua` errors went to Player(0); the rect loop read a nil rect; the removed hero was read after
  `RemoveUnit`; items needing a higher level fell to the ground~~ (block 7: `Professions` rewrite).
- `heroes/spells/elf.lua:62` Nature Strike sums STR + AGI + STR (INT loaded at line 55 but unused).
- `heroes/spells/elf.lua:63` multiplier `1.00 + lvl * 0.00` is constant; tooltip says
  1 / 1.2 / 1.4 / 1.6 / 1.8 x STAT.
- `heroes/spells/elf.lua:67` timer delay = distance from target to itself / 800 = 0; probably meant
  caster -> target (unverified intent).
- ~~Padshii triggers (dead conditions, `udg_GDD_Event` never set, effect handle misuse)~~ (deleted in block 7).
- ~~`volwebnica.lua` damaged any computer-owned target and healed enemy humans~~ (block 7: heals non-enemies only).
- ~~`heroes/pet.lua` PetTPTown destroys `bj_lastCreatedEffect` before creating one~~ (block 10: it calls
  `TeleportPlayerHeroes`). ~~It still teleports on `SPELL_CAST` (before mana/cooldown are spent)~~ (now `SPELL_EFFECT`).
- ~~`heroes/pet.lua` "afraid" checks trigger for any unit of the owner~~ (now only the hero and the pet; the pet has `Avul`, so a pet-only check would never see a creep attack).
- `heroes/pet.lua:54,75,172` periodic loops read `udg_PetHero[i]` / `udg_Pet[i]` for slots with no
  hero yet (nil handles every 0.5-2 s; Lua behaviour unverified).
- ~~Legacy `Proff1 *` triggers lost XP to rounding and dropped all items~~ (deleted in block 7).

Leaks:
- ~~`GetUnitLoc`, `GetRectCenter`, `GetRandomLocInRect`, `RectFromCenterSizeBJ` locations/rects are
  never removed: pick, respawn, all pet triggers~~ (block 10: coordinates only, same random calls).
- ~~`heroes/pet.lua` PetTPNear and PetPotions effects are created and never destroyed~~ (block 10).
- `heroes/spells/elf.lua:70` timer never destroyed and its `YDLOC` child never flushed.
- `commands/owner.lua:54,76`, `commands/player.lua:27`: `DestroyGroup(bj_lastCreatedGroup)` after
  `YDWEGetUnits*Null`, but those helpers (`libs/ydwe/null_helpers.lua:95`) return a new group without
  setting `bj_lastCreatedGroup`: the new group leaks and an unrelated group may be destroyed.
  ~~`pet.lua` PetTPTown leaks its group; Pet Afraid triggers leak the `YDWEGetPlayersMatchingNull` force~~ (block 10).

Dead code / debug leftovers:
- `commands/owner.lua` Gold, Heal, ms, fog, foggy: disabled at init and nothing enables them;
  ORPGamer only calls `PK_TestCommandsActivate()` with "-aloha", which matches no branch.

- `commands/atk_debug.lua` debug command shipped enabled for all players.
- PK test commands (cheats incl. `-g`, `-ci`, `-invul`, full vision) are enabled in release; the init
  banner itself says "Dont forget turn off before map release".
- ~~`heroes/pick.lua` `udg_i = s__Bag_getCurrentBag(...)` result unused~~ (removed in block 10; `save_load.lua` still writes it, nothing reads it).
- ~~MagTmi / Volwebnica / Padshii unreachable; legacy `Proff1 *` triggers~~ (block 7: Warlock and Enchantress grant
  A01K / A016; Padshii and the legacy triggers are deleted).

Tooltip vs code:
- A003 Nature Strike: tooltip scales 1.0-1.8 x STAT; code is fixed 1.0 x (2 STR + AGI).
- ~~A01K damage, A016 damage branch~~ (block 7: A01K deals the tooltip's 150/200/250, A016 only heals).
- ~~A01K tooltip says cooldown 18 s, object data has 12 s. Profession tooltips say "Grows every 5 levels"~~ (fixed with
  `objedit`: A01K says 12 s; skill tooltips end in "Upgraded with Spellbooks.").
