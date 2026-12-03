# Restoria ORPG: code architecture

Start here. This file maps the code; `systems/*.md` describe each area in depth; `backlog.md` lists known bugs.

## Origin
The map was built in YDWE (a Windows-only World Editor fork) as GUI triggers plus vJASS libraries, compiled by JassHelper to JASS, then transpiled to Lua by wc3-forge and hand-fixed. Consequences that shape every file:
- Each original GUI trigger is a block headed `-- Trigger: <Name>` with `Trig_<Name>Conditions/Actions` and `InitTrig_<Name>`.
- YDWE GUI "local variables" live in the `YDLOC` hashtable keyed by `GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step` and magic hex keys (see `systems/libs.md`, "YDLOC").
- vJASS structs are flattened into arrays and `s__Struct_method` functions, with `sc__`/`sa__`/`st__` dispatch shims.
- The original sources stay readable in `source/` (vJASS libraries and per-trigger JASS) for comparison.

## Build pipeline
| Step | Tool |
| --- | --- |
| Concatenate `src/` in `src/build_order.txt` order into `map/war3map.lua`, prefixed with `-- WC3FORGE_PRESERVE_SCRIPT` | `tools/build.py` |
| Syntax check | `luac -p` (run by build) |
| Undefined globals and dangling `ExecuteFunc("name")` against the WC3 API list in `tools/api/wc3_globals.txt` | `tools/lint.py` (run by build) |
| Prove a pure refactor equivalent | `tools/compare_scripts.py old.lua new.lua` |
| Map an in-game error line back to `src/` | `tools/where.py` |
| Plain-Lua tests of engine-independent code (variable events, safe callbacks, core `Events`/`Spells` dispatch, `Damage` engine (handler order, amount changes, nesting, depth guard), `Items` dispatcher (validation order, slot rules, bag switch suppression, binding sweep), `Professions` (table validation, checks, swap order, skill levels, tier-2 lineage and K/U levels on fixture rows), `SkillBooks` (candidates by tier, skill tier and max level, per-player dialogs, refunds, tier-2 learn books), `SkillScaling` (rows, tier-2 curve, stat sources), skill helpers (`tests/skill_helpers_test.lua`: targets, marks, deltas, dash, zones, channel, dummy cast with fake timers; `tests/unit_deltas_test.lua`: attack cooldown, base damage and move speed fields), `DeadlyWayCreeps` (type table validation, chain steps, frenzy stacks, mend threshold and target, wail scaling), `Boss` (state machine, leash timing, once-only phases, stale waits, cleanup, respawn rebinding), `Drops` (table validation, pick one/each rolls, death handler, maker entries), save codec and save/load flow with mocked natives; Python: profession hero stats against the template in `war3map.w3u` (`hero_stats_test.py`), objedit, mpq, item rules) | `python3 tools/test.py` |
| Read, diff and edit object data (`war3map.w3a/w3u/...`) and `war3map.wts` texts with types preserved (see `tools.md`) | `tools/objedit.py` |

