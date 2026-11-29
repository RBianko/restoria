# Roadmap: core systems before new content

Agreed with the owner on 2026-11-28. Goal: rewrite the systems new content builds on (damage, stats, heals, inventory, craft, sets, professions, skill books, save/load) as readable, tested Lua, so new skills, items, sets and professions are data entries, not new triggers. One block per session; tick it off here, update `handoff.md`, keep the system docs current.

Status legend: `[ ]` open, `[~]` in progress, `[x]` done.

## Principles (apply to every block)
- **Rewrite a system when a block touches it, never "as we go" elsewhere.** `src/generated/` (preplaced units, regions, items, init globals) stays machine output.
- **Style.** One module table per system (`Damage`, `Stats`, `Heal`, `Professions`...), `local` everything else, data in tables (`Recipes = { {result = "I01E", needs = {...}} }`), plain `for` loops, closures instead of YDLOC "locals", no new `udg_*` or `gg_trg_*` for Lua-only code. WC3 native names stay as they are (that is the engine API).
- **State keyed by the Lua object**, e.g. `stats[unit]`, cleared on UnitDex deindex. No new hashtables keyed by `GetHandleId`.
- **Recompute, don't add/subtract.** Derived values (spell power, set tiers) are recomputed from what the unit holds now, so no drift from missed or doubled events.
- **One owner per event.** A single item pickup/drop dispatcher calls systems in a defined order instead of 10 independent triggers.
- **Multiplayer.** No `GetLocalPlayer` branches that change game state; per-player UI state (dialogs) lives in per-player tables; no `pairs` where order matters.
- **Tests.** Pure logic gets plain-Lua tests in `tests/`; engine behaviour gets an in-game autotest in `autotest/tests/`. A block is done when its tests pass, `--fast` autotests pass, and the docs are updated.

## Order
| # | Block | Est. | Depends on |
|---|---|---|---|
| 0 | Foundation: style guide, core APIs, engine facts | 1 session | — |
| 1 | Damage and attribute damage | 1–2 | 0 |
| 2 | Spell power and heal power (`Stats`) | 1 | 0, 4a |
| 3 | Heals and floating heal numbers | 1 | 1, 2 |
| 4 | Inventory, pickup pipeline, equipment | 2 | 0 |
| 5 | Craft | 1 | 4 |
| 6 | Item sets | 1–2 | 4 |
| 7 | Professions (incl. Warlock, Enchantress; delete Padshii) | 2 | 1, 2, 9a |
| 8 | Skill books and dialogs | 1 | 7 |
| 9 | Save/load v2 (profession, ability levels) | 1 | 7, 8 |
| 10 | Leak cleanup in untouched systems | per system | — |

Blocks 4a (dispatcher only) and 9a (format design only) are small slices pulled forward where noted.

---

## [x] 0. Foundation
Done 2026-11-28: `style.md`, `src/core/{events,spells,damage,heal,stats}.lua`, `tests/core_events_test.lua`, `autotest/tests/{core_events,engine_facts}.lua`; facts in `systems/libs.md`. New finding for block 1: `UnitBonusAttackDamage` overcounts (`backlog.md`).

- Write `ai_docs/style.md`: the principles above with a before/after example (Stunning Strike).
- Core modules in `src/core/`:
  - `Events.onUnit(event, handler)` / `Events.onPlayerChat(...)`: one registration point, pcall-guarded.
  - `Spells.register(abilityId, function(caster, target, level, x, y) ... end)` on `SPELL_EFFECT`.
  - Thin facades to fill in blocks 1–3: `Damage`, `Heal`, `Stats`.
