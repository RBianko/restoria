# Game systems (`src/systems/**`)

Scope: items (pickup/drop dispatcher), bag, drops, item_sets, save_load, exp_gold, equipment, item_stats, creep_respawn
(minus the three boss `Resp *` triggers), craft, teleport, damage_printer,
skill_books, vote_kick. Libraries are documented separately; this file covers how systems use them.
Original JASS: `source/triggers/<Name>.j`; CodeGen library: `source/custom/000_map_header.j`.
Strings: `map/war3map.wts`. Player index is `GetConvertedPlayerId` (1-based); playable slots are ids 1..7.

## Files at a glance

| File | GUI triggers | Entry |
|---|---|---|
| `bag.lua` | Inventory, Inventory Bags, Full Inventory Order, StackConfig, SplitConfig | Comment headers only. Logic is in `libs/inventory/*`; `InitTrig_*` are "Function not found" in `main/trigger_init.lua:166-170` |
| `items.lua` | (Lua) `Items` module | pickup/drop/shop sell via `Events.onUnit` |
| `drops.lua` | (Lua) `Drops`: creep and boss drop tables (replaced Trophy, IDBSetup, IDBInit, IDSetup, IDInit and the preplaced boss tables); `GoldCoin_OnPickup` | unit death via `Events.onUnit`; `GoldCoin_OnPickup` called by `Items` |
| `item_sets.lua` | (Lua) `ItemSets`: set data table, tier recompute | `ItemSets.refresh(unit, leaving)` called by `Items` |
| `save_load/codegen.lua` | (library) `CodeGen_*` | called by triggers below |
| `save_load/triggers.lua` | CodeGen Init, CodeGen Save, CodeGen Load | `-save`, `-load <code>` |
| `exp_gold.lua` | Exp Init, Exp onDie Lisener | creep death |
| `equipment.lua` | Bound Setup (text colors, `udg_PlayerColor`) | init |
| `item_stats.lua` | (Lua) `Stats.define` rows: item spell/heal power | data for `core/stats.lua` |
| `creep_respawn.lua` | Respmob start/…/gametime, Resb RB Lisener | periodic 5 s, death |
| `craft.lua` | `Craft` module (block 5) | replaced Initialize Recipes, Recipe Engine and `libs/item_recipe.lua` |
| `teleport.lua` | Teleport Init + 4×(dialog, move) | enter rect, dialog click |
| `damage_printer.lua` | Configuration; Lua `Damage.onAfter` handler | `Damage.onAfter` |
| `skill_books.lua` | (Lua) `SkillBooks` (block 8; replaced Update Hero Level Req, Level up spellbook used, Level up skill selected) | item use, per-player dialog click, hero level |
| `vote_kick.lua` | VKSetup, VKRefresh, VKCommands, VKEndKick | any chat starting with `-` |

Init-time triggers run from `RunInitializationTriggers` (`main/trigger_init.lua`) in this order:
CodeGen_Init, Exp_Init, Bound_Setup, Respmob_start, Configuration, VKSetup. `SafeCall(Drops.init)` runs from `InitCustomTriggers` after `Boss.init`.
Teleport Init runs on a 0.00 s timer. `ItemSets.init()` (hides the set tooltip spellbooks, deindex hook), `Stats.init()` (deindex hook), `Items.init()` (binding sweep timer) and `SafeCall(Craft.init)` (recipe item types exist) run from `InitCustomTriggers`.

## Item pickup pipeline (`items.lua`, block 4)

One dispatcher owns `EVENT_PLAYER_UNIT_PICKUP_ITEM` and `EVENT_PLAYER_UNIT_DROP_ITEM` (registered with `Events.onUnit`).
The Inventory library's own pickup/drop handlers (`s__UnitInventory_onPickup/onDrop`: mirror into the open bag, stack charges)
are registered earlier (struct `onInit`), so they run first; a charged item that fully merged into a stack is already removed
when the dispatcher sees it.

Pickup, in order (a rejected item stops the chain: nothing later runs for it, and its drop is ignored):

| Step | What | Applies to |
|---|---|---|
| 1 bound | `Items.ownerOf(item)` is another player → dropped, floating text `This item *bound* to: <name>` | any unit |
| 2 level | required hero level = item life (HP); `GetHeroLevel < life` → dropped, floating text `Required Level: N` | any unit (non-heroes have level 0) |
| 3 slots | `EQUIPMENT_SLOTS` / `EQUIPMENT_RULES` tables (see Equipment) → dropped, `TRIGSTR_2758..2774` to the owner | only `udg_HeroPlayer[pid]` |
| 4 hero class | `HERO_ONLY_ITEMS` (`I013` → `H00G` Druid) → dropped, `This item can only be equipped by Druid` to the owner | all but pets `U002` |
| 5 craft | `Craft.run(unit)` (see Craft): the hero and the pet craft together into the hero | any unit |
| 6 gold coin | `GoldCoin_OnPickup`: `I029` gives rand(10..15) + 2 × unit level gold | any unit |
| 7 notify | `Stats.refresh(unit)`, `ItemSets.refresh(unit)`, then `Items.onChanged` handlers | any unit (stats and sets count only for the hero) |

Steps 1–4 are skipped for an item that is no longer held (merged into a stack); craft still runs because charges changed.
Drop: notify with the dropped item as `leaving` (`Stats.refresh(unit, item)`, `ItemSets.refresh(unit, item)`: the item is
still in its slot during the drop event). Spell/heal power and set bonuses are recomputed from the slots on every
notification, so they cannot drift. `Items.refresh(unit)` runs the same notification on demand: `Professions.swap` calls it
after moving the items, so the new hero's stats and set tiers are recomputed once more after the old hero is gone.

