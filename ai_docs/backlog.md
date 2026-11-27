# Known bugs and debt

Found while documenting the code after the Lua conversion. Most are inherited from the original YDWE map; "Lua" marks problems that only exist or got worse in Lua mode. Details and more findings: the "Suspicious code" section of each `systems/*.md`.

## Breaks gameplay or multiplayer
| # | Issue | Where | Doc |
| --- | --- | --- | --- |
| 5 | Save/load: value 51 encodes to an empty string and shifts every later field; a length is passed where `SubString` expects an end index; on save, bag items get bound to a nil owner and become unpickable; checksums rely on 32-bit overflow (Lua) | `systems/save_load/*`, `systems/equipment.lua` | game_systems (full spec) |

## Wrong values or broken features
| # | Issue | Where | Doc |
| --- | --- | --- | --- |
| 12 | Quest 5 kills `GetSpellTargetUnit()` after a 2 s wait; repeated casts can complete twice | `quests/q04_06_beorn.lua` | quests_and_world |
| 13 | Padshii, MagTmi and Volwebnica skills are unreachable, and Padshii's on-hit logic waits on `udg_GDD_Event`, which nothing sets | `heroes/skills/*` | heroes |
| 14 | Repeatable quests Q8/Q10/Q11 add a new F9 quest entry every cycle | `quests/q08_poison.lua`, `quests/q10_11_sovuhi.lua` | quests_and_world |
| 15 | `-clear` clears chat for everyone; profession errors go to Player(0) instead of the player | `commands/player.lua`, `heroes/professions.lua` | heroes |

## Decisions for the owner
- Heal printer (`systems/heal_printer.lua`, floating heal numbers) was never switched on in the original: `Heal Configuration` has no event and is not run at init, and its damage adjust triggers are disabled and listen to Bribe's GUI damage engine variables instead of the PK engine. Enabling it means bridging it to UnitDex and PK damage events and accepting a 0.05 s loop over all units.

## Dead code
- 8 `Quest * Old` triggers are disabled at init and never enabled.
- 10 of 12 profession triggers are disabled in the original as well.
- `PKG_DE_DmgEvTimer` / `PKG_DE_DamageEventAOEGroup` are never created (nil, as `null` in the original).

## Fixed during the refactor
- Nature Strike deals (STR + AGI + INT) x (0.8 + 0.2 x level) x spell power, matching its 1.0–1.8 tooltip, after a projectile delay of distance / 800; the leaking timer is gone.
- Instance bosses (Amatista, Noaru): the hero count is recounted from living user heroes in the arena (`CountHeroesInArena`) on enter, leave and death instead of a drifting +1/-1 counter, hero death now counts, nothing resets after the boss died, the reset no longer restarts Amatista's egg cycle or costs Noaru 150 HP, Noaru's ultimate only counts adds that die in the arena, delayed teleports and add waves stop after a reset or death, and the debug texts are gone.
- Removed Unit Event (`libs/unit_event.lua`): it never ran (no GUI Unit Indexer in the map) and was configured with `A002`, which in this map is Lightning Shield (item), so enabling it would have given every unit that ability.
- Bernaoz keeps the vampiric aura A03Q for 9 s after casting A03P (a recast extends it) and no longer destroys the shared `udg_TimerGlobal[1]`.
- 15 GUI sites destroyed `bj_lastCreatedGroup` (a Blizzard root group) instead of the group a YDWE helper returned, which leaked; they now destroy the real group. `Party` no longer leaks two locations per player pair every 3 s.
- Quest 6/7 reward item 4 is stored under the quest's index.
- `-d<1..6>` deletes the item in that slot from the player's own selected units.
- Unit custom value is owned by UnitDex alone: the PK damage engine keeps its index in `PKG_DE_IndexOf[unit]` and creep respawn its slot in `CreepRespawnSlot[unit]`.
- Boss respawn: the death listener restarts the timers the respawn triggers watch; a respawned Taro'zulag becomes `gg_unit_n00N_0152` and gets its phase triggers re-armed (`TaroZulag_ArmPhases`).
- PK test commands and `-atk` only run when `DEV_MODE` (`src/core/config.lua`) is true; `-g `/`-l ` need a space so `-gameinfo`/`-getname`/`-load` no longer zero gold; `-ci`/`-cu` spawn at the selected unit instead of the local camera (desync).
- Inventory slot search and save code decoding looped forever in Lua where JASS hit the op limit.
- Handles created at script root, silent thread death on Lua errors, Condition/Filter leaks, `StartTimerBJ` desync (`src/core/`).
