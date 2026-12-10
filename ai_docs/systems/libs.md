# Core runtime and libraries

Scope: `src/core/**`, `src/libs/**`. Original vJASS sources with author docs: `source/custom/*.j`
(Inventory 205, Bag 206, FullInventory 207, ItemStack/ItemSplit config 209/210, ItemRecipe 258 (replaced by `systems/craft.lua`),
OrderType 291, OrderIds 292, VectorT 293, UnitDex 294, Alloc 295, RegisterNativeEvent 296,
RegisterPlayerUnitEvent 297, TimerUtils 298, Table 299, PlayerUtils 300). The PK framework
(`libs/pk/*`) and YDWE helpers (`libs/ydwe/*`) have no vJASS source there;
they came from YDWE plugins / GUI triggers and are only in the compiled original
(`git show cb04027:map/war3map.j`). `source/custom/304_ValueIndexing.j` and
`305_MemoryLeakHelper.j` were never compiled into the original map and are not ported.

## Init sequence

Order is load-bearing. Build order: `core/*` first, then globals, then `libs/*` (see `src/build_order.txt`).

1. File root (script load): `core/variable_events.lua` installs the `_G` metatable,
   `core/safe_callbacks.lua` wraps natives, `core/timer_bj.lua` replaces BJ timers. Libraries only
   declare plain globals at root (rule in `CLAUDE.md`: no handles at root).
2. `main()` (`src/main/main.lua`):
   1. `CreateLibraryHandles()` (`core/root_handles.lua`) calls `PK_CreateHandles` (PK_CV, PK_Stable),
      `PlayerUtils__CreateHandles`, `Table__CreateHandles` (Table__ht), `UnitDex__CreateHandles`,
      `Inventory__CreateHandles`, `Bag__CreateHandles`, `FullInventory__CreateHandles`.
   2. `CreateRegions/Destructables/Items/Units`, `InitBlizzard`.
   3. `jasshelper__initstructs2429794140` (`generated/jasshelper_init.lua`): creates the `st__*`
      dispatch triggers, then struct `onInit`s in this order: PlayerUtils, UnitDex, RegisterNativeEvent,
      IntegerVector Alloc, ItemSplit x2, ItemStack x2, ItemVector Alloc, InventoryData, OrderType,
      Inventory, UnitInventory, Bag, FullInventory.
   4. Library initializers: `Ascii__onInit` (test_commands), `TimerUtils__init`,
      `YDTriggerSaveLoadSystem___Init` (YDLOC), `PK_MapInit`.
   5. `InitGlobals()` (udg_* defaults), `Events.init()`, `Damage.init()` (registers the damage engine on
      `EVENT_PLAYER_UNIT_DAMAGED`), `InitAtkDebugCommand()`, `InitCustomTriggers()`, `RunInitializationTriggers()`.
3. Deferred 0 s timers: `s__UnitDex_..._onGameStart` (indexes preplaced units), `s__OrderType_onInit`
   (re-schedules itself when not run from a timer), `PK_AfterStart` (sets `PK_LocalPlayer`).

## Library index