## Directory map (`src/`)
| Path | Contents | Doc |
| --- | --- | --- |
| `core/` | Hand-written runtime fixes for Lua mode: `DEV_MODE` switch, variable-event shim, pcall-guarded callbacks with in-game error reporting (`SafeCall`), boolexpr cache, safe `StartTimerBJ`, deferred library handles, `UnitAlive`. Core APIs for new code: `Events` (`events.lua`), `Spells` (`spells.lua`), the damage engine `Damage` (`damage.lua`), `Stats` (attack damage; spell/heal power recomputed from the hero's items), `Heal` (scripted heals with heal power and green `+N`), `Boss` (`boss.lua`: boss definitions, fight state and fight-owned handles, leash, once-only phases, respawn). Skill helpers (tier-2 kits, also usable by bosses): `Clock`, `Targets` (units near a point or a segment, sorted), `SkillMarks` (per-target marks and stacks with owner and expiry), `UnitDeltas` (tracked armor / max life / attack cooldown / base damage / move speed changes), `Dash`, `Zones` (timed circles, wards, scaled summons), `DummyCast` (`h01T`), `Channel` (ticks while a channel holds), `Cast` + `CastBar` (cast time with a cast bar for `ANcl` skills, `Spells.onCast`; `CastBar.overhead` bars for boss windups); API in `systems/heroes.md`, "Skill helpers" | `style.md`, `systems/libs.md` |
| `globals/gui_variables.lua` | All `udg_*` GUI variables (declared nil/defaults; `InitGlobals` fills them) | — |
| `generated/` | Machine output; do not hand-edit except to fix a real bug: `gg_*` handle variables, JassHelper globals and struct init, `InitGlobals`, preplaced units/items/destructables/regions, unit drop tables of four preplaced non-boss units (the boss tables were removed for `Drops`) | — |
| `libs/` | vJASS libraries: YDWE helpers and YDWE save/load hashtables, PK framework (custom stats, test commands, map init), Table, TimerUtils, UnitDex, Inventory/Bag/FullInventory, OrderIds/OrderType, PlayerUtils, VectorT, event registration helpers | `systems/libs.md` |
| `world/` | Weather, ambient effects; `DeadlyWayCreeps` (`deadly_way_creeps.lua`: the five Deadly Way creep behaviours, driven by a unit type table that stays empty until the object pass) | `systems/quests_and_world.md` |
| `game/` | Intro and info board, multiboard, player events (difficulty: `core/difficulty.lua`) | `systems/quests_and_world.md` |
| `commands/` | Chat commands (owner `-aloha` set, player commands, `-atk` debug) | `systems/heroes.md` |
| `heroes/` | Hero pick, professions (`Professions`: tier-1 and tier-2 data rows, swap flow with kept/upgraded skills, mentor chain, skill grant), respawn, pet, per-hero spells, profession skill formulas (`SkillScaling` rows + `spells/profession_skills.lua`), STR passives (`HeroPassives`) | `systems/heroes.md` |
| `quests/` | Quest framework setup, legacy quests 1–7 and 9, `QuestKit` (data-driven quests with kill, visit and collect objectives, `minLevel`, item roll on turn-in, chain passes and zone waits; Middlestone, Frozen Valley, Bandit Camps and Deadly Way rows; personal objectives), `Chain` (`chain.lua`: boss chain steps, trophies, zone gates that open on the opening quest and gate the teleport buttons), `Tier2Quests` (personal tier-2 transition quests, the gate of every tier-2 profession), secrets, Azus buff | `systems/quests_and_world.md` |
| `bosses/` | Vulfern and Bernaoz (`Boss.define` entries), Taro'zulag, Amatista and Noaru (`sovuh.lua`) (`Boss.define` entries), Ovo; Grif (`grif.lua`, optional until placed) with its pure rules `grif_rules.lua` (`GrifRules`: bind count, circles, cadences, bind tick, pool cap) | `systems/bosses.md` |
| `systems/` | `Items` (single item pickup/drop dispatcher, binding, equipment rules), save/load, bag, item drops (`Drops`: creep rows per zone and boss rows, validated at load and init, maker hook for generated items), item sets, exp/gold (`ExpGold`: bounty brackets as data, exclusion set), spell power, creep respawn (`CreepRespawn`: slot hand-off along creep chains, helper types), craft (`Craft`: recipe data, hero + pet open bag matching), teleport, damage text, skill books (`SkillBooks`: book tiers, per-player dialog, refunds), vote kick | `systems/game_systems.md` |
| `main/` | `trigger_init.lua` (every `InitTrig_*` call and init-time triggers), player slots/teams, `main`, `config` | — |

## Startup order
`main()` in `src/main/main.lua`:
1. `CreateLibraryHandles()` — hashtables, groups, triggers the libraries need (never create them at file root).
2. Camera bounds, environment, regions, destructables, items, preplaced units.
3. `InitBlizzard()`.
4. JassHelper struct init (`jasshelper__initstructs*`), then library initializers via `ExecuteFunc`: Ascii, TimerUtils, YDWE save/load system, `PK_MapInit`.
5. `InitGlobals()`, `Events.init()` (creates the triggers for handlers queued so far), `Damage.init()` (damage engine), `InitAtkDebugCommand()`, `InitCustomTriggers()` (all `InitTrig_*`, `Items.init()`), `RunInitializationTriggers()`.
6. Zero-second timers: UnitDex indexes preplaced units, OrderType init, `PK_AfterStart`.

Details and the struct `onInit` order: `systems/libs.md`, "Init sequence".

## Adding code
- Follow `style.md`. React to unit events, chat and spells through `Events.onUnit`, `Events.onPlayerChat` and `Spells.register` (`src/core/`) instead of new triggers; deal damage with `Damage.deal`, react to damage with `Damage.onBefore` / `Damage.onAfter`, heal with `Heal.apply`, read spell/heal power with `Stats.get` and attack damage with `Stats.attackDamage`.
- New system: a file under the matching folder, listed in `src/build_order.txt`; its init function called from `src/main/trigger_init.lua` (or `main` if it must run earlier).
- Prefer plain Lua: locals, closures, tables keyed by handles. Do not extend the YDLOC pattern or add new `udg_` variables for Lua-only code.
- Never iterate a table with `pairs` where the order affects game state (desync); use arrays and `ipairs`.
- Never create handles at file root.
- Items: react to inventory changes with `Items.onChanged(function(unit) end)` (after validation, craft and derived stats); bind with `Items.bind(item, player)`, read with `Items.ownerOf(item)`; a new equipment or hero-only rule is a row in `systems/items.lua`, a new recipe a row in `RECIPES` (`systems/craft.lua`). Never add another pickup/drop trigger.
- Damage: deal it with `Damage.deal`; react with `Damage.onBefore` (may change `event.amount`), `Damage.onFinal` (runs after every `onBefore`: floors and caps) / `Damage.onAfter`, which get `{source, target, amount, kind, isAttack, isSpell}` (`systems/libs.md`, "core/damage.lua").

## Lua-mode risks still in the code
- `GetHandleId` values are recycled at garbage-collection time, which can differ between players; hashtables keyed by handle ids (YDLOC, Table, TimerUtils; item sets and spell power until blocks 6 and 2) can return stale data on one client (the autotest saw no reuse within 2 s, and map code cannot force a collection: `collectgarbage` is nil). Replace them system by system when rewriting.
- `ExecuteFunc` only resolves global functions; keep its targets global.