- Autotests that settle the engine facts the surveys could not verify (results go into `systems/libs.md`, "Lua runtime facts"):
  - does `RemoveItem` fire `EVENT_PLAYER_UNIT_DROP_ITEM`? does `RemoveUnit` fire drop/death?
  - do triggers on the same event fire in registration order?
  - `GetTriggerEventId() == EVENT_...` equality in Lua;
  - are handle ids recycled after `RemoveUnit` / `RemoveItem`?
  - do `IsUnitInGroup(u, nil)`, `GroupAddUnit(nil, u)`, `TimerStart(nil, ...)` throw?
  - does `BlzGetUnitAbilityByIndex` list item abilities? does `BlzGetUnitArmor` include bonus armor?
- Fix stale doc lines: `backlog.md` heal printer line (Heal Configuration does run at init), `game_systems.md` pickup order (recipe runs 2nd, not last) and `libs/unit_event.lua` mention, `libs.md` Suspicious 1 and 6 (fixed).

## [x] 1. Damage and attribute damage
Done 2026-11-28: `core/damage.lua` engine on `EVENT_PLAYER_UNIT_DAMAGED` (PK engine, `core/hero_stats.lua` deleted), `Stats.attackDamage`/`attackBonus`/`primaryAttributeDamage`, 5 spells and the printer ported, `tests/core_damage_test.lua`, `autotest/tests/damage.lua`. Mana Strike is lower: attack damage no longer double-counts the primary attribute or counts non-attack abilities. The "map constant" for attribute damage turned out to be already applied by the engine (`BlzGetUnitBaseDamage` includes it).

Today (`libs/pk/damage_engine.lua`, `core/hero_stats.lua`): PK engine with spell detection through `pa17`, type strings `"physical"`/`"elemental"`, nested-damage stack.
- Problems:
  - the engine boots only because the damage printer's no-op trigger calls `PK_DE_DamageEvent`; deleting it kills all damage events;
  - `antiRecursion = true` can lock the engine forever (flag cleared only when the modifier event fires);
  - AOE/level tracking uses a group and timer that are never created (nil);
  - attribute damage hardcodes 0.5 instead of the map constant;
  - lots of dead state.
- Do:
  - `Damage.deal(source, target, amount, kind)` with `kind` = `Damage.PHYSICAL` / `Damage.ELEMENTAL` (/ future kinds);
  - `Damage.onBefore(handler)` (may modify the amount) and `Damage.onAfter(handler)` with an event object `{source, target, amount, kind, isSpell, isAttack}` instead of globals;
  - explicit engine init from `main`;
  - drop the recursion lock in favour of a depth guard;
  - remove the AOE/level machinery unless a consumer appears;
  - attribute damage helpers in one place (`Stats.attackDamage(unit)`);
  - port the 5 spells and the damage printer to the new API.
- Tests:
  - in game: physical vs elemental amounts against armor types (map constants: NORMAL ×0.85/×0.75 on armor 5/6, MELEE ×0.90 on armor 5);
  - nested damage (damage inside `onBefore`) restores the outer event;
  - normal attack sets `isAttack`;
  - printer shows the final amount;
  - existing spell formula tests.

## [x] 2. Spell power and heal power (`Stats`)
Done 2026-11-28: `Stats.define` rows in `systems/item_stats.lua` (same values), `Stats.get` sums the hero's 6 slots (plus `Stats.addSource`), refreshed by the `Items` dispatcher before `onChanged` with the dropped item skipped (it is still in its slot during the drop event), cache per unit object cleared on deindex; pets and non-hero units read 0. `SpellPower_OnItem`, `SP_Init` and every YDHT row are gone; High Elf Heal reads `Stats.get(..., "healPower")`. Tests: `tests/stats_test.lua`, `autotest/tests/stats.lua`. Profession swap drops items the new level-1 hero cannot hold yet (pre-existing, `backlog.md`, block 7).

Was (`systems/spell_power.lua`): item-only values in `YDHT[itemType]`, added/subtracted on pickup/drop into `YDHT[handleId]`.
- Problems:
  - drift when a recipe or stack `RemoveItem`s an item inside the pickup event (for example recipe 13 consumes I00B, heal power .10);
  - closed pet bags and the pet count via re-fired drop/pickup;
  - rows never flushed (stale on recycled handles).
