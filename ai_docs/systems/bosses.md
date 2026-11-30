# Bosses

Scope: `src/core/boss.lua` (the `Boss` module: fight state, fight-owned handles, leash, phases, respawn) and `src/bosses/*.lua`.
Boss loot lives in `src/systems/drops.lua` (`Drops`, `BOSSES` rows keyed by `Boss.define` id; see "Loot and respawn").
`Boss.init()` runs from `src/main/trigger_init.lua` where the Vulfern/Bernaoz triggers used to be; every boss is a `Boss.define` entry, no legacy boss trigger is left.
Design and migration plan: `ai_docs/boss_framework.md` (B1 done: Vulfern, Bernaoz, respawn of the open-world bosses; B2 done: Taro'zulag; B3 done: Amatista; B4 done: Noaru; the boss rewrite is complete).

## `Boss` module (`core/boss.lua`)
- `Boss.define{id, type, level, home, facing, name, respawn, leash, arena, sweep, tempAbilities, keepAddsOnDeath, carry, phases, tuning, onStart, onReset, onDeath, onRespawn}` at file root. Handles do not exist there, so `home` and `arena.rect` are rect global names (`"gg_rct_Rect_020"`) resolved in `Boss.init`; the unit is the one living Neutral Aggressive unit of `type` at init (init fails loudly otherwise).
- States `Boss.IDLE` → `ACTIVE` → (reset) `IDLE`; `IDLE`/`ACTIVE` → `DEAD` → (respawn) `IDLE`. Open-world start: first damage from a user-controlled player's unit (`Damage.onAfter`). Arena start: a user hero enters `arena.rect`; arena reset: leave or hero death leaves no living user hero inside (`Boss.countHeroes`). `arena.portals = {{from, to, pan, always}}` (rect global names): a hero (not the `U002` pet) entering `from` is moved to the center of `to` and its owner's camera follows over `pan` seconds (default 0); closed while the boss is dead unless `always`. Leash (`{radius, after}`): checked every `Boss.LEASH_TICK` (1 s) around the boss; no user hero (pets excluded) within `radius` for `after` seconds → reset.
- Each start creates a `fight` with `gen = def.gen` (incremented per start). `fight:spawn/track/dummy/effect/after/every/run(fn(wait))/alive()`; timers only fire while `fight:alive()`, `wait` of an ended fight never returns. `fight:destroy(effect)` destroys a tracked effect early and stops tracking it; `fight:emit(what)` sends a custom `Boss.onEvent` event tagged with the fight's own generation (also after it ended, so tests can spot stale code).
- Reset/death: destroy fight timers, `RemoveUnit` tracked units, destroy tracked effects, remove `sweep` types (in the arena rect, or within the leash radius of home), then the hook. With `keepAddsOnDeath = true` a death keeps the tracked units and skips the sweep; `Boss.respawn` removes the ones still there. `RemoveUnit` shows only from the next frame (same-frame enumeration still finds the unit). Reset also moves the boss home, `stop`, vulnerable, removes buffs and `tempAbilities`, refills life and mana silently.
- Phases `{id, atLife = fraction | atHP = hp, run = fn(fight)}`: once per fight, from `Damage.onAfter` with `life - amount`; every threshold one hit crosses runs in table order on a 0 s fight timer; lethal hits fire none. `Boss.check(id)` after scripted life changes.
- Death (one `Events.onUnit(DEATH)` handler) starts the `respawn` timer; `Boss.respawn(id)` (also used by tests) creates the unit at home, gives it the `carry` items in slots 0.., rebinds `def.unit`, prints "BOSS Respawned: <name> !", calls `onRespawn(def, unit)`.
- Loot is not a `Boss.define` field any more (2026-11-30; `loot` there fails at load): every kill of the bound unit, the preplaced one included, rolls its `Drops` boss row once (`systems/drops.lua`, "Loot and respawn" below). `def.preplaced` is still the unit bound at init (tests use it). `carry = {item, ...}` replicates preplaced inventory (`UnitAddItemToSlotById` in `generated/units.lua`); the preplaced items are added before any trigger exists, so `Items` validators (level, hero class) never saw them, and they skip non-player units so the respawned boss keeps them too.
- HP scaling (owner decision 2026-11-29): `level = N` in `Boss.define` sets max HP to `Boss.maxHp(N, n) = Boss.baseHp(N) x (n + 1) / 2`,
  `baseHp = 20 x creep HP at the boss level = 20 x (20 N + 60)`, n = `Boss.playingUsers()` (user-controlled slots in state
  PLAYING). Applied with `BlzSetUnitMaxHP` + full life whenever the boss is armed idle: at init, on reset and on respawn, so a
  fight never changes size mid-way and the next fight follows players who joined or left. Boss damage is not scaled.
  The factor (n + 1) / 2 is `Difficulty.TABLE.bossHp[n]` and n is `Difficulty.players()` (`core/difficulty.lua`, single source since 2026-11-29). Object data `uhpm` holds the one-player base. Phase thresholds are fractions (`atLife`); `atHP` still works but no boss uses it.
- HP shares (owner decision 2026-11-29): every mechanic that used to add, remove or size HP in absolute numbers is a share of the boss's **current** max HP read at fight time (`BossShares.of(id, key)`, `bosses/shares.lua`; pure `BossShares.amount(fraction, maxLife)` rounds). Boss-pool effects (heals and losses of the boss's own life, phase thresholds) use share = old number / old max HP, so they keep their proportion of the fight. Add HP (bird, cocoon, wolves; owner 2026-11-30: the first version sized them against the old max HP too, which made them 3 times thicker) uses share = old number / one-player max HP now (`BossShares.BASE_MAX_HP`), so an add has its old HP for one player and grows only with the (n + 1) / 2 player factor; per-hero terms are taken at one hero. Damage dealt to players (Balar's nova, wolf damage) stays absolute. Tests: `tests/boss_test.lua` (1 and 3 players), autotests `noaru_bird_reaches_end`, `noaru_bird_killed_share`, `amatista_egg_killed_early_no_spiders`, `amatista_mark_heal_share`, `cronk_phase_wolves`.

  | Mechanic | Old | Share of | Share | 1 player | 3 players |
  |---|---|---|---|---|---|
  | Noaru bird HP | 400 + 200 x heroes (600) | 12000 (now) | 0.05 | 600 | 1200 |
  | Noaru bird arrival heals the boss | 500 | 4325 | 0.1156 | 1387 | 2775 |
  | Noaru bird killed: boss loses | 150 | 4325 | 0.0347 | 416 | 832 |
  | Noaru ultimate threshold | 1000 HP | 4325 | 0.2312 (`atLife`) | 2775 | 5549 |
  | Amatista cocoon HP | 350 + 200 x heroes (550) | 9200 (now) | 0.0598 | 550 | 1100 |
  | Amatista mark heal per attack | 150 | 3150 | 0.0476 | 438 | 876 |
  | Cronk wolf HP (each) | 1800 | 17600 (now) | 0.1023 | 1800 | 3600 |

  Taro'zulag's thresholds were already shares (1750 / 2515, 850 / 2515).

  | Boss | Level | 1 player | 3 players | 5 players | Old HP |
  |---|---|---|---|---|---|
  | Vulfern | 5 | 3200 | 6400 | 9600 | 750 (stock) |
  | Bernaoz | 10 | 5200 | 10400 | 15600 | 1950 |
  | Taro'zulag | 12 | 6000 | 12000 | 18000 | 2515 |
  | Amatista | 20 | 9200 | 18400 | 27600 | 3150 |
  | Noaru | 27 | 12000 | 24000 | 36000 | 4325 |
  | Cospar | 35 | 15200 | 30400 | 45600 | 3675 |
  | Askara | 37 | 16000 | 32000 | 48000 | 4200 |
  | Cronk | 41 | 17600 | 35200 | 52800 | 5000 |
  | Balar | 45 | 19200 | 38400 | 57600 | 6500 |
- `Boss.get(id)`, `Boss.unit(id)`, `Boss.reset(id)`, `Boss.onEvent(fn)` (`{id, gen, what = "start"|"phase:<id>"|"reset"|"death"|"respawn"|<custom>, t, data}`), `Boss.countHeroes(rect, ignored)`, `Boss.countHeroesInRange(x, y, radius, ignored)`, `Boss.isPlayerHero(u)`, `Boss.now()` (seconds on the module clock).
- `fight:onEnd(fn)`: runs once on reset or death, after the fight timers stop and before tracked units and effects go (errors are reported, the rest still run); `fight:cancel(timer)` stops one fight timer early; `fight:emit(what, data)` puts `data` on the event.
- `fight.target`: the core stores the unit the bound boss attacks (one `Events.onUnit(ATTACKED)` handler in `Boss.init`, for every boss); Askara, Cronk and Balar read it.

## Mechanics toolkit (`core/boss_fx.lua`, `core/boss_geo.lua`; block B5, branch `boss-mechanics`, autotests pass in game 2026-11-30, visuals not reviewed)
Everything below is owned by the fight: each object has `:remove()` (idempotent) and whatever is left is removed by one `fight:onEnd` when the fight resets or dies. `BossFx.live(kind)` counts live objects per kind (`mark`, `lightning`, `tag`, `hold`, `modifier`, `shield`, `slow`) for tests.
- `BossFx.circle(fight, x, y, radius, seconds, style)`, `BossFx.line(fight, ax, ay, bx, by, seconds, style, count)`, `BossFx.cone(fight, x, y, facing, angle, length, seconds, style, rays, perRay)`: ground telegraphs; `seconds = nil` keeps them until removed. Styles `red`, `flash`, `purple`, `white` (`BossFx.STYLES`: a missile model per point and an image tint). `BossFx.USE_IMAGES = false` draws a ring of special effects every `RING_SPACING` (60) units (32 effects for radius 300); `true` draws one tinted `SpellAreaOfEffect.blp` image (type 2, render always) sized to the radius. Ring effects are set to alpha 0 before `DestroyEffect`, so the missile death animation does not show. The image route waits for `fact_image_circle`.
- `BossFx.moveLine(mark, ax, ay, bx, by)`: spreads the effects of a `BossFx.line` mark evenly over a new segment (`BlzSetSpecialEffectPosition` at ground height); a removed mark is left alone. Cronk's hunt trail follows the prey with it.
- `fight:lightning(code, a, b)`: `AddLightningEx` between units or `BossFx.point(x, y)`, moved every `MOVE_EVERY` (0.1 s) by one fight timer; z = `BlzGetUnitZ + 60` for units, ground + 40 for points.
- `fight:textTag(unit, text or fn, every, seconds, size)`: world text 120 above the unit, re-read every `every` s.
- `fight:pause(unit, seconds)`: counted hold; the first hold calls `BlzPauseUnitEx(u, true)`, the last release `false`, so overlapping holds never depend on the native's own nesting. `BossFx.paused(u)`.
- `fight:slow{unit, by, seconds}`: counted per unit like holds; the first slow reads `GetUnitMoveSpeed` as the base, every change sets base x product of (1 - `by`), the last release puts the base back. `BossFx.slowed(u)`. In game the restore is exact on a hero without speed items (250 to 150 and back); whether `GetUnitMoveSpeed` includes item or buff bonuses is unverified.
- `fight:modifier{unit, taken, seconds}` and `fight:shield{unit, amount, seconds, onBreak}`: one `Damage.onBefore` handler (`BossFx.onBeforeDamage`, registered at file root, so it runs before `Difficulty`): damage taken by the unit is multiplied by every live modifier, then drained from its shields; an emptied shield is removed and `onBreak` runs on a 0 s fight timer. `BossFx.taken(u)`, `BossFx.shieldLeft(u)`.
- `Boss.heroesIn(x, y, r, ignored)` (list form of the hero count), `Boss.pickHeroes(fight, {count, avoidTarget, strict, farthest, range = Boss.RANGE (1400), x, y})`: random (or farthest) living user heroes; the boss's target fills up only when nobody else is left, never with `strict`.
- `Boss.hit(fight, heroes, share, what, source)`: elemental `Damage.deal` from `source` (default the boss) for `share` x the hero's max HP / `Boss.LANDED`; `Boss.hitFlat(fight, heroes, amount, what, source)` for a fixed amount. Dead heroes are skipped; with `what` they emit `<what>_hit` with `data = {count, heroes, source}`. `Difficulty` still scales the hit by `hostileDamage` (x0.7 for one player), so shares are written for three players. `Boss.LANDED = 1.00` until `fact_elemental_landed_on_hero` measures the engine ratio.
- `BossGeo` (pure, `tests/boss_geo_test.lua`): `dist`, `polar`, `angleTo`, `angleDiff`, `distToSegment`, `inCone`, `split`, `ringPoints`, `linePoints`, `conePoints`, `shuffle`, `pick`, `reach(ax, ay, bx, by, step, blocked)` (farthest point towards b, in `step` samples, before the first `blocked(x, y)`; Cronk's leap landing with `IsTerrainPathable`), `pairCount` (1 pair for 2-4 heroes, 2 for 5+), `pickPairs` (the avoided unit is linked only when no pair can be made without it), `product`, `absorb`, `reflect`. Lifecycle and toolkit: `tests/boss_fx_test.lua`.

Naming trap: `sovuh.lua` and the `Sovuh*` rects belong to the boss **Noaru** (`n008`). `n006` "Sowuh" is an
ordinary creep/add, not the boss.

## Quick reference

| Boss (file) | Rawcode / name (wts) | Unit handle | Home | Type |
|---|---|---|---|---|
| Vulfern (`vulfern.lua`) | `n004` "Wolfern, Predator" | not a global (units.lua:553, at -2112,-13780) | open world, respawn rect `gg_rct_Rect_020` | open-world, respawns |
| Bernaoz (`bernaoz.lua`) | `n00G` "Bernaoz, Ancient Beast" | not a global (units.lua:605, at -9802,-9048) | open world, `gg_rct_Rect_039` | open-world, respawns |
| Taro'zulag (`taro_zulag.lua`) | `n00N` "Taro'zulag, The Forest Hunter" | `gg_unit_n00N_0152` (units.lua:611) | open world, `gg_rct_Rect_040`, next to gate rect `gg_rct_5lvlinst_enter` | open-world, respawns |
| Cospar (`cospar.lua`) | `n000` "Cospar, Bandits Lord" | not a global (units.lua:573, at -12596,-6105) | open world (Bandit Camps), `gg_rct_CosparHome` | open-world, respawns |
| Askara (`askara.lua`) | `ndqp` "Askara, The Demoness Supreme" | not a global (units.lua:791, at -13375,-10997) | open world (Frozen Valley), `gg_rct_AskaraHome` | open-world, respawns |
| Cronk (`cronk.lua`) | `nsw3` "Cronk, Hound of the Hounds" | not a global (units.lua:786, at -17871,-12911) | open world (Frozen Valley), `gg_rct_CronkHome` | open-world, respawns |
| Balar (`balar.lua`) | `nfov` "Balar, Ice Berserk" | not a global (units.lua:785, at -18042,-15799) | open world (Frozen Valley), `gg_rct_BalarHome` | open-world, respawns |
| Amatista (`amatista.lua`) | `n00E` "Amatista, Black Queen" (Spider model) | not used (`gg_unit_n00E_0787` is only the preplaced unit; code uses `Boss.unit("amatista")`) | instance `gg_rct_AmatistaArea` | instance, respawns |
| Noaru (`sovuh.lua`) | `n008` "Noaru, Arcane Singer" | not used (`gg_unit_n008_0180` is only the preplaced unit; code uses `Boss.unit("noaru")`) | instance `gg_rct_SovuhArea` | instance, respawns |
| Ovo (`ovo.lua`) | `n00I` "Ovo" | `gg_unit_n00I_0434` (units.lua:778, stored at -29447,29309) | summoned to `gg_rct________________053` by rune puzzle | puzzle-summon, no fight script |

All boss units are owned by `Player(PLAYER_NEUTRAL_AGGRESSIVE)`.
`udg_BossPPL`, `udg_BossPhase`, `udg_SovuhCount` and `udg_RandomNumber` are unused; they stay declared only because the generated `InitGlobals` writes them.

Open-world bosses (Vulfern, Bernaoz, Taro'zulag, Cospar, Askara, Cronk, Balar) are `Boss.define` entries: a fight starts on player damage, they reset home at full HP when no hero is within 1500 for 10 s, then the generic death loot + 240 s respawn.

## Vulfern (`n004`) - `src/bosses/vulfern.lua`

`Boss.define` id `vulfern`: home `Rect_020` facing 90, respawn 240 s, leash 1500 / 10 s.

| Handler | Event | Effect |
|---|---|---|
| `Spells.register("A02S")` | the boss itself casts `A02S` "Big wolf" (Feral Spirit based, wts:11795: summons spirit wolves, L2 crit, L3 invis) | sets its `A02S` level to random 1-3, orders `852164` (`ORDER_roar`, `libs/order_ids.lua:251`) |
| `Events.onUnit(ATTACKED)` | the boss itself is attacked | orders the boss `berserk`, then to attack a random living enemy unit of a user-controlled player within 512 of itself (no order if none) |

Net effect: every time Vulfern is attacked it tries berserk and switches to a random player unit in 512 range. Other `n004` units and other `A02S` casters are ignored.
Loot (`Drops` row `vulfern`): I02A Heart of Wulfern 15%, I00K 55%, I02U 45%, I020 35%, I00Y 2%, I01H 85%, I01F 85%, I01J 35%, I029 Gold Coin 70%, I029 50%, I001 "Book Of Profession: Berserk" 100%, and the trophy `I02L` 100% while `udg_Quest_Part[udg_Quest_Index[3]] == 0`;
I02L is accepted instead of Quest 3 completion by Quest 4 (`quests/q04_06_beorn.lua:5,101`).
Quest 3 kill target is `n004` (`quests/setup.lua`, `Type_Creeps`).

## Bernaoz (`n00G`) - `src/bosses/bernaoz.lua`

`Boss.define` id `bernaoz`: home `Rect_039` facing 45, respawn 240 s, leash 1500 / 10 s, `tempAbilities = {"A03Q"}` (a reset removes the aura).

| Handler | Event | Effect |
|---|---|---|
| `Events.onUnit(ATTACKED)` | the boss itself is attacked | orders it `berserk` (its `A03P` "Berserk", verified by `bernaoz_aura_lasts_9s`) |
| `Spells.register("A03P")` | the boss itself casts `A03P` | adds `A03Q` Vampiric Aura for 9 s (a recast extends it); other casters get nothing |

Loot (`Drops` row `bernaoz`): I012 Paw of Bernaos 25%, I00B 45%, I00L 45%, I01M 65%, I020 65%, I00S 50%, I004 50%, I00W 50%, I01J 85%, I01K 35%, I029 100%, three I029 50%, and the trophy `I02K` while `Quest_Part[Quest_Index[6]] == 0`; I02K substitutes Quest 6 completion for Quest 7 Amatista (`quests/q07_amatista.lua:5,106`).

## Taro'zulag (`n00N`, `gg_unit_n00N_0152`) - `src/bosses/taro_zulag.lua`

Preplaced at (2755,-6603) with `bloodluston` order (units.lua:612). `Boss.define` id `taro`: home `Rect_040` facing 290, respawn 240 s, leash 1500 / 10 s, `keepAddsOnDeath`. `gg_unit_n00N_0152` is only the preplaced unit; code uses `Boss.unit("taro")`.

| Phase | Threshold | Floating text (5 s, fade 4 s) |
|---|---|---|
| `adds1` | life < 90 % of max (was 2900, unreachable) | "Ахахахах!! Давайте поиграем!!! УБИТЬ ИХ!" |
| `adds2` | life < 1750 / 2515 of max (was 1750 HP of the old 2515) | "Вы все еще здесь?! В АТАКУ!" |
| `adds3` | life < 850 / 2515 of max (was 850 HP) | "А теперь, решающий бой! УНИЧТОЖИТЬ!" |

Each phase spawns 1 `n010` Troll Berserk + 1 `n00Z` Troll shaman (`fight:spawn`) at the center of `gg_rct________________113`, both ordered `851990` (patrol) to the boss position: 3 waves = 6 adds per fight. Phases fire once per fight in order (one hit crossing several fires them all); a reset or respawn re-arms them.
Reset (leash): boss home at full HP, adds removed. Death (`onDeath`): "Этого не может быть!..", `EnableTrigger(gg_trg_OpenGates)`, adds stay alive as in the legacy trigger until the boss respawns, which removes them.
Quest link: `OpenGates` (`quests/events.lua:36-55`, disabled at init): hero entering `gg_rct_5lvlinst_enter` carrying `I019` "The key to the East Gate" opens gate `gg_dest_B004_12312`. Loot (`Drops` row `taro`): I01M 35%, I01N 35%, I02C Forest Hunter's Axe 30%, I01P 40%, I01J 75%, I01I 75%, I00U 50%, I00V 50%, I003 50%, I020 47%, I029 Gold Coin 50/75/50/50/25%, I019 100%, so every Taro kill drops the key.

## Cospar (`n000`) - `src/bosses/cospar.lua`

Alfa boss 1 (`ai_docs/alfa_bosses.md`). Level 35, 15200 HP for one player (base HP, scaled by players), stock abilities ACsh Shockwave, ACac Command Aura, ACif Inner Fire. `Boss.define` id `cospar`: home `gg_rct_CosparHome` (128x128 rect on the preplaced spot, made with wc3-forge) facing 196.71, respawn 240 s, leash 1500 / 10 s. `n000` is excluded from the creep respawn snapshot (`creep_respawn.lua`), as are the next alfa bosses `ndqp`, `nsw3`, `nfov`.
Mechanics from `ai_docs/design/boss_mechanics.md` (branch `boss-mechanics`, autotests pass in game 2026-11-30, visuals not reviewed; the 50 % Bandit + Burgal phase is gone). `tuning` (tests override it per run): `chargeFirst` 8, `chargeEvery` 22, `chargeFuse` 7, `chargeRadius` 300, `chargeShare` 0.45, `defuseRadius` 120, `defuseTime` 1.5, `dazeTime` 3, `exposeTaken` 1.25, `exposeTime` 6, `chargeEveryLate` 14, `chargeFuseLate` 5, `ambushDistance` 800, `aimEvery` 9, `aimTime` 4, `aimShare` 0.40, `flinchShare` 0.25. Shares: `chargeBoss` 0.03 of his max HP, `assassinLife` 600 / 15200 (600 for one player, 1200 for three).
- Powder Charges (one `fight:run` loop: `chargeFirst`, then every `chargeEvery`, `chargeEveryLate` after 30 %): with n heroes within 1400, `2 + n // 3` charges (`Cospar.chargeCount`); none with no hero. `Cospar.spots(fight, count)` (tests replace it): the first under a random hero that is not his target (`strict`, so a lone target gets none), the rest 300-700 from him. Each charge: dust puff, goblin land mine model and a fire spark (fight effects), a red circle of `chargeRadius`, a second `flash` circle in the last 2 s; fuse `chargeFuse` (`chargeFuseLate` after 30 %). One fight `every(0.1)` ticks all charges: each tick with a hero within `defuseRadius` adds 0.1 s; at `defuseTime` in total the charge is defused (smoke, `charge_defused`). At the fuse end: explosion, `Boss.hit` `chargeShare` on heroes within `chargeRadius` (`charge_hit`), `charge_blast {count}`; Cospar within `chargeRadius` (center distance) loses `chargeBoss` life (silent, never below 1, then `Boss.check`), is held `dazeTime` (stun art) and gets Exposed (`fight:modifier` x`exposeTaken` for `exposeTime`, red glow); a second blast refreshes Exposed instead of stacking it. Event `cospar_dazed`.
- Ambush (phases `ambush1` < 60 %, `ambush2` < 30 %, which also sets `fight.late`): a 3 s text tag "Ко мне, ребята!" over him, then 2 stock `nass` at `ambushDistance` from home at +-60 degrees from his home facing, max HP `assassinLife`, move speed 0, `holdposition`; event `ambush`. Each shooter every `aimEvery`: aims at a random hero within 1400 of Cospar that is not his target (the target when alone) with a red `AFOD` beam for `aimTime` (`aim {aim, shooter, target}`), then `Boss.hit` `aimShare` from the shooter (`aim_hit`). Damage to the shooter during its aim adds up; at `flinchShare` of its max HP the beam snaps (`aim_broken`). A shooter's death ends its aim.
- Reset/death: the core removes the shooters, charge effects, circles, beams, holds and Exposed. Events: `charge`, `charge_hit`, `charge_blast`, `charge_defused`, `cospar_dazed`, `ambush`, `aim`, `aim_hit`, `aim_broken`.
Tests: `cospar_charges_volley`, `cospar_charge_defuse`, `cospar_charge_dazes_boss`, `cospar_ambush_phases`, `cospar_reset_clears_all`, `cospar_respawn_timer`.

## Askara (`ndqp`) - `src/bosses/askara.lua`

Alfa boss 2 (`ai_docs/alfa_bosses.md`). Stock `ndqp` with map overrides: level 37, 16000 HP (base HP, scaled by players; was 4200), damage 130 + 2d9 (avg 140), armor 16 (`objedit`; Frozen Valley rescale, was 45 / 5500 / 155 / 18). `Boss.define` id `askara`: home `gg_rct_AskaraHome` (128x128 rect on the preplaced spot, made with wc3-forge) facing 1.09, respawn 240 s, leash 1500 / 10 s.
Mechanics from `ai_docs/design/boss_mechanics.md` (branch `boss-mechanics`, autotests pass in game 2026-11-30, visuals not reviewed; the 12 s target silence and the 50 % Eredar Warlock add are gone). `tuning`: `linkFirst` 12, `linkEvery` 30, `linkTime` 8, `linkBreak` 650, `snapShare` 0.10, `tormentShare` 0.45, `linkEveryLate` 18, `linkBreakLate` 550, `wailFirst` 6, `wailEvery` 20, `wailCast` 2, `wailRadius` 500, `wailShare` 0.20, `silenceFor` 3, `mirrorEvery` 25, `mirrorWarn` 1.5, `mirrorTime` 5, `mirrorReflect` 0.5, `mirrorCap` 0.12, `mirrorHeroCap` 0.30. Share: `tormentHeal` 0.02 of her max HP per linked hero.
- Soul Link (`fight:run` loop: `linkFirst`, then `linkEvery`, `linkEveryLate` after 20 %): spell animation and a Dark Ritual flash; heroes within 1400 are paired by `BossGeo.pickPairs` (1 pair for 2-4 heroes, 2 for 5+, her target only when no pair can be made without it, i.e. with two heroes). A lone hero is chained to a Shade anchor 300 from it at a random angle. A purple `SPLK` chain and a Possession effect over each linked hero; event `link {a, b | x, y, anchor, target}`. A 0.1 s fight tick: the two ends more than `linkBreak` apart (`linkBreakLate` after 20 %) → snap: both lose `snapShare` (`link_snap {heroes}`); still linked after `linkTime` → Torment: both lose `tormentShare` and she heals `tormentHeal` x heroes (`Heal.apply`, green number; `torment {heroes, healed}`). A dead end drops the link.
- Wail of Suffering (`fight:run` loop: `wailFirst`, then `wailEvery`): skipped (`wail_skipped`) when it would land within 1 s of a Torment. She holds position, a purple circle of `wailRadius` around her for `wailCast` (`wail`), then heroes inside lose `wailShare` (`wail_hit`) and are silenced `silenceFor`: an `h01T` dummy per hit hero casts stock `ANsi`, and a plain (not fight-owned) timer removes `BNsi` from other units within 500 of each cast point after 0.2 s and from the hit heroes after `silenceFor` (the engine ignores runtime duration/area fields of this ability). Then `stop` and attack her target again.
- Mirror of Pain (phase `mirror` < 50 % starts a fight `every(mirrorEvery)`; one at a time): `mirrorWarn` s of warning (vertex colour 255/80/80, Bloodlust art on her chest; `mirror_warn`), then `mirrorTime` s of mirror (Spell Shield art; `mirror`). During the mirror a `Damage.onAfter` handler reflects damage a user hero (pets excluded) deals to her: `BossGeo.reflect(amount, mirrorReflect, mirrorCap x hero max HP, mirrorHeroCap x hero max HP - already reflected this mirror)` as elemental `Boss.hitFlat` from her (`mirror_reflect {hero, amount}`); the reflected hit comes from the boss, so it never reflects again. Then the colour comes back (`mirror_end`). `Askara.tinted(boss)` tells tests whether the tint is on; the original tint is read from `UNIT_IF_TINTING_COLOR_*` and falls back to white when those read 0.
- Phase `torment` < 20 %: `fight.late` (link cadence and break distance).
- Reset/death: the core removes chains, circles, effects and dummies; `fight:onEnd` puts her colour back; a reset mid-mirror leaves no reflect (the handler reads `def.fight`).
Tests: `askara_stats`, `askara_soul_link_snap`, `askara_soul_link_torment`, `askara_solo_anchor`, `askara_wail`, `askara_mirror`, `askara_phases`, `askara_reset_clears_all`, `askara_respawn_timer`.
## Cronk (`nsw3`) - `src/bosses/cronk.lua`

Alfa boss 3 (`ai_docs/alfa_bosses.md`). Stock `nsw3` (Greater Spirit Beast model, abilities `Afbb`, `Ambb`; no Summoned classification) with map overrides: level 41, 17600 HP (base HP, scaled by players; was 5000), damage 118 + 2d9 (avg 128, raw DPS 160 = 2.5 x creep DPS at 41; was 140, DPS 188), armor 18 (Frozen Valley rescale, was 45 / 140 / 16), attack cooldown 0.8 s (stock 1.0) (`objedit`). A dead `nsw3` leaves no corpse (the handle is gone at once). `Boss.define` id `cronk`: home `gg_rct_CronkHome` (128x128 rect on the preplaced spot, made with wc3-forge) facing 23.25, respawn 240 s, leash 1500 / 10 s.
Mechanics from `ai_docs/design/boss_mechanics.md` (branch `boss-mechanics-2`, autotests pass in game 2026-11-30, visuals not reviewed). `tuning`: `huntFirst` 10, `huntEvery` 20, `huntRange` 1400, `huntTrack` 2, `huntLock` 0.8, `leapTime` 0.4, `pathWidth` 150, `pathShare` 0.25, `landRadius` 250, `landShare` 0.50, `slowFor` 3, `slowBy` 0.4, `windedTime` 3, `windedTaken` 1.25, `windedFor` 6, `huntEveryLate` 12, `breathFirst` 7, `breathEvery` 14, `breathWarn` 1.5, `breathAngle` 90, `breathLength` 450, `breathShare` 0.45, `breathTargetShare` 0.10, `packRevive` 10, `packReviveLife` 0.5, `griefTaken` 1.2, `griefFor` 10. Share: `wolfLife` 1800 / 17600 (unchanged).
- The Hunt (`fight:run` loop: `huntFirst`, then every `huntEvery`, `huntEveryLate` after 20 %; skipped while a hunt runs): the prey is the farthest hero within `huntRange` other than his target (the target when alone). Roar art at his feet, a mark over the prey, a trail of 8 `white` effects from him to the prey moved every 0.1 s (`BossFx.moveLine`) for `huntTrack` (`hunt {prey}`). Lock: the landing is the farthest walkable point towards the prey's position (`BossGeo.reach`, 25-unit samples of `IsTerrainPathable`), he is held (`fight:pause`) and a `red` line shows the locked path for `huntLock` (`hunt_lock {prey, x1, y1, x2, y2}`). Leap: pathing off, `SetUnitX/Y` in 0.03 s steps over `leapTime`, pathing back on, hold released. Victims (`Cronk.leapVictims`, pure): within `landRadius` of the landing → `landShare` and slowed by `slowBy` for `slowFor` (`fight:slow`, slow art); else within `pathWidth` of the path → `pathShare`. The path starts `pathWidth` past his center, so a melee tank beside him is not on it; a hero landed on is not hit by the path too. `hunt_hit {count, land, path}`. Nobody hit → Winded: held `windedTime`, `fight:modifier` x`windedTaken` for `windedFor` (refreshed, not stacked), stun-star art (`hunt_miss`). `fight:onEnd` turns pathing back on (`Cronk.pathingOff(u)` for tests).
- Frost Breath (`fight:run` loop: `breathFirst`, then every `breathEvery`; skipped while a hunt runs, `breath_skipped`): his position and facing are read at the warning and kept; `holdposition`, spell animation, a `white` cone (5 rays x 3) of `breathAngle` / `breathLength` for `breathWarn` (`breath {x, y, facing}`). Then heroes inside the drawn cone lose `breathShare` (`breath_hit`), his current target in the cone only `breathTargetShare`; `stop` and attack the target again.
- Bound Pack (phases `wolves66` < 66 %, `wolves33` < 33 %): 2 stock `nwwd` 150 to his left and right, max HP `wolfLife` (1800 for one player), base damage 70, ordered to attack his target (else attack-move to him), joined by a `LEAS` chain. Bookkeeping per wave in pure `Cronk.packDeath` / `Cronk.packRevive`: a wolf dies → the chain goes; partner alive and a revive left (at most 2 per wave) → the partner glows and after `packRevive` s, if the partner still lives, a new wolf with `packReviveLife` of its max HP appears 150 from it, chained again (`pack_revive {wolf, revives}`; the corpse stays). The second wolf dying within `packRevive` of the first (also with no revive left) → Grieving Howl: `fight:modifier` x`griefTaken` for `griefFor` on Cronk, refreshed rather than stacked (`pack_broken`), pending revive cancelled.
- Phase `frenzy` < 20 %: `fight.late` (hunt cadence).
- Reset/death: the core removes wolves, chains, trails, cones, holds, slows (hero speed back) and modifiers; pathing back on. Events: `hunt`, `hunt_lock`, `hunt_hit`, `hunt_miss`, `breath`, `breath_hit`, `breath_skipped`, `pack_revive`, `pack_broken`.
Tests: `cronk_stats` (checks a passive stand-in `nsw3` when Cronk is dead), `cronk_phase_wolves`, `cronk_reset_clears_wolves`, `cronk_hunt_prey_and_miss`, `cronk_hunt_hit`, `cronk_breath_cone`, `cronk_pack_revive`, `cronk_pack_broken`, `cronk_reset_clears_all`, `cronk_respawn_timer`; pure rules in `tests/boss_kits_test.lua`.
## Balar (`nfov`) - `src/bosses/balar.lua`

Alfa boss 4 (`ai_docs/alfa_bosses.md`). Stock `nfov` (blue Felguard model, chaos attack, abilities `Acht` Howl of Terror, `ACce` Cleaving Attack, `ACvp` Vampiric Aura, all kept; attack cooldown 1.35 s) with map overrides: level 45, 19200 HP (base HP, scaled by players; was 6500), damage 170 + 2d9 (avg 180), armor 22 (`objedit`). `Boss.define` id `balar`: home `gg_rct_BalarHome` (128x128 rect on the preplaced spot, made with wc3-forge) facing 15.73, respawn 240 s, leash 1500 / 10 s, no adds.
Mechanics from `ai_docs/design/boss_mechanics.md` (branch `boss-mechanics-2`, autotests pass in game 2026-11-30, visuals not reviewed). `tuning`: `novaEvery` 15, `novaRange` 800, `novaDamage` 250, `enrageSpeed` 1.5, `shellPerHero` 400, `shellMinHeroes` 2, `shellRange` 1200, `shellCast` 8, `shatteredStun` 4, `shatteredTaken` 1.3, `shatteredFor` 8, `shatterShare` 0.55, `freezeTime` 2, `avalancheFirst` 9, `avalancheEvery` 18, `avalancheWarn` 3, `avalancheRadius` 280, `avalancheTotal` 1000, `avalancheEveryLate` 12.
- Frost Nova every `novaEvery` (kept): on `fight.target` if it is a living user hero within `novaRange`, else the nearest such hero. A fight-owned `h01T` dummy at the hero casts stock `ACfn` for the visual and slow; its own damage is zeroed in `Damage.onBefore`, and on its spell effect (`Spells.register("ACfn")`) the boss deals `novaDamage` as `Damage.ELEMENTAL` and emits `frostnova`. Skipped during a shell.
- Ice Shell (phases `shell75`, `shell50`, `shell25`): pool `Balar.shellSize(n)` = `shellPerHero` x max(heroes within `shellRange`, `shellMinHeroes`) (1200 for three heroes; `shellPerHero = 0` turns shells off, which the tests of other mechanics use). Roar art, an ice block on him, held (`fight:pause`) for `shellCast`, `fight:shield` with the pool, a world text tag `ЛЁД <left> %` refreshed every 0.2 s (`Balar.shellText`), a `white` ring growing by 60 every second (`shell {amount, heroes}`). Broken (`onBreak`) → Shattered: held `shatteredStun` (stun art), `fight:modifier` x`shatteredTaken` for `shatteredFor` (`shell_broken`). Not broken in `shellCast` → Glacial Shatter: the pool goes, heroes within 1500 lose `shatterShare` and are held `freezeTime` with ice art (`glacial_shatter {count, heroes}`). A shell phase firing while a shell is up is spent (`shell_skipped`); damage absorbed by the shell crosses no phase.
- Avalanche (`fight:run` loop: `avalancheFirst`, then every `avalancheEvery`, `avalancheEveryLate` after 30 %; skipped during a shell, circles already down still land): `Balar.avalancheCount(n)` circles (1, 2 with 5+ heroes within 1400) of `avalancheRadius` under random heroes that are not his target (the target fills up), snow art, `avalanche {count, spots}`; after `avalancheWarn` the `avalancheTotal` is split equally (`BossGeo.split`) between the heroes inside as `Boss.hitFlat` (`avalanche_hit {count}`).
- Phase `enrage` < 30 % (kept): attack cooldown / `enrageSpeed` (1.35 -> 0.90 s) via `BlzSetUnitAttackCooldown`, 2 fight-owned Bloodlust effects on the hands, `fight.late` (avalanche cadence). The base cooldown is read at the first fight start; `onReset`, `onDeath` and `onRespawn` put it back, since a reset keeps runtime unit fields.
- Reset/death: the core removes the shell (pool, hold, text tag, ring), frozen-hero holds, circles and modifiers.
Tests: `balar_stats` (checks a passive stand-in `nfov` when Balar is dead), `balar_frost_nova`, `balar_enrage_once`, `balar_reset_restores_cooldown`, `balar_shell_absorbs_and_breaks`, `balar_shell_fails`, `balar_avalanche_split`, `balar_reset_clears_all`, `balar_respawn_timer`; pure rules in `tests/boss_kits_test.lua`.## Amatista (`n00E`) - `src/bosses/amatista.lua`

`Boss.define` id `amatista`: home `gg_rct________________064` facing 332.63, respawn 240 s, arena `gg_rct_AmatistaArea` (21568..24384, 992..3136) with the portal `gg_rct_AmatistaEnter` (overworld, next to circle `gg_unit_ncp3_0437`) → `gg_rct_AmatistaEntrase` (inside the arena), `tempAbilities = {"A040"}`. No exit trigger exists in code (how heroes leave is unverified). The fight starts when the first user hero lands in the arena and resets home at full HP when the last one leaves or dies there.

`tuning` (tests shorten it through `Boss.get("amatista").tuning`): `eggDelay` 10–15 s, `hatchDelay` 9–13 s, `spiderStep` 1 s, `walkTimeout` 20 s, `poisonEvery` 9 s, `markChance` 10 %, `markTime` 10 s.

Fight (`Amatista.start`, all handles owned by the fight):
1. Start: patrol to `AmatistaEntrase`; poison every `poisonEvery`; a 0.1 s check for the center visit; the egg cycle as one `fight:run` coroutine.
2. Egg cycle, repeated: wait `eggDelay`; pick one of `gg_rct_Amatista_spawnEgg1..4`; add `A040` Wind Walk, order `windwalk`, then `move` to the rect center every 1 s until the boss is inside the rect. After `walkTimeout` it gives up (A040 and buffs removed, `stop`) and the cycle starts over.
3. Arrival: remove A040 + positive buffs, hold, "spell" anim, 0.15 s, `e002` Cocoon (`fight:spawn`) at the rect center with max HP and life `BossShares` `eggLife` (550 / 9200 of the boss max HP: 550 for one player), web effect; 0.15 s, then `move` to `gg_rct_Amatista_center`.
4. Hatch: `hatchDelay` after the egg (polled every 0.1 s, so a killed egg is noticed at once), then `n014`, `n015`, `n014`, `n015` (`fight:spawn`, blood effect) `spiderStep` apart while the egg lives; then the egg is killed. Egg dead (hatched or killed): web destroyed, the boss attacks the killer (if any), back to step 2. One egg at a time by construction.
5. Center: the first time the boss stands in `Amatista_center` after laying an egg (until the next run starts): remove buff `B01A`, list living enemies in the arena, ensnare a random one. `Spells.register("A03Z")`: when the boss itself casts it, up to 3 more random enemies from that list get an `h01T` dummy (`fight:dummy`, 5 s) with `A03Z` (`Amatista.ensnareMore`).
6. Poison (`Amatista.poison`): `h01T` dummy (`fight:spawn`) at a random living enemy in the arena, OrbVenom effect, bottle + slow effects (tracked), `A042` Immolation; after 5 s the dummy is removed and the effects destroyed.
7. Life-steal mark (`Events.onUnit(ATTACKED)`, only the boss unit, only during a fight): an attack on the marked unit heals the boss 150 / 3150 of its max HP (`Amatista.drain`, `Heal.apply`; 438 for one player) with a VampiricAura effect; otherwise with no mark, `markChance` % to mark the target for `markTime` s (Parasite effect).

Custom events (`fight:emit`): `run`, `walk_timeout`, `egg`, `spider:n014|n015`, `egg_dead`, `center`, `poison`, `mark`.
Reset (core): coroutine and timers stop, eggs, spiders (also outside the arena), dummies and effects removed, boss home with full HP/mana, A040 and buffs removed. Death: the same cleanup, circle `ncp3_0437` red, portal closed until the respawn (240 s or `Boss.respawn("amatista")`), which turns the circle green again.
Loot (`Drops` row `amatista`): I02G 35%, I02H 35%, I020 45%, I025 25%, I02Q 25%, I022 25%, I02P Sting of Amatistsa 20%, I02I 35%, I020 25% (a second I020 roll, kept), I02R 25%, and the trophy `I02J` while `Quest_Part[Quest_Index[7]] == 0`; I02J substitutes Quest 7 for Quest 9 Noaru (`quests/q09_noaru.lua:3,113`). Quest 7 kill target `n00E`.

## Noaru (`n008`) - `src/bosses/sovuh.lua`

`Boss.define` id `noaru`: home `gg_rct_SovuhResp` facing 293.32, respawn 240 s, arena `gg_rct_SovuhArea` (19616..21120, -448..1216), `tempAbilities = {"A02T"}`. `gg_unit_n008_0180` is only the preplaced unit; code uses `Boss.unit("noaru")`. It carries `I013` Amulet and `I007` Cloak of Noaru (units.lua:636-637), and so does every respawned unit (`carry`). The engine does not drop them on death (verified in game, `noaru_respawn_drops_loot`): they only add their stats to the boss and vanish with the corpse. Players get I013/I007 only from its `Drops` row (20% / 25%).
Portals (core `arena.portals`): `SovuhEnter` (overworld, next to circle `gg_unit_ncp3_0325`) → `SovuhIn` (hall outside the arena); `Sovuh1` (arena corner) → `_097` with a 0.2 s camera pan; both closed while the boss is dead. Exit `SovuhLeave` → `HeroSpawn1stVillage` is `always = true` (open while dead). Arena points: `_091.._095` (5 corners), `_096` (center), `_097` (arrival/patrol).

`tuning` (tests shorten it through `Boss.get("noaru").tuning`): `tpEvery` 22 s, `birdEvery` 35 s, `waveStep` 5 s, `banishWait` 1 s.

Fight (`Noaru.start`, every unit owned by the fight):
1. Start: patrol to `_097`; fight `every(tpEvery)` teleport and `every(birdEvery)` bird, both counted from the fight start.
2. Teleport (`Noaru.teleport`): skipped during the ultimate (`tp_skip`). Boss hidden in `_110` (pet storage rect) with a Blink effect, 0.5 s → `n00X` Sphere of the Spirit (`fight:spawn`) at the old spot, 1 s → reappears at a random corner, unless the ultimate started meanwhile (it placed the boss in the center). `n00X` death: WispExplode effect.
3. Bird (`Noaru.bird`): only when the fight holds no bird. `n00L` at a random point of `_096` with max HP and life 600 / 4325 of the boss max HP (1665 for one player); a fight coroutine orders it (`move`) through `_091.._095` and back to `_096`, polling every 0.1 s. Arrival: bird removed, boss healed 500 / 4325 of its max HP (`Heal.apply`; 1387 for one player), 50/50 `n00W` or `n00Y` add at `_096`. Killed: boss loses 150 / 4325 of its max HP (silent; 416 for one player) and `Boss.check("noaru")`, so a kill can start the ultimate.
4. Ultimate (phase `ultimate`, `atLife = 1000 / BossShares.OLD_MAX_HP.noaru`, i.e. the old 1000 HP of 4325, once per fight): boss to `_096` facing 270, ThunderClap; an `h01T` dummy (`fight:dummy`, 3 s) casts Banish (`AHbn`, map data: 0 mana, ~infinite duration, movement −1000 %) on the boss; after the `BHbn` buff is on (about 0.4 s, at most `banishWait`) the boss becomes invulnerable, gets `A02T` Starfall and casts it; then 5 adds `waveStep` apart at `_091.._095` (solo `udg_PlayerNumber == 1`: n006, n003, n006, n00W, n00Y; group: n003, n006, n003, n00Y, n00W). It ends when these 5 adds are dead (bird adds do not count): all buffs (Banish too) removed, vulnerable, `stop`, `A02T` removed; teleports resume on the next tick. Birds keep coming during the ultimate.

Custom events (`fight:emit`): `tp`, `sphere`, `tp_land`, `tp_skip`, `bird`, `bird_end`, `bird_killed`, `banish` / `banish_missed`, `wave:<type>`, `ultimate_end`.
Reset (core): timers and coroutines stop, spheres, birds, adds and the dummy removed, boss home with full life/mana, vulnerable, buffs and `A02T` removed. Death: the same cleanup, circle `ncp3_0325` red, entry portals closed until the respawn (240 s or `Boss.respawn("noaru")`), which turns the circle green again.
Quest 9 Noaru prt 3 sets kill target `n008` (`quests/q09_noaru.lua:215`). Loot (`Drops` row `noaru`): I027, I02M, I01E, I01Q, I024, I02O, I026, I028, I007 at 25%, I013 at 20%.
## Ovo (`n00I`, `gg_unit_n00I_0434`) - `src/bosses/ovo.lua`

Rune puzzle near the Noaru instance: 7 rune rects `_046` earth, `_047` arcane, `_048` fire, `_049` life, `_050` dark, `_051` water, `_052` wind (comments in code).
`ovo7run1..7`: hero enters rune -> if `udg_Sovuh7runCount <= 3`: count+1, `udg_Sovuh7run[n] = 1`, `udg_Rune7owner[n] = hero`, effect, rune trigger disables itself; else `ovo7runSkills`.
So 4 runes light, touching a 5th distinct rune runs `ovo7runSkills` (208-225): disable all runes, Mark of Chaos effect at `_053`, 0.1 s, teleport Ovo from its storage corner to `_053`.
`OvoSkills` (227-234) is empty; `EnterOvo` (1-17, `gg_rct_Sovuh2` -> `_114` if Noaru is dead, `Boss.get("noaru").state`) is disabled at init and never enabled. No Ovo loot/IDB entry.

## Loot and respawn (shared)

- `Drops` (`systems/drops.lua`, `systems/game_systems.md` "Drops"): one `BOSSES` row per boss id, every entry rolled on its own (`pick = "each"`), for every death of the unit bound to that boss (first kill and respawns alike, exactly once per kill; stand-ins of the boss type drop nothing). Items land at the death point; the kill prints separators (TRIGSTR_3842/3888/3889 = dashed line, TRIGSTR_3764 = "Your reward:"), "Congratulations! You killed: <Boss.define name> !" and the name of every dropped item. Rows: Vulfern, Bernaoz, Taro'zulag, Amatista, Noaru; Cospar, Askara, Cronk, Balar have none yet (no kill message either).
- The legacy sources it replaced (2026-11-30): `IDBInit` (type-based, every kill), `Trophy`, the preplaced Vulfern/Bernaoz/Taro tables in `generated/unit_item_tables.lua` (first kill only) and `Boss.define` `loot` (respawns only).
- Respawn (`Boss` module): Vulfern, Bernaoz and Taro'zulag respawn 240 s after death at `Rect_020` (facing 90) / `Rect_039` (45) / `Rect_040` (290) with "BOSS Respawned: <name> !". Amatista respawns after 240 s at `gg_rct________________064` (facing 332.63); Noaru after 240 s at `gg_rct_SovuhResp` (facing 293.32); Cospar after 240 s at `gg_rct_CosparHome` (facing 196.71); Askara after 240 s at `gg_rct_AskaraHome` (facing 1.09); Cronk after 240 s at `gg_rct_CronkHome` (facing 23.25); Balar after 240 s at `gg_rct_BalarHome` (facing 15.73). `udg_RB_Resp_Timer` is still declared and filled by the generated `InitGlobals` but unused.

## Suspicious code

High impact
1. ~~**Boss respawn never fires.**~~ Fixed: the death listener restarts the watched timers (no timer leak).
2. ~~**Bernaoz vampiric aura is removed instantly and the shared timer is destroyed.**~~ Fixed: A03Q stays 9 s (a recast extends it), own timer per cast, and only Bernaoz gets it (B1).
3. ~~**Hero death never triggers EVADE.**~~ Fixed: enter, leave and death recount living user heroes in the arena (`Boss.countHeroes`).
4. ~~**EVADE re-arms Amatista's egg loop.**~~ Fixed: the egg is cleared before it is killed, so `egg_died` does not fire on reset or boss death.
5. ~~**Noaru EVADE damages the reset boss.**~~ Fixed: the bird is cleared before it is killed and `SovaKill` ignores phases 0 and 4.
6. ~~**Noaru ultimate counts deaths map-wide.**~~ Fixed: only the ultimate's own 5 wave adds count (B4).
7. ~~**Respawned bosses lose behavior.**~~ Fixed: Taro's phases are re-armed per fight (B2); every respawned boss drops the preplaced unit's table and carries its items (`loot` / `carry`, `*_respawn_drops_loot`).

Race conditions / multi-player
8. ~~Sleeps re-check the phase after EVADE/death~~ Fixed: every boss wait is a fight coroutine that never resumes after reset or death (B3, B4). ~~A second `AmatistaBegin` while a runTimer from the previous fight is still sleeping gives two parallel egg cycles~~ (fixed: the runTimer checks the fight number after its wait).
9. ~~`BossPPL` counter can go negative or drift~~ Fixed by the recount.
10. ~~Noaru birds overwrite each other~~ Fixed (B4): one bird at a time, each with its own route coroutine.
11. ~~After a boss dies, `onLeave` still runs EVADE~~ Fixed: `*_OnHeroGone` returns in phase 4.

Leaks (locations / groups / effects / units)
12. ~~Location leaks from `GetRectCenter`/`GetUnitLoc`~~ Fixed in block 10 for Vulfern (group + location on every attack), Taro'zulag adds, Amatista (portal, orders, egg position, poison) and Noaru (portals, TP, birds, ultimate, bomb): coordinates only. Ovo (`ovo.lua`) still uses locations (runes fire at most 8 times per game).
13. ~~Groups~~ Fixed in block 10: EVADE/Dead enumerate into a local group and destroy it; Amatista no longer uses `udg_AmatistaShakleGroup` (B3: a Lua list per fight; the generated `InitGlobals` still creates the group).
14. ~~Effects never destroyed~~ Fixed in block 10: spider blood, Avatar/Purge/add effects in `SovaCreate`, ThunderClap, poison bottle/slow effects (locals now). The Amatista web effect is also destroyed on reset (it stayed in the arena before). Open: `ovo.lua:217` Mark of Chaos.
15. ~~Ensnare dummies `h01T` are never removed~~ (block 10: 5 s timed life). ~~The Banish dummy is removed in the frame it is ordered~~ Fixed (B4, owner decision): the dummy lives 3 s and the boss turns invulnerable only after Banish lands (`noaru_banish_lands`).
16. ~~Effects destroyed twice~~ Fixed: effect globals are cleared after `DestroyEffect`.

Dead code / debug leftovers
17. ~~Debug messages shown to every player~~ Removed.
18. `EnterOvo` is never enabled (`ovo.lua:13`), and its target `_114` equals the `SovuhLeave` rect, which would bounce the hero to the village. `OvoSkills` is empty (`ovo.lua:228`). `udg_Sovuh7run[]`, `udg_Rune7owner[]` (ovo.lua) are written but never read. `Sovuh7runCount` and the runes never reset.
19. ~~Missing nil guards: nil Ensnare targets with fewer than 4 enemies (`goToCenter`, `AmatistaShakle`)~~ (fixed: only existing enemies are ensnared). ~~Poison spawns its dummy at (0, 0) with no enemy in the area~~ (block 10: skipped). ~~`Vulfern1` can pick itself or neutral units~~ (fixed: living enemy units of user players only).
20. Amatista's loot rolls `I020` twice (45 % and 25 %); kept as two rolls in `Drops` (could be intended).
