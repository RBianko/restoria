# Game systems (`src/systems/**`)

Scope: items (pickup/drop dispatcher), bag, drops, item_sets, save_load, exp_gold, equipment, item_stats, creep_respawn
(minus the three boss `Resp *` triggers), craft, teleport, damage_printer,
skill_books, vote_kick, hold_move, buff bar, stat panel. Libraries are documented separately; this file covers how systems use them.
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
| `hold_move_rules.lua`, `hold_move.lua` | (Lua) `HoldMoveRules` (pure state machine), `HoldMove` (engine glue) | mouse down/up/move, unit order, death and deselect events, `-holdmove` |
| `buff_bar_rules.lua`, `buff_bar.lua`, `buff_bar_panel.lua` | (Lua) `BuffBarRules` (pure), `BuffBar` (glue, scripted entry API), `BuffBarPanel` (frames) | 0.05 s timer, `Spells.onCast`, death and deindex, `-buffs` |
| `stat_panel_rules.lua`, `stat_panel.lua`, `stat_panel_panel.lua` | (Lua) `StatPanelRules` (pure rows), `StatPanel` (glue), `StatPanelPanel` (frames) | `Items.onChanged`, hero level, unit index, 1 s timer, frame clicks, `-stats` |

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
| 2 level | required hero level = item life (HP); level `< life` → dropped, floating text `Required Level: N`. The level is the unit's own, a pet `U002` included (hero level + 5, so a level-1 hero's pet carries up to level 6; owner, 2026-12-07); the hero still cannot take or use an item above its own level | any unit (non-heroes have level 0) |
| 3 slots | `EQUIPMENT_SLOTS` / `EQUIPMENT_RULES` tables (see Equipment) → dropped, a gold message naming the cause to the owner | only `udg_HeroPlayer[pid]` |
| 4 hero class | `HERO_ONLY_ITEMS` (`I013` → `H00G` Druid) → dropped, `This item can only be equipped by Druid` to the owner | all but pets `U002` |
| 4b unique | `UNIQUE_ITEMS` (I03W, I03X, I03Y, I520, I521, I522, I597, I598, I599, I59A, I59B, I02P): another one already in the hero's slots → dropped, `You can equip only one Unique item.` | only `udg_HeroPlayer[pid]` |
| 5 craft | `Craft.run(unit)` (see Craft): the hero and the pet craft together into the hero | any unit |
| 6 gold coin | `GoldCoin_OnPickup`: `I029` gives rand(10..15) + 2 × unit level gold | any unit |
| 7 notify | `Stats.refresh(unit)`, `ItemSets.refresh(unit)`, then `Items.onChanged` handlers | any unit (stats and sets count only for the hero) |

Steps 1–4 are skipped for an item that is no longer held (merged into a stack); craft still runs because charges changed.
Drop: notify with the dropped item as `leaving` (`Stats.refresh(unit, item)`, `ItemSets.refresh(unit, item)`: the item is
still in its slot during the drop event). Spell/heal power and set bonuses are recomputed from the slots on every
notification, so they cannot drift. `Items.refresh(unit)` runs the same notification on demand: `Professions.swap` calls it
after moving the items, so the new hero's stats and set tiers are recomputed once more after the old hero is gone.

Shop purchase (`EVENT_PLAYER_UNIT_SELL_ITEM`) binds the sold item to the buyer.

### Stacking and binding (2026-12-02, anti-dupe)
A save binds every saved item to the player and a load removes every item bound to that player (`Items.boundTo(p)`: ground,
closed bags, any unit), so a saved charge must never leave a bound item. The Inventory library asks
`Items.mayStack(holderOwner, held, incoming)` before merging and in its stackable-slot searches: an unbound stack joins
anything; a bound one joins only a stack of the same owner or a loose one, and only when the holder's owner is that owner.
`Items.stacked(held, incoming)` then gives a loose held stack the incoming binding. A split piece is bound like its stack.
Closed dupe paths: split off a saved stack and drop the piece, then `-load`; merge a saved stack into a fresh loose one (or an
ally's stack, which also skipped the bound check because stacking runs before validation), then `-load`; a saved item left in
a closed bag or held by another unit, which the old ground-only cleanup (`EnumItemsInRect`) missed. Tests: `items_test.lua`,
`save_load_test.lua`, autotests `items_stack_*`, `save_load_no_stack_dupe`.

### Bags
The pet gets 2 extra bags at pick/load (`s__Bag_setBagAmount(pet, 2)`); casting `A04Y` cycles them. A switch drops
every carried item (`UnitRemoveItem` + hide) and re-adds the next bag's items (`UnitAddItem`), which fires real
drop/pickup events. `s__Bag_setCurrentBag` wraps the switch in `Items.whileSwitchingBags(unit, fn)`:
- the dispatcher ignores the unit's pickup/drop events during the switch: no validation, craft or gold coin;
- afterwards the unit is notified once (stats and sets recompute; a pet gets neither), so `Items.onChanged` fires once;
- `Items.switchingBags(unit)` tells other listeners (the `QuestKit` collect count) that a pickup is only a switch.
Items moved into a closed bag by FullInventory (`s__Inventory_addItem` when the 6 slots are full) never fire a pickup;
its pickup callback asks `Items.admitsToBag(unit, item)` first (bound and level checks as above, user-controlled units only):
a refused item stays on the ground with the same floating text and the unit stops.

## Drops (`drops.lua`, items block part 1, 2026-11-30)

All creep and boss loot is data in `drops.lua`; one `Events.onUnit(DEATH)` handler, registered by `Drops.init`.
- **Data**: `ZONES = {{zone, creeps = {{unit, groups}}}}` and `BOSSES = {{boss = "<Boss.define id>", items}}`.
  - **Creep drop groups** (owner 2026-12-07, every open-world creep): a creep row is a list of groups
    `{name = "recipes", chance = 2.5, items = {...}}`. Each group rolls once on its own (`random() <= chance`); a hit drops
    exactly one item of the group, picked by weight. Groups are independent, so one kill can drop one item from several
    groups. A group item is a rawcode (weight 1), `{"I540", 12}` (weight; fractions allowed) or `{make = "<maker>", weight = n}`;
    either table form may carry `when`. An item whose `when` is false is left out of the pick; a group with no open item
    does not roll.
  - **Group kinds**, sorted from item data (`tests/item_rules_test.py` checks every item sits in its kind): `recipes` =
    recipe scrolls (`iwbr` scrolls in `Craft` recipes), 2.5 % (owner 2026-12-09, was 5 %); `materials` = resources (`rat3` base: Animal Skin I01F, Torn
    Cloth I01H, Frost Shard I03I, Grave Dust I540, Ghoul Claw I541, Ectoplasm I542), 10 %, or the creep's old material chance
    where that was above 10 (tuned by level); `gear` = everything else (equipment and consumables), 5 % up to Magic Grove,
    the old sum of the gear rows in Frozen Valley and The Deadly Way; `crafted` = finished craft results, the old sum
    (0.1 % per item, the group at most 0.5 %). Weights inside a group are the old per-item chances, so proportions hold.
  - **`resources`** (owner 2026-12-09, "точечно"): 2.5 %, equal weights, on 14 of the 21 creep types (two per zone): low
    tier materials (Animal Skin I01F, Torn Cloth I01H, Iron Ore I01G, Wood I01U, Thread I016) in the zones up to Magic
    Grove, mid tier (Cloth I01I, Leather I01J, Steel I01K, Treated Wood I01V, Sharpening Stone I023) from the Bandit Camps
    on, picked by the creep's theme (beasts skin / leather, spiders thread, humanoids and bandits cloth / steel /
    sharpening stone, forest things wood, undead cloth / steel); never an item of the creep's `materials` group, never a
    high-tier material or an Enhancement Stone (`tests/drops_test.lua`, `tests/item_rules_test.py`).
  - **`elixirs`** (owner 2026-12-09): 2.5 % on every creep type, the HP and the mana elixir at equal weight, of the tier
    sold in the town that serves the zone ("Elixirs" below has the zone table).
  - **Boss groups** (owner 2026-12-07, `design/boss_loot.md`): a boss row `{boss = "<Boss.define id>", groups = {...}}`
    is a list of groups, each exactly one kind: `always = true` (every open entry drops), `slot = true` (draws
    `Drops.slotSize(players)` different open entries by weight: 1 at 1-3 players, 2 at 4-7) or `chance = n` (the creep
    rule: one roll, a hit drops one entry by weight). Entries: in `always` `"I029"` or `{"I029", count = n}`; in slots
    and chance groups `"I03W"` (weight 1) or `{"I03Q", weight, count = n}`; `{make = ..., weight = n}` and `when` as in
    creep groups. `count` (default 1) is the number for 3 players; in a group with `scaled = true` it becomes
    `Drops.scale(count, players)` = `max(1, floor(count * players / 3 + 0.5))`, otherwise it stays as written.
    `count = {low, high}` (2026-12-10) rolls a uniform integer per hit with `Drops.randomInt` (`GetRandomInt`, synced)
    before the scaling; a rolled 0 is no hit (no item, no announce line) at any participant count. Compiled as
    `countRange = {low, high}` with `count = nil`; `Drops.rollBoss(groups, players, random, randomInt)` takes the int
    roll as its fourth argument (default `Drops.randomInt`).
- **Validation at load** (`Drops.compile`, errors stop the map script like `Craft`): rawcode shape, chance in (0, 100],
  weight above 0, unknown fields on rows, groups and items (an old `items`/`pick` row is rejected), group names present
  and unique per row, at least one group per row and one item per group, a unit in two rows, duplicate zone names or
  boss ids, bad `when`/make shape. Boss groups: exactly one kind; `count` a positive integer or a range `{low, high}` of integers
  with 0 <= low < high (no other fields); an entry whose range starts at 0 does not make a row never empty; `scaled` only on `always` and chance groups; a slot has at least 2 entries and no rawcode twice (it
  promises different items). Creep groups take neither `always`, `slot`, `scaled` nor `count`.
  **At init** (`Drops.verify`, `SafeCall`): every item type exists (`CreateItem` probe), every creep unit type exists
  (`CreateUnit` probe in the pet storage rect `_110`), every boss id is a `Boss.define`, every `make` names a registered
  maker. Since 2026-11-30 (third zone) a problem switches off only its own row: `Drops.verify` returns the problems and the
  set of broken rows, `Drops.init` installs every other row (`row.live = true`) and then raises one `Lua error:` listing
  the skipped rows. So a zone whose creeps or boss come from another branch never costs the other zones their loot.
- **Rolls** (pure; `random` is `Drops.random` = `GetRandomReal(0, 100)` in game, tests replace it):
  `Drops.rollGroups(groups, random)` takes compiled groups (not a creep row, so boss rows can use it later) and returns the
  hit items: per group one roll against `chance`, then on a hit one more roll for `Drops.pickWeighted(entries, roll)` (the
  roll scaled to the summed weights; 0 is the first item, 100 the last). `Drops.rollBoss(groups, players, random)` rolls
  a boss row in group order and returns `{entry, count}` hits: `always` gives every open entry with no roll; a slot draws
  `min(Drops.slotSize(players), open entries)` times, one `random()` per pick, removing each pick from the pool (so
  the second item is drawn from the rest by the same weights); a chance group is exactly the creep rule. A slot or chance
  group with no open entry takes no roll. `random() = 0` makes every chance group hit and every slot take its first
  entries in order; `random() = 100` makes every chance group below 100 miss and every slot take its last entries
  (last first). The autotests use these two values.
- **Death**: hidden units drop nothing. A boss row matches only the unit currently bound to that boss
  (`Boss.get(id).unit`: the preplaced unit and every respawn, never a stand-in of the same type); the roll takes
  `players = max(1, Drops.participants(def))`. Its items are created at the death point and announced to all (dashed
  line, `Congratulations! You killed: <Boss.define name> !`, "Your reward:", one line per hit: the item name, plus
  ` x<count>` when the count is above 1, dashed line). A creep row matches by unit type (any owner, also boss adds of
  that type); a drop plays the FlakTarget effect at the death point.
- **Participants** (owner 2026-12-07: "к тем кто убивал босса, а не просто в игре"): `Drops.participants(def)` =
  `BossMeter.participants(def.id, def.gen)`, the players with a damage-meter row in the fight that ended in this kill
  (damage to the boss or a fight-owned add, or healing in the fight area; `systems/bosses.md` "Boss damage meter"), never
  the players in the game; a death with no fight counts 1. It reads the running record or the one the death just
  finished, so the order of the death handlers does not matter (production: `Boss.init`, `BossMeter.init`, then
  `Drops.init`; `tests/boss_loot_participants_test.lua` checks both orders). The participant count sizes the slots and
  scales the `scaled` counts; tests replace `Drops.participants` like `Drops.random`.
- **Spawn** (`Drops.spawn(hits, x, y, source)`, a hit is an entry (count 1) or `{entry, count}`): an item created with
  charges (resources, `rat3` with `iuse` 1) takes the count as charges, split into more stacks at its stack limit
  (`s__ItemStack__staticgetindex`: `I020`, `I5E2`, `I5E3` 5, others 25); an item without charges (keys, gear, makers) and a powerup (Gold Coin
  `I029`, created with 1 charge; `IsItemPowerup`) are made `count` times. Returns the items and one `{item, count}` line per hit (the announce lines).
- **Makers** (extension point for random-affix items): `Drops.maker(name, function(x, y, dyingUnit) return item end)` at file
  root; the maker creates the item itself (e.g. a base item plus rolled affixes) and returns it. No production maker
  exists yet; tests register one.
- Introspection for tests: `Drops.creeps` (compiled creep rows with `zone`, `unit`, `groups` = `{name, kind = "chance",
  chance, entries}`, entries with `code`/`make`, `weight`, `count`, `when`), `Drops.bosses` (`boss`, `groups` =
  `{name, kind, chance, scaled, entries}`; `row.live`, `row.def` after init).
- Not in `drops.lua`: per-unit tables of four other preplaced units, set in World Editor and generated from `war3mapUnits.doo` (`generated/unit_item_tables.lua`, attached in
  `generated/units.lua`, the preplaced unit only, gone after its first death or respawn): `n00H` at (-1100, -5341) I00S 100 % (moved by the owner in b020),
  `njgb` at (4709, 89) `kymn` 100 %, `njg1` at (644, -3333) `modt` 1 %, `osw1` at (-180, -1990) I002 50 % (from 2026-12-02 to 12-03 it sat on the inactive Way Gate by mistake). Quest reward rolls
  live in the quest code (`systems/quests_and_world.md`).
- Other recipe sources in Magic Grove (audit 2026-12-07, no kill drops twice: one `Drops` death handler, no item tables on
  `n006`/`n003`, no other death handler creates items for them): Noaru's waves spawn `n006`/`n003` adds that roll the
  creep groups like any creep, and the repeatable quests `sowuh_energy` / `owl_rage` pay 70 % for one item of six, mostly
  these recipes.

Per kill: a group's chance is the chance that the kill drops one item of it; an item's own chance is the group chance x
its weight / the group's summed weights (a Sowuh recipe: 2.5 x 1/4 = 0.625 %). "Any" is the chance that a kill drops anything.

| Zone | Creep | Groups: chance %, items (weight where not 1) | Any |
|---|---|---|---|
| Wolf Forest | `n001` Forest wolf | materials 10: I01F; gear 5: I00F, I00I; elixirs 2.5: I017, I018 | 16.64 |
| | `n002` Big wolf | gear 5: I00C, I008, I00G; resources 2.5: I01F; elixirs 2.5: I017, I018 | 9.69 |
| | `n005` Old Wolf | materials 10: I01F; gear 5: I00A, I015; resources 2.5: I01H; elixirs 2.5: I017, I018 | 18.72 |
| Deep Forest | `n009` Beorn | materials 10: I01F; gear 5: I00H 5, I00D 6; elixirs 2.5: I017, I018 | 16.64 |
| | `n007` Evil beorn | materials 10: I01F; gear 5: I00J, I02C, I01P; resources 2.5: I01U; elixirs 2.5: I017, I018 | 18.72 |
| | `n00H` Beorn Shaman | materials 10: I01H; gear 5: I018 10, I00B 5, I000 5; resources 2.5: I016; elixirs 2.5: I017, I018 | 18.72 |
| Poisonous Lands | `n00C` Spider | recipes 2.5: I01M; gear 5: I02H, I00B, I000; crafted 0.1: I01L; resources 2.5: I016; elixirs 2.5: I566, I567 | 12.04 |
| | `n00D` Poisonous spider | recipes 2.5: I01N; gear 5: I02G, I02E, I00L; crafted 0.1: I01O; resources 2.5: I01F, I016; elixirs 2.5: I566, I567 | 12.04 |
| Magic Grove | `n006` Sowuh | recipes 2.5: I02R, I025, I02W, I022; crafted 0.4: I02N, I024, I027, I01E; resources 2.5: I01U; elixirs 2.5: I566, I567 | 7.68 |
| | `n003` Wild Owl | recipes 2.5: I02T, I01T, I01A, I02Q; crafted 0.4: I02O, I01Q, I021, I026; resources 2.5: I01F; elixirs 2.5: I566, I567 | 7.68 |
| Bandit Camps | `n00J` Bandit | resources 2.5: I01I, I01K; elixirs 2.5: I566, I567 | 4.94 |
| | `n00K` Burgal | resources 2.5: I01I, I023; elixirs 2.5: I566, I567 | 4.94 |
| Frozen Valley | `ngh2` Cold Ghost | recipes 2.5: I044, I045; materials 10: I03I; gear 1: I03C; resources 2.5: I01I; elixirs 2.5: I568, I569 | 17.42 |
| | `ndmu` Fallen Guardian | recipes 2.5: I045; materials 12: I03I; gear 2: I039, I03A; resources 2.5: I01K, I023; elixirs 2.5: I568, I569 | 20.07 |
| | `n019` Frost Wraith | recipes 2.5: I561 0.75, I562 0.75, I044 0.5; materials 14: I03I; crafted 0.2: I03R, I03U; elixirs 2.5: I568, I569 | 18.41 |
| | `n01A` Frostbound Guardian | recipes 2.5: I560, I562; materials 16: I03I; gear 0.5: I039; crafted 0.2: I03N, I03U; elixirs 2.5: I568, I569 | 20.71 |
| The Deadly Way | `n5C1` Bonewalker | recipes 2.5: I555; materials 12: I540; gear 2: I502, I500; elixirs 2.5: I56A, I56B | 18.02 |
| | `n5C4` Plague Ghoul | recipes 2.5: I565 0.75, I555 0.5; materials 12: I540 12, I541 10; gear 1: I503; crafted 0.1: I516; elixirs 2.5: I56A, I56B | 17.26 |
| | `n5C5` Necrotic Acolyte | recipes 2.5: I554, I553 0.5; materials 14: I540; gear 1: I505; resources 2.5: I01I; elixirs 2.5: I56A, I56B | 21.09 |
| | `n5C6` Wailing Banshee | recipes 2.5: I564 0.75, I554 0.5; materials 14: I540 14, I542 10; gear 0.5: I505; crafted 0.1: I513; elixirs 2.5: I56A, I56B | 18.74 |
| | `n5C7` Plague Abomination | recipes 2.5: I563, I553; materials 20: I540; gear 0.5: I500; crafted 0.1: I510; resources 2.5: I01J; elixirs 2.5: I56A, I56B | 26.3 |