- Do:
  - `Stats.define(itemId, {spellPower = .10, healPower = .05, ...})` data table;
  - `Stats.get(unit, "spellPower")` recomputed from the unit's 6 slots (plus future ability/set sources) when the dispatcher reports an inventory change;
  - only the hero counts;
  - cleared on deindex.
- Tests (in game): pick up/drop, duplicates, bag switch on the pet, profession swap, load, recipe consuming an SP item.

## [x] 3. Heals and floating heal numbers (owner: ON)
Done 2026-11-28: `core/heal.lua` `Heal.apply(source, target, amount)` heals `amount × (1 + healPower of source)` (non-hero or nil source: no bonus; dead target: skipped), capped at max life, prints a green `+N` of the healed amount (nothing when it rounds to 0), returns the healed amount. Routed: High Elf A000, Magic of Light A016 and Deception of Death A01K (ported to `Spells.register`, same formulas), pet potion I017, Amatista life steal, Noaru bird +500. Deleted: `systems/heal_printer.lua` (Bribe Heal Event, 0.05 s loop, adjust triggers, `gg_trg_Heal_Unit`), `udg_NextHeal*` and the scalar `udg_heal*` globals (the 7 arrays stay: generated `InitGlobals` writes them), `YDHT`. Only scripted heals print (owner). Player-visible: A016/A01K heals now get heal power. Tests: `tests/heal_test.lua`, `autotest/tests/heal.lua`.

Was: `systems/heal_printer.lua`, Bribe Heal Event: (`systems/heal_printer.lua`, Bribe Heal Event): automatic detection is dead (depends on removed GUI Unit Event); the explicit `Heal Unit` path works but mixes indexers; adjust triggers listen to the Bribe damage engine nobody runs.
- Do:
  - `Heal.apply(source, target, amount)` applies heal power, heals, and prints a green `+N`;
  - route every explicit heal through it: High Elf heal, Magic of Light, Deception of Death, pet potions, Amatista life steal, Noaru +500; not boss resets or pet HP sync;
  - drop the 0.05 s polling loop.
- Owner decision inside this block: only scripted heals (2026-11-28).
- Tests (in game): heal amount with heal power, overheal capped at max life, text tag created, no number for boss resets.

## [x] 4. Inventory, pickup pipeline, equipment
Done 2026-11-28 (4a included): `systems/items.lua` (`Items`: one pickup/drop dispatcher on `Events.onUnit`, validation bound → level → slots → hero class, then craft and gold coin, then set stacks and spell/heal power, then `Items.onChanged`; `Items.bind/ownerOf` keyed by the item object with a sweep of removed items; `EQUIPMENT_SLOTS`/`EQUIPMENT_RULES`/`HERO_ONLY_ITEMS` tables; bag switches suppressed through `Items.whileSwitchingBags`), `tests/items_test.lua`, `autotest/tests/items.lua`. The 10 pickup/drop triggers and `udg_IB_Hashtable` are gone. Fixed: partial stacking created charges; the craft result is bound through a local (the shared `udg_IB_Item` is gone). Spell power and sets still add/subtract per item (blocks 2 and 6 recompute from `Items.onChanged`).

Was:
- `libs/inventory/*` (Inventory/Bag/FullInventory, keyed by UnitDex id and handle ids);
- bag switching drops and re-adds all items, which re-fires every pickup/drop system;
- 10 independent pickup triggers (recipe, gold coin, sets, bound, item level, classes, hero classes, spell power, heal power);
- bound items in `udg_IB_Hashtable[handleId]`, never flushed.
- Do:
  - **4a (pulled forward):** a single `Items.onChanged(unit)` dispatcher with an explicit order (validate: bound → level → class → hero class; then craft; then derived stats and sets), suppressed during bag switches;
  - item binding as `boundTo[item]`, cleared on item removal;
  - equipment slot rules as a data table;
  - document and test bag behaviour;
  - keep the Inventory library unless its tests fail.
