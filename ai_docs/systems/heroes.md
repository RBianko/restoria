# Heroes, pets, skills and chat commands

Scope: `src/heroes/**`, `src/commands/**`; attack damage helpers in `src/core/stats.lua`.
Names and tooltips come from `map/war3map.wts`; hero base abilities from `map/war3map.w3u`
(`uhab` field). Original JASS for each GUI trigger: `source/triggers/<Name>.j`.

Reading tips:
- `YDLOC` keys are GUI locals. Common keys in spell files:
  `0xC303079D` caster, `0x312C4181` target, `0xE151D648` ability level,
  `0x57259F3B` INT, `0x2D297D87` STR, `0x9ABDB814` AGI, `0x15534168` armor,
  `0x2D9B99E2` average attack, `0x9B34A336` power bonus, `0x9DF2862F` final amount.
- Every spell template computes `final = (base * mult + lvl * perLvl + flat) * (power + 1)`,
  where `flat = 0xD958862E`, `perLvl = 0x828322F5`, `mult = 0x3682E5FF`.
- Spell power and heal power come from `Stats.get(unit, "spellPower" | "healPower")` (`core/stats.lua`, item values in
  `systems/item_stats.lua`); only the player's hero has them. Heal power is applied inside `Heal.apply` (`core/heal.lua`), so heal spells pass the base amount.
- Player index everywhere is `GetConvertedPlayerId` (1-based). Playable slots: Player(0..6) = ids 1..7.

## Files at a glance

| File | Triggers |
|---|---|
| `src/heroes/pick.lua` | Spawn Souls, Pick Human / Orc / MageElf / Elf |
| `src/heroes/professions.lua` | Proff 1 Setup, Proff 1 Get, 10 legacy `Proff1 <X>` (all disabled) |
| `src/heroes/respawn.lua` | Respawn |
| `src/heroes/pet.lua` | PetToggleShow, PetTPNear, PetFollow, PetAfraidAttack, PetAfraidAttaced, PetAfraidCast, PetSyncHP, PetPotions, PetTPTown, PetLevel, PetHeroDead |
| `src/heroes/spells/*.lua` | `Spells.register` handlers for A005, A01S, A003, A001, A00T, A000 |
| `src/heroes/skills/*.lua` | `Spells.register` handlers for A01K (`magtmi.lua`), A016 (`volwebnica.lua`); Padshii 1/2/3 skill (7 triggers) |
| `src/commands/owner.lua` | ORPGamer, Gold, Heal, ms, fog, foggy |
| `src/commands/player.lua` | roll, delete item, clear, zoom, time loop, time, gameinfo, siucide |
| `src/commands/atk_debug.lua` | `InitAtkDebugCommand` (Lua-only, not a GUI trigger) |

All `InitTrig_*` calls are in `src/main/trigger_init.lua`. `Spawn Souls` and `Proff 1 Setup`
have no event; they run once from `RunInitializationTriggers()`. `InitAtkDebugCommand()` is
called from `src/main/main.lua:22`.

## Hero pick flow

1. `Spawn Souls` (`pick.lua:2`): for players 1..7 that are `PLAYER_SLOT_STATE_PLAYING`, creates one
   `e000` "The soul of the character" (wisp) at the center of `gg_rct_WispSpawn` and selects it.
2. The player walks the soul into one of four rects (all near x=28k, y=28k). Each `Pick <Race>`
   trigger fires on enter-rect with condition `unit type == e000`.
3. Action (identical in all four, only the hero rawcode differs):
   - `RemoveUnit(soul)`; create hero at a random point in `gg_rct_HeroSpawn1stVillage`
     (Rect 160,-9664 .. 352,-9504); select it.
   - `udg_HeroPlayer[pid] = hero`, `udg_PetHero[pid] = hero`.
   - camera distance 2150, pan to hero.
   - create pet `U002` at center of `gg_rct_HeroSpawn1stVillage`, set level 5, disable its XP gain;
     `udg_Pet[pid] = pet`, `udg_DPet = pet`, `s__Bag_setBagAmount(pet, 2)`,
     `udg_i = s__Bag_getCurrentBag(pet)`, `udg_PetShow[pid] = 1`.

