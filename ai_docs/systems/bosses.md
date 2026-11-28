# Bosses

Scope: `src/bosses/*.lua` plus the boss respawn triggers at the end of
`src/systems/creep_respawn.lua` (`Resb RB Lisener`, `Resp Wolfern/Bernaoz/Tarozulag`).
Boss loot lives in `src/systems/item_drop.lua` (`Trophy`, `IDBSetup`, `IDBInit`) and in
the preplaced-unit item tables in `src/generated/unit_item_tables.lua`.
Build order: `bosses/*.lua` are entries 73-78 of `src/build_order.txt`, `systems/creep_respawn.lua` is 88.
All InitTrig calls are in `src/main/trigger_init.lua:107-165` (bosses) and `:203-206` (respawn).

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
5. **onDied**: user hero dies inside `XArea` -> run EVADE. **Disabled at init in both bosses and never enabled** (see Suspicious).
6. **Dead**: disable portal trigger(s) and loops, phase 4, kill adds in `XArea`, circle of power red. No respawn exists for these bosses.
7. Add HP scales with players: `SetUnitLifeBJ(add, base + BossPPL[i] * 200)`.

Open-world bosses (Vulfern, Bernaoz, Taro'zulag) have no instance/evade logic: just on-attack / HP-threshold
reactions, then the generic death loot + 240 s respawn timer.

## Vulfern (`n004`) - `src/bosses/vulfern.lua`

| Trigger | Event | Effect |
|---|---|---|
| `Vulfern` (1-16) | any unit casts `A02S` "Big wolf" (Feral Spirit based, wts:11795: summons spirit wolves, L2 crit, L3 invis) | sets caster's `A02S` level to random 1-3, orders `852164` (`ORDER_roar`, `libs/order_ids.lua:251`) |
| `Vulfern1` (18-33) | any unit attacked, attacked type `n004` | orders the boss `berserk`, then orders the boss (`GetTriggerUnit()` = attacked unit) to attack a random unit within 512 of itself (no filter) |

Net effect: every time Vulfern is attacked it tries berserk and switches to a random target in 512 range.
Loot: `Trophy` drops `I02L` "The Wolfern Trophy" if `udg_Quest_Part[udg_Quest_Index[3]] == 0` (item_drop.lua:10);
I02L is accepted instead of Quest 3 completion by Quest 4 (`quests/q04_06_beorn.lua:5,101`).
Quest 3 kill target is `n004` (`quests/setup.lua`, `Type_Creeps`).
IDB table 1: I02A Heart of Wulfern 15%, I00K 55%, I02U 45%, I020 35%, I00Y 2%, I01H 85%, I01F 85%, I01J 35%.
Preplaced-only table `Unit000025_DropItems`: I029 Gold Coin 70%, I029 50%, I001 "Book Of Profession: Berserk" 100%.

## Bernaoz (`n00G`) - `src/bosses/bernaoz.lua`

| Trigger | Event | Effect |
|---|---|---|
| `Bernaoz` (1-15) | any unit attacked, attacked type `n00G` | orders boss `berserk` (ability `A03P` "Berserk" presumably on the boss - unverified) |
| `Bernaoz2` (17-42) | any unit casts `A03P` | intended: add `A03Q` Vampiric Aura to caster for 9 s via `udg_TimerGlobal[1]`; actually removed immediately (see Suspicious) |

Loot: `Trophy` drops `I02K` "The Bernaoz Trophy" if `Quest_Part[Quest_Index[6]] == 0`; I02K substitutes Quest 6 completion for Quest 7 Amatista (`quests/q07_amatista.lua:5,106`).
IDB table 2: I012 Paw of Bernaos 25%, I00B 45%, I00L 45%, I01M 65%, I020 65%, I00S 50%, I004 50%, I00W 50%, I01J 85%, I01K 35%.
Preplaced-only `Unit000166_DropItems`: I029 100%, then three I029 50% rolls.

## Taro'zulag (`n00N`, `gg_unit_n00N_0152`) - `src/bosses/taro_zulag.lua`

Preplaced at (2755,-6603) with `bloodluston` order (units.lua:612). Phases are HP-threshold unit events on the preplaced handle; each fires once and disables itself:

| Trigger | Threshold | Floating text (5 s, fade 4 s) | Then |
|---|---|---|---|
| `TaroZulagStart` (1-17) | life < 90 % of max (2263 of 2515; was 2900, unreachable) | "Ахахахах!! Давайте поиграем!!! УБИТЬ ИХ!" | `TaroAddsGo` |
| `TaroZulagStart1` (19-35) | life < 1750 | "Вы все еще здесь?! В АТАКУ!" | `TaroAddsGo` |
| `TaroZulagStart2` (37-53) | life < 850 | "А теперь, решающий бой! УНИЧТОЖИТЬ!" | `TaroAddsGo` |
| `TaroZulagDead` (55-75) | any `n00N` dies | "Этого не может быть!.." | `EnableTrigger(gg_trg_OpenGates)` |

`TaroAddsGo` (77-88): spawns 1 `n010` Troll Berserk + 1 `n00Z` Troll shaman at center of `gg_rct________________113`, both ordered `851990` (patrol) to the boss position. Total 3 waves = 6 adds.
Quest link: `OpenGates` (`quests/events.lua:36-55`, disabled at init): hero entering `gg_rct_5lvlinst_enter` carrying `I019` "The key to the East Gate" opens gate `gg_dest_B004_12312`. I019 drops 100% only from the preplaced Taro (`Unit000155_DropItems`, item set 5; sets 0-4 are I029 Gold Coin 50/75/50/50/25%).
IDB table 3: I01M 35%, I01N 35%, I02C Forest Hunter's Axe 30%, I01P 40%, I01J 75%, I01I 75%, I00U 50%, I00V 50%, I003 50%, I020 47%.

## Amatista (`n00E`, `gg_unit_n00E_0787`) - `src/bosses/amatista.lua`

Instance: `gg_rct_AmatistaArea` (21568..24384, 992..3136). Home/reset point `gg_rct________________064`. Entry teleport target `gg_rct_AmatistaEntrase`. No exit trigger exists in code (how heroes leave is unverified).

Fight flow (`udg_BossPhase[1]`):
1. `AmatistaInstEnter` -> first hero: full heal, `AmatistaBegin` -> phase 1, `Amatista_egg_runTimer`, patrol to `AmatistaEntrase`.
2. `Amatista_egg_runTimer` (181-212, cond phase 1): wait random 10-15 s, phase 2, pick one of `gg_rct_Amatista_spawnEgg1..4`
   into `udg_AmatistaGoTo`, add `A040` Wind Walk + order `windwalk`, enable `goToLoop` (every 1 s re-issue `move` to GoTo) and `cameToEggSpawn`.
3. `Amatista_egg_cameToEggSpawn` (231-259): boss enters the chosen rect -> remove A040 + buffs, hold, "spell" anim,
   0.15 s, `Amatista_egg_create`, 0.15 s, enable `goToCenter`, move to `gg_rct_Amatista_center`.
4. `Amatista_egg_create` (261-281): `e002` Cocoon at GoTo with HP `350 + BossPPL[1]*200`, web effect (`udg_AmatistaEffect[2]`),
   enables `egg_died`, runs `egg_spawnSpiders`.
5. `Amatista_egg_spawnSpiders` (283-311): wait 9-13 s, then while egg alive and phase >= 1: `n014` Spider, 1 s, `n015` Poisonous spider, 1 s, `n014`, 1 s, `n015`, then kills the egg itself.
6. `Amatista_egg_died` (313-335): phase back to 1, destroy web effect, clear egg/GoTo, boss attacks the killer, restart `egg_runTimer` (loop).
7. `Amatista_goToCenter` (337-361): boss enters center -> remove buff `B01A`, build `udg_AmatistaShakleGroup` = enemies in area, ensnare a random one.
8. `AmatistaShakle` (363-389): boss casts `A03Z` Ensnare -> 3 dummies `h01T` "Dummu" with `A03Z` ensnare 3 more random units from the group (indices 2..4).

Passive mechanics:
- Life steal mark `Amatista_LS_chance` (148-167): each attack by `n00E` on a non-marked unit, 10% -> mark target (Parasite overhead effect `udg_AmatistaEffect[1]`) for 10 s, then `Amatista_LS_ended`.
  `Amatista_LS_effect` (130-146): every attack (ATTACKED event, i.e. attack start) by `n00E` on the marked unit heals boss +150.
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
| `SovuhSkillsSovaEnd` -> `SovaCreate` (338-381) | bird reaches `_096` | bird removed, boss **+500 HP**, spawns 50/50 `n00W` Guardian of Noaru or `n00Y` Wizard Noaru at `_096` |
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
- Respawn (creep_respawn.lua:181-237): `Resb RB Lisener` on death of `IDB_Boss[1..3]` starts a new 240 s timer into `udg_RB_Resp_Timer[i]`; `Resp Wolfern/Bernaoz/Tarozulag` are meant to fire on that timer, print "BOSS Respawned: <name> !" and create the boss at `Rect_020` (facing 90) / `Rect_039` (45) / `Rect_040` (290). Amatista and Noaru have no respawn. See Suspicious #1: this never fires.

## Suspicious code (not fixed)

High impact
1. **Boss respawn never fires.** `creep_respawn.lua:211,223,235` register `TriggerRegisterTimerExpireEvent` on the timer that `InitGlobals` created (`generated/init_globals.lua:711`); the listener (`creep_respawn.lua:184,188,192`) starts a *new* `CreateTimer()` and stores it in the variable, which the triggers do not watch. Same bug in original JASS (`source/triggers/Resb_RB_Lisener.j`). Each kill also leaks a timer.
2. **Bernaoz vampiric aura is removed instantly and the shared timer is destroyed.** `bernaoz.lua:28-34`: right after `StartTimerBJ` the elapsed time is 0.0, so the wait loop exits on the first check, `A03Q` is removed in the same frame, then `DestroyTimer(udg_TimerGlobal[1])` kills the global; later casts start a destroyed timer. Also triggers on any caster of `A03P`, not only Bernaoz (`:19`).
3. **Hero death never triggers EVADE.** `amatista.lua:83` and `sovuh.lua:118` disable `onDied` at init and nothing enables it. `BossPPL` only drops on leaving the area; whether reviving a dead hero elsewhere fires the leave event is unverified. If it does not, the counter stays > 0 and the boss never resets.
4. **EVADE re-arms Amatista's egg loop.** `amatista.lua:39-40`: EVADE sets phase 0 and then `KillUnit(udg_AmatistaEgg)`; the death fires `Amatista_egg_died` (enabled while an egg exists), which sets phase 1 and restarts `egg_runTimer` (`:319,326`), so the boss walks off and lays a new egg in an empty arena. The same happens in `AmatistaDead` (`:117`), leaving phase 2 instead of 4 after the sleep.
5. **Noaru EVADE damages the reset boss.** `sovuh.lua:68` heals to max, then `:77 KillUnit(udg_SovuhSova)` fires `SovuhSkillsSovaKill` -> boss -150 HP (`:389`).
6. **Noaru ultimate counts deaths map-wide.** `sovuh.lua:469` counts any `n003` Wild Owl / `n006` Sowuh death, and these are common overworld creeps (`generated/units.lua:582-638`). Other players farming them, or killing SovaCreate's `n00W/n00Y`, end the invulnerable phase early.
7. **Respawned bosses lose behavior.** Taro's HP-phase triggers are bound to `gg_unit_n00N_0152` and disabled after firing (`taro_zulag.lua:15,33,51`); the I019 gate key and gold tables exist only on the preplaced units (`generated/units.lua:557-560,606-609,613-616`). This only matters once #1 is fixed.

Race conditions / multi-player
8. Sleeps without re-checking phase after EVADE/death: `amatista.lua:187-205` (runTimer), `sovuh.lua:194-226` (TP teleports boss after reset), `sovuh.lua:421-452` (ultimate resumes spawning if a new party enters within 25 s, since phase is back to 1). A second `AmatistaBegin` during a pending runTimer gives two parallel egg cycles.
9. `BossPPL` counter can go negative or drift: enter has no `MAP_CONTROL_USER` check but leave does (`amatista.lua:3` vs `:58`, `sovuh.lua:37` vs `:93`); a user hero leaving the area without entering via the portal decrements anyway. At -1 the next entrant makes it 0 and `Begin` never runs.
10. Noaru birds: `SovaLoop` spawns a new bird every 35 s even if the previous one is alive, overwriting `udg_SovuhSova` (`sovuh.lua:242`); `Sova1..5` order `udg_SovuhSova`, not the entering bird (`:263,280,296,312,328`), so an old bird redirects the new one and is itself left without orders.
11. After a boss dies, `onLeave` still runs EVADE (`AmatistaInst_onLeave`/`Sovuh_onLeave` never disabled): phase goes 4 -> 0 and `SovuhSkillsUltimate` is re-enabled for a dead unit (`sovuh.lua:71,76`).

Leaks (locations / groups / effects / units)
12. Location leaks from `GetRectCenter`/`GetUnitLoc` in almost every action, e.g. `vulfern.lua:25` (also leaks a group) on **every attack** against Vulfern, `taro_zulag.lua:79-82`, `amatista.lua:233` (every rect entry), `amatista.lua:401-407`, `sovuh.lua:190` (`udg_SovuhPoint` never removed), `amatista.lua:322` (`GetUnitLoc(nil)` overwrites the previous loc).
13. Groups: `udg_AmatistaShakleGroup` is created on every center visit and never destroyed (`amatista.lua:349`); EVADE/Dead `ForGroupBJ(YDWEGetUnitsInRectMatchingNull(...))` (`amatista.lua:47,121`, `sovuh.lua:82,162`) — whether YDWE's `...MatchingNull` helpers auto-destroy the group is unverified.
14. Effects never destroyed: spider spawn blood `amatista.lua:287,291,295,299`; `sovuh.lua:363,365` (Avatar effect stays on Noaru), `:370,373` (stays on summoned add), `:407` ThunderClap; `ovo.lua:217`.
15. Units: Ensnare dummies `h01T` are never removed or timed (`amatista.lua:374-378`); the Banish dummy is removed in the same frame it is ordered, so the Banish cast likely never happens (`sovuh.lua:408-411`, unverified).
16. Effects destroyed twice: `udg_AmatistaEffect[2]` in `AmatistaDead` (`:118`) and in `egg_died` (`:320`) triggered by the `KillUnit` on `:117`.

Dead code / debug leftovers
17. Debug messages shown to every player: `amatista.lua:31,95`, `sovuh.lua:65,130` ("AmatistaInst EVADE", "AmatistaBegin", "Sovuh EVADE", "SovuhBegin").
18. `EnterOvo` is never enabled (`ovo.lua:13`), and its target `_114` equals the `SovuhLeave` rect, which would bounce the hero to the village. `OvoSkills` is empty (`ovo.lua:228`). `udg_Sovuh7run[]`, `udg_Rune7owner[]` (ovo.lua), `udg_AmatistaShakle` (`amatista.lua:369`) and `udg_RandomNumber` in the ultimate (`sovuh.lua:417`) are written but never read. `Sovuh7runCount` and the runes never reset.
19. Missing nil guards: `GroupPickRandomUnit` on an empty or short group gives nil targets (`amatista.lua:350,377,401`; Poison then spawns its dummy at the `GetUnitLoc(nil)` point). `Vulfern1` can pick itself or neutral units (no filter, `vulfern.lua:25`).
20. Amatista IDB table lists `I020` twice (item_drop.lua:98,110).
