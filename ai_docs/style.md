# Code style for new and rewritten Lua

Applies to every system rewritten under `roadmap.md` and to all new code. Legacy GUI/vJASS code stays as it is until its block rewrites it.

## Principles
- **Rewrite a system when a block touches it, never "as we go" elsewhere.** `src/generated/` stays machine output.
- **One module table per system** (`Damage`, `Stats`, `Heal`, `Spells`, `Events`...); everything else is `local`. Data lives in tables (`Recipes = { {result = "I01E", needs = {...}} }`), loops are plain `for`, per-cast state is closures and Lua locals instead of YDLOC "locals". No new `udg_*` or `gg_trg_*` for Lua-only code. WC3 native names stay as they are.
- **State keyed by the Lua object** (`stats[unit]`), cleared on UnitDex deindex. No new hashtables keyed by `GetHandleId`.
- **Recompute, don't add/subtract.** Derived values are recomputed from what the unit holds now.
- **One owner per event.** Register through `Events.onUnit` / `Events.onPlayerChat` / `Spells.register`, not with new triggers.
- **Multiplayer.** No `GetLocalPlayer` branches that change game state; per-player UI state in per-player tables; no `pairs` where order matters.
- **No handles at file root.** Module files may call `Events.onUnit` / `Spells.register` at root (they only queue), but never `CreateTrigger`, `CreateGroup`, `CreateTimer`, `InitHashtable`.
- **Tests.** Pure logic gets plain-Lua tests in `tests/`; engine behaviour gets an in-game autotest in `autotest/tests/`.
- **Comments** only where code would be misread otherwise, one short line, no doc blocks or section headers.

## Item tooltips: slot label (owner decision 2026-12-10)
The first tooltip line of an equipment item names its slot, exactly `|cff77bbff<Label>|r` with one of `Head`, `Chest`,
`Boots`, `Cloak`, `Main Hand`, `One-Hand`, `Off Hand`, `Two-Hand`, `Gloves`, `Ring`, `Neck`, `Belt`, matching the item's class
and level (`systems/game_systems.md` "Equipment"; `tools/item_style.py` lint).

## Item tooltips: stat glossary (owner decision 2026-12-02, WoW style)
A stat after its number is written in Title Case with the full WoW-style name: `+5 Strength`, `+3 Armor`, `+5% Attack Speed`,
`+150 Health`. One name per stat, no synonyms. Applies to item descriptions and extended tooltips (`ides`, `utub`) and to the
set tooltip buffs (`fube`); numbers keep their colors. Prose of item effects (a line starting with `[Effect name]` and a
sentence) stays in sentence case. Unsigned numbers are renamed only for Health and Mana (`Restores 300 Health.`).

| Name | Replaces | Unit |
|---|---|---|
| Strength |  | points |
| Agility |  | points |
| Intelligence |  | points |
| All Stats | Stats | points of each attribute |
| Damage | damage, Attack | attack damage |
| Armor | armor | points |
| Attack Speed | attack speed, of the attack rate | % |
| Movement Speed | Move Speed, running speed | points |
| Spell Power | Spell power, Spell Strength | % |
| Heal Power | Heal power | % |
| Health | HP | points |
| Mana | MP | points |
| Health Regeneration | HP/s | per second |
| Mana Regeneration | MP/s | % of the hero's base mana regeneration (`+150% Mana Regeneration` = `Imrp` 1.5) |
| Critical Chance |  | % |
| Critical Damage |  | % added to the x1.5 crit multiplier |
| Spell Critical Chance |  | % |
| Spell Critical Damage |  | % added to the x1.5 spell crit multiplier |
| Casting Speed |  | % |
| Dodge |  | % |
| Parry |  | % |

`python3 -I tools/item_style.py glossary` (items) and `glossary w3h` (set buffs) print the ops that rename stats to this
table; `lint` and `tests/item_rules_test.py` fail on any stat word outside it. The table is `GLOSSARY` in that tool: a new stat
goes in both places. Script strings that show item stats use the same names (none exist on 2026-12-02).

## Item names (owner decision 2026-12-03, WoW style)
- No leading article: `Wolfern Trophy`, not `The Wolfern Trophy`; the same for set buff names (`Warlord's Set`).
- Title Case: every word capitalized except `a, an, the, and, or, of, in, on, to, for, with, from, by, at` inside the name;
  the first and last word and the word after a colon always; possessives keep their form (`Askara's Pendant`), both parts of
  a hyphenated word capitalized (`Hoarfrost-Bound`). The `(Resource)` / `[Recipe]` tags and the `(Nth level)` suffix are not
  part of the checked name.
