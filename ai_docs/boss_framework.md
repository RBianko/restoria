# Boss framework: design and migration plan

Agreed design for the boss rewrite (2026-11-28). Common fight mechanics live in one module; each boss keeps its own phase and skill code on top. Implement in blocks B1–B4 below, one per session.

## Inventory (before the rewrite)
| Boss | Type | Lifecycle today | Phases | Spawns | Open bugs |
|---|---|---|---|---|---|
| Vulfern `n004` | open world | no fight state; death via `Resb RB Lisener`, respawn 240 s (`udg_RB_Resp_Timer[1]`) | on attacked: retarget random player unit in 512; A02S random level + roar | spirit wolves (object data) | reacts to any n004 |
| Bernaoz `n00G` | open world | same, timer [2] | on attacked: berserk; A03P cast → A03Q aura 9 s | — | aura given to any A03P caster |
| Taro'zulag `n00N` | open world | death opens gates, respawned drops I019; timer [3], `TaroZulag_ArmPhases` | life events: <90 %, <1750 HP, <850 HP → `TaroAddsGo` (n010 + n00Z) | 6 adds, untracked | phases once per unit life, never re-armed after players leave; adds live forever; life-event registrations pile up |
| Amatista `n00E` | instance `AmatistaArea` | start on entry + `CountHeroesInArena`; reset via `Amatista_OnHeroGone`; death `AmatistaDead`; no respawn | egg loop (TriggerSleepAction): wind walk to 1 of 4 egg rects, egg e002, 4 spiders, repeat; center ensnare + h01T dummies; life-steal mark; poison every 9 s (global periodic) | egg, spiders, dummies, web/parasite effects | stale `egg_spawnSpiders` coroutine can wake on a new egg (doubled spiders); 0.3 s unchecked sleep in `cameToEggSpawn`; `goToCenter` stays enabled after reset; spiders outside the rect survive reset/death (historical "unfarmable" bug); A040 not removed on reset; no timeout if egg rect unreachable |
| Noaru `n008` | instance `SovuhArea` | same pattern; `SovuhDead` on any n008; no respawn | TP every 22 s, bird every 35 s (global periodic); bird route over 5 corners: end → +500 HP and n00W/n00Y add, killed → −150 HP; ultimate <1000 HP: invulnerable, starfall, 5 add waves | spheres n00X, birds n00L, bird adds, ultimate adds, Banish dummy | TP/ultimate sleeps check phase not fight; older birds not swept and fire `SovaEnd` next fight; ultimate end counter counts bird adds; TP can move the boss during the ultimate; Banish likely a no-op |
| Ovo `n00I` | rune summon | — | empty | — | out of scope |

`udg_BossPhase`, `udg_BossPPL`, `udg_Amatista*`, `udg_Sovuh*` are only read inside boss files and can go.

## API (`src/core/boss.lua`, absorbs `boss_arena.lua`)
```lua
Boss.define{ id = "taro", unit = gg_unit_n00N_0152, type = "n00N",
  home = gg_rct_Rect_040, facing = 290, respawn = 240,
  arena = {rect = ..., portals = {{from = ..., to = ..., counts = true}}},
  leash = {radius = 1500, after = 10},
  sweep = {"n010", "n00Z"},
  tuning = {eggDelay = {10, 15}},
  tempAbilities = {"A040"},
  phases = {{id = "adds1", atLife = 0.90, run = fn}, ...},
  onStart = fn(fight), onReset = fn(fight), onDeath = fn(fight), onRespawn = fn(def, unit) }
```
- States IDLE → ACTIVE → (reset) IDLE, ACTIVE/IDLE → DEAD → (respawn) IDLE. Instance start: first hero counted in arena; open world: first damage from a user player. Reset: arena recount reaches 0 (leave or death), or leash expires. Respawn: timer or `Boss.respawn(id)` creates the unit, rebinds `def.unit`, calls `onRespawn`.
- One `Events.onUnit(DEATH)` and one region trigger per arena, created in `Boss.init()`; replaces `Resb` and the `Resp` triggers.
- Fight owner: each start makes `fight` with `gen = ++def.gen`; `fight:spawn/track/effect/dummy/after/every/alive` and `fight:run(function(wait) ... end)` (coroutine; `wait` never resumes when `fight.gen ~= def.gen`) replace every `TriggerSleepAction`. Reset/death destroys timers, `RemoveUnit`s tracked units, destroys effects, sweeps `sweep` types, then runs the hook; reset also moves the boss home, stops it, refills HP/mana, removes buffs, invulnerability and `tempAbilities`.
- Phases once: `fight.fired[i]` set before `run`; thresholds from `Damage.onAfter` with `predicted = life - amount`, crossed thresholds queued in order via a 0 s `fight:after`, lethal hits skipped; `Boss.check(id)` for scripted HP changes. `Boss.onEvent(fn)` emits `{id, gen, what = "start"|"phase:x"|"reset"|"death"|"respawn", t}` for tests.