Shop purchase (`EVENT_PLAYER_UNIT_SELL_ITEM`) binds the sold item to the buyer.

### Bags
The pet gets 2 extra bags at pick/load (`s__Bag_setBagAmount(pet, 2)`); casting `A04Y` cycles them. A switch drops
every carried item (`UnitRemoveItem` + hide) and re-adds the next bag's items (`UnitAddItem`), which fires real
drop/pickup events. `s__Bag_setCurrentBag` wraps the switch in `Items.whileSwitchingBags(unit, fn)`:
- the dispatcher ignores the unit's pickup/drop events during the switch: no validation, craft or gold coin;
- afterwards the unit is notified once (stats and sets recompute; a pet gets neither), so `Items.onChanged` fires once.
Items moved into a closed bag by FullInventory (`s__Inventory_addItem` when the 6 slots are full) never fire a pickup,
so they are not validated until they are picked up again.

## Drops (`drops.lua`, items block part 1, 2026-11-30)

All creep and boss loot is data in `drops.lua`; one `Events.onUnit(DEATH)` handler, registered by `Drops.init`.
- **Data**: `ZONES = {{zone, creeps = {{unit, items, pick}}}}` and `BOSSES = {{boss = "<Boss.define id>", items, pick}}`.
  An item entry is `{"I01F", 5}` (fixed item, chance in percent, fractions allowed), or `{make = "<maker>", chance = 5}`
  (an item produced by a function, see below); either may carry `when = function() return bool end`, checked at death
  time (quest trophies). `pick = "one"` (creep default): entries roll in order and the first hit is the only drop (the
  legacy cascade, at most one item per kill); `pick = "each"` (boss default): every entry rolls on its own.
- **Validation at load** (`Drops.compile`, errors stop the map script like `Craft`): rawcode shape, chance in (0, 100],
  unknown entry fields, a unit in two rows, duplicate zone names or boss ids, bad `pick`/`when`/make shape.
  **At init** (`Drops.verify`, `SafeCall`, prints `Lua error:` and registers no drops): every item type exists
  (`CreateItem` probe), every creep unit type exists (`CreateUnit` probe in the pet storage rect `_110`), every boss id
  is a `Boss.define`, every `make` names a registered maker.
- **Roll** (pure, `Drops.roll(entries, pick, random)`): an entry hits when `random() <= chance`; `random` is
  `Drops.random` = `GetRandomReal(0, 100)` in game (tests replace it). An entry whose `when` is false is skipped without a roll.
- **Death**: hidden units drop nothing. A boss row matches only the unit currently bound to that boss
  (`Boss.get(id).unit`: the preplaced unit and every respawn, never a stand-in of the same type); its items are created at
  the death point and announced to all (dashed line, `Congratulations! You killed: <Boss.define name> !`, "Your reward:",
  one line per dropped item, dashed line). A creep row matches by unit type (any owner, also boss adds of that type);
  a drop plays the FlakTarget effect at the death point.
- **Makers** (extension point for random-affix items): `Drops.maker(name, function(x, y, dyingUnit) return item end)` at file
  root; the maker creates the item itself (e.g. a base item plus rolled affixes) and returns it. `Drops.spawn(hits, x, y, source)`
  creates fixed items or calls makers. No production maker exists yet; tests register one.
- Introspection for tests: `Drops.creeps` (compiled creep rows with `zone`, `unit`, `entries`), `Drops.bosses`.
- Not in `drops.lua`: per-unit tables of four other preplaced units stay generated (`generated/unit_item_tables.lua`, attached in
  `generated/units.lua`, the preplaced unit only, gone after its first death or respawn): `n00H` at (-440, -6092) I00S 100 %,
  `njgb` at (4709, 89) `kymn` 100 %, `njg1` at (644, -3333) `modt` 1 %, `osw1` at (-180, -1990) I002 50 %. Quest reward rolls
  live in the quest code (`systems/quests_and_world.md`).

| Zone | Creep | Items (chance %, pick one) |
|---|---|---|
| Wolf Forest | `n001` Forest wolf | I01F 5, I00F 5, I00I 5 |
| | `n002` Big wolf | I00C 5, I008 5, I00G 5 |
| | `n005` Old Wolf | I01F 4, I00A 5, I015 5 |
| Deep Forest | `n009` Beorn | I01F 5, I00H 5, I00D 6 |
| | `n007` Evil beorn | I01F 10, I00J 5, I02C 5, I01P 5 |
| | `n00H` Beorn Shaman | I01H 5, I018 10, I00B 5, I000 5 |
| Poisonous Lands | `n00C` Spider | I02H 5, I01L 5, I00B 5, I000 5 |
| | `n00D` Poisonous spider | I01O 5, I02G 5, I02E 5, I00L 5 |
| Magic Grove | `n006` Sowuh | I02N 5, I024 5, I027 5, I01E 5 |
| | `n003` Wild Owl | I02O 5, I01Q 5, I021 5, I026 5 |

Zone names are labels (teleport destinations by creep position); Bandit Camps (`n00J`, `n00K`) and Frozen Valley creeps have no drops yet.
Boss rows (pick each; trophies only while their quest is not started): `systems/bosses.md`, "Loot and respawn".