- Tests (in game): each validation rejects with its message, bag switch fires nothing, stacking limits, bound item refused for another player, pet carries items the hero cannot equip.

## [x] 5. Craft
Done 2026-11-28: `systems/craft.lua` is the `Craft` module: `RECIPES` data rows (same 18 recipes, order and counts) validated at load (rawcode format, empty needs, counts, duplicate ingredients, duplicate results or needs, recipe cycles) and at init (`Craft.init` probes every rawcode with `CreateItem`); pure matcher `Craft.match(recipes, slots)` (charges summed, 0 charges = 1, first recipe in table order wins, hero slots consumed before pet slots); `Craft.run(unit)` from the `Items` dispatcher pairs the player's hero and pet, consumes from both, creates the result at the hero's feet, binds it and gives it to the hero (stays on the ground when the hero is full), then rescans until nothing matches. `libs/item_recipe.lua`, Initialize Recipes / Recipe Engine and the `udg_Recipe_ItemType_*`, `ItemMade`, `Effect` globals are gone (`udg_Recipe_ItemAmount_1..6` stay: generated `InitGlobals` writes them). Tests: `tests/craft_test.lua`, `autotest/tests/craft.lua`. Player-visible: the pet's open bag counts and the pet's pickups craft into the hero; recipes with 6 ingredient types no longer need all 6 hero slots; ingredients for two crafts give two results in one pickup.

Was: 18 recipes in parallel `udg_Recipe_*` arrays (max 6 ingredient types, must fit the 6 hero slots, gaps silently stop the scan); after a nested craft (the result completes another recipe) the outer scan continues with its stale item-type list. Block 4 already binds the result through a local and runs craft from the `Items` dispatcher after validation.
- Do:
  - `Recipes` data table (`{result, needs = {{"I01K", 2}, ...}, effect}`) validated at init (unknown rawcodes, duplicates);
  - matching as a pure function over a slot list, so it is unit-testable;
  - craft runs from the dispatcher after validation;
  - bind the result to the crafter;
  - ingredients in the pet's open bag count too (owner, 2026-11-28).
- Tests: plain-Lua matcher tests (charges, duplicates, partial, exact-6), in-game craft of one recipe with binding.

## [x] 6. Item sets
Done 2026-11-28: `systems/item_sets.lua` is the `ItemSets` module (`SETS` data rows `{name, tooltip, buffs, items, tiers}`, same 4 sets, abilities and thresholds), recomputed by the `Items` dispatcher right after `Stats.refresh` from the distinct set item types in the hero's 6 slots (dropped item skipped); tiers stay cumulative as before; an ability is held while any set grants it; only abilities the system added are removed; state per unit object cleared on deindex. `Items.refresh(unit)` re-notifies after the profession swap assigns the new hero. Wietlol ISS (`ISS_*`, `udg_ISS_*`, its hashtable, `Set Setup`/`ISS Initialization`/`ISS System` triggers) and the `Items` per-item set counting are gone. wc3-forge recipe for a new set in `systems/game_systems.md`. Tests: `tests/item_sets_test.lua`, `autotest/tests/item_sets.lua`. Player-visible: duplicates and pet-carried pieces no longer count; dropping one of Bandit/Huntress no longer strips the A02V the other still grants; a set tier no longer strips I01Q's own A02V.

Was (`systems/item_sets.lua`, Wietlol ISS):
- sets defined by GUI param blocks;
- piece count per pickup event, so duplicates and the pet count;
- cumulative tier abilities;
- asymmetric buff keys;
- Bandit and Huntress share A02V;
- counts keyed by handle id.
- Do:
  - `ItemSets` data table (`{name, items = {...}, tiers = {[2] = "A02V", [3] = "A03L"}, tooltip}`);
  - tier recomputed from distinct equipped types on the hero;
  - abilities set to exactly the current tier;
  - a wc3-forge recipe (documented in `systems/game_systems.md`) to create a new set's tooltip and bonus abilities;
  - fix shared-ability handling.