## Blocks
- **B1 (done 2026-11-28)** core module + plain-Lua `tests/boss_test.lua` (state machine, once-only phases, stale wait, cleanup); migrate Vulfern, Bernaoz and respawn of all open-world bosses; `autotest/tests/bosses.lua` with `BT_*` helpers (enter, leave, wipe, damage to fraction, leftovers, events since). Tests: `vulfern_retargets_only_player_units`, `vulfern_respawn_rearms`, `bernaoz_aura_lasts_9s`, `bernaoz_respawn_rearms`, `boss_respawn_timer`.
- **B2 (done 2026-11-28)** Taro'zulag: phase data (drop `ArmPhases`), tracked adds, leash reset. Tests: `taro_phases_once_in_order`, `taro_one_hit_all_phases`, `taro_leash_reset`, `taro_second_attempt`, `taro_death_stops_and_opens_gate`, `taro_respawn_drops_key`, `taro_respawn_rearms_phases`.
- **B3 (done 2026-11-28)** Amatista: egg cycle as one `fight:run`, spiders via `fight:spawn`, life steal/poison/ensnare fight-scoped. Tests: `amatista_begin_once_two_heroes`, `amatista_egg_cycle_exact`, `amatista_egg_killed_early_no_spiders`, `amatista_reset_mid_run`, `amatista_reset_at_spawn_window`, `amatista_reset_mid_spiders` (one spider moved outside first), `amatista_reset_on_wipe`, `amatista_quick_reentry_one_cycle`, `amatista_second_attempt_full`, `amatista_ensnare_existing_targets_only`, `heal_amatista_life_steal`, `amatista_death_stops_everything`, `amatista_respawn_rearms`.
- **B4 (done 2026-11-28)** Noaru: TP, one bird at a time with its own route, ultimate as phase data counting only its own wave adds, working Banish, respawn. Tests: `noaru_begin_once`, `noaru_tp_cycle`, `noaru_bird_reaches_end`, `noaru_bird_killed_minus_150`, `noaru_one_bird_at_a_time`, `noaru_banish_lands`, `noaru_ultimate_once`, `noaru_ultimate_ignores_bird_adds`, `noaru_reset_during_ultimate`, `noaru_reset_on_death_inside`, `heal_no_number_on_boss_reset`, `heal_noaru_bird`, `noaru_second_attempt_ultimate_again`, `noaru_death_stops_everything`, `noaru_respawn_rearms`, `noaru_timer_cadence` (slow).