- A recipe is `[Recipe] <result name>` with the result's level suffix and without its `(Resource)` tag.
- Recipes are their own class with one name color, light blue `|cff66ccff` (`RECIPE_COLOR`), over the whole name
  except the level suffix: `|cff66ccff[Recipe] Warlord's Shield|r (20th level)`; not common/uncommon/rare by the result.
- `utip` equals `unam`; a tooltip that repeats an item name uses the current name.

`python3 -I tools/item_style.py names` (items) and `names w3h` (set buffs) print the ops for names that break these rules;
`lint` and `tests/item_rules_test.py` fail on any. The review of 2026-12-03 and the names left to the owner are in
`ai_docs/design/item_names.md`.

An equipment item's model on the ground carries its quality as a tint (`QUALITY_TINTS` in `tools/item_style.py`, run
`tints` after adding an item or changing its quality; `systems/game_systems.md` "Item quality").

## Boss names (owner decision 2026-12-08)
- Unit name: `|c<boss colour><Name>|r|n|cff999999<Title>|r`, the title grey on the line below (`|cFF6B8E23Grif|r|n|cff999999The Fallen Tree|r`).
- `Boss.define` `name`: the coloured name alone, `|cFF6B8E23Grif|r`; announces, the respawn line and the boss meter use it.
- `tests/boss_names_test.py` fails on a boss whose unit name or `Boss.define` name breaks the shape.

## Core APIs (`src/core/`)
| API | Use |
|---|---|
| `Events.onUnit(EVENT_PLAYER_UNIT_*, function(unit) end)` | Any player-unit event. Other event data through the usual getters (`GetManipulatedItem()`...). |
| `Events.onPlayerChat(text, exactMatch, function(player, message) end)` | Chat commands. `exactMatch = false` means "message starts with `text`". |
| `Spells.register("A005", function(caster, target, level, x, y) end)` | Spell effect of one ability; one handler per ability id. |
| `Damage.deal(source, target, amount, Damage.PHYSICAL or Damage.ELEMENTAL)` | Scripted damage. |
| `Damage.onBefore(function(event) end)`, `Damage.onAfter(...)` | React to any damage; `event = {source, target, amount, kind, isAttack, isSpell}`, `onBefore` may change `event.amount`. Init: `Damage.init()` from `main`. |
| `Heal.apply(source, target, amount)` | Scripted heal: `amount × (1 + Stats.get(source, "healPower"))` (pass the base amount; nil or non-hero source = no bonus), capped at max life, green `+N` of the healed amount; returns the healed amount. Not for resets or syncs, which must stay silent. |
| `Stats.get(unit, "spellPower" or "healPower")`, `Stats.attackDamage(unit)` | Derived stats. Spell/heal power: the hero's 6 slots summed from `Stats.define("I000", {spellPower = 0.10})` rows (`systems/item_stats.lua`), recomputed by the `Items` dispatcher; pets and other units read 0. Other sources: `Stats.addSource(function(unit, totals) end)` plus `Stats.refresh(unit)` when they change. |
| `Items.onChanged(function(unit) end)`, `Items.bind(item, player)`, `Items.ownerOf(item)`, `Items.refresh(unit)` | Inventory changes (`systems/items.lua`, the only pickup/drop owner), item binding; `refresh` re-notifies after a unit becomes the hero. |
| `Craft.run(unit)`, `Craft.match(recipes, slots)` | Craft from `RECIPES` rows (`systems/craft.lua`) over the hero's slots plus the pet's open bag, result bound to the hero; run by the `Items` dispatcher. `match` is the pure matcher. |
| `ItemSets.refresh(unit, leaving)`, `ItemSets.pieces(unit)` | Item set tiers from `SETS` rows (`systems/item_sets.lua`), recomputed by the `Items` dispatcher. |
| `Drops.maker(name, fn(x, y, dyingUnit) -> item)`, `Drops.roll(entries, pick, random)`, `Drops.spawn(hits, x, y, source)` | Death drops from `ZONES` creep rows and `BOSSES` rows (`systems/drops.lua`); a new drop is a row entry `{item, chance}` or `{make = name, chance = n}`. |
| `Boss.define{id, type, home = "gg_rct_...", respawn, leash, phases, ...}`, `Boss.unit(id)`, `fight:spawn/effect/after/every/run(fn(wait))` | Bosses (`core/boss.lua`): fight state, fight-owned handles cleaned up on reset/death, leash, once-only phases, respawn. Reference in `systems/bosses.md`. |
| `BossFx.circle(fight, ...)`, `fight:lightning/textTag/pause/slow/modifier/shield/onEnd`, `Boss.heroesIn/pickHeroes/hit`, `BossGeo` | Boss mechanics toolkit (`core/boss_fx.lua`, pure `core/boss_geo.lua`): telegraphs, beams, holds, damage taken and shields, all fight-owned. Reference in `systems/bosses.md`. |
| `Professions.of(heroTypeId)`, `Professions.swap(hero, profession)`, `Professions.grantSkills(hero)` | Professions from `PROFESSIONS` rows (`heroes/professions.lua`): a new profession is a row (tier-2 rows add `inherits`, `granted`, `questDone`). `Professions.skillLevels(hero)`: current levels in row order; `Professions.transitionLevels`, `Professions.applyLevels`, `Professions.nextOf`. |
| `SkillBooks.plan(profession, tier, levelOf, maxLevelOf, skillTier)`, `SkillBooks.click(player, button)`, `SkillBooks.pending(player)`, `SkillBooks.maxLevel(hero, abilityId)` | Skill books from `BOOKS` rows `{item, tier, skillTier}` (`systems/skill_books.lua`): per-player dialog, the chosen skill of that skill tier goes to `tier` (tier 1 learns it) on the hero that used the book, refunds on cancel or when nothing qualifies. |
| `Targets.near/line`, `SkillMarks.add/get/stacks/consume`, `UnitDeltas.set/timed`, `Dash.move`, `Zones.start/covering/summon`, `DummyCast.target/point/instant`, `Channel.track`, `Clock.now` | Skill helpers in `src/core/` (signatures in `systems/heroes.md`, "Skill helpers"). Sorted enumerations keep enumeration order on ties (same on every client). |