| Trigger | Rect | Hero | Name (wts) | Base hero abilities (w3u `uhab`) |
|---|---|---|---|---|
| Pick Human | `gg_rct_PickHuman` | `H001` | Man | A005 Stunning strike, A006 Reinforced armour |
| Pick Orc | `gg_rct_PickOrc` | `H004` | Orc | A02Z Weakening Scream, A02U Speed warrior |
| Pick MageElf | `gg_rct_PickHightElf` | `H00K` | Elfie | A000 Weak healing, A001 Magical strike |
| Pick Elf | `gg_rct_PickElf` | `H002` | Elf | A01S Mana Strike, A003 Nature Strike |

Pet `U002` ("|cffffcc00Pet|r", base Ulic) has abilities A04X Teleport, A04W Calling a pet, Avul, AInv.

Hero-related globals: `udg_HeroPlayer[]` (the player's current hero, used by Respawn, `-suicide`,
quests), `udg_PetHero[]` (hero the pet follows; always set together with `udg_HeroPlayer`),
`udg_Pet[]`, `udg_DPet`, `udg_PetShow[]`.

## Professions

A profession replaces the base hero with a new hero unit at level 10+, using a
"Book of Profession" item. Only the data-driven pair below is active.

`Proff 1 Setup` (`professions.lua:2`) fills parallel arrays indexed 0..1, then `udg_Proff_count = 2`:

| idx | Profession | Rect (`udg_Proff_takeRect`) | Item (`udg_Proff_reqItem`) | From (`udg_Proff_unit`) | To (`udg_Proff_newUnit`) | Skills added (`udg_Proff_skill1..3`) |
|---|---|---|---|---|---|---|
| 0 | Berserk | `gg_rct________________100` | I001 | H004 Orc | H00B Berserk | A012 Rage Strike, A00V Weakening Scream, A013 Rage of the Berserker |
| 1 | Shaman | `gg_rct________________102` | I002 | H004 Orc | H00F Shaman | A00T Lightning Strike, A01R Combat balance, A017 Inspiration |

`Proff 1 Get` (`professions.lua:43`), event: enter rect 100 or 102, condition `GetHeroLevel >= 10`:
1. Finds the index whose rect center is within 150 of the unit; none -> message "No valid area".
2. Requires unit type == `Proff_unit[idx]` and an item `Proff_reqItem[idx]`; else "No valid unit/items".
3. Saves XP, removes the book, removes items from slots 1..6 into locals, `RemoveUnit(hero)`.
4. Creates `Proff_newUnit` at the old position/facing, `UnitAddAbility` skill1..3, gives items back,
   updates `udg_PetHero` / `udg_HeroPlayer`, `AddHeroXP(savedXP)`, selects, plays ReviveHuman effect.

Legacy per-profession triggers (all `DisableTrigger` at init in original too, never re-enabled;
each converts XP via 100 x `AddHeroXPSwapped(R2I(xp/100))` and drops items on the ground):

| Trigger | Item | From -> To | Rect |
|---|---|---|---|
| Proff1 Sham | I002 | H004 -> H00F Shaman | 102 |
| Proff1 DarkMag | I003 | H001 -> H00J Warlock | 103 |
| Proff1 Knight | I004 | H001 -> H00A Knight | 100 |
| Proff1 Volshenica | I00Z | H00K -> H00E Enchantress | 104 |
| Proff1 Gonec | I00W | H00K -> H00C Bard | 105 |
| Proff1 Archer | I00U | H00K -> H00I Archer | 106 |
| Proff1 CURSED | I00Y | H00K -> H00L Cursed | 107 |
| Proff1 BDruid | I00X | H002 -> H00D Battle Druid | 108 |
| Proff1 Mage | I00V | H002 -> H00H Mage | 109 |
| Proff1 Druid | I00S | H002 -> H00G Druid | 111 |

Net effect: only Orc can get a profession; books I003..I00S do nothing. All profession hero types
have empty `uhab` in w3u, so legacy professions would get no skills even if re-enabled.

## Hero respawn