**Frozen Valley drops (next task)**: the L35 items and materials go into a new `{zone = "Frozen Valley", creeps = {...}}` row for
`ngh2`, `ndmu`, `n019`, `n01A`; the boss uniques and L40 set pieces into new `BOSSES` rows `askara`, `cronk`, `balar`
(the `Boss.define` ids; they get the kill announcement as soon as they have a row). Random-affix items, when they come, are a
`Drops.maker` plus `{make = ..., chance = ...}` entries in the same rows.

Legacy (removed 2026-11-30) and its bugs, for the record: `IDSetup` set `udg_ID_Count = 8`, so `n006` and `n003` (rows 9-10) never
dropped; typos left `n001` item 3 (`ID_Chance3[2]` instead of `[1]`), `n00D` items 3 and 4 (`Chance2[8]`, `Chance4[7]`) and the
third item of rows 9-10 at chance 0; `Item5`/`Chance5` were never set; `udg_ID_Place` leaked when nothing dropped. Boss loot came
from three places: `IDBInit` (type-based, every kill), the preplaced unit's generated table (first kill only) and `Boss.define`
`loot` (respawns only, a copy of the generated table); `Trophy` was a fourth trigger.

## Item sets (`item_sets.lua`, block 6)

Data: the `SETS` table, one row per set
`{name, tooltip = "A04Z", buffs = {"B01I", "B01K", "B01J"}, items = {...}, tiers = {[2] = "A02V", [3] = "A03L"}}`,
validated at load (one buff per piece count, an item in one set only, unique tooltips, no tier above the piece count).

| Set (tooltip) | Items | 2 pc / 3 pc | Tooltip buffs (level 1/2/3) |
|---|---|---|---|
| Bandit `A04Z` | I027 I028 I026 | A02V !Damage +15 / A03L !Strength +10 | B01I B01K B01J |
| Sage `A02G` | I02M I02N I02O | A00G !!Intelligence +5 / A00L !Mp +100 | B01L B01M B01N |
| Warlord `A054` | I01E I02B I021 | A00X !Armor +9 / A03R !Hp +150 | B01H B01P B01O |
| Huntress `A058` | I01Q I024 I01R | A02V !Damage +15 / A05C !!Agility +10 | B01Q B01R B01S |

- **Pieces** = distinct item types of a set in the hero's 6 slots (`udg_HeroPlayer[pid]` only; duplicates, pets and other
  units do not count; the item being dropped is skipped). `ItemSets.pieces(unit, leaving)` returns `{[setName] = pieces}`.
- **Tiers are cumulative**, as before: `tiers[n]` is held from n pieces up (3 Bandit pieces = A02V + A03L).
- **Tooltip**: a spellbook (`Aspb`, 3 levels) added at 1 piece with level = pieces; each level holds one self-aura
  (`AHad`, e.g. A052/A051/A050) whose buff (`buffs[level]`) shows the set text on the status bar. On a level change the
  old level's buff is removed, otherwise it lingers. `ItemSets.init()` disables the 4 spellbooks for every player, which
  hides the command card button while the aura keeps working.
- **Recompute**: `ItemSets.refresh(unit, leaving)` (called by the `Items` dispatcher on every pickup, drop and bag switch,
  and by `Items.refresh` after a profession swap) builds the wanted ability set from all sets, then adds/removes the
  difference in `SETS` order. An ability is held while any set grants it (Bandit and Huntress share A02V: one copy, kept
  while either set is at 2). Granted abilities and tooltip levels are tracked per unit object (`granted[unit]`, cleared on
  deindex); only abilities the system added are ever removed.
- **Item with the same ability**: I01Q carries A02V as an item ability. `UnitAddAbility` fails while an item gives the same
  id, and `UnitRemoveAbility` would strip the item's copy (see `libs.md`, Lua runtime facts). So the set's A02V is not
  added on top of I01Q's (Huntress 2 pc with I01Q gives +15, not +30), and when I01Q leaves while the set still grants
  A02V, a 0 s timer refreshes once the item's copy is gone.
- Tests: `tests/item_sets_test.lua`, `autotest/tests/item_sets.lua`.

### Adding a set (wc3-forge recipe)
**Blocked on the current Windows wc3-forge (v1.0.7, block 7):** it has no object metadata (`objects_*_fields_meta` returns `[]`, `set_field` fails with "unknown field ... not in AbilityMetaData.slk") and any `map_save` after an object edit rewrites every real/string field of `w3a`/`w3u`/`w3h` with a type guessed from the value (`4096.0` becomes an integer, a name `"12"` an integer). Do not save object edits until that is fixed; check with a typed dump of the file. Wrap the MCP edits in `history_begin_group` / `history_end_group`, then `map_save`. Look up column names with
`objects_abilities_fields_meta` / `objects_buffs_fields_meta`; check the result with `objects_abilities_get`
(or dump `war3map.w3a`, the get tool may return no fields for custom objects).
1. Bonus abilities: `objects_abilities_create_custom` from an item bonus base (`AItc` attack, `AIx4` attributes, `AId5`
   armor, `AIl1` life, `AIbm` mana) or reuse an existing one (A02V etc.); set the amount (`Iatt`, `Istr`/`Iagi`/`Iint`,
   `Idef`, `Ilif`, `Iman`) and the name/suffix. A new attack bonus ability must also be listed in `attackBonusAbilities` (`core/stats.lua`).
2. Buffs: one per piece count, `objects_buffs_create_custom` (clone B01I), set the tooltip text and icon to describe
   that level (pieces owned and active bonuses).
