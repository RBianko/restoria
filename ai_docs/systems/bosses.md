# Bosses

Scope: `src/core/boss.lua` (the `Boss` module: fight state, fight-owned handles, leash, phases, respawn) and `src/bosses/*.lua`.
Boss loot lives in `src/systems/item_drop.lua` (`Trophy`, `IDBSetup`, `IDBInit`) and in
the preplaced-unit item tables in `src/generated/unit_item_tables.lua`.
`Boss.init()` runs from `src/main/trigger_init.lua` where the Vulfern/Bernaoz triggers used to be; Amatista and Noaru still have their legacy `InitTrig_*` calls there.
Design and migration plan: `ai_docs/boss_framework.md` (B1 done: Vulfern, Bernaoz, respawn of the open-world bosses; B2 done: Taro'zulag).

## `Boss` module (`core/boss.lua`)
- `Boss.define{id, type, home, facing, name, respawn, leash, arena, sweep, tempAbilities, keepAddsOnDeath, phases, tuning, onStart, onReset, onDeath, onRespawn}` at file root. Handles do not exist there, so `home` and `arena.rect` are rect global names (`"gg_rct_Rect_020"`) resolved in `Boss.init`; the unit is the one living Neutral Aggressive unit of `type` at init (init fails loudly otherwise).
- States `Boss.IDLE` → `ACTIVE` → (reset) `IDLE`; `IDLE`/`ACTIVE` → `DEAD` → (respawn) `IDLE`. Open-world start: first damage from a user-controlled player's unit (`Damage.onAfter`). Arena start: a user hero enters `arena.rect`; arena reset: leave or hero death leaves no living user hero inside (`Boss.countHeroes`). Leash (`{radius, after}`): checked every `Boss.LEASH_TICK` (1 s) around the boss; no user hero (pets excluded) within `radius` for `after` seconds → reset.
- Each start creates a `fight` with `gen = def.gen` (incremented per start). `fight:spawn/track/dummy/effect/after/every/run(fn(wait))/alive()`; timers only fire while `fight:alive()`, `wait` of an ended fight never returns.
- Reset/death: destroy fight timers, `RemoveUnit` tracked units, destroy tracked effects, remove `sweep` types (in the arena rect, or within the leash radius of home), then the hook. With `keepAddsOnDeath = true` a death keeps the tracked units and skips the sweep; `Boss.respawn` removes the ones still there. `RemoveUnit` shows only from the next frame (same-frame enumeration still finds the unit). Reset also moves the boss home, `stop`, vulnerable, removes buffs and `tempAbilities`, refills life and mana silently.
- Phases `{id, atLife = fraction | atHP = hp, run = fn(fight)}`: once per fight, from `Damage.onAfter` with `life - amount`; every threshold one hit crosses runs in table order on a 0 s fight timer; lethal hits fire none. `Boss.check(id)` after scripted life changes.
- Death (one `Events.onUnit(DEATH)` handler) starts the `respawn` timer; `Boss.respawn(id)` (also used by tests) creates the unit at home, rebinds `def.unit`, prints "BOSS Respawned: <name> !", calls `onRespawn(def, unit)`.
- `Boss.get(id)`, `Boss.unit(id)`, `Boss.reset(id)`, `Boss.onEvent(fn)` (`{id, gen, what = "start"|"phase:<id>"|"reset"|"death"|"respawn", t}`), `Boss.countHeroes(rect, ignored)`, `Boss.countHeroesInRange(x, y, radius, ignored)`.

Naming trap: the "Sovuh" triggers drive the boss **Noaru** (`n008`). `n006` "Sowuh" is an
ordinary creep/add, not the boss.

## Quick reference

| Boss (file) | Rawcode / name (wts) | Unit handle | Home | Type |
|---|---|---|---|---|
| Vulfern (`vulfern.lua`) | `n004` "Wolfern, Predator" | not a global (units.lua:553, at -2112,-13780) | open world, respawn rect `gg_rct_Rect_020` | open-world, respawns |
| Bernaoz (`bernaoz.lua`) | `n00G` "Bernaoz, Ancient Beast" | not a global (units.lua:605, at -9802,-9048) | open world, `gg_rct_Rect_039` | open-world, respawns |
| Taro'zulag (`taro_zulag.lua`) | `n00N` "Taro'zulag, The Forest Hunter" | `gg_unit_n00N_0152` (units.lua:611) | open world, `gg_rct_Rect_040`, next to gate rect `gg_rct_5lvlinst_enter` | open-world, respawns |
| Amatista (`amatista.lua`) | `n00E` "Amatista, Black Queen" (Spider model) | `gg_unit_n00E_0787` (units.lua:906) | instance `gg_rct_AmatistaArea` | instance, one kill per game |
| Noaru (`sovuh.lua`) | `n008` "Noaru, Arcane Singer" | `gg_unit_n008_0180` (units.lua:639) | instance `gg_rct_SovuhArea` | instance, one kill per game |
| Ovo (`ovo.lua`) | `n00I` "Ovo" | `gg_unit_n00I_0434` (units.lua:778, stored at -29447,29309) | summoned to `gg_rct________________053` by rune puzzle | puzzle-summon, no fight script |

All boss units are owned by `Player(PLAYER_NEUTRAL_AGGRESSIVE)`.
Shared globals: `udg_BossPPL[i]` (heroes inside the instance) and `udg_BossPhase[i]`; index **1 = Amatista, 2 = Noaru**.
Phase codes: `0` idle/reset, `1` fighting, `2` Amatista egg run, `4` dead.

## Common boss pattern (instance bosses: Amatista, Noaru)

Follow this when adding a new instance boss (index `i`, area rect `XArea`):

1. **Portal** `XInstEnter` / `SovuhEnter`: hero (not pet `U002` "Pet") enters an entry rect -> `SetUnitPositionLoc` into the
   instance + `PanCameraToTimedLocForPlayer`. Then `udg_BossPPL[i] += 1`; when it becomes 1, heal boss to max and
   `ConditionalTriggerExecute(XBegin)`.
   - Amatista does both in one trigger (overworld `gg_rct_AmatistaEnter` -> `gg_rct_AmatistaEntrase`, which is inside `AmatistaArea`).
   - Noaru splits it: `SovuhInstEnter` (overworld `gg_rct_SovuhEnter` -> `gg_rct_SovuhIn`, outside the arena, no counting),
     then `SovuhEnter` (rect `gg_rct_Sovuh1` -> `gg_rct________________097`, counts). Exit portal `SovuhInstLeave`
     (`gg_rct_SovuhLeave` -> `gg_rct_HeroSpawn1stVillage`).
   - The overworld portals sit next to Circle of Power units `gg_unit_ncp3_0437` (Amatista, -640,-15168) and
     `gg_unit_ncp3_0325` (Noaru, -6592,-13504), colored green at start (`world/environment.lua:101-102`, `DundeonCircles`), red on boss death.
2. **Begin** (no event, condition `udg_BossPhase[i] == 0`): set phase 1, debug text, `patrol` order, enable skill loops.
3. **EVADE** (no event, executed): `udg_BossPPL[i] -= 1`; if 0 -> full reset: disable loops, teleport boss home,
   heal (and mana), phase 0, kill/null temp units and effects, `UnitRemoveBuffsBJ`, `SetUnitInvulnerable(false)`,
   remove all adds of listed types in `XArea`.
4. **onLeave**: user-controlled (`MAP_CONTROL_USER`) non-pet hero leaves `XArea` -> run EVADE.
5. **onDied**: user hero dies inside `XArea` -> run EVADE (recount; resets when no living user hero is left).
6. **Dead**: disable portal trigger(s) and loops, phase 4, kill adds in `XArea`, circle of power red. No respawn exists for these bosses.
7. Add HP scales with players: `SetUnitLifeBJ(add, base + BossPPL[i] * 200)`.

Open-world bosses (Vulfern, Bernaoz, Taro'zulag) are `Boss.define` entries: a fight starts on player damage, they reset home at full HP when no hero is within 1500 for 10 s, then the generic death loot + 240 s respawn.

## Vulfern (`n004`) - `src/bosses/vulfern.lua`

`Boss.define` id `vulfern`: home `Rect_020` facing 90, respawn 240 s, leash 1500 / 10 s.

| Handler | Event | Effect |
|---|---|---|
| `Spells.register("A02S")` | the boss itself casts `A02S` "Big wolf" (Feral Spirit based, wts:11795: summons spirit wolves, L2 crit, L3 invis) | sets its `A02S` level to random 1-3, orders `852164` (`ORDER_roar`, `libs/order_ids.lua:251`) |
| `Events.onUnit(ATTACKED)` | the boss itself is attacked | orders the boss `berserk`, then to attack a random living enemy unit of a user-controlled player within 512 of itself (no order if none) |

Net effect: every time Vulfern is attacked it tries berserk and switches to a random player unit in 512 range. Other `n004` units and other `A02S` casters are ignored.
Loot: `Trophy` drops `I02L` "The Wolfern Trophy" if `udg_Quest_Part[udg_Quest_Index[3]] == 0` (item_drop.lua:10);
I02L is accepted instead of Quest 3 completion by Quest 4 (`quests/q04_06_beorn.lua:5,101`).
Quest 3 kill target is `n004` (`quests/setup.lua`, `Type_Creeps`).
IDB table 1: I02A Heart of Wulfern 15%, I00K 55%, I02U 45%, I020 35%, I00Y 2%, I01H 85%, I01F 85%, I01J 35%.
Preplaced-only table `Unit000025_DropItems`: I029 Gold Coin 70%, I029 50%, I001 "Book Of Profession: Berserk" 100%.

## Bernaoz (`n00G`) - `src/bosses/bernaoz.lua`

`Boss.define` id `bernaoz`: home `Rect_039` facing 45, respawn 240 s, leash 1500 / 10 s, `tempAbilities = {"A03Q"}` (a reset removes the aura).

| Handler | Event | Effect |
|---|---|---|
| `Events.onUnit(ATTACKED)` | the boss itself is attacked | orders it `berserk` (its `A03P` "Berserk", verified by `bernaoz_aura_lasts_9s`) |
| `Spells.register("A03P")` | the boss itself casts `A03P` | adds `A03Q` Vampiric Aura for 9 s (a recast extends it); other casters get nothing |

Loot: `Trophy` drops `I02K` "The Bernaoz Trophy" if `Quest_Part[Quest_Index[6]] == 0`; I02K substitutes Quest 6 completion for Quest 7 Amatista (`quests/q07_amatista.lua:5,106`).
IDB table 2: I012 Paw of Bernaos 25%, I00B 45%, I00L 45%, I01M 65%, I020 65%, I00S 50%, I004 50%, I00W 50%, I01J 85%, I01K 35%.
Preplaced-only `Unit000166_DropItems`: I029 100%, then three I029 50% rolls.

## Taro'zulag (`n00N`, `gg_unit_n00N_0152`) - `src/bosses/taro_zulag.lua`

Preplaced at (2755,-6603) with `bloodluston` order (units.lua:612). `Boss.define` id `taro`: home `Rect_040` facing 290, respawn 240 s, leash 1500 / 10 s, `keepAddsOnDeath`. `gg_unit_n00N_0152` is only the preplaced unit; code uses `Boss.unit("taro")`.

| Phase | Threshold | Floating text (5 s, fade 4 s) |
|---|---|---|
| `adds1` | life < 90 % of max (2263 of 2515; was 2900, unreachable) | "Ахахахах!! Давайте поиграем!!! УБИТЬ ИХ!" |
| `adds2` | life < 1750 | "Вы все еще здесь?! В АТАКУ!" |
| `adds3` | life < 850 | "А теперь, решающий бой! УНИЧТОЖИТЬ!" |

Each phase spawns 1 `n010` Troll Berserk + 1 `n00Z` Troll shaman (`fight:spawn`) at the center of `gg_rct________________113`, both ordered `851990` (patrol) to the boss position: 3 waves = 6 adds per fight. Phases fire once per fight in order (one hit crossing several fires them all); a reset or respawn re-arms them.
Reset (leash): boss home at full HP, adds removed. Death (`onDeath`): "Этого не может быть!..", `EnableTrigger(gg_trg_OpenGates)`, adds stay alive as in the legacy trigger until the boss respawns, which removes them.
Quest link: `OpenGates` (`quests/events.lua:36-55`, disabled at init): hero entering `gg_rct_5lvlinst_enter` carrying `I019` "The key to the East Gate" opens gate `gg_dest_B004_12312`. I019 drops 100% from the preplaced Taro (`Unit000155_DropItems`, item set 5; sets 0-4 are I029 Gold Coin 50/75/50/50/25%) and 100% from every respawned Taro (`onDeath`, units marked in `onRespawn`; the gold sets stay preplaced-only).
IDB table 3: I01M 35%, I01N 35%, I02C Forest Hunter's Axe 30%, I01P 40%, I01J 75%, I01I 75%, I00U 50%, I00V 50%, I003 50%, I020 47%.

## Amatista (`n00E`, `gg_unit_n00E_0787`) - `src/bosses/amatista.lua`

Instance: `gg_rct_AmatistaArea` (21568..24384, 992..3136). Home/reset point `gg_rct________________064`. Entry teleport target `gg_rct_AmatistaEntrase`. No exit trigger exists in code (how heroes leave is unverified).

Fight flow (`udg_BossPhase[1]`):
1. `AmatistaInstEnter` -> first hero: full heal, `AmatistaBegin` -> phase 1, new fight number (`amatistaFight`), `Amatista_egg_runTimer`, patrol to `AmatistaEntrase`.
2. `Amatista_egg_runTimer` (cond phase 1): wait random 10-15 s, give up if the fight number changed (reset and re-entry during the wait) or phase is not 1, then `Amatista_StartEggRun`: phase 2, pick one of `gg_rct_Amatista_spawnEgg1..4`
   into `udg_AmatistaGoTo`, add `A040` Wind Walk + order `windwalk`, enable `goToLoop` (every 1 s re-issue `move` to GoTo) and `cameToEggSpawn`.
3. `Amatista_egg_cameToEggSpawn` (231-259): boss enters the chosen rect -> remove A040 + buffs, hold, "spell" anim,
   0.15 s, `Amatista_egg_create`, 0.15 s, enable `goToCenter`, move to `gg_rct_Amatista_center`.
4. `Amatista_egg_create` (261-281): `e002` Cocoon at GoTo with HP `350 + BossPPL[1]*200`, web effect (`udg_AmatistaEffect[2]`),
   enables `egg_died`, runs `egg_spawnSpiders`.
5. `Amatista_egg_spawnSpiders` (283-311): wait 9-13 s, then while egg alive and phase >= 1: `n014` Spider, 1 s, `n015` Poisonous spider, 1 s, `n014`, 1 s, `n015`, then kills the egg itself.
6. `Amatista_egg_died` (313-335): phase back to 1, destroy web effect, clear egg/GoTo, boss attacks the killer, restart `egg_runTimer` (loop).
7. `Amatista_goToCenter`: boss enters center -> remove buff `B01A`, build `udg_AmatistaShakleGroup` = enemies in area, ensnare a random one (nothing if the arena has no enemy).
8. `AmatistaShakle`: boss casts `A03Z` Ensnare -> `Amatista_EnsnareMore`: up to 3 more random units from the group (indices 2..4), one dummy `h01T` "Dummu" with `A03Z` per unit that exists.

Passive mechanics:
- Life steal mark `Amatista_LS_chance` (148-167): each attack by `n00E` on a non-marked unit, 10% -> mark target (Parasite overhead effect `udg_AmatistaEffect[1]`) for 10 s, then `Amatista_LS_ended`.
  `Amatista_LS_effect` (130-146): every attack (ATTACKED event, i.e. attack start) by `n00E` on the marked unit heals boss +150 (`Heal.apply`, shows `+150`).
- `AmatistaPoison` (391-422): every 9 s while `BossPPL[1] >= 1`: dummy `h01T` at a random enemy in the area, `A042` Immolation for 5 s, then removed.

Death `AmatistaDead` (107-128, unit event on the handle): disables `AmatistaInstEnter` and `AmatistaPoison`, kills egg, phase 4, circle `ncp3_0437` red, kills `n014`/`n015` in area.
EVADE (23-54) resets as in the common pattern, also disables `egg_goToLoop`/`egg_cameToEggSpawn`, kills egg, removes spiders.
Loot: `Trophy` drops `I02J` "The Amatista Trophy" if `Quest_Part[Quest_Index[7]] == 0`; I02J substitutes Quest 7 for Quest 9 Noaru (`quests/q09_noaru.lua:3,113`). Quest 7 kill target `n00E`.
IDB table 4: I02G 35%, I02H 35%, I020 45%, I025 25%, I02Q 25%, I022 25%, I02P Sting of Amatistsa 20%, I02I 35%, I020 25% (duplicate), I02R 25%.

## Noaru (`n008`, `gg_unit_n008_0180`) - `src/bosses/sovuh.lua`

Instance: `gg_rct_SovuhArea` (19616..21120, -448..1216). Home `gg_rct_SovuhResp`. Carries `I013` Amulet of Noaru and `I007` Cloak of Noaru in inventory (units.lua:640-641).
Arena points: `_091.._095` (5 corners), `_096` (center), `_097` (arrival/patrol).

| Trigger | Timing | Effect |
|---|---|---|
| `SovuhBegin` (124-141) | first hero via `SovuhEnter` | phase 1, patrol to `_097`, enable TPLoop + SovaLoop |
| `SovuhSkillsTPLoop` -> `SovuhSkillsTP` (172-233) | every 22 s, cond phase == 1 | boss hidden in `_110` (pet storage rect, -29056,27840), 0.5 s, `n00X` "Sphere of the Spirit" at old spot, 1 s, reappear at random `_091.._095` |
| `SovuhSkillsSovaLoop` (235-255) | every 35 s, phase >= 1 | `n00L` "The Spirit Bird" at random point in `_096`, HP `400 + BossPPL[2]*200`, moves `_091` |
| `SovuhSkillsSova1..5` (257-336) | bird enters `_091.._095` | route `_091->_092->_093->_094->_095->_096`; Sova1 enables `SovaEnd` |
| `SovuhSkillsSovaEnd` -> `SovaCreate` (338-381) | bird reaches `_096` | bird removed, boss **+500 HP** (`Heal.apply`, shows `+500`), spawns 50/50 `n00W` Guardian of Noaru or `n00Y` Wizard Noaru at `_096` |
| `SovuhSkillsSovaKill` (383-400) | bird killed | boss **-150 HP**, disable SovaEnd |
| `SovuhSkillsUltimate` (402-465) | boss life < 1000 (once; re-enabled by EVADE) | disable TP loop, boss to `_096`, dummy casts Banish (`AHbn`, order 852486) on boss, boss invulnerable + `A02T` Starfall, then 5 adds 5 s apart at `_091.._095`: solo (`udg_PlayerNumber == 1`) n006,n003,n006,n00W,n00Y; group n003,n006,n003,n00Y,n00W |
| `SovuhSkillsUltimate1` (467-490) | 5 deaths of `n00Y/n00W/n006/n003` | invulnerability off, remove buffs + A02T, `stop`, re-enable TP loop |
| `SovuhBomb` (492-507) | `n00X` dies | WispExplode effect only (damage, if any, is object data - unverified) |

Death `SovuhDead` (143-170): disables SovaLoop, `SovuhEnter`, `SovuhInstEnter`, TPLoop; phase 4; kills bird; circle `ncp3_0325` red; kills adds (`n006,n003,n00W,n00Y,n00X`) in area.
Quest 9 Noaru prt 3 sets kill target `n008` (`quests/q09_noaru.lua:215`). IDB table 5: I027, I02M, I01E, I01Q, I024, I02O, I026, I028, I007 at 25%, I013 at 20%.

## Ovo (`n00I`, `gg_unit_n00I_0434`) - `src/bosses/ovo.lua`

Rune puzzle near the Noaru instance: 7 rune rects `_046` earth, `_047` arcane, `_048` fire, `_049` life, `_050` dark, `_051` water, `_052` wind (comments in code).
`ovo7run1..7`: hero enters rune -> if `udg_Sovuh7runCount <= 3`: count+1, `udg_Sovuh7run[n] = 1`, `udg_Rune7owner[n] = hero`, effect, rune trigger disables itself; else `ovo7runSkills`.
So 4 runes light, touching a 5th distinct rune runs `ovo7runSkills` (208-225): disable all runes, Mark of Chaos effect at `_053`, 0.1 s, teleport Ovo from its storage corner to `_053`.
`OvoSkills` (227-234) is empty; `EnterOvo` (1-17, `gg_rct_Sovuh2` -> `_114` if Noaru dead) is disabled at init and never enabled. No Ovo loot/IDB entry.

## Loot and respawn (shared)

- `IDBInit` (item_drop.lua:144-217, any death): for boss types `udg_IDB_Boss[1..5]` prints separators (TRIGSTR_3842/3888/3889 = dashed line, TRIGSTR_3764 = "Your reward:"), "Congratulations! You killed: <name>", then rolls each of up to 10 items independently (`GetRandomInt(1,100) <= chance`) at the death point and prints each item name.
- `Unit0000xx_DropItems` tables are attached only to the preplaced Vulfern/Bernaoz/Taro units and destroy themselves after the first death.
- Respawn (`Boss` module): Vulfern, Bernaoz and Taro'zulag respawn 240 s after death at `Rect_020` (facing 90) / `Rect_039` (45) / `Rect_040` (290) with "BOSS Respawned: <name> !". Taro's `onRespawn` marks the new unit for the I019 drop. Amatista and Noaru have no respawn yet (B3/B4). `udg_RB_Resp_Timer` is still declared and filled by the generated `InitGlobals` but unused.

## Suspicious code

High impact
1. ~~**Boss respawn never fires.**~~ Fixed: the death listener restarts the watched timers (no timer leak).
2. ~~**Bernaoz vampiric aura is removed instantly and the shared timer is destroyed.**~~ Fixed: A03Q stays 9 s (a recast extends it), own timer per cast, and only Bernaoz gets it (B1).
3. ~~**Hero death never triggers EVADE.**~~ Fixed: enter, leave and death recount living user heroes in the arena (`Boss.countHeroes`).
4. ~~**EVADE re-arms Amatista's egg loop.**~~ Fixed: the egg is cleared before it is killed, so `egg_died` does not fire on reset or boss death.
5. ~~**Noaru EVADE damages the reset boss.**~~ Fixed: the bird is cleared before it is killed and `SovaKill` ignores phases 0 and 4.
6. ~~**Noaru ultimate counts deaths map-wide.**~~ Fixed: only adds that die inside `SovuhArea` count.
7. **Respawned bosses lose behavior.** Taro's phases are re-armed per fight (B2). ~~A respawned Taro'zulag drops no gate key~~ (fixed: its `onDeath` drops I019 for respawned units). The gold tables still exist only on the preplaced units (`generated/units.lua:557-560,606-609,613-616`).

Race conditions / multi-player
8. Sleeps re-check the phase after EVADE/death (fixed for runTimer, TP and the ultimate waves). ~~A second `AmatistaBegin` while a runTimer from the previous fight is still sleeping gives two parallel egg cycles~~ (fixed: the runTimer checks the fight number after its wait).
9. ~~`BossPPL` counter can go negative or drift~~ Fixed by the recount.
10. Noaru birds: `SovaLoop` spawns a new bird every 35 s even if the previous one is alive, overwriting `udg_SovuhSova`; `Sova1..5` order `udg_SovuhSova`, not the entering bird, so an old bird redirects the new one and is itself left without orders.
11. ~~After a boss dies, `onLeave` still runs EVADE~~ Fixed: `*_OnHeroGone` returns in phase 4.

Leaks (locations / groups / effects / units)
12. ~~Location leaks from `GetRectCenter`/`GetUnitLoc`~~ Fixed in block 10 for Vulfern (group + location on every attack), Taro'zulag adds, Amatista (portal, orders, egg position, poison) and Noaru (portals, TP, birds, ultimate, bomb): coordinates only. Ovo (`ovo.lua`) still uses locations (runes fire at most 8 times per game).
13. ~~Groups~~ Fixed in block 10: EVADE/Dead enumerate into a local group and destroy it; `udg_AmatistaShakleGroup` (created once in `InitGlobals`) is refilled on every center visit instead of replaced.
14. ~~Effects never destroyed~~ Fixed in block 10: spider blood, Avatar/Purge/add effects in `SovaCreate`, ThunderClap, poison bottle/slow effects (locals now). The Amatista web effect is also destroyed on reset (it stayed in the arena before). Open: `ovo.lua:217` Mark of Chaos.
15. ~~Ensnare dummies `h01T` are never removed~~ (block 10: 5 s timed life). Open: the Banish dummy is removed in the same frame it is ordered, so the Banish cast likely never happens (`sovuh.lua` ultimate, unverified; kept as is because a working Banish would change the fight).
16. ~~Effects destroyed twice~~ Fixed: effect globals are cleared after `DestroyEffect`.

Dead code / debug leftovers
17. ~~Debug messages shown to every player~~ Removed.
18. `EnterOvo` is never enabled (`ovo.lua:13`), and its target `_114` equals the `SovuhLeave` rect, which would bounce the hero to the village. `OvoSkills` is empty (`ovo.lua:228`). `udg_Sovuh7run[]`, `udg_Rune7owner[]` (ovo.lua) and `udg_RandomNumber` in the ultimate are written but never read (the ultimate's `GetRandomInt` is kept so the random sequence does not change). `Sovuh7runCount` and the runes never reset.
19. ~~Missing nil guards: nil Ensnare targets with fewer than 4 enemies (`goToCenter`, `AmatistaShakle`)~~ (fixed: only existing enemies are ensnared). ~~Poison spawns its dummy at (0, 0) with no enemy in the area~~ (block 10: skipped). ~~`Vulfern1` can pick itself or neutral units~~ (fixed: living enemy units of user players only).
20. Amatista IDB table lists `I020` twice (item_drop.lua:98,110).