B1 as built (deviations from the API above; `systems/bosses.md` has the reference):
- `Boss.define` runs at file root, where no handles exist: `unit` is dropped (the one living Neutral Aggressive unit of `type` is bound in `Boss.init`), and `home` / `arena.rect` are rect global names (`"gg_rct_Rect_040"`) resolved in `Boss.init`. Extra field `name` for the respawn message.
- Phases take `atLife` (fraction of max) or `atHP` (absolute, for Taro's 1750/850).
- Arena support is rect-only (start on a user hero entering, reset when the recount reaches 0 on leave or hero death); `portals` are not implemented yet (B3/B4). `Boss.countHeroes` replaced `CountHeroesInArena` (`boss_arena.lua` deleted).
- Sweep removes `sweep` types inside the arena rect, or within the leash radius (default 1500) of home for open-world bosses.
- Extra API: `Boss.get(id)`, `Boss.unit(id)`, `Boss.reset(id)`, `Boss.countHeroesInRange`, `Boss.LEASH_TICK`. Reactions to engine events stay in the boss files (`Events.onUnit`, `Spells.register`) scoped with `Boss.unit(id)`.

B2 as built:
- Taro'zulag: three phases (`adds1` `atLife = 0.90`, `adds2` `atHP = 1750`, `adds3` `atHP = 850`), each a taunt plus `n010` + `n00Z` from `fight:spawn` at `gg_rct________________113` ordered to patrol to the boss; leash 1500 / 10 s; `onDeath` shows the death taunt and enables `OpenGates`. The legacy phase/dead/adds triggers, `TaroZulag_ArmPhases` and the `gg_unit_n00N_0152` rebind are gone (only the generated declarations remain).
- New core field `keepAddsOnDeath`: the legacy death left Taro's adds alive, so death keeps the fight's tracked units (no removal, no sweep) in `def.leftovers`, and `Boss.respawn` removes them before the new unit appears. Reset still removes them.
- `RemoveUnit` is not visible within the same frame (enumeration and `GetUnitTypeId` still see the unit); autotests wait 0.5 s after a reset or respawn before counting adds.

B3 as built:
- Amatista: `arena.portals = {{from, to}}` is now in the core (hero, not the `U002` pet, entering `from` is moved to `to` and the camera follows; closed while the boss is dead); the arena region trigger then starts the fight. Respawn 240 s at `gg_rct________________064`.
- New core API: `fight:destroy(effect)` (destroy a tracked effect early, once), `fight:emit(what)` (custom event tagged with the fight's own generation, even after it ended, so a stale emitter would show up under the old `gen`).
- Egg cycle: one `fight:run` coroutine (`eggDelay` → wind walk with `walkTimeout` → egg → `hatchDelay` → 4 spiders `spiderStep` apart → egg dies → repeat); waits inside the egg window poll every 0.1 s so a killed egg stops the spiders at once. Center visit: a fight `every(0.1)` check armed after each egg. Poison: fight `every(poisonEvery)`. Life-steal mark, ensnare (`Spells.register("A03Z")`) and the egg-killer death handler only act on the bound boss and its current fight. No `sweep` needed: every spawned unit is tracked. Extra test `amatista_walk_timeout`.
- Removed: all 18 legacy Amatista triggers, `udg_AmatistaLSUnit/Effect/Egg/EggSpawn/GoTo/ShakleUnit` declarations; `udg_AmatistaEggTimer/Shakle/ShakleGroup` stay only because the generated `InitGlobals` writes them; `udg_BossPhase`/`udg_BossPPL` stayed for Noaru until B4.

B4 as built (the boss rewrite is complete):
- Noaru: `Boss.define` with arena `SovuhArea`, respawn 240 s at `SovuhResp`, `tempAbilities = {"A02T"}`, ultimate phase `atHP = 1000`. New core portal fields: `pan` (camera pan seconds, the arena portal uses 0.2) and `always` (open while the boss is dead, used by the exit `SovuhLeave` → village).
- Teleport and bird are fight `every(tpEvery = 22)` / `every(birdEvery = 35)` from the fight start; the teleport is a short coroutine (hide, 0.5 s sphere, 1 s land) that skips during the ultimate and never lands after it started. One bird at a time (`fight.bird`), each with its own route coroutine; arrival heals +500 and spawns one add, a kill costs 150 life and calls `Boss.check`.
- Ultimate: a 3 s `h01T` dummy casts Banish; the boss turns invulnerable only after the `BHbn` buff is on (about 0.4 s; Banish cannot target an invulnerable unit), then Starfall and 5 waves `waveStep` apart, ending on the death of those 5 adds only (`fight.waveAdds`). Map data makes this Banish a free, effectively permanent ethereal state with −1000 % movement, so the boss is rooted and immune to physical damage until the ultimate ends and its buffs are removed.
- Removed: all 22 legacy Sovuh triggers, `Noaru_OnHeroGone`, `udg_SovuhSova/SovuhPoint/SovuhPoin/SovuhSE`; `udg_BossPhase`, `udg_BossPPL`, `udg_SovuhCount`, `udg_RandomNumber` stay declared only for the generated `InitGlobals`. `EnterOvo` reads `Boss.get("noaru").state` instead of the preplaced unit.

Respawn loot (follow-up, owner decision 2026-11-29: a respawned boss drops what the original drops):
- New core fields `loot = {{item, chance}, ...}` (one independent `RandomDist` roll per entry, `UnitDropItem` on death, skipped for `def.preplaced` and hidden units) and `carry = {item, ...}` (slots given on respawn). The preplaced unit keeps its generated table, so it never double-drops. Data: Vulfern `I029 70, I029 50, I001 100`; Bernaoz `I029 100, I029 50 ×3`; Taro `I029 50/75/50/50/25, I019 100` (replaces its ad-hoc I019 code); Noaru `carry = {"I013", "I007"}` (not dropped on death by the engine, original or respawned); Amatista none. IDB/Trophy are type-based and already applied to respawns.
- Tests: `vulfern|bernaoz|taro|amatista|noaru_respawn_drops_loot` (first in `bosses.lua`: kill the preplaced boss with every roll forced to its item and IDB/Trophy off, respawn, kill, same item list; inventory checked for `carry`).
- Superseded 2026-11-30: `loot` moved out of `Boss.define` into `Drops` boss rows (`systems/drops.lua`), which roll for every kill of the bound unit; the same tests now force `Drops.random` and expect the whole row once per kill.

B5 as built (2026-11-30, branch `boss-mechanics`, from `design/boss_mechanics.md` step 1; autotests pass in game 2026-11-30):
- Core (`core/boss.lua`): `fight:onEnd(fn)` (cleanup run once on reset and death, after the timers stop, before units and effects; errors reported, the rest still run), `fight:cancel(timer)`, `fight:emit(what, data)` (events carry `data`), `fight.target` tracked for every bound boss by one `ATTACKED` handler (Askara, Cronk and Balar lost their copies, behaviour unchanged), `Boss.isPlayerHero`, `Boss.now`, `Boss.Fight` (the metatable, extended by `boss_fx.lua`).
- `core/boss_fx.lua`: `BossFx.circle/line/cone` (effect ring by default, image behind `BossFx.USE_IMAGES`), `fight:lightning`, `fight:textTag`, counted `fight:pause`, `fight:modifier` / `fight:shield` on one `Damage.onBefore` handler, `Boss.heroesIn`, `Boss.pickHeroes`, `Boss.hit` / `Boss.hitFlat` (share of max HP over `Boss.LANDED`). Every object is fight-owned through one generic registry and released by `fight:onEnd`; `BossFx.live(kind)` counts them for tests.
- `core/boss_geo.lua`: pure geometry, picks, pairs, absorb and reflect math. Plain tests `tests/boss_geo_test.lua`, `tests/boss_fx_test.lua` (stubbed engine: holds, modifiers, shields, beams, marks, tags, cleanup on reset and death); `tests/boss_test.lua` covers `onEnd`, `cancel` and the target.
- Engine-fact probes in `autotest/tests/engine_facts.lua` (`fact_image_circle`, `fact_pause_ex_nesting`, `fact_move_lightning`, `fact_set_xy_pathing_off_keeps_target`, `fact_elemental_landed_on_hero`) only log; their results decide `BossFx.USE_IMAGES` and `Boss.LANDED`.
- Autotest helpers: `BT_ExtraHero(type, x, y, {vulnerable, paused})`, `BT_MechanicsFight(id, quiet, overrides, fn)` (hero paused next to the boss, vulnerable but guarded: only scripted elemental hits land), `BT_Guarded` / `BT_GuardAll`, `BT_CheckShare`, `BT_DealtTo`, `BT_LiveFx`, `BT_WaitEvent`.
- Cospar and Askara rebuilt on it (`systems/bosses.md`).
- Cronk and Balar (branch `boss-mechanics-2`, on top of `boss-mechanics`; autotests pass in game 2026-11-30, visuals not reviewed) rebuilt on it as well. Toolkit additions: `BossFx.moveLine(mark, ax, ay, bx, by)` (re-lay a line mark, the hunt trail), `fight:slow{unit, by, seconds}` (counted move-speed slow with restore, live kind `slow`, `BossFx.slowed`), pure `BossGeo.reach(ax, ay, bx, by, step, blocked)` (leap landing before the first unwalkable sample). Pure boss rules (`Cronk.leapVictims`, `Cronk.packDeath` / `packRevive`, `Cronk.huntEvery`, `Balar.shellSize`, `shellText`, `avalancheCount`, `avalancheEvery`) are tested in `tests/boss_kits_test.lua`. Deviations from the spec: the leap path starts `pathWidth` past his center (a tank beside him is not on it) and a hero landed on is not also hit by the path; Frost Breath is skipped while a hunt runs; at most 2 revives per wave is a constant, not tuning; a shell phase firing during a shell is spent; `shellPerHero = 0` turns shells off for the tests of other mechanics; Glacial Shatter range 1500 is a constant.

Each block ends with build, `tools/test.py` and the autotests of the touched bosses green, docs and backlog updated.