3. Tooltip auras: one per piece count, `objects_abilities_create_custom` from `AHad` (clone A052): area 1, targets self,
   buff = the matching buff, no bonus values, 1 level.
4. Tooltip spellbook: `objects_abilities_create_custom` from `Aspb` (clone A04Z): levels = piece count, spell list
   (`spb1`) per level = the aura of that level, min/max spells 1, name `The <Name>'s Set`.
5. Data row in `SETS` (`src/systems/item_sets.lua`): `{name, tooltip, buffs, items, tiers}`; then `python tools/build.py`
   and `python tools/test.py`, and add the set to the autotest if its tiers differ in shape.

## Save / Load (`save_load/`)

Rewritten in Lua; codes from the original map are not accepted. Tests: `tests/save_codec_test.lua`, `tests/save_load_test.lua`
(v1 and v2 literal codes, round trips per hero kind, rejections, a tier-2 fixture row with unlearned skills), `autotest/tests/save_load.lua` and `save_load` in `gameplay.lua`.

- `codec.lua` (`SaveCodec.encode(values, owner)` / `SaveCodec.decode(code, owner)`): pure Lua. A list of non-negative integers becomes a code over a 56-char alphabet without look-alikes (`l I O 0 1`). Each number is variable length: lower-half digits end a number, upper-half digits continue it. Six check digits hold a 32-bit FNV-1a checksum of the payload seeded with the player name (all arithmetic masked to 32 bits), then every digit is shifted by an LCG keystream seeded from the name. Codes are grouped by 4 with `-`; spaces and `-` are ignored on input. Decoding never loops unbounded and rejects foreign characters, codes over 400 chars, wrong checksums and dangling continuation digits.
- `save_load.lua` (`InitSaveLoad`, called from `main/trigger_init.lua`): `-save` / `-load <code>` for players 1–7.
- Format version 2 (block 9), in order: `2`, hero number, hero level, hero total XP, gold, skill count `n`, `n` skill levels, then 6 hero slots and 3 pet bags × 7 slots; each slot is `0` (empty) or `item number, charges`. Hero and item numbers are positions in `HERO_TYPES` / `ITEM_TYPES`: append new entries at the end, never reorder. Bump `FORMAT_VERSION` when the layout changes.
- The profession is the hero number (`HERO_TYPES` holds every profession hero). The skill list is `Professions.savedSkills(heroTypeId)`: the profession row's `skills`, or the base hero's `BASE_SKILLS` row in `heroes/professions.lua` (H001 A005 A006, H004 A02Z A02U, H00K A000 A001, H002 A01S A003), both append only; other heroes save `n = 0`. A level is the current `GetUnitAbilityLevel` (0 = not learned: a tier-2 skill before its Tier-2 Book I, a base skill not bought). A tier-2 hero type must be appended to `HERO_TYPES` before its row goes live.
- Save binds every saved item to the saving player (`Items.bind`, see Equipment) and writes the code to `RestoriaORPG\<name>  <hero> (<level>).txt` for that player only.
- Load validates (`SaveLoad.parse(values, maxLevelOf)`, before anything is removed): level 1–125, gold ≤ 1,000,000, charges ≤ 1000, known hero/item numbers, exact length; `n` at most the hero's list (a shorter list, from before skills were appended, leaves the rest at defaults); every level at most the ability's level count; a base skill at level `k` needs hero level `1 + 2 (k - 1)` (gameplay constant level skip, no base skill overrides it) and the base levels together at most the hero level (one skill point per level). Failures print `Load failed: invalid code` / `invalid skill levels` / `code from another map version`. Level counts come from `ABILITY_IF_LEVELS`, measured once in `InitSaveLoad` on a dummy `h01T` (unlearned skills are on no unit).
- Then it removes the player's units and the ground items bound to them, creates the hero at `LoadingAreaRed*` and levels it one level at a time (so level-up triggers fire) before restoring XP, restores skills (`Professions.grantSkills` for the granted ones at 1, then `Professions.applyLevels`: each saved level above 0 is added if missing and set, a 0 stays unlearned; `SelectHeroSkill` repeated for base skills, so unspent skill points stay right), creates the pet `U002` at hero level + 5 with 2 bags and orders it to follow, sets gold, drops the saved items, bound to the player, at the hero and pet spots, and calls `Items.refresh(hero)`.
- Version 1 codes (no skill count or levels) still load: profession skills at their defaults via `grantSkills`, base skills unlearned with all points free.
- Not saved: stats from tomes, quest progress.

## Experience and gold (`exp_gold.lua`)

- Exp Init: `udg_PlayerNumber` = user slots 1..7 playing; `udg_ExpGain = 0.93 + 0.07 × players`; announces rate.
- Exp onDie Lisener: neutral-hostile non-hero deaths, excluding wisps/boss adds/chests (`n00X n011..n015 e002 h024..h028 uplg n00L`).
  Bounty by creep level: 1-10 `rand(1,2)+L/2`, 11-20 `rand(4,5)+L/1.8`, 21-30 `rand(7,9)+L/1.6`, 31-40 `rand(12,15)+L/1.4`, else 0.
  Exp = `rand(L/2, L) + (maxHP+maxMP)/15 + 2L`, × `udg_ExpGain`. Every enemy-of-creep living non-illusion hero within 900
  gets full bounty gold and exp (not split), except pets `U002`. Level gap penalty 0/±1/±2/±3/±4/±5 = ×1/.95/.90/.85/.80/.75, more → 0.
  Floating `+N Gold`/`+N Exp` shown only to the owner (local text tags).

## Equipment (`items.lua`)

