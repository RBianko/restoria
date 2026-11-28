# Known bugs and debt

Found while documenting the code after the Lua conversion. Most are inherited from the original YDWE map; "Lua" marks problems that only exist or got worse in Lua mode. Details and more findings: the "Suspicious code" section of each `systems/*.md`.

## Open
Every bug from the first pass is fixed (see below). The "Suspicious code" sections of `systems/*.md` were written before these fixes and also list minor leaks (locations, effects, groups) and smells that are still open; check them against the code before acting.

## Decisions for the owner
Both items below were decided on 2026-11-28 and are scheduled in `roadmap.md` (heal numbers ON: block 3; Padshii deleted, MagTmi/Volwebnica become the Warlock/Enchantress professions: block 7).

- Padshii (Fallen, `H000`), MagTmi (`A01K`) and Volwebnica (`A016`) skills are not obtainable by any unit, item or script, and Padshii's on-hit logic waits on `udg_GDD_Event`, which nothing sets. Looks like unfinished heroes: finish or delete.

## Open bugs
- Profession swap (`heroes/professions.lua`, `Proff 1 Get`) gives the old items to the new hero before restoring its XP, so the level 1 hero drops every item that needs a higher level (seen in `stats_profession_swap`: I00H, level 5, falls to the ground). Inherited (the old Item Lvl trigger did the same). Block 7: restore XP before moving the items.

- Left open by block 10 (behaviour, not leaks; details in the "Suspicious code" sections): Noaru's Banish dummy is removed in the frame it is ordered, so Banish likely never lands; Noaru's 35 s bird loop overwrites a living bird; vote kick: `ORPGamer` name backdoor, kick needs exactly `players - 1` Yes votes. `ovo.lua` (rune puzzle) still uses locations and leaks one effect.

## Dead code
- 10 of 12 profession triggers are disabled in the original as well.
- GUI Unit Event / Bribe damage engine variables (`udg_UnitIndexEvent`, `udg_DeathEvent`, `udg_DamageEvent`, `udg_AfterDamageEvent`, `udg_DamageEvent*`, `udg_DamageType*`, `udg_UDex*`) and the 7 `udg_heal_*`/`udg_regen_*` arrays are still declared (the arrays because the generated `InitGlobals` writes them) but nothing reads them since block 3.

## Fixed during the refactor
- Heals (block 3): one `Heal.apply` replaces the Bribe Heal Event (dead 0.05 s polling loop, disabled adjust triggers, `udg_NextHeal*` + `gg_trg_Heal_Unit`); every scripted heal (High Elf A000, A016, A01K, pet potion, Amatista life steal, Noaru bird) now shows a green `+N` of the actually healed amount and applies the source's heal power. The unused `YDHT` hashtable is gone.
- Boss and pet behaviour (after block 10): a respawned Taro'zulag drops the I019 gate key like the preplaced one; a stale egg-cycle wait from a reset Amatista fight no longer starts a second cycle in the next fight; Amatista's Ensnare only targets enemies that exist (no nil targets with fewer than 4); `Vulfern1` retargets only living enemy units of user players (not itself or neutrals); pet "afraid" triggers react only to the hero and the pet, not to every unit of the owner; the pet town portal teleports on `SPELL_EFFECT`, so a cancelled cast does nothing; vote kick counts only exact `-yes` / `-no` (`-normal` was a No vote).
- Leak cleanup (block 10): pet, hero pick and hero respawn, creep respawn init, quests (forces per message, reward/effect locations, beorn blood effects), NecromsSpell/PetsStayNear, bosses (Vulfern group + location on every attack, Taro'zulag adds, Amatista and Noaru locations, groups, effects, Ensnare dummies), teleport and vote kick now use coordinates, local groups and forces and destroy their effects. Small fixes found on the way: the Amatista web effect stayed in the arena after a reset; Amatista's poison spawned its dummy at (0, 0) when no enemy was in the arena; the pet town portal destroyed whatever effect was created last; the Load Zone teleport never set the camera distance (it read `GetTriggerUnit()` in a dialog event); vote kick created a new multiboard per vote instead of updating the vote board.
- Item sets (block 6): tiers are recomputed from the distinct set items on the hero instead of +1/-1 stacks per pickup event in a hashtable keyed by handle id, so duplicate pieces and pet-carried pieces no longer count; dropping one of two sets that share A02V (Bandit, Huntress) no longer strips the bonus the other still grants; a set losing its tier no longer removes the A02V that the I01Q item itself gives; the asymmetric buff key (tooltip removed and re-added at the first piece) is gone.
- Spell/heal power (block 2): recomputed from the hero's slots instead of added/subtracted per event into `YDHT[GetHandleId(unit)]`, so recycled handles, missed or doubled events cannot leave stale values; pets no longer accumulate power.
- Items (block 4): one dispatcher replaces 10 pickup/drop triggers. Validation runs before craft, so a rejected item (bound to another player, level too high, slot taken, wrong hero) no longer completes a recipe, and only the first failing check shows its message. Bag switches no longer re-run validation, craft or gold coin. Partial charge stacking no longer creates charges (3 + 3 at limit 5 gave 5 + 2, now 5 + 1). Item binding is a Lua table keyed by the item object, swept of removed items, instead of a never-flushed hashtable keyed by handle id; a nested craft can no longer bind the wrong result through the shared `udg_IB_Item`.
- Attack damage (`Stats.attackDamage`, block 1): only real attack-bonus abilities count (the old helper read `ABILITY_ILF_ATTACK_BONUS` from every ability: +6 from `AInv`, +606 with `ratc`), and the primary attribute is no longer added twice (`BlzGetUnitBaseDamage` already includes it). Mana Strike and `-atk` now match real attacks.
- Damage engine (block 1): the PK/Bribe engine is replaced by `core/damage.lua`; it no longer depends on the damage printer's no-op trigger to boot, has no `antiRecursion` lock that could stay set, and no nil AOE group/timer.
- Taro'zulag phase 1 fires at 90 % of max HP (`TaroZulag_Phase1Threshold`); the original 2900 was above the boss's 2515 max HP, so it never fired (owner decision 2026-11-28).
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
- Unit custom value is owned by UnitDex alone: creep respawn keeps its slot in `CreepRespawnSlot[unit]`.
- Boss respawn: the death listener restarts the timers the respawn triggers watch; a respawned Taro'zulag becomes `gg_unit_n00N_0152` and gets its phase triggers re-armed (`TaroZulag_ArmPhases`).
- PK test commands and `-atk` only run when `DEV_MODE` (`src/core/config.lua`) is true; `-g `/`-l ` need a space so `-gameinfo`/`-getname`/`-load` no longer zero gold; `-ci`/`-cu` spawn at the selected unit instead of the local camera (desync).
- Inventory slot search and save code decoding looped forever in Lua where JASS hit the op limit.
- Handles created at script root, silent thread death on Lua errors, Condition/Filter leaks, `StartTimerBJ` desync (`src/core/`).