- Tests (in game): 1/2/3 pieces give exactly the listed abilities, duplicates do not count, unequip steps down, two sets sharing a bonus ability.

## [x] 7. Professions
Done 2026-11-28: `heroes/professions.lua` is the `Professions` module: `PROFESSIONS` rows `{id, tier, from, to, book, rect, minLevel, skills, requirements}` validated at load (multi-tier: tier n starts from a tier n - 1 hero), one enter-region trigger per rect, checks base → level → book with a message each, `Professions.swap` sets level and XP before moving the items (backlog bug fixed), keeps slots, charges and bindings, pet, selection, `Items.refresh`, then `grantSkills` (skills above the hero level unlock on level-up: the R000 requirement now lives in the table). Berserk, Shaman, **Warlock** (H00J) and **Enchantress** (H00E) enabled; A01K now deals the tooltip's 150/200/250 (Death Coil object data dealt half), A016 only heals non-enemies. Padshii code, globals and its preplaced unit deleted; the 12 `Proff*` triggers gone. Not done: deleting Padshii object data and the R000 fields from object data, because wc3-forge here cannot write object data without corrupting field types (`backlog.md`). Tests: `tests/professions_test.lua`, `autotest/tests/professions.lua`. 9a (save format) designed in `systems/game_systems.md`, "Format version 2".

Was: only Orc can take a profession (Berserk, Shaman via `Proff 1 Setup/Get`); 10 legacy per-profession triggers are disabled and grant no skills; tier-1 profession units have empty `uhab`; books come from the Pedestal of Knowledge shop `n00M`, ground items and boss drops; mentors have no logic; a gallery of tier-2/3 heroes exists (Player 8, y ≈ -26600..-27095) with no code.
- Do:
  - `Professions` data table:
    - `{id, tier, from = {"H001"}, to = "H00J", book = "I003", rect = gg_rct_..., minLevel = 10, skills = {"A01I", "A01J", "A01K"}}`;
    - one flow: check level, base type and book → swap the hero, keeping XP, items, pet and spell stats → grant skills;
    - multi-tier ready (tier 2 from a tier-1 profession).
  - Enable **Warlock** (H00J: Curse A01I, Magic of Darkness A01J, Deception of Death A01K) and **Enchantress** (H00E: Magic of Light A016, Stream of Light A01O, Magical Gift A01P) next to Berserk and Shaman. Port their triggers (A01K heal, A016 heal/damage) to `Spells.register` and align with tooltips (A016 damage branch, A01K 75 vs 50 + 25×lvl).
  - **Delete Padshii** (owner: unfinished):
    - code: `heroes/skills/padshii.lua`, its build/init lines, `udg_Skill_padshii*`, handle vars;
    - the preplaced H000 via wc3-forge;
    - object data H000, A04J/A04K/A04M/A04N/A04U/A04O–A04S/A04C, buffs B01C–B01E (check A04L, B01B first).
  - Skill requirement R000 (A012/A01R need 12, A00V/A017 need 15) moves into the data table (owner, 2026-11-28).
- Tests (in game): each enabled profession from its base hero with its book (skills granted, XP and items kept, pet follows), wrong base, missing book, below level 10.

## [x] 8. Skill books and dialogs
Done 2026-11-28: `systems/skill_books.lua` is the `SkillBooks` module: `BOOKS` rows (`I02Y` tier 2, `I035` tier 3); candidates are the using hero's `Professions` skills at level `tier - 1` whose ability has at least `tier` levels (`ABILITY_IF_LEVELS`); one dialog and pending state per player (`DialogDisplay(player, ...)`); the choice sets the level on the hero that used the book only; Cancel, an unknown button, a non-profession hero (message 5634) or no candidate (message 5635) refund the book (charge back on a stack, otherwise a bound copy; refunds from inside the use event wait a 0 s timer because the engine removes the book after the handlers). At most 7 skills per profession (dialog cap, checked at load; no paging). `Professions.skillLevels(hero)` and `SkillBooks.maxLevel` are ready for block 9. The R000 tech update moved into the same file as an `Events.onUnit` handler. Deleted: the 3 YDWE triggers, `udg_SaveLoad_Abilities` (and its init in save/load), `udg_LevelUpSkills_list/temp/dialogBtn/cancel`. Tooltip fixes are listed in `backlog.md`, "Object data edits pending" (wc3-forge corrupts object data here). Tests: `tests/skill_books_test.lua`, `autotest/tests/skill_books.lua`.

