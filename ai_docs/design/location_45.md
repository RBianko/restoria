# The Deadly Way (45-55): location design

Design draft, 2026-11-30, written while the owner was away. Every designer decision is marked **(D)** and repeated under "Open questions". Owner-facing summary: Claude Docs project page, tab "Локация 45+ — черновик".

## Build status (2026-11-30, agent)
Built and green in game (details: `systems/quests_and_world.md` "Deadly Way creeps" and "The Deadly Way zone"):
- Object data (`objedit new`/`apply`): creeps Bonewalker `n5C1`, Bone Pile `n5C2`, Risen Bonewalker `n5C3`, Plague Ghoul `n5C4`, Necrotic Acolyte `n5C5`, Wailing Banshee `n5C6`, Plague Abomination `n5C7` (stats as in section 2, stock abilities removed), ability Unholy Mending `A5C1`; boss unit Grif `n5G0` (base `ncap` with "Is a Building" off, no pathing map, no abilities, section 3 stats, missile range 700, move speed 200, acquisition 1000, minimum range 0); town Warden Halvar `h5H0` (`hcth`), Sister Maelin `h5M0` (`hmpr`), Gravewatch Quartermaster `n5Q0` (copy of `n018`), Gravewatch Spellbooks Vendor `n5B0` (copy of `n01B`, sells `I2B1` / `I2B2` at their current levels 40 / 45).
- The five creep behaviours on the real types; creep respawn with the Bone Pile hand-off; Grif excluded from creep respawn.
- **Provisional** placement on the flat island paint (owner moves things when terraforming): the island's walkable outline is x -16 350..-8 600, y -22 750..-29 700, so the design's town centre (-14 300, -23 700) is in the water. Gravewatch moved to the island's north tip, centre **(-12 900, -23 500)**. Packs: Boneyard x -16 200..-12 800, y -27 600..-25 300; Carrion Fields x -11 400..-8 700, y -25 100..-23 500; Weeping Hollow x -12 300..-8 700, y -26 700..-25 150; Rotroot Barrens x -15 200..-12 400, y -29 400..-27 700; arena centre unchanged (-10 900, -27 900). Every pack is at least 700 from the next, 1 800 from the town centre and 1 600 from the arena centre; members 174-180 apart. Unit counts as in the pack table (18 / 15 / 9 / 10 / 6, Grif 1).
- Rects `DeadlyWay`, `GravewatchRespawn`, `TP_deadlyWay`, `DeadlyWayTeleport`, `GrifHome`; teleport buttons in the Middlestone and Frozen Valley dialogs, dialog 5 in Gravewatch; heroes dying in the zone revive in Gravewatch.

Deviations from this spec: town centre moved (above); Bone Pile uses the Skeletal Orc model at 0.7 scale with a grey tint (no bone-pile unit model); Grif's average hit is 305 (295 + 2d9), not 304; Tier-2 Book I / II keep required levels 40 / 45 (this spec said 45 / 50); the Quartermaster sells only the greater healing and mana potions (`I017`, `I018`) until the items block adds the zone items and recipes; quest givers have no `QuestKit` rows yet (quests block). Grif's boss code (branch `grif-boss`) is merged and its twelve tests pass in game on the placed unit (object fix on the way: `uamn` 0, the stock `ncap` minimum range 200 kept the rooted tree from attacking). Not built here: items, drops, recipes, quests (separate branches).

Scope: the owner's words "think through the mobs and the boss of the next location, level 45+ (undead there, the boss is a fallen tree); by the same scheme as the previous location: quests, items, mechanics and a small town with a shop; skill upgrades are also there (tier-2 skill books, levels 1 and 2)". The scheme followed is `frozen_valley.md` (creeps by level, bosses, `QuestKit` rows, the items block in the Claude Docs format). The boss spec uses the same principles and helpers as `design/boss_mechanics.md` (`Boss.pickHeroes`, `Boss.hit`, `fight:lightning`, `fight:onEnd`, `BossFx.circle`); this spec does not add new core helpers beyond those.

The owner's own plan already names this zone (Claude Docs "Обзор" → "Цели для Alfa 0.9", "Квесты" rows 20-22): **45-55 The Deadly Way**, boss **Grif** at level 55, two repeatable skeleton quests. This spec keeps those names: Grif is the fallen tree.

## 1. Location

### Name and hook
- **The Deadly Way** (zone), town **Gravewatch** (D: town name).
- Hook: south of Balar's lair the frozen road goes on to a rotting island. There stood **Grif**, an Eternity Tree like Azus in the Great Forest (`h01P` "The Tree of Eternity Azus"). The plague reached its roots; the tree fell, did not die, and now feeds the dead of the island with its black sap. The Gravewatch outpost holds the shore and asks heroes to cut the sap at its source.

### Levels (from the curve and the XP flow)
- Creeps 45-52, boss 55 (owner plan "55 Гриф"). Heroes arrive at 45 after Balar (the Frozen Valley quests end at level 45) and leave towards Dunelands 55-65.
- XP flow (`war3mapMisc.txt`: `NeedHeroXP` 100, formula A 1.1, B 20, C 50; `MaxHeroLevel` 125): one level costs 19 100 XP at 45→46 and 45 300 at 54→55. A creep of level L gives about `0.75 L + (20 L + 60) / 15 + 2 L` = 200-230 XP (x 1.14 for three players, every hero within 900 gets it in full), so a hero needs about 85 kills per level at 45 and 140 at 52-54. Quests below give 25-45 % of a level each, the boss quest one full level at 50. The zone is a grind of roughly 1000 kills plus quests for 10 levels, in line with Frozen Valley.
- The level gap rule (`exp_gold.lua`: more than 5 levels apart → 0 XP) is why the creeps rise by depth: 45 at the town, 52 at the boss.
- Gold bounty: `exp_gold.lua` gives bounty gold only up to creep level 40 (bracket 31-40 `rand(12,15) + L/1.4`, else 0). Every creep here would drop 0 gold. **(D)** Add a bracket 41-60: `rand(16,20) + L/1.3` (about 52-60 gold at 45-52).

### Where on the map
Found by reading `map/war3map.w3e` (terrain corners), `war3map.doo` (doodads) and `src/generated/units.lua` (wc3-forge `map_status` showed `C:\DEV\restoria\map`; read-only use). Coordinates are world units.

| Candidate | Bounds | Terrain | Doodads / units | Verdict |
|---|---|---|---|---|
| **A. Island south of Frozen Valley** | x -16 740..-8 410, y -22 780..-29 400 (about 8 300 x 6 600; `PlayMap` ends at y -30 112) | painted, flat (all corners cliff layer 4): Ashenvale grass `Agrd`, vines `Avin`, `Xgsb` in the north-west; Felwood rough dirt `Fdro` and the custom red `cFc2` in the east and south | 0 doodads, 0 units | **chosen (D)** |
| B. Felwood plain east of Poisonous Lands | x 4 100..19 800, y -14 100..-29 800 (about 15 000 x 15 000 with a lake) | flat, `cFc2` + `Fdro` | 139 doodads, 0 units | too far from Frozen Valley, next to a level 10-15 zone; keep for a later zone |
| C. West of Frozen Valley | x -30 000..-21 800 | sea | none | no land |