`Respawn` (`respawn.lua`), event: any unit death, condition dying unit == `udg_HeroPlayer[pid]`.
Starts `udg_ReviveHeroSeconds[pid]` (10 s), shows a timer dialog titled with the player name to that
player (`udg_DeathTimer[pid]`), `TriggerSleepAction(10)`, destroys the dialog, `ReviveHeroLoc` at the
center of `gg_rct_HeroSpawn1stVillage` with effect, pans camera and selects. Fixed 10 s, no level scaling.
`PetHeroDead` runs on the same death (see pet).

## Pet system (`pet.lua`)

`udg_PetShow[pid]`: 0 hidden, 1 following, 2 toggle cooldown (comment at `pet.lua:3`).
Hidden pets are parked in `gg_rct________________098` (x 27360..27968, y -20800..-20256);
on hero death in `gg_rct________________110` (NW map corner).

| Trigger | Event | Behaviour |
|---|---|---|
| PetToggleShow | Esc (`EndCinematic`) for Player(0..6) | needs `PetHero` alive and state != 2. 0 -> blink pet to hero, after 2 s state 1. 1 -> blink to rect 098, after 2 s state 0. |
| PetTPNear | every 2 s | for pid 1..7: state 1 and distance >= 650 -> teleport pet into 150x150 box around hero |
| PetFollow | every 2 s | state 1 and distance >= 300 -> `IssueTargetOrderById(pet, 851990, hero)` (851990 = `ORDER_patrol` in `libs/order_ids.lua`) |
| PetAfraidAttack | any unit attacked | attacker is Neutral Aggressive, victim is the owner's `PetHero` or pet, state 1 -> state 0, pet to rect 098, message "You can't use a pet during a battle" |
| PetAfraidAttaced | any unit attacked | same, when the owner's `PetHero` or pet attacks a Neutral Aggressive unit |
| PetAfraidCast | spell effect | `PetHero` casts on a Neutral Aggressive target -> same |
| PetSyncHP | every 0.5 s | if hero life >= 5 %: pet life % and mana % = hero's |
| PetPotions | unit uses item | pet uses I017 Elixir of Hp -> hero +150 HP; I018 Elixir Mp -> hero +50 mana |
| PetTPTown | spell effect (`EVENT_PLAYER_UNIT_SPELL_EFFECT`) A04X Teleport (`AHds` based, order `divineshield`); a cancelled cast does not teleport | all heroes of the owner except U002 moved to center of `gg_rct_TeleportT2T1`, camera pans |
| PetLevel | hero level-up of `PetHero` | pet level = hero level + 5 (XP gain toggled on/off around it) |
| PetHeroDead | death of `PetHero` | state 0, pet to rect 110 |

The pet is also a storage bag (`s__Bag_*`, `src/libs/inventory/bag.lua`), 2 bags.

## Hero skills and spells

All triggers below use `EVENT_PLAYER_UNIT_SPELL_EFFECT` unless stated. `lvl` = ability level,
`SP` = spell power, `HP` = heal power (see top). Damage spells are `Spells.register` handlers that call
`Damage.deal` (`src/core/damage.lua`, see `systems/libs.md`); physical = MELEE attack type, elemental =
NORMAL ("Spells") attack type with magic damage.

