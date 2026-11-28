# Known bugs and debt

Found while documenting the code after the Lua conversion. Most are inherited from the original YDWE map; "Lua" marks problems that only exist or got worse in Lua mode. Details and more findings: the "Suspicious code" section of each `systems/*.md`.

## Open
Every bug from the first pass is fixed (see below). The "Suspicious code" sections of `systems/*.md` were written before these fixes and also list minor leaks (locations, effects, groups) and smells that are still open; check them against the code before acting.

## Decisions for the owner
- Heal printer (`systems/heal_printer.lua`, floating heal numbers) was never switched on in the original: `Heal Configuration` has no event and is not run at init, and its damage adjust triggers are disabled and listen to Bribe's GUI damage engine variables instead of the PK engine. Enabling it means bridging it to UnitDex and PK damage events and accepting a 0.05 s loop over all units.

- Taro'zulag phase 1 (`TaroZulagStart`, taunt plus first add wave at life < 2900) never fires: the boss has 2515 max HP, so its life never crosses 2900. Same in the original. Phases 2 (< 1750) and 3 (< 850) work. Pick a new threshold (e.g. 90 % of max HP) or raise the boss HP.

- Padshii (Fallen, `H000`), MagTmi (`A01K`) and Volwebnica (`A016`) skills are not obtainable by any unit, item or script, and Padshii's on-hit logic waits on `udg_GDD_Event`, which nothing sets. Looks like unfinished heroes: finish or delete.

## Dead code
- 10 of 12 profession triggers are disabled in the original as well.
- `PKG_DE_DmgEvTimer` / `PKG_DE_DamageEventAOEGroup` are never created (nil, as `null` in the original).

## Fixed during the refactor
- Found by the in-game autotests: (Lua) every damage spell printed `Lua error` because the PK engine called `StringHash(nil)` outside a damage event; (Lua) no save code loaded in game because WC3 Lua integers are 32-bit and the codec's `0xFFFFFFFF` overflow guard became `-1`; after `-load` the pet did not follow (`udg_PetShow` written at `pid - 1`).
- Save/load rewritten (`systems/save_load/`): new tamper-proof, name-bound code format with version and 32-bit-safe checksum, saves XP inside the level and item charges, includes the items the old list missed, binds bag items to the right player, and validates every loaded value.
- Deleted the 8 `Quest * Old` triggers, which were disabled at init and never enabled.
- `-clear` clears only the caller's chat; profession errors go to the player who walked in.
- Repeatable quests 8, 10 and 11 replace their F9 quest log entry instead of adding a new one each cycle.
- Quest 5 keeps the caster and target across its 2 s wait, completes only once, and no longer leaks two forces per cast.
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
