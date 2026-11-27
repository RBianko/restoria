# Game systems (`src/systems/**`)

Scope: bag, item_drop, item_sets, save_load, exp_gold, equipment, spell_power, creep_respawn
(minus the three boss `Resp *` triggers), craft, teleport, damage_printer, heal_printer,
skill_leveling, vote_kick. Libraries are documented separately; this file covers how systems use them.
Original JASS: `source/triggers/<Name>.j`; CodeGen library: `source/custom/000_map_header.j`.
Strings: `map/war3map.wts`. Player index is `GetConvertedPlayerId` (1-based); playable slots are ids 1..7.

## Files at a glance

| File | GUI triggers | Entry |
|---|---|---|
| `bag.lua` | Inventory, Inventory Bags, Full Inventory Order, StackConfig, SplitConfig | Comment headers only. Logic is in `libs/inventory/*`; `InitTrig_*` are "Function not found" in `main/trigger_init.lua:166-170` |
| `item_drop.lua` | Trophy, IDBSetup, IDBInit, IDSetup, IDInit, GoldCoin | unit death, item pickup |
| `item_sets.lua` | Set Setup, ISS Initialization, ISS System | pickup/drop (Wietlol ISS 1.4) |
| `save_load/codegen.lua` | (library) `CodeGen_*` | called by triggers below |
| `save_load/triggers.lua` | CodeGen Init, CodeGen Save, CodeGen Load | `-save`, `-load <code>` |
| `exp_gold.lua` | Exp Init, Exp onDie Lisener | creep death |
| `equipment.lua` | Bound Setup/onPickup/onShopBuy, Item Lvl, Items Classes, Items Hero Classes(+Get) | pickup, shop sell |
| `spell_power.lua` | SP_Init, onSpellPower, onHealPower | pickup/drop |
| `creep_respawn.lua` | Respmob start/…/gametime, Resb RB Lisener | periodic 5 s, death |
| `craft.lua` | Initialize Recipes, Recipe Engine (empty) | data for `libs/item_recipe.lua` |
| `teleport.lua` | Teleport Init + 4×(dialog, move) | enter rect, dialog click |
| `damage_printer.lua` | Configuration, Damage Event, After Damage Event | PK damage engine |
| `heal_printer.lua` | Heal Configuration/Check Loop/Add/Remove/On Heal/Heal Unit/Adjust ×2 | Bribe Heal Event, variable events |
| `skill_leveling.lua` | Update Hero Level Req, Level up spellbook used, Level up skill selected | hero level, item use, dialog |
| `vote_kick.lua` | VKSetup, VKRefresh, VKCommands, VKEndKick | any chat starting with `-` |

Init-time triggers run from `RunInitializationTriggers` (`main/trigger_init.lua:252-276`) in this order:
IDBSetup, IDSetup, Set_Setup, ISS_Initialization, CodeGen_Init, Exp_Init, Bound_Setup, Items_Hero_Classes,
SP_Init, Respmob_start, Initialize_Recipes, Recipe_Engine (nil handle), Configuration, Heal_Configuration, VKSetup.
Teleport Init runs on a 0.00 s timer. `ItemRecipe__init` runs from `main()` before `InitGlobals`.

## Item pickup pipeline (all handlers on `EVENT_PLAYER_UNIT_PICKUP_ITEM`)

Every one of these fires for every pickup, including `UnitAddItem` done by the bag library when it swaps bags
(`libs/inventory/bag.lua:111-112`) and by `ItemRecipe__Pickup`. Order between triggers is registration order (unverified).

| Handler | Effect |
|---|---|
| ISS `ISS_Add_Stack` (`item_sets.lua:178`) | +1 set stack for the unit |
| GoldCoin (`item_drop.lua:384`) | `I029` Gold Coin: +rand(10..15) + 2×unit level gold |
| Bound onPickup (`equipment.lua:42`) | item bound to another player → dropped + floating text |
| Item Lvl (`equipment.lua:85`) | required level = **item life (HP)**; `GetHeroLevel < life` → dropped |
| Items Classes (`equipment.lua:120`) | slot limits for the player's main hero (see Equipment) |
| Items Hero Classes Get (`equipment.lua:407`) | class-locked items |
| onSpellPower / onHealPower (`spell_power.lua`) | add item SP/HP to unit |
| `ItemRecipe__Pickup` (`libs/item_recipe.lua:100`) | combine recipes |