| Rawcode | Name (wts) | Owner | Trigger / file | Formula in code | Helper |
|---|---|---|---|---|---|
| A005 | Stunning strike | H001 Man | `spells/human.lua` | armor x 10 | `BlzGetUnitArmor`, `Damage.deal` physical |
| A01S | Mana Strike | H002 Elf | `spells/elf.lua` | avgATK x (1.75 + 0.25 lvl) | `Stats.attackDamage`, `Damage.deal` physical |
| A003 | Nature Strike | H002 Elf | `spells/elf.lua` | (STR + AGI + INT) x (0.8 + 0.2 lvl) x (SP + 1), after distance / 800 s | `Damage.deal` elemental |
| A001 | Magical strike | H00K Elfie | `spells/high_elf.lua` | (INT + 10 lvl) x (SP + 1) | `Damage.deal` elemental |
| A000 | Weak healing | H00K Elfie | `spells/high_elf.lua` | (INT + 10 lvl) x (HP + 1) | `Heal.apply` |
| A00T | Lightning Strike | H00F Shaman (profession) | `spells/shaman.lua` | (INT x (0.5 + 0.5 lvl) + 50 + 50 lvl) x (SP + 1) | `Damage.deal` elemental |
| A01K | The deception of death | none found (block 7: H00J Warlock) | `skills/magtmi.lua` | caster +(50 + 25 lvl) x (HP + 1); damage is not in the handler | `Heal.apply` |
| A016 | The magic of light | none found (block 7: H00E Enchantress) | `skills/volwebnica.lua` | target controlled like Neutral Aggressive: damage 75 + 25 lvl; else heal (75 + 25 lvl) x (HP + 1) | `UnitDamageTargetBJ` / `Heal.apply` |
| A04J | Blood Reaper ("21") | H000 Fallen | Padshii 1 skill | stance A04N: caster heals STR + 50 lvl + 50; stance A04M: target takes AGI + 50 lvl + 50 (MAGIC) | `UnitDamageTargetBJ` |
| A04M / A04N | Lust for Vengeance / Bloodlust ("22 2"/"22 1") | H000 | Padshii 2 skill stance (SPELL_FINISH) | swaps A04M <-> A04N on the caster | - |
| A04M / A04N | same | H000 | Padshii 2 skill attack (`udg_GDD_Event == 0`) | A04M: caster loses AGI x 0.25 HP, deals +50 % damage; A04N: caster heals STR x 0.25, victim healed 40 % of damage | `UnitDamageTargetBJ` |
| A04U | Death Essence ("23") | H000 | Padshii 3 skill add / add2 (+ animation on SPELL_CAST) | 4 s buffs. A04M: caster +A04Q (+15 agi), +A04O (+20 atk), target +A04S (-20 atk). A04N: caster +A04P (+15 str), +A04C (+20 % AS), target +A04R (-20 % AS) | `UnitAddAbilityBJ` + `TriggerSleepAction(4)` |

Abilities granted by object data only (no trigger): A006, A02Z, A02U, A012, A00V, A013, A01R, A017.
Profession skills are added by `Proff 1 Get`.

Owner of A01K / A016 / A04x: these rawcodes appear only in `war3map.w3a`; no unit `uhab`, item or
script grants them. `H000` Fallen exists only as a preplaced unit for Player(8), level 35
(`src/generated/units.lua:104`). Treat MagTmi, Volwebnica and Padshii triggers as unreachable in
normal play (unverified: a spellbook or a later grant could exist outside the scanned files).

### Attack damage (`core/stats.lua`)
- `Stats.attackDamage(u)` = `BlzGetUnitBaseDamage` (already includes the primary attribute bonus) +
  dice x (sides + 1) / 2 + `Stats.attackBonus(u)`. Used by Mana Strike and `-atk`.
- `Stats.attackBonus(u)` sums `ABILITY_ILF_ATTACK_BONUS` over whitelisted attack-bonus abilities only
  (details and the list in `systems/libs.md`).
- `Stats.primaryAttributeDamage(u)` = primary stat (incl. bonus) x 0.5 (`StrAttackBonus`), 0 for
  non-heroes; primary attribute ids 1 STR, 2 INT, 3 AGI. Shown by `-atk` as part of base.

## Chat commands

"Enabled" = trigger is on after init. Registered players: Player(0..6) unless stated.