Candidate A sits right below Balar (-18 042, -15 799). The Frozen Valley land goes south past y -20 400 as thin ridges into a brown plateau (x -18 000..-14 800, y -20 700..-23 900; `Adrd`, ice trees `ITtw`); between that plateau and the island's north-west tip there is about 1 000 units of water. Its corruption already deepens from the green north-west to the red and dark south-east, which matches the plan below. Size is about 0.6 of Frozen Valley (7 300 x 9 600), enough for about 58 creeps.

What the owner has to terraform there (nothing exists but paint): cliffs and ramps between sub-areas, doodads (dead and corrupted trees, graves, bones, ruined walls, fog), the town, the arena, and optionally a ford from the plateau to the island (about 1 000 x 400, raised above water).

### Layout sketch

```
 y -22 800  ............ (ford from the Balar plateau, optional) ...........
            [Gravewatch]  town, NW tip (-14 300, -23 700), r 900, safe
            [Carrion Fields] ghouls 47 + acolytes 48   x -13 200..-10 500, y -23 000..-25 500
 [The Boneyard] bonewalkers 45 + acolytes        [Weeping Hollow] banshees 50
 x -16 500..-13 500, y -24 800..-27 000           x -10 500..-8 500, y -23 500..-26 500
            [Rotroot Barrens] abominations 52      x -14 000..-11 800, y -26 500..-29 300
                                  [The Withered Heart] Grif's arena, centre (-10 900, -27 900), r 1 100
 y -29 400
```

Route: Gravewatch → Boneyard (west) → Carrion Fields (centre) → Weeping Hollow (east) → Rotroot Barrens (south) → Withered Heart (south-east). Exact positions are the owner's when terraforming; code depends only on unit types and rect names.

### Travel
- Teleports (same as Frozen Valley, `systems/teleport.lua`): dialog 4 "Frozen Valley" (`Rect_083`) gets a button "The Deadly Way (45-55 level)" → new rect `gg_rct_TP_deadlyWay`; dialog 2 Middlestone (`TeleportT2`) gets the same button. A new dialog 5 "The Deadly Way" on rect `gg_rct_DeadlyWayTeleport` in Gravewatch: Middlestone → `T1T2`, Frozen Valley → `TP_iceHills`. Level labels are not enforced, as today.
- Optional land route through the ford: Balar → plateau → island. **(D)** Teleport is enough for the first version; the ford is cosmetic and can come later.
- Quest gate: none (as Frozen Valley); the chain below leads players in.

## 2. Creeps