Was (`systems/skill_leveling.lua`): one dialog shared by all players (another player's book wipes it), raises the level on every hero of the player, candidate list = the 6 Orc skills from `udg_SaveLoad_Abilities`, unmatched click falls back to A02S, at most 8 buttons, levels never saved.
- Do:
  - per-player dialog state;
  - candidates from the hero's profession skill list where `level == book tier - 1` and within the max level;
  - level only the unit that used the book;
  - refund the book on cancel or when nothing qualifies;
  - record levels for save (block 9).
- Owner answers (2026-11-28): books stay dialogs (one book per tier, choose a skill); skills grow only via books, so fix the profession tooltips that say "grows every 5 levels".
- Tests (in game): two players use books at the same time, cancel refunds, max level respected, only the user's hero changes.

## [x] 9. Save/load v2
Done 2026-11-28: format 2 (`2, hero, level, XP, gold, n, levels 1..n`, then the v1 slots). The skill list is `Professions.savedSkills`: the profession row's `skills` or the new append-only `BASE_SKILLS` row (learned base-hero skills are saved too, owner default). Load validates before removing anything (`SaveLoad.parse`: n within the list, each level within the ability's level count measured on a dummy at init, profession skills locked by hero level at 0, base levels within the level skip and skill points), then grants profession skills and sets their levels, relearns base skills with `SelectHeroSkill`, orders the pet to follow and calls `Items.refresh`. v1 codes load with skills at defaults (a real v1 code is a test fixture). Tests: `tests/save_load_test.lua`, `tests/professions_test.lua` (save order pinned), `autotest/tests/save_load.lua`. Player-visible: a loaded profession hero has its skills with book levels; a loaded base hero has its learned skills and the rest of its points.

Was: saves hero type, level, XP, gold, 6 + 21 item slots. A loaded Berserk/Shaman has **no profession skills**; ability levels (books, base skills) are lost.
- Do:
  - format version 2: profession id plus a list of (ability index, level) for the hero's skills, from the profession data (append-only ability table like `ITEM_TYPES`);
  - load grants the skills and sets levels immediately;
  - learned base-skill points: decide whether to save learned levels too (owner, default yes).
  - **9a (done in block 7):** format agreed, see `systems/game_systems.md`, "Format version 2": skill levels follow the profession row's `skills` order (or a `BASE_SKILLS` row for base heroes), the hero number names the profession, v1 codes migrate.
- Tests: plain-Lua codec/format tests (v1 codes rejected with a clear message or migrated), in-game save → load of a Warlock with leveled skills.

## [x] 10. Leak cleanup in untouched systems
Done 2026-11-28: pet, pick, hero respawn, creep respawn, quests (+ NecromsSpell/PetsStayNear), Vulfern, Bernaoz, Taro'zulag, Amatista, Noaru, teleport, vote kick; shared helpers `TeleportPlayerHeroes`, `QuestPlayerForce`, `QuestMessageAllies`, `DisplayTextToAllies`. New autotests `amatista_skills_cleanup_on_reset`, `noaru_skills_cleanup_on_reset`, `teleport_player_heroes`. Behaviour bugs left open are listed in `backlog.md`; Ovo is untouched.

From the "Suspicious code" sections of `systems/*.md`: leaked locations/rects/groups/effects in pet, pick, respawn, quests, bosses, teleport, vote kick. Fix a system at a time, replacing YDLOC locals with Lua locals, `--fast` autotests after each.