## Item drop (`item_drop.lua`)

- **Boss loot (IDBSetup/IDBInit)**: `udg_IDB_Count=5`; per boss `udg_IDB_Boss[i]`, `udg_IDB_BossName[i]`,
  `udg_IDB_Item1..10[i]` + `udg_IDB_Chance1..10[i]` (percent). On death of a matching type each slot rolls
  independently (`GetRandomInt(1,100) <= chance`), item created at the corpse, name announced to all.
  Bosses: 1 `n004` Wolfern, 2 `n00G` Bernaoz, 3 `n00N` Taro'zulag, 4 `n00E` Amatista, 5 `n008` Noaru.
- **Creep loot (IDSetup/IDInit)**: `udg_ID_Mob[i]`, `udg_ID_Item1..5[i]`, `udg_ID_Chance1..5[i]`. Rolls are a
  cascade: slot N is rolled only if slot N-1 failed, so at most one item per kill.
- **Trophy**: quest items `I02K` (Bernaoz `n00G`, if `udg_Quest_Part[udg_Quest_Index[6]]==0`), `I02J` (Amatista `n00E`, index 7),
  `I02L` (Wolfern `n004`, index 3). Depends on quest state from `src/quests/**`.
- `udg_IDB_Boss[1..3]` is reused by `Resb RB Lisener` (creep_respawn) for 240 s boss respawn timers `udg_RB_Resp_Timer[1..3]`.

## Item sets (`item_sets.lua`, Wietlol ISS 1.4)

- `udg_ISS_Hashtable` (created in ISS Initialization). Layout:
  `[itemTypeId][0] = setIndex`; `[setIndex][0] = tooltip ability`; `[setIndex][2k+1] = ability[k]`, `[setIndex][2k+2] = buff[k]`;
  `[GetHandleId(unit)][setIndex] = current stack count`.
- Config uses params `udg_ISS_Param_*` then `TriggerExecute(udg_ISS_Trigger_Create_Set)`. 4 sets, 3 items each,
  ability[0]=none, 2 pieces → ability[1], 3 pieces → ability[2]:

| Set (tooltip) | Items | 2 pc / 3 pc | Buffs |
|---|---|---|---|
| Bandit `A04Z` | I027 I028 I026 | A02V !Damage / A03L !Strength | B01I B01K B01J |
| Sage `A02G` | I02M I02N I02O | A00G !!Intelligence / A00L !Mp | B01L B01M B01N |
| Warlord `A054` | I01E I02B I021 | A00X !Armor / A03R !Hp | B01H B01P B01O |
| Huntress `A058` | I01Q I024 I01R | A02V !Damage / A05C !!Agility | B01Q B01R B01S |

- Set Setup disables the 4 tooltip abilities for all players (`SetPlayerAbilityAvailableBJ(false, …)`), intent unclear.
- Stacks are counted per pickup event, not per distinct item type (two copies of one piece = 2 stacks).

## Save / Load (`save_load/`) — full spec

Not related to `libs/ydwe/save_load_system.lua` (that one only provides YDWE `YDHT`/`YDLOC` hashtable helpers).

### Configuration (CodeGen Init, `triggers.lua:3-166`)

| Global | Value |
|---|---|
| `udg_SaveLoad_Alphabet` (raw) | `abcdefghkmnopqrstuvwxyzABCDEFGHJKLMNOPQRSTUVWXYZ0123456789` (58 chars) |
| `udg_SaveLoad_MaxValue` | 7 |
| `udg_SaveLoad_CheckName`, `udg_SaveLoad_Security`, `udg_SaveLoad_SaveToDisk` | true |
| `udg_SaveLoad_HyphenSpace` / `udg_SaveLoad_SeperationChar` | 4 / `-` |
| `udg_SaveLoad_Lower` = `udg_SaveLoad_Upper` / `udg_SaveLoad_Number` | `|cffffcc00` / `""` |
| `udg_SaveLoad_Directory` | `RestoriaORPG` |
| `udg_SaveLoad_Hero[0..14]` | H001 Man, H004 Orc, H002 Elf, H00K Elfie, H00D Battle Druid, H00C Bard, H00B Berserk, H00A Knight, H00I Archer, H00L Cursed, H00G Druid, H00E Enchantress, H00H Mage, H00F Shaman, H00J Warlock; `HeroCount=14` |
| `udg_SaveLoad_Item[0..83]` | `[0]=0` (no item), 83 rawcodes, `ItemCount=83`. **The index is the save format**: reordering/inserting breaks old codes |
| `udg_SaveLoad_Abilities[0..5]` | A00V A012 A013 A00T A01R A017 — not saved; only used by skill_leveling |
| `udg_SaveLoad_SpotHero[1..7]` / `SpotPet[1..7]` | `gg_rct_LoadingAreaRed*` / `gg_rct_LoadingAreaRedPet*` |