Curves (Claude Docs "Баланс", balanced for 3 players): creep HP `20 L + 60`, DPS `1.5 L + 5`, armor `L / 5`. Role factors **(D)**: melee 1.0, ranged and casters 0.8-0.85 HP (Frozen Valley's ranged ghosts are well below the curve), one elite type at 1.8 HP / 1.2 DPS. `Difficulty` multiplies creep HP (x 1.1 for three players) and their damage (x 1.0) on its own; script damage from creeps goes through `Damage.deal`, so it is scaled too.

| Type (new id) | Name | Level | Base stock unit | HP | Damage (avg), cooldown | DPS | Armor | Attack | Count |
|---|---|---|---|---|---|---|---|---|---|
| `DW1` | Bonewalker | 45 | `nsog` Skeletal Orc Grunt | 960 | 105 + 2d3 (109), 1.5 | 73 | 9 | Normal, melee | 18 |
| `DW2` | Plague Ghoul | 47 | `ugho` Ghoul | 940 | 70 + 1d3 (72), 1.0, move 320 | 72 | 9 | Normal, melee | 15 |
| `DW3` | Necrotic Acolyte | 48 | `unec` Necromancer | 820 | 135 + 2d3 (139), 1.8, range 600 | 77 | 6 | Magic, ranged | 9 |
| `DW4` | Wailing Banshee | 50 | `uban` Banshee | 850 | 132 + 2d3 (136), 1.7, range 600 | 80 | 7 | Magic, ranged | 10 |
| `DW5` | Plague Abomination (elite) | 52 | `uabo` Abomination | 1 980 | 156 + 2d3 (160), 1.6 | 100 | 12 | Normal, melee | 6 |
| `DW6` | Bone Pile (helper) | 45 | `nsog` copy, no attack, move 0 | 240 | none | 0 | 0 | none | spawned |
| `DW7` | Risen Bonewalker (helper) | 45 | copy of `DW1`, grey-green tint | 960 (risen at 50 %) | as `DW1` | 73 | 9 | Normal, melee | spawned |
| `DW8` | Grif, the Fallen Tree (boss) | 55 | `ncap` Corrupted Ancient Protector | see section 3 | | | | | 1 |

`DWn` are placeholders; real ids are assigned when the objects are created (next free `n0xx`). Stock abilities of the bases are removed unless named below (Banshee Curse/Possession/Anti-magic Shell, Abomination Cannibalize/Disease Cloud, Necromancer Raise Dead/Unholy Frenzy/Cripple, Ghoul Cannibalize) **(D)**. Objects: wc3-forge create, then `objedit repair` (`CLAUDE.md`).

### One behaviour each (what the party must answer)
All behaviours live in one module, `src/world/deadly_way_creeps.lua` (new, listed in `build_order.txt`), registered from `trigger_init.lua`. Damage numbers are shares of the victim's max HP, as in `boss_mechanics.md`, so they stay right whatever gear exists.

1. **Bonewalker: Reassemble** (answer: destroy the bones).
   - On death of a `DW1` (not of `DW7`): a Bone Pile `DW6` appears on the corpse spot with a rattling effect and a floating "Reassembling..." tag; after 6 s, if the pile still lives, it is replaced by a Risen Bonewalker `DW7` at 50 % life.
   - The pile has 240 HP and 0 armor: one or two hits or any area spell. A risen Bonewalker dies for good (no pile).
   - `DW6` and `DW7` give no XP, no gold, no drops, and do not count for kill quests (separate types; add both to the `exp_gold.lua` and creep respawn exclusion lists).
   - Respawn slot hand-off (code change in `creep_respawn.lua`): the slot moves with the creature, `DW1` → `DW6` → `DW7`, and the 30 s respawn timer starts only when the last of them dies, so a reassembly never doubles the creep.
2. **Plague Ghoul: Bloodfrenzy** (answer: kill the pack together with area damage, or control it).
   - When a `DW2` dies, every living `DW2` within 600 gains a stack for 12 s (refreshed, max 3): +20 % attack speed and +15 % base damage per stack, bloodlust hand effect.
   - Ghouls come in threes; killed one by one, the last ghoul hits at about 1.8 x DPS for 12 s.
   - Build: per-unit stacks, `BlzSetUnitAttackCooldown` and `BlzSetUnitBaseDamage` from stored base values, restored on expiry and on death.
3. **Necrotic Acolyte: Unholy Mending** (answer: interrupt or burst the caster first).
   - Every 10 s (first 3 s after it is attacked), if a Neutral Aggressive ally within 600 (itself included) is under 60 % life, or a Bone Pile is within 600: a 2.5 s channel with a green beam to the target (`fight`-free: a plain lightning owned by the module).
   - Completed: the ally heals 35 % of its max HP (`Heal.apply`), or the pile becomes a Risen Bonewalker at once.
   - Interrupted by any stun or silence (engine) or by taking 12 % of its max HP during the channel (script orders `stop`). Build: the acolyte casts a copy of stock Channel `ANcl` (2.5 s follow-through; the stock Death Pact art replaced by a Death Coil flash on the target); the result runs on `EVENT_UNIT_SPELL_FINISH` only.
4. **Wailing Banshee: Keening Wail** (answer: spread out).
   - Every 12 s (first 4 s after aggro): picks the hero it attacks (else a random hero within 700), marks the ground there with a 300-radius purple circle (`BossFx.circle`) and casts for 1.5 s.
   - Then every hero inside takes **8 % of max HP x heroes hit** (one hero 8 %, two 16 % each, three 24 % each), `Damage.deal` elemental from the banshee.
5. **Plague Abomination: Bile Burst** (answer: step out after the kill).
   - On death the corpse swells for 2 s (green circle 300, `BossFx.circle`), then bursts: 30 % of max HP to every hero inside and a 3 s 30 % slow.
   - Elite: 1.8 x HP, so the tank holds it; it gets 2 x the material drops.

### Packs, density, respawn

| Sub-area | Levels | Packs | Units |
|---|---|---|---|
| The Boneyard | 45-48 | 4 x (Bonewalker x 3), 3 x (Bonewalker x 2 + Acolyte) | 18 + 3 |
| Carrion Fields | 47-48 | 3 x (Ghoul x 3), 3 x (Ghoul x 2 + Acolyte) | 15 + 3 |
| Weeping Hollow | 48-50 | 4 x (Banshee x 2), 2 x (Banshee + Acolyte) | 10 + 2 |
| Rotroot Barrens | 48-52 | 5 x (Abomination), 1 x (Abomination + Acolyte) | 6 + 1 |
| **Total** | | 25 packs | **58** |

- Pack members 150-200 apart, packs at least 700 apart, none within 1 800 of the Gravewatch centre (safe zone) and none within 1 600 of the arena centre.
- Respawn: the existing system (`creep_respawn.lua`: 25 s + 0.1 s per level ≈ 30 s, only when the spot is not visible), plus the Bone Pile slot hand-off above.
- Drops: the new drop system of the items block (materials rolled independently, equipment as a cascade, at most one item per kill, coin as today); tables in section 5.

## 3. Boss: Grif, the Fallen Tree (level 55)

### Theme and arena
- A felled Eternity Tree, rotten through, still rooted in the island's heart. Base `ncap` Corrupted Ancient Protector (the type exists in this map: a decorative Neutral Passive one stands at (-15 160, 2 969)); its model has rooted and uprooted animations, so the phase change is visible. **(D)** model.
- Arena "The Withered Heart": open-world fight like the other alfa bosses (`leash = {radius = 1500, after = 10}`, `respawn = 240`), centre (-10 900, -27 900), flat walkable circle of radius 1 100 with dead trees around the edge (doodads by the owner). Home rect `gg_rct_GrifHome` (128 x 128 on the preplaced spot).
- References (from memory, not fetched): Dark Souls 3 "Curse-rotted Greatwood" (a rotten tree boss that changes stance mid-fight), WoW Everbloom "Witherbark" (a tree boss fed by its environment), tether-and-stretch mechanics from WoW/FFXIV raids.

### Stats
- Level 55. HP: `Boss.define` `level = 55` → base 20 x (20 x 55 + 60) = **23 200** for one player, x (n + 1) / 2: 46 400 for three, 69 600 for five, 92 800 for seven.
- Damage: curve DPS is 2.5 x creep DPS = 219, but the shipped bosses sit at 133-160 raw DPS; **(D)** 190 raw DPS: rooted ranged attack 295 + 2d9 (avg 304), cooldown 1.6, range 700; uprooted melee (same damage, cooldown 1.4 → 217 DPS for that phase only). Armor 26 (Balar 22 at 45).
- Exclusions: add its type to the creep respawn exclusion list.

### Signature: Rootbind
- **Seen**: Grif's roots crack the ground under a hero (red root effect at the feet, 1.5 s) and the name is shouted in red ("Grif's roots reach for <hero>!"); then a dark green drain beam (`fight:lightning("DRAL", boss, hero)`) binds the hero to the tree.
- **Rule**: a bound hero is slowed 30 % and loses **3 % of max HP per second** (`Boss.hit` share, elemental); for every bound hero Grif heals **0.4 % of its max HP per second** (`BossShares`). The root **snaps** when the hero gets **1 000** away from Grif.
- **Counterplay**: the bound hero runs out at once (a melee hero needs about 3-4 s, a ranged one 1-2 s); the healer covers the drain; in phase 2 the snap leaves a Blight Pool (below), so the hero runs away from the group, to the edge.
- **Failure**: not snapped in **8 s** → the root takes hold: the hero takes **30 % of max HP** and is rooted for 2 s (`fight:pause` with the Entangling Roots art; built without the `AEer` dummy), and Grif heals **3 % of its max HP**. One mistake hurts; two in a row with no healer can kill a caster.
- **Targets**: `Boss.pickHeroes(fight, {count = T, avoidTarget = true})`; T by heroes in range n: 1 (n ≤ 3), 2 (n 4-5), 3 (n 6-7), +1 in phase 2, never more than n - 1 when n ≥ 2 (the tank is never bound).
- **Cadence**: first at 8 s, then every 20 s; every 15 s from phase 2.
- **Reward (added when built)**: every snap tears a root out of the tree: **Torn Root**, Grif takes **x1.15 damage for 6 s** (refreshed, not stacked). The spec had no success window; the principles ask for one, and it makes a fast snap worth more than standing in the drain under a healer.

### Supporting abilities
1. **Deadfall** (dodge): every 12 s (8 s in phase 3) a falling-branch circle (radius 200, `BossFx.circle`, 2 s warning) under each hero in range; phase 3 adds one random extra circle per hero. Impact: **25 % of max HP** and a 1 s stun to each hero inside each circle (overlapping circles stack, so standing together hurts).
2. **Blight Pools** (placement, from phase 2): each snap leaves a pool of rot (radius 250, 15 s, green ground effect) at the snapping hero's spot: **8 % of max HP per second** to heroes inside. At most 6 pools, the oldest goes first. Pools at the edge are harmless; pools in the middle shrink the space for Deadfall.
3. **Uproot** (phase change, tank job): at 60 % Grif tears itself out of the ground (2 s "uproot" animation, no attacks), becomes a mobile melee boss (move speed 200, range 150, cooldown 1.4) and chases its target. The tank now has to drag it away from pools; Rootbind's snap distance is measured from the moving tree, so binds get harder.

### Phase plan

| Phase | Life | Grif | Rootbind | Deadfall | Pools |
|---|---|---|---|---|---|
| 1 Rooted | 100-60 % | rooted, ranged 700 | T binds every 20 s | every 12 s | no |
| 2 Uprooted | 60-25 % | mobile melee | T + 1 binds every 15 s | every 12 s | on every snap |
| 3 The Last Root | under 25 % | walks back to the arena centre (pathing off, 3 s), roots again, ranged | T + 1 every 15 s | every 8 s, + 1 extra circle per hero | on every snap, pools no longer expire |

- Soft enrage = phase 3 (the same mechanics, faster). ~~Hard enrage at 420 s~~ dropped when built **(D)**: the boss principles ask for a soft enrage instead of a hard timer, and phase 3 (permanent pools, double circles) already ends long fights.
- No adds (owner rule "few adds"; this fight needs none).

### As built (`src/bosses/grif.lua`, 2026-11-30, branch `grif-boss`; autotests written, not run in game)
Full reference: `systems/bosses.md` "Grif". Deviations from the spec above:
- Unit type `n5G0` (agreed id; the map lane creates it from `ncap` and places it with `gg_rct_GrifHome`), not a `DW8` placeholder. `Boss.define` has the new `optional = true`: while the unit or the rect is missing, Grif is `Boss.ABSENT`, the map boots and every other boss works; a `Drops` row `grif` is still accepted.
- Loot is the `Drops` row `grif` (items lane), not a `loot` field.
- Rooted is a propulsion window of 0 (`SetUnitPropWindow`), not move speed 0: the object keeps move speed 200 for phase 2. Range and cooldown are set by script at every stance change (700 / 1.6 rooted, 150 / 1.4 uprooted).
- Failure root: `fight:pause` with roots art instead of a stock `AEer` dummy cast. No new object data at all.
- Added Torn Root (snap reward, x1.15 damage taken for 6 s). Dropped the hard enrage.
- Deadfall first fall at 5 s (`fallFirst`, the spec had none); the phase 3 extra circle lands 250-450 from its hero. A hero hit by two circles takes both shares but one stun.
- Drain: one tick per full second bound (8 ticks in a failed bind, the last on the fail tick: 24 % + 30 %).
- Pool damage ticks once per second for every pool a hero stands in; a direct `Grif.pool` call is the test hook.
- Events: `bind_warn {heroes, target, n}`, `bind {hero}`, `bind_drain {hero, healed}`, `bind_snap {hero, x, y}`, `bind_fail {hero, healed}`, `deadfall {count, spots}`, `deadfall_hit {count, heroes}`, `pool {x, y, count}`, `pool_hit`, `uproot`, `lastroot` (plus the core `phase:uproot`, `phase:lastroot`).
- Pure rules (`GrifRules`, `tests/grif_rules_test.lua`): `binds`, `deadfallCircles`, `bindEvery`, `fallEvery`, `newBind` / `tickBind` (snap, drains, fail), `addPool` (cap).

### Autotests (`autotest/tests/grif.lua`, short tuning through `BT_MechanicsFight`)
Every test but `grif_data` logs `INFO SKIP <name>` and passes while Grif is absent.
- `grif_data`: production tuning, `BossShares.grif`, respawn 240, leash 10, `optional`, `n5G0` excluded from creep respawn.
- `grif_stats`: level 55, max HP for the current n, 295 + 2d9, armor 26, object move speed at least 150, on its home rect, rooted stance (propulsion window 0, range 700 on weapon index 0 or 1, cooldown 1.6).
- `grif_bind_snap`: warning, bind (beam, slow), a drain heals Grif, the hero moved 1 100 away snaps it: beam and slow gone, Torn Root on and off after `tornFor`, no pool in phase 1, no drain or fail afterwards, Grif's life does not rise.
- `grif_bind_fail`: a 2 s bind held: two drains and the fail on the hero, Grif grows by 2 x `bindHeal` + `failHeal`, the hero held `failRoot`.
- `grif_bind_spares_tank`: three heroes, phase 1: one bind per warning, never the target.
- `grif_deadfall`: two circles for two heroes; the one who stepped out takes nothing, the other the share and the stun.
- `grif_uproot`: rooted Grif does not walk to a hero at 900; at 60 % held for `uprootTime`, then uprooted stance and it chases its target.
- `grif_lastroot`: at 25 % it slides back within 200 of home, rooted stance, pathing on, phase 3 cadences.
- `grif_pools`: a phase 2 snap leaves a pool at the hero, a tick deals `poolShare` x max HP; at most `poolMax` pools and circles.
- `grif_pool_expires`: a pool goes after `poolLife`; a phase 3 pool stays.
- `grif_reset_clears_all`: reset mid-bind with pools and circles: nothing left, no stale events, rooted, full life, home, uproot re-armed.
- `grif_respawn_timer`: timed respawn, new unit rooted, phases re-armed.
- Creep behaviours get their own tests in `autotest/tests/deadly_way.lua`: `dw_bonewalker_reassembles`, `dw_bonepile_killed_no_rise`, `dw_bonewalker_respawn_once` (slot hand-off), `dw_ghoul_frenzy_stacks`, `dw_acolyte_heal_completes`, `dw_acolyte_interrupted_by_damage`, `dw_banshee_wail_scales`, `dw_abomination_burst`. They spawn the creeps on a test pad, so they need no terrain.

## 4. Quests (`QuestKit`, `src/quests/deadly_way.lua`)

Built 2026-11-30 (items lane; verified in game 2026-11-30, every `dw_*` items test passes): all eight rows below in `src/quests/deadly_way.lua` with the real ids (`DW1` = `n5C1`, `DW2` = `n5C4`, `DW3` = `n5C5`, `DW4` = `n5C6`, `DW5` = `n5C7`, `DW6` = `n5C2`, `DW8` = `n5G0`; Halvar `h5H0`, Maelin `h5M0`, found by type), item ids Bonecarver I502, Rotwood Staff I504, Wailing Censer I505, Black Sap Vial I544, Grave Dust I540, boss pieces I512 / I514 / I518. Table and tests: `systems/quests_and_world.md`.

### QuestKit extensions needed (small, data-driven, plain-Lua tested)
- `minLevel`: lower bound of the accept window (default `level - 20`); used so a level 30 hero cannot start the chain. Rewards keep the same window.
- `visit = "<giver id>"`: the objective is to walk up to that giver while the quest is ACTIVE; the turn-in happens there.
- `collect = {item = "<id>", count = N, from = {"<types>"}, chance = 0.35}`: while ACTIVE, deaths of the listed types drop the quest item at `chance`; turn-in removes `count` charges from the turning-in hero (hero slots, then the pet's open bag, like `Craft`). With `from = nil` it collects an ordinary item (Grave Dust) the player already farms.
- `items = {{"<item>", chance}, ...}`: one roll on turn-in, the item drops at the turning-in hero, bound to its owner (replaces the legacy 70 % roll).

### Givers
| Giver id | Unit (new type, base) | Place | Speaker |
|---|---|---|---|
| `frozen_valley` | existing `nwzd` Dark Wizard | Frozen Valley town | Dark Wizard |
| `dw_halvar` | Warden Halvar (base stock `hcth` Captain) | Gravewatch | Warden Halvar |
| `dw_maelin` | Sister Maelin (base stock `hmpr` Priest) | Gravewatch | Sister Maelin |

### Rows (level 55 = window 35-55, `minLevel = 45` on all; N = players)
Rewards scaled from Frozen Valley (Balar 1800 / 9000 at 45) by the XP curve: one level at 50 is 28 000 XP.

| Plan | id | Giver | Name [tag] | Objective | Count | Gold / XP | Items roll |
|---|---|---|---|---|---|---|---|
| 20a | `dw_road` | `frozen_valley` | The Deadly Way [Part 1] | visit `dw_halvar` | 1 | 600 / 4000 | none |
| 20b | `dw_bones` | `dw_halvar` | Restless Bones [Part 2] | kill Bone Pile `DW6` | 6 + N | 1200 / 7000 | Bonecarver 15 % |
| 20c | `dw_choir` | `dw_halvar` | Silence the Choir [Part 3] | kill Necrotic Acolyte `DW3` | 5 + N | 1300 / 7500 | Rotwood Staff 15 % |
| 20d | `dw_sap` | `dw_maelin` | Black Sap [Part 4] | collect Black Sap Vial from `DW2`, `DW5` (35 %) | 8 | 1500 / 8500 | Wailing Censer 15 % |
| 20 | `dw_grif` | `dw_halvar` | The Fallen Tree [Raid] | kill Grif `DW8` | 1 | 3000 / 28000 | one of the three L50 set boss pieces 30 % |
| 21 | `dw_skeletons` | `dw_halvar` | Bones of the Way [Repeatable] | kill Bonewalker `DW1` (risen ones do not count) | 8 + N | 1200 / 6000 | none |
| 22 | `dw_carrion` | `dw_maelin` | Carrion Hunt [Repeatable] | kill Plague Ghoul `DW2` or Wailing Banshee `DW4` | 8 + N | 1400 / 7000 | none |
| 22a | `dw_dust` | `dw_maelin` | Grave Dust [Repeatable] | collect Grave Dust (no `from`) | 20 | 1000 / 5000 | none |

- Row order per giver = the chain order, repeatables last (QuestKit starts the first IDLE row, so a repeatable listed first would block the chain).
- Plan numbers 20-22 are the owner's "Квесты" rows (Гриф, two skeleton repeatables); 20a-20d and 22a are new **(D)**.
- `dw_grif` `onComplete` **(D)**: move the "Alpha test completed" message from `balar` to here when this zone ships.
- Texts follow "Text conventions" in `systems/quests_and_world.md` (2-4 sentences, ≤ 280 chars, the target in the unit's own spelling). Example rows:

```lua
QuestKit.giver{id = "dw_halvar", type = "<Halvar>", x = <placed x>, y = <placed y>}
QuestKit.giver{id = "dw_maelin", type = "<Maelin>", x = <placed x>, y = <placed y>}

QuestKit.define{
	id = "dw_road", plan = 20, giver = "frozen_valley",
	name = "The Deadly Way", tag = "|cFFFFCC00Part 1|r",
	objective = "Find |cffffcc00Warden Halvar|r in Gravewatch",
	icon = "ReplaceableTextures\\CommandButtons\\BTNScrollUber.blp",
	visit = "dw_halvar", minLevel = 45, level = 55, gold = 600, exp = 4000,
	startText = "|cffffcc00Dark Wizard|r: Balar's winter was not the end of the road. South of his lair the dead walk on a rotting island, and the outpost of Gravewatch holds its shore. Take the teleport and find |cffffcc00Warden Halvar|r there.",
	endText = "|cffffcc00Warden Halvar|r: The wizard sent you? Good. Gravewatch needs every blade it can get. Rest, then come back to me.",
}

QuestKit.define{
	id = "dw_bones", plan = 20, giver = "dw_halvar",
	name = "Restless Bones", tag = "|cFFFFCC00Part 2|r",
	objective = "Destroy |cffffcc00Bone Piles|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNSkeletonWarrior.blp",
	creep = "|cffffcc00Bone Piles|r",
	kill = {"<DW6>"}, count = 6, perPlayer = true,
	minLevel = 45, level = 55, gold = 1200, exp = 7000, items = {{"<Bonecarver>", 15}},
	startText = "|cffffcc00Warden Halvar|r: The Bonewalkers of the Boneyard do not stay dead. When one falls, its bones crawl back together. Smash the |cffffcc00Bone Piles|r before they rise and the Boneyard will be quiet.",
	endText = "|cffffcc00Warden Halvar|r: Fewer bones are walking now. You learn fast. Something feeds them, though, and I mean to find out what.",
}

QuestKit.define{
	id = "dw_grif", plan = 20, giver = "dw_halvar",
	name = "The Fallen Tree", tag = "|cFFC22700Raid|r",
	objective = "Kill |cFF6B8E23Grif|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNCorruptedAncientProtector.blp",
	creep = "|cFF6B8E23Grif|r",
	kill = {"<DW8>"}, count = 1,
	minLevel = 45, level = 55, gold = 3000, exp = 28000,
	items = {{"<Bulwark Girdle>", 10}, {"<Mourning Robe>", 10}, {"<Ghoulhide Boots>", 10}},
	startText = "|cffffcc00Warden Halvar|r: The sap comes from |cFF6B8E23Grif|r, an Eternity Tree that fell to the plague. Its roots grab anyone who stands close and drink them dry, so run when they reach for you. Cut the rot at its heart.",
	endText = "|cffffcc00Warden Halvar|r: The Withered Heart is silent. Without Grif's sap the dead will weaken. Gravewatch owes you everything, heroes.",
}
```

## 5. Items (Claude Docs "Frozen Valley — черновик" format)

### Built (items lane, 2026-11-30; verified in game after the merge)
Object data from ops files (`tools/objops/deadly_way_items_w3t.json`, `_w3a.json`, `_w3h.json`, applied in that order; `deadly_way_items_post_w3u.json` sets the Quartermaster `n5Q0` sell list and is applied only after the game lane's units are merged). Lua: `Drops` zone "The Deadly Way" and boss row `grif`, `ItemSets` rows, `Craft` rows 23-25, `item_stats.lua` rows, `UniqueItems` (Living Sap, Barkskin, Splinter), save `ITEM_TYPES` 136-165, `src/quests/deadly_way.lua` (section 4 rows). Details: `systems/game_systems.md`, `systems/quests_and_world.md`.

| Id | Item | Lvl | Slot | Stats | Source |
|---|---|---|---|---|---|
| I500 | Gravewarden Helm | 45 | head | armor 6, STR 10, HP 200 | Bonewalker 1 %, Abomination 0.5 % |
| I501 | Ossuary Greataxe | 45 | two-hand | attack 60, STR 20, AS 8 % | Acolyte 0.5 %, Abomination 1 % |
| I502 | Bonecarver | 45 | one-hand | attack 35, STR 10, AS 4 % | Bonewalker 1 %, `dw_bones` 15 % |
| I503 | Deadeye Longbow | 45 | left hand | attack 30, AGI 12, AS 5 % | Ghoul 1 % |
| I504 | Rotwood Staff | 45 | one-hand | spell power 9 %, INT 12, MP 125 | Acolyte 1 %, Banshee 0.5 %, `dw_choir` 15 % |
| I505 | Wailing Censer | 45 | left hand | heal power 9 %, INT 10, MP 150 | Acolyte 1 %, Banshee 0.5 %, `dw_sap` 15 % |
| I506 | Shroudstep Boots | 45 | shoes | MS 10, INT 10, MP 150 | Bonewalker 0.5 %, Ghoul 0.5 % |
| I510 | Bulwark Tower Shield | 50 | left hand | armor 7, HP 250, STR 7 | Abomination 1 % |
| I511 | Bulwark Plate | 50 | chest | armor 6, HP 300, HP/s 5 | recipe I550 |
| I512 | Bulwark Girdle | 50 | belt | STR 15, HP 350, armor 3 | Grif 20 %, `dw_grif` 10 % |
| I513 | Mourning Cowl | 50 | head | INT 14, MP 250, spell power 5 % | Banshee 0.75 % |
| I514 | Mourning Robe | 50 | chest | INT 15, HP 200, heal power 9 % | Grif 20 %, `dw_grif` 10 % |
| I515 | Mourning Sigil | 50 | neck | spell power 8 %, heal power 5 %, MP/s 2, INT 10 | recipe I551 |
| I516 | Ghoulhide Jerkin | 50 | chest | AGI 15, HP 250, AS 7 % | Ghoul 0.75 % |
| I517 | Ghoulfang Grips | 50 | gloves | AGI 12, AS 9 %, attack 20 | recipe I552 |
| I518 | Ghoulhide Boots | 50 | shoes | MS 10, AGI 15, HP 150 | Grif 20 %, `dw_grif` 10 % |
| I520 | Heartwood of Grif (unique) | 55 | left hand | heal power 10 %, INT 15, HP 250; Living Sap | Grif 10 % |
| I521 | Ring of the Withered Grove (unique) | 55 | ring | stats 10, HP 300, HP/s 8; Barkskin | Grif 10 % |
| I522 | Rootrender, Grif's Splinter (unique) | 55 | two-hand | attack 80, STR 25, AS 10 %; Splinter | Grif 8 % |
| I530 | Mourner's Shroud | 45 | cloak | STR 12, HP 350, armor 2 | Quartermaster 4000 |
| I531 | Gravewatch Signet | 45 | ring | stats 6, MP 200, HP 150 | Quartermaster 4000 |
| I532 | Ashen Gauntlets | 50 | gloves | STR 18, AS 12 % | Quartermaster 4500 |
| I540 | Grave Dust (stacks, sells 60) | | material | | every creep 12-20 % (Abomination twice), Grif 5 x 100 % |
| I541 / I542 | Ghoul Claw / Ectoplasm (stack) | | material | | Ghoul 10 % / Banshee 10 % |
| I543 | Rotted Heartwood | | material | | Grif 2 x 100 % |
| I544 | Black Sap Vial | | quest item | | `dw_sap` only, Ghoul / Abomination 35 % while active |
| I550-I552 | [Recipe] Bulwark Plate / Mourning Sigil / Ghoulfang Grips | | recipe | | Quartermaster 2200 each |

New abilities A5I0-A5IZ, A5J0-A5J2 (bonuses, set-only bonuses, 3 tooltip spellbooks, 9 tooltip auras), buffs B5I0-B5I8. The Quartermaster list (post file): I530, I531, I532, I550, I551, I552 and the elixirs I017, I018.

Deviations from the draft below (items lane decisions, owner to confirm):
1. **Shroudstep Boots** are caster boots (MS 10, INT 10, MP 150 = 200 VP) instead of MS 10 / AGI 10 / HP 150: the draft made them a near copy of Ghoulhide Boots, and a level 45 caster had no boots at all.
2. **Barkskin** also heals 15 % of max HP over its 6 s (heal power applies): +8 armor alone is a weak answer to the burst that takes a hero below 35 % at level 55.
3. **Splinter** hits every enemy within 250 of the target, the target included; the "root" keeps a unit from moving (prop window 0) but lets it attack, for 1 s; bosses are never rooted.
4. **Living Sap** returns 25 % of the life actually healed (overheal gives nothing), in 5 ticks of 1 s; heals by other sources (potions, regeneration) do not count.
5. Prices (`igol`): level 45 drops 3200 (two-hand 5600), level 50 set pieces 3500, uniques 5000; Grave Dust sells for 60, the other materials for 0.
6. The givers are found by unit type (`h5H0`, `h5M0`), not by coordinates; a missing giver or creep type turns off only its own quests or drop row (QuestKit and `Drops` changes, see the systems docs).
7. The "Alpha test completed" message stays on `balar` until the zone ships (open question 8).

Rules: budget `10 + 4 x item level` VP, window ± 10 %; armor 15 VP per point, at most `level / 5 + 2` per item; set bonus per tier = 50 % of one item's VP. VP prices as used in the Frozen Valley draft: Attack 3, Str/Agi/Int 4, all Stats 10, HP 0.3, MP 0.4, HP/s 5, MP/s 15, attack speed 10 per %, move speed 10, spell power and heal power 10 per %, armor 15.
- Level 45: budget 190, window 171-209, armor ≤ 11. Level 50: budget 210, window 189-231, armor ≤ 12.
- **Two-hand weapons (D)**: a two-hand fills both hand slots (`EQUIPMENT_RULES`: no one-hand, no shield), so it gets 180 % of the budget: level 45 → 342, window 308-376.
- **Uniques (D)**: the Frozen Valley uniques sit at about the budget of their level + 5 (Seal 37 → 180, Collar 41 → 204, Frostrage 45 → 228); Grif's uniques at level 55 → **250, window 225-275**; the unique two-hand 180 % → 450.

### Level 45, no set (7 items)
Draft tables below as written before the build; the built list above wins where they differ.

| Item | Slot | Role | Stats (VP) | Total |
|---|---|---|---|---|
| Gravewarden Helm | Head | tank | Armor 6 (90), Str 10 (40), HP 200 (60) | 190 |
| Ossuary Greataxe | Two-hand | Berserk | Attack 60 (180), Str 20 (80), AS 8 % (80) | 340 |
| Bonecarver | Weapon, one-hand | warrior | Attack 35 (105), Str 10 (40), AS 4 % (40) | 185 |
| Deadeye Longbow | Left hand, bow | archer | Attack 30 (90), Agi 12 (48), AS 5 % (50) | 188 |
| Rotwood Staff | Weapon | mage | SP 9 % (90), Int 12 (48), MP 125 (50) | 188 |
| Wailing Censer | Left hand, orb | healer | Heal 9 % (90), Int 10 (40), MP 150 (60) | 190 |
| Shroudstep Boots | Shoes | agile, all | MS 10 (100), Agi 10 (40), HP 150 (45) | 185 |

### Level 50 sets (3 sets x 3 pieces; boss, creep, recipe)
| Set | Item | Slot | Stats (VP) | Total | Source |
|---|---|---|---|---|---|
| Gravewatch Bulwark (tank) | Bulwark Tower Shield | Left hand, shield | Armor 7 (105), HP 250 (75), Str 7 (28) | 208 | creep Plague Abomination |
| Gravewatch Bulwark | Bulwark Plate | Breast | Armor 6 (90), HP 300 (90), HP/s 5 (25) | 205 | recipe |
| Gravewatch Bulwark | Bulwark Girdle | Belt | Str 15 (60), HP 350 (105), Armor 3 (45) | 210 | Grif |
| Mourning Weave (caster, healer) | Mourning Cowl | Head | Int 14 (56), MP 250 (100), SP 5 % (50) | 206 | creep Wailing Banshee |
| Mourning Weave | Mourning Robe | Breast | Int 15 (60), HP 200 (60), Heal 9 % (90) | 210 | Grif |
| Mourning Weave | Mourning Sigil | Neck | SP 8 % (80), Heal 5 % (50), MP/s 2 (30), Int 10 (40) | 200 | recipe |
| Ghoulhide (agile, archer) | Ghoulhide Jerkin | Breast | Agi 15 (60), HP 250 (75), AS 7 % (70) | 205 | creep Plague Ghoul |
| Ghoulhide | Ghoulfang Grips | Gloves | Agi 12 (48), AS 9 % (90), Attack 20 (60) | 198 | recipe |
| Ghoulhide | Ghoulhide Boots | Shoes | MS 10 (100), Agi 15 (60), HP 150 (45) | 205 | Grif |

Set bonuses, 105 VP per tier (window 94.5-115.5), multi-stat (needs the multi-stat set support of the Frozen Valley items block):
| Set | 2 pieces (VP) | 3 pieces (VP) |
|---|---|---|
| Gravewatch Bulwark | Armor 3 (45), HP 200 (60) = 105 | Str 12 (48), HP/s 6 (30), HP 100 (30) = 108 |
| Mourning Weave | SP 5 % (50), Heal 5 % (50) = 100 | Int 15 (60), MP/s 3 (45) = 105 |
| Ghoulhide | Attack 20 (60), Agi 12 (48) = 108 | AS 6 % (60), Agi 10 (40) = 100 |

### Grif's uniques (one per hero, the unique rule of the Frozen Valley block)
| Item | Slot | Stats (VP) | Total / window | Effect (Lua) | Drop |
|---|---|---|---|---|---|
| Heartwood of Grif (55) | Left hand, orb | Heal 10 % (100), Int 15 (60), HP 250 (75) | 235 / 225-275 | **Living Sap**: every scripted heal of the wearer also heals 25 % of the amount over 5 s (`Heal.apply` hook, the HoT does not chain) | 10 % |
| Ring of the Withered Grove (55) | Ring | Stats 10 (100), HP 300 (90), HP/s 8 (40) | 230 / 225-275 | **Barkskin**: falling under 35 % HP gives +8 armor for 6 s, internal cooldown 60 s (`Damage.onAfter`) | 10 % |
| Rootrender, Grif's Splinter (55) | Two-hand | Attack 80 (240), Str 25 (100), AS 10 % (100) | 440 / 405-495 | **Splinter**: every 5th attack hits all enemies within 250 of the target for 60 + 1.0 x STR and roots non-boss enemies for 1 s | 8 % |

### Shop (Gravewatch Quartermaster)
| Item | Level | Slot | Stats (VP) | Total | Price |
|---|---|---|---|---|---|
| Mourner's Shroud | 45 | Spine (cloak) | Str 12 (48), HP 350 (105), Armor 2 (30) | 183 | 4000 |
| Gravewatch Signet | 45 | Ring | Stats 6 (60), MP 200 (80), HP 150 (45) | 185 | 4000 |
| Ashen Gauntlets | 50 | Gloves | Str 18 (72), AS 12 % (120) | 192 | 4500 |

Prices follow the Frozen Valley shop (3000 for 140 VP at 35, 3600 for 160 at 40, about 22 gold per VP). They close gaps: cloaks never drop, a caster ring, melee gloves.

### Materials
| Material | Source | Sell price |
|---|---|---|
| Grave Dust (stacks) | every creep of the zone; Abomination x 2; Grif x 5 | 60 |
| Ghoul Claw (stacks) | Plague Ghoul | 0 |
| Ectoplasm (stacks) | Wailing Banshee | 0 |
| Rotted Heartwood | Grif, 100 % x 2 | 0 |
| Black Sap Vial (quest item) | `dw_sap` only, from Ghoul / Abomination while ACTIVE | 0 |

### Creep drops (new system: materials independent, equipment cascade, max 1 item per kill)
| Creep | Grave Dust | Other material | Equipment cascade |
|---|---|---|---|
| Bonewalker (45) | 12 % | none | Bonecarver 1 % → Gravewarden Helm 1 % → Shroudstep Boots 0.5 % |
| Plague Ghoul (47) | 12 % | Ghoul Claw 10 % | Ghoulhide Jerkin 0.75 % → Deadeye Longbow 1 % → Shroudstep Boots 0.5 % |
| Necrotic Acolyte (48) | 14 % | none | Rotwood Staff 1 % → Wailing Censer 1 % → Ossuary Greataxe 0.5 % |
| Wailing Banshee (50) | 14 % | Ectoplasm 10 % | Mourning Cowl 0.75 % → Rotwood Staff 0.5 % → Wailing Censer 0.5 % |
| Plague Abomination (52) | 20 % x 2 | none | Bulwark Tower Shield 1 % → Ossuary Greataxe 1 % → Gravewarden Helm 0.5 % |

### Boss drop (each row independent)
Grif: Rotted Heartwood x 2 100 % · Grave Dust x 5 100 % · Bulwark Girdle 20 % · Mourning Robe 20 % · Ghoulhide Boots 20 % · Heartwood of Grif 10 % · Ring of the Withered Grove 10 % · Rootrender 8 % · Gold Coin 100 % / 100 % / 50 %.

### Recipes (sold by the Gravewatch Quartermaster)
| Recipe | Ingredients | Price |
|---|---|---|
| Bulwark Plate (50) | Rotted Heartwood · Grave Dust x 10 · Steel x 6 | 2200 |
| Mourning Sigil (50) | Ectoplasm x 4 · Grave Dust x 8 · Cloth x 4 | 2200 |
| Ghoulfang Grips (50) | Ghoul Claw x 4 · Grave Dust x 8 · Leather x 5 | 2200 |

`Craft` rows: `{result, needs = {{recipe item, 1}, {material, n}, ...}}`, appended to `RECIPES`; every new item appended to save `ITEM_TYPES`.

### Tooltips
Same color format as the Frozen Valley draft (`|cff00f000Name|r (45th level)`, slot in `|cff77bbff`, `[Stats]` in gold, set line in grey, uniques in orange `|cffff8000` with the effect line). Written when the objects are created.

## 6. Town: Gravewatch

A small undead-frontier outpost on the island's north-west tip, centre (-14 300, -23 700): palisade, a watchtower, braziers, a shrine, two tents. Safe zone radius 900 (no creeps placed within 1 800; NPCs invulnerable, owned by Player 9 like the Frozen Valley NPCs).

### Services
| Service | Unit (new type) | Base | What |
|---|---|---|---|
| Quest giver | Warden Halvar | stock `hcth` Captain | chain + boss quest + skeleton repeatable |
| Quest giver | Sister Maelin | stock `hmpr` Priest | sap + carrion and dust repeatables |
| General shop | Gravewatch Quartermaster | copy of `n018` (Dormat vendor) | 3 shop items, 3 recipe items, the potions/consumables the other town shops sell **(D)** |
| Skill books | Gravewatch Spellbooks Vendor | copy of `n01B` | Tier-2 Book I and II (below) |
| Teleporter | existing type `h021` teleport assistant (animation only) + rect `gg_rct_DeadlyWayTeleport` | none new | dialog 5 (Middlestone, Frozen Valley) |
| Respawn point | rect `gg_rct_GravewatchRespawn` (shrine doodad) | none | heroes who die inside `gg_rct_DeadlyWay` revive here instead of `HeroSpawn1stVillage` (`heroes/respawn.lua`: pick the spawn rect by the zone rect that holds the death spot) |

Tier-2 mentors are **not** here **(D)**: the owner's plan puts the tier-2 change in Frozen Valley at level 40 (Claude Docs "Классы"), and their quests are Frozen Valley quests. Gravewatch can host tier-3 mentors later (Beta).

### Tier-2 skill books ("книги 2 тира, 1 и 2 уровня")
Follows `design/tier2_skills.md` (sibling spec, read at the end of this work): on the transition a tier-2 hero gets its lineage skill and its signature skill; the other new skills are learned with books. **Tier-2 Book I** learns a missing tier-2 skill (level 0 → 1), **Tier-2 Book II** raises a tier-2 skill 1 → 2; books III-V come later (Dunelands 55-65). Tier-1 books never touch tier-2 skills and tier-2 books never touch kept tier-1 skills.

| Book (new item) | Effect | Required hero level (item HP) | Price |
|---|---|---|---|
| Tier-2 Book I | learn a tier-2 skill, 0 → 1 | 45 **(D)** | 2500 **(D)** |
| Tier-2 Book II | tier-2 skill 1 → 2 | 50 **(D)** | 3500 **(D)** |

- Prices continue the tier-1 books (500 / 750 / 1000 / 1250 at 15 / 20 / 25 / 30) at the same rate per level and match the zone's quest gold (1 200-3 000 per quest). `tier2_skills.md` assumes tier-2 skill levels at hero 40 / 45 / 50; if the owner wants Book I usable right at the level 40 transition, its required level drops to 40 and it could also be sold in Frozen Valley.
- `SkillBooks` change (specified in `tier2_skills.md`): each book row gets `skillTier` (1 or 2), candidates are filtered by the skill's tier, a 0 → 1 book is allowed for tier-2 skills, save v2 stores level 0 for an unlearned skill. Both books appended to save `ITEM_TYPES`.

### Unit types to create (object data)
| Type | Base | Role |
|---|---|---|
| Bonewalker, Bone Pile, Risen Bonewalker | `nsog` | creep + 2 helpers |
| Plague Ghoul | `ugho` | creep |
| Necrotic Acolyte | `unec` | creep (+ ability: copy of `ANcl` "Unholy Mending") |
| Wailing Banshee | `uban` | creep |
| Plague Abomination | `uabo` | creep |
| Grif, the Fallen Tree | `ncap` | boss |
| Warden Halvar | `hcth` | quest giver |
| Sister Maelin | `hmpr` | quest giver |
| Gravewatch Quartermaster | copy of `n018` | shop |
| Gravewatch Spellbooks Vendor | copy of `n01B` | book shop |

Items: 7 + 9 + 3 + 3 + 5 materials/quest item + 3 recipe items + 2 books = 32. Set tooltip objects: 3 buffs + 3 auras + 1 spellbook per set = 21 (recipe in `systems/game_systems.md`). Bonus abilities: about 25 new (attack 20/30/35/60/80, attack speed 4-12 %, armor 2/3/6/7, stats, HP/MP).

### What the OWNER places by hand
1. Terraform the island (section 1): cliffs/ramps between the five sub-areas, doodads, the town, the arena circle (radius 1 100, flat, dead trees on the edge), optional ford.
2. Units (Neutral Aggressive): 18 Bonewalker, 15 Plague Ghoul, 9 Necrotic Acolyte, 10 Wailing Banshee, 6 Plague Abomination by the pack table; Grif once at the arena spot.
3. Units (Player 9, invulnerable): Warden Halvar, Sister Maelin, Quartermaster, Spellbooks Vendor, one `h021` teleport assistant.
4. Rects (by name; an agent can also create them with wc3-forge once the spots exist): `TP_deadlyWay` (teleport arrival in town), `DeadlyWayTeleport` (dialog trigger), `DeadlyWay` (whole zone: respawn rule, optional weather), `GravewatchRespawn`, `GrifHome` (128 x 128 on Grif).

## 7. Implementation order and effort

Dependencies first: the Frozen Valley items block (multi-stat sets, new drop system, one-unique-per-hero rule) and the tier-2 professions block must land before the items and books here; `boss_mechanics.md` block B5 (core helpers `fight:lightning`, `fight:onEnd`, `BossFx.circle`, `Boss.pickHeroes`, `Boss.hit`) before Grif.

### A. Without terrain (agents, any time after the dependencies)
1. Object data, one block per session (wc3-forge + `objedit repair`, `diffgit` clean): 10 unit types and the Unholy Mending ability (~3 h); 32 items, ~25 bonus abilities, 21 set tooltip objects (~1 day).
2. `src/world/deadly_way_creeps.lua` with the 5 behaviours, creep respawn slot hand-off, exclusions, bounty bracket 41-60; autotests on a test pad (~1 day).
3. QuestKit extensions (`minLevel`, `visit`, `collect`, `items`) with plain-Lua tests (~3 h); `src/quests/deadly_way.lua` rows (~1 h; givers wait for placement, the rows do not).
4. The two Tier-2 Books as items in the vendor's list (~1 h); the `SkillBooks.skillTier` code is part of the tier-2 block (`tier2_skills.md`).
5. Drop tables and Grif loot as data in the new drop system (~1 h).
6. `src/bosses/grif.lua` and its pure rules with plain-Lua tests (~1 day); the in-game boss tests need Grif placed (B2).

### B. Waits for the owner
1. Terraform the island and the town (owner, roughly two evenings, 6-10 h).
2. Place Grif (can be done first on the flat paint, before terraforming, to unblock the boss tests), the creeps, the NPCs, the rects.
3. Then (agent, ~2 h): giver coordinates in the QuestKit rows, teleport buttons and dialog 5, respawn rect rule, home rect, `Boss.define` init, the full autotest suite, a test build.

Total agent work about 4 days after the dependencies, plus the owner's terrain.

## Open questions for the owner
1. Is the fallen tree **Grif** (the "55 Гриф" in the plan)? Its name in game: "Grif, the Fallen Tree"?
2. Zone **The Deadly Way** on the empty island south of Frozen Valley (x -16 700..-8 400, y -22 800..-29 400)? Alternative: the large Felwood plain east of Poisonous Lands. Teleport only, or also a ford from Balar's side?
3. Town name **Gravewatch**, givers Warden Halvar and Sister Maelin?
4. Tier-2 books "level 1 and 2" = Tier-2 Book I (learn a tier-2 skill, hero level 45, 2500) and Book II (skill 1→2, level 50, 3500), as in `tier2_skills.md`. Levels and prices right, or Book I from level 40?
5. Creeps above level 40 give 0 bounty gold today; add a 41-60 bracket (about 52-60 gold)?
6. Two-hand weapons at 180 % of the item budget; uniques at the budget of level + 5 (250 at 55)?
7. Grif's damage 190 raw DPS instead of the curve's 219, no hard enrage (dropped when built; phase 3 is the soft enrage), Torn Root x1.15 on every snap: fine to start, tune after a play test?
8. Move the "Alpha test completed" message from Balar to Grif when this zone ships?
9. Bone Piles and Risen Bonewalkers give no XP and no loot: OK?
