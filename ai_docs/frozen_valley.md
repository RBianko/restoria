# Frozen Valley (35-45) content plan

Owner decisions 2026-11-29. The Ice Hills area becomes **Frozen Valley**, the 35-45 zone and the place where heroes move from the first to the second profession. Other zones stay untouched for now. One block per session; tick it off here and in `handoff.md`.

Status legend: `[ ]` open, `[~]` in progress, `[x]` done.

## [x] 1. Rename, creep levels, boss levels
- Rename every player-visible "Ice Hills" to "Frozen Valley" (`war3map.wts` texts via `objedit`/wts editing per `ai_docs/tools.md`, teleport button text gets the level range "35-45", code comments and docs).
- Creeps 35-42. Today: `ngh2` Cold Ghost L29 ×30, `ndmu` The Fallen Guardian L31 ×24. Split into four tiers by depth (near the town lower, towards Balar higher): Cold Ghost 35, Fallen Guardian 37, a stronger ghost variant 40, a stronger guardian variant 42. New variants are custom units (wc3-forge create, then `objedit repair`), replacing part of the preplaced units by position. HP/damage/armor scale from the Bandit Camps curve (`n00J` L32 HP 630, `n00K` L33 HP 475).
- World bosses, stats scaled to level (reference: Cospar L35, HP 3675, avg damage 129, armor 15):

| Boss | Level | HP | Avg damage | Armor |
|---|---|---|---|---|
| Askara | 37 | ~4200 | ~140 | 16 |
| Cronk | 41 | ~5000 | ~150 (cooldown 0.8) | 18 |
| Balar | 45 | 6500 | 180 | 22 |

- Done: teleport button TRIGSTR_5498 "Frozen Valley (35-45 level)" and dialog title TRIGSTR_5499 "Frozen Valley" (rect/trigger identifiers keep `IceHills`); creeps `ngh2` L35 ×17, `ndmu` L37 ×16, new `n019` Frost Wraith L40 ×13 and `n01A` Frostbound Guardian L42 ×8 (south of y -14500), stats in `systems/quests_and_world.md` ("Zones"); Askara 37 / 4200 / 130 + 2d9 / 16, Cronk 41 / 5000 / 140 + 2d9 / 18 via `objedit`. Tests `frozen_valley_creeps` (levels, HP, damage, armor, counts, a killed `n019` respawns), `askara_stats`, `cronk_stats`.

## [x] 2. Quests
- Repeatable undead quests (plan [18], [19]): kill counts of the zone's creeps.
- One quest per boss: Askara [15], Cronk [16], Balar [17].
- Built on the existing quest system in `src/quests/` (same giver flow, texts, rewards scaled from the Bandit Camps quests).
- Done: new `QuestKit` (`src/quests/quest_kit.lua`, rows in `src/quests/frozen_valley.lua`) with the GUI quests' rules; giver the preplaced `nwzd` Dark Wizard at (-18466,-8900) by the town teleporter, no map change. Bandit Camps quests [12]-[14] do not exist, so rewards scale from Q9/Q10/Q11: Askara 1300/6500, Cronk 1500/7500, Balar 1800/9000 (one-shot), ghosts `ngh2`+`n019` 8+N 900/4000, guardians `ndmu`+`n01A` 6+N 1000/4500 (repeatable); level window 25-45, no items. Details in `systems/quests_and_world.md`. Tests `quest_kit_test.lua`, `frozen_valley_quest_askara`, `frozen_valley_quest_ghosts`.

## [x] 3. Items and recipes
Approved list: owner doc tab "Frozen Valley — черновик". Done in parts, one object-data block per commit:
- [x] A (2026-11-30): L35 items I039 Rimeguard Helm, I03A Frostfang Cleaver, I03B Glacial Spire (spell power .08), I03C Wintersong
  Orb (heal power .08), I03D Hoarfrost Treads, I03E Signet of the Frozen Heart (recipe only); shop items at `n01B` I03F Frostweave
  Hood, I03G Glacier Mantle (cloak), I03H Rimehide Gauntlets (L40) for 3000 / 3000 / 3600; materials I03I Frost Shard (stacks),
  I03J Askara's Silent Veil, I03K Cronk's Fang, I03L Balar's Frozen Heart; recipe I03M (1500, also sold at `n01B`); new bonus
  abilities A05U (armor 5), A05V (damage 30, in `Stats` attack list), A05W/A05X (STR 12/15), A05Y (stats 8), A05Z (MP 250),
  A060/A061 (attack speed 3 %/10 %); `Drops` rows for the four creeps and three bosses (set pieces and uniques come with B);
  all appended to save `ITEM_TYPES` (with the L25 items I02Z, I030, I032-I034, which were missing). Tests `fv_items_*`,
  `askara/cronk/balar_respawn_drops_loot`.