## Owner decisions log
- 2026-11-29 (balance):
  - Every damage/heal profession skill: `(flat + k x stat) x (1 + spellPower)` (heals: `x (1 + healPower)`), numbers per level from the balance proposal; stock damage fields zeroed, tooltips show the formula; passives A008/A00Q/A01B/A01E scale with STR and are recomputed, A012 crit x1.5..2.5, A017 10..18 % / 8 s / CD 16, A01L 10..20 %, A00V −3..−7.
  - Boss HP = 20 x creep HP at the boss level (creep HP = 20 L + 60) x (n + 1) / 2 for n playing users; boss damage not scaled; absolute phase thresholds become fractions. Cronk damage 140 → 118 (raw DPS 160).
  - Spider `n00C` HP 125 → 360, Wild Owl `n003` DPS 18 → ~40.
  - Item Value Points: armor costs 15 VP per point, at most item level / 5 + 2 per item; existing items unchanged.
- 2026-11-29:
  - A profession grants all its skills at once when taken (level 10); the per-skill unlock levels (Berserk A012 12 / A00V 15, Shaman A01R 12 / A017 15) and their `R000` object-data requirement are gone. Skills grow only by books.
  - Skill books will go up to level 5 (books 4 and 5 come later; `backlog.md`).
  - Tier-1 professions Knight, Battle Druid, Druid, Mage, Archer and Cursed are wired; Bard waits for a third skill.
  - Second round: Bard is wired with the default Wind Walk (`AOwk`) as its third skill; the gallery heroes get their tree names (Guardian, Crusader, Rider, Destroyer, Stormcaster, Soul Warden, Keeper, Fury, Summoner, Elder Druid, Archwizard, Elementalist, Damned, High Priest, Vengeance, Hunter); Fallen (former Padshii `H000`) is restored as object data and a gallery unit, its code and tier-2 row come later.
  - Third round: profession skills are leveled only by books up to level 5; books 4 (`I037`) and 5 (`I038`) are sold, with books 2/3, by a new vendor in the Frozen Valley town (`n01B`); every profession skill gets 5 levels by extrapolating its progression (the owner's Claude Docs project page (https://claude.ai/artifact/1FVkXFUCaBWyuMiEZCENJb), tab "Скиллы по уровням", numbers to review); where data and tooltip disagreed, the tooltip is the design (A00R, A01H damage, A00S cooldown); Bard's Wind Walk becomes the 5-level copy `A05T`. Boss drops of books come later.
- 2026-11-28: heal numbers ON; delete Padshii; Warlock and Enchantress are the finished first professions; release and `DEV_MODE` later; Taro'zulag phase 1 at 90 % max HP.
- 2026-11-28 (second round):
  - Block 3: floating `+N` only for scripted heals; no polling of regeneration or object-data potions.
  - Block 5: craft counts ingredients in the hero's 6 slots plus the pet's open bag.
  - Block 7: the skill requirement R000 moves into the profession data table (superseded 2026-11-29: no unlock levels).
  - Block 8: books stay a dialog (one book per tier, choose a skill); skills grow only via books; fix the "grows every 5 levels" tooltips in block 8.
  - Mana Strike stays at the corrected (lower) damage; spell power from duplicate items stacks; the empty `YDHT` hashtable is deleted (done in block 3); Huntress/I01Q shared A02V stays as is; Noaru Banish, vote-kick `ORPGamer` and its threshold stay untouched.
- 2026-11-28 (third round):
  - Professions: a profession change triggers when a hero carrying the book comes near the profession's mentor unit (`MENTOR_RANGE` 300), not by entering a rect; professions no longer need a region (done in the professions v2 follow-up).
  - Later boss blocks: open-world bosses reset when players leave (radius ~1500, 10 s); Amatista and Noaru respawn like the other bosses (240 s); Noaru summons one bird at a time, and its ultimate ends only on its own 5 adds; Noaru's Banish must work (replaces "Banish stays untouched" above).