| Command | File / trigger | Who | Enabled | Effect |
|---|---|---|---|---|
| `-aloha` (exact) | owner.lua ORPGamer | Player(0) only, name must be `ORPGamer` | yes | `udg_ORPGamer = player`, shows "Owner" to all, calls `PK_TestCommandsActivate()` (no effect for this string) |
| `-gold` | owner.lua Gold | `udg_ORPGamer` | no (never enabled) | gold = 123123 |
| Esc | owner.lua Heal | Player(0), `udg_ORPGamer` | no | full HP/MP for all own units |
| `-ms` | owner.lua ms | Player(0), `udg_ORPGamer` | no | move speed 522 for all own units |
| `-fog` / `-foggy` | owner.lua fog / foggy | Player(0), `udg_ORPGamer` | no | fog and black mask off / on |
| `-roll` | player.lua roll | all | yes | broadcast "<name> rolled N / 100" |
| `-d<slot>` | player.lua delete item | all | yes | intended: remove item in slot from selected units (broken, see below) |
| `-clear` | player.lua clear | all | yes | `ClearTextMessagesBJ` for every player with the same controller |
| `-zm` | player.lua zoom | all | yes | camera distance 2200 |
| `-zoom <1000..2500>` | player.lua zoom | all | yes | camera distance; `-zoom 1` resets camera; message if `udg_VKSetup[4] >= 1` |
| `-time` | player.lua time | all | yes | "You played: N minutes" (`udg_TimeOfGame`, +1 per 60 s from `time loop`) |
| `-gameinfo` | player.lua gameinfo | all | yes | 12 help lines TRIGSTR_4818..4841 for 120 s |
| `-suicide` | player.lua siucide | all | yes | `KillUnit(udg_HeroPlayer[pid])` (then Respawn) |
| Esc | pet.lua PetToggleShow | all | yes | pet show/hide |
| `-atk` (exact) | atk_debug.lua | all `bj_MAX_PLAYERS` | yes | prints base/dice/primary/bonus/ATK/ARM of selected units |

Prefix triggers (`delete item`, `zoom`, `time`, `gameinfo`, `siucide`) register `"-"` with
non-exact match and filter with `SubStringBJ` (1-based, inclusive).

PK test commands (`src/libs/pk/test_commands.lua`, registered in `src/libs/pk/map_init.lua:151`)
are active for every human player from map start, same as the original map. They also run on every
chat line: `-c` shared control, `-ow #`, `-an #`, `-ls #`, `-r`, `-rs`, `-hp #`, `-mp #`, `-invul`,
`-vul`, `-p`, `-up`, `-g #` gold, `-l #` lumber, `-str/-agi/-int #`, `-b` blink, `-fog` full vision
toggle, `-ms`, `-clear`, `-k` kill, `-cam #`, `-setname`, `-getname`, `-ci/-cu/-aa/-ra <rawcode>`,
`-testlist 1/2`. Init also gives each player a full-vision fog modifier.

## Suspicious code

Bugs:
- `commands/player.lua:25` `-d<slot>`: `SubStringBJ(s, 2, 3)` returns two chars ("d1"), so it equals
  "d" only for bare `-d`, where the slot parses to 0. Item deletion never works. Same in original JASS.
- `commands/player.lua:45` `-clear` clears messages for all players sharing the controller type
  (all humans), not only the caller.
- PK `-g` (`test_commands.lua:272`) matches any line starting with `-g`: `-gameinfo` and `-gold` set
  the caller's gold to `S2I("ameinfo") = 0`. Overlaps with `-fog`, `-ms`, `-clear` too.
- `heroes/professions.lua:59,65` errors "No valid area" / "No valid unit/items" are shown to Player(0),
  not the entering player (original JASS has the same).
- `heroes/professions.lua:49-57` loop runs 0..`udg_Proff_count` (=2) inclusive; index 2 has no rect,
  so `GetRectCenterX(nil)` is called (null-safe in JASS; Lua behaviour unverified).
- `heroes/professions.lua:79-80`: unit is `RemoveUnit`-ed, then
  `GetOwningPlayer` / `GetUnitLoc` / `GetUnitFacing` are read from it (works in the shipped map;
  fragile). ~~Same in `pick.lua`~~ (block 10: the owner is read before the removal).
- `heroes/spells/elf.lua:62` Nature Strike sums STR + AGI + STR (INT loaded at line 55 but unused).
- `heroes/spells/elf.lua:63` multiplier `1.00 + lvl * 0.00` is constant; tooltip says
  1 / 1.2 / 1.4 / 1.6 / 1.8 x STAT.
- `heroes/spells/elf.lua:67` timer delay = distance from target to itself / 800 = 0; probably meant
  caster -> target (unverified intent).