`CodeGen_Init` (`codegen.lua:11-22`) then derives:
- `udg_SaveLoad_Char[1..6] = "b","c","d","e","f","g"` (length markers), `Char[0] = ""`.
- `udg_SaveLoad_Alphabet = "a" .. raw[8..57]` = `akmnopqrstuvwxyzABCDEFGHJKLMNOPQRSTUVWXYZ0123456789`;
  `udg_SaveLoad_Base = 58 - 7 = 51`. Raw `h` (index 7) is dropped from both sets. `udg_SaveLoad_Full` keeps the raw alphabet (only for coloring).

Items referenced by systems but **not** in the save list (lost on save): I018 Elixir Mp, I01B/I01C/I01D/I01Z recipes,
I029 Gold Coin, I02J/I02K/I02L trophies, I031 Starweave Scepter.

### What is saved (`-save`, exact match, players 0..6; `triggers.lua:174-251`)

`udg_Save[0..30]`, `udg_SaveCount = 30`:

| Index | Value |
|---|---|
| 0 | `CodeGen_ConvertUnit(hero type)`: loop `i=1..14`, else 0. Hero `udg_HeroPlayer[pid]` |
| 1 | `GetHeroLevel(hero)` |
| 2 | player gold |
| 3..9 | hero slots 1..7 via `UnitItemInSlotBJ`: `CodeGen_ConvertItem(typeId)` (loop `1..83`, else 0). Slot 7 is out of range → always 0 |
| 10..30 | pet `udg_Pet[pid]` bags 0..2 × slots 0..6: `LoadItemHandle(Table__ht, …Inventory arrays…, slot)` (same expression as `s__Bag_getItem`) |

