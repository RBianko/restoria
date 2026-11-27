# Known bugs and debt

Found while documenting the code after the Lua conversion. Most are inherited from the original YDWE map; "Lua" marks problems that only exist or got worse in Lua mode. Details and more findings: the "Suspicious code" section of each `systems/*.md`.

## Breaks gameplay or multiplayer
| # | Issue | Where | Doc |
| --- | --- | --- | --- |
| 1 | PK test commands are on for every player from the start: gold, items, invulnerability, full map vision. `-ci`/`-cu` read the local camera, so they desync. The `-g` prefix also catches `-gameinfo`/`-getname`/`-gold` and sets gold to 0 | `libs/pk/map_init.lua` (test command setup), `libs/pk/test_commands.lua` | libs, heroes |
| 2 | Boss respawn never fires: the listener stores a fresh `CreateTimer()` in the variable while the respawn triggers watch the timer created in `InitGlobals`; every kill also leaks a timer | `systems/creep_respawn.lua` (`Resb RB Lisener`, `Resp *`) | bosses |
| 3 | Unit custom value has three writers: UnitDex, the PK damage engine's own indexer, and creep respawn (slot number). Ids collide; a hero or boss death can respawn an unrelated creep slot; Inventory/Bag use custom value as struct id | `libs/unit_dex.lua`, `libs/pk/damage_engine.lua`, `systems/creep_respawn.lua` | libs, game_systems |
| 4 | Unit Event never fires (`udg_UnitIndexEvent` is never set), so `udg_DeathEvent` and the heal printer's add/remove triggers are dead | `libs/unit_event.lua`, `systems/heal_printer.lua` | libs |
| 5 | Save/load: value 51 encodes to an empty string and shifts every later field; a length is passed where `SubString` expects an end index; on save, bag items get bound to a nil owner and become unpickable; checksums rely on 32-bit overflow (Lua) | `systems/save_load/*`, `systems/equipment.lua` | game_systems (full spec) |
| 6 | `Leave` destroys `bj_lastCreatedGroup`, a Blizzard group created at script root (Lua: GC desync risk); `Party` leaks two locations per player pair every 3 s | `game/player_events.lua` | quests_and_world |
| 7 | Instance boss reset is unreliable: `onDied` is disabled and never enabled; Amatista's evade kills the egg and restarts the egg cycle; Noaru's evade kills the owl after a full heal (−150 HP); Noaru's ultimate counts overworld creep deaths | `bosses/amatista.lua`, `bosses/sovuh.lua` | bosses |
| 8 | Bernaoz's vampiric aura is removed in the same frame it is added, then the shared `udg_TimerGlobal[1]` is destroyed | `bosses/bernaoz.lua` | bosses |

## Wrong values or broken features
| # | Issue | Where | Doc |
| --- | --- | --- | --- |
| 9 | Quest reward item 4 of Q6/Q7 is written to index 0 (`udg_Quest_Index[udg_RandomNumber]` instead of `udg_Quest_Number`) | `quests/setup.lua` | quests_and_world |
| 10 | Nature Strike: stat sum uses STR twice and ignores INT, multiplier stuck at 1.0, projectile delay always 0, timer leaks | `heroes/spells/elf.lua` | heroes |
| 11 | `-d<slot>` (delete item) can never match | `commands/player.lua` | heroes |
| 12 | Quest 5 kills `GetSpellTargetUnit()` after a 2 s wait; repeated casts can complete twice | `quests/q04_06_beorn.lua` | quests_and_world |
| 13 | Padshii, MagTmi and Volwebnica skills are unreachable, and Padshii's on-hit logic waits on `udg_GDD_Event`, which nothing sets | `heroes/skills/*` | heroes |
| 14 | Repeatable quests Q8/Q10/Q11 add a new F9 quest entry every cycle | `quests/q08_poison.lua`, `quests/q10_11_sovuhi.lua` | quests_and_world |
| 15 | `-clear` clears chat for everyone; profession errors go to Player(0) instead of the player | `commands/player.lua`, `heroes/professions.lua` | heroes |

## Dead code
- 8 `Quest * Old` triggers are disabled at init and never enabled.
- 10 of 12 profession triggers are disabled in the original as well.
- `PKG_DE_DmgEvTimer` / `PKG_DE_DamageEventAOEGroup` are never created (nil, as `null` in the original).

## Fixed during the refactor
- Inventory slot search and save code decoding looped forever in Lua where JASS hit the op limit.
- Handles created at script root, silent thread death on Lua errors, Condition/Filter leaks, `StartTimerBJ` desync (`src/core/`).