Crafted items (owner rule 2026-12-02): every `RECIPES` result comes finished only from bosses. A creep row drops the
recipe scroll instead, and the finished item at 0.1 % (the cap is 0.5 %, `tests/item_rules_test.py`). Set pieces that drop
from creeps (one per Frozen Valley and Deadly Way set) got their own recipes I560-I565; set pieces that drop only from a boss
stay boss-only.

The Deadly Way creep types come from the game lane; the helpers `n5C2` Bone Pile and `n5C3` Risen Bonewalker have no row
(`CreepRespawn.helper` forbids it). Zone names are labels (teleport destinations by creep position). The Bandit Camps row (`n00J` Bandit, `n00K` Burgal,
2026-12-09) holds only the `resources` and `elixirs` groups; the four stock Draenei placed there (`ndrd`, `ndrf`,
`ndrs`, `ndrw`) have no row.
Boss rows (owner 2026-12-07, `design/boss_loot.md` section 2; pinned by `tests/drops_test.lua` `BOSS_TABLE`). Weights in
slots; `always` and material counts are for 3 participants and scale (`scaled = true`); the `unique` group and the slots
never scale. Chain trophies (`Chain.STEPS`) go into a `trophies` always group that does not scale, gated by
`Chain.trophyDrops`; Taro's key `I019` sits in his `trophies` group. Details per boss: `systems/bosses.md`.

| Boss | Lvl | always (x for 3 participants) | gear slot | recipe slot | book slot | chance groups |
|---|---|---|---|---|---|---|
| `vulfern` | 5 | I029 x2, I01F x3 | I02A 15, I00K 30, I02U 25, I00A 15, I00C 15 | I01B 40, I01Z 40, I01M 20 | I001 50, I002 25, I00Y 25 | materials 50: I01H x2, I020, I01J; unique 9.6: I598 |
| `bernaoz` | 10 | I029 x3, I01J | I012 20, I00B 25, I00L 20, I00J 20, I01L 15 | I01M 50, I01N 30, I022 20 | I00S, I004, I00W, I00X 25 each | materials 60: I01K x2, I020 x2, I01I; unique 9.6: I599 |
| `taro` | 12 | I029 x3, I01I (+ trophies I019) | I02C 25, I01P 25, I01O 20, I000 15, I02G 15 | I01N 50, I01M 30, I025 20 | I00U, I00V, I003, I00Z 25 each | materials 60: I01J x2, I020 x2, I01K; unique 9.6: I59A |
| `amatista` | 20 | I029 x3, I020 x4 | I02I 25, I01E, I024, I026, I02N 15 each | I025, I02Q, I022, I02R 25 each | I02Y 40, I035 60 | materials 80: I01J x3, I01I x2, I01K x2; unique 9.6: I02P |
| `noaru` | 27 | I029 x3, I020 x3 | I007, I013, I027, I028, I02M, I02O 12 each, I02Z 14, I030 14 | I02S, I02X, I02W, I02T, I01T 20 each | I02Y 20, I035 40, I037 40 | materials 75: I023 x3, I01K x3, I01V x3; unique 9.6: I59B |
| `cospar` | 35 | I029 x4, I596, I5E2 x0-3 | I588, I589, I58A, I58B, I58C, I58D 1 each | I593, I594, I595 1 each | I035 20, I037 40, I038 40 | materials 60: I01K x4, I01I x3, I01J x4; unique 9.6: I597 |
| `askara` | 37 | I029 x4, I03J, I03I x3, I5E2 x0-3 | I03Q 30, I03R 20, I03S 20, I03B 15, I03C 15 | I561 40, I03Z 30, I044 30 | I037 50, I038 50 | materials 60: I01Y x2, I01W x2, I01X x2; unique 9.6: I03W |
| `cronk` | 41 | I029 x4, I03K x2, I03I x4, I5E2 x0-3 | I03T 30, I03U 20, I03V 20, I03D 15, I03A 15 | I562 40, I040 30, I045 30 | I037 25, I038 75 | materials 60: I01X 2 x2, I01W x2, I01Y x2; unique 9.6: I03X |
| `balar` | 45 | I029 x5, I03L, I03I x5, I5E3 x0-3 | I03P 30, I03N 20, I03O 20, I03E 15, I039 15 | I560 40, I041 30, I03M 30 | I038 40, I2B1 60 | materials 60: I01Y 2 x3, I01W x2, I01X x2; unique 8: I03Y |
| `grif` | 55 | I029 x6, I543 x2, I540 x6, I5E3 x0-3 | I512, I514, I518 25 each, I511 9, I515 8, I517 8 | I563, I564, I565 2 each, I550, I551, I552 1 each | I2B1 30, I2B2 30, I2B3 20, I2U1 20 | materials 60: I541 x4, I542 x4, I01Y x4; unique 22.4: I520 10, I521 10, I522 8 |

Random-affix items, when they come, are a `Drops.maker` plus `{make = ..., weight = ...}` entries in these groups.

Legacy (removed 2026-11-30) and its bugs, for the record: `IDSetup` set `udg_ID_Count = 8`, so `n006` and `n003` (rows 9-10) never
dropped; typos left `n001` item 3 (`ID_Chance3[2]` instead of `[1]`), `n00D` items 3 and 4 (`Chance2[8]`, `Chance4[7]`) and the
third item of rows 9-10 at chance 0; `Item5`/`Chance5` were never set; `udg_ID_Place` leaked when nothing dropped. Boss loot came
from three places: `IDBInit` (type-based, every kill), the preplaced unit's generated table (first kill only) and `Boss.define`
`loot` (respawns only, a copy of the generated table); `Trophy` was a fourth trigger.

## Item sets (`item_sets.lua`, block 6)

Data: the `SETS` table, one row per set
`{name, tooltip = "A04Z", buffs = {"B01I", "B01K", "B01J"}, items = {...}, tiers = {[2] = "A02V", [3] = {"A03L", ...}}, stats = {[2] = {spellPower = 0.05}}}`,
validated at load (one buff per piece count, an item in one set only, unique tooltips, no tier above the piece count, stats only
names `Stats.isStat` knows). A tier is one ability or a list; `stats[n]` adds `Stats` values (spell / heal power, the combat
stats) from n pieces up (cumulative), read by `Stats` through `ItemSets.addStats(unit, totals, leaving)`.

| Set (tooltip) | Items | 2 pc / 3 pc | Tooltip buffs (level 1/2/3) |
|---|---|---|---|
| Bandit `A04Z` | I027 I028 I026 | A03K damage 15 / A03L STR 10 | B01I B01K B01J |
| Sage `A02G` | I02M I02N I02O | A045 INT 5 + spell power .02 / A044 MP 100 | B01L B01M B01N |
| Warlord `A054` | I01E I02B I021 | A03T armor 3 / A03R HP 150 | B01H B01P B01O |
| Huntress `A058` | I01Q I024 I01R | A03J damage 15 / A05C AGI 10 | B01Q B01R B01S |
| Frostbound `A06V` | I03N I03O I03P | A06M armor 3 + A06N HP 150 / A06O STR 10 + A06P HP/s 8 | B01T B01U B01V |
| Askara's `A06W` | I03Q I03R I03S | A06Q MP 100 + spell power .05 / spell power .04 + heal power .04 | B01W B01X B01Y |
| Packleader's `A06X` | I03T I03U I03V | A06R damage 15 + A06S AGI 10 / A06T AGI 8 + A06U attack speed 5 % | B01Z B020 B021 |
| Gravewatch Bulwark `A5IR` | I510 I511 I512 | A5IG armor 3 + A5IH HP 200 / A5II STR 12 + A5IK HP 200 (item refactor 2; A5IJ HP/s 6 and the set's parry .05 unused since) | B5I0 B5I1 B5I2 |
| Mourning Weave `A5IS` | I513 I514 I515 | spell power .05 + heal power .05 / A5IL INT 10 + A5IM mana regeneration +150 % (`Imrp` 1.5; item refactor 2) | B5I3 B5I4 B5I5 |
| Ghoulhide `A5IT` | I516 I517 I518 | A5IN damage 20 + crit damage .25 (A5IO unused since 2026-12-08) / A5IP attack speed 6 % + A5IQ AGI 10 | B5I6 B5I7 B5I8 |
| Roadwarden `A599` | I588 I58D I590 | A590 armor 2 + A591 HP 100 / A592 STR 8 + A593 HP/s 6 | B590 B591 B592 |
| Exile's `A59A` | I58A I58B I591 | A594 MP 60 + heal power .04 / spell power .03 + heal power .03 | B593 B594 B595 |
| Highwayman's `A59B` | I589 I58C I592 | A595 damage 10 + A596 AGI 8 / A597 attack speed 4 % + A598 move speed (+3, see below) | B596 B597 B598 |

The three Bandit Camps sets (level 30, 2026-12-03, ops `tools/objops/feat-bandit-sets_{w3t,w3a,w3h}.json`): auras
A59C-A59K (3 per set, `like` A5IU), spellbooks `like` A5IR, buffs `like` B5I0. Two pieces of each set are Cospar quest
rewards (`quests_and_world.md`), the third is crafted from a Cospar recipe and Cospar's Seal (Craft). `A598` is an `AIms`
copy with `Imvb` 8, not 3: item move speed bonuses are assumed not to add up (the highest counts), so it adds 3 over
the Softsteps' own +5 (`A078`); confirmed in game 2026-12-03 (`bs_set_highwayman`).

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
- **Item with the same ability**: `UnitAddAbility` fails while an item gives the same id, and `UnitRemoveAbility` would strip
  the item's copy (see `libs.md`, Lua runtime facts), so set bonuses use set-only abilities (since the items block C,
  2026-11-30: Bandit/Huntress no longer share the item ability A02V, Sage no longer uses A00G/A00L of its own pieces). The
  guard stays: such a bonus is not added on top of the item's copy, and a 0 s timer refreshes once the leaving item's copy is gone.
- Tests: `tests/item_sets_test.lua`, `autotest/tests/item_sets.lua`; Bandit sets `tests/quest_rewards_test.py` (pieces,
  tier budget and buff texts), autotests `bs_*` in `autotest/tests/bandit_sets.lua`.

### Adding a set (wc3-forge recipe)
Create the objects bare in wc3-forge and fill every field with `objedit`, as in `ai_docs/tools.md` ("New items and abilities"); the
Frozen Valley sets (2026-11-30) were made that way: the spellbook, auras and buffs copy every entry of A04Z / A052 / B01I and
change name, spell list, buff and texts. Without wc3-forge (The Deadly Way sets, 2026-11-30) the same objects come from an ops
file: `objedit apply` with `{"op": "new", "obj": ..., "base": ..., "like": "<A06V | A06Y | B01T>"}` and `set` ops for name,
`spb1` per level, `abuf`, `fube`, `fnsf` (`tools/objops/deadly_way_items_w3a.json`, `_w3h.json`).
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
(v1 and v2 literal codes, round trips per hero kind, rejections, a tier-2 fixture row with unlearned skills), `tests/save_slots_test.lua`
(`SlotFormat`), `tests/save_slots_flow_test.lua` (`SaveSlots` with a simulated file system, read cache and sync), `autotest/tests/save_load.lua`,
`autotest/tests/save_slots.lua` and `save_load` in `gameplay.lua`. Design and engine experiments: `design/save_slots.md`.

Commands (players 1-7; `SaveSlots`, one `Events.onPlayerChat("-")` handler, the command word is case-insensitive):

| Command | Behaviour |
|---|---|
| `-save <name>` | Prints the code (60 s), then saves into the slot called `<name>`: an existing one is overwritten ("Saved over 'dru'."), else the first empty slot ("Saved as 'dru'."), else "All 10 slots are used". The player is bound to that slot. |
| `-save` | Prints the code, then saves into the bound slot; unbound: under the hero's fixed default name (`SlotFormat.DEFAULT_NAMES` by rawcode, e.g. `warlock`, `paladin`, `the_seer`; `hero` for a type not in it) when no slot has it, else "Slot 'warlock' holds another hero: -save warlock to overwrite it or -save <new name>." |
| `-load <name>` | Loads that slot through `SaveLoad.loadCode` and binds it; unknown: "No save called 'x'. Your saves: a, b." |
| `-load <code>` | Unchanged: any argument over 12 chars or with a `-` is a code. Binds no slot. |
| `-load` | Opens the saves menu (no saves: "You have no saves yet: -save <name>."). |
| `-load autosave` | Loads the autosave (below); the hero is bound to no slot, so a later `-save` behaves as for a new hero. None yet: "No autosave yet: it is written every 10 min and on level-up." |
| `-saves` | One chat line per slot, newest first: `dru - Warlock 45, 12 h 30 min`, `stolen - damaged save`; the autosave last, `autosave - Warlock 45, 12 h 30 min (automatic)`. |
| `-delete <name>`, `-delete #N` | Asks to repeat within 15 s, then empties the slot (old content, for a damaged slot the text as read from disk, to the backup file) and unbinds it. `#N` is the slot number `-saves` shows for a damaged slot without a readable name. `-delete autosave` works the same on the autosave. |
| `-autosave off`, `-autosave on`, `-autosave` | Stops or resumes this player's autosave for this game, or prints its state (any slot state; the choice is not stored, every game starts with it on): "Autosave is on: every 10 min and after a level-up. Saved items become bound to you." (the last sentence only with `AUTOSAVE_BINDS`), "Autosave is off. Only -save writes your hero."; with `SaveSlots.AUTOSAVE` off: "Autosave is disabled in this game; -save writes your hero."; another argument: "Use -autosave on or -autosave off." |