| File | Purpose | Used outside libs by | Init |
|---|---|---|---|
| `core/variable_events.lua` | Emulates `TriggerRegisterVariableEvent` for Lua globals | all variable-event triggers | file root |
| `core/safe_callbacks.lua` | pcall-wrap callbacks, cache Condition/Filter, `SafeCall(fn, ...)` | everything | file root |
| `core/timer_bj.lua` | Replaces `StartTimerBJ`, `CreateTimerBJ`, `GetLastCreatedTimerBJ` | GUI code | file root |
| `core/root_handles.lua` | `CreateLibraryHandles()` | `main/main.lua` | main |
| `core/unit_alive.lua` | Fallback `UnitAlive(u)` if the native is missing | Bag, many triggers | file root |
| `core/events.lua` | `Events.onUnit`, `Events.onPlayerChat`: one trigger per event type, handlers in registration order, each through `SafeCall` | `Spells`, autotests | `Events.init()` in main |
| `core/spells.lua` | `Spells.register(abilityId, fn(caster, target, level, x, y))`, one `SPELL_EFFECT` handler, lookup by ability id | `heroes/spells/*.lua` | via `Events` |
| `core/damage.lua` | Damage engine: `Damage.deal`, `Damage.onBefore`, `Damage.onAfter` (see below) | `heroes/spells/*.lua`, `systems/damage_printer.lua` | `Damage.init()` in main |
| `core/stats.lua` | `Stats.define/get/refresh/addSource` (spell/heal power recomputed from the hero's slots), `Stats.attackDamage`, `Stats.attackBonus`, `Stats.primaryAttributeDamage` | `heroes/spells/*.lua`, `commands/atk_debug.lua`, `systems/items.lua`, `systems/item_stats.lua` | `Stats.init()` (deindex hook) |
| `core/crit_pop.lua` | `CritPop.show(text, target, size, source)`: a crit number that pops (one shared resize timer, sleeps when idle); `CritPop.color(source, crit)` for every damage and heal number; pure `CritPop.scale(t)`, `CritPop.alpha(t)` | `systems/damage_printer.lua`, `core/heal.lua` | none (timer made on the first pop) |
| `core/heal.lua` | `Heal.apply(source, target, amount)`: amount x (1 + source heal power), capped at max life, green `+N` text tag, returns the healed amount | `heroes/spells/{high_elf,warlock,enchantress}.lua`, `heroes/pet.lua`, `bosses/{amatista,sovuh}.lua` | none |
| `libs/ydwe/save_load_system.lua` | `YDLOC` hashtable + `YDTRIGGER_SET_<type>(ht, parent, key, h)` | nothing since block 8 (`YDLOC` itself is still used by `commands/player.lua`) | `YDTriggerSaveLoadSystem___Init` |
| `libs/ydwe/null_helpers.lua` | YDWE "...Null" force/group/multiboard helpers, `YDWETriggerRegisterEnter/LeaveRectSimpleNull` | 202 call sites in quests/*, bosses/*, systems/*, commands/*, game/*, heroes/* | none |
| `libs/ydwe/null_helpers_all.lua` | `...AllNull` wrappers | nobody (dead) | none |
| `libs/pk/func_list.lua` | `PK_DistanceBetween(x1,y1,x2,y2)` | `heroes/professions.lua`, `heroes/spells/elf.lua` | none |
| `libs/pk/custom_stats.lua` | CSS bonus system: `PK_CSS_SetBonus/ClearBonus/ClearAll/GetBonus/GetBonusLimit` | nobody (dead API, data still initialised) | `PK_MapInit` |
| `libs/pk/test_commands.lua` | Ascii lookup + `PK_TestCommandsActivate` chat cheats | `commands/owner.lua` (ORPGamer) | `Ascii__onInit`; trigger in `PK_MapInit` |
| `libs/pk/map_init.lua` | `PK_MapInit`: CSS tables, preload, test commands, full-map vision | `main/main.lua` | main |
| `libs/table.lua` | Bribe's Table on one hashtable `Table__ht` | Vector, Inventory, `systems/save_load/triggers.lua` (inlined loads) | `Table__CreateHandles` |
| `libs/alloc.lua` | Empty: the Alloc module is inlined as `s__<Struct>_allocate/deallocate` | - | - |
| `libs/vector.lua` | `IntegerVector` (VectorT) | Inventory only | `s__IntegerVector_Alloc___onInit` |
| `libs/register_native_event.lua` | One shared trigger per native event id | RPUE | struct onInit |
| `libs/register_player_unit_event.lua` | `RegisterPlayerUnitEvent(event, cb)` for players 0..15 | Inventory, Bag, FullInventory | none |
| `libs/unit_dex.lua` | TriggerHappy UnitDex indexer (custom value = index) | Inventory/FullInventory via `UnitDex__IndexTrig` | struct onInit + 0 s timer |
| `libs/order_ids.lua` | 351 `ORDER_<name>` constants | `libs/order_type.lua`, `libs/inventory/full_inventory.lua` | none |
| `libs/order_type.lua` | `s__OrderType_Data[orderId-851900]` = INSTANT/QUEUE/... | FullInventory only | `s__OrderType_onInit` (0 s timer) |
| `libs/timer_utils.lua` | Vexorian TimerUtils (hashtable flavour, 256 pooled timers) | FullInventory only | `TimerUtils__init` |
| `libs/player_utils.lua` | `User` struct, `FORCE_PLAYING`, player colours | nobody outside the lib | struct onInit |
| `libs/inventory/inventory.lua` | Multi-inventory storage, item stacking/splitting | `systems/save_load/triggers.lua` (inlined) | struct onInits |
| `libs/inventory/bag.lua` | Bag ability `A04Y` cycles stored inventories | `heroes/pick.lua` (`s__Bag_setBagAmount(udg_DPet, 2)`), `systems/save_load/triggers.lua` | `s__Bag_onInit` |
| `libs/inventory/full_inventory.lua` | Walk to and pick up item when inventory is full; the store into a closed bag first asks `Items.admitsToBag` | nobody directly | `s__FullInventory_onInit` |
| `libs/library_trigger_stubs.lua` | Only `--TESH` comments left from library triggers | - | - |

## Details per library

### core/variable_events.lua
`TriggerRegisterVariableEvent(trig, "name", op, limit)` moves `_G[name]` into a private `values` table
and installs `__index/__newindex` on `_G`. Each later assignment to that global synchronously runs
every registered trigger whose comparison passes (`IsTriggerEnabled` + `TriggerEvaluate` then
`TriggerExecute`). Reads go through `__index`. Only works for plain globals (not array elements).

Watched globals and who sets them:

| Global | Values that fire | Set by | Watched by |
|---|---|---|---|
| `UnitDex__E` | 0 index, 1 deindex | `libs/unit_dex.lua` | nobody (`TriggerRegisterUnitIndexEvent` unused) |
| `udg_GDD_Event` | 1 / 0 | **nobody** (only `InitGlobals`) | nobody since Padshii was deleted (block 7) |

`udg_UnitIndexEvent`, `udg_DeathEvent`, `udg_DamageEvent`, `udg_AfterDamageEvent` lost their last watchers with the heal printer (block 3); only their declarations remain.

### core/safe_callbacks.lua
Wraps `TriggerAddAction`, `TimerStart`, `ForGroup`, `ForForce`, `EnumItemsInRect`,
`EnumDestructablesInRect` and every `Condition(f)`/`Filter(f)` in `pcall`; errors print
`Lua error: ...` (max 3 times per message). `Condition/Filter` return one cached boolexpr per
function (JASS behaviour), and `DestroyBoolExpr` ignores cached ones, so YDWE/BJ "Matching"
helpers that destroy their filter are safe. `TriggerAddCondition` itself is not wrapped, but its
boolexpr argument already is. Map error lines back with `python3 tools/where.py <line>`.

### libs/ydwe
- `YDLOC`: GUI "local variables" store (see quirks below). `YDHT` was deleted in block 3 (unused since block 2).
- `YDTRIGGER_SET_<type>(ht, parent, key, h)`: save handle, or `RemoveSavedHandle` when `h == nil`.
- `YDWEGet*Null` helpers return a **new** force/group every call; callers never destroy them.
- `YDWETriggerRegisterEnterRectSimpleNull(trig, rect)` caches one region per rect in
  `PK_Stable[GetHandleId(rect)][1]`; the rect is shrunk by 32 while added, then restored.

### libs/pk/map_init.lua + custom_stats.lua (CSS)
- `PK_MapInit` fills `s__PK_CSS_MinMax[type*4 + k]` (k: 0 min, 1 max, 2 bit count, 3 negative
  bit count) for 11 bonus types: 0 armor, 1 attack speed, 2 damage, 3 agi, 4 int, 5 str,
  6 HP regen, 7 mana regen, 8 max HP, 9 max mana, 10 sight.
- Ability ids: `PK_CSS_AbilitiesList[i + type + type*30]` = base rawcode + `idx[i]`, bases
  `ZxA0` armor, `ZxI0` AS, `ZxB0` damage, `ZxG0` agi, `ZxH0` int, `ZxF0` str, `ZxJ0` HP regen,
  `ZxK0` MP regen, `ZxE0` HP, `ZxD0` MP, `ZxC0` sight. `PK_CSS_Power[i] = 2^i`.
- `PK_CSS_SetBonus(u, mode, amount, type)`: mode 0 set, 1 add, 2 subtract. Current value stored in
  `PK_CV[GetHandleId(u)][32 + type]`; applies a binary combination of abilities, negative values use
  the "subtract" ability at the last slot. Sets `PK_CSS_LastSetWasSuccessful`.
- `PK_MapInit` also preloads all CSS abilities on a dummy `hfoo`, builds the test-command trigger
  and starts a full-map `FOG_OF_WAR_VISIBLE` modifier for every human player.

### core/damage.lua (damage engine)
Replaced the PK/Bribe GUI damage engine in block 1 (that engine, its unit indexer and the `pa16`/`pa17`
abilities it added to every unit are gone; the two ability objects stay in the object data, unused).
- `Damage.init()` (from `main`) registers one handler on `EVENT_PLAYER_UNIT_DAMAGED` through `Events.onUnit`.
  The event fires after armor and the attack-type table, before life changes.
- Per hit the engine builds `event = {source, target, amount, kind, isAttack, isSpell}`, runs every
  `Damage.onBefore(fn(event))` handler in registration order (they may change `event.amount`; negative is
  clamped to 0), then every `Damage.onFinal(fn(event))` handler (registered at any time, they still run after all of`n  `onBefore`: floors and caps on the final amount, Deathless Rage), applies it with `BlzSetEventDamage` if it changed,
  then runs every `Damage.onAfter(fn(event))`.
  Handlers run through `SafeCall`. There are no event globals.
- `isAttack` = `BlzGetEventIsAttack()`, `isSpell = not isAttack`.
- Crit (`Damage.rules.crit`, installed by `CombatStats.install()`): before the `onBefore` handlers an attack or a
  `Damage.deal` hit without `Damage.NO_CRIT` (fifth argument) may be multiplied; `event.crit` tells. `Damage.critIf(predicate)`
  predicates force a crit (`systems/game_systems.md`, "Combat stats").
- Dodge and parry (`Damage.rules.avoid`): an attack (not a `Damage.deal` hit) on a unit with the stats may be avoided before
  the crit step: amount 0 (`BlzSetEventDamage(0)`), `event.avoided` = `"dodge"` / `"parry"`, and only the
  `Damage.onAvoided(fn(event))` handlers run (no `onBefore`, `onFinal`, `onAfter`).
- Block (`Damage.rules.block`): on an attack that was not avoided, after every `onBefore` handler and before the
  `onFinal` ones, the rule returns the amount left; a lower amount sets `event.blocked` (the amount taken).
- `Damage.deal(source, target, amount, kind)`: `Damage.PHYSICAL` = `ATTACK_TYPE_MELEE` + `DAMAGE_TYPE_NORMAL`
  (armor and the "Normal" row of the damage table apply), `Damage.ELEMENTAL` = `ATTACK_TYPE_NORMAL` +
  `DAMAGE_TYPE_MAGIC` (armor ignored, "Spells" row applies). The kind is attached to the hit it causes
  (same source and target, first event inside the call); every other hit is `PHYSICAL`. It returns
  `UnitDamageTarget`'s result and the amount that hit landed with after every `onBefore` handler (0 when no event
  fired), which Thornbind and Drain Spirit heal from.
- Nesting: damage dealt inside a handler runs its own event synchronously; the outer event object is a
  separate table, and `BlzSetEventDamage` after the nested hit still applies to the outer hit (autotest
  `damage_nested_restores_outer`). Depth guard: at `Damage.MAX_DEPTH` (8) nested events handlers are skipped
  and `Damage.deal` raises an error (shown as `Lua error:`), instead of the old `antiRecursion` lock.
- Map damage table (`war3mapMisc.txt`, verified by `damage_armor_types`): "Normal" (`ATTACK_TYPE_MELEE`)
  ×0.90 vs hero armor; "Spells" (`ATTACK_TYPE_NORMAL`) ×0.85 vs hero, ×0.75 vs divine; all other
  defense types 1.00 for both. Armor reduction is the default 6 % per point (armor 10: ×0.625).

### core/stats.lua (attack damage)
- `Stats.attackDamage(u)` = `BlzGetUnitBaseDamage` + dice × (sides + 1) / 2 + `Stats.attackBonus(u)`:
  the average white-plus-green attack damage. `BlzGetUnitBaseDamage` already includes the hero's primary
  attribute bonus (verified: H001 object base 5, STR 12, native returns 11; attacks hit 212–214 with `ratc`).
- `Stats.attackBonus(u)` sums `ABILITY_ILF_ATTACK_BONUS` only over abilities in its whitelist: the stock
  Item Damage Bonus abilities (`AItg` family) and the map's custom abilities based on `AItg`/`AItc`
  (`A01V A02K A02V A02W A03J A03K A05K`; Padshii's A04O/A04S dropped in block 7). **A new custom attack-bonus ability must be added there.**
  The CSS `ZxB*` abilities are not listed (CSS is unused).
- `Stats.primaryAttributeDamage(u)` = primary attribute × `Stats.PRIMARY_ATTRIBUTE_DAMAGE` (0.5, mirrors
  `StrAttackBonus` in `war3mapMisc.txt`); informational only (shown by `-atk`).

### libs/pk/test_commands.lua
Chat commands for any human player (registered in `PK_MapInit` with empty chat filter):
`-c -ow# -an# -ls# -r -rs -hp# -mp# -invul -vul -p -up -g# -l# -str# -agi# -int# -b -fog -ms -clear
-k -cam# -setname -getname -ci xxxx -cu xxxx -aa xxxx -ra xxxx -testlist 1|2`. Target unit = last
unit the player selected (`PK_TestCommandsUnit[pid]`).

### Containers: Table, Alloc, VectorT
- `Table__ht` holds everything. `s__Table_create()` returns ids > 8190 from a free list,
  `s__TableArray__staticgetindex(n)` returns negative bases. Code inlines access as
  `LoadInteger(Table__ht, tableId, key)`.
- `IntegerVector`: `s__IntegerVector_table[this]` is a Table id, `s__IntegerVector_length[this]` the size.
  `ItemVector` in inventory.lua is the same template for items.

### Event registration: RegisterNativeEvent, RPUE, UnitDex, Unit Event
- `RegisterPlayerUnitEvent(event, cb)` adds `Condition(cb)` to one shared trigger per event
  (`RegisterNativeEvent__triggers[GetHandleId(event)]`), registered for Player(0..15).
- UnitDex: enter-world filter assigns custom value = index, adds leave-detect ability `A04T`;
  removal is detected through the `undefend` order (852056). Handlers: `UnitDex__IndexTrig[0|1]`
  conditions; `s__UnitDex_Unit[i]`, `s__UnitDex_LastIndex`. Inventory and FullInventory hook deindex.
- Unit Event was removed: it waited for a GUI Unit Indexer the map does not have and was configured with `A002` (Lightning Shield (item) in this map).
- Unit custom value is owned by UnitDex alone.

### Inventory, Bag, FullInventory
- Struct id = unit custom value (`GetUnitUserData(u)`). `s__Inventory_inventory[this]` -> vector of
  `InventoryData`; each `InventoryData` has `s__InventoryData_item[...]` -> `ItemVector` of 6 slots.
  `s__Inventory_vectorPos[this]` = open bag. `s__InventoryData_table[GetHandleId(item)]` -> owner data.
- `UnitInventory` (pickup/drop/target-order handlers) mirrors the real inventory into the current bag,
  stacks charges (limits in `s__ItemStack_ItemStackConfig___onInit`: `I018` 5, `I017` 3, `I020` 5, `I5E2` 5, `I5E3` 5,
  default 25) and splits on move-to-same-slot.
- Bag API: `s__Bag_setBagAmount(u, n)` (creates bags 0..n, adds ability `A04Y`), `s__Bag_getCurrentBag`,
  `s__Bag_setCurrentBag(u, i)`, `s__Bag_getItem/removeItem/setItem`. Casting `A04Y` cycles bags.
  Pets get 2 bags at pick; save/load iterates bags via inlined Table loads.
- A bag switch drops and re-adds every item with real drop/pickup events; `s__Bag_setCurrentBag` runs it inside
  `Items.whileSwitchingBags` so the item dispatcher ignores them (`systems/game_systems.md`, "Bags").
- Partial stacking (`s__ItemStack_stackItems`) used to set the new item to `max - old` charges instead of the remainder,
  creating charges (3 + 3 with limit 5 gave 5 + 2); fixed in block 4 (`items_stacking_limits`).
- Stacking consults `Items.mayStack` / `Items.stacked` (binding rules, `game_systems.md` "Stacking and binding");
  `s__ItemStack_stackItems(old, new, holder)` takes the holding unit. A drag that fully merged two stacks left the bag mirror
  at the old slot while the engine moved the item, so the next pickup into that slot unlinked it and the stack vanished on the
  next bag switch (and from saves); the mirror now follows the drag either way. The split loop over bags reused `max` as its
  bound (stack limit instead of bag count); fixed.
- Only units in `s__Inventory_GROUP` (bag owners) touch bag data. `s__Inventory_addItem` runs on every unit's pickup and
  used to write into `inventory[this]` for any unit: a hero on a recycled index of a removed pet kept its freed vector id,
  which the next pet's bags got again, so the hero's items were mirrored into the pet's bag 0 and saved twice (G11c,
  e937287). `flush` also resets `inventory[this]` to 0. Deindex runs a moment after `RemoveUnit` returns (a unit created
  in the same frame gets another index).
- `Inventory__pickup_enabled_p / drop_enabled_p / order_enabled_p` are re-entrancy switches; set them
  false around scripted `UnitAddItem`/`UnitRemoveItem`.

### TimerUtils, PlayerUtils, OrderType
- `NewTimerEx(data)` / `ReleaseTimer(t)` / `GetTimerData(t)`; data in `TimerUtils__ht[0][handleId]`.
- PlayerUtils builds `FORCE_PLAYING` and the `s__User_*` linked list for players 0..11; unused by map code.
- OrderType: `s__OrderType_Data[orderId - 851900]` classifies orders; FullInventory ignores INSTANT
  orders and treats QUEUE specially.

## Engine and transpilation quirks

### Mouse events (hold to move, 2026-12-04)
`systems/hold_move.lua` is built on these. Shown in game (macOS, `hold_move_*`, 2026-12-04): the natives exist and the mouse down/up/move triggers register at init with no Lua error; the module walks, turns, stops and leaves casts and enemy clicks alone when fed through its handlers. The real mouse itself is not scriptable, so everything below stays unmeasured. Known from the API:
- `EVENT_PLAYER_MOUSE_DOWN` / `_UP` / `_MOVE` are player events (`TriggerRegisterPlayerEvent`); their getters
  `BlzGetTriggerPlayerMouseX/Y/Button` are read inside the event and are assumed synced (the event runs on every
  client), so orders issued from them are safe. Async alternatives (`BlzGetMouseFocusUnit`, `BlzGetMouseScreenPos*`,
  `BlzIsMouseButtonPressed`, camera reads) are never used for orders.
- `GroupEnumUnitsSelected` is not used for decisions; selection changes come from `EVENT_PLAYER_UNIT_DESELECTED`.

Assumed, each with what could fail:
- The cursor over UI (console, minimap, command card) or off the map reads 0,0 or a stale point. Guards: 0,0 and
  points outside `bj_mapInitialPlayableArea` are ignored; a click counts only if its smart order point is within 256 of
  the mouse-down point. If the natives report something else over UI, a hold could steer the hero to a wrong point.
- The order of a right-click's mouse-down and its smart order event is unknown; the module accepts either within 0.5 s.
  If the network ever spaces them wider, holding does nothing.
- Mouse-move events keep firing while the right button is held (drag). If not, the hero only walks to the click.
- A right mouse-up over UI may not fire. Following then lasts until the next click; with the cursor back over the world
  the hero would keep walking after it with the button up.
- Network cost: a registered `EVENT_PLAYER_MOUSE_MOVE` makes the client send its cursor moves. The module keeps one
  move trigger per human player and enables it only while that player's right button is down; whether a disabled
  trigger stops the traffic, or registration alone decides it, is unknown.
- Order events fire synchronously inside `IssuePointOrderById` (the module also matches its own orders by point, so it
  does not depend on this).
- A shift-queued right-click is indistinguishable from a plain one; holding after it replaces the queue with moves.

### Buff bar (2026-12-04, run in game on macOS)
`systems/buff_bar*.lua` (`game_systems.md` "Buff bar"). Already shown elsewhere and relied on: `GetUnitAbilityLevel(u, buffId) > 0`
reads a buff (many autotests); buff timers stand still on a paused unit; an aura buff lingers after leaving or the ward's
death; a self-only aura skips an invulnerable unit; `UnitRemoveBuffs` by side; `TEXT` and `BACKDROP` frames by type,
`BlzFrameSetTexture`, `BlzFrameIsVisible`. The engine has no native that lists a unit's buffs or returns a buff's remaining
time, hence the polling and the cast-based timers.

Settled in game (`buff_bar_*`, captures `~/Downloads/claude/restoria/screens/buff_bar*.png`, 2026-12-04):
- Confirmed: `BlzLoadTOCFile("war3mapImported\\RestoriaBuffBar.toc")` returns true and loads both imported fdf files (CRLF,
  blank last line, imp flag 8); `BlzCreateFrame(template, owner, 0, n)` + `BlzGetFrameByName(child, n)` return every child
  (`templated frames true`, no fallback line). The templated frames are live; the plain fallback has not run.
- Confirmed: `ConsoleUIBackdrop` exists and serves as the bar's parent; `ReplaceableTextures\TeamColor\TeamColor00.blp`
  draws the red debuff border. `UI\Widgets\ToolTips\Human\human-tooltip-background.blp` (fallback only): not shown.
- Confirmed: a frame created later draws over earlier siblings, children included: a tooltip that is a child of its slot
  lay under the next slots' icons and time text. Tooltips are children of the bar at level 5.
- Confirmed: `BlzFrameGetHeight` of a `TEXT` sized `(w, 0)` returns its wrapped height (a two-line and a one-line description
  give boxes that fit). `BlzFrameSetAlpha` on icon, time and stack text fades them (debuffs in their last 3 s in the capture).
- Not shown: hover. `BlzFrameSetTooltip(slotRoot, tooltip)` is in place; a script cannot move the cursor, the captures force
  the tooltip visible. The owner checks by hand. The tooltip's separator line (`ToolTipHorizontalSeparator`) is not visible.
- Refuted: `BlzGetAbilityTooltip(buffId, 0)` ("Tool tip missing!"), `GetObjectName(buffId)` ("Default string"),
  `BlzGetAbilityIcon(buffId)` (`BTNTemp`) and `BlzGetAbilityExtendedTooltip(buffId, 0)` (empty) know nothing of buff ids, stock
  (`Bslo`, `BHbd`) or custom (`B00W`, `B2W1`). Closest working version: a stock buff takes `GetObjectName` of an ability that
  applies it, stock abilities first (`Aslo` gives "Замедление" on the ruRU client; the custom `A2N4` reads "Fall Back slow
  (dummy)"), no description; icons come from the registry.
- Confirmed: `ABILITY_RLF_DURATION_HERO` of the casting unit's ability (hero ability `A02O` 5 s, dummy-cast `A2N4` 2 s,
  `A2W7` 12 s); refresh by recast. Item abilities: not shown. `ABILITY_RLF_AREA_OF_EFFECT`: no area spell ran.
- Confirmed: `GetSpellTargetX/Y` of a no-target spell (`A02O`) read 0, 0; the cast point then falls back to the caster.
- Confirmed: a native buff on a hero held by `BlzPauseUnitEx` runs out on time (slow gone after 2.6 s), unlike `PauseUnit`
  (slow kept, shown without a time).
- Confirmed: `ReviveHero` + `Respawn.revived` bring a dead hero's scripted entries back (`buff_bar_scripted_api`).
- Assumed still: a buff lands within `WINDOW` (2 s) of the spell effect (missiles); a slower missile leaves it without a time.

### Buff sides (2026-12-07, run in game on macOS)
Captures `~/Downloads/claude/restoria/screens/buff_bar_toxic_cloud{,_crop}.png` and `buff_bar_starfall{,_crop}.png` (window only).
- Toxic Cloud (`A042`, an `AEim` copy with `abuf` `B3M0,B3M1`): the hero in the cloud carries **`B3M0`** (the first,
  caster slot; the dummy carries it too), never `B3M1`. `UnitRemoveBuffs` removes it neither as positive nor as
  negative, and the stock status row of the hero shows **nothing** for it (no icon, so no wrong "buff"). The bar shows it
  in the debuff row as "Toxic Cloud" with its text, icon and time. Kept on `AEim` (no rebuild): the engine shows no
  positive side anywhere; the bar is the only place it appears.
- Starfall (`AEsf`, Noaru's `A02T`): heroes hit carry `AEsd` (the boss carries `BHbn`). The bar shows "Starfall", its text
  and `BTNStarfall` in the debuff row (no time). The stock status row does **not** show `AEsd` at all, even with `ftip`,
  `fube` and `fart` set in `w3h`, so the old "Tool tip missing!" cannot appear there; its hover text stays unchecked.
- Seen on the way: a `Bprg` (Purge) on the hero during the Noaru test sits in the buff row (registry side guess "not
  harmful"). Traced 2026-12-10 by reading the data: the ultimate's first wave add is Sowuh `n006` (`uabi` `Aenw,ACpu,ACrg`),
  whose creep Purge `ACpu` lands on the hero; `Bprg` is a debuff since (`HARMFUL_OVERRIDES`, autotest
  `buff_bar_enemy_purge_debuff`, which logs `FACT purge_on_hero move speed` before and after). G13 2026-12-10: a dummy's
  `ACpu` lands `Bprg` on a hero and slows it 250 -> 150; the bar shows it in the debuff row.

### G13: casting speed without a cap, fillers, small fixes, equipment slots, save slots 2 (2026-12-10, macOS)
- Multiboards: after the vote kick board is shown, `IsMultiboardDisplayed` of the player board still returns true
  (`FACT vote_board_hides_player_board = false`): the native reports the board's own display flag, not which board is on
  screen (one at a time). `PlayerBoardView.cover` keeps its own state and does not rely on it.
- Casting Speed +300 %: Soul Siphon's eight pulses come 0.125 s apart (first to 8th 0.875 s); a filler's cooldown set by
  `BlzStartUnitAbilityCooldown` is 0.300 s at +300 % (1.200 / 0.833 / 0.750 at +25 / +80 / +100 %).
- Nature Strike under the filler stun lock (second cast on the same target inside 10 s): no `A3E1` dummy cast, the damage
  lands at the cast's finish with the bolt art (`cast_t1_A003_locked_hits_at_once`).
- Save slots: the payload passes through all four name carriers `Player(12)` .. `Player(15)` (584 chars,
  `slots_file_round_trip`); `SetHeroLevel` fires `EVENT_PLAYER_HERO_LEVEL` before it returns, so a load's own level-ups
  never autosave; the open pet bag's mirror read without switching bags equals the pet's slots (`slots_autosave`).
- Broken JASS in a preload file: see "Files and sync" (crash, and the `reading.txt` guard proven across a real crash).

### Hold to move arrows (2026-12-04, run in game on macOS)
Captures `~/Downloads/claude/restoria/screens/hold_move_arrows{,_t45,_t54}{,_crop}.png`, test `hold_move_arrows_screenshot`.
- Confirmed: `AddSpecialEffect("UI\\Feedback\\Confirmation\\Confirmation.mdl", x, y)` draws the stock confirmation arrows on the
  ground at terrain height, at the engine's size, with no import, no `.mdx` and no z. The stock model is white (the engine
  tints it); `BlzSetSpecialEffectColor(e, 0, 255, 0)` makes it the move-order green.
- Confirmed: at 0.54 s of its `Stand` the model has shrunk to a speck, so destroying it at 0.55 s cuts nothing visible.
- Not shown: the empty model path for other players (single player only); multiplayer check by the owner.

### Player board (2026-12-07, run in game on macOS)
`game/multiboard*.lua` (`quests_and_world.md` "Player board"). Settled by `board_*` and the `board` capture
(`~/Downloads/claude/restoria/screens/board{,_crop}.png`):
- Confirmed: `BlzGetAbilityIcon(unitTypeId)` returns the unit type's icon (`H001` `BTNPeasant`, `H00P` `BTNArthas`), so
  `PlayerBoard.HERO_ICONS` is not needed; `GetUnitName(hero)` is the type name ("Man"; the proper name is the gold
  "Beginner"); a stock name comes in the client's language ("Паладин" on ruRU).
- Confirmed: `MultiboardSetItemIcon` + `MultiboardSetItemStyle(item, true, true)` draw the icon left of the text; an item
  with the icon off shows no empty square (the "left" and "-" rows).
- Confirmed: `MultiboardSetItemWidth` takes a fraction of the screen width; `CHAR` 0.0062 fits "Averyverylongna" (15) and
  "Enchantress" (11). `PAD` 0.006 left the class touching the level icon; 0.010 leaves a gap. The board ends above the
  boss damage meter and far from the buff bar.

### Combat stats (2026-12-08, run in game on macOS)
`core/combat_stats.lua` (`game_systems.md` "Combat stats"). Settled by the `cs_*` autotests, the Herald tests and
`bs_cospar_sabre_evasion`:
- Confirmed: `BlzSetEventDamage(0)` on an auto attack inside `EVENT_PLAYER_UNIT_DAMAGED` leaves the hero's life unchanged, but
  the engine still treats the swing as a hit for the attacker's own effects (`cs_avoided_attack_engine_effects`, 4 dodged
  swings per ability on a footman): creep Bash `ACbh` at 100 % stuns (`BPSE`) and deals its bonus damage as a separate
  non-attack damage event (35 per bash, which our handler does not avoid); Envenomed Weapons `ACvs` applies `Bpsd` and its
  poison ticks; Slow Poison `Aspo` ticks; Orb of Frost `AIob` applies `Bfro`; Critical Strike `ACct` still floats its red
  `N!` text with the original crit amount (`63!` for 20 x 3, capture `avoided_engine_crit{,_crop}.png`); Cleave `ACce`
  splashes the hero's neighbour from the original amount (4 hits, 29.5 in all).
- Confirmed: `AOcr` with `Ocr1` 0 (Rage Strike `A012`) makes no engine crit: 20 attacks with every scripted roll failing land
  the same amount, levels 1 and 5; with every roll passing an attack is x1.5 / x2.5 (61 -> 91.5 / 152.5) and floats the
  scripted gold number. The icon and learn levels stay.
- Confirmed: the Herald's numbers are unchanged (Lethal Precision 11 crits in 30 attacks, multiplier 1.861; Ambush and
  Final Crescendo values as before).
- Confirmed: crit on `Damage.deal` (physical and magic) and on `Heal.apply`, no crit on Curse ticks with 100 % chance,
  Arrow Fan rolls per target; casting speed +100 % halves A001's cast (1.00 -> 0.50 s, measured 0.50) and its cooldown
  still runs the full 8 s.
- Confirmed: Dodge / Parry on melee and ranged attacks; the cap holds (240 attacks at 60 % + 60 %: 64 dodged, 56 parried,
  avoided 0.500); the Sabre's parry 0.10 avoided 60 of 600 footman swings (0.100), none of 159 without it. An avoided attack
  raises no `onAfter` event.
- Observed: `UnitCountBuffsEx(hero, true, true, true, true, true, true, false)` did not grow while `GetUnitAbilityLevel(hero,
  FourCC("BPSE"))` (and `Bpsd`, `Bfro`) saw the buff; test a buff by its id.
- Text tags: `CreateTextTagUnitBJ` alone (`SetTextTagPosUnit`) anchors a tag at the unit's overhead point, just above its
  health bar; `SetTextTagPos(x, y, z)` with z -32..10 puts it at the unit's feet, and a rising tag then crosses the health
  bar. Yellow `(100 %, 85 %, 0 %)` was pale on the snow tile; `(100 %, 75 %, 0 %)` reads on grass and snow (the engine
  draws a dark shadow under tags).
- Crit pop (2026-12-08, G10 run, `crit_pop_*` green, captures `crit_pop{,_snow}_{early,settled,hold,peak_held}{,_crop}.png`):
  `SetTextTagText` with a new height on a live tag resizes it in place; the tag keeps its place, its lifespan and its fade
  (the 1.0 s frame is fading, the tag is gone by 1.3 s); after `SetTextTagVelocity(tag, 0, 0)` the number stays put
  between the 0.3 s and the 1.0 s frames (no slide). The growth from the left anchor is not visible as a drift in the
  stills. First run: peak 1.262 instead of 1.35, because the pop measured its age with `Clock.now`, which moves in 1/16 s
  steps (see "G10" below); on `Clock.fine` the samples read 1.080 / 1.350 / 1.000 at 0.05 / 0.11 / 0.30 s.
- Terrain: the map's snow is the custom tile `cWc1` (`GetTerrainType` returns it), grass `Agrd`; `IsTerrainPathable` does not
  see trees (use `EnumDestructablesInRect`).

### Stat panel (2026-12-08, run in game on macOS)
`systems/stat_panel*.lua` (`game_systems.md` "Stat panel"). Relied on and already shown: the boss meter's frames by type
(plate, `TEXT`, typeless `BUTTON` + `BACKDROP`, `BlzFrameClick`), `BTNStatUp` as an icon path (player board),
`BlzGetUnitArmor` with bonus armor, `GetUnitMoveSpeed` live, `BlzGetUnitAttackCooldown` = the base cooldown,
`BlzGetUnitBaseDamage` with floor(0.5 x primary), max HP = `uhpm` + 15 x STR and max mana = `umpm` + 5 x INT, the `Ihpr` integer
field of `Arel` copies, `Isx1` of `A597`, `BlzGetUnitAbilityByIndex` listing item abilities. Checked in game 2026-12-08 (`stat_panel_*`, `FACT` lines; panel value vs measurement):
- Confirmed: `OnUnitIndex` runs inside `CreateUnit`, before any item: a fresh `H001` records own life 70, mana 20, armor 2
  (a tier-2 `H00B` life 1, mana 0: its `uhpm` / `umpm`), a bare hero shows no green row, `I03E` turns HP green.
- Confirmed: `UNIT_RF_HIT_POINTS_REGENERATION_RATE` / `UNIT_RF_MANA_REGENERATION` return the type's base rate without the
  attribute part, and `Imrp` multiplies the whole mana rate (INT part included). Level 35 `H001`: bare HP/s 1.17 vs
  measured 1.17, MP/s 1.33 vs 1.33; with `I03E` (`Arel` +5), `I597`, `I031` (`AIrm` +100 %) HP/s 6.57 vs 6.58, MP/s 3.30
  vs 3.30 (base + INT part 1.65, doubled).
- Confirmed: attack interval = cooldown / (1 + 0.01 x AGI + `Isx1` sum): bare 2.20 / 1.22 = 1.803 s vs 1.800 s measured,
  geared 2.20 / 1.33 = 1.654 s vs 1.650 s (5 swings each).
- Confirmed: armor reduction 0.06 x armor / (1 + 0.06 x armor): armor 2 shows 10.71 %, a 200 physical `Damage.deal` hit
  lost 125 at armor 2 and 140 at armor 0 (1 - 125/140 = 10.71 %). The 140 of 200 holds the hero defense type and
  difficulty factors, which the panel leaves out on purpose.
- `BlzFrameGetText` returns the text with its colour codes (`|cff40ff4066|r`).
- The typeless `BUTTON` on `ORIGIN_FRAME_GAME_UI` over the console wall draws above the console art, and `BlzFrameClick`
  on it and on the close button toggles / closes the panel. A real mouse click is not checked.
- Not a stat panel fault: painting the fake player board a second time in one game (the board already painted by a
  fake, restored, then repainted with 6 or 7 rows) crashed the game (`EXC_BAD_ACCESS` at address 0) at
  `MultiboardDisplay` / the next frame, five runs out of five, also with the panel closed and with the board minimized first. The
  first fake paint (`board_screenshot`) never crashed; the real board changes its row count only at build. So
  `stat_panel_full` is captured inside `board_screenshot`, which paints once.

### Item refactor and Block (2026-12-08, run in game on macOS)
Settled by `ir_*`, the item table tests, `cs_block_*`, `cs_wolf_dodge_stat`, `stat_panel_block_and_dodge_passives` and
the A01B / A2U4 balance tests (G8 run):
- Confirmed: the new bonus abilities work on a hero: `A3R0` (`AIx4` copy) +2 STR +2 AGI on `I00G`, `A3R1` +20 AGI on
  `I516`, `A3R2` (`AIrm` copy, `Imrp` 3) on `I03F`: panel MP/s 7.24, measured 7.25 over 3 s at level 35.
- Confirmed: an item with an empty `iabi` (`I515`) carries no ability and raises no error; `BlzGetItemAbilityByIndex` past
  the last ability returns nil (the count equals the ability list on all 54 items); `BlzGetItemExtendedTooltip` returns the
  `utub` text, and its percent lines equal the `item_stats.lua` values on every item.
- Confirmed: each of the 54 items gives exactly its catalogue line on a hero and nothing is left after the drop; a save
  with `I03A`, `I504`, `I518` loads back with the same seven combat stats.
- Confirmed: Block by the stat rule: Druid Armour 2 took a 63.1 hit to 51.6 (11.5 = `HeroPassives.druidBlock`), Bear-mode
  Primal Balance 63.1 to 21.4 (41.75), the floor 3 holds, a dodged attack is never blocked, a skill is never blocked.
  The wolf's 12 % adds to item dodge (0.62) and the avoid rule caps it at 0.50; it floats the common "Dodge". A tier-2
  `H00X` at level 45 with its skills granted starts in Bear mode.
- Text tags: a "Block" tag and the reduced number of the same hit, both from `CreateTextTagUnitBJ` at z offset 0, start at
  the same left edge (the number's digit sat inside the "B", capture `block_tag`); the Block tag now starts at z offset 50
  and both rise at about the same speed, so it stays above the number.

### Item refactor 2 (2026-12-08, G9b game-lane run on macOS)
Settled by the `ir_*` / `ir2_*` tests and the changed item tables (first `--only` run 50/50, no Lua errors):
- Confirmed: the `AIs2` copies give attack speed like `AIsx`: `I501` + `I517` + `I00L` (`A02I` twice, `A06B`) on a level 50
  `H001`, attack interval 1.419 s on the panel, 1.425 s measured over 7 swings.
- Confirmed: the `AIrm` copies multiply the whole mana rate by `1 + Imrp`: `A3VA` x1.402, `A3VB` x1.498, `A3VC` x1.750,
  `A3R2` x4.007 (measured over 3 s with and without the ability); Mourning Weave 3 (`A5IM` 1.5 on top of `I513`'s 3.0) MP/s
  17.87 on the panel, 17.86 measured; `I513` + `I512` MP/s 9.00 / 9.01, HP/s 21.77 / 21.76.
- Confirmed: `Arel` 12 / 15 / 18 / 20 is flat health per second: `I033` +11.99, `I590` +14.99, `I530` +17.99, `I512`
  +20.04 HP/s measured.
- Confirmed: `A5IK` gives +200 Health at Gravewatch Bulwark 3 and `A5IJ` is gone (`ir2_set_tiers`); the set buff tooltip
  reads "3 items: +12 Strength, +200 Health" (capture `items2_set_gravewatch3`).
- Confirmed: `A3V0` +8 Damage raised a 14 hit to 23 (raw damage 14 -> 23); `A3V3`-`A3V7` and `A3V9` give their attribute, armor,
  mana and move speed on the hero.
- `I01O` with its use `A03H` first in `iabi` (`APmr`, `atar` self) keeps its bonuses (+6 Intelligence, +50 Mana) and its
  use: `UnitUseItem` casts it, starts the 60 s cooldown and keeps the item; on an invulnerable hero it restores nothing
  (`atar` lacks invulnerable; full run: mana 0 -> 0.2), so `ir2_use_ability_first_in_list` makes the hero vulnerable.
- The engine gives `H00H` armor -0.0 at level 50; the stat panel printed "-0" (now 0, `StatPanelRules`).

### Boss uniques: item actives on `ANcl` (2026-12-08, G9 game-lane run on macOS)
Built without a game (`game_systems.md` "Equipment"), then run: `bu_*` (`autotest/tests/boss_uniques.lua`,
`boss_uniques_game.lua`) and `bs_cospar_sabre_*` all green, no Lua errors.
- Confirmed: an `ANcl` copy with `aite` 1, `aher` 0 works as an item active on items of class Charged (`I597`, `I59B`),
  Permanent (`I599`) and PowerUp (`I02P`) with `iusa` 1 and `icid` = the ability; the tooltip shows "This item can be
  used"; a use consumes nothing. The order strings `devour` (unit), `stampede` (no target), `web` (unit) and `volcano`
  (point, Ncl3 1 without the targeting image) all cast, and `EVENT_PLAYER_UNIT_SPELL_EFFECT` fires for the hero with
  `GetSpellTargetUnit` / `GetSpellTargetX/Y`. No fallback was needed.
- `UnitUseItem` and `UnitUseItemTarget` cast them and return true. `UnitUseItemPoint` casts `A3U6` (the hero dashes) but
  returns false every time (`FACT unit_use_item_point_ancl = false`, `bu_orb_point_use_native`); a direct
  `IssuePointOrder(hero, "volcano", ...)` on the item ability does nothing. Tests check the effect, never that return value.
- A real player's use: `bu_duel_real_click` (registered only when `--only` names it: without the watcher it cannot pass) left-clicks inventory slot 0 with `cliclick` (UI point 0.53, 0.11), the
  target cursor appears, a click on a footman at the camera centre (0.40, 0.30) starts the Duel and the 30 s cooldown.
- Confirmed: `BlzStartUnitAbilityCooldown` / `BlzEndUnitAbilityCooldown` / `BlzGetUnitAbilityCooldownRemaining` work on an
  item ability of a unit (Duel 4.0 s and Roar 30.0 s read back within 0.6 s); with the script mirror a drop and pickup keep
  the cooldown (> 2 s left after a 0.5 s drop) and a pet's use never starts one.
- Confirmed: `IssueTargetOrderById(u, 851983, hero)` re-issued every second keeps Neutral Hostile footmen on the hero
  (order 851983 0.2 s after the roar on all three; a boss stand-in is left alone). A unit that cannot path to the hero
  drops the order at once (order 0): the first run failed only because the test spot (3500, -10000) has forest 50 east
  of it; the tests now stand at (2800, -10000), open for 600 around.
- Confirmed: Bloodlust through `UnitDeltas` `attackCooldown` on another player's hero: `BlzGetUnitAttackCooldown` reads
  base + delta at once and the base back after the move, the run-out and the drop.
- The Arcane Step bar entry has a duration and leaves on the next buff bar poll (up to 0.25 s after the window ends).

### G10: GS on Value Points, Grif's name, item tints, crit pop, cast mana, panel borders (2026-12-08, game-lane run on macOS)
- `Clock.now()` reads `TimerGetElapsed` of one 1e6 s timer; timer reals are 32-bit, so at that size elapsed time moves in
  steps of exactly 1/16 s (float32 ulp between 2^19 and 2^20). Seen: `cast_bar_draw_rate` counted 16 bar updates a second
  on a 1/60 s timer, `cast_mana_burned_fails` failed "0.062 s" after the burn, crit pops sampled their curve at 0.0625 s.
  `Clock.fine()` (one periodic 1024 s timer plus a wrap counter) is precise to well under a millisecond; the cast bar and
  `CritPop` use it (`cast_bar_draw_rate` 60 updates a second, crit peak 1.35). Every other `Clock.now` user still has the
  1/16 s step (`backlog.md`).
- Cast mana (`cast_mana_*`, `cast_interrupt_*`, `cast_t1_*`, `cast_t2_*`, all green): the engine takes the mana before the
  `SPELL_EFFECT` handlers on every `Cast` skill run (fixture, the seven tier-1 and seven tier-2 ones): an interrupted cast
  ends with mana at or above the start (500 -> 502.2..503.1 with regeneration), a finished one pays the cost once
  (`cast_mana_charged_at_finish`: 38.49 of 40 with regeneration during the cast), never twice. `A3K4` `manaburn` from a
  dummy at 150 lands and fails the cast with reason `mana`. Capture `cast_bar_mid` (gold fill, "Cast fixture 0.5") and
  `cast_bar_no_mana` (red fill, "Not enough mana"). A dip of the mana bar at the cast start was not looked for on screen.
- Item tint: `BlzGetItemIntegerField(ITEM_IF_TINTING_COLOR_RED/GREEN/BLUE/ALPHA)` reads the object data tint
  (`I006` 255,255,255; `I000` 110,255,110; `I03N` 90,160,255; `I598` 255,150,40; alpha 255). The tint shows on the
  ground model (`item_tint_tiers`: white, green, blue and orange chests, model detail kept). Inventory icons and shop
  buttons were not captured (icons are textures; expected untinted).
- Grif's unit name `|cFF6B8E23Grif|r|n|cff999999The Fallen Tree|r` reads back unchanged from `GetUnitName`; the unit panel of
  the selected Grif shows only the first line, "Grif" in olive (capture `grif_name`), as for Amatista's two-line name.
  Balar's object data name lacks its `|r` after "Balar" (`|cFF982803Balar|n|cFF999999Ice Berserk`).
- fdf (panel border): a `BACKDROP` template with `DecorateFileNames` takes string-table keys only: a literal path as
  `BackdropBackground` then draws a solid green fill; without `DecorateFileNames`, literal paths with single backslashes
  load (`UI\Widgets\ToolTips\Human\human-tooltip-border.blp`, `war3mapImported\RestoriaClear.blp`), doubled ones
  (`\\`) load nothing (green fill, no edge). A `BACKDROP` with an edge and no background draws a green fill too.
  `BlzFrameSetTexture` on a templated backdrop replaces its background and drops its edge. An 8x8 BLP1 (palette, 8-bit
  alpha, all zero, mipmaps to 1x1) written by script draws fully transparent.

### Caster rebalance: filler cooldowns (2026-12-09, run in game on macOS, branch `feat/caster-rebalance`)
- Probe F1 (`fact_start_cooldown_override`, fixture `A3C1` on `H001`, object cooldown 10 s, `Cast` cast 1.0 s):
  `BlzStartUnitAbilityCooldown` called inside the `Cast` start (the `SPELL_EFFECT` handler, after the engine has started
  the object cooldown) replaces it both ways: 10.00 -> 1.00 and 10.00 -> 15.00, read back at once with
  `BlzGetUnitAbilityCooldownRemaining`. The same order 0.4 s into the cast returns false and the cast goes on (same
  state, order still the channel's, result `done` after 1.0 s); at the landing 0.00 is left and the next press is
  accepted; with 15 s, 14.0 is left at the landing. No fallback was needed. Fallback probe
  (`fact_set_cooldown_in_channel`): `BlzSetUnitAbilityCooldown(u, id, 0, 1.3)` inside `SPELL_CHANNEL` makes the
  cooldown the engine starts at the effect 1.30.
- `Cast` ends a filler's cooldown at the landing as well (`BlzEndUnitAbilityCooldown`): `Clock.now` moves in 1/16 s
  steps, so a deadline can be met up to a step before the restarted cooldown runs out, which would refuse a press made
  right at the landing. `caster_filler_chain`: five Ice Magic casts, each ordered as soon as the one before landed, took
  10.04 s against 5 x (cast point 0.5 + 1.5) = 10.00, cooldown left at every landing 0, no interrupt; a press during the
  second cast was refused and the cast landed.
- `Stats` counts only for a player's hero (`udg_HeroPlayer`); a test that gives a unit Casting Speed through a source
  must stand it in as the player's hero (`caster_filler_casting_speed`, `overlord_siphon_casting_speed`). Measured: Ice Magic
  at +25 % cast 1.200 s with 1.200 s cooldown at the start, at +80 % (capped) 1.000 / 1.000 s; Soul Siphon at +25 % first to
  8th pulse 2.80 s (7 x 0.4), cooldown 2.78 s after the first pulse. The cap is gone since 2026-12-10: the test now
  checks +80 / +100 / +400 % uncapped (0.833 / 0.75 / 0.3 s) and `overlord_siphon_high_speed` the pulses at +300 %
  (both pass in game, G14 full suite 2026-12-10).
- Soul Siphon (`ANdr`) is not a `Cast` skill: its cooldown is restarted at the effect to 8 x the pulse and ended at the
  8th pulse, when the Overlord is ordered to `stop` (order 0 right after; the stock channel runs 4.25 s). With no Casting
  Speed the cooldown read 3.48 s after the first pulse (4.0 - 0.5), first to 8th pulse 3.50 s.
- The crowd-control lock (`caster_filler_cc_lock`, lock shortened to 4 s, casts at half time): Magic of Darkness, Storm
  Magic and Thornbind each cast their dummy stun or root on the first cast, not on the next two at the same target, on
  another target at once, and again on the first target after the lock.

### G11a: hero stat identity, spellbooks and hawk, drops and stones (2026-12-10, game-lane run on macOS)
- Hero stats (`hero_stats_*`, 29 heroes at two levels each): naked `BlzGetUnitArmor` equals `udef` whatever the AGI (no
  AGI armour on this map, Archer `H00I` at 67 AGI reads 0.00, sometimes printed `-0.00`); `GetUnitDefaultMoveSpeed`
  equals `umvs` (Rider 280, Defender 230); `BlzGetUnitMaxMana` = `umpm` + 5 x INT (Warlock `H00J` 425 at INT 65 with
  `umpm` 100).
- Sniper hawk: `KillUnit` on the test Sniper kills it and dismisses the hawk at once; `ReviveHero` at a remote spot plus
  `Respawn.revived` brings it back; the next hawk stays at the Sniper (0 from it) and never goes for the enemy remembered
  from before the death.
- Enhancement Stones: a `rat3`-based stone is created with 1 charge, `ItemStack` limit 5 holds for `I020`, `I5E2`,
  `I5E3`; the stock icons `BTNManaStone` / `BTNSoulGem` exist (CASC stores `.dds`, the `.blp` path in object data
  resolves) and draw in the inventory; `GetItemName` keeps the colour codes.

### Files and sync (save slots, 2026-12-10, single player on macOS)
- `Preloader` runs a Lua map's preload file through Jass2Lua: the text between `//!beginusercode` (or `//! beginusercode`)
  and `//!endusercode` runs as raw Lua, so a file can set `BlzSetAbilityTooltip('Amls', ...)` and the map reads the
  tooltip back right after `Preloader` returns (450 chars intact). `PreloadGenEnd` creates missing subfolders; `.txt`
  is readable. A plain JASS line `call SetPlayerName(Player(12), "...")` in the file works as a carrier too.
- `BlzSetAbilityTooltip(id, "", 0)` does nothing: an empty string never replaces the tooltip.
- A preload file whose Lua user code raises (`error(...)` in the block) crashes the game inside `Preloader`
  (EXC_BAD_ACCESS at address 0, macOS, build 24371), even under a map-side `pcall`. A hand-edited slot file that breaks
  the generated Lua can therefore crash its owner's game at the boot read; the map cannot guard against it. Not tried:
  a Lua syntax error in the block. Slot files are therefore plain JASS since `feat/save-slots-2` (carriers
  `SetPlayerName(Player(12..15), ...)`). Broken JASS in a preload file (probe `slots_broken_file_probe`, G13
  2026-12-10, macOS build 24371): a garbage line (`this is not jass`), a file without `endfunction` and a call to an
  unknown native (`call NoSuchNative(1)`) each crash the game inside `Preloader` (EXC_BAD_ACCESS at 0, the same crash as
  a raising Lua block: the file goes through Jass2Lua, so any JASS that does not convert breaks the generated Lua); an
  unclosed quote in the carrier line does not crash and sets the name to a longer text (91 chars for an 87-char
  payload, ending `) | //`), which the map reads as damaged. A file written with `PreloadGenEnd` right before the crash
  is on disk afterwards (`slots_crash_guard_probe`: the guard `reading.txt` written before the fatal read named the
  slot at the next start), and a `Preloader` of a path read while missing earlier in the game sees the new content.
- Read-once cache: a path read once in a game gives the same content on every later `Preloader`, even after
  `PreloadGenEnd` rewrote it (seen 1 s later too). A path never read reads the file as it is now (written earlier in the
  game, in `main`, or twice: the last write); a path read while the file was missing is not cached as missing.
- `BlzSendSyncData` works in single player and inside `main` (the event fires at game time 0.0); later sends arrive
  ~0.28 s after the call. Data over 255 bytes is cut to 255 and the call still returns true. `\n`, `\r`, `|`, `=`, `~`
  arrive intact.
- A shown dialog pauses a single-player game: game timers (and `AT_Wait`) stop until it closes. A dialog holds 12
  buttons on a 1249 x 845 pt window without paging.
- Save codec under the game's 32-bit Lua (codec unchanged, facts from 2026-12-10): `MASK32 = 0xFFFFFFFF` is `-1`, so
  `& MASK32` does nothing and hashes stay signed; `fnv1a` and `keystream` still agree with 64-bit Lua mod 2^32. Only the
  game takes the `hash < 0` branch of `checksumOf`, and there `WRAP` (built from the float literal `4294967296` and a
  float `^`) behaves as 439845024 instead of 2^32 mod 28^6 = 439844864: a code with a negative hash stores the
  unsigned check + 160. Pinned by `slots_codec_negative_hash_fact`: values `1, 7, 17, 1777, 4321, 14, 0, 0, 84, 3, 0,
  0, 0, 8`, twenty `0`, `93, 0` for "Tester" give `hwsa-aspg-i2xr-Vipf-EA6u-ZVHF-gMpx-n8AH-AJWG-dUyo-xTgK-ZUbw` in the
  macOS game and `...-dUyo-xTpD-ZUbw` in 64-bit plain Lua; `{1, 2, 3}` gives `hrd7-Pf2D-j` in both. The cause is an
  engine float or lexer quirk, so Windows may differ from macOS (owner check in `backlog.md`).

### Lua runtime facts
Verified in game. The block 0 facts come from `autotest/tests/engine_facts.lua` (each test logs `FACT ... = ...`; run it again after a game patch).

- WC3 Lua is 5.3 with 32-bit integers: `0xFFFFFFFF` is `-1`, integer math wraps at 2^31. Plain-Lua tests run on 64-bit Lua and miss this; anything with masks or big constants needs an in-game autotest.
- Some natives reject `nil` where JASS accepted `null` (e.g. `StringHash(nil)` throws; JASS returned 0). Handle natives do not: see the table.
- Unit life events (`TriggerRegisterUnitLifeEvent`) fire on damage, not on `SetWidgetLife`.

| Question | Observed (2026-11-28) |
|---|---|
| `RemoveItem` on a carried item fires `EVENT_PLAYER_UNIT_DROP_ITEM`? | Yes, synchronously inside `RemoveItem`; `GetManipulatedItem()` is the item. |
| `RemoveUnit` on a unit carrying an item fires drop / death? | Drop: yes. Death: no. |
| Is the item still in the inventory during its drop event? | Yes (block 2, `stats_pickup_drop`): `UnitHasItem(u, item)` is true inside the `DROP_ITEM` handler, so a slot scan there must skip the dropped item (`Stats.refresh(unit, leaving)`). |
| Triggers on the same event fire in registration order? | Yes, by event registration order, not trigger creation order (created A,B,C, registered C,A,B → C,A,B). Each trigger runs its condition and then its actions before the next trigger starts. |
| `GetTriggerEventId() == EVENT_...` in Lua? | `==` is true (and false against another event); `rawequal` is false, so the getter returns a different userdata for the same handle. Never use event handles as table keys from `GetTriggerEventId()`; compare with `==`. |
| Is `RemoveUnit` visible at once? | No (B2, `taro_respawn_rearms_phases`): in the same frame the unit still has its type id, `UnitAlive` is true and group enumeration finds it; 0.5 s later it is gone. Wait a moment before counting after a removal. |
| Do region enter/leave events fire inside `SetUnitPosition`? | No (B3, amatista tests): the arena trigger runs a moment later (well under 0.3 s), so a check right after `SetUnitPosition` still sees the old state; tests wait for the state change (`AT_WaitUntil`). |
| Handle ids recycled after `RemoveUnit` / `RemoveItem`? | Not immediately and not within 20 new handles 2 s later. Recycling waits for Lua garbage collection, which map code cannot force (`collectgarbage` is nil in WC3 Lua). |
| `IsUnitInGroup(u, nil)`, `IsUnitInGroup(nil, g)`, `GroupAddUnit(nil, u)`, `GroupAddUnit(g, nil)`, `TimerStart(nil, ...)`, `GetHandleId(nil)` throw? | None throws; they silently do nothing / return a default. Bugs with nil handles stay silent. |
| `BlzGetUnitAbilityByIndex` lists item abilities? | Yes: picking up `ratc` added its abilities to the unit list (7 → 11 entries). |
| `BlzGetUnitArmor` includes bonus armor? | Yes: H001 base 2, with Ring of Protection `rde1` 4, plus `AId5` 9. |
| `BlzGetAbilityIntegerLevelField(a, ABILITY_ILF_ATTACK_BONUS, ...)` on non-attack-bonus abilities? | Returns the ability's first data field whatever it means: H001 alone gives 6 (`AInv`, its slot count); with this map's `ratc` 606 (`AItx` 200, `AId0` 100, `A02X` 300, and `A02X` is a life bonus based on `AIl1`). `Stats.attackBonus` therefore counts only a whitelist of attack-bonus abilities (200 with `ratc`). |
| `BlzGetUnitBaseDamage` includes the primary attribute bonus? | Yes (block 1): H001 object base 5 + STR 12 × 0.5 → 11; its attacks hit base + 1d3 + 200 (`ratc`) = 212–214. |
| `BlzSetUnitBaseDamage` on a hero (2026-11-30, `fact_hero_base_damage_setter`)? | Symmetric with the getter: `set(get)` leaves `get` unchanged (H001 11 → 11), so the setter also counts the primary bonus and `UnitDeltas` `baseDamage` works on heroes (Primal Balance). The bonus is `floor(0.5 x primary)`: STR 13 / 14 read 11 / 12 on base 5. |
| `BlzSetEventDamage` after a nested `UnitDamageTarget` inside a `DAMAGED` handler? | Applies to the outer hit (outer lost the set 33, inner its own 50). |
| `BlzSetUnitIntegerField(u, UNIT_IF_DEFENSE_TYPE, n)` | Works; `n` follows the misc-data order (4 normal, 5 hero, 6 divine). |
| `UnitAddAbility` / `UnitRemoveAbility` with an id an item already gives (I01Q has A02V)? | Block 6, `sets_fact_item_ability_overlap`: item first → `UnitAddAbility` returns false (bonus stays 15), and `UnitRemoveAbility` returns true and strips the item's copy (bonus 0 while the item is still held). Unit first → picking up the item adds a second copy (bonus 30, two entries); `UnitRemoveAbility` removes one copy. Only remove abilities you added. |
| Is an item the same Lua object everywhere? | Yes (block 4, `items_object_identity`): `rawequal(GetManipulatedItem(), it)` and `rawequal(UnitItemInSlot(u, 0), it)` for an item from `CreateItem`, so tables keyed by the item object work. Never use weak keys for them: an item lying on the ground has no other Lua reference. |
| `CreateItem` with an item type the map lacks? | Returns nil (block 5, `craft_unknown_item_probe`: `IZZZ`), so `Craft.init` probes recipe rawcodes with it. |
| `UnitAddItem` with a full inventory? | The item is not added and stays where it was (block 5, `craft_full_hero_drops_result`: the craft result created at the hero's feet stays there). |
| `SetHeroLevel` fires `EVENT_PLAYER_HERO_LEVEL`? | Yes, synchronously (block 7, `profession_skill_level_requirements`: a skill unlocked by the level handler is there right after `SetHeroLevel(hero, 12)`). |
| `SetHeroLevel` on a hero with suspended XP (`SuspendHeroXP(u, true)`)? | Does nothing (2026-12-02, macOS, `fact_set_hero_level_while_xp_suspended`: level 1 -> 1). `PetSyncLevel` lifts the suspension around the change (`pet_levels_with_hero`). |
| Death Coil (`ACdc`, A01K) damage to a living enemy? | Half its "amount" field: Udc1 150 dealt 75 to a footman (block 7, `profession_warlock_a01k_cast`). |
| `EVENT_PLAYER_UNIT_USE_ITEM` on a perishable charged item (`UnitUseItem`, skill book `I02Y`, 1 charge by default)? | Block 8 probe: inside the event the charge is already used (1 → 0, 2 → 1) and the item is still in its slot; at 0 charges the engine removes it right after the handlers (a `DROP_ITEM` fires; `UnitUseItem` returns with the item gone). A refund therefore waits for a 0 s timer, or adds a charge back when charges remain. |
| `UnitDeltas` (`BlzSetUnitArmor` / `BlzSetUnitMaxHP` deltas) after items and level-ups? | Kept (2026-11-30, `fact_tier2_deltas_survive_items_and_levels`): +5 armor / +200 max HP gap unchanged after `rde1` + `prvt`, `SetHeroLevel` 10 and removing the items. |
| Stock cleave (`ANca`) after `BlzSetEventDamage` on the main hit? | Ignored (`fact_tier2_cleave_after_set_event_damage`): splash is about 0.34 of the original main hit with and without doubling it (3.6-4.2 on 10.7-12.5); splash events have `isAttack` false. Bonus damage meant for cleave targets must be dealt by script. |
| `ReviveHero` while the `Respawn` trigger sleeps? | Returns true, the hero is alive at the revive point and stays there after the sleep ends (`fact_tier2_revive_while_respawn_sleeps`). |
| `ReviveHero` on a hero with a food cost (`ufoo`)? | Fails when the player cannot supply the food (2026-12-02 probe: stock `Hpal`, food 5, player food cap 0 → `ReviveHero` returned false, hero stayed dead). This kept tier-2 heroes with the stock 5 food from reviving. Every hero type has `ufoo` 0; `profession_heroes_use_no_food` pins it, `tier2_hero_respawns_after_swap` checks the revive (passes). |
| Immolation `AEim` with `Eim2` (mana drain) set to 0 per unit? | Stays on for 13 s+ with buff `BEim`; mana only paid the activation cost (`fact_tier2_immolation_toggle`). `unimmolation` turns it off. |
| `GetUnitCurrentOrder` during a Life Drain (`ANdr`) channel? | Equals `OrderId("drain")` (852487) on every 0.5 s sample. H001 has 60 mana and `ANdr` costs more: zero the cost (`BlzSetUnitAbilityManaCost`) on test casters, or the order is rejected. |
| Tornado Slow Aura `Aasl` on a player-owned unit? | Slows enemies only (270 → 150), allies keep 270 and get no `Basl` (`fact_tier2_tornado_slow_aura_owner`). |
| `UnitRemoveBuffs(u, false, true)`? | Removes negative buffs only: `Bslo` gone, `Bblo` (creep Bloodlust `ACbl`) kept. Stock `Ainf` Inner Fire cast by a dummy never lands (it needs the Priest training upgrade); use creep abilities (`AC**`) for dummy casts. |
| Dummy `h01T` mana? | Spawns with 0 mana (max 999999 fills by regen later), so a stock spell with a mana cost is rejected right after `CreateUnit`; `DummyCast` zeroes the cost and cooldown of its level. |
| `BlzPauseUnitEx` nesting? | Counted (`fact_pause_ex_nesting`): true, true, false → still cannot move; a second false frees it. `IsUnitPaused` stays false throughout, and `PauseUnit(u, false)` does not release a `BlzPauseUnitEx` hold. Always pair true/false. |
| `BlzSetUnitFacingEx` on a paused unit (Cronk lock, Cospar wave)? | Turns it at once (2026-12-02 probe): 90 under `BlzPauseUnitEx`, 200 under `PauseUnit`, read back after 0.5 s. `BlzPauseUnitEx` also holds a hero against move orders for the pet teleport channel (`pet_teleport_channel_to_respawn_point`). |
| Creep abilities by `DummyCast` (2026-11-30, tier-2 Sorcerer)? | Creep Storm Bolt `ACtb` and copies take the order `creepthunderbolt` (`thunderbolt` is rejected), stun buff `BPSE`; `ACws` could not even be added to `h01T`. |
| Hero Silence `ANsi` by `DummyCast.point` (2026-11-30, Keeper Insect Swarm)? | The hero ability can be added to `h01T` and cast with `silence` (point). Its buff `BNsi` lands only on units that have a spell: a plain footman inside the area gets no buff (it has nothing to silence); one given `A2S6` gets `BNsi` within 0.3 s, its cast order is refused, and the buff lasts the copy's 2 s. Test silence on enemies that carry a spell. |
| Buying from a unit shop (`Apit`/`Aneu`, Neutral Passive) with `IssueNeutralImmediateOrderById`? | Rejected right after the hero is moved next to the shop; the same order about 1 s later succeeds (measured on the tier-2 mentors before they stopped selling, 2026-11-30; `tier2_mentors_placed_without_books` keeps the retry). |
| Preplaced units in this Lua map? | Created by the script (`src/generated/units.lua`, `CreateAllUnits`), not by the game from `war3mapUnits.doo`; the build generates that file from the doo (`tools/gen_placed.py`), so a unit placed in World Editor exists in game after `tools/build.py`. |
| Channel `ANcl` with a follow-through time? | `GetUnitCurrentOrder` stays the channel order whether the cast runs out or not, so `Channel.track` cannot tell; `EVENT_PLAYER_UNIT_SPELL_ENDCAST` comes at the end of the follow-through or at the interruption (Resurrection uses its time). With Ncl5 (disable other abilities) 1, script orders (`stop`, `move`) are rejected or ignored during the channel and a creep Storm Bolt on the caster did not end it; with Ncl5 0 a move order ends it. An `ANcl` with Ncl6 `channel` was rejected; give each copy a real, unused order string (`blizzard`, `resurrection`, `thunderbolt`). |
| Native casting time `acas` (2026-12-03, `fact_cast_p1_*`, A001 `acas` 1.0 on H00K; probe retired the same day when A001 moved onto `Cast`, no ability keeps an `acas`)? | Events: `SPELL_CHANNEL` at the order, `SPELL_CAST` after the casting time (1.0 s), `SPELL_EFFECT` after the hero's cast point (1.3 s); mana and cooldown are taken at the effect. A `move` or `stop` 0.3 s into the casting time ends it at once (`SPELL_ENDCAST`, no effect, no mana, no cooldown; the move is carried out, not queued). A 1 s stun 0.3 s in ends it too, then the hero re-casts by itself after the stun (new `SPELL_CHANNEL` at 1.3 s, effect at 2.6 s, mana and cooldown spent). |
| Tier-1 skills rebased onto `ANcl` (2026-12-03, `cast_t1_*`, branch `feat/cast-t1`)? | Unset fields of a Channel copy read in game: hero ability true, required level 1, level skip 0, research icon `BTNTemp` (so set `arar`), casting time 0. Orders accepted on hero copies: `charm`, `manaburn`, `drunkenhaze`, `possession`, `hex`, `controlmagic`, `transmute`, `sleep`, `magicleash`, `darkconversion`. A 0-damage copy of a hero ability (`AHtb`, `ANab`, `AEsh`) with `aher` 0 casts from `h01T` by `DummyCast` with the stock order (`thunderbolt`, `acidbomb`, `shadowstrike`) and lands its stun (B00N / B00L / `BPSE`), slow (B00J) or burn buff (B00K). A Storm Bolt stun on a footman held by `PauseUnit` was not seen (neither `UNIT_TYPE_STUNNED` nor the buff); on an unpaused one it was: test stuns on unpaused units. Before the rebase Fire Magic `A01M` (`AEsh` copy without an `acas` field) read `ABILITY_RLF_CASTING_TIME` 3.0. |
| Channel `ANcl` follow-through, what ends it (2026-12-03, `fact_cast_p2_*`, fixture `A3C1`, Ncl1 3.0, Ncl5 0, on H001)? | Order id during the hold is the channel's (`doom` 852583), 0 after the end. Mana and cooldown are taken before the `SPELL_EFFECT` handlers run (0.5 s after the order: the cast point). Natural end: `SPELL_FINISH` + `SPELL_ENDCAST` at effect + Ncl1. `SPELL_ENDCAST` at once (no `FINISH`) for: `stop` issued from a timer, `holdposition`, `move`, a 1 s creep Storm Bolt stun, silence (`A2K6`), the caster's death, `UnitUseItem` of a potion, `BlzUnitDisableAbility(u, id, true, false)` + `(false, false)`. The hold goes on for: `SetUnitX` +200 (displacement), the unit target's death, the same order again while its cooldown runs (refused). After a stun ended the hold, the hero re-casts by itself when the stun wears off if the cooldown and mana allow (`fact_cast_p2_stun_resume`, after `Cast` refunded them: new channel 1 s later); `stop` issued while stunned (order `stunned` 851973) is accepted and drops that re-cast (`fact_cast_p2_stun_stop_while_stunned`). |
| `BlzEndUnitAbilityCooldown` and a mana refund on an `ANcl` (2026-12-03, `fact_cast_p3_*`)? | Inside `SPELL_EFFECT`: cooldown 10.0 → 0.0 and `SetUnitState` mana +40 both stick (0.5 s later still 0 and full). 0.5 s into the hold after a `stop`: 9.5 → 0.0 and the same order is accepted again. Since 2026-12-08 `Cast` builds on this order (charge, then the handlers): it gives the cost back inside `SPELL_EFFECT` and charges it when the cast lands (`cast_mana_*`, green in game 2026-12-08). |
| `ABILITY_RLF_FOLLOW_THROUGH_TIME` per unit (2026-12-03, `fact_cast_p4_follow_through_per_unit`)? | `BlzSetAbilityRealLevelField(BlzGetUnitAbility(u, id), ABILITY_RLF_FOLLOW_THROUGH_TIME, 0, 1.0)` changes only that unit (another unit with the same ability keeps 3.0) and works both before the order and **inside `SPELL_CHANNEL` of the same cast** (end-cast 1.0 s after the effect instead of 3.0). `Cast` sets the hold there. |
| `SIMPLESTATUSBAR` by type without fdf/toc (2026-12-03, `fact_cast_statusbar_frame`)? | `BlzCreateFrameByType("SIMPLESTATUSBAR", name, BlzGetFrameByName("ConsoleUI", 0), "", 0)` returns a frame; `BlzFrameSetTexture` (team colour), `BlzFrameSetVertexColor`, `BlzFrameSetMinMaxValue(0, 100)`, `BlzFrameSetValue` work without a crash and `BlzFrameGetValue` reads 40 / 75 back. On screen (2026-12-03): without `BlzFrameClearAllPoints` first, `SetSize` + `SetAbsPoint` are ignored and the bar covers the whole screen; a second bar created later under the same parent drew under the first, a child of it draws over it; `ui\feedback\xpbar\human-bigbar-fill.blp` (grey, tints well), `human-xpbar-border.blp` (gold frame, as a `BACKDROP`), `buildprogressbar\human-buildprogressbar-fill.blp`, `hpbarconsole\human-healthbar-fill.blp` exist; the `STATUSBAR` + `timerbar.mdx` model bar renders blue and ignores `BlzFrameSetVertexColor`. Measured: `human-xpbar-border` looks right at 11.9:1 (the stock hero level box), its bands are 1.6 % of the width per side and 13 % of the height top and bottom, the opening is transparent and the corners outside the bevel are opaque black; `human-bigbar-fill` has black padding 1.45 % left/right and 11-12 % top/bottom; a `SIMPLESTATUSBAR` below 100 % crops its texture (does not squash it). |
| Ending a creep's Channel cast from a damage event (2026-11-30, Unholy Mending)? | `IssueImmediateOrder(u, "stop")`, both inside the damage event and on a 0 s timer after it, left the unit on the channel order (`dw_acolyte_interrupted_by_damage` failed twice). `UnitRemoveAbility` of the channel ability on a 0 s timer ends it at once, with no `SPELL_FINISH`; the module re-adds the ability on its next try. |
| Buying from a neutral shop by script (2026-11-30)? | `IssueNeutralImmediateOrderById(p, shop, item)` and `IssueNeutralTargetOrderById(p, shop, item, hero)` returned false for the old Frozen Valley vendor `n01B` (`I037`) and for `n5B0`, with the player's hero 150-200 from the shop, selected, then the shop selected, gold 20000, shop `Apit`/`Aneu` level 1. Shop stock is not checked in game; read it with `objedit get map/war3map.w3u <shop> usei`. |
| `BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, i, v)` (2026-11-30, `fact_weapon_range_setter`; grif tests)? | Index 0 does nothing. Index 1 **adds** `v - get(1)` to the effective range, which `BlzGetUnitWeaponRealField(..., 0)` reads; `get(1)` never changes (the object range of a second weapon: 700 on `n5G0`, 0 on the one-weapon `n5C6`, so there each set adds the whole value: 600 → 750 → 1350). Attacks follow the index-0 reading. Set an absolute range with `set(1, get(1) + range - get(0))` (`grif.lua` `setRange`). |
| A stock building copied as a unit (`ncap`, "Is a Building" off; 2026-12-02, owner: heroes could not hit Grif)? | The base keeps its "Targeted As" `structure`, and hero attacks here target `enemies,ground` only, so heroes cannot attack it and most spells cannot target it. `n5G0` sets `utar` `ground`, `utyp` empty (no Ancient/Mechanical) and `umvt` `foot` (`fix-bosses_w3u.json`). Unverified in game until `grif_attackable` runs. |
| A unit with a minimum attack range (`uamn`, stock `ncap` 200) and its target closer than that? | Grif (`ncap` copy, rooted with `SetUnitPropWindow(u, 0)`) 300 from a hero stood on a `move` order and never attacked, even on an explicit attack order; with `uamn` 0 it attacks (`grif_bind_spares_tank`). Likely the engine tries to step back to its minimum range and the zero propulsion window stops it. `n5G0` has `uamn` 0. |
| Stock Inner Fire `Ainf` copy cast by a hero? | Rejected until its requirement (`areq`, Priest training) is cleared (A00R and A2P2 have `areq` ""). |
| Save checksum with floats (`hash + 4294967296.0`, `% HALF ^ 6`, `math.tointeger`)? | In game `math.tointeger` returned nil for some hashes and `-save` died with a Lua error (full suite 2026-11-30, a tier-2 hero save). The codec now stays in integers; `save_codec_many_codes_round_trip` round-trips 1500 random codes in game. Keep 32-bit code free of float detours. |
| A Neutral Aggressive unit hit by an invulnerable hero? | Walks away (it cannot attack back): skill tests that need the target in place keep it paused. |
| Boss lines as text tags (2026-12-02, `Boss.say`)? | Seen on screen (2026-12-02, macOS screen capture): Taro's intro shows above and to the right of the boss (the tag's left edge is anchored at the unit). Measured 2026-12-03 with ruler tags beside ten bosses: `SetTextTagPos(t, x, y, z)` counts z from the ground; `SetTextTagPosUnit(t, u, h)` counts h from a unit-dependent point about 80-100 units above the health bar (Vulfern +250, Balar +470 over the ground); the anchor is the bottom-left of the text block (a wrapped text grows upwards); a 0.026 tag wraps at about 540 world units at the default camera, a glyph is 10-38 units wide; `SetTextTagVelocity(t, 0, 0)` on a moving tag puts it back at its start point (position = start + velocity x age); `SetTextTagVelocity(t, 0, 0.008)` rose about 13 px/s on a 2940 px wide capture. A non-permanent tag with a lifespan destroys itself; `SetTextTagVelocity(tag, 0, 0.016)` rises about 29 units/s; `SetTextTagAge(tag, lifespan)` ends a live tag early. At most 100 tags exist at once; `CreateTextTag` returning nil is tolerated. |
| `CreateImage` (`SpellAreaOfEffect.blp`) as a boss AoE circle? | Checked on screen (2026-12-02, macOS screen captures with footmen at the centre and at ±300): types 1, 2 and 3 render, **type 4 (ubersplat) shows nothing**; `SetImageColor(255, 50, 50)` tints the ring red (not dark); the ring sits at about 82 % of the image half width, so an image sized 2r drew a ring of about 0.82 r. `BossFx` uses type 2 and `IMAGE_SCALE` 1.22 (the ring then passes through the ±300 footmen), with `SetImageRenderAlways(true)` and `SetImageConstantHeight(false)`, positioned by the lower-left corner. Fallback: `BossFx.USE_IMAGES = false` (ring of special effects). |
| A model as a world-space progress bar (`AddSpecialEffect` + `BlzSetSpecialEffectTime`; 2026-12-03, macOS screen captures, `boss_cast_bar_screenshot*` and a one-off probe of three model variants at three camera distances)? | `BlzSetSpecialEffectTimeScale(e, 0)` then `BlzSetSpecialEffectTime(e, t)` freezes the effect at `t` seconds **from the start of its current sequence** (the `Birth` that plays on creation; `Birth` 1000-2000 ms, t 0.3 showed 30 %); setting `1.0 + f` (absolute frames) is not how it counts. `BlzPlaySpecialEffectWithTimeScale(e, ANIM_TYPE_BIRTH, 0.25)` animates it at a quarter speed (30 % after 1.2 s). An effect left alone plays `Birth` once and holds the last frame (full bar). In the boss captures the fill at 30 % / 70 % of the windup matched the countdown label. A billboarded helper keeps the bar facing the camera at every distance; its child bone scaled in Y grows the fill from the left. Two blended geosets on the same priority plane: the engine sometimes drew the black plate over the fill (bars right of the screen centre, all distances), fixed by putting the fill on priority plane 1. Layers with depth test on are hidden by trees and units in front; shading flags 0x40 + 0x80 (no depth test, no depth write) draw over them. A world-scaled effect keeps its screen size only if scaled with the camera distance; unit health bars shrink about as `distance^-0.44` (hb 200 / 163 / 133 px at 1000 / 1650 / 2500 on a 2940 px capture), text tags keep their size. `BlzSetSpecialEffectAlpha(e, 0)` right before `DestroyEffect` shows nothing of the `Death` sequence (capture 0.05 s after). Fog of war for effects not tested (single player; `CastBar` sets alpha 0 without vision itself). A unit's health bar is not at a fixed world height: on `H001` a bar placed at a fixed world z sat 28 px over the health bar at the default camera and 143 px at `-zoom 1000` (2940 px capture), which fits a health bar drawn about 90 px over a world point about 77 above the ground; a bar at `77 + 89 k` (k = distance / 1650) kept the same 61 px over it at both distances; `CastBar.heroPos` uses `77 + 72 k` (2026-12-03 stage 2). A second order of the same `ANcl` channel during its hold (cooldown ended by script) starts a new cast: `Cast` cancels the first and its bar goes (`cast_bar_hero_model`). |
| `AddLightningEx` / `MoveLightningEx` on a walking unit? | `SPLK` returns a handle, `MoveLightningEx` returns true on every 0.1 s tick, `DestroyLightning` true (`fact_move_lightning`). |
| `SetUnitX/Y` with pathing off on an attacking unit? | Keeps its order (851983 attack before and after) and keeps attacking (`fact_set_xy_pathing_off_keeps_target`). |
| Landed `Damage.ELEMENTAL` on a hero (H001, armor 2)? | Full from Neutral Passive (100 of 100); from Neutral Aggressive 70 = the `Difficulty` hostile damage factor for one player; `PHYSICAL` 89.3 (armor). So `Boss.LANDED` = 1.00 and boss shares land as share x Difficulty factor (`fact_elemental_landed_on_hero`). |
| Village spawn area regeneration | Units near `gg_rct_HeroSpawn1stVillage` regenerate about 200 HP/s (even Neutral Aggressive ones); measure spell damage elsewhere (the autotests use `gg_rct________________098`). The source is the invisible fountain `n00V` (`nfoh` copy, `ANre`) at (576, -9536): a 20 000 HP patient there went from 2000 to full in 5 s, so heal tests need a far spot too. |
| Life Drain (`ANdr`) copy with `Ndr1` (life drained per second) 0? | The `drain` order is refused (string and id, enemy paused or awake); any `Ndr1` > 0 is accepted, `Ndr2`/`Ndr4` do not matter. A2O1 uses 0.0001, which leaves no measurable life loss (`balance_skill_A2O1_soul_siphon`, 2026-11-30). |
| Lightning Shield (`Alsh`) on a hero? | Refused (`lightningshield`, even the stock ability on any target) until the copy's `areq` is cleared: the stock tech requirement blocks the order. Clear `areq` on every copy of a stock unit ability with a requirement. |
| Tornado Slow Aura (`Aasl`) `Slo1`/`Slo2` sign? | Signed factors: +0.25 made a 270 unit run 337.5; -0.25 slows it to 202.5. The aura works from a locust ward (`n2W2`) at the level set with `SetUnitAbilityLevel`. |
| Aura buff after its ward dies? | Still on the unit 1.5 s after the ward's death (Thunder Cloud); remove the buff by script when the zone ends. |
| `ANcl` order strings (tier-2 batch B, 2026-11-30)? | Accepted on hero copies: `earthquake`, `parasite`, `forceofnature`, `antimagicshell`, `roar`, `rainoffire`, `spiritwolf`, `doom`, `soulburn`, `starfall` (all `tier2_skills_b` tests). `Absk` on a hero casts (`berserk`) with `areq` cleared and bsk1-3 0; `AUcs` copies take Ucs1-Ucs4 as unreal; the creep Slow copy `A2N4` (`ACsw`, order `slow`, buff `Bslo`) works from `DummyCast`. |
| Rebased `ANcl` copies with a `Cast` hold (2026-12-03, `cast_t2_*`, H00U / H00T)? | Orders `flamestrike` (point, Ncl2 2, Ncl3 3) and `entanglingroots` (unit, Ncl2 1) are accepted on `ANcl` copies, so a rebase can keep the old order string. Felt by the tests: the cast runs its full time (1.50 / 2.00 s from `SPELL_EFFECT` to the finish), a `move` 0.3 s in ends it with the mana back (+2 regen) and the cooldown 0. The hero Entangling Roots `AEer` copy `A3D1` (Eer1 0) works from `DummyCast.target` on `h01T` (order `entanglingroots`): `BEer` lands within 0.6 s, the target cannot walk, and the buff is gone 2 s later once unpaused. A rebase keeps only stored fields: values World Editor had pruned as the old base's stock (A2S1 `acdn`/`aran`, A2K3 level-5 `amcs`, `abpy`, `aart`) must be set on the new base. |
| Stock art of Channel `ANcl` (2026-11-30, game's `units/abilityskin.txt` read from CASC with wc3-forge's `CascLib.dll`)? | `Casterart`, `Targetart` and `Effectart` are all `Abilities\Spells\Undead\DeathPact\DeathPactTarget.mdl` (the spiral the owner saw on tier-2 casts); a copy must set `acat`/`atat`/`aeat` itself. |
| Buff timers on a paused unit? | Stand still: entangling roots (2 s) and creep slow (2 s) were still on paused test dummies 2.5 s later and gone 2.2 s after `PauseUnit(u, false)`. Duration tests must unpause the target. |
| `SetUnitScale` and `UNIT_RF_SCALING_VALUE`? | `SetUnitScale` alone did not change what `BlzGetUnitRealField(u, UNIT_RF_SCALING_VALUE)` reads; Spirit Form writes both (reads 1.0 → 1.3). |
| Recasting an Inner Fire (`Ainf`) copy on the same target? | After a cast the hero keeps the `innerfire` order (852066); `BlzEndUnitAbilityCooldown` plus the same `IssueTargetOrder` then casts nothing until a `stop` comes first (Lifebloom stacks test). The stock buff on the target does not block it. |
| `UnitAddItem` of a second stack of a charged item the hero already holds (`I03I`, 2026-11-30)? | Merges: the held item gets the charges (4 + 9 = 13) and the new item is removed at once (`GetItemTypeId` 0, `UnitHasItem` false). |
| `KillUnit` without a killer near a hero (tier-2 quests)? | Fires the death event with no killing unit; `Tier2Quests` credits it by distance (heroes within 1500), and that works in game. |
| A scripted `smart` order on an item with a full inventory (2026-12-02, pet bag probe)? | Rejected: `IssueTargetOrder(u, "smart", item)` and `IssueTargetOrderById(u, 851971, item)` return false and fire no order event. `getitem` is accepted and fires `EVENT_UNIT_ISSUED_TARGET_ORDER` (free slot -1); `move` on the item returns true with no target-order event. A player's right-click is not reproducible by script, so `FullInventory` also takes `getitem`, and the pet test drives it with `getitem`. |
| A scripted point `smart` order on open ground (2026-12-04, `hold_move_*`)? | Carried out but reported as refused: `IssuePointOrder(u, "smart", x, y)` and `IssuePointOrderById(u, 851971, x, y)` return false while `GetUnitCurrentOrder(u)` reads 851971 right after and the unit walks; `move` returns true. Tests check the current order, not the return value. The ground east of (3500, -10000) is forest: a hero walking +X stops after about 110 (trees `ATtr` / `B000`), so movement tests use (256, -11334) south of the first village. |
| Healing potion (`AIh1` copy) on a unit at full life, or right after another healing potion? | `UnitUseItem` returns false in both cases: the engine refuses a heal at full life, and every `AIh1` copy shares the 20 s cooldown group of `AIh1` (I017 then I56A on the pet: 20.0 s left). `UnitResetCooldown` does not clear it; `BlzEndUnitAbilityCooldown(u, <item ability>)` does. The pet's life follows the hero's percentage every 0.5 s unless the hero is under 5 %. |
| Text frame `BlzCreateFrameByType("TEXT", ...)` with `BlzFrameSetFont(f, "Fonts\\FRIZQT__.TTF", 0.028, 0)` (zone titles)? | Renders (screen capture, 2026-12-02): a light-blue `|cff66ccff` title a little larger than chat text, found by `BlzGetFrameByName("RestoriaZoneTitle", 0)`, visible, text as set. Corrected 2026-12-03 (probe frames on one screen): `BlzFrameSetFont` does not change the size at all (0.020, 0.036, 0.048, 0.060 and the fonts `BLQ55Web.ttf`, `dfst-m3u.ttf`, `Nim_____.ttf` all render the same default serif), nor do its flags 1/2/4/8; `BlzFrameSetScale` does scale the text (1.4, 2.0) when the frame is placed with `BlzFrameSetPoint` on an unscaled anchor frame (an absolute point on a scaled frame moves it); `BlzCreateFrame("EscMenuTitleTextTemplate", ...)` returns nil, a TEXT by type inheriting it renders the default size. |
| Colour codes in dialog buttons (`DialogAddButton(d, "|cff66ccffMiddlestone|r", 0)`)? | Shown light blue (screen capture, 2026-12-02); a plain button stays gold. A dialog pauses a single-player game: test timers stop until it is hidden. |
| `BlzSetUnitName` / `BlzSetHeroProperName` on quest givers? | Work: `npn5` reads "Spirit Warden" by `GetUnitName`, the hero `Efur` reads "Watch Keeper" by `GetHeroProperName` (its `GetUnitName` stays the type name). |
| Physical script damage on shredded armor? | Negative armor raises it as usual: the hawk's 31.0 hit lands 32.9 at armor -1 (`Damage.deal` `PHYSICAL`). |
| An ability with `areq` on an unresearched custom upgrade, added to a hero by `UnitAddAbility` (tier-2 ultimate lock, `fact_ult_requirement_lock`, 2026-11-30)? | Locked: the `berserk` order of the `Absk` copy A2D6 is refused and no buff comes. `SetPlayerTechResearched(p, R2U0, 1)` unlocks it at once (cast, buff `B2D2`); `BlzDecPlayerTechResearched(p, R2U0, 1)` brings the tech count back to 0 and the order is refused again. A screen capture of the command card shows the button dark while locked and bright after the research. The lock is per player, not per unit. `BlzUnitDisableAbility(u, id, true, false)` also refuses the order and `(false, false)` restores it (the fallback, unused). |
| Bladestorm `AOww` copy with Oww1 (damage per second) 0 and Oww2 (magic damage reduction) 0 (2026-11-30, `balance_skill_A2R4_whirlwind`)? | The hero is `UNIT_TYPE_MAGIC_IMMUNE` during the spin: `Damage.deal` ELEMENTAL fires no damage event, PHYSICAL lands (100 → 62.5 on that hero's armor). He walks on a move order during the spin (68 in 1 s). `GetUnitAbilityLevel(hero, 'BOww')` read 0. No stock damage events with Oww1 0. |
| Creep Bloodlust (`ACbl` copy) from `DummyCast` on an invulnerable hero? | Not applied (no buff); on a vulnerable hero and a footman it lands (War Drums). |
| Hero attributes from object data (profession stat template, `hero_stats_*`, 2026-12-03)? | `GetHeroStr/Agi/Int(h, false)` = `floor(base + gain x (level - 1))` after `SetHeroLevel` (e.g. `H00B` level 10: 21 + 9 x 1.0 = 30, 14 + 6.75 -> 20, 9 + 4.5 -> 13). |
| Max life and mana per attribute with this map's `war3mapMisc.txt` (`StrHitPointBonus` 15, `IntManaBonus` 5)? | Max HP = `uhpm` + 15 x STR (with bonus): `uhpm` 1 gives 451 at STR 30. Max mana = `umpm` + 5 x INT: heroes with `umpm` unset have no base mana (150 at INT 30, 160 at INT 32); only the Wrath's `umpm` 60 adds to it (220 at INT 32). |
| Item stat bonus across the tier-2 swap (`Professions.swap`, `hero_stats_tier2_swap`)? | Carried exactly once: `I03E` adds +8 to each stat before and after (rider at 40: 60/43/28 -> 79/49/32, with the item 68/51/36 -> 87/57/40). |
| Item abilities `AId5` / `Arel` copies on new items (quest-leftovers, 2026-12-03, `bc_reward_items_level_and_stats`)? | `A580` (`AId5`, `Idef` 5) adds exactly +5 armor on `I588`; `A581` (`Arel`, `Ihpr` stored as an integer, read with `ConvertAbilityIntegerLevelField`) regenerates 2.0 HP/s on `I58D` (6.14 vs 2.14 over 2 s with the ability removed). The village fountain `n00V` (`ANre`) heals around `gg_rct_HeroSpawn1stVillage` by far more than item regeneration, so regeneration is measured away from it. |
| Two item move speed bonuses (`AIms` copies with different ids) on one hero (Bandit sets, measured 2026-12-03, `bs_set_highwayman`)? | They do not add up, the highest counts: with the Softsteps' `A078` (`Imvb` 5) and the Highwayman's 3-piece `A598` (`Imvb` 8) the hero is +8; removing `A598` drops the speed by exactly 3. Another move speed item above +5 would swallow the set's +3. |
| Set tooltip aura (`AHad` copy, targets `self`, inside an `Aspb` spellbook disabled by `SetPlayerAbilityAvailable`) on an invulnerable hero (2026-12-03 probe)? | No buff: a self-only aura skips an invulnerable unit (old sets `A5IR` and new `A599` alike, in or out of the book). Vulnerable, the buff shows within 2 s at every book level and stays when the hero turns invulnerable afterwards. Autotests that read a set buff make the hero vulnerable. |
| Item regeneration `A593` (`Arel`, `Ihpr` 6) and attack speed `A597` (Bandit sets, 2026-12-03)? | `A593` regenerates 6.0 HP/s (18.98 vs 6.99 over 2 s with it removed, out in the open at (3500, -10000)); `A597` reads `Isx1` 0.04 on the hero (attack rate itself not measured). |
| Item evasion `A59L` (`AIev`, `Eev1` 0.10, Cospar's Gilded Sabre `I597`; replaced by the scripted `parry` stat and deleted 2026-12-07) on a hero, and its +3 % attack speed `A060` (2026-12-07, `bs_cospar_sabre_evasion`, `bs_cospar_sabre_stats`)? | Evasion works on the hero: six stock footmen (`hfoo`, attack cooldown 0.3, damage point and backswing 0.1) on a level 35 `H001` at (3500, -10000) missed 63 and 71 of 600 swings (10.5 % and 11.8 %, two runs); without the Sabre 0 of 161 and 0 of 159. An evaded attack raises no damage event at all (0 zero-damage events): misses are counted as `EVENT_PLAYER_UNIT_ATTACKED` swings (registered for the owner of the attacked unit, not the attacker's) minus damage events. `BlzGetUnitAttackCooldown(hero, 0)` reads 2.2 before and after the Sabre: it returns the base cooldown, item attack speed does not change it, so `A060` is pinned by its `Isx1` 0.03 only (attack rate not measured). |
| Boss-only copies `A3K0`-`A3K8` of stock creep spells with a cooldown and no mana cost (2026-12-03, `boss_spell_cooldowns`, `boss_bloodlust_no_recast`)? | On the bosses with the cooldown set (`BlzGetUnitAbilityCooldown`) and mana cost 0. The placed Taro'zulag casts `A3K0` on an `IssueTargetOrder(boss, "bloodlust", boss)` (spell effect event), its cooldown then reads 14-15 s, and no second cast came by 17.5 s. Whether the creep AI casts the copies by itself and whether `bloodluston` turns autocast on is not shown by the test (the buff still holds at 17.5 s). |
| Script damage from a boss windup on the level-1 test hero? | Balar's Avalanche (`avalancheTotal` 1000) kills it; the hero stays dead for the next boss test. Boss windup tests set `BT_GuardAll`. |
| Charged quest item on a `rat3` base with `iuse` 1 (`I587` Black Powder)? | Drops with 1 charge, stacks by the default limit (20 + 10 gives 25 and 5), and `QuestKit` drops it only while its collect quest is active. |
| Which stock data does a custom map see (`hero_attack_data_matches_stock`, 2026-12-03)? | The base `units/*.slk` plus the `_balance/custom_v1.w3mod` layer: `Hblm` reads cast point / backswing 0.3 / 2.4 (base table 0.5 / 1.0), `hmpr` cast point 0.5. Read stock values with `tools/stock_units.py`, which applies the layer. |
| Attack backswing longer than cooldown minus damage point? | Trimmed: The Captain `hcth` (point 0.5, backswing 0.5, cooldown 1.0) reads backswing 0.49 through `UNIT_WEAPON_RF_ATTACK_BACKSWING_POINT`. |
| Delay from `EVENT_PLAYER_UNIT_ATTACKED` to the attack's damage (`hero_attack_data_in_game`, AGI 0)? | Melee: the damage point (Berserk 0.33 → 0.31 s). Ranged: damage point + flight (Sniper 0.72 + 500 / 900 → 1.19 s). |
| Attack swings counted by `EVENT_PLAYER_UNIT_ATTACKED` against a target walking out of range? | Not all become shots: the hero chases and drops some started swings (Sniper, range 600: 4 starts, 3 hits, with homing on and off alike). With range 2500 every swing landed (4 of 4, homing on). Whether a non-homing arrow can miss was not isolated; profession heroes keep homing on. |
| A panel of frames by type without fdf/toc (boss damage meter, 2026-12-04, `boss_meter_*` on macOS)? | Works as built: `SIMPLESTATUSBAR` plate and share bars under `ConsoleUI`, `TEXT` and `FRAME` on `ORIGIN_FRAME_GAME_UI` over them (captures `boss_meter.png`, `boss_meter_full.png`). Confirmed: a typeless `BUTTON` with a `BACKDROP` child (`BlzFrameSetAllPoints`) shows the `BTNCancel` icon, and `BlzFrameClick` on it fires its `FRAMEEVENT_CONTROL_CLICK` trigger (`boss_meter_close_button`); `BlzFrameIsVisible` reads a `SIMPLESTATUSBAR` correctly both ways; `BlzFrameSetAlpha(plate, 210)` leaves it see-through; `BlzFrameSetSize` on a frame anchored by one `TOPRIGHT` abs point keeps that corner (4-row and 8-row plates share the top and right edge). The default `TEXT` size fits the 0.0135 row pitch with no overlap. Not shown: whether the plate swallows a real right-click on the world under it. |
| What does `GetUnitMoveSpeed` read (collected 2026-12-07 from passing tests)? | The live speed: a native 30 % slow reads default x 0.70 (`balance_skill_A2E5_maelstrom`, `balance_skill_A2M4_requiem`), an `AIms` item bonus is included (`bs_set_highwayman`). So read, add, `SetUnitMoveSpeed` bakes slows and items into the base; `UnitDeltas` counts `moveSpeed` from `GetUnitDefaultMoveSpeed`. Confirmed 2026-12-07 (`tier2_soul_warden_leap_keeps_move_speed`, every 0.1 s through three leaps per mode): `SetUnitMoveSpeed` sets the base that slows apply on (Wolf Spirit Form 250 + 37.5 = 287.5 live; under `Aslo` 150; 287.5 again when the slow is removed), `GetUnitDefaultMoveSpeed` stays the type's 250 throughout, and the live speed under the leap's `BlzPauseUnitEx` hold reads unchanged; after the leaps it equals the speed before in all four modes. |
| Does `IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY)` see a closed gate (`LTg3`, `ITg2`, `DTg3`) and placed pathing blockers (`YTpb`, `YTpc`)? | **No** (2026-12-07, `tier2_soul_warden_leap_stops_at_blockers` on macOS): 0 of 8 lines through each closed gate read blocked, and 0 of the tried placed blockers (3333 placed). An item moved there by `SetItemPosition` is pushed aside: 93 / 68 / 93 units at the closed gates' centres, 0 with the gates open. `Dash.walkable` is that check (terrain first, then one hidden probe item, other items in a 128 box hidden while it probes, pushed more than 10 = blocked); with it 6 / 7 / 4 lines through the closed gates and every tried blocker read blocked, and Spirit Leap landed short of each. `Dash.stopIndex` samples every 16 between path points (a blocker is about 32 wide). `BossGeo.reach` and Cronk's leap still use `IsTerrainPathable` (backlog). |
| Stock click confirmation model (2026-12-04, read from the game's CASC with `libcasc.dylib`, not yet seen in game; hold-to-move arrows)? | `UI\war3skins.txt` `TargetPointConfirm=UI\Feedback\Confirmation\Confirmation.mdl`. The `.mdx` has one sequence, `Stand`, frames 33-600, non-looping, no `Birth` or `Death`; texture `Textures\RallyArrow2.blp`; three bones fly the arrows in and shrink them to 0.41 by frame 600, geoset alpha stays 1 until frame 1100. No move tint is in the data (`MiscData.txt` `[TargetingColors]` has only `TargetLightColor=180,0,255,0` ARGB), so `HoldMove` tints it 0,255,0. Assumed, unverified: the effect sits on the ground without `BlzSetSpecialEffectZ`, an empty model path on other clients draws nothing, and the effect holds the last `Stand` frame if left alive (so `HoldMove` hides and destroys it at 0.55 s). |
| Quest item text changed after accept, and a collect count a frame after the pickup (2026-12-07, `QuestKit` progress)? | Count: a 0 s timer after the pickup sees the merged stack with the summed charges (`bc_quest_collect_progress`, 2026-12-07). But a pickup that merges into a stack never reached the timer: the stack library (`ItemStack.stackItems`) removes the merged item inside its own `PICKUP_ITEM` handler, which runs first, so the quest's handler read type 0; the removal's `DROP_ITEM` comes before with the type and the stack library's drop flag off, and `QuestKit` takes the type from it. Not shown: the F9 line itself (`QuestItemSetDescription`), assumed. |
| `AddHeroXP(hero, xp, false)` for a kill and for a reward (2026-12-07, `exp_kill_one_text`, `exp_reward_levels_hero`)? | A creep kill grants XP once: the scripted grant (9) is all the hero gained, so the engine's own kill XP does not arrive on top, and one `+N Exp` tag shows per grant. A reward of 500 XP from level 1 reaches level 4 and fires **one** `EVENT_UNIT_HERO_LEVEL`, not one per level; every level handler of the map reads the level, so nothing is skipped. The level-up effect plays once from `ExpGold.grant`. Not shown: the level-up sound (owner). |
| `SetWidgetLife` on an item (the required level is the item's life)? | Capped at the item's max life (`ihtp`): `I00G` (max 5) set to 7 reads 5 (2026-12-07, pet tests). Test items for a level above 5 need a type with a higher max life (`I00J`, 10). |
| `CreateItem` charges (2026-12-07, `boss_drops_stacks_and_announce`)? | Gold Coin `I029` (base `gold`) comes with 1 charge and `IsItemPowerup` true; a `rat3` resource (`I01F`) with 1 charge and false. `Drops.spawn` makes powerups one item per count (a coin with 4 charges paid one pickup), charged items one stack. |
| `IsUnitSelected` right after `SelectUnitForPlayerSingle`? | Not within 0.1 s; true within the next poll of a 1 s wait (2026-12-07, every tier-2 mentor; the mentors without `Apit`/`Aneu` and `usei` stay selectable). |
| Boss loot participants on a real kill (2026-12-07, `boss_drops_participants_from_damage`)? | The boss damage meter rows are still there when the `Drops` death handler runs: a fight with Player(0)'s hero and a Player(1) footman hitting Vulfern rolled for 2. `GetPlayerController(Player(1))` is `MAP_CONTROL_USER` for an empty user slot in single player. |
| Unit mana (2026-12-07, `unit_mana_*`, `boss_no_mana`)? | A unit made by `CreateUnit` or respawned starts at its type's initial mana (full where object data keeps initial = max); a type with max mana 0 raises no Lua error where code reads its mana; kill XP leaves the hero's mana as it was. |

### YDLOC "local variables"
YDWE GUI locals live in `YDLOC`. Each trigger run bumps a per-trigger counter and uses
`GetHandleId(trigger) * step` as the parent key; hex child keys are hashes of local names.
From `heroes/spells/shaman.lua`:

```lua
local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
ydl_localvar_step = ydl_localvar_step + 3
SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
-- ... LoadUnitHandle(YDLOC, <same parent>, 0xC303079D) ...
FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
```

Timer callbacks use `GetHandleId(GetExpiredTimer())` as the parent instead (`heroes/spells/elf.lua:41`).
To read a trigger, mentally rename keys to locals; same hash = same local name across files
(table of common keys in `ai_docs/systems/heroes.md`).

### vJASS struct dispatch (s__ / sc__ / sa__ / st__)
Structs are parallel arrays indexed by an integer `this` (`s__<Struct>_<field>[this]`), methods are
`s__<Struct>_<method>(this, ...)`. When a method is called before its definition in vJASS, JassHelper
emits a trampoline: `sc__` writes args to `f__arg_*`, `TriggerEvaluate(st__...)` runs the `sa__`
condition, which calls the real `s__` and writes `f__result_*`. Example (Bag):

```lua
function sc__Bag_getCurrentBag(u)            -- libs/inventory/bag.lua
	f__arg_unit1 = u
	TriggerEvaluate(st__Bag_getCurrentBag)   -- trigger built in jasshelper__initstructs
	return f__result_integer
end
function sa__Bag_getCurrentBag()             -- generated/jasshelper_init.lua
	f__result_integer = s__Bag_getCurrentBag(f__arg_unit1)
	return true
end
```

In Lua `sc__X(...)` is equivalent to `s__X(...)`; calling `s__` directly is safe. `s__X__staticgetindex`
/ `__getindex` / `__setindex` are vJASS `[]` operators; `s__X__get_<p>` / `__set_<p>` are properties.
`si__<Struct>` = typeid, `__jarray(default)` = JASS array with default value.

## Suspicious code

Inherited = same in the original `war3map.j`. Not fixed.

1. ~~Two unit indexers fight over custom value.~~ Fixed: custom value is owned by UnitDex alone; the PK
   damage engine and its indexer were removed in block 1.
2. **Test commands are live for every human player** (`libs/pk/map_init.lua:149-166`): gold, levels,
   kill, invulnerability, spawn by rawcode, and `FOG_OF_WAR_VISIBLE` over the whole map started for
   everyone (line 156-157); the "Dont forget turn off before map release" banner shows at start. Inherited.
3. **`-ci`/`-cu` desync** (`libs/pk/test_commands.lua:214-216, 319-322`): `cameraX/Y` are only read for
   the local player, other clients use 0,0, then `CreateItem/CreateUnit` runs on all clients. Inherited.
4. **`-getname` sets gold to 0** (`test_commands.lua:272` vs `316`): the `-g` prefix branch matches
   first. `(s == "-clear") and (s ~= "-с")` at 300 has a dead second clause. Inherited.
5. ~~PK damage engine uses nil handles~~ and 6. ~~`StringHash(nil)`~~: the PK engine was removed in block 1.
7. **Infinite loop risk** (`libs/inventory/inventory.lua:913`): `slotOrigin` search has no upper bound.
   In JASS the op limit killed the thread; in Lua it freezes the game if the targeted item is not in
   the unit's inventory. Inherited loop.
8. **YDLOC step never shrinks**: every run adds 3 (`0xCFDE6C76`), so `GetHandleId(trig) * step` passes
   2^31 after roughly 700 runs of one trigger (the damage printer used to run per hit; it no longer uses YDLOC). JASS wrapped
   int32; Lua uses 64-bit integers and how natives narrow them is unverified.
9. **Dead systems still initialised**: ~~the heal printer's `udg_UnitIndexEvent`/`udg_DeathEvent`/`udg_DamageEvent` watchers~~
   (block 3: deleted); ~~the `udg_GDD_Event` watchers (Padshii)~~ (block 7: deleted). CSS API is never called but
   `PK_MapInit:130-147` preloads 341 abilities. `null_helpers_all.lua`, `alloc.lua`,
   `library_trigger_stubs.lua`, PlayerUtils, `RegisterPlayerUnitEventForPlayer`,
   `GetNativeEventTrigger`, UnitDex public API are unused.
10. **Leaks**: every `YDWEGet*Null` call creates a force/group nobody destroys (202 call sites, e.g.
   `quests/q01_03_wolf.lua:26-27`, `commands/owner.lua:53`). Inherited.
11. **`s__UnitDex_Remove` clears custom value before deindex handlers** (`unit_dex.lua:89` before 94),
    so Inventory/FullInventory handlers would flush index 0. Unused path (`UnitDexRemove` never called).
    Inherited from `source/custom/294_UnitDex.j:214`.
12. **PlayerUtils `onLeave`** (`player_utils.lua:93`) writes `s__User_PlayingPlayerIndex[i]` with a
    playing-slot index where a player id is expected. Lib unused.
13. **Debug leftovers**: `s__UnitDex_ALLOW_DEBUGGING = true` (`unit_dex.lua:15`, unused); CSS errors print
    to all players via `DisplayTimedTextToPlayer(GetLocalPlayer(), ...)` (`custom_stats.lua:29-64`);
    commented `print` lines.