- [x] B (2026-11-30): sets Frostbound I03N Aegis / I03O Cuirass (recipe I041) / I03P Girdle, Askara's I03Q Shroud / I03R
  Hushwand / I03S Pendant (recipe I03Z), Packleader's I03T Longbow / I03U Arrows / I03V Grips (recipe I040), set bonuses with
  several abilities and spell/heal power (`ItemSets` rows, tooltip spellbooks A06V-A06X, auras A06Y-A076, buffs B01T-B021,
  set abilities A06M-A06U); uniques I03W Seal of the Demoness (L37, Hush), I03X Collar of the Hound (L41, Call of the Pack A06J),
  I03Y Frostrage, Axe of Balar (L45, stock Orb of Frost), one unique per hero; item bonus abilities A062-A06K; recipes sold at
  `n01B` (11 of 12 slots); drops per the tab. Tests `fv_sets_tiers`, `fv_unique_*`, `fv_set_recipes`.
- [x] C (2026-11-30): L25 items per the tab (I02Z armor 4 / STR 5 / HP 100; I030 attack 20 / AGI 5 / attack speed 3 %, level 20 ->
  25, 1750 gold; I031 spell power .06 / MP 100 / MP/s 1, 1750; I032 INT 8 / MP 75 / MP/s 1 / HP 100; I034 MS 5 / AGI 5 / HP 150,
  1800; I033 unchanged); L15-20 sets brought into their VP windows (L15 63-77, L20 81-99, armor cap 5 / 6; bonuses ~40-45 VP):
  I027 STR 8 / AGI 3 / HP 150, I028 attack 20 / STR 8, I02M HP 100 / MP 100 / spell power .02, I02N stats 3 / INT 5 / MP 50,
  I02O INT 8 / MP 100 / MP/s 1, I01E armor 3 / STR 3 / HP 50, I02B armor 4 / HP 100, I021 armor 4 / STR 3 / HP 50, I01Q attack 20
  / AGI 6, I024 AGI 5 / stats 3 / HP 50 (I026, I01R already in window); set bonuses on set-only abilities: Bandit A03K, Sage A045 +
  spell power .02 / A044, Warlord A03T armor 3 (was A00X armor 9), Huntress A03J damage 15; two-handed weapons for Berserks I042
  Executioner's Greataxe (L25, attack 40 / STR 12 / attack speed 3 %, 3200 gold at `n016`) and I043 Glacierbreaker Maul (L35,
  attack 55 / STR 15 / attack speed 5 %, 5400 gold at `n01B`); new abilities A077 (MP/s 1), A078 (MS 5), A079 (damage 55).
- Item levels 35 (6 non-set items) and 40 (3 sets), balanced with the Value Points system from the owner's design doc (35: 150 VP, 40: 170 VP per item; set bonus = 50 % of one item's VP). Armor costs 15 VP per point, at most item level / 5 + 2 per item (owner 2026-11-29, `systems/game_systems.md`).
- Recipes for the zone (`Craft` rows) and drops from the zone's creeps and bosses: a `Frozen Valley` zone row and `askara`/`cronk`/`balar` boss rows in `Drops` (`systems/drops.lua`, see `systems/game_systems.md` "Drops"; the drop system rewrite is done, 2026-11-30).
- The list is generated first and approved by the owner before object data is created.

## [ ] 4. Second profession
- Tier-2 professions taught in Frozen Valley (multi-tier `Professions` rows: tier 2 starts from a tier-1 hero).
- Needs owner design: which tier-2 profession follows which tier-1, their skills, books and mentors.