- **Bound items**: `Items.bind(item, player)` / `Items.ownerOf(item)`, a Lua table keyed by the item object (in game the
  same item always comes back as the same Lua object: `items_object_identity`). Written by shop purchase, save/load and
  craft. `Items.forgetRemoved()` (every 30 s from `Items.init`) drops entries of removed items (type id 0); the list
  holds the item objects, so their handle ids are not recycled meanwhile.
- **Item level**: required hero level is the item's life (`GetWidgetLife`). Text tags visible to everyone.
- **Slots** (only `udg_HeroPlayer[pid]`): `EQUIPMENT_SLOTS` maps item type + item level to a slot; `EQUIPMENT_RULES[slot]`
  lists `{need = {{slot, count}, ...}, message}` checked in order, counts include the picked item:

| Type / level | Slot | Rejected when (first match) | Message |
|---|---|---|---|
| permanent 0 / 1 / 2 | helmet / chest / boots | 2 of that slot | 2774 / 2773 / 2772 |
| charged 0 | cloak | 2 cloaks | 2758 |
| charged 1 | one-hand | 3 one-hand; a two-hand; 2 one-hand + a shield | 2771, 2770, 2769 |
| charged 2 | shield | 2 shields; 2 one-hand; a two-hand | 2765, 2764, 2763 |
| charged 3 | two-hand | 2 two-hand; a one-hand; a shield | 2768, 2767, 2766 |
| power-up 0 / 1 / 2 / 3 | gloves / ring / amulet / belt | 2 gloves / 3 rings / 2 amulets / 2 belts | 2762 / 2761 / 2760 / 2759 |

  Pets and other units carry anything that passes the bound and level checks.
