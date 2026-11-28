# Known bugs and debt

Found while documenting the code after the Lua conversion. Most are inherited from the original YDWE map; "Lua" marks problems that only exist or got worse in Lua mode. Details and more findings: the "Suspicious code" section of each `systems/*.md`.

## Open
Every bug from the first pass is fixed (see below). The "Suspicious code" sections of `systems/*.md` were written before these fixes and also list minor leaks (locations, effects, groups) and smells that are still open; check them against the code before acting.

## Decisions for the owner
- A01K Deception of Death: the tooltip says cooldown 18 s, the object data has 12 s (unchanged). A01K's scripted half of the damage and A016's heal amount ignore spell power, matching their tooltips' plain numbers (A016's heal still gets heal power through `Heal.apply`).
- A loaded profession hero still gets no profession skills until save v2 (block 9); `Professions.grantSkills(hero)` is ready for it.

## Open bugs
- wc3-forge v1.0.7 on the Windows machine has no object metadata: `objects_*_get` returns no fields, `objects_*_fields_meta` returns `[]`, `set_field` fails ("unknown field ... not in AbilityMetaData.slk"), and a `map_save` after any object edit rewrites `war3map.w3a`/`w3u`/`w3h` with field types guessed from the values (whole-valued reals and numeric names become integers). Block 7 therefore reverted its object deletions. Still to do once that is fixed: delete Padshii object data (H000; A04J, A04K, A04M, A04N, A04U, A04O–A04S, A04C; buffs B01D, B01E; keep B01B/B01C, used by A04E on H00M and A049 on Elfie; A04L is an unreferenced default spellbook) and drop the redundant `R000` requirement from A012, A01R, A00V, A017. Placed-unit edits are fine: the `units_delete` change to `war3mapUnits.doo` was verified to remove exactly one 111-byte record.

- Left open by block 10 (behaviour, not leaks; details in the "Suspicious code" sections): Noaru's Banish dummy is removed in the frame it is ordered, so Banish likely never lands; Noaru's 35 s bird loop overwrites a living bird; vote kick: `ORPGamer` name backdoor, kick needs exactly `players - 1` Yes votes. `ovo.lua` (rune puzzle) still uses locations and leaks one effect.

## Object data edits pending (wc3-forge)
Not done because wc3-forge here corrupts object data on save (see "Open bugs"). The strings live in `map/war3map.wts` (Ubertip = "Tooltip - Normal - Extended", one string per ability level).
- Skill tooltips (block 8, owner: skills grow only via books). In every string below replace the last line `|cffffcc00Grows every 5 levels. |r` with `|cffffcc00Upgraded with Spellbooks. |r`:

| Ability | Profession | TRIGSTR ids (Ubertip) |
|---|---|---|
| A01I Curse | Warlock | 3094, 3095, 3096, 3097 |
| A01J The magic of darkness | Warlock | 2886, 2887, 2888 |
| A01K The deception of death | Warlock | 2044, 2890 |
| A016 The magic of light | Enchantress | 3104, 3105, 4458, 4459 |
| A01O The flow of light | Enchantress | 2538, 2543, 2544, 2899 |
| A01P Magical gift | Enchantress | 2547, 2549 |

  Berserk (A012, A00V, A013) and Shaman (A00T, A01R, A017) tooltips have no such line.
- Owner question: the same "Grows every 5 levels." line is on abilities of professions that are not enabled yet and of other heroes: A008, A00Q, A015, A00S, A01A, A01B, A01D, A01C, A019, A014, A018, A01G, A01M, A00W, A009, A01H, A01E, A01F, A00R, A01N, A01L ("Grows every 10 levels." on the Padshii A04J, A04M, A04N, A04U, deleted with Padshii). Fix them when each profession is enabled, or all at once?
- Skill book items `I02Y` / `I035`: description and extended tooltip (TRIGSTR 5638/5639, 5642/5643) say "Only 1st professing classes" (typo); proposed "Only profession classes". Chat message TRIGSTR_5634 "Only for 1st professin classes!" → "Only profession heroes can use this Spellbook." (a `.wts` string, edit together with the above).

## Dead code
- GUI Unit Event / Bribe damage engine variables (`udg_UnitIndexEvent`, `udg_DeathEvent`, `udg_DamageEvent`, `udg_AfterDamageEvent`, `udg_DamageEvent*`, `udg_DamageType*`, `udg_UDex*`) the 7 `udg_heal_*`/`udg_regen_*` arrays and `udg_Recipe_ItemAmount_1..6` are still declared (the arrays because the generated `InitGlobals` writes them) but nothing reads them since blocks 3 and 5.

## Fixed during the refactor
- Skill books (block 8): each player has their own book dialog (a second player's book no longer rebuilt the first player's dialog), only the hero that used the book gains the level (it raised every hero of the player), candidates are that hero's profession skills (it listed the 6 Orc skills from `udg_SaveLoad_Abilities`, so Warlock and Enchantress could never use books), the ability's level count caps the tier, an unknown button no longer raises A02S, and the book comes back on Cancel, for base heroes and pets, and when no skill qualifies (it was lost).
- Professions (block 7): a data table replaces `Proff 1 Setup/Get` and the 10 disabled legacy triggers. The swap sets level and XP before moving the items, so items that need a higher level are no longer dropped, and items keep their slots; rejection messages go to the entering player, with one text each for wrong base hero, level and missing book (below level 10 used to be silent); pets and heroes that already have the profession are ignored in mentor rects; Warlock and Enchantress are obtainable; A01K deals the 150/200/250 its tooltip promises (the Death Coil base dealt half); A016 no longer damages computer-owned units or heals enemy players; Padshii's dead triggers, globals and preplaced unit are gone.
- Craft (block 5): recipes are `RECIPES` rows in `systems/craft.lua`, validated at load and init, instead of 6 parallel `udg_Recipe_*` arrays where a gap silently ended the scan. After a nested craft (the result completes another recipe) the outer scan no longer continues with its stale item-type list: every pass rescans the slots. The pet's open bag counts and pet pickups craft into the hero (owner decision); the result is created at the hero's feet and stays there when the hero is full (the old code created it at (0, 0) before adding it); the dead `ConditionalTriggerExecute(gg_trg_Recipe_Engine)` on a nil trigger is gone.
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