Not saved: XP inside the level, skill levels (spellbook upgrades), stats/tomes, item charges, quests, profession data
other than the hero unit type, pet level (recomputed as hero level + 5).
Side effects of saving: `s__Bag_setCurrentBag(pet, 0)` switches the pet to bag 0; every hero item is bound to the saver
(`udg_IB_Hashtable`), every bag item is bound to `GetOwningPlayer(GetTriggerUnit())` = nil in a chat event (see Suspicious).
Filename: `"<name>  <GetUnitName(hero)> (<level>).txt"` under `RestoriaORPG\`.

### Encoding (`CodeGen_Compile`, `codegen.lua:219-245`)

1. For each `udg_Save[i]`, `i = 0..SaveCount`: `x = CodeGen_Encode(v)`.
   - `Encode(v)`: if `v <= Base` return `Alphabet[v]` (1 char, `SubString(A, v, v+1)`); else big-endian base-51 digits
     (`b = v - (v/51)*51`, `v = v/51`; JASS integer division, Lua uses `R2I(v / 51)`).
   - If `len(x) > 1` prepend `Char[len-1]` (`b`=2 digits … `g`=7 digits). 1-digit values have no marker.
     Markers never collide with digits because `b..g` were removed from the alphabet.
2. If CheckName: append `Encode(StringChecksum(GetPlayerName(GetTriggerPlayer())))` (no marker).
3. If Security: prepend `Encode(StringChecksum(out))` (no marker, 1..3 chars).
4. `StringChecksum(s)` = Σ over bytes of `Decode(byte)` = Σ `StrPos(byte)`; `StrPos` = index in the 51-char alphabet,
   **-1 for any byte not in it** (markers `b..g`, `h i j l I`, punctuation, UTF-8 bytes). Order-insensitive sum.
5. Disk: only for the saving player (`GetLocalPlayer() == GetTriggerPlayer()`): `PreloadGenClear/Start; Preload(code); PreloadGenEnd(path)`; `ClearSelection()`.
6. Display: `CodeGen_Format` inserts `-` after every 4 chars and wraps each letter in `|cffffcc00…|r`, digits in `…|r`.
   Shown 60 s to the player only.

Worked example (Python model of the code): values `[10, 20, 1234, 1, 0×27]`, name `Player` (checksum 49 → `8`):
`mv` + `u E bJu k aaaa…a` + `8` = `mvuEbJukaaaaaaaaaaaaaaaaaaaaaaaaaaa8` (36 chars; `mv` = checksum prefix).

### Decoding (`-load <code>`, `CodeGen_Load` `codegen.lua:155-217`; trigger `triggers.lua:266-378`)

Condition: lowercase of chars 1..6 == `"-load "`. Code = chat chars 7..999.
1. `Strip` removes `-` only. Code is case-sensitive.
2. Security: for `i = 1..3`, accept if `Decode(str[0:i]) == StringChecksum(str[i:])`; first match wins, prefix stripped. Else "Invalid Code".
3. CheckName: `c = Encode(checksum(name))`; compares `c` with `SubString(str, l - len(c), len(c))` (see Suspicious #3); mismatch → "Wrong username". Then `l -= len(c)`.
4. Token loop: char in `Char[1..6]` → next `f+1` chars are one base-51 number (`Decode`), else the single char is a value. Results in `udg_Load[0..]`.
   `Decode(s)` = standard base-51 big-endian with `StrPos` digits.
5. Apply (`triggers.lua:285-378`): `RemoveUnit` every unit of the player; `RemoveItem` every ground item bound to the player;
   create `udg_SaveLoad_Hero[Load[0]]` at `SpotHero[pid]` → `udg_HeroPlayer[pid]`, `udg_PetHero[pid]`;
   raise level one by one `Load[1]-1` times (`SetHeroLevelBJ`, fires level events);
   create pet `U002` at `SpotPet[pid]`, level hero+5, `s__Bag_setBagAmount(pet, 2)`, `udg_Pet[pid]`, `udg_PetShow[pid-1]=1`;
   gold = `Load[2]`; **hero items read from `Load[3..8]` (6 values)**, bag items from `Load[9..29]` (21 values).
   All items are created on the ground at the rect centers (not put into inventory/bags) and bound to the player.

### Places that depend on 32-bit / JASS-specific semantics

| Where | Semantics relied on |
|---|---|
| `codegen.lua:56-58` | JASS `i / Base` is integer division; Lua replaced with `R2I(i / Base)` (float). Exact for 0 ≤ i < 2^53. |
| `codegen.lua:52` | `SubString(A, i, i+1)` with `i == Base` (51) returns `""`; with `i < 0` behaviour of the native (unverified). Both reachable: value 51 and negative name checksums. |
| `codegen.lua:79` | `a*51 + 51*pos` overflows int32 for 6-7 digit tokens (> 2^31-1); JASS wraps, Lua 5.3 64-bit does not. Valid codes never exceed 6 digits (51^5 < 2^31 < 51^6), crafted ones can. Result is then passed to natives (`SetPlayerState`, `CreateItemLoc` index). |
| `codegen.lua:67,72` | `StrPos` returns `-1` for unknown bytes, and `51` for `""` (loop goes to `i <= Base`, `SubString(A,51,52)==""`). Checksums can be negative. |
| `codegen.lua:186` | `SubString(str, start, end)` with `end < start`; load works only if the native returns the tail `str[start:]` (unverified). |
| `codegen.lua:78-81` | `Decode("")` never terminates; in JASS the op limit kills the thread, Lua has no op limit (unverified for this runtime). |
| `triggers.lua:313` | Level loop bound comes from the code; JASS op limit capped absurd values, Lua does not. |
| Byte-based `SubString`/`StringLength` | Player-name checksum is over UTF-8 bytes, each non-alphabet byte = -1. |

A rewrite that must accept old codes has to reproduce: the 51-char alphabet, markers `b..g`, the -1/51 `StrPos` quirks,
the item/hero index tables, the 31-value layout and the name/security checksums exactly.

## Experience and gold (`exp_gold.lua`)

- Exp Init: `udg_PlayerNumber` = user slots 1..7 playing; `udg_ExpGain = 0.93 + 0.07 × players`; announces rate.
- Exp onDie Lisener: neutral-hostile non-hero deaths, excluding wisps/boss adds/chests (`n00X n011..n015 e002 h024..h028 uplg n00L`).
  Bounty by creep level: 1-10 `rand(1,2)+L/2`, 11-20 `rand(4,5)+L/1.8`, 21-30 `rand(7,9)+L/1.6`, 31-40 `rand(12,15)+L/1.4`, else 0.
  Exp = `rand(L/2, L) + (maxHP+maxMP)/15 + 2L`, × `udg_ExpGain`. Every enemy-of-creep living non-illusion hero within 900
  gets full bounty gold and exp (not split), except pets `U002`. Level gap penalty 0/±1/±2/±3/±4/±5 = ×1/.95/.90/.85/.80/.75, more → 0.
  Floating `+N Gold`/`+N Exp` shown only to the owner (local text tags).

## Equipment (`equipment.lua`)

- **Bound items**: `udg_IB_Hashtable[GetHandleId(item)]`: `[0]` bool owned, `[1]` owner player. Written by shop purchase
  (Bound onShopBuy, `EVENT_PLAYER_UNIT_SELL_ITEM`), CodeGen Save/Load, and `ItemRecipe__Pickup`. Read by Bound onPickup and CodeGen Load. Never flushed.
- **Item Lvl**: required hero level is the item's life (`GetItemLifeBJ`). Text tags visible to everyone.
- **Items Classes** (only `udg_HeroPlayer[pid]`): classification by item level + type (comment `equipment.lua:108-119`):
  permanent 0 helmet / 1 chest / 2 boots (max 1 each); charged 0 cloak (1), 1 one-hand (max 2, not with two-hand,
  not 2 one-hand + shield), 2 shield (1, not with two-hand, not with 2 one-hand), 3 two-hand (1, excludes one-hand/shield);
  power-up 0 gloves (1), 1 ring (2), 2 amulet (1), 3 belt (1). Violation → `UnitRemoveItemSwapped` + TRIGSTR_2758..2774.
- **Items Hero Classes**: only one entry: `I013` Amulet of Noaru restricted to `H00G` Druid.

## Spell / heal power (`spell_power.lua`)

`YDHT[itemTypeId][0x7A49924C]` = item SP: I00H .05, I000 .10, I031 .15, I02M .20.
`YDHT[itemTypeId][0x8AD50ED0]` = item heal power: I00H .05, I02G .10, I00B .10.
On pickup/drop the value is added/subtracted to `YDHT[GetHandleId(unit)][same key]`. Consumers: `src/heroes/spells/{elf,high_elf,shaman}.lua` multiply by `(power + 1)`.

## Creep respawn (`creep_respawn.lua`, Respmob)

- Respmob start: `udg_Respmob_time=25`, `+0.10 s/level`, check period `udg_Respmob_chastota=5`; resp player list = Neutral Hostile;
  "watching" players = all user-controlled; `udg_Respmob_dont_spell='ANcl'` (never checked).
- avtostart: each preplaced Neutral Hostile unit except bosses/adds (`n004 n00G n00E n008 n00I n00N n00Y n00W n00X e002 n010 n00Z n011..n015`)
  gets **`SetUnitUserData(u, slot)`** and arrays `udg_Respmob_baza_{angle,location,pleer,timelife,timer_life,type,unit}[slot]`.
- dead: `GetUnitUserData(dying) > 0` → `timer_life[ud] = gametime + timelife[ud]`.
- gametime (every 5 s): `udg_Respmob_gametime += 5`; runs units life unless running. units life: for each due slot, if the spawn
  point is not visible to any user player → Respmob life (remove corpse, create same type/owner/facing, set user data). `TriggerSleepAction(0.10)` per due slot.
- Resb RB Lisener: boss death → new 240 s timer in `udg_RB_Resp_Timer[1..3]` (consumed by the boss Resp triggers, documented elsewhere).

## Craft (`craft.lua` + `libs/item_recipe.lua`)

Data only: `udg_Recipe_ItemType_1..6[i]`, `udg_Recipe_ItemAmount_1..6[i]`, `udg_Recipe_ItemMade[i]`, `udg_Recipe_Effect`; 18 recipes.
The library scans `i = 1..` until `ItemAmount_1[i] == 0`, on any pickup; if the unit holds all ingredients, removes them,
adds the result and binds it to the owner. Recipe Engine trigger is an empty stub (`craft.lua:256-261`).

| # | Result | Ingredients |
|---|---|---|
| 1-3, 11 | I01J Leather, I01I Cloth, I01K Steel, I01V Treated wood | resources + `[Recipe]` item (I01B, I01Z, I01C, I01D) |
| 4 | I01E Warlord's Helmet | 2 I01K, I01I, I01J, I00K, I022, I020 |
| 5-10 | I01L, I01O, I01Q, I01R, I021, I024 | see `craft.lua` |
| 12-18 | I02B, I02M, I02O, I02N, I027, I028, I026 | each: one unique component (I02Q..I02X, I02S) + I020 + resources |

## Teleport (`teleport.lua`)

Four shared dialogs `udg_TeleportDT[1..4]` (created in `generated/init_globals.lua:554`), buttons `udg_TeleportDbT1..4[]`.
Entering a trigger rect with the player's `udg_HeroPlayer` stops it and shows the dialog to that player; a click moves every
hero of the player except pets to the destination rect center. Level labels in button text are not enforced.

| Dialog (rect) | Buttons → rect |
|---|---|
| 1 Great Forest (`TeleportT1`) | Wolf Forest→T1t1, Deep Forest→T1t2, Poisonous Lands→T1t3, Magic Grove→T1t4, Middlestone→T1T2 |
| 2 Middlestone (`TeleportT2`) | Bandit Camps→TP_bandits, Great Forest→T2T1, Ice Hills→TP_iceHills |
| 3 Teleport to World (`Rect_010*` ×7, loading area) | Great Forest→T2T1, Middlestone→T1T2 |
| 4 Ice Hills (`Rect_083`) | Middlestone→T1T2 |

## Damage / heal printers

- `damage_printer.lua`: registers with `PK_DE_DamageEvent` / `PK_DE_AfterDamageEvent` (`libs/pk/damage_engine.lua:568,616`).
  After-damage prints `R2I(PKG_DE_DamageEventAmount)` as a text tag for all players; blue-ish if `PKG_DE_StringHash == "elemental"`,
  red on Neutral Hostile targets, grey otherwise. `udg_PlayerColors` set but unused here.
- `heal_printer.lua` (Bribe Heal Event): 0.05 s loop over `udg_heal_indices`, fires `udg_HealEvent` 1.0 (heal ≥ 5) / 0.5 (regen);
  On Heal prints green `+N`. Explicit heals: set `udg_NextHealTarget/Amount/Source` and run `gg_trg_Heal_Unit` (used by `heroes/spells/high_elf.lua:64-65`).
  Indexed by `udg_UDex` / `udg_UDexUnits` from GUI Unit Event (`libs/unit_event.lua`).

## Skill leveling (`skill_leveling.lua`)

- Update Hero Level Req: on hero level-up (not pets) sets tech `R000` level = hero level (item/ability requirements).
- Spellbooks `I02Y` (lvl 2) / `I035` (lvl 3), only profession heroes (not H001/H004/H002/H00K): lists abilities from
  `udg_SaveLoad_Abilities[0..5]` whose current level equals 1 (or 2) into shared `udg_LevelUpSkills_dialog`.
- Click → `IncUnitAbilityLevel` on every non-pet hero of the player; unmatched button falls back to `A02S`.

## Vote kick (`vote_kick.lua`)

Chat `-` (players 0..11). `-kick <n|name|color>` starts a 60 s session (allies only, players 1..7, initiator auto-yes,
victim cannot vote); `-yes` / `-no`; abort `-stop|-abort|-cancel` only by the player named `ORPGamer`.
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
   Ground items are removed only if bound. Abilities are never saved, so spellbook upgrades are lost.

Other systems:
9. `creep_respawn.lua:76,159` — Respmob stores its slot in unit user data, which is also UnitDex's index (`libs/unit_dex.lua:133-155`).
   Preplaced creeps get user data before UnitDex's 0 s enumeration, so UnitDex skips them. Respawned creeps have their UnitDex index
   overwritten. `Respmob dead` (`:139`) fires for any indexed unit (heroes, pets, bosses), so their death schedules a respawn of
   creep slot = their UnitDex index, and `Respmob life` removes and recreates that creep even if it is alive. Unit Event / Heal / Bag
   lookups by user data are wrong for creeps.
10. `equipment.lua:44-47`, `item_sets.lua:192`, `spell_power.lua:38` — data keyed by `GetHandleId` (IB bound owner, ISS stacks,
    SP/HP) is never flushed when items/units are removed (`RemoveItem` in load, recipes, `RemoveUnit` in load/respawn). A new
    object that reuses the handle id inherits stale data, e.g. fresh boss loot "bound to" an old owner (unverified, depends on handle recycling).
11. `exp_gold.lua:33-58` — `udg_ExpPointR` is multiplied in place inside the group loop. Penalties compound across heroes, and
    one hero more than 5 levels away zeroes exp for every hero after it. Gold is paid regardless.
12. `item_drop.lua:221-313` — `udg_ID_Count = 8` so mobs 9-10 (n006 Sowuh, n003 Wild Owl) never drop. Typos: `:229`
    `ID_Chance3[2]` (mob 1 item 3 never drops), `:291` `Chance2[8]` instead of 3, `:293` `Chance4[7]` instead of 8,
    `:301`/`:311` `Chance2` instead of 3. `Item5`/`Chance5` are never set.
13. `item_drop.lua:328-362` — `udg_ID_Place` is removed only when something drops, so it leaks on most kills. `:5,8,11` Trophy leaks `GetUnitLoc`.
    `creep_respawn.lua:184-193` leaks a timer per boss death.
14. `item_sets.lua:194` — Add reads buff key `2L` (for L=0 that is the tooltip ability, removed and re-added). Duplicate pieces count
    as extra stacks. Bandit and Huntress share `A02V`, so both sets give level 2. `:20` sets `udg_No_Ability = 'AUan'` and then 0 (dead).
15. `skill_leveling.lua:54-67` — one global dialog and button/list arrays for all players. A second player opening a spellbook clears
    and rebuilds the first player's dialog, so clicks map to the wrong list. Cancel does not refund the book (unverified, item type).
16. `teleport.lua:40` — Loading-dialog Cancel is stored into `udg_TeleportDbT2[9]`, not `T3[9]`. Teleport and `skill_leveling.lua:110` call
    `DestroyGroup(bj_lastCreatedGroup)`, but `YDWEGetUnitsOfPlayerMatchingNull` returns a new group that is never stored there. That
    group leaks, and an unrelated `bj_lastCreatedGroup` gets destroyed. Every `GetRectCenter`/`GetUnitLoc` here leaks.
17. `heal_printer.lua:106` — `udg_UnitIndexEvent` is never assigned and `udg_UDexUnits[]` is never written anywhere in `src/`. Units
    are added only on `udg_DeathEvent == 2` (reincarnation) and the loop reads nil units. Automatic heal detection is effectively dead;
    only explicit Heal Unit calls print. `:86` checks MECHANICAL twice (structure check intended); Adjust triggers are disabled and never enabled.
18. `vote_kick.lua:297` — name-based backdoor `ORPGamer` (spoofable on LAN). `:333,352` create a new multiboard per vote and never destroy it,
    hiding the game multiboard. `:348` any chat starting `-no` counts as a No vote. `:445` uses equality and ignores No votes.
    The documented `[5]=6` and `[8]` abort player are dead config.
19. `exp_gold.lua:64-75` — text tags are created inside a `GetLocalPlayer()` block. This is usually safe, but `bj_lastCreatedTextTag` then
    differs per client. `codegen.lua:241` local Preload/ClearSelection is the standard safe pattern.
20. `damage_printer.lua:33` — `Amount * 1.0` is a no-op. Every damage instance creates a global text tag (100-tag pool).
    `main/trigger_init.lua:272` runs `ConditionalTriggerExecute(gg_trg_Recipe_Engine)` on a nil trigger.
21. YDWE locals everywhere (`spell_power.lua:29-33`, `damage_printer.lua:48-52`, `skill_leveling.lua`) keep raising `ydl_localvar_step` by 3
    per run and never lower it. `GetHandleId(trigger) * step` passes 2^31 after roughly 700 runs (After Damage Event reaches that fast). Hex keys
    `0x8…`-`0xF…` are > int32 in Lua. Hashtable keys stay consistent only if the runtime truncates Lua integers to int32 the same way on Save and Load (unverified).