- Names: 1-12 chars of `a-z 0-9 _`, input lowercased by `SlotFormat.lowerAscii` (never `string.lower`, which follows each client's C locale); anything else is refused before saving ("Save names use letters a-z, digits and _ (up to 12)."). 10 slots per player.
- Autosave (`SaveSlots.AUTOSAVE`, on; one switch): one extra slot per player, named `autosave`, file `autosave.txt` next to the ten slots, not one of them. Every `AUTOSAVE_PERIOD` (600 s, one synced periodic timer) and `AUTOSAVE_LEVEL_DELAY` (1 s) after the player's hero (`udg_HeroPlayer`) gains a level (several level-ups in that second give one autosave), the current hero is written there with one grey chat line "Autosaved." (5 s); the game's first autosave of the player (with `AUTOSAVE_BINDS`) says "Autosaved. Items you carry are now bound to you. -autosave off stops it." (15 s) instead, since the binding is otherwise silent. A player who typed `-autosave off` is skipped by the timer and by level-ups (`SaveSlots.autosaveOn(p)`) until `-autosave on`. Like `-save`: `SaveLoad.codeFor` on every client, the table updated on every client, the file written only inside `GetLocalPlayer() == p`. Items (`SaveSlots.AUTOSAVE_BINDS`, true, owner 2026-12-10): the autosave binds every item it saves, like `-save`, so an item in the autosave can never be given away and loaded a second time (a bound item cannot be picked up by another player, and a load removes every item bound to the player); a player who wants to trade a fresh drop turns the autosave off. With `false` it calls `codeFor(p, {onlyBound = true})`, which binds nothing and saves only items already bound to the player (by `-save`, a shop, a craft, a load); an unbound drop is then an empty slot in the code. It also passes `keepBag = true`: the bags are read as they are, never switching the pet's open bag (`-save` still opens bag 0 first, which drops and re-adds the open bag's items); the open bag's data is the library's mirror of the pet's slots, the same data `-save` reads for bag 0. Skipped silently without a hero, while the slots are loading or failed, for a player who left. The levels a load sets one by one never autosave (`quiet` while `SaveLoad.loadCode` runs). Never touches a manual slot. The game's first autosave of a player copies the autosave read at game start (if any) to `backup\autosave.txt`, like `-save` and `-delete` back up a slot (with no start menu, a player who picks a new hero would otherwise lose the previous hero's autosave a second after the first level-up); later autosaves of the game overwrite without a copy; `-delete autosave` backs it up too. `-save autosave` is refused before the code is printed ("'autosave' is the automatic save: -save <another name>."). The menu lists it after the manual slots; `-load <unknown>` names it among "Your saves".
- The binding is per player, not per hero unit: a profession change keeps it; `-load <code>` and deleting the bound slot clear it.
- Synced decisions never use a localized value: the default name comes from `DEFAULT_NAMES` (every `HERO_TYPES` entry, `tests/save_slots_test.lua`), not from `GetObjectName`, which falls back to the stock hero's name in each client's language when `unam` is missing (`H00P` Paladin now has `unam` `TRIGSTR_8823` -> "Paladin" in `war3map.wts`, like the other tier-2 heroes; `tests/hero_names_test.py` checks that every `HERO_TYPES` entry has a `DEFAULT_NAMES` row and an English `unam` when one is stored). Class names appear only in labels, chat lines and the file comment.
- A player outside the save slots (not a user in slots 1-7) gets "Save slots are only for players 1-7 in a user slot; -save still gives a code." from every slot command.
- Until the player's slots have arrived `-save` prints the code and says "Your saves are still loading; the code above is your save.", the other slot commands say "Your saves are still loading."; after the 20 s timeout: "Saves could not be read this game; -save still gives a code."
- Saves menu: the player's own stock dialog (created in `InitSaveSlots`), one button per loadable slot, newest first, label `dru - Warlock 45 (12 h 30 min)` (the play time is left out when the label would pass 32 chars: a longer one wraps out of the button, seen with `soul_warden1 - Soul Warden 87 (100 h 33 min)`), plus `Cancel`. It opens only on `-load` (no argument); when the slots arrive and the player has at least one loadable slot he gets one chat line instead, `You have N saved heroes: type -load` ("1 saved hero" for one; damaged slots not counted; nothing without saves). `-save` and `-delete` close it; a click looks its slot up again by name ("That save is gone." when it no longer exists), so a stale menu in multiplayer never loads the wrong slot. A shown dialog pauses a single-player game, so autotests click it in the same frame (`SaveSlots.click`); the harness fails a test that leaves it open. The capture test `slots_menu_screenshot` runs only when `--only` names it: it opens the menu with `-load`, gives `Cancel` the hotkey C, logs `INFO SCREENSHOT save_menu_load` and waits for a watcher to capture the paused game and press C.

Files (`CustomMapData\RestoriaORPG\<player>\slot01.txt` .. `slot10.txt` and `autosave.txt`; overwritten and deleted content goes to `backup\slotNN.txt`, never read by the map):
- `<player>` = `GetPlayerName` at init with `< > : " / \ | ? *`, control chars and a trailing dot or space replaced by `_`. `SaveSlots.ROOT` (`RestoriaORPG`) is the autotest's hook.
- Payload, one ASCII line: `RSL1|name=dru|seq=17|played=45120|code=<code>` (`SlotFormat.encodePayload` / `decodePayload`: only `A-Z a-z 0-9 - _ | =`, at most 600 chars, unknown keys ignored, another header refused). `seq` = the player's highest + 1 (menu order), `played` = seconds with this hero across sessions (cosmetic, `Clock.now`). Hero and level for labels come from decoding the code with the owner's name (`SaveLoad.inspect`), so a slot that does not decode (another player's file, an edited code) is "damaged": listed by `-saves`, left out of the menu, never deleted automatically.
- File text (`SlotFormat.fileStrings`, plain JASS since `feat/save-slots-2`): the payload is cut into 150-char pieces, each injected as a JASS line `call SetPlayerName(Player(12 + k), "<piece>")` inside `PreloadFiles` (carriers `Player(12)` .. `Player(15)`, so 600 chars at most), then `PreloadFiles` is closed and the rest are plain `Preload` calls inside an uncalled JASS function `a`: a summary and `Manual load: -load <code>` split into lines of at most 200 chars (continuation lines start with two spaces). No Preload string exceeds 200 (`slots_long_code_file` checks the file on disk). The file holds no Lua user code: user code that raises inside a preload file crashes the game in `Preloader` itself (`systems/libs.md` "Files and sync"). Files in the old form (a Lua user-code block setting the tooltip of the stock ability `'Amls'`, Aerial Shackles) are still read but never written; the next `-save` to such a slot rewrites it in the JASS form. Read (`FileIO.read`): the four name carriers and the `'Amls'` tooltip to the sentinel `RSL?`, `Preloader`, read, restore; `SlotFormat.payloadFromCarriers` joins the names up to the first one still holding the sentinel, else takes the tooltip, else "missing". A missing file and an empty payload both read as an empty slot. A read that raises into the map is caught (`pcall`), the carriers restored and the slot synced as damaged; a file the engine skips (no carrier set) reads as missing; a payload edited into foreign characters or a code that does not decode is damaged; the other slots load either way, and the timeout is armed before the local read. What the engine does with a syntactically broken JASS file is the open probe `slots_broken_file_probe` (backlog).
- Crash guard (`reading.txt` next to the slots, `SlotFormat.guardText` / `guardKeys`): a slot file with broken JASS (a garbage line, a missing `endfunction`, an unknown native) crashes the game inside `Preloader` (2026-12-10, `systems/libs.md`), where no `pcall` reaches. The boot read first reads the guard (slot numbers and `a` for the autosave joined by `-`), then writes the guard naming the slot it is about to read before every read, and after the last read writes it back with only the slots it skipped. A slot named in the guard at start is not read: it is damaged ("#N - damaged save" in `-saves`, left out of the menu) until `-delete #N` (no backup: the file was never read) or any write to that slot (the autosave's next write for `a`) removes it from the guard. Autotests: `slots_crash_guard`, and `slots_crash_guard_probe` (alone with `--only`, two runs: the first crashes on purpose on a garbage slot 2 in `RestoriaORPG_autotest\crashguard`, the second finds slot 2 skipped; delete that folder by hand afterwards).
- The engine serves the first read of a path for the whole game, so all ten slots are read once at 0.5 s and never again; `-save` and `-delete` update the in-memory table on every client and write the file only on the owner's machine.
- The legacy per-save files `RestoriaORPG\<name>  <Hero> (<level>).txt` are no longer written; they stay on disk and their codes still load with `-load <code>`.

Sync (`SlotSync`, prefix `RSL`): at 0.5 s every client runs the boot for each user player in a playing slot; only the owner's client reads his ten slot files and `autosave.txt` and queues the slot table (eleven payloads joined by `\n`, the autosave last) in packets of `<index><total>` (two 2-digit numbers) + at most 240 chars; a 0.1 s periodic pump sends up to 4 queued packets. On every client the sync event reassembles each player's stream (`SlotFormat.reassembler`: out-of-order, duplicate or oversized packets reset it, at most 30 packets), parses the table (more than 11 lines: failed), decodes each slot and sets the state `ready`; a player whose data has not arrived after 20 s, or who leaves while loading (`EVENT_PLAYER_LEAVE`), is `failed`. The only `GetLocalPlayer()` blocks: the boot read + queue, the backup + slot write of `-save` and `-delete`, and the autosave write; the pump sends only what the local queue holds. No handles, randomness or `pairs` inside them.


- `codec.lua` (`SaveCodec.encode(values, owner)` / `SaveCodec.decode(code, owner)`): pure Lua. A list of non-negative integers becomes a code over a 56-char alphabet without look-alikes (`l I O 0 1`). Each number is variable length: lower-half digits end a number, upper-half digits continue it. Six check digits hold a 32-bit FNV-1a checksum of the payload seeded with the player name (all arithmetic masked to 32 bits), then every digit is shifted by an LCG keystream seeded from the name. Codes are grouped by 4 with `-`; spaces and `-` are ignored on input. Decoding never loops unbounded and rejects foreign characters, codes over 400 chars, wrong checksums and dangling continuation digits.
- `save_load.lua` (`InitSaveLoad`, called from `main/trigger_init.lua`, no chat triggers): `SaveLoad.codeFor(p)` (code, hero, level, or nil and the message; binds the saved items), `SaveLoad.loadCode(p, code)` (true, or false and why), `SaveLoad.inspect(code, owner)` (validated data, changes nothing). `save_slots.lua` (`InitSaveSlots`, right after it) owns the commands.
- Format version 2 (block 9), in order: `2`, hero number, hero level, hero total XP, gold, skill count `n`, `n` skill levels, then 6 hero slots and 3 pet bags × 7 slots; each slot is `0` (empty) or `item number, charges`. Hero and item numbers are positions in `HERO_TYPES` / `ITEM_TYPES`: append new entries at the end, never reorder. Bump `FORMAT_VERSION` when the layout changes.
- The profession is the hero number (`HERO_TYPES` holds every profession hero). The skill list is `Professions.savedSkills(heroTypeId)`: the profession row's `skills`, or the base hero's `BASE_SKILLS` row in `heroes/professions.lua` (H001 A005 A006, H004 A02Z A02U, H00K A000 A001, H002 A01S A003), both append only; other heroes save `n = 0`. A level is the current `GetUnitAbilityLevel` (0 = not learned: a tier-2 skill before its Tier-2 Book I, a base skill not bought). A tier-2 hero type must be appended to `HERO_TYPES` before its row goes live. Tier-2 heroes appended 2026-11-30 (numbers 16-19, permanent): `H00N` Rider, `H00U` Sorcerer, `H00V` Prophet, `H00M` Defender; tier-2 books `I2B1` / `I2B2` (numbers 134-135) are followed by The Deadly Way items I500-I552 (numbers 136-165, 2026-11-30, in creation order; `SaveLoad.ITEM_TYPES` is exposed for the data test), then `I2B3`, `I2B4` and the Ultimate Tome `I2U1` (166-168). The non-set recipes `I044`..`I048` are 169-176 and the shop Elixir of Health `I017` 177 (2026-12-02: it was missing, so saved elixirs vanished on load). The Bandit Camps quest rewards `I588` `I589` `I58A` `I58B` `I58C` `I58D` are 190-195 (2026-12-03), the crafted Bandit set pieces `I590` `I591` `I592`, their recipes `I593` `I594` `I595` and Cospar's Seal `I596` 196-202 (2026-12-03), Cospar's Gilded Sabre `I597` 203 (2026-12-07), the boss uniques `I598` `I599` `I59A` `I59B` 204-207 (2026-12-08), the Greater and Superior Enhancement Stones `I5E2` `I5E3` 208-209 (2026-12-09). `tests/save_items_test.py` fails when a shop, drop or recipe item is missing from `ITEM_TYPES` (quest items such as `I019` stay out). A tier-2 ultimate is saved as the last skill level (0 = locked; `systems/heroes.md` "Tier-2 ultimates"), so the Defender saves 5 levels; his older 4-level codes load with the ult locked and their second level (old Shield Wall) on Shield Slam.
- Save binds every saved item to the saving player (`Items.bind`, see Equipment); the slot file is written by `SaveSlots` (above).
- Load validates (`SaveLoad.parse(values, maxLevelOf)`, before anything is removed): level 1–125, gold ≤ 1,000,000, charges ≤ 1000, known hero/item numbers, exact length; `n` at most the hero's list (a shorter list, from before skills were appended, leaves the rest at defaults); every level at most the ability's level count; a base skill at level `k` needs hero level `1 + 2 (k - 1)` (gameplay constant level skip, no base skill overrides it) and the base levels together at most the hero level (one skill point per level). Failures print `Load failed: invalid code` / `invalid skill levels` / `code from another map version`. Level counts come from `ABILITY_IF_LEVELS`, measured once in `InitSaveLoad` on a dummy `h01T` (unlearned skills are on no unit).
- Then it removes the player's units and every item bound to the player wherever it is (unlinked from a bag mirror first), creates the hero at `LoadingAreaRed*` and levels it one level at a time (so level-up triggers fire) before restoring XP, restores skills (`Professions.grantSkills` for the granted ones at 1, then `Professions.applyLevels`: each saved level above 0 is added if missing and set, a 0 stays unlearned; `SelectHeroSkill` repeated for base skills, so unspent skill points stay right), creates the pet `U002` at hero level + 5 with 2 bags and orders it to follow, sets gold, drops the saved items, bound to the player, at the hero and pet spots with exactly the saved charges (also 0: a charged item kept at 0 charges no longer comes back with its object-data default), and calls `Items.refresh(hero)`.
- Version 1 codes (no skill count or levels) still load: profession skills at their defaults via `grantSkills`, base skills unlearned with all points free.
- Not saved: stats from tomes, quest progress.

## Experience and gold (`exp_gold.lua`)

- Exp Init: `udg_PlayerNumber` = user slots 1..7 playing; `udg_ExpGain = 0.93 + 0.07 × players`; announces rate.
- Exp onDie Lisener: neutral-hostile non-hero deaths whose type is not `ExpGold.excluded` (wisps/boss adds/chests `n00X n011..n015 e002 h024..h028 uplg n00L`, plus `ExpGold.exclude(code)` / `CreepRespawn.helper(code)` types).
  Bounty by creep level, rows of `ExpGold.BOUNTY` read by the pure `ExpGold.bounty(level, random)`: 1-10 `rand(1,2)+L/2`, 11-20 `rand(4,5)+L/1.8`, 21-30 `rand(7,9)+L/1.6`, 31-40 `rand(12,15)+L/1.4`, 41-60 `rand(16,20)+L/1.3` (2026-11-30, `design/location_45.md`), else 0. Test: `tests/exp_gold_test.lua` (every bracket edge).
  Exp = `rand(L/2, L) + (maxHP+maxMP)/15 + 2L`, × `udg_ExpGain`; maxMP includes `ExpGold.FORMER_MANA` ("Unit mana"). Every enemy-of-creep living non-illusion hero within 900
  gets full bounty gold and exp (not split), except pets `U002`. Level gap penalty 0/±1/±2/±3/±4/±5 = ×1/.95/.90/.85/.80/.75, more → 0.
  Floating `+N Gold`/`+N Exp` shown only to the owner (local text tags).
- One text per XP gain (2026-12-07): every scripted XP grant goes through `ExpGold.grant(hero, xp)` = `AddHeroXP(hero, xp, false)`
  (with eye candy on, the engine floated its own XP text beside the scripted `+N Exp` tag: the owner saw it twice) and,
  when the hero's level rose, the stock level-up effect `LevelupCaster.mdl` on its origin (eye candy off drops the
  engine's). Quest rewards (GUI quests and `QuestKit`) call `ExpGold.reward(hero, xp)`: the grant plus the same purple
  `+N Exp` tag floating over the hero, shown to its owner. Tests: `tests/exp_gold_test.lua`, `autotest/tests/exp_gold.lua`
  (`exp_kill_one_text` also fails if the engine adds kill XP of its own: `GrantNormalXP=30` is set in `war3mapMisc.txt`).

## Equipment (`items.lua`)

- **Bound items**: `Items.bind(item, player)` / `Items.ownerOf(item)`, a Lua table keyed by the item object (in game the
  same item always comes back as the same Lua object: `items_object_identity`). Written by shop purchase, save/load and
  craft. `Items.forgetRemoved()` (every 30 s from `Items.init`) drops entries of removed items (type id 0); the list
  holds the item objects, so their handle ids are not recycled meanwhile.
- **Item level**: required hero level is the item's life (`GetWidgetLife`). Text tags visible to everyone. Only the gate reads
  the life; the player board's GS sums the equipment Value Points instead (`systems/quests_and_world.md` "Player board").
  The life of every item whose name ends in `(Nth level)` is N (owner 2026-12-10; fixed then: `I00F` 1 -> 5, `I02G` 10 -> 15,
  `I013` 15 -> 20); recipes are left out (their suffix is the result's level, their life stays 1). An item without a level
  in its name whose tooltip has a line "Required: N Level" has life N: the eleven tier-1 profession books (2026-12-10:
  5 -> 10, the professions' `minLevel`). A hero below 10 cannot pick a book up ("Required Level: 10"); one he buys at
  the shop `n00M` is bought and lands at his feet (bound to him); his pet (hero level + 5) can carry it. Vulfern (level 5)
  drops three of them.
  `python3 -I tools/item_style.py levels` prints the ops, its lint fails on a mismatch. Besides the gate the life is read by
  the tools only (`item_style.Data.level` and the vault export prefer the name's level; the drop rule test compares it with
  the boss level: Taro (12) still drops `I02G`, exempt until the owner decides). Save/load, drops, craft and quest rewards
  create items with their default life and never set it.
- **Slots** (only `udg_HeroPlayer[pid]`): `EQUIPMENT_SLOTS` maps item type + item level to a slot; `EQUIPMENT_RULES[slot]`
  lists `{need = {{slot, count}, ...}, message}` checked in order, counts include the picked item; the pseudo-slot `hands`
  counts main hand + one-hand + shield items (owner 2026-12-10: "real slots"):

| Type / level | Slot | Rejected when (first match) -> message |
|---|---|---|
| permanent 0 / 1 / 2 | helmet / chest / boots | 2 of that slot -> `Head slot is taken.` / `Chest slot is taken.` / `Boots slot is taken.` |
| charged 0 | cloak | 2 cloaks -> `Cloak slot is taken.` |
| charged 4 | mainHand (wands, staves, arrows) | a two-hand -> `Two-handed weapon equipped.`; 2 main hand -> `Main hand is taken.`; 3 hands -> `Both hands are full.` |
| charged 1 | oneHand | a two-hand -> `Two-handed weapon equipped.`; 3 hands -> `Both hands are full.` |
| charged 2 | shield (off hand: shields, orbs, bows) | a two-hand -> `Two-handed weapon equipped.`; 2 shields -> `Off hand is taken.`; 3 hands -> `Both hands are full.` |
| charged 3 | twoHand | 2 two-hand -> `Two-handed weapon equipped.`; any hand item -> `A two-handed weapon needs both hands free.` |
| power-up 0 / 1 / 2 / 3 | gloves / ring / amulet / belt | 2 gloves / 3 rings / 2 amulets / 2 belts -> `Gloves slot is taken.` / `Both ring slots are taken.` / `Neck slot is taken.` / `Belt slot is taken.` |

  Messages are literals in gold (`|cffffcc00...|r`, `DisplayTimedTextToPlayer` 5 s to the owner), one per cause (owner
  2026-12-10; until then one text "You can only equip one type of this item. (Right or left hand)" for three causes).

  Allowed hand kits: main + one-hand, main + off hand, one-hand x2, one-hand + off hand, two-hand alone (and any one of them).
  Main hand items (item level 4 since 2026-12-10, `ilev` = `ilvo`, `tools/objops/feat-equipment-slots_w3t.json`): `I00H`
  Magic Branch, `I02G` Scout's Staff, `I031` Starweave Scepter, `I03B` Glacial Spire, `I03R` Askara's Hushwand, `I504`
  Rotwood Staff, `I01P` Huntress Arrows, `I01R` Huntress's Enhanced Arrows, `I03U` Packleader's Arrows. For the item rules
  (`tools/item_style.py`, slot `main hand`) a main hand item keeps the one-hand budget and weapon words: arrows are a physical
  weapon (not melee), wands and staves a magic weapon.
  The first tooltip line (`ides` and `utub`) of every equipment item is its slot label `|cff77bbff<Label>|r`, one per
  slot (owner 2026-12-10): `Head`, `Chest`, `Boots`, `Cloak`, `Main Hand`, `One-Hand`, `Off Hand`, `Two-Hand`, `Gloves`,
  `Ring`, `Neck`, `Belt` (until then free text: Breast, Shoes, Spine, Weapons, Right hand, Left hand, Two-Handed, Amulet).
  Recipes keep their own first line. `item_style.SLOT_LABELS`; `python3 -I tools/item_style.py slots` prints the ops, its
  lint fails when a label and the slot disagree. Tests: `tests/items_test.lua` (every allowed and refused kit, every message),
  `tests/item_rules_test.py` (`test_main_hand`, `BenchLoadouts`), `autotest/tests/items.lua` (`items_main_hand_*`,
  `items_arrows_once`).

  Pets and other units carry anything that passes the bound and level checks (a pet with its own level).
- **Hero-only items**: `HERO_ONLY_ITEMS`, one entry: `I013` Amulet of Noaru for `H00G` Druid.
- **Unique items** (validator 5, `UNIQUE_ITEMS`: I03W, I03X, I03Y, I520, I521, I522, I597, I598, I599, I59A, I59B, I02P;
  one per boss since 2026-12-08, `design/boss_uniques.md`): the player's hero holds at most one of them in its slots
  (a second copy of the same one included); the pet carries any. Every unique is unique by its stats (a signature stat over
  a limit or off its slot, "Item Value Points") and has exactly one named effect, coded in `systems/unique_items.lua`
  (`UniqueItems`). Rules for every effect: only the player's hero holding the item gets it (`udg_HeroPlayer`; a pet's or
  another unit's use of an item active does nothing and its engine cooldown is cleared); it ends when the item leaves the
  hero's slots (`Items.onChanged(unit, leaving)`: on a drop the leaving item still sits in its slot, so `holds` skips it);
  state is per unit, cleared on deindex, never saved. Item actives are `ANcl` copies with `aite` 1, `aher` 0, `Ncl1` 0,
  `Ncl3` 1, `Ncl5` 0, empty `acat`/`atat`/`aeat`, mana 0, their own order string, and on the item `iusa` 1 and `icid` = the
  ability (own cooldown group). Their cooldown lives in the script (`readyAt` per hero, `UniqueItems.useActive` or the
  effect's start function): a successful use and every inventory change of the hero set the engine cooldown to what the
  script has left (`BlzStartUnitAbilityCooldown`, `BlzEndUnitAbilityCooldown` at 0), so dropping, handing to the pet and
  picking up never skip a cooldown, and a test that shortens the table's `cooldown` shortens the engine's too.

  | Boss (lvl) | Unique | Stats (VP) | Effect |
  |---|---|---|---|
  | Vulfern (5) | `I598` Fang of the Predator, neck, 800 g | +4 Strength (`A3U1`), +2 % Critical Chance (32) | Go for the Throat: `Damage.critIf`, the holder's auto attacks on an enemy non-structure below 25 % of its max life (life before the hit) are sure crits at `1.5 + critDamage`, bosses included; `UniqueItems.THROAT`, pure `throatCrit(life, maxLife)` |
  | Bernaoz (10) | `I599` Bernaoz's Ancient Hide, chest, 1100 g | +2 Armor (`A066`), +50 Health (`A00K`), +3 % Parry (60) | Ancient Roar (active `A3U4`, no target, order `stampede`, 30 s): `RoarCaster` on the hero; every 1 s for 8 s each enemy within 450 that is not a hero, a structure, a boss or a human player's unit is ordered to attack the hero; for 8 s each enemy attack that hits the hero (`onAfter`, amount > 0) heals it 2 % of max HP (`Heal.apply` from the hero, `Heal.QUIET`, 0 s after the hit so a hero at full life still gets it, `VampiricAuraTarget`), at most 10 per roar; the heals of each 1 s step print as one summed green number (`Heal.showNumber` on the roar's step timer, the rest on the roar's end); bar entry `bernaoz_roar`; `UniqueItems.ROAR`, pure `roarStart`, `roarHeal` |
  | Taro'zulag (12) | `I59A` Taro'zulag's Voodoo Fetish, orb, 1200 g, no bonus ability | +5 % Heal Power, +2 % Spell Critical Chance (62) | Bloodlust: `Heal.onApplied`, a heal that restored life from the holder on another player's living hero gives it `bloodlustDelta(base)` attack cooldown (-0.2 s on 2.2 s, +10 % attack speed, `UnitDeltas` key `taro_bloodlust`) for 5 s, `BloodlustTarget` on both hands, bar entry `taro_bloodlust`; one per holder (healing another ally moves it, the first ally keeps it only while another holder's Bloodlust is on him), one per target (holders do not stack, a heal restarts the 5 s); `UniqueItems.BLOODLUST`, pure `bloodlustDelta`, `bloodlustMove`; `UniqueItems.bloodlustApply` for tests |
  | Amatista (20) | `I02P` Sting of Amatista, neck, 1300 g (until 2026-12-08 a level 15 gear-slot neck with -75 Health) | +10 Damage (`A3U2`, in `attackBonusAbilities`), +12 Agility (`A06F`), +3 % Critical Chance (102) | Queen's Web (active `A3U5`, unit, 600, order `web`, 20 s): the target is webbed 3 s (`WebTarget`); a non-boss target that is not a hero or a human player's unit is rooted by the Splinter root helper (prop window 0, counted per unit); the holder's attacks on it deal +20 % (`onBefore`, only while he holds the Sting); `UniqueItems.WEB`, pure `webOn`, `webFactor` |
  | Noaru (27) | `I59B` Noaru's Singing Orb, orb, 3000 g | +7 % Spell Power, +6 Intelligence (`A3U3`), +12 % Casting Speed, +1 Mana Regeneration (`A077`) (133) | Arcane Step (active `A3U6`, point, 500, order `volcano`, 25 s): `Dash.move` 0.25 s to the point clamped to 500 (stops before unwalkable ground, closed gates and blockers), `BlinkCaster` / `BlinkTarget`; for 2.5 s after landing every `Damage.deal` hit of the hero without `NO_CRIT` (physical or magic) is a sure crit (`Damage.critIf`); bar entry `noaru_step`; `UniqueItems.STEP`, pure `stepPoint`, `stepCrit` |
  | Cospar (35) | `I597` Cospar's Gilded Sabre, one-hand, 4000 g | +30 Damage (`A05V`), +10 Strength (`A5I1`), +6 % Critical Chance (178) | Duel (active `A3U0`, unit, 600, order `devour`, 30 s): 8 s duel; the holder deals +20 % to the opponent and takes 20 % less from it (`onBefore`, attacks and skills); a non-boss opponent that is not a hero or a human player's unit is ordered to attack the holder every 1 s; ends early when the holder's attack hits another enemy, when either dies, on the drop; `InnerFireTarget` over the holder, `CrippleTarget` on the opponent, bar entry `cospar_duel`; `UniqueItems.DUEL`, pure `duelStart`, `duelFactor`, `duelBroken` |
  | Askara (37) | `I03W` Seal of the Demoness, ring | +8 % Spell Power, +12 Intelligence, +5 % Spell Critical Chance, +10 % Casting Speed (178) | Hush (below) |
  | Cronk (41) | `I03X` Collar of the Hound, neck | +15 Agility, +250 Health, +6 % Attack Speed (`A06E`) (195) | Call of the Pack (below) |
  | Balar (45) | `I03Y` Frostrage, Axe of Balar, one-hand | +40 Damage, +15 Strength, +3 Armor (`A00Z`) (225) | Frostbite (below) |
  | Grif (55) | `I520` / `I521` / `I522` | Heartwood unchanged (232); Grove ring +10 All Stats, +300 Health, +8 % Dodge (230); Rootrender +80 Damage, +20 Strength, +9 % Critical Chance, +30 % Critical Damage (452) | Living Sap / Barkskin / Splinter (below) |

  Seal of the Demoness "Hush" (`Damage.onAfter`: non-attack damage above 0 by the hero holding I03W on a living enemy rolls
  `UniqueItems.random() <= 10`, silences the target for 2 s with a dummy `ANsi` like Askara, then 8 s cooldown per hero; pure
  `UniqueItems.hushRoll/hushReady`); Collar of the Hound "Call of the Pack" (item ability A06J, Feral Spirit: 2 `nwwg` for 30 s,
  90 s cooldown; `EVENT_PLAYER_UNIT_SUMMON` sets them to 1000 HP and 45 average damage when the summoner holds I03X);
  Frostrage "Frostbite" (stock `AIob` Orb of Frost on the item; `Items.onChanged` sets its bonus damage `Idam` to 0).
  Grif's uniques (The Deadly Way, 2026-11-30, numbers in `UniqueItems.SAP/BARKSKIN/SPLINTER`): Heartwood of Grif I520
  "Living Sap" (`Heal.onApplied`: a scripted heal whose source is the hero holding I520 also heals 25 % of the healed amount
  in 5 ticks over 5 s; the ticks heal with no source, so heal power does not apply twice and they never start another Living
  Sap); Ring of the Withered Grove I521 "Barkskin" (`Damage.onAfter`: a hit that leaves the holder alive below 35 % max HP gives
  +8 armor for 6 s (`UnitDeltas.timed`) and heals 15 % max HP in 6 ticks (`Heal.apply` from the hero), 60 s cooldown per hero;
  pure `UniqueItems.barkskinReady`); Rootrender I522 "Splinter" (`Damage.onAfter`, attacks of the holder on enemies: every 5th
  deals 60 + 1.0 x STR physical (`Damage.deal`) to every enemy within 250 of the target, target included, and roots the non-boss
  ones for 1 s with prop window 0, counted per unit, restored to `GetUnitDefaultPropWindow`; pure `UniqueItems.splinterStep`,
  `splinterDamage`, `UniqueItems.rooted(unit)` for tests).
  History: Cospar's Gilded Sabre came 2026-12-07 with +12 Strength, +3 % Attack Speed and `[Parry] 10 %` (the `parry` stat,
  before that the engine evasion `A59L`); 2026-12-08 the Parry went (owner: Parry only on shields and chests) and the Duel
  came. Objects: `tools/objops/feat-boss-uniques_{w3a,w3t}.json` (abilities `A3U0`-`A3U6`, no buff objects: every bar entry
  is scripted). Save numbers 204-207 (`I598`, `I599`, `I59A`, `I59B`; `I02P` and `I597` keep theirs).
  Tests: `tests/unique_items_test.lua` (every pure rule and number table), `tests/items_test.lua`, `tests/boss_uniques_test.py`
  (the twelve uniques: names, slots, gold, icons, tooltips, abilities and rows against the stat lines, VP window, signature,
  one effect line, the actives' fields and order strings, `UNIQUE_ITEMS`, save list, one `unique` group per boss),
  `tests/item_rules_test.py` (the unique lint), `autotest/tests/boss_uniques.lua` (`bu_*`), `autotest/tests/fv_items.lua`,
  `autotest/tests/deadly_way_items.lua`, `autotest/tests/bandit_sets.lua` (`bs_cospar_sabre_*`).
- A new rule is a table row; a new validation is a function in `VALIDATORS` (order = list order).
- Validators run only for units of user-controlled players: a respawned boss (Neutral Hostile, level 0) must keep the items `Boss` gives it (Noaru's `I013`/`I007`); the pickup still runs craft, gold and the change notifications.

## Spell / heal power (`item_stats.lua`, `core/stats.lua`, block 2)

`Stats` knows eleven stats of a player's hero: `spellPower`, `healPower` and the combat stats `critChance`,
`critDamage`, `spellCritChance`, `spellCritDamage`, `castingSpeed`, `dodge`, `parry`, `blockChance` (fractions) and
`blockAmount` (flat damage) (what they do: "Combat stats" below).
`Stats.isStat(name)` checks a name; item rows, set rows and sources take any of them.
Item values are `Stats.define(itemCode, {spellPower = ..., critChance = ...})` rows in `item_stats.lua`, sorted by code: 59 rows
since the boss uniques (2026-12-08; 53 after the item refactor, "Item Value Points" below), one per item with a scripted stat line (the tooltip's `%`
lines other than Attack Speed equal the row; `tools/item_style.py lint` checks it). Set tiers add
theirs through `Stats.addSource(ItemSets.addStats)`; a source gets `(unit, totals, leaving)`.. A new item is one row;
defining an item twice or an unknown stat errors at load.

- `Stats.addSource(fn, {live = true})` registers a live source: it runs on every `Stats.get` on top of the cached totals and
  is never cached, for values that follow skill levels, attributes and modes (Rage Strike, Lethal Precision, Druid Armour,
  Primal Balance); a live source must not read `Stats` itself.
- `Stats.get(unit, stat)` returns the sum over the unit's 6 slots (duplicates stack) plus any `Stats.addSource` contribution,
  but only for the player's hero (`udg_HeroPlayer[pid] == unit`); pets and other units read 0.
- The `Items` dispatcher calls `Stats.refresh(unit, leaving)` before the `onChanged` handlers on every pickup, drop and bag
  switch, so handlers already see the new values. Values are cached per unit object; the cache is dropped on UnitDex
  deindex, and a unit without a cache computes on first read.
- Hero swaps need nothing extra: a new hero (profession, `-load`) has its own cache, and the hero check happens on read.
- Consumers: `heroes/spells/{elf,high_elf}.lua` and `SkillScaling.amount` (every profession damage skill, `heroes/skill_scaling.lua`) multiply damage by `(spellPower + 1)`, `Heal.apply` multiplies every scripted heal by `(healPower + 1)` of its source.
- Tests: `tests/stats_test.lua`, `autotest/tests/stats.lua` (pickup/drop, duplicates, pet bag switch, recipe 13 consuming
  I00B, profession swap, `-load`).

## Combat stats (`core/combat_stats.lua`, owner decisions 2026-12-07)

Nine `Stats` of a player's hero, fractions except `blockAmount` (creeps, bosses, pets and summons read 0: they neither
crit, avoid nor block).
`CombatStats` holds the pure rules (`critPair`, `critFactor`; one replaceable roll `CombatStats.random`, `GetRandomReal(0, 1)`
in game) and `CombatStats.install()` (from `main`, after `Damage.init()`) plugs them into `Damage.rules` and `Heal.rules`.

- **Crit** (`CombatStats.CRIT_BASE` 1.5 for both pairs): a physical hit of a player's hero (an auto attack or `Damage.deal` kind
  `PHYSICAL`) rolls `critChance` and on a crit is multiplied by `1.5 + critDamage`; a magic hit (`ELEMENTAL`) rolls
  `spellCritChance` with `1.5 + spellCritDamage`; `Heal.apply` rolls the spell pair of its source. No roll is made when the
  chance is 0. Engine damage that is neither an attack nor a `Damage.deal` hit (stock spell damage, cleave splash) never crits.
- The crit is applied in the damage engine before every `onBefore` handler (they see the multiplied amount and
  `event.crit`); `Damage.critIf(predicate)` makes a hit that may crit a sure crit at the stat multiplier (Herald).
- **One rule for the whole map** (coordinator ruling): a direct hit crits, each target of an area hit rolls on its own;
  periodic ticks (damage or heal over time, zone and aura pulses), item procs, reflected or redirected damage and heals taken
  from damage (lifesteal, drain, leech) never crit. Those callers pass `Damage.NO_CRIT` / `Heal.NO_CRIT` as the fifth / fourth
  argument; a skill's own proc (Momentum crush, Brand of Light payout, Damned brand, Wind Walk backstab, plague kill heal,
  Lifebloom's final bloom) is a direct hit and may crit. Marked callers (36): `profession_skills.lua` DoT and HoT ticks;
  `fallen.lua` Unholy Ward leech, Blood Pact lifesteal, Deathless Rage heal-back; `warcrafter.lua` Thunder Cloud zaps;
  `prophet.lua` Sanctuary ticks; `paladin.lua` Seal ticks (damage and heal); `seer.lua` Storm Shield, Storm Totem and
  Maelstrom ticks; `keeper.lua` Lifebloom ticks, Thornbind heal, Grove ticks, Insect Swarm ticks; `soul_warden.lua` bleed ticks,
  Wolf form lifesteal; `overlord.lua` Soul Siphon damage and heal, Hex ticks, Plague ticks, Dread Radiance pulses; `rider.lua`
  Whirlwind pulses; `sorcerer.lua` burn ticks, Meteor fire; `sniper.lua` hawk hits (a summon's periodic hit); `damned.lua`
  Drain Spirit ticks and heal; `defender.lua` Shield Wall redirect, Retribution reflect; `unique_items.lua` Living Sap ticks,
  Barkskin heal ticks, Splinter; `pet.lua` pet HP elixirs; `grif.lua` bind drain heal. Boss and creep callers stay unmarked
  otherwise (their source never has the stats).
- **Dodge and Parry** (owner rule 2026-12-07): any auto attack on a player's hero (melee or ranged, from any side, creeps and
  bosses alike) rolls `dodge`, then `parry` when the dodge failed; Block only sees what is left. Skills (`Damage.deal`), stock spell damage and magic are never avoided. Cap (coordinator
  ruling, the owner has not answered): the combined chance `1 - (1 - dodge)(1 - parry)` is at most `CombatStats.AVOID_CAP`
  (0.5); above it both chances are scaled by one factor (`CombatStats.avoidChances`). An avoided attack lands 0
  (`BlzSetEventDamage(0)`), floats a white "Dodge" / "Parry" over the hero (`Damage.onAvoided` in the printer) and runs no
  `onBefore`, `onFinal` or `onAfter` handler, so none of our on-hit hooks (Retribution, Shield Wall, block, lifesteal,
  ward leech, boss meter, cast pushback, Cospar's aim break) reacts to it. The engine still counts the swing as a hit
  (seen in game 2026-12-08, `cs_avoided_attack_engine_effects`, `libs.md` "Combat stats"): the attacker's stock on-hit
  effects still land on the hero (a bash stuns and deals its bonus damage, envenomed weapons and slow poison tick, an orb of
  frost slows), the attacker's engine crit still floats its red `N!` with the original amount next to "Dodge", and stock
  cleave splashes the hero's neighbours from the original amount; threat and target choice are the engine's and do not
  change. A known limit (`backlog.md`), no workaround in the map: creeps with bash keep stunning through a dodge.
- **Block** (2026-12-08, the owner's stat panel lists it beside Dodge and Parry; not an avoid, so not in the 50 % cap):
  an auto attack on a player's hero that was not avoided rolls `blockChance` (capped at 100 %, `CombatStats.blockChance`;
  at 100 % no roll) and on a hit loses `blockAmount`, never below `CombatStats.BLOCK_MINIMUM` 3, a hit of 3 or less is
  untouched (`CombatStats.blocked`, the old `HeroPassives.blocked`). No roll when the chance or the amount is 0. Skills
  (`Damage.deal`) and stock spell damage are never blocked. `Damage.rules.block` runs after the crit and after every
  `onBefore` handler (Difficulty's hostile factor, Spirit Form's reduction, Spirit Link's split, ...) and before the
  `onFinal` ones; a hit that lost something carries `event.blocked` (the amount taken) and floats a white "Block" like
  "Dodge" / "Parry" (the printer's `onAfter`), next to its number. Two sources add: chances add, amounts add. Order
  change against the old private rolls: Druid Armour was an `onBefore` handler registered in `HeroPassives.init`, before
  `Warcrafter.init`'s Spirit Link, so a linked druid used to block from the whole hit and now blocks from his kept share;
  Primal Balance already ran after every other handler, so its order is unchanged.
- **Private rolls left on heroes** (by design not combat stats, each with its own test hook): Paladin Brand of Light
  A2L3 (`Paladin.roll`, 20-28 % of the paladin's attacks brand the target), Seal of the Demoness I03W "Hush"
  (`UniqueItems.random`, 10 % of the holder's skill hits silence, 8 s cooldown). Seer Maelstrom and Warcrafter Thunder Cloud
  pick a random target per tick (`GetRandomInt` over a list), which is a choice, not a proc. Engine procs of stock item
  abilities (Frostrage's Orb of Frost slow) stay the engine's. Crit, dodge, parry and block have
  no private roll left: every one goes through `CombatStats.random`.
- **Casting Speed** (owner decision 2026-12-07, Lineage 2 style: Attack Speed and Casting Speed are two stats): a `Cast`
  skill's time is divided by `1 + castingSpeed` (`Cast.timeFor`, read when the cast starts and for the hold); the cast bar
  shows the shorter time. No cap (the 50 % cap of the caster rebalance was removed by the owner on 2026-12-10): +100 %
  halves a cast, +300 % quarters it, it never reaches 0; the stat panel shows the plain percentage. Since the caster rebalance each caster's
  filler has its cooldown equal to its cast, so Casting Speed shortens both and raises the filler's rate (the vault's
  "+20 % gives a mage 1-2 %" is gone: about +8-16 % DPS at +25 %); Soul Siphon's pulses also follow it. Other cooldowns
  (nothing in the map reduces them), other channel ticks (`Channel`) and boss windups (`CastBar.overhead`) are untouched.
  The hero's cast point is not scaled.
- **Sources** (2026-12-07, items 2026-12-08): item rows (45 items of levels 25-55 carry one or two of the seven, the
  item refactor below; the twelve boss uniques carry theirs as signature stats, e.g. `I599` `parry` 0.03 at level 10;
  Cospar's Gilded Sabre's `parry` 0.10 effect went on 2026-12-08), set rows (Ghoulhide 2 `critDamage` 0.25;
  Gravewatch Bulwark 3 gives +200 Health through `A5IK` since item refactor 2, no parry), and two live skill sources:
  Rage Strike A012 (`critChance` 0.20, `critDamage` 0.25 x (level - 1), `HeroPassives.rageStrike`) and Lethal Precision
  A2H3 (`critChance` 15-27 %, `critDamage` 0.10 + 0.003 x AGI, `Herald.critStats`; `heroes.md`); block and dodge from
  two more live skill sources: Druid Armour A01B (`blockChance` 0.25, `blockAmount` 5 / 7.5 / 10 / 12.5 / 15 + 0.1 x STR,
  `HeroPassives.druidArmour`) and Primal Balance A2U4 (`SoulWarden.primalStats`: Wolf mode `dodge` 0.08-0.12 by level,
  under the cap with item dodge; Bear mode `blockChance` 0.25-0.33, +0.15 while a Spirit Form cast in Bear mode lasts,
  `blockAmount` 20 + 0.25 x STR; a hero has one profession, so the two block sources never meet); parry from Steel Armor
  A008 (1 % per rank) and Bulwark A2D1 (5 / 5.8 / 6.5 / 7.3 / 8 %), one live source `HeroPassives.armorParry` that counts
  Bulwark alone if a hero ever held both (`heroes.md`); casting speed from Regeneration of Magic A018 (3 % per rank,
  `HeroPassives.magicCastingSpeed`); spell crit chance from Arcane Aura A2S4 (3..7 % per allied player hero within 900,
  at most 4, `Sorcerer.auraCrit`, a cached source refreshed every second). Audit of the engine's own
  crit and evasion: no other hero skill (the `AEev` passive icons A2D4, A2F4, A2H3, A2O3, A2R1, A2U4 have `Eev1` 0) and no
  item or set ability uses them now; creeps keep theirs (`ACct` on n002 n004 n005 n00N n012 n013, `ACev` on n00J, bash
  `ACbh` / `ANbh` on nerw n008 n00G n00W), which is outside the rule.
- Numbers (`systems/damage_printer.lua`, `core/heal.lua`, `core/crit_pop.lua`, 2026-12-08 `feat/crit-popup`): a crit
  pops instead of floating (`CritPop.show`). It starts at the unit's overhead anchor, above its health bar, at 0.6 of its
  size, grows to 1.35 by 0.10 s (ease out), settles to 1.0 by 0.20 s (linear), holds still and fades from 0.9 to 1.3 s
  (`CritPop.CURVE`: `start`, `peak`, `peakAt`, `settleAt`, `fadeAt`, `endAt`; pure `CritPop.scale(t)`, `CritPop.alpha(t)`).
  Final sizes as before: physical `udg_TextSize_dmg x 1.6` (12), magic and heal 15. During the growth it slides sideways by
  a random -30..30 (`CritPop.OFFSET`, a velocity stopped at the peak) so that two crits on one target do not print on each
  other; no upward velocity. The pop lives 1.3 s, shorter than any floating number (2.0 s physical, 2.7 s magic and heal),
  so it never holds a text tag longer. One shared timer (`CritPop.TICK` 0.02 s) re-sets the text height of every live pop
  (`SetTextTagText`) from its age on `Clock.fine()` (`Clock.now()` moves in 1/16 s steps, `systems/libs.md` "G10"), drops a pop at 0.20 s and pauses when none is live
  (`CritPop.running()`, `CritPop.liveCount()`); nothing per number is left behind, the engine's lifespan destroys the tag.
  Colours (`CritPop.COLORS`, `CritPop.color(source, crit)`, percent RGB, normal -> crit): physical on a Neutral Hostile
  target `creep` 100/30/30 -> 100/20/20, physical on any other unit `unit` 90/90/90 -> 100/100/100, magic 60/60/100 ->
  45/60/100, heal 5/100/10 -> 30/100/30 (no gold). A normal number looks as before (magic and heal ones start at the
  unit's feet). "Dodge" / "Parry" / "Block" are white, size 10, from the overhead anchor at 100 with a 70-110 degree
  spread; summed heal numbers (`Heal.showNumber`) are plain green ones. Captures (gold crits, before the pop)
  `~/Downloads/claude/restoria/screens/crit_number{,_snow}{,_crop}.png`, `dodge_parry_tag{,_crop}.png`; of the pop (G10,
  2026-12-08) `crit_pop{,_snow}_{early,settled,hold,peak_held}{,_crop}.png`: crit clearly larger than the plain hit, still
  after its kick, readable on grass and snow.
  `Heal.apply` returns `healed, crit`.
- Tests: `tests/combat_stats_test.lua` (pure rules, the engine with a fake roll: per kind, `NO_CRIT`, non-hero units, area
  targets, forced crits, heals, avoidance order and cap, block: floor, cap, order after avoid, crit and onBefore, tags and
  crit colours per source), `tests/crit_pop_test.lua` (the curve, the colours per source, the shared timer and its sleep),
  `tests/cast_test.lua` (casting speed), `tests/skill_scaling_test.lua` (Rage Strike, Druid Armour), `tests/tier2_skills_b_test.lua` (Herald, Primal Balance per level and mode), `tests/passive_new_stats_test.lua` (the skill passives on the new stats),
  `tests/cospar_sabre_test.py`; autotests `cs_*` in `autotest/tests/combat_stats.lua` (crits with forced rolls, a DoT, Arrow
  Fan per target, dodge / parry on melee and ranged attacks, skills not avoided, the cap over about 200 attacks, casting
  speed on A001, Rage Strike levels 1 and 5, `cs_block_auto_attacks`, `cs_wolf_dodge_stat`; the engine-effects probe `cs_avoided_attack_engine_effects`; captures
  `cs_crit_number_screenshot` over grass and snow and `cs_dodge_parry_tag_screenshot`); `autotest/tests/crit_pop.lua`:
  `crit_pop_kinds` (a forced crit of each of the four sources makes one tag in its crit colour, created at 0.6, only a
  sideways velocity; the height the script set is sampled at 0.05 / 0.11 / 0.30 s: growing, overshoot, 1.0; the timer
  sleeps and touches no settled pop), `crit_pop_normal_unchanged` (normal numbers, quiet and summed heals), captures
  `crit_pop_screenshot` / `crit_pop_snow_screenshot` (frames `crit_pop{,_snow}_early` right after the crits, `_settled`
  at 0.3 s, `_hold` at 1.0 s, `_peak_held` at 0.3 s with the scale held at the peak), the Herald tests, `bs_cospar_sabre_*`, `pns_*` in `autotest/tests/passive_new_stats.lua` (each skill passive on the new
  stats per rank on a real hero, its stat panel row, removal, Knight -> Defender).

## Creep respawn (`creep_respawn.lua`, Respmob)

- Respmob start: `udg_Respmob_time=25`, `+0.10 s/level`, check period `udg_Respmob_chastota=5`; resp player list = Neutral Hostile;
  "watching" players = all user-controlled; `udg_Respmob_dont_spell='ANcl'` (never checked).
- avtostart: each preplaced Neutral Hostile unit whose type is not `CreepRespawn.excluded` (bosses, adds, chests: `n004 n00G n00E n008 n00I n00N n00Y n00W n00X e002 n010 n00Z n011..n015 n000 ndqp nsw3 nfov`, plus chain helpers)
  gets a slot in `CreepRespawnSlot[u]` and arrays `udg_Respmob_baza_{angle,location,pleer,timelife,timer_life,type,unit}[slot]`.
- dead: `CreepRespawn.died(unit, gametime)`: a unit holding a slot → `timer_life[slot] = gametime + timelife[slot]`.
- Chain hand-off (2026-11-30, for scripted creep chains such as creep → bone pile → risen creep): `CreepRespawn.handOff(from, to)` moves the slot from `from` (dead or alive) to `to`, points `udg_Respmob_baza_unit[slot]` at `to`, sets the slot timer to 0 (cancels a timer the death of `from` already started) and moves the `Difficulty` creep registration. So the timer starts only when the last link dies, and the respawn removes that link and creates the slot's original type once. Returns the slot, or nil when `from` has no slot, `to` is nil or `to` already holds a slot. `CreepRespawn.slotOf(unit)`.
- Helper types: `CreepRespawn.helper(code)` = no slot of its own (`CreepRespawn.exclude`), no XP and no gold (`ExpGold.exclude`), and an error if the type has a `Drops` creep row. Kill-quest credit is by exact type (QuestKit and the legacy Quest onKill), so a helper never counts as the creep it came from; a quest row that lists the helper type on purpose still counts it. Call it from an init function (not at file root of a module loaded before `creep_respawn.lua`). User: `DeadlyWayCreeps` (bone pile and risen bonewalker, `systems/quests_and_world.md`).
- Tests: `tests/creep_respawn_test.lua` (chain bookkeeping on stubs), autotest `creep_respawn_slot_handoff` (stock `nsog`/`nsoc` stand in for the pile and the risen unit on a preplaced `n019` slot; passes in game 2026-11-30).
- gametime (every 5 s): `udg_Respmob_gametime += 5`; runs units life unless running. units life: for each due slot, if the spawn
  point is not visible to any user player → Respmob life (remove corpse, create same type/owner/facing, set user data). `TriggerSleepAction(0.10)` per due slot.
- Resb RB Lisener: boss death → new 240 s timer in `udg_RB_Resp_Timer[1..3]` (consumed by the boss Resp triggers, documented elsewhere).

## Unit mana (owner rule 2026-12-07, branch `fix/unit-mana`)

- A non-hero unit type the map uses (placed in `war3mapUnits.doo` or named in `src/`) keeps mana only with an active skill: an ability cast by an order (target, point, no target, toggle or autocast). Passives, auras, inventories, shops and markers do not count. Heroes, the pet `U002`, dummy casters (max mana 999999: `h01T`, `n2W1`, `n2W2`, `n8E1`) and bosses (`systems/bosses.md`, no mana) are outside the rule.
- Max, initial mana and regeneration set to 0 (`tools/objops/fix-unit-mana_w3u.json`): `n001`, `n002`, `n005`, `n009`, `n00C` (wolves, Beorn, spider), the Amatista adds `n014`, `n015`, Noaru's sphere `n00X`, the banshee `n5C6` (its wail is scripted), and the NPCs `efon`, `h021`, `h02J`, `h5M0`. Every other used type with mana has an active skill.
- Experience counts max mana (`(maxHP + maxMP) / 15`); a creep's XP stays what it was (coordinator ruling 2026-12-07): `ExpGold.FORMER_MANA` (`exp_gold.lua`, above the kill handler) adds the old max mana of the XP-granting types that lost it, `n001` 15, `n002` 55, `n005` 65, `n009` 100, `n00C` 55, `n5C6` 200. `n014`, `n015`, `n00X` are XP-excluded adds; `efon`, `h021`, `h02J`, `h5M0` are never Neutral Hostile. `tests/unit_mana_test.py` derives the set from the ops file and the values from the objects of da94c50 (git); autotest `unit_mana_kill_xp`.
- Units that keep mana start full and respawn full: initial mana (`umpi`) equals max mana in object data for every used type, so a placed unit, a respawned creep (`CreateNUnitsAtLoc` in Respmob life) and a unit the code creates (boss adds, Deadly Way creeps) all get it from the engine; no script sets mana. Raised to the max: `emow`, `hmpr`, `hsor`, `n006`, `n007`, `n00D`, `n5C5`, `ndrd`, `ndrh`, `ndrm`, `ndrs`, `oshm`, `uban`, `uswb` (stock types without a record got one, `objedit new <id> <id>`). The generator ignores the doo's start mana (`tools.md`).
- Test `tests/unit_mana_test.py`: the classification (`ACTIVE` / `PASSIVE` stock ability ids, a custom ability counts as its base) and the used types in one place; stock mana comes from `tools/api/stock_unit_mana.txt` (`python3 -I tools/stock_units.py mana`), since a value inherited from the stock base is not in `war3map.w3u`. An ability in neither set on a unit with mana fails the test, and so does initial mana below the max. Autotests `unit_mana_removed`, `unit_mana_start_full` (placed `n007`, created `hmpr`, `uban`, `ndrs`), `unit_mana_respawn_full` (`n007` killed, its timer cut to the next 5 s tick).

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
- **Enhancement Stones** (owner 2026-12-09, was Reinforcement Stone): a recipe takes the stone of its result's level,
  amounts unchanged. `I020` Enhancement Stone (75 gold) for results of level 15-20 (12 recipes; also the Middlestone
  quest `spider_venom` reward and the Vulfern-Noaru boss rows); `I5E2` Greater Enhancement Stone (150 gold, blue name,
  `BTNManaStone`) for 35-45 (I03E x2, I03B, I03D, I03N, I03R, I03U, I501, I504, I506; Cospar, Askara and Cronk drop 0-3 in
  `always`); `I5E3` Superior Enhancement Stone (300 gold, orange name, `BTNSoulGem`) for 50 (I510, I513, I516; Balar and
  Grif drop 0-3 in `always`). The boss count is `{0, 3}` since 2026-12-10 (owner: "шанс на 0-3"; was a fixed 3): each
  value at 25 %, 1.5 on average for 3 participants, then scaled. All three stack to 5 and are saved (`I5E2` 208, `I5E3` 209); no shop sells them. Objects:
  `tools/objops/feat-drops-stones_w3t.json` (copies of `I020`); the I020 and recipe scroll texts were edited in
  `war3map.wts`. Tests: `tests/item_rules_test.py` (`CreepResourcesElixirsStones`), `tests/drops_test.lua`,
  `tests/save_load_test.lua`; autotests `stones_items`, `stones_craft_by_tier`, `stones_boss_drops`,
  `stones_boss_count_range` (400 live rolls per boss cover 0..3, nothing outside) (`autotest/tests/drops_stones.lua`).
  The boss loot helpers `BT_WithLoot` / `BT_ExpectedLoot` also pin the count roll: `BT_RollInt(roll)` gives the low end
  at random 0 and the high end at random 100.

| # | Result | Ingredients |
|---|---|---|
| 1-3, 11 | I01J Leather, I01I Cloth, I01K Steel, I01V Treated Wood | resources + `[Recipe]` item (I01B, I01Z, I01C, I01D) |
| 4 | I01E Warlord's Helmet | 2 I01K, I01I, I01J, I00K, I022, I020 |
| 5-10 | I01L, I01O, I01Q, I01R, I021, I024 | see `RECIPES` in `craft.lua` |
| 12-18 | I02B, I02M, I02O, I02N, I027, I028, I026 | each: one unique component (I02Q..I02X, I02S) + I020 + resources |
| 19 | I03E Signet of the Frozen Heart | I03M recipe, 10 I03I Frost Shard, 2 I01Y Hardened Steel, 2 I5E2 |
| 20-22 | I03S Askara's Pendant, I03V Packleader's Grips, I03O Frostbound Cuirass | recipe I03Z / I040 / I041 + boss material (I03J 1 / I03K 2 / I03L 1) + I03I 8 / 8 / 10 + Cloth 4 and Hardened Steel 2 / Quality Leather 3 / Hardened Steel 3 |
| 23-25 | I511 Bulwark Plate, I515 Mourning Sigil, I517 Ghoulfang Grips | recipe I550 / I551 / I552 + material (I543 Rotted Heartwood 1 / I542 Ectoplasm 4 / I541 Ghoul Claw 4) + I540 Grave Dust 14 / 12 / 12 + Hardened Steel 4 / Cloth 5 and Improved Wood 2 / Quality Leather 4 |
| 26-30 | non-set upgrades: I03B Glacial Spire, I03D Hoarfrost Treads (L35), I501 Ossuary Greataxe, I504 Rotwood Staff, I506 Shroudstep Boots (L45) | recipe I044 / I045 / I553 / I554 / I555 + shop item (I031 Starweave Scepter / I034 Windstrider Boots / I043 Glacierbreaker Maul / I031 / I034) + Frost Shard 8 / 8 or Grave Dust 14 / 12 / 12 + Improved Wood 2 / Quality Leather 2 / Hardened Steel 4 / Improved Wood 3 / Quality Leather 3 + I5E2 1. Zone creeps drop the scroll instead of the finished item; L35 scrolls sold by Piligrim Dray `n016`, L45 by the Gravewatch Quartermaster `n5Q0` |
| 31-33 | refined resources I01Y Hardened Steel, I01X Quality Leather, I01W Improved Wood | recipe I046 / I047 / I048 (150 gold, Smith Tormir `n00Q` / Leatherman Corlian `n00S` / Lumberjack Vissarion `n00U`) + 3 Steel / 3 Leather / 3 Treated Wood + Sharpening Stone 1 / Thread 2 / Sharpening Stone 1. Every L35+ recipe takes one of them |
| 34-39 | creep set pieces: I03N Frostbound Aegis, I03R Askara's Hushwand, I03U Packleader's Arrows (L40), I510 Bulwark Tower Shield, I513 Mourning Cowl, I516 Ghoulhide Jerkin (L50) | recipe I560-I565 (creep drop only, 1800 / 2200 gold) + Frost Shard 10 or Grave Dust 14 / 12 / 12 + refined resources (Hardened Steel 3 + Improved Wood 1 / Improved Wood 2 + Cloth 3 / Improved Wood 2 + Quality Leather 2 / Hardened Steel 4 + Improved Wood 1 / Cloth 4 + Improved Wood 2 / Ghoul Claw 2 + Quality Leather 4) + I5E2 1 (L40) / I5E3 1 (L50) |
| 40-42 | Bandit set pieces: I590 Roadwarden Helm, I591 Exile's Prayer Beads, I592 Highwayman's Softsteps (L30) | recipe I593 / I594 / I595 (1300 gold, one per Cospar kill from his recipe slot) + Cospar's Seal I596 1 (every Cospar kill) + Steel 4 / Cloth 3 / Leather 4. No refined resource and no Black Powder (a quest item that is not saved) |

## Teleport (`teleport.lua`)

Five shared dialogs `udg_TeleportDT[1..5]` (created in `generated/init_globals.lua:554`), buttons `udg_TeleportDbT1..5[]`.
Buttons that lead to a town read "Town: <name>" without a level band and are drawn in `WorldZones.TOWN_COLOR` (`|cff66ccff`, light blue) via
`WorldZones.townButton(name)` (`world/world_zones.lua`); zone buttons keep their plain text and level label.
Entering a trigger rect with the player's `udg_HeroPlayer` stops it and shows the dialog to that player; a click moves every
hero of the player except pets to the destination rect center. Level labels in button text are not enforced.
The move is `TeleportPlayerHeroes(player, rect)` (also used by the pet's teleport `A04X`, to the hero's respawn rect, see `heroes.md`); each dialog trigger maps its buttons to rects in a table.

| Dialog (rect) | Buttons → rect |
|---|---|
| 1 Great Forest (`TeleportT1`) | Wolf Forest→T1t1, Deep Forest→T1t2, Poisonous Lands→T1t3, Magic Grove→T1t4, Town: Middlestone→T1T2 |
| 2 Middlestone (`TeleportT2`) | Bandit Camps→TP_bandits, Town: The Great Forest→T2T1, Town: Icy Hills (`ICY_HILLS_BUTTON`)→TP_iceHills, Town: Deadway Camp (`DEADLY_WAY_BUTTON`)→TP_deadlyWay |
| 3 Teleport to World (`Rect_010*` ×7, loading area) | Town: The Great Forest→T2T1, Town: Middlestone→T1T2 |
| 4 Icy Hills (`Rect_083`) | Frozen Fields→TP_frozen_fields, Town: Middlestone→T1T2, Town: Deadway Camp→TP_deadlyWay |
| 5 Deadway Camp (`DeadlyWayTeleport`) | Town: Middlestone→T1T2, Town: Icy Hills→TP_iceHills |

## Damage / heal printers

- `damage_printer.lua`: one `Damage.onAfter` handler (registered at file load) prints `R2I(event.amount)` (the final amount,
  after `onBefore` handlers and the block) as a text tag for all players when it is above 0, and "Block" when the hit was blocked; blue-ish for `Damage.ELEMENTAL`, red on
  Neutral Hostile targets, grey otherwise. A crit (`event.crit`) pops in a larger size and an accented colour of its source (`CritPop`, "Combat stats"). Sizes and duration come from the `Configuration` trigger (`udg_TextSize_dmg`,
  `udg_Text_Duration`); `udg_PlayerColors` is set there but unused here.
- Heal numbers (`core/heal.lua`, block 3): `Heal.apply(source, target, amount)` heals `amount × (1 + Stats.get(source,
  "healPower"))` (0 for anything but a player's hero, and for a nil source), capped at max life by the engine; dead targets
  are skipped. It prints a green `+N` of the actually healed amount (rounded; nothing when it rounds to 0) for all players
  and returns the healed amount and whether it crit (a crit heal is x `1.5 + spellCritDamage`, a popping light green `+N`;
  `Heal.NO_CRIT` as the fourth argument for ticks and lifesteal; `Heal.QUIET` heals without a crit and without a number,
  for a caller that prints a summed one with `Heal.showNumber(target, healed)`, Ancient Roar). A plain number starts at a random spot from 80 left to 16
  right of the unit and -32..40 high (one fixed column until 2026-12-08: Ancient Roar heals landing together printed over
  each other, capture `unique_roar`; since then Roar prints one summed number per second). Callers: High Elf A000, Magic of Light A016, Deception of Death A01K, pet HP elixirs (`PET_POTIONS`),
  Amatista life steal, Noaru bird +500. `Heal.onApplied(handler)` runs `handler(source, target, healed)` (`SafeCall`) after every
  heal that restored life (Living Sap of I520, the boss damage meter in `systems/bosses.md`). Boss resets, pet HP sync, regeneration and object-data potions do not print (owner
  decision: no polling). The Bribe Heal Event (`heal_printer.lua`, 0.05 s loop, `udg_NextHeal*`, `gg_trg_Heal_Unit`) is gone.
  Tests: `tests/heal_test.lua`, `autotest/tests/heal.lua`.

## Skill books (`skill_books.lua`, block 8)

Owner rule: profession skills grow only through books (one book per tier, the player picks the skill), up to level 5;
every profession skill has 5 data levels (numbers in the owner's Claude Docs project page (https://claude.ai/artifact/1FVkXFUCaBWyuMiEZCENJb), tab "Скиллы по уровням").
- `BOOKS` rows `{item, tier, skillTier}` (validated by `SkillBooks.compile`, made live by `SkillBooks.install(rows)`, production rows in `SkillBooks.ROWS`): `I02Y` tier 2, `I035` tier 3, `I037` tier 4, `I038` tier 5, all `skillTier = 1` (required hero level 15 / 20 /
  25 / 30 = the item's hit points, checked by `Items` on pickup; gold 500 / 750 / 1000 / 1250). A book of tier n raises one
  profession skill from level n - 1 to n. All four are in save/load `ITEM_TYPES` (appended 2026-11-29).
- Names (owner 2026-12-10; the word "tier" is never shown to players): `Level X Spellbook I (Nth level)` for the tier-1
  books and `Level X Spellbook II (Nth level)` for the tier-2 ones, X = the level the skill reaches, N = the required hero
  level (`ihtp`), the roman numeral = the profession (1st / 2nd); "Spellbook I" orange `|cffff6424`, "Spellbook II" blue
  `|cff40a0ff`. Both kinds share the text "Use and select |cffffcc00Level X-1|r skill to upgrade." over a grey
  "Only 1st profession classes" / "Only 2nd profession classes" (`ides` = `utub`, `utip` = `unam`, all `war3map.wts`
  strings; `tools/objops/fix-spellbooks-hawk_w3t.json`, pinned by `tests/skill_book_names_test.py`).
- Vendors (owner rule 2026-12-02: books 2-3 in Middlestone, 4-5 in Icy Hills): `n018` Dormat Spellbooks Vendor in
  Middlestone (-2048, 2688) sells `I02Y`, `I035`; `n01B` Frozen Valley Spellbooks Vendor (copy of `n018`, neutral passive,
  (-20096, -8960), the Icy Hills town) sells `I037`, `I038`. `tests/item_rules_test.py` checks the towns by vendor position.
  Bosses drop them from their book slot (`I02Y`-`I038`, `I2B1`-`I2B3`, the Ultimate Tome; 2026-12-07, "Drops").
- Tier 2 (owner decision 2026-11-30: every tier-2 skill comes at level 1 with the profession at 40, books start at 45):
  `I2B1` (Level 2 Spellbook II) `{tier = 2, skillTier = 2}` raises a tier-2 skill 1 → 2 (level 45, 2500 gold), `I2B2`
  (Level 3) `{tier = 3, skillTier = 2}` raises one 2 → 3 (level 50, 3500 gold), `I2B3` (Level 4) `{tier = 4}` 3 → 4 (level 55,
  4500), `I2B4` (Level 5) `{tier = 5}` 4 → 5 (level 60, 5500; revision 2: tier-2 skills stop at 5). All four are `texp`
  copies and in `ITEM_TYPES`. Only the Gravewatch Spellbooks Vendor `n5B0` sells them (the tier-2 mentors stopped selling books 2026-12-07). A skill's tier comes from its profession row (a kept tier-1
  skill stays tier 1), so tier-1 books never touch tier-2 skills and tier-2 books never touch kept ones.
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
  (no hero has it since 2026-12-02) and A02D; the profession skills A012/A01R/A00V/A017 lost their `R000` requirement (2026-11-29).
- Tests: `tests/skill_books_test.lua` (also tier-2 fixture books), `autotest/tests/skill_books.lua`, `tier2_book_learn_fixture` (`autotest/tests/tier2.lua`). Dialog clicks cannot be faked by natives, so the
  autotests pass the real buttons of the shown dialog to `SkillBooks.click` (the click trigger itself is untested).
  `IssueNeutralImmediateOrderById` purchases are rejected at both vendors, so `skill_books_frozen_valley_shop` checks the
  vendor's type, owner, name and place but not its sell list (that is object data, `objedit get map/war3map.w3u n01B usei`).

## Vote kick (`vote_kick.lua`)

Chat `-` (players 0..11). `-kick <n|name|color>` starts a 60 s session (allies only, players 1..7, initiator auto-yes,
victim cannot vote); `-yes` / `-no` (exact match, so `-normal` is no vote); abort `-stop|-abort|-cancel` only by the player named `ORPGamer`.
`udg_VKSetup[5]` is overwritten every 60 s by VKRefresh with the count of playing slots 1..7. VKEndKick (timer `udg_VKTime`):
kick if `yes == VKSetup[5] - 1` (No votes ignored) → `CustomDefeatBJ` + remove all the player's units.
The vote board ("Kick player: <name>", Yes / No) covers the player board for the whole session (2026-12-10): the start
calls `PlayerBoardView.cover(udg_VKMultiboard)`, VKEndKick and the abort call `PlayerBoardView.uncover()` right after
destroying it, which shows the player board again; Party's 3 s re-show goes through `PlayerBoardView.show()`, which
does nothing while covered. Autotests `vote_kick_exact_vote_commands`, `vote_kick_board_stays_up` (single player:
`GetPlayerSlotState` reports Player(1) as playing while `-kick 2` starts a real 6 s vote; requirement 99 kicks nobody).

## Hold to move (`hold_move_rules.lua`, `hold_move.lua`, 2026-12-04)

Holding the right mouse button after a right-click on the ground keeps the clicked units walking after the cursor.
A plain right-click is untouched: the engine's own smart order (move, attack, pick up, talk) does the work.

- **Split.** `HoldMoveRules` is engine-free (plain-Lua tests in `tests/hold_move_test.lua`): one state per player,
  events `down` / `up` / `left` / `move` / `order` / `lost` / `setEnabled`, and `tick(state, now, paused)` returns the
  `{unit, x, y}` move orders to issue plus an optional `{x, y}` arrow to show. `HoldMove` feeds it from the engine,
  issues `move` by id and draws the arrows.
- **Tuning** (`HoldMoveRules.TUNING`): `TICK` 0.05 s, `DELAY` 0.25 s held before following starts, `REPEAT` 0.10 s
  minimum between orders to one unit, `STEP` 48 minimum cursor travel since that unit's last order (a still cursor
  issues nothing), `CLICK_WINDOW` 0.5 s and `CLICK_MATCH` 256 (see "The click"), `OWN_MATCH` 1, `ARROW_GAP` 0.35 s
  and `ARROW_LIFE` 0.55 s (see "Arrows").
- **The click.** A right mouse-down and the smart order it produces count as one click when they arrive within
  `CLICK_WINDOW` of each other, in either order (which comes first is not known). Followers are the player's units
  that got a point `smart`/`move` order whose point is within `CLICK_MATCH` of the mouse-down point; that also rejects
  a minimap right-click (order point far from the cursor). A target order (`smart` on a unit, item, destructable) or
  any other order adds nothing, so holding on an enemy never pulls the hero off its attack. Selection is not read:
  the units the click ordered are exactly the selected units that accepted it.
- **Stops.** Release (right mouse-up), a left mouse-down, `-holdmove` off: following ends for the player. Per unit: a
  foreign non-move order (spell, stop, hold, attack, item use, the pet follow script's target order), death,
  deselection (`EVENT_PLAYER_UNIT_DESELECTED`) or a dead unit at order time drops that unit; following ends when no unit
  is left. Foreign point `move`/`smart` orders while following are ignored (the next re-order wins).
- **Own orders.** Each issued move is remembered per unit; its order event is recognised by the `issuing` flag (event
  fired inside `IssuePointOrderById`) or by its exact point (event fired later), so the module never stops itself.
- **Pause.** No orders to a unit in a `Cast` hold (`Cast.active`) or on an ability order (current order id >= 852000:
  casting or channeling), because a `move` ends both. A player's spell order also drops the unit (above).
- **Cursor guards.** Points at exactly 0,0 or outside `bj_mapInitialPlayableArea` are ignored (assumed readings over
  UI or off the map; `systems/libs.md`, "Mouse events").
- **Network.** Mouse down/up are registered for every human player at init; each player's mouse-move trigger is
  enabled only while that player's right button is down and the click is pending or followed: a click that ordered no
  follower within `CLICK_WINDOW` (an enemy, the minimap, UI) turns it off again. Whether that cuts the traffic is
  unverified.
- **Arrows.** The engine draws its green confirmation arrows only for a real click, so the module draws them for its
  own orders: the stock `UI\Feedback\Confirmation\Confirmation.mdl` (no import; the model is white, the engine tints
  it), tinted 0,255,0, at the order point on the ground (no z set); in game it matches the engine's arrows in size,
  height and colour (`systems/libs.md` "Hold to move arrows"). The rules mark the first follow order of a hold, then at most one point per `ARROW_GAP` per
  player: the latest unmarked order point waits out the gap, so a stopped cursor gets one last mark where the units will
  end up. Release, a left click, `-holdmove` off or the last unit lost drop a waiting mark. The first real click keeps
  the engine's own arrows; the module's first order comes only after the cursor has moved `STEP`. The effect is created
  on every client (same handle count) with the model path only for the holder and an empty path for everyone else;
  after `ARROW_LIFE` (the model's one non-looping `Stand` runs 0.57 s) it gets alpha 0 and is destroyed. The tick timer
  keeps running while an arrow is alive. Test hooks: `HoldMove.arrowCount(p)`, `HoldMove.lastArrow(p)`.
- **Toggle.** On for every human player at start; `-holdmove` (exact) flips it for the caller and prints
  `Hold to move: on|off`. Not saved.
- **Tests.** In game (`autotest/tests/hold_move.lua`, `hold_move_*`) the tests call `HoldMove.mouseDown` /
  `mouseUp` / `mouseMove` (the handlers the mouse triggers call) plus a script `smart` order for the click, on open
  ground at (256, -11334); 6/6 pass on macOS (2026-12-04). The real mouse is untested (`backlog.md`). Arrows:
  `hold_move_arrows_throttled` (1.5 s circular drag: at least 2 arrows, no more than the gap allows, none closer than
  the gap), `hold_move_arrows_off`, and `hold_move_arrows_screenshot` (captures `hold_move_arrows{,_t45,_t54}`: the
  arrow and an untinted stock copy frozen at 0.25, 0.45 and 0.54 s on open ground at (456, -11584), `ARROW_LIFE` raised
  for the test); 9/9 `hold_move_*` pass on macOS (2026-12-04).

## Buff bar (`buff_bar_rules.lua`, `buff_bar.lua`, `buff_bar_panel.lua`, 2026-12-04, merged 6d3d159)

Owner: "панель баффов сверху" (style of the Hive resource Buff Bot v1.3.2 by Antares; our own light bar, not the
framework). Each player sees the buffs and debuffs on their own hero (`udg_HeroPlayer[pid]`, so the bar follows the
tier-1 / tier-2 swap) at the top left: a row of buff icons, a row of debuff icons under it (red border, red time),
the time left under each icon (`12`, `1m`, `2h`, nothing when unknown or permanent), a stack number in the corner
above 1, a flicker in the last 3 s and a hover tooltip (name, Buff / Debuff, description, "Time left: 1 min 5 s").

- **Split.** `BuffBarRules` is engine-free (`tests/buff_bar_test.lua`): cast list and matching, the per-player view
  of native buffs, the scripted entry store, rows, timer texts, flicker alpha. `BuffBar` owns the game state and the
  timer; `BuffBarPanel` draws. Tuning: `BuffBarRules.TUNING` (`POLL` 0.25 s, `WINDOW` 2 s, `MAX` 12 per row,
  `FLICKER` 3 s, `CYCLE` 0.8 s, `MIN_ALPHA` 90, `AREA` 900 and `MARGIN` 200 for area casts, `HELD` 3600 s); placement
  `BuffBarPanel.LAYOUT` (first icon's top left `x` 0.05, `y` 0.555, icon `size` 0.024, set from the capture of
  2026-12-04); the gap (0.003) and the row pitch (size + 0.013) are written at the call site.
- **Native buffs.** The engine has no native that lists a unit's buffs or gives a buff's time left, so every
  `POLL` the glue checks `GetUnitAbilityLevel(hero, buff) > 0` for every row of `BuffRegistry.buffs` on every
  playing user's hero (224 rows on 2026-12-04: 116 custom, 108 stock). A buff seen for the first time gets its
  place (application time); a buff gone from the hero leaves at the next poll (expiry, dispel, death, removal).
- **Registry** (`src/generated/buff_registry.lua`, written by `tools/gen_buffs.py`, which `tools/build.py` runs):
  every buff of `war3map.w3h` plus every stock buff an ability used in the map applies; the abilities each with its
  buffs and an area flag. Used abilities: all of `war3map.w3a`, the abilities of every unit and item of `w3u` / `w3t`
  (own field or the stock base's list) and every 4-letter string in `src/` naming a stock ability, unit or item.
  Pruned fields (`abuf`, `atar`, `aare`) read the stock base per level. Stock data is the committed snapshot
  `tools/api/stock_buffs.txt` (`python3 -I tools/gen_buffs.py stock` reads the installed game). Name and description
  come from the custom buff's `ftip` / `fube` (with `war3map.wts`), the icon from `fart` or the stock `Buffart`. Stock
  buff texts are not in the snapshot (the installed game is ruRU; English strings are not on disk), and the ability
  natives return nothing for buff ids (`systems/libs.md`), so a stock buff is named at draw time by `GetObjectName` of
  an ability that applies it (stock abilities first; the client's language) and has no description. Side: a buff is a debuff when more linking abilities
  target only enemies than only friends (a custom buff without links of its own takes its base's links), corrected by
  `HARMFUL_OVERRIDES` in the generator (self buffs of abilities that hit enemies: Immolation, Bladestorm, Wind Walk,
  Drain caster; Thunder Clap, Blizzard, poison: debuffs; the Fallen's `B01C`; Purge `Bprg`, 2026-12-10: Sowuh `n006`
  and Noaru's ultimate wave cast the creep Purge `ACpu` on heroes, and the side vote said "buff" only because the Bard's
  ally dispel `A00S` targets friends; the side is per buff id, not per caster, so an ally the Bard dispels would show
  `Bprg` as a debuff too). An ability whose buffs must take another side than its base's gets buffs of its own rather than an override of the stock id: Amatista's cloud `A042` (an Immolation copy) applies `B3M0` / `B3M1`, debuffs by its enemy targets, while `BEim` keeps the self-buff override. `python3 tools/gen_buffs.py report`
  lists every row with its side and linking abilities. `tests/buff_registry_test.py` pins the rules on fixtures and
  fails when the file is stale, a `w3h` buff is missing or an ability names a buff that exists nowhere.
- **Timers.** Polling cannot see durations or refreshes, so a buff's time starts from the cast that applies it:
  `Spells.onCast` (the spell effect of every instant spell, items and dummies included; the finish of a `Cast`
  skill) of an ability the registry links to buffs records `{time, buffs, duration, caster, target, area}`, the
  duration read from the casting unit's own ability (`ABILITY_RLF_DURATION_HERO` at its level; the bar is about
  heroes), the cast point (the unit target's position, the target point, or the caster's position for a no-target
  spell) and the area (`ABILITY_RLF_AREA_OF_EFFECT` at its level). A hero who shows a linked buff within `WINDOW` of a
  plausible cast (the unit target; for an area spell a hero within area + `MARGIN` of the cast point, a missing or zero
  area read as `AREA`; the caster for a no-target spell without area) takes "the poll that saw it + duration"; a later plausible
  cast while the buff is on restarts the time (refresh). No matching cast (auras, passives, set bonuses, unknown
  sources), a zero duration or one of `HELD` (3600 s) or more (map data writes 9999 s for channels a script ends,
  Noaru's Starfall `A02T`): no time. A buff still on after its time ran out (a paused hero's timers stand still)
  shows without a time.
- **Scripted effects.** `BuffBar.show(unit, key, {name, icon, tip, duration, stacks, harmful})` creates or replaces
  an entry (it keeps its place), `BuffBar.refresh(unit, key, changes)` changes only the given fields (a `duration`
  restarts the time), `BuffBar.hide(unit, key)`; `duration` nil or 0 lasts until hidden. Entries exist only for a
  unit that is a player's hero at the time of `show`; they end by their owner's hide, their duration (removed by the
  next poll) or the unit's deindex, not by death: a dead hero draws empty rows and gets his entries back on revive.
  Helpers tell the bar after the effect and its expiry are set up, through `SafeCall`, so a bar error never breaks
  them. Wired helpers, so skills need no edits:
  - Boss toolkit (`core/boss_fx.lua`) on heroes, one entry per kind per hero aggregated over that kind's live objects
    (longest time, stacks when more than one): `fight:pause` "Stunned" (`BTNStun`), `fight:slow` "Slowed, Movement
    speed reduced by N%." (`BTNSlow`), `fight:modifier` "Vulnerable" / "Protected" (`BTNCripple` / `BTNDefend`, by the
    product of the multipliers), `fight:shield` "Shield, Absorbs N more damage." (`BTNNeutralManaShield`, updated per
    hit). A `show = {name, icon, tip}` option on the call (third argument of `pause`) replaces the generic texts.
  - Opt-in `show = {name, icon, tip, harmful}`: `SkillMarks.add(target, name, {..., show})` (key `mark_<name>_<owner number>`, one entry per name and owner,
    stacks and time of the mark; hidden when that owner's last mark of that name is consumed or removed, expiry by time),
    `UnitDeltas.timed(unit, field, amount, duration, show)` (key `delta_timed <n>`), `Cast.grantInstant(unit,
    {..., show})` (key `cast_instant`, stacks = charges left). No caller passes `show` yet: those effects stay
    invisible (`backlog.md`).
  - Direct callers: the pet town portal channel (`heroes/pet.lua` PetTPTown) shows `pet_teleport` "Teleporting"
    (`BTNScrollUber`, 5 s, a buff) on the hero and hides it at the finish and on an interrupt.
  - To give a scripted effect an icon: pass `show` to the helper that owns it, or call `BuffBar.show` / `hide` where
    the effect starts and ends, with a literal English name and description.
- **Frames.** Buff Bot's bar frame definitions, renamed: `war3mapImported\RestoriaBuffIcon.fdf` (`RestoriaBuffIcon`:
  backdrop, time text 0.01, stack text 0.012), `RestoriaBuffTooltip.fdf` (`RestoriaBuffTooltip`: tooltip box with
  title, type, value and separator) listed in `RestoriaBuffBar.toc`, loaded with `BlzLoadTOCFile` on a 0 s timer
  after init; 24 slots (12 per row) are created once under a `FRAME` on `ConsoleUIBackdrop` (level 1, disabled, as
  Buff Bot does), never per buff. Debuff slots carry a red border of four `BACKDROP` strips (`TeamColor00`). The
  tooltip is attached with `BlzFrameSetTooltip` (local hover, no frame event); it is a child of the bar at level 5 (a
  child of its slot drew under the later slots), opens under the debuff row, left-aligned with its icon, and hides with
  its slot. If the toc does not load, one chat
  line says so and the slots are built by type (plain tooltip background). Only visibility, textures, texts, alpha
  and sizes change, inside the local player's draw; the lists are game state for everyone (synced events and
  timers, arrays in registry order, sort by application time then key). The rows are rebuilt (on every client) only
  when the hero, his life, his buff set or a scripted entry changed; per tick the panel compares the flicker alpha and
  the whole seconds left, and builds a time or tooltip string only when it changes. The flicker fades the icon, its
  time and its stack text, not the tooltip.
- **Toggle.** On for every playing user at start; `-buffs` (exact) flips it for the caller ("Buff bar: on|off").
  Not saved.
- **Tests.** Plain: `tests/buff_bar_test.lua`, `tests/buff_registry_test.py`. In game (`autotest/tests/buff_bar.lua`,
  `buff_bar_*`, 12/12 on macOS 2026-12-04): data, self buff timer and refresh (`A02O` Fury on the hero, 5 s), creep
  debuff (`A2N4` slow by `DummyCast` from a Neutral Aggressive source, 2 s), stock buff name (`Bslo` titled by `Aslo`),
  aura without a timer (`A2W4` on a footman, then leaving it), dispel (`B8W1` War Drums removed by `UnitRemoveAbility`
  and `UnitRemoveBuffs`, and not landing on an invulnerable hero), paused hero (`PauseUnit` and `BlzPauseUnitEx`), API
  (stacks, refresh, expiry, hide, death and revive, non-hero ignored), boss toolkit (Vulfern fight: slow, hold, shield),
  profession swap, `-buffs`, screenshots `buff_bar` (6 buffs, 3 debuffs, a buff tooltip forced visible with
  `BuffBarPanel.showTooltip`) and `buff_bar_debuff_tip`. Not run yet (2026-12-07): `buff_bar_toxic_cloud_debuff`
  (`Amatista.poison` on the hero: debuff "Toxic Cloud", capture `buff_bar_toxic_cloud` with the hero selected for the
  stock status) `buff_bar_own_immolation_stays_buff` (the Fallen's `A2F2` Wrath `B2F1` stays in the buff row) and
  `buff_bar_starfall_debuff` (Noaru's ultimate: debuff "Starfall" `AEsd` without a time, capture `buff_bar_starfall`).
  Not run yet (2026-12-10): `buff_bar_enemy_purge_debuff` (a Neutral Aggressive dummy casts `ACpu` on the hero: `Bprg`
  in the debuff row).

## Stat panel (`stat_panel_rules.lua`, `stat_panel.lua`, `stat_panel_panel.lua`, merged 2026-12-08 fe34cd5, run in game)

Owner: "Стат-панель: таблица всех статов героя по кнопке рядом с инвентарём, как лист персонажа в WoW" (vault note
`1 Обзор/Ресерч таланты и статы.md`, "Стат-панель", with the WoW picture). Each player sees his own hero
(`udg_HeroPlayer[pid]`, so it follows the tier-1 / tier-2 swap) in four titled blocks laid out 2 x 2 as in the picture:
Base Stats and Physical on top, Defenses and Spell below; label left, value right; a value is green when it beats
the hero's own value, white otherwise; every value is "-" before the pick.

- **Split.** `StatPanelRules` is engine-free (`tests/stat_panel_test.lua`): `values(input)` turns raw numbers into the
  22 row values, `base(input)` builds the input of the same hero with no items and no sources, `model(input)` formats
  both and sets the green flag (better than the base and a different text; for Attack Speed lower is better).
  `StatPanel` reads the natives into `input` and owns the open state; `StatPanelPanel` paints.
- **Rows and sources** (`input` field: native):

  | Row | Value | Own value (green when beaten) |
  |---|---|---|
  | Strength, Agility, Intellect | `GetHeroStr/Agi/Int(h, true)`, integer | the same with `false` |
  | HP, MP | `BlzGetUnitMaxHP`, `BlzGetUnitMaxMana` | own life / mana + 15 x base STR / 5 x base INT (below) |
  | HP/s | `UNIT_RF_HIT_POINTS_REGENERATION_RATE` + 0.02 x STR + `Ihpr` of the item abilities based on `Arel`, one decimal | rate + 0.02 x base STR |
  | MP/s | (`UNIT_RF_MANA_REGENERATION` + 0.04 x INT) x (1 + `Imrp` of the abilities based on `AIrm`), one decimal | rate + 0.04 x base INT |
  | Damage | min-max of the first weapon: `BlzGetUnitBaseDamage` + dice x 1 / dice x sides + `Stats.attackBonus` | base damage - `UnitDeltas` `baseDamage` - floor(0.5 x primary) + floor(0.5 x base primary), no item bonus |
  | Attack Speed | `BlzGetUnitAttackCooldown` / (1 + 0.01 x AGI + `Isx1` of the abilities based on `AIsx` or `AIs2`), clamped to x0.2..x5, seconds with two decimals | `UnitDeltas.base` cooldown / (1 + 0.01 x base AGI) |
  | Critical Chance, Spell Critical Chance, Casting Speed, Spell Power, Heal Power | `Stats.get`, percent with one decimal (Casting Speed has no cap since 2026-12-10) | 0 |
  | Critical Damage, Spell Critical Damage | `CombatStats.CRIT_BASE` + `Stats.get`, the total multiplier in percent ("150 %", "183.7 %") | 150 % |
  | Armor | `BlzGetUnitArmor`, one decimal without ".0" | own armor (below) |
  | Damage Reduction | armor x 0.06 / (1 + armor x 0.06), negative armor 0.94^-armor - 1; percent | from own armor |
  | Dodge, Parry | `CombatStats.avoidChances(Stats.get dodge, parry)`: the effective chances after the 50 % cap | 0 |
  | Block | `Stats.get` `blockChance` (capped at 100 %) and `blockAmount`: "25.0 % (12)" with the amount rounded, "0.0 %" without a chance; green when either is higher | 0 |
  | Move Speed | `GetUnitMoveSpeed` (live: items, slows), integer | `GetUnitDefaultMoveSpeed` |

  The constants mirror `war3mapMisc.txt` (`StatPanelRules.STR_LIFE` 15, `INT_MANA` 5, `STR_REGEN` 0.02, `INT_REGEN`
  0.04, `AGI_SPEED` 0.01); `ARMOR` 0.06 is the engine default `DefenseArmor` (the misc file has none; `damage_armor_types`
  measures armor 10 taking 62.5 %; `stat_panel_measured_rates` measures armor 2 taking 125 of 140, 10.71 % as shown). Damage Reduction is armor only: the hero defense type's 0.90 against "Normal"
  attacks and the difficulty factor are not in it. Green from a skill (Rage Strike crit, a block passive, Steel Armor's or Bulwark's Parry, Bulwark's
  life, Primal Balance's damage, Wolf form's cooldown) counts as a source like items.
- **Own life, mana and armor.** No native reads a unit type's base life (`uhpm`), mana (`umpm`) or armor, so `StatPanel`
  records them when a user's hero is indexed (`OnUnitIndex`, inside `CreateUnit`, before any item; confirmed in game, `H001` own life 70, mana 20, armor 2):
  `own = StatPanelRules.own{life - 15 x STR, mana - 5 x INT, armor}`; max HP = `uhpm` + 15 x STR and max mana = `umpm` +
  5 x INT hold at every level (`libs.md`, the attribute row), and AGI gives no armor here. Without a record (a hero
  indexed before `StatPanel.init`) life and mana lose only their attribute part and armor counts as own.
- **Regeneration includes** the unit's base rate, the attribute part and flat (`Arel`) and percent (`AIrm`) item
  abilities, set abilities included (they are the same bases). **Not included:** buffs and auras (Rejuvenation, healing
  wards, the village fountain `n00V`, Unholy Aura types), regeneration type (night or blight only) and anything a
  script heals. Measured in game (`stat_panel_measured_rates`): the `AIrm` percent multiplies the whole rate, INT part
  included (bare `H001` 1.33 MP/s, with `I031` +100 % 3.30 = 2 x (0.01 + 0.04 x 41)). Attack Speed leaves out buffs too (Bloodlust, Berserk-type actives `Absk`, Endurance
  Aura `AOae`, slows); Wolf form's speed is in, it changes the cooldown through `UnitDeltas`.
- **Ability lists.** `StatPanel.LIFE_REGEN`, `MANA_REGEN`, `ATTACK_SPEED`: the stock id and every custom ability of
  that base (`Arel`; `AIrm`; `AIsx` and, since item refactor 2, `AIs2`: `A02I` on Bandit's Gloves, Ossuary Greataxe,
  Ghoulfang Grips, `A05D`) in `war3map.w3a` except the unused CSS `Zx*`; `tests/stat_panel_abilities_test.py` fails when an ability of
  those bases is added or removed without the list. The ability getters read a data field by position, so only listed
  abilities are read (as `Stats.attackBonus` does). Every listed copy counts (two items with one ability give it twice).
- **Open state and refresh** (game state on every client; synced chat, frame and unit events and timers; the panel
  only shows, hides and sets texts inside the local player's draw): `-stats` (exact), the stats button and the close
  button toggle / close it per player; not saved. While open the rows are recomputed on opening, 0 s after an item change
  of the hero (`Items.onChanged`; natives still count an item inside its drop event), a hero level up, the index of a
  new hero of that player (profession swap, `-load`), and every `StatPanel.TICK` (1 s); never while closed.
  `StatPanel.refreshes(p)` counts them, `StatPanel.model(p)` is the last model.
- **Frames** (`StatPanelPanel`, by type, the boss damage meter's look): a black
  `SIMPLESTATUSBAR` plate under `ConsoleUI` (`teamcolor00` tinted black, alpha 235), `TEXT` frames on a `FRAME` root under
  `ORIGIN_FRAME_GAME_UI`: gold block titles (`|cffffcc00`) with a thin gold line under each, grey labels (`|cffbbbbbb`),
  values white (`|cffffffff`) or green (`|cff40ff40`), right-aligned in the same block width; the meter's `BTNCancel` close
  button at the top right; the stats button a typeless `BUTTON` with a `BTNStatUp` icon on `ORIGIN_FRAME_GAME_UI`,
  always shown. Placement `StatPanelPanel.LAYOUT` (4:3 coordinates), tuned from game captures: top left (0.012, 0.435), block width
  0.16 ("Spell Critical Damage" is about 0.104 wide, a value like "1234-1456" about 0.033), gap 0.014 between the
  columns, row 0.0135 (the meter's pitch), plate alpha 235 (210 let snow show through): 0.344 x about 0.22, x 0.012-0.356,
  y 0.435 down to about 0.21. Clear of the hero icons and the buff bar (end near 0.52), the zone title (centre
  (0.40, 0.45), bottom near 0.44), the camera-centred hero's health bar (from x about 0.37), the boss meter (from x 0.57)
  and the player board, the cast bar (top 0.20) and the idle-hero button below it (top about 0.207).
  Button `LAYOUT.button` top left (0.567, 0.157), 0.022 square (the minimap buttons' size): on the console wall above the
  right end of the inventory title, left of the command card (x 0.598), covering no slot, the title or the texts.
  Captures `~/Downloads/claude/restoria/screens/stat_panel{,_snow,_button}{,_crop}.png`, `stat_panel_full.png`.
- **Border** (2026-12-08, owner: "дешёвый UI Frame (бордеры) ... золотая обводка"): `PanelBorder` (`systems/panel_border.lua`),
  shared by the stat panel and the boss meter. `PanelBorder.create(root, n)` loads `war3mapImported\RestoriaPanelBorder.toc` once
  and creates the `RestoriaPanelBorder` template (`RestoriaPanelBorder.fdf`: `BACKDROP`, edge
  `UI\Widgets\ToolTips\Human\human-tooltip-border.blp`, corner size 0.008, all corners and sides, background the
  transparent `war3mapImported\RestoriaClear.blp`) as a child of the panel's root, so it hides and shows with the panel; it is
  disabled (no clicks). `PanelBorder.place(f, x, y, w, h)` puts it `PanelBorder.OUTSET` (0.002) outside the plate on every
  side; the meter re-places it whenever its plate changes height. Created for every player in `create()`, shown only through the
  root's local visibility. If the toc does not load, a chat line says so and the panels have no border. The plate's darkness
  and the text layout are unchanged. Captures `stat_panel_border`, `stat_panel_snow`, `dps_meter_border`, `stat_panel_full`
  (2026-12-08: closed gold edge with round corners at all four, the same gold as the player board's edge).
- **Labels** follow the owner's table (Intellect, HP, MP, HP/s, MP/s, Move Speed), not the item tooltip glossary
  (`style.md`).
- **Tests.** Plain: `tests/stat_panel_test.lua` (every row's value and format from a geared and a bare fixture, the
  green flag per row, the base of a geared hero equals the bare hero, Dodge / Parry after the cap, critical damage as a
  total, armor formula with negative armor, interval clamp, deltas, primary bonus, invisible differences stay white, no
  hero gives dashes), `tests/stat_panel_abilities_test.py`. In game (`autotest/tests/stat_panel.lua`, green 2026-12-08):
  `stat_panel_command_toggles`, `stat_panel_rows_match_natives` (the picked hero, then a tier-1 hero one level below its
  tier-2 row: bare and all white, with `I03E` (+8 attributes, +150 HP, +5 HP/s) green, after a level up, after
  `Professions.swap`; every row equals the natives and `Stats.get` and the frame text), `stat_panel_button_toggles`
  (`BlzFrameClick` on the stats and close buttons), `panel_borders_follow_visibility` (both borders exist, hidden with their
  panel, shown with it, wrap the plate), `stat_panel_closed_runs_no_refresh`, `stat_panel_measured_rates`
  (on a bare `H001`, then with `I03E`, `I030`, `I031`: HP/s and MP/s over 3 s, damage reduction from two 200 physical
  hits at the hero's armor and at armor 0, the attack interval from 5 swings on a paused footman; `FACT` lines), captures
  `stat_panel_screenshot` (`stat_panel_button` closed, `stat_panel_border` (was `stat_panel`) open with two scripted buffs, `stat_panel_snow` the
  camera over snow) and `stat_panel_full` inside `board_screenshot` (fake board expanded, fake boss meter, panel open).

## Suspicious code

Save/load:
1. `codegen.lua:51-52` — `Encode(51)` returns `""`. Any saved value of exactly 51 vanishes and shifts every later field:
   item index 51 = `I00V` Book of Profession: Mage, gold = 51, or a security checksum of 51 (valid code rejected).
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
20. Every damage instance creates a global text tag (100-tag pool); a crit pop lives 1.3 s, less than a floating number.
    ~~`main/trigger_init.lua:272` runs `ConditionalTriggerExecute(gg_trg_Recipe_Engine)` on a nil trigger~~ (block 5: removed).
21. YDWE locals where still left (`commands/player.lua`) keep raising `ydl_localvar_step` by 3
    per run and never lower it. `GetHandleId(trigger) * step` passes 2^31 after roughly 700 runs. Hex keys
    `0x8…`-`0xF…` are > int32 in Lua. Hashtable keys stay consistent only if the runtime truncates Lua integers to int32 the same way on Save and Load (unverified).

## Item Value Points (owner decisions 2026-11-29 armor, 2026-12-08 combat stats)
Items are balanced with the Value Points system of the owner's design doc (budget `10 + 4 x item level` VP per item; set
bonus = 50 % of one item's VP). Armor is expensive: **15 VP per armor point**, and one item carries at most
**item level / 5 + 2** armor (level 35: 9, level 40: 10). New items follow the rule; the level 15-25 items were brought to it
in the items block C (2026-11-30, `frozen_valley.md`). Two-handed weapons (Charged level 3) get 1.8 x the budget (a one-hand
weapon plus a shield's worth, minus the shield's defensive share): I042 level 25 198 VP, I043 level 35 275 VP. Boss uniques have
their own budget and rules (below). `tests/deadly_way_items_test.py` recomputes the VP
of every Deadly Way item from its abilities in `war3map.w3a` and its `item_stats.lua` row and checks the ± 10 % window, the armor
cap and that the tooltip shows every number.

The player board's gear score is the sum of these Value Points over the six hero slots: `tools/build.py` writes every
equipment item's VP (as `tools/item_style.py tags` prints it, rounded to a whole number) to `src/generated/item_values.lua`
(`ItemValues`), and the board sums it by item type (`systems/quests_and_world.md` "Player board").

**Combat stats on items** (owner's table of 2026-12-08, built 2026-12-08 from `ai_docs/design/item_refactor.md`): prices per
1 %: Critical Chance 8, Critical Damage 2, Spell Critical Chance 6, Spell Critical Damage 1.5, Casting Speed 2, Dodge 5, Parry 5
(the older prices: Damage 3, an attribute 4, All Stats 10, Armor 15, Health 0.3, Mana 0.4, Health Regeneration 5, Mana
Regeneration 0.4 per % since item refactor 2 (was 15 per "+1"), Movement Speed 10, Attack Speed / Spell Power / Heal Power
10 per %). Per item at most floor(2 + level / 10) %
of each chance (Critical Chance, Spell Critical Chance, Dodge, Parry), floor(10 + level / 2) % of each crit damage,
floor(5 + level / 5) % Casting Speed. A line `[<combat stat>] N%` is a stat with a name: on a normal item it keeps the
limit, on a unique it is an error. Slots: Critical Chance on physical weapons, gloves, rings, necks; Critical Damage on physical weapons, rings, necks;
Spell Critical Chance on magic weapons, orbs, rings, necks; Spell Critical Damage on magic weapons, orbs, necks; Casting Speed on
magic weapons and gloves; Dodge on boots, cloaks, light armor (head, chest, belt with Agility); Parry on shields and chests
only (owner 2026-12-08; until item refactor 2 also melee weapons and heavy heads and belts). A physical weapon has Damage (one-hand, two-hand, a
shield-slot bow, arrows: the main hand slot); a magic weapon has Spell or Heal Power; an orb is
a shield-slot caster item. New stats only from level 25, at most two per item. Budget window: ± 10 % or ± 20 VP, whichever is
smaller; two-handers 1.8 x.

**Signature items and regeneration** (item refactor 2, owner 2026-12-08, built from `ai_docs/design/item_refactor_2.md`
section 1; every rule now holds from level 5, the old exemption of levels 5-24 is gone): **R1** 2-4 stat lines (a signature
item 2-3), no negative line, no bonus ability without its tooltip line (the stat names the `iabi` abilities give equal the
non-scripted tooltip lines); **R2** VP window, armor cap; **R3** every line at least 10 % of the budget, Health Regeneration
a whole number (`Arel` `Ihpr` is an integer); **R4** the normal limit of one line: the chance, crit damage and Casting Speed
limits above, Armor the cap, regeneration 30 % of the budget in VP, the core line (Damage on a physical weapon, Spell or Heal
Power on a magic weapon or orb, Movement Speed on boots) 70 %, every other old stat 55 %; **R5** a **signature item** has
exactly one line above its normal limit, up to 2 x the limit for chances and crit damages, 3 x for Casting Speed, 60 % of the
budget for regeneration, 85 % for the other old stats, at least 40 % of the budget, never Armor, Dodge or Parry; Attack Speed
and Casting Speed on a ring always make the signature line (the speed ring); **R6** old stats by slot (`item_style.SLOTS`:
Damage on physical weapons; Attack Speed on physical weapons and gloves; Movement Speed on boots; Spell / Heal Power on
magic weapons, orbs, rings, necks, heads, chests; Armor off weapons and orbs; Health and Health Regeneration off weapons; Mana
and Mana Regeneration off physical weapons and shields; attributes anywhere); **R7** new stats from 25, two at most; **R8**
dead pairs (Agility with a caster stat; Intelligence, Spell or Heal Power, Casting Speed or Spell Critical Damage with
Damage, Attack Speed or a crit stat); **R9** per band of 5 levels at least 2 and at most half signature items, and no two
items of one slot with the same stat kinds; **R10** the best item-only Dodge and Parry of a legal six-item kit (one unique,
two rings, the weapon rules of "Equipment") stays under 40 % (31.4 % today: Glacier Mantle, Frostbound Aegis, Ghoulhide
Jerkin and Boots, the Grove ring). The lint tags each item `even`, `signature: <stat>` or `unique`
(`python3 -I tools/item_style.py tags`; the vault export writes it as the `tag` property). Today: 95 normal items, 30
signature. **Mana Regeneration** is the `AIrm` percent of the hero's base mana rate (INT part included) and every tooltip
writes it so (`+150% Mana Regeneration` = `Imrp` 1.5), 0.4 VP per 1 %; **Health Regeneration** stays flat (`Arel`), 5 VP per
HP/s. One allowance: Noaru's Singing Orb `I59B` keeps its `+100%` (`A077`) at 158 VP, over its unique window 117-143,
until the uniques design re-prices it (`item_style.UNIQUE_REPRICE`).

**Boss uniques** (owner 2026-12-08, `design/boss_uniques.md` sections 1.1-1.3): budget max(6 x level - 42, 1.1 x (10 + 4 x
level)) below level 50 (the normal budget + 10 % up to level 33, 6 x level - 42 from 34: 33 at level 5, 55 at 10, 63.8 at 12,
99 at 20, 129.8 at 27, 168 at 35), the budget of level + 5 from 50, the same window, 2-4 stat lines. A unique is exempt from
the level-25 rule, the limits, the slot table, the armor cap and the two-combat-stat rule, and must carry a signature
(`item_style.unique_signature`): **S1 over the limit** (a combat stat below level 25 or above `limit`, Armor over the cap,
three or more combat stats) or **S2 off-slot** by slot kind (one-hand or main hand physical / magic / plain, shield-slot bow / orb /
shield, the other slots as they are): a combat stat outside the slot table (`NEW_STAT_SLOTS`, the one table normal items
use too: Parry only on shields and chests), or a classic stat outside
`CLASSIC_SLOTS` (Damage only on physical weapons; Attack Speed only on weapons and gloves; Movement Speed only on boots;
Armor, Health, Health Regeneration not on weapons or orbs; Mana, Mana Regeneration not on physical weapons). It also needs
exactly one `[Name] text` effect line, no `[<combat stat>] N%` line and no Parry on a weapon. `tools/item_style.py` holds the prices (`PRICES`, also `VP_COST` of the vault export), `limit`, the slot table and
the `stats` lint (part of `lint`, run by `tests/item_rules_test.py` on every equipment item); `tests/item_refactor_test.py`
derives the 54 changed items' lines and the two changed set tiers from the design's catalogue and compares them with the
abilities, `item_stats.lua` rows, tooltips and buff texts. The refactor (`tools/objops/feat-item-refactor_{w3a,w3t,w3h}.json`):
54 items got new lines, bonus abilities `A3R0` (`AIx4`, +2 Strength +2 Agility, Iron Sword), `A3R1` (`AIx4`, +20 Agility,
Ghoulhide Jerkin), `A3R2` (`AIrm`, `Imrp` 3, Frostweave Hood, Shroudstep Boots, Mourning Cowl; in `StatPanel.MANA_REGEN`); no
longer used by any item: A068, A06A, A06B, A06H, A580, A5I2, A5I4, A5I7, A5ID, A5IE (kept in the map), and the set abilities
A5IK, A5IO.

Item refactor 2 (`tools/objops/feat-item-refactor-2_{w3a,w3t,w3h}.json`, `design/item_refactor_2.md` section 8): 58 items got
new lines (`iabi`, `ides`, `utub`; nothing else), Noaru's Singing Orb only its tooltip (`+100% Mana Regeneration`); bonus
abilities `A3V0`-`A3V2` (`AItc` +8 / +10 / +13 Damage, in `attackBonusAbilities`), `A3V3` (+2 Strength), `A3V4` (+4
Strength), `A3V5` (+4 Intelligence), `A3V6` (`AId5` +1 Armor), `A3V7` (`AIbm` +40 Mana), `A3V8` (`AIsx` +1 %), `A3V9` (`AIms`
+3), `A3VA`-`A3VC` (`AIrm` +40 / +50 / +75 %), `A3VD`-`A3VG` (`Arel` 12 / 15 / 18 / 20 HP/s), in the stat panel's lists; set
abilities changed: `A5IL` +10 Intelligence, `A5IM` `Imrp` 1.5, `A5IK` +200 Health (Gravewatch Bulwark 3; `A5IJ` and the set's
`parry` row off). Back in use: `A011`, `A05N`, `A5I4`, `A5ID`, `A5IE`, `A06B`, `A5I8`. No item uses `A00O`, `A01U`, `A05F`, `A05U`,
`A065`, `A581`, `A5IC`, the stock `AId5`; `A3R2` is left on the Mourning Cowl only. `item_stats.lua` holds 56 rows.

## Elixirs (owner rule 2026-12-02: tiers by town)
| Tier | HP / MP item | Restores | Gold | Ability | Sold by |
|---|---|---|---|---|---|
| 1 | I017 Elixir of Health / I018 Elixir of Mana | 125 / 50 | 15 / 25 | stock AIh1 / AIm1 | Boris `n00B` (The Great Forest), Elaya `n00T` (forest road) |
| 2 | I566 / I567 Elixir of Health II / Mana II | 300 / 120 | 45 / 70 | A561 / A562 | Dormat `n018` (Middlestone) |
| 3 | I568 / I569 Elixir of Health III / Mana III | 600 / 240 | 100 / 150 | A563 / A564 | Frozen Valley vendor `n01B` (Icy Hills) |
| 4 | I56A / I56B Elixir of Health IV / Mana IV | 1000 / 400 | 180 / 270 | A565 / A566 | Gravewatch Quartermaster `n5Q0` (Deadway Camp) |

New tiers are `like` copies of I017 / I018 with their own `AIh1` / `AIm1` copy (`Ihpg` / `Impg`); stack limits 3 (HP) and 5 (MP)
in `ItemStackConfig` (`libs/inventory/inventory.lua`). No required level (item HP 1), so a pet below the hero's level carries
them; the town gates the tier. A pet that uses an elixir heals the hero or restores its mana by the same amount
(`PET_POTIONS` in `heroes/pet.lua`). All six are in save `ITEM_TYPES`. Objects from `tools/objops/feat-items-shops-elixirs_{w3a,w3t,w3u}.json`.
Tests: `tests/item_rules_test.py` (towns, tooltip = ability = pet amount), autotests `heal_pet_potion_tiers`, `items_stacking_limits`.

Creep drops (owner 2026-12-09, `Drops` group `elixirs`, 2.5 % per kill on every creep type, HP and mana at equal weight):
the tier of the town that serves the zone's level band (its teleport, its quests, the next town a hero reaches).

| Zone | Creep levels | Town | Elixirs |
|---|---|---|---|
| Wolf Forest, Deep Forest | 1-10 | The Great Forest | T1 I017 / I018 |
| Poisonous Lands, Magic Grove | 15-23 | Middlestone (open from the Bernaoz quest; its quests send heroes there, windows 10-27) | T2 I566 / I567 |
| Bandit Camps | 32-33 | Middlestone (its teleport) | T2 I566 / I567 |
| Frozen Valley | 35-42 | Icy Hills | T3 I568 / I569 |
| The Deadly Way | 45-52 | Deadway Camp | T4 I56A / I56B |

Autotest `creep_elixirs_drop` (`autotest/tests/drops_stones.lua`).

## Item quality (owner decision 2026-12-02)
Quality is the color of the item name (`unam` and `utip`, the level suffix `(Nth level)` stays uncolored); it applies to
equipment (tooltip has a `[Stats]` or `Unique` line, Magia test items excluded). First matching rule wins:

| Quality | Color | Rule | Items |
|---|---|---|---|
| legendary | `ff8000` orange | tooltip has `Unique` (boss uniques) | 12 |
| rare | `0070dd` blue | piece of an `ItemSets` set | 39 |
| common | no color (white) | sold by any shop (`usei` of a custom unit), or dropped by creeps at level 5 or less | 29 |
| uncommon | `00f000` green | everything else: creep drops above level 5, crafted non-set items, boss drops, quest rewards | 27 |

`python3 -I tools/item_style.py quality` prints the ops that recolor names to the rule (2026-12-02:
`tools/objops/feat-items-shops-quality_w3t.json`), `lint` lists violations; `tests/item_rules_test.py` fails on any. An
item that starts being sold in a shop becomes common: rerun the generator. Non-equipment keeps its own colors (resources
grey `(Resource)`, books, quest items). Recipes (`iwbr` scrolls) are their own class: one light blue `66ccff` over
`[Recipe] <result name>`, the level suffix uncolored (2026-12-03, `tools/objops/feat-item-names-recipes_w3t.json`; they
were colored by the main stat of the result before).

Model tint (owner 2026-12-08): an equipment item lying on the ground is tinted by its quality through the object fields
`iclr` / `iclg` / `iclb` (`item_style.QUALITY_TINTS`, one table): common 255, 255, 255 (the stock default, no field
stored), uncommon 110, 255, 110, rare 90, 160, 255, legendary 255, 150, 40. A tint multiplies the model's texture, so the
tints are lighter than the name colors and the stock models (`stwa` 97 items, `phlt` 9, `bgst` 1) keep their detail.
`python3 -I tools/item_style.py tints` prints the ops (a channel of 255 is a `delete-field`, as World Editor prunes
defaults; 2026-12-08: `tools/objops/fix-grif-name-item-tint_w3t.json`, 218 entries on 95 items; before it 71 items had no
tint and 36 a leftover one, 100, 255, 100 or 100, 100, 100); `lint` fails on an equipment item whose tint is not its
tier's, so a new item or a changed quality needs a rerun. Non-equipment keeps its own tints (books, materials, potions,
recipes, quest items). Tests: `tests/item_tint_test.py`, autotests `item_tint_fields` (the engine's
`ITEM_IF_TINTING_COLOR_*` for I006 / I000 / I03N / I598), capture `item_tint_tiers` (the four on open ground; G10 2026-12-08: the engine reads the object tint, the four chests read
white, green, blue, orange with their detail kept, `item_tint_tiers{,_crop}.png`).