- **Hero-only items**: `HERO_ONLY_ITEMS`, one entry: `I013` Amulet of Noaru for `H00G` Druid.
- A new rule is a table row; a new validation is a function in `VALIDATORS` (order = list order).
- Validators run only for units of user-controlled players: a respawned boss (Neutral Hostile, level 0) must keep the items `Boss` gives it (Noaru's `I013`/`I007`); the pickup still runs craft, gold and the change notifications.

## Spell / heal power (`item_stats.lua`, `core/stats.lua`, block 2)

Item values are `Stats.define(itemCode, {spellPower = ..., healPower = ...})` rows in `item_stats.lua`
(spell power: I00H .05, I000 .10, I031 .15, I02M .20; heal power: I00H .05, I02G .10, I00B .10). A new item is one row;
defining an item twice or an unknown stat errors at load.

- `Stats.get(unit, stat)` returns the sum over the unit's 6 slots (duplicates stack) plus any `Stats.addSource` contribution,
  but only for the player's hero (`udg_HeroPlayer[pid] == unit`); pets and other units read 0.
- The `Items` dispatcher calls `Stats.refresh(unit, leaving)` before the `onChanged` handlers on every pickup, drop and bag
  switch, so handlers already see the new values. Values are cached per unit object; the cache is dropped on UnitDex
  deindex, and a unit without a cache computes on first read.
- Hero swaps need nothing extra: a new hero (profession, `-load`) has its own cache, and the hero check happens on read.
- Consumers: `heroes/spells/{elf,high_elf}.lua` and `SkillScaling.amount` (every profession damage skill, `heroes/skill_scaling.lua`) multiply damage by `(spellPower + 1)`, `Heal.apply` multiplies every scripted heal by `(healPower + 1)` of its source.
- Tests: `tests/stats_test.lua`, `autotest/tests/stats.lua` (pickup/drop, duplicates, pet bag switch, recipe 13 consuming
  I00B, profession swap, `-load`).

## Creep respawn (`creep_respawn.lua`, Respmob)

- Respmob start: `udg_Respmob_time=25`, `+0.10 s/level`, check period `udg_Respmob_chastota=5`; resp player list = Neutral Hostile;
  "watching" players = all user-controlled; `udg_Respmob_dont_spell='ANcl'` (never checked).
- avtostart: each preplaced Neutral Hostile unit except bosses/adds (`n004 n00G n00E n008 n00I n00N n00Y n00W n00X e002 n010 n00Z n011..n015`)
  gets **`SetUnitUserData(u, slot)`** and arrays `udg_Respmob_baza_{angle,location,pleer,timelife,timer_life,type,unit}[slot]`.
- dead: `GetUnitUserData(dying) > 0` → `timer_life[ud] = gametime + timelife[ud]`.
- gametime (every 5 s): `udg_Respmob_gametime += 5`; runs units life unless running. units life: for each due slot, if the spawn
  point is not visible to any user player → Respmob life (remove corpse, create same type/owner/facing, set user data). `TriggerSleepAction(0.10)` per due slot.
- Resb RB Lisener: boss death → new 240 s timer in `udg_RB_Resp_Timer[1..3]` (consumed by the boss Resp triggers, documented elsewhere).

## Craft (`craft.lua`, block 5)

Data: the `RECIPES` table, one row per recipe `{result = "I01E", needs = {{"I01K", 2}, {"I01I", 1}, ...}, effect = optional}`
(default effect `PolyMorphDoneGround`). `Craft.compile(rows)` validates at load and errors on: a result or ingredient that is not
an `I???` rawcode, empty needs, a count that is not a positive integer, an ingredient listed twice, two recipes with the same
result or the same needs, and recipe cycles (a result that is, directly or through other recipes, its own ingredient).
`SafeCall(Craft.init)` from `InitCustomTriggers` probes every rawcode with `CreateItem` and errors on item types the map lacks.
The compiled list is `Craft.recipes`.

- **Who crafts**: `Craft.run(unit)`, called by the `Items` dispatcher after validation on every accepted pickup (and when a
  picked charge stack merged). If `unit` is the player's hero (`udg_HeroPlayer[pid]`) or pet (`udg_Pet[pid]`), the
  ingredients are the hero's 6 slots plus the pet's 6 slots (its open bag; closed bags never count) and the result goes to
  the hero. Any other unit crafts alone from its own slots.
- **Matching**: `Craft.match(recipes, slots)` is pure: `slots` is `{{typeId, charges, owner = "hero"/"pet", slot}, ...}`, an
  item with 0 charges counts as one, charges of all stacks of a type add up. The first recipe in table order whose every need
  is held wins (same order as the old arrays). It returns the recipe and a plan `{{slot, take, remove}, ...}` that consumes
  hero slots before pet slots, in slot order, removing a stack when it is used up and lowering its charges otherwise.
- **Craft**: ingredients are consumed first (`RemoveItem` fires their drops, so stats and sets of the hero or pet recompute),
  then the result is created at the hero's feet, bound to the hero's owner (`Items.bind`) and given with `UnitAddItem`; when
  the hero's inventory is full it stays on the ground at the hero's feet, still bound. The effect plays on the hero.
- **Chaining**: the result's pickup goes through the dispatcher again, so a result that completes another recipe crafts it
  (Steel → Warlord's Helmet). `Craft.run` then rescans the slots and repeats until no recipe matches, so nothing works from
  stale data, and ingredients for two crafts give two results. Termination: every craft consumes ingredients and recipes are
  acyclic.
- Bag switches never craft (`Items.whileSwitchingBags`); ingredients brought into view by a switch count from the next pickup.
- Tests: `tests/craft_test.lua` (validation, matcher, hero + pet flow with stubs), `autotest/tests/craft.lua`.

| # | Result | Ingredients |
|---|---|---|
| 1-3, 11 | I01J Leather, I01I Cloth, I01K Steel, I01V Treated wood | resources + `[Recipe]` item (I01B, I01Z, I01C, I01D) |
| 4 | I01E Warlord's Helmet | 2 I01K, I01I, I01J, I00K, I022, I020 |
| 5-10 | I01L, I01O, I01Q, I01R, I021, I024 | see `RECIPES` in `craft.lua` |
| 12-18 | I02B, I02M, I02O, I02N, I027, I028, I026 | each: one unique component (I02Q..I02X, I02S) + I020 + resources |

## Teleport (`teleport.lua`)

Four shared dialogs `udg_TeleportDT[1..4]` (created in `generated/init_globals.lua:554`), buttons `udg_TeleportDbT1..4[]`.
Entering a trigger rect with the player's `udg_HeroPlayer` stops it and shows the dialog to that player; a click moves every
hero of the player except pets to the destination rect center. Level labels in button text are not enforced.
The move is `TeleportPlayerHeroes(player, rect)` (also used by the pet's town portal `A04X`); each dialog trigger maps its buttons to rects in a table.

| Dialog (rect) | Buttons → rect |
|---|---|
| 1 Great Forest (`TeleportT1`) | Wolf Forest→T1t1, Deep Forest→T1t2, Poisonous Lands→T1t3, Magic Grove→T1t4, Middlestone→T1T2 |
| 2 Middlestone (`TeleportT2`) | Bandit Camps→TP_bandits, Great Forest→T2T1, Frozen Valley (35-45 level)→TP_iceHills |
| 3 Teleport to World (`Rect_010*` ×7, loading area) | Great Forest→T2T1, Middlestone→T1T2 |
| 4 Frozen Valley (`Rect_083`) | Middlestone→T1T2 |

## Damage / heal printers

- `damage_printer.lua`: one `Damage.onAfter` handler (registered at file load) prints `R2I(event.amount)` (the final amount,
  after `onBefore` handlers) as a text tag for all players when it is above 0; blue-ish for `Damage.ELEMENTAL`, red on
  Neutral Hostile targets, grey otherwise. Sizes and duration come from the `Configuration` trigger (`udg_TextSize_dmg`,
  `udg_Text_Duration`); `udg_PlayerColors` is set there but unused here.
- Heal numbers (`core/heal.lua`, block 3): `Heal.apply(source, target, amount)` heals `amount × (1 + Stats.get(source,
  "healPower"))` (0 for anything but a player's hero, and for a nil source), capped at max life by the engine; dead targets
  are skipped. It prints a green `+N` of the actually healed amount (rounded; nothing when it rounds to 0) for all players
  and returns the healed amount. Callers: High Elf A000, Magic of Light A016, Deception of Death A01K, pet potion I017,
  Amatista life steal, Noaru bird +500. Boss resets, pet HP sync, regeneration and object-data potions do not print (owner
  decision: no polling). The Bribe Heal Event (`heal_printer.lua`, 0.05 s loop, `udg_NextHeal*`, `gg_trg_Heal_Unit`) is gone.
  Tests: `tests/heal_test.lua`, `autotest/tests/heal.lua`.

## Skill books (`skill_books.lua`, block 8)

Owner rule: profession skills grow only through books (one book per tier, the player picks the skill), up to level 5;
every profession skill has 5 data levels (numbers in the owner's Claude Docs project page (https://claude.ai/artifact/1FVkXFUCaBWyuMiEZCENJb), tab "Скиллы по уровням").
- `BOOKS` rows `{item, tier, skillTier}` (validated by `SkillBooks.compile`, made live by `SkillBooks.install(rows)`, production rows in `SkillBooks.ROWS`): `I02Y` tier 2, `I035` tier 3, `I037` tier 4, `I038` tier 5, all `skillTier = 1` (required hero level 15 / 20 /
  25 / 30 = the item's hit points, checked by `Items` on pickup; gold 500 / 750 / 1000 / 1250). A book of tier n raises one
  profession skill from level n - 1 to n. All four are in save/load `ITEM_TYPES` (appended 2026-11-29).
- Vendors: `n018` Dormat Spellbooks Vendor in the start town (-1984, 2688) sells `I02Y`, `I035` (its list also names
  `I036`, which does not exist); `n01B` Frozen Valley Spellbooks Vendor (copy of `n018`, neutral passive, (-18240, -9344),
  east of the town teleport) sells `I02Y`, `I035`, `I037`, `I038`. Boss drops of books are planned, not done.
- Tier 2 (no item types yet, so no rows; tested on fixtures): *Tier-2 Book I* `{tier = 1, skillTier = 2}` learns a tier-2 skill
  the hero lacks (`UnitAddAbility`, dialog "Select skill to learn"), *Tier-2 Book II* `{tier = 2, skillTier = 2}` raises one 1 → 2.
  A skill's tier comes from its profession row (a kept tier-1 skill stays tier 1), so tier-1 books never touch tier-2
  skills and tier-2 books never touch kept ones. Both item types must also go into `ITEM_TYPES` (save/load).
- On `EVENT_PLAYER_UNIT_USE_ITEM` with a book: candidates = the using hero's `Professions.of(type).skills` (row order) of the
  book's `skillTier` whose current level is `tier - 1` and whose ability has at least `tier` levels (not checked for tier 1:
  an unlearned skill is on no unit) (`SkillBooks.maxLevel`: `ABILITY_IF_LEVELS` of the
  unit's ability). Not a profession hero (base heroes, pets) → `TRIGSTR_5634` "Only profession heroes can use this Spellbook."; no candidate
  → `TRIGSTR_5635`; both refund the book, no dialog.
- Otherwise the player's own dialog (one `DialogCreate` per player, made on first use, with its own click trigger) lists the
  candidates plus Cancel; state lives in `pending[player]` (`SkillBooks.pending(player)`). Another book used while a dialog is
  open refunds the first one.
- Click (`SkillBooks.click(player, button)`): a candidate button sets that skill to `tier` (tier 1 adds it) on the hero that used the book only
  (re-checked: the hero still exists and the skill is still at `tier - 1`), with an effect and a chat line. Cancel, an unknown
  button or a failed re-check refunds the book. No fallback skill.
- Refund: the used charge goes back onto the same item when charges remained; otherwise a new book with 1 charge, bound to the
  used book's owner, is given to the hero (to the player's current hero if that one is gone; on the ground if the inventory is
  full). Inside the use event the book still occupies its slot, so refunds from there wait for a 0 s timer.
- Dialog cap: `MAX_CHOICES = 7` skill buttons plus Cancel; a profession with more skills fails at load instead of paging.
- Save v2 stores the book levels (see Save / Load); `SkillBooks.maxLevel` also measures level counts for load validation.
- Tech `R000` (same file): on hero level-up (not pets) its level follows the hero level. Object data still requires it on A049
  (Elfie) and A02D; the profession skills A012/A01R/A00V/A017 lost their `R000` requirement (2026-11-29).
- Tests: `tests/skill_books_test.lua` (also tier-2 fixture books), `autotest/tests/skill_books.lua`, `tier2_book_learn_fixture` (`autotest/tests/tier2.lua`). Dialog clicks cannot be faked by natives, so the
  autotests pass the real buttons of the shown dialog to `SkillBooks.click` (the click trigger itself is untested).
  `IssueNeutralImmediateOrderById` purchases are rejected at both vendors, so `skill_books_frozen_valley_shop` checks the
  vendor's type, owner, name and place but not its sell list (that is object data, `objedit get map/war3map.w3u n01B usei`).

## Vote kick (`vote_kick.lua`)

Chat `-` (players 0..11). `-kick <n|name|color>` starts a 60 s session (allies only, players 1..7, initiator auto-yes,
victim cannot vote); `-yes` / `-no` (exact match, so `-normal` is no vote); abort `-stop|-abort|-cancel` only by the player named `ORPGamer`.
`udg_VKSetup[5]` is overwritten every 60 s by VKRefresh with the count of playing slots 1..7. VKEndKick (timer `udg_VKTime`):
kick if `yes == VKSetup[5] - 1` (No votes ignored) → `CustomDefeatBJ` + remove all the player's units.

## Suspicious code

Save/load:
1. `codegen.lua:51-52` — `Encode(51)` returns `""`. Any saved value of exactly 51 vanishes and shifts every later field:
   item index 51 = `I00V` Book Of Profession: Mage, gold = 51, or a security checksum of 51 (valid code rejected).
2. `codegen.lua:78-81,169,204` — `Decode("")` loops forever. Reached by `-load -` (empty after strip) or a code ending in a marker.
   JASS op limit used to abort it; in Lua it should freeze the game for everyone (unverified).
3. `codegen.lua:186` — `SubString(str, l - i, i)` passes a length where an end index is expected. Works only if the native
   returns the tail for `end < start` (unverified); otherwise every load fails with "Wrong username".
4. `triggers.lua:337-339` vs `195-196` — save writes 7 hero slots (3..9), load reads 6 (3..8), so bag items are read from 9..29 and
   index 30 is never read. It is harmless only while hero slot 7 and bag slot 6 are always empty.
5. `triggers.lua:235` — bag items are bound to `GetOwningPlayer(GetTriggerUnit())`, which is nil in a chat event. Bound onPickup then
   rejects them for everyone, including the bag library's own `UnitAddItem` on bag switch (likely, unverified in game).
6. `triggers.lua:203-208,231-237` — empty slots bind key `GetHandleId(nil)=0`. Saving also binds borrowed items to the saver.
7. `triggers.lua:302,313` — no validation of `Load[0]` (hero index > 14 gives unit type 0) or `Load[1]` (huge loop). The checksum is an
   order-insensitive digit sum, trivially forgeable, so codes for any hero, level, gold or items can be crafted by hand.
8. `triggers.lua:297` — `-load` can be repeated at any time: it removes all units and re-creates hero, items and gold.
   Ground items are removed only if bound. Abilities are never saved, so spellbook upgrades are lost (block 9 saves them).

Other systems:
9. `creep_respawn.lua:76,159` — Respmob stores its slot in unit user data, which is also UnitDex's index (`libs/unit_dex.lua:133-155`).
   Preplaced creeps get user data before UnitDex's 0 s enumeration, so UnitDex skips them. Respawned creeps have their UnitDex index
   overwritten. `Respmob dead` (`:139`) fires for any indexed unit (heroes, pets, bosses), so their death schedules a respawn of
   creep slot = their UnitDex index, and `Respmob life` removes and recreates that creep even if it is alive. Unit Event / Heal / Bag
   lookups by user data are wrong for creeps.
10. ~~Per-unit item set and spell power data keyed by handle id~~ — fixed: blocks 2 and 6 recompute from the slots and key
    state by the unit object, cleared on deindex; item binding moved to `Items` (block 4).
11. `exp_gold.lua:33-58` — `udg_ExpPointR` is multiplied in place inside the group loop. Penalties compound across heroes, and
    one hero more than 5 levels away zeroes exp for every hero after it. Gold is paid regardless.
12. ~~`item_drop.lua` — `udg_ID_Count = 8` so mobs 9-10 (n006 Sowuh, n003 Wild Owl) never dropped; chance typos left four items at 0~~
    (fixed 2026-11-30: `Drops` rows, see Drops).
13. ~~`item_drop.lua` — `udg_ID_Place` and Trophy leaked locations~~ (`Drops` uses coordinates).
    ~~`creep_respawn.lua` leaks a timer per boss death~~ (fixed with the boss respawn); ~~its init leaks a force and a group~~ (block 10).
14. ~~Wietlol ISS: asymmetric buff keys, duplicate pieces counted, shared A02V stripped when one of two sets dropped~~ — fixed in
    block 6 (`ItemSets`).
15. ~~`skill_leveling.lua:54-67` — one global dialog and button/list arrays for all players; a second player's spellbook rebuilt the
    first player's dialog; Cancel did not refund the book~~ (block 8: `skill_books.lua`, one dialog and state per player, refunds).
16. ~~`teleport.lua` — Loading-dialog Cancel is stored into `udg_TeleportDbT2[9]`, not `T3[9]`; group and location leaks~~ (block 10: one
    `TeleportPlayerHeroes(player, rect)` helper with button → rect tables; the Loading dialog's camera distance now applies to the clicking
    player, it used `GetTriggerUnit()`, which is nil in a dialog event).
17. ~~`heal_printer.lua:106` — automatic heal detection dead (GUI Unit Event missing), Adjust triggers never enabled~~ (block 3: file
    deleted, scripted heals go through `Heal.apply`).
18. `vote_kick.lua:297` — name-based backdoor `ORPGamer` (spoofable on LAN). ~~`:333,352` create a new multiboard per vote and never destroy it~~
    (block 10: the votes update rows 1/2 of the vote board, as TRIGSTR_3863/3864 intended). ~~`:348` any chat starting `-no` counts as a No vote~~ (only exact `-yes` / `-no` vote now). `:445` uses equality and ignores No votes.
    The documented `[5]=6` and `[8]` abort player are dead config.
19. `exp_gold.lua:64-75` — text tags are created inside a `GetLocalPlayer()` block. This is usually safe, but `bj_lastCreatedTextTag` then
    differs per client. `codegen.lua:241` local Preload/ClearSelection is the standard safe pattern.
20. Every damage instance creates a global text tag (100-tag pool).
    ~~`main/trigger_init.lua:272` runs `ConditionalTriggerExecute(gg_trg_Recipe_Engine)` on a nil trigger~~ (block 5: removed).
21. YDWE locals where still left (`commands/player.lua`) keep raising `ydl_localvar_step` by 3
    per run and never lower it. `GetHandleId(trigger) * step` passes 2^31 after roughly 700 runs. Hex keys
    `0x8…`-`0xF…` are > int32 in Lua. Hashtable keys stay consistent only if the runtime truncates Lua integers to int32 the same way on Save and Load (unverified).

## Item Value Points: armor (owner decision 2026-11-29)
Items are balanced with the Value Points system of the owner's design doc (budget `10 + 4 x item level` VP per item; set
bonus = 50 % of one item's VP). Armor is expensive: **15 VP per armor point**, and one item carries at most
**item level / 5 + 2** armor (level 35: 9, level 40: 10). Existing items are not changed; new items (Frozen Valley block 3
first) follow the rule.