- `heroes/skills/padshii.lua:25` condition `id == A04M and id == A04N` is always false (dead trigger).
- `heroes/skills/padshii.lua:50,56` stores `bj_lastCreatedEffect` without creating an effect, then
  destroys it on the next swap: can destroy an unrelated effect.
- `heroes/skills/padshii.lua:91` waits on `udg_GDD_Event`, which nothing in `src/` (or the original)
  ever sets: the stance on-hit effects never run.
- `heroes/skills/padshii.lua:124,146` remove the target debuff via `GetSpellTargetUnit()` after
  `TriggerSleepAction(4)`; in WC3 that response is lost after a wait, so -20 atk / -20 % AS may stay
  forever (unverified for this Lua runtime).
- `heroes/skills/volwebnica.lua:7` "enemy" test is controller == Neutral Aggressive's controller
  (computer): enemy human players get healed; any computer-owned unit gets damaged. Tooltip only
  mentions healing.
- ~~`heroes/pet.lua` PetTPTown destroys `bj_lastCreatedEffect` before creating one~~ (block 10: it calls
  `TeleportPlayerHeroes`). ~~It still teleports on `SPELL_CAST` (before mana/cooldown are spent)~~ (now `SPELL_EFFECT`).
- ~~`heroes/pet.lua` "afraid" checks trigger for any unit of the owner~~ (now only the hero and the pet; the pet has `Avul`, so a pet-only check would never see a creep attack).
- `heroes/pet.lua:54,75,172` periodic loops read `udg_PetHero[i]` / `udg_Pet[i]` for slots with no
  hero yet (nil handles every 0.5-2 s; Lua behaviour unverified).
- Legacy `Proff1 *` (`professions.lua:108-486`) lose XP to rounding (`R2I(xp/100)` x100) and drop all
  items on the ground; they are disabled.

Leaks:
- ~~`GetUnitLoc`, `GetRectCenter`, `GetRandomLocInRect`, `RectFromCenterSizeBJ` locations/rects are
  never removed: pick, respawn, all pet triggers~~ (block 10: coordinates only, same random calls).
- ~~`heroes/pet.lua` PetTPNear and PetPotions effects are created and never destroyed~~ (block 10).
- `heroes/spells/elf.lua:70` timer never destroyed and its `YDLOC` child never flushed.
- `commands/owner.lua:54,76`, `commands/player.lua:27`: `DestroyGroup(bj_lastCreatedGroup)` after
  `YDWEGetUnits*Null`, but those helpers (`libs/ydwe/null_helpers.lua:95`) return a new group without
  setting `bj_lastCreatedGroup`: the new group leaks and an unrelated group may be destroyed.
  ~~`pet.lua` PetTPTown leaks its group; Pet Afraid triggers leak the `YDWEGetPlayersMatchingNull` force~~ (block 10).

Dead code / debug leftovers:
- `commands/owner.lua` Gold, Heal, ms, fog, foggy: disabled at init and nothing enables them;
  ORPGamer only calls `PK_TestCommandsActivate()` with "-aloha", which matches no branch.
- `heroes/skills/padshii.lua:84` prints TRIGSTR_4319 = "3" to all players whenever H000 deals damage
  without a stance (debug print).
- `commands/atk_debug.lua` debug command shipped enabled for all players.
- PK test commands (cheats incl. `-g`, `-ci`, `-invul`, full vision) are enabled in release; the init
  banner itself says "Dont forget turn off before map release".
- ~~`heroes/pick.lua` `udg_i = s__Bag_getCurrentBag(...)` result unused~~ (removed in block 10; `save_load.lua` still writes it, nothing reads it).
- MagTmi / Volwebnica / Padshii triggers target abilities no unit or item grants (see skills section).
- All legacy `Proff1 *` triggers (disabled).

Tooltip vs code:
- A003 Nature Strike: tooltip scales 1.0-1.8 x STAT; code is fixed 1.0 x (2 STR + AGI).
- A01K: tooltip "deals 150/200/250 damage"; trigger only heals; damage must come from object data
  (unverified).
- A016: tooltip heal only; code also damages computer-owned targets.