Dispatch: `Events` keeps one trigger per event type (registered for every player slot) and one chat trigger, created in `Events.init()` from `main` (or at once when the first handler for a new type comes later). Each trigger's single action calls its handlers in registration order, so the order between systems is explicit in code instead of depending on trigger creation order. `Spells` is one `SPELL_EFFECT` handler with a table lookup by ability id. Every handler runs through `SafeCall` (`core/safe_callbacks.lua`): an error prints `Lua error:` in chat and the remaining handlers still run.

## Before and after: Stunning Strike
Before (`src/heroes/spells/human.lua`, converted GUI trigger, abridged): a trigger of its own, YDLOC "locals" keyed by the trigger handle id, a formula spread over eight hashtable writes, `udg_type_physical`.

```lua
function Trig_Human0_Stunning_blowConditions()
	return GetSpellAbilityId() == FourCC("A005")
end

function Trig_Human0_Stunning_blowActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181, GetSpellTargetUnit())
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x15534168, BlzGetUnitArmor(...))
	-- ... six more SaveReal/LoadReal lines computing level * 0 + 0 + armor * (10 + level * 0) ...
	PK_DE_DamageTarget(LoadUnitHandle(...), LoadUnitHandle(...), LoadReal(...), udg_type_physical, ATTACK_TYPE_MELEE, WEAPON_TYPE_WHOKNOWS, false)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

function InitTrig_Human0_Stunning_blow()
	gg_trg_Human0_Stunning_blow = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Human0_Stunning_blow, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Human0_Stunning_blow, Condition(Trig_Human0_Stunning_blowConditions))
	TriggerAddAction(gg_trg_Human0_Stunning_blow, Trig_Human0_Stunning_blowActions)
end
```

After (`src/heroes/spells/human.lua` since block 1):

```lua
Spells.register("A005", function(caster, target)
	Damage.deal(caster, target, BlzGetUnitArmor(caster) * 10, Damage.PHYSICAL)
end)
```

No trigger, no init function to list in `trigger_init.lua`, no hashtable, and the formula reads like its tooltip. The in-game test (`stunning_strike_10x_armor`) stays the proof that behaviour did not change.
