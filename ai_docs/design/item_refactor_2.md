# Item refactor 2: signature items, regeneration, Parry slots, levels 5-20 at budget (design, 2026-12-08)

**Status: built** (2026-12-08, branch `feat/item-refactor-2` on top of `feat/boss-uniques`; section 8 "As built"; not
run in game yet). Sections 1-7 are the design as accepted. It builds on
`design/item_refactor.md` (as built in its section 6, merged 53a6f2c). Every "old line" below is read from the current
map (tooltip lines of `war3map.w3t` and `src/systems/item_stats.lua`), not from the first design. Owner-facing summary:
`Restoria ORPG/1 Обзор/Ресерч предметы 2.md`.

Owner's answers this round (vault, 2026-12-08), read as:
1. "надо немного разнообразить ... не обязательно предмет делать балансные 2-4 стата ... крит перчатки, штаны на реген,
   кольцо на скорость" → a share of items gets one strongly expressed **signature** stat; all 103 items are in scope.
2. "пересмотри HPs MPs" → section 2.
3. "оставь parry на щитах и теле только" → Parry only on shields and chests.
4. Hybrid level-55 items "не надо пока" → no new items; only stat lines change.
5. Levels 5-15 (and the whole < 25 pass) to the VP budget, Gladiator's Belt first.
6. The Berserk crit line ships as designed.

Out of scope (another design owns them): the boss uniques `I03W`, `I03X`, `I03Y`, `I520`, `I521`, `I522`, `I597`, and
**Sting of Amatista `I02P`, which leaves the normal pool** (it becomes Amatista's level-20 unique). They are in no table
or count here; the kits of section 5 use the uniques with their current lines and never `I02P`. Scope: **95 items**
(103 equipment items minus the 8 above). Never changed: name, level, slot, rawcode, icon, gold, set membership, source.

**Script check.** Every new line was checked by `d3/rules.py` (a copy of the rules of section 1 as code) against all
rules of section 1, the per-band counts, the same-slot rule and the archetype choice matrix: **zero violations** on all
95 items (the 37 unchanged lines pass the new rules as they are).

## 1. Rules (what `tools/item_style.py lint` must check)

Prices are the accepted ones (`Система VP.md`) except Mana Regeneration (section 2). VP of a line = price x value;
budget B = `10 + 4 x level` (two-handers 1.8 x B); window = B ± min(10 % B, 20). All rules now apply to **every**
equipment item from level 5 up (until now the stat-line rules started at 25); the old exemption of levels 5-24 is gone.

**R1 Lines.** 2-4 stat lines per item; a signature item has 2-3. No negative lines and no hidden bonus abilities (an
ability in `iabi` with no tooltip line: `A01U` on `I006`, `A00O` on `I00L` go). Unique effects and use effects (Gloves of
Clarity's "Restores 25 Mana", `A03H`) are not stat lines.

**R2 Budget.** Total VP inside the window (now also below 25). Armor at most `level / 5 + 2` per item. No over-budget
allowance list is needed: every quest reward and boss gear drop fits the window (checked per item in section 3).

**R3 Every line counts.** Each line carries at least 10 % of B (no "+1 garnish" lines; this retires `+2 Health
Regeneration` on a 130-VP chest).

**R4 Normal limit of one line** (an item with every line inside it is **even**):
| Stat | Normal limit of one line |
|---|---|
| Critical Chance, Spell Critical Chance, Dodge, Parry | `floor(2 + level / 10)` % (unchanged) |
| Critical Damage, Spell Critical Damage | `floor(10 + level / 2)` % (unchanged) |
| Casting Speed | `floor(5 + level / 5)` % (unchanged) |
| Armor | the armor cap (R2) |
| Health Regeneration, Mana Regeneration | 30 % of B in VP |
| Core lines: Damage on a physical weapon, Spell / Heal Power on a magic weapon or orb, Movement Speed on boots | 70 % of B |
| Every other old stat (attributes, All Stats, Health, Mana, Attack Speed, Spell / Heal Power off-weapon) | 55 % of B |

**R5 Signature.** An item is a **signature item** when exactly one line is above its normal limit. That line:
- is at most the signature limit: chances and crit damages 2 x normal, Casting Speed 3 x normal, regeneration 60 % of B,
  every other old stat 85 % of B;
- carries at least 40 % of B;
- is never Armor, Dodge or Parry (Armor has its cap; avoidance must stay far from the 50 % cap);
- may sit on a slot that R6 allows plus, for the signature line only, **Attack Speed and Casting Speed on rings** (the
  owner's "speed ring"). Movement Speed stays boots-only: item move speed does not add up (the highest bonus counts,
  `game_systems.md` "Item sets", `A598`), so a move-speed ring would only replace the boots' bonus.
Two lines above normal = error. A signature item has 2-3 lines (R1).

**R6 Slots** (any word of the item's slot words; the words as `slot_words` computes them today):
| Stat | Allowed on |
|---|---|
| Damage | physical weapon (one-hand with Damage, two-hand, bow, arrows) |
| Attack Speed | physical weapon, gloves (+ ring for a signature line) |
| Movement Speed | boots |
| Spell Power, Heal Power | magic weapon, orb, ring, neck, head, chest |
| Armor | every slot except weapons and orbs |
| Health, Health Regeneration | every slot except weapons |
| Mana, Mana Regeneration | every slot except physical weapons and shields |
| Strength, Agility, Intelligence, All Stats | any |
| Critical Chance | physical weapon, gloves, ring, neck |
| Critical Damage | physical weapon, ring, neck |
| Spell Critical Chance | magic weapon, orb, ring, neck |
| Spell Critical Damage | magic weapon, orb, neck |
| Casting Speed | magic weapon, gloves (+ ring for a signature line) |
| Dodge | boots, cloak, light armor (head / chest / belt with Agility and no Strength) |
| **Parry** | **shield, chest** (`NEW_STAT_SLOTS["Parry"] = {"shield", "chest"}`, set by the uniques design; this pass moves Parry off every other normal item) |

**R7 New combat stats** only from level 25, at most two per item (unchanged). Below 25 variety comes from old stats
(Attack Speed, Movement Speed on boots, regeneration, lopsided attribute splits), and signature items exist there too.

**R8 Dead pairs** (an error): Agility with Spell Power, Heal Power, Spell Critical Chance, Spell Critical Damage or
Casting Speed; Intelligence, Spell Power, Heal Power, Casting Speed or Spell Critical Damage with Damage, Attack Speed,
Critical Chance or Critical Damage. Hybrids are served by Strength + Spell / Heal Power, Critical Chance + Spell
Critical Chance, Strength + Armor + Damage. Odd but usable pairs stay legal (Strength + Health Regeneration, Agility +
Mana, Intelligence + Health, Attack Speed + Strength on a ring).

**R9 Per band** (band = `5 x floor(level / 5)`; 55 has no normal item): signature items at least 2 and at most half of
the band's items; in one band two items of the same slot never carry the same set of stat kinds (unchanged).

**R10 Global** (a test over all items, not per item): the best item-only avoidance `1 - (1 - dodge)(1 - parry)` over
any legal 6-item kit stays under 40 % (today 24 %: Jerkin 7 + Ghoulhide Boots 7 + Glacier Mantle 5 Dodge, a 6 % Parry
shield; or Bulwark Plate 7 + shield 6 Parry with 12 Dodge).

**Choice matrix** (design check, not lint). For each band from 10 and each archetype (physical STR, physical AGI,
caster, healer, tank, hybrid) there is a slot (one-hand and two-hand count as one "weapon" slot) where the archetype
can pick an even item or a signature item, both within 10 levels below to 5 above the band. "Usable" = at least 70 %
of the item's VP in the archetype's stats or generic ones (Health, Movement Speed, All Stats) and at least 30 % in the
archetype's own. Result: met for all 54 band x archetype cells from 10 to 50; at band 5 (base heroes only, no
profession yet) the tank cell is empty.

| Band | phys STR | phys AGI | caster | healer | tank | hybrid |
|---|---|---|---|---|---|---|
| 5 | weapon: Simple Axe `I006`* / Iron Sword `I00G` | ring: Special Ring `I00L`* / Stolen Ring `I00C` | ring: Sage Ring `I02U`* / Catcher's Ring `I00D` | ring: Sage Ring `I02U`* / Catcher's Ring `I00D` | — (base heroes only) | ring: Special Ring `I00L`* / Lost Ring `I00A` |
| 10 | weapon: Simple Axe `I006`* / Iron Sword `I00G` | gloves: Bandit's Gloves `I026`* / Rookie Gloves `I00F` | ring: Sage Ring `I02U`* / Catcher's Ring `I00D` | ring: Sage Ring `I02U`* / Catcher's Ring `I00D` | boots: Broken Boots `I008`* / Robust Leather Boots `I02H` | boots: Broken Boots `I008`* / Robust Leather Boots `I02H` |
| 15 | weapon: Simple Axe `I006`* / Iron Sword `I00G` | gloves: Bandit's Gloves `I026`* / Rookie Gloves `I00F` | ring: Sage Ring `I02U`* / Catcher's Ring `I00D` | chest: Apprentice Shirt `I00B`* / Cloak of the Sage `I02M` | head: Bandit's Helmet `I027`* / Warrior's Helmet `I00K` | head: Bandit's Helmet `I027`* / Warrior's Helmet `I00K` |
| 20 | weapon: Forest Hunter's Axe `I02C`* / Huntress's Enhanced Arrows `I01R` | weapon: Forest Hunter's Axe `I02C`* / Huntress Arrows `I01P` | weapon: Starweave Scepter `I031`* / Scout's Staff `I02G` | chest: Apprentice Shirt `I00B`* / Cloak of the Sage `I02M` | head: Bandit's Helmet `I027`* / Warlord's Helmet `I01E` | head: Bandit's Helmet `I027`* / Warlord's Helmet `I01E` |
| 25 | weapon: Executioner's Greataxe `I042`* / Huntress's Enhanced Arrows `I01R` | weapon: Executioner's Greataxe `I042`* / Huntress's Enhanced Arrows `I01R` | chest: Exile's Vestments `I58B`* / Cloak of the Sage `I02M` | chest: Exile's Vestments `I58B`* / Cloak of the Sage `I02M` | head: Bandit's Helmet `I027`* / Warlord's Helmet `I01E` | head: Bandit's Helmet `I027`* / Warlord's Helmet `I01E` |
| 30 | weapon: Frostfang Cleaver `I03A`* / Huntress's Enhanced Arrows `I01R` | weapon: Frostfang Cleaver `I03A`* / Huntress's Enhanced Arrows `I01R` | chest: Exile's Vestments `I58B`* / Cloak of the Sage `I02M` | chest: Exile's Vestments `I58B`* / Cloak of the Sage `I02M` | head: Bandit's Helmet `I027`* / Rimeguard Helm `I039` | head: Bandit's Helmet `I027`* / Rimeguard Helm `I039` |
| 35 | gloves: Packleader's Grips `I03V`* / Rimehide Gauntlets `I03H` | gloves: Packleader's Grips `I03V`* / Rimehide Gauntlets `I03H` | chest: Exile's Vestments `I58B`* / Askara's Shroud `I03Q` | chest: Exile's Vestments `I58B`* / Askara's Shroud `I03Q` | head: Roadwarden Helm `I590`* / Rimeguard Helm `I039` | head: Roadwarden Helm `I590`* / Rimeguard Helm `I039` |
| 40 | gloves: Packleader's Grips `I03V`* / Rimehide Gauntlets `I03H` | gloves: Packleader's Grips `I03V`* / Rimehide Gauntlets `I03H` | chest: Exile's Vestments `I58B`* / Askara's Shroud `I03Q` | chest: Exile's Vestments `I58B`* / Askara's Shroud `I03Q` | head: Roadwarden Helm `I590`* / Rimeguard Helm `I039` | head: Roadwarden Helm `I590`* / Rimeguard Helm `I039` |
| 45 | gloves: Packleader's Grips `I03V`* / Rimehide Gauntlets `I03H` | gloves: Packleader's Grips `I03V`* / Rimehide Gauntlets `I03H` | weapon: Askara's Hushwand `I03R`* / Glacial Spire `I03B` | chest: Mourning Robe `I514`* / Askara's Shroud `I03Q` | cloak: Mourner's Shroud `I530`* / Glacier Mantle `I03G` | gloves: Packleader's Grips `I03V`* / Rimehide Gauntlets `I03H` |
| 50 | gloves: Packleader's Grips `I03V`* / Rimehide Gauntlets `I03H` | gloves: Packleader's Grips `I03V`* / Rimehide Gauntlets `I03H` | weapon: Askara's Hushwand `I03R`* / Rotwood Staff `I504` | chest: Mourning Robe `I514`* / Askara's Shroud `I03Q` | belt: Bulwark Girdle `I512`* / Frostbound Girdle `I03P` | gloves: Packleader's Grips `I03V`* / Rimehide Gauntlets `I03H` |

(* = signature; the table names the first slot the script found, most bands have more.)

## 2. Health and Mana Regeneration: measured, decided

### 2.1 What the engine does (verified in game, `libs.md` "Stat panel", "Item refactor and Block")
- **HP/s** = unit field 0.25 + 0.02 x STR + `Ihpr` of the item `Arel` copies. `Ihpr` is an **integer**, flat per second.
- **MP/s** = (unit field 0.01 + 0.04 x INT) x (1 + sum of `Imrp` of the `AIrm` copies). `Imrp` is a **fraction of the
  base rate**, INT part included (bare `H001` 1.65 MP/s doubled to 3.30 by `I031`'s `Imrp` 1.0; `A3R2` `Imrp` 3 gave
  7.24 MP/s on `I03F`). The stat panel shows both correctly today.
- The tooltip writes `Imrp` as a flat number: Mourning Cowl's "**+3** Mana Regeneration" is **+300 %** of the base.
  That is what the owner read as "5 mana a second at level 50".

### 2.2 Hero pools and base regeneration (template stats, no items; tier 2 from 40)
| Archetype | 10 | 25 | 40 | 55 |
|---|---|---|---|---|
| STR physical (Berserk → Rider) | 451 HP, 65 MP, 0.85 HP/s, 0.53 MP/s | 676, 105, 1.15, 0.85 | 1186, 160, 1.83, 1.29 | 1531, 205, 2.29, 1.65 |
| AGI physical (Archer → Sniper) | 301, 65, 0.65, 0.53 | 481, 105, 0.89, 0.85 | 736, 160, 1.23, 1.29 | 931, 205, 1.49, 1.65 |
| Caster / healer (Mage → Sorcerer, Enchantress → Prophet) | 301, 150, 0.65, 1.21 | 481, 225, 0.89, 1.81 | 736, 395, 1.23, 3.17 | 931, 510, 1.49, 4.09 |
| Tank (Knight → Defender) | 451, 100, 0.85, 0.81 | 676, 160, 1.15, 1.29 | 1186, 245, 1.83, 1.97 | 1531, 310, 2.29, 2.49 |
| Paladin | — | — | 1006, 300, 1.59, 2.41 | 1276, 390, 1.95, 3.13 |

With item Intelligence (a caster carries about +1 INT per level in a normal kit) the caster's base MP/s is 1.6 at 10,
2.8 at 25, 4.8 at 40, 6.3 at 55, and 6.8-7.0 in the best kits of section 5.

### 2.3 Spend and incoming damage
Full rotation (every skill on cooldown, mana cost / cooldown, object data): Mage 13 MP/s, Enchantress 13, Shaman 10.6,
Druid 17.4, Warlock 19.6; Sorcerer 33.5, Keeper 31, Overlord 27.5, Seer 25.3, Prophet 22.3, Damned 15.4, Warcrafter 12.6.
Bare regeneration covers 15-25 % of it at every level; the pool lasts 25-35 s of full rotation.
Creep auto-attack damage per second (raw, `w3u`): level 10 Evil Beorn 16, 23 Wild Owl 38, 35 Cold Ghost about 50, 45
Bonewalker 73, 50 Wailing Banshee 79, 52 Plague Abomination 100. A three-creep pull at 50 is about 250-300 raw.

### 2.4 What items give today
- **Mana: strong, mislabeled, underpriced.** The Sorcerer's best damage kit at 55 (Mourning Cowl +300 %, Mourning Weave
  3 +300 %) regenerates **49 MP/s = 147 % of his full rotation**; the Prophet's 213 %, the Mage's at 35 159 %. Paid
  15 VP per +100 %, i.e. about 2 VP per MP/s at 55, while 1 HP/s costs 5.
- **Health: honest but garnish.** Lines of 2-5 HP/s (10-25 VP). Bulwark Plate's +5 HP/s at 50 is 0.15 % of a geared
  Defender's ~3300 HP per second (11 minutes to refill) and 2 % of one Plague Abomination's hits.

### 2.5 Decision: keep both, make the numbers real
**Health Regeneration**: flat `Arel`, integer, **price 5 VP per 1 HP/s, unchanged at every level** (1 HP/s = 16.7 HP of
pool at 0.3 VP: it beats a Health line after 17 s of a fight; the Health price is flat, so a flat regen price stays
consistent). What changes: lines must be real (R3, at least 10 % of B), normal up to 30 % of B, **signature up to 60 %**:
the regenerating items now carry 12-20 HP/s instead of 2-5.

**Mana Regeneration**: stays `AIrm` (percent of the base rate; the only engine item ability for mana regeneration),
**shown as a percent** (`+150% Mana Regeneration`, `Imrp` 1.5), **price 0.4 VP per 1 %, flat** (+100 % = 40 VP; was 15).
Flat like Spell Power because its value grows with the wearer's Intelligence: at 50-55 +100 % is +6.5 MP/s for 40 VP
(about 6 VP per MP/s, the HP/s price scaled by the pool prices 5 x 0.4 / 0.3 = 6.7); a level-scaled price would let a
level-15 item carry +300 % that is worth +20 MP/s at 55.

| Band | B | HP/s normal / signature max | Mana Regeneration normal / signature max |
|---|---|---|---|
| 5 | 30 | 1 / 3 | 22 % / 45 % |
| 10 | 50 | 3 / 6 | 37 % / 75 % |
| 15 | 70 | 4 / 8 | 52 % / 105 % |
| 20 | 90 | 5 / 10 | 67 % / 135 % |
| 25 | 110 | 6 / 13 | 82 % / 165 % |
| 30 | 130 | 7 / 15 | 97 % / 195 % |
| 35 | 150 | 9 / 18 | 112 % / 225 % |
| 40 | 170 | 10 / 20 | 127 % / 255 % |
| 45 | 190 | 11 / 22 | 142 % / 285 % |
| 50 | 210 | 12 / 25 | 157 % / 315 % |

Values on items after this design: **HP/s** Broken Boots 3, Stolen Ring 1, Warlord's Breastplate 3, Runebound Amulet
**12**, Roadwarden Helm **15**, Signet of the Frozen Heart 5, Frostbound Girdle 8, Mourner's Shroud **18**, Bulwark Girdle
**20**; set tiers Roadwarden 3 +6, Frostbound 3 +8 (Bulwark 3 loses its +6). **Mana Regeneration** Sage Ring 40 %, Sage's
Sandals **100 %**, Sage's Ring of Wisdom 40 %, Starweave 50 %, Dawnlight 75 %, Exile's Vestments **150 %**, Frostweave
Hood **200 %**, Wintersong 100 %, Askara's Shroud 100 %, Shroudstep Boots **200 %**, Mourning Cowl **300 %**; Mourning
Weave 3 +150 % (was +300 %).

Result for mana: the Sorcerer's best damage kit at 55 regenerates 37.7 MP/s = **112 %** of his rotation (was 147 %),
Prophet 162 % (213 %), Mage at 35 140 % (159 %), Enchantress at 35 127 % (128 %): casters still sustain with their best
kits, the tooltip now says what they get, and a mana item costs what it gives.

Options not taken: flat MP/s (no item ability gives it: `AHab`-type auras are buffs the stat panel does not read, a
script writing `UNIT_RF_MANA_REGENERATION` would break the panel's own value); percent of maximum HP per second (`AUau`
with the percent flag is an aura buff, not in the panel); dropping the stats (the owner asked for regen items).

## 3. Catalogue

Columns: id, item, level, slot, source, old line (current map tooltip; Mana Regeneration as the tooltip writes it,
"+2" = +200 %), new line, VP old (map prices) → new (section 1 prices), tag. Source: "X gear" = boss X's gear slot,
quest = a quest reward, set = piece of that set. **Changed: 58 items. Signature: 30 of 95** (2-4 per band, R9).

**Quest rewards and boss gear below 25 (owner's item 5).** No item needs an over-budget allowance: they were 1.5-3.5 x
their budget (Heart of Wolfern 75 / 30, Paw of Bernaoz 115 / 50, Special Ring 140 / 50, Forest Hunter's Axe 140 / 50,
Apprentice Shirt 140 / 50, Amulet of Noaru 175 / 90), so "slightly above" would still be far above. Each is in its window
and, where it was a boss's headline drop, keeps an identity: Paw of Bernaoz (signature Strength), Forest Hunter's Axe
(signature Damage), Apprentice Shirt (signature Heal Power), Special Ring (the speed ring), Amulet of Noaru (the
Druid's signature Heal Power), Cloak of Noaru (signature All Stats), Bandit's Helmet (signature Strength). The GUI quest
rewards (`I00C I00D I008 I00K I00I I00A I015 I01L I02C`) and the Cospar / Deadly Way quest rewards are inside their
windows too. **Sting of Amatista `I02P` leaves the normal pool** (the uniques design takes it over).

### Band 5 (budget 30, window 27-33): 11 changed, 3 signature

| id | item | lvl | slot | source | old line (map) | new line | VP old → new | tag |
|---|---|---|---|---|---|---|---|---|
| `I006` | Simple Axe | 5 | one-hand | shop | +5 Damage, +3 Strength, -5% Attack Speed | **+8 Damage, +2 Strength** | 27 → 32 | signature: Damage |
| `I008` | Broken Boots | 5 | boots | quest, shop, creep | +3 Armor, +5 Agility | **+3 Health Regeneration, +4 Strength** | 65 → 31 | signature: Health Regeneration |
| `I009` | Wooden Shield | 5 | shield | shop | +3 Armor, +100 Health, +2 Health Regeneration | **+1 Armor, +50 Health** | 85 → 30 | even |
| `I00A` | Lost Ring | 5 | ring | Vulfern gear, quest, creep | +3 Armor, +3 Strength | **+1 Armor, +50 Health** | 57 → 30 | even |
| `I00D` | Catcher's Ring | 5 | ring | quest, creep | +5 Agility | **+4 Intelligence, +40 Mana** | 20 → 32 | even |
| `I00F` | Rookie Gloves | 5 | gloves | shop, creep | +3 All Stats | **+1 All Stats, +3 Agility, +1% Attack Speed** | 30 → 32 | even |
| `I00H` | Magic Branch | 5 | one-hand | shop, creep | +1 All Stats, +5% Spell Power, +5% Heal Power | **+1% Spell Power, +1% Heal Power, +1 All Stats** | 110 → 30 | even |
| `I00K` | Warrior's Helmet | 5 | head | Vulfern gear, quest, shop | +3 Armor, +3 All Stats | **+1 Armor, +4 Strength** | 75 → 31 | even |
| `I015` | Poor Man's Hood | 5 | head | quest, shop, creep | +3 All Stats | **+4 Intelligence, +40 Mana** | 30 → 32 | even |
| `I02A` | Heart of Wolfern | 5 | neck | Vulfern gear | +150 Health, +10 Damage | **+4 Strength, +50 Health** | 75 → 31 | even |
| `I02U` | Sage Ring | 5 | ring | Vulfern gear | +75 Mana | **+40% Mana Regeneration, +3 Intelligence** | 30 → 28 | signature: Mana Regeneration |

Unchanged: `I00C` Stolen Ring (+3 Agility, +50 Health, +1 Health Regeneration, 32 VP, even); `I00G` Iron Sword (+5 Damage, +2 Strength, +2 Agility, 31 VP, even); `I00I` Wooden Bow (+5 Damage, +3 Agility, 27 VP, even).

### Band 10 (budget 50, window 45-55): 9 changed, 4 signature

| id | item | lvl | slot | source | old line (map) | new line | VP old → new | tag |
|---|---|---|---|---|---|---|---|---|
| `I000` | Unusual Orb | 10 | orb | Taro gear, creep | +10% Spell Power, +5 Intelligence | **+3% Spell Power, +5 Intelligence** | 120 → 50 | even |
| `I00B` | Apprentice Shirt | 10 | chest | Bernaoz gear, shop, creep | +5 Intelligence, +50 Mana, +10% Heal Power | **+4% Heal Power, +3 Intelligence** | 140 → 52 | signature: Heal Power |
| `I00J` | Leather Cape | 10 | chest | Bernaoz gear, shop, creep | +5 Armor, +5 Agility, +3 Strength | **+2 Armor, +5 Agility** | 107 → 50 | even |
| `I00L` | Special Ring | 10 | ring | Bernaoz gear, creep | +150 Health, +5 Strength, +5 Armor, -2 Intelligence | **+4% Attack Speed, +3 Strength** | 140 → 52 | signature: Attack Speed |
| `I012` | Paw of Bernaoz | 10 | gloves | Bernaoz gear | +15 Damage, +5 Strength, +5% Attack Speed | **+8 Strength, +50 Health** | 115 → 47 | signature: Strength |
| `I01L` | Robber's Boots | 10 | boots | Bernaoz gear, quest, shop, creep, craft | +5 Damage, +3 Armor, +8 Agility | **+3 Movement Speed, +5 Agility** | 92 → 50 | even |
| `I01O` | Gloves of Clarity | 10 | gloves | Taro gear, creep, craft | +5 All Stats | **+5 Intelligence, +50 Mana, +1 All Stats** | 50 → 50 | even |
| `I01P` | Huntress Arrows | 10 | arrows | Taro gear, shop, creep | +5 Damage, +5 Agility | **+10 Damage, +5 Agility** | 35 → 50 | even |
| `I02C` | Forest Hunter's Axe | 10 | one-hand | Taro gear, quest, creep | +5 Strength, +5 Agility, +10 Movement Speed | **+13 Damage, +3 Strength** | 140 → 51 | signature: Damage |

### Band 15 (budget 70, window 63-77): 5 changed, 3 signature

| id | item | lvl | slot | source | old line (map) | new line | VP old → new | tag |
|---|---|---|---|---|---|---|---|---|
| `I014` | Gladiator's Belt | 15 | belt | shop | +300 Health, +35 Damage | **+12 Strength, +50 Health** | 195 → 63 | signature: Strength |
| `I02G` | Scout's Staff | 15 | one-hand | Taro gear, creep | +50 Mana, +10% Heal Power, +5 Intelligence | **+2% Spell Power, +2% Heal Power, +8 Intelligence** | 140 → 72 | even |
| `I02H` | Robust Leather Boots | 15 | boots | creep | +50 Health, +3 Armor, +3 All Stats | **+3 Movement Speed, +2 Armor, +3 Strength** | 90 → 72 | even |
| `I02I` | Sword of the Wise Knight | 15 | one-hand | Amatista gear | +15 Damage, +5 Strength, +3 Intelligence | **+15 Damage, +5 Strength** | 77 → 65 | even |
| `I02N` | Sage's Sandals | 15 | boots | Amatista gear, creep, craft, Sage set | +3 All Stats, +5 Intelligence, +50 Mana | **+100% Mana Regeneration, +8 Intelligence** | 70 → 72 | signature: Mana Regeneration |

Unchanged: `I01E` Warlord's Helmet (+3 Armor, +3 Strength, +50 Health, 72 VP, even); `I024` Huntress's Quiver (+5 Agility, +3 All Stats, +50 Health, 65 VP, even); `I026` Bandit's Gloves (+5 Agility, +5% Attack Speed, 70 VP, signature: Attack Speed).

### Band 20 (budget 90, window 81-99): 5 changed, 3 signature

| id | item | lvl | slot | source | old line (map) | new line | VP old → new | tag |
|---|---|---|---|---|---|---|---|---|
| `I007` | Cloak of Noaru | 20 | head | Noaru gear | +8 All Stats | **+6 All Stats, +100 Health** | 80 → 90 | signature: All Stats |
| `I013` | Amulet of Noaru | 20 | neck | Noaru gear | +150 Health, +200 Mana, +5 All Stats | **+6% Heal Power, +8 Intelligence** | 175 → 92 | signature: Heal Power |
| `I01R` | Huntress's Enhanced Arrows | 20 | arrows | craft, Huntress set | +5 Damage, +3 Agility, +3 Intelligence, +5% Attack Speed | **+10 Damage, +4% Attack Speed, +5 Agility** | 89 → 90 | even |
| `I027` | Bandit's Helmet | 20 | head | Noaru gear, creep, craft, Bandit set | +8 Strength, +3 Agility, +150 Health | **+15 Strength, +100 Health** | 89 → 90 | signature: Strength |
| `I02O` | Sage's Ring of Wisdom | 20 | ring | Noaru gear, creep, craft, Sage set | +8 Intelligence, +100 Mana, +1 Mana Regeneration | **+8 Intelligence, +100 Mana, +40% Mana Regeneration** | 87 → 88 | even |

Unchanged: `I01Q` Huntress's Battle Bow (+20 Damage, +6 Agility, 84 VP, even); `I021` Warlord's Shield (+4 Armor, +3 Strength, +50 Health, 87 VP, even); `I028` Bandit's Axe (+20 Damage, +8 Strength, 92 VP, even); `I02B` Warlord's Breastplate (+3 Armor, +100 Health, +3 Health Regeneration, 90 VP, even); `I02M` Cloak of the Sage (+100 Health, +100 Mana, +2% Spell Power, 90 VP, even).

### Band 25 (budget 110, window 99-121; two-hand 198): 4 changed, 3 signature

| id | item | lvl | slot | source | old line (map) | new line | VP old → new | tag |
|---|---|---|---|---|---|---|---|---|
| `I031` | Starweave Scepter | 25 | one-hand | shop | +6% Spell Power, +3% Spell Critical Chance, +10% Casting Speed, +1 Mana Regeneration | **+5% Spell Power, +22% Casting Speed, +50% Mana Regeneration** | 113 → 114 | signature: Casting Speed |
| `I032` | Dawnlight Chalice | 25 | neck | shop | +4% Heal Power, +3% Spell Critical Chance, +2 Mana Regeneration, +5 Intelligence | **+4% Heal Power, +3% Spell Critical Chance, +75% Mana Regeneration, +5 Intelligence** | 108 → 108 | even |
| `I033` | Runebound Amulet | 25 | neck | shop | +5 All Stats, +100 Health, +5 Health Regeneration | **+12 Health Regeneration, +5 All Stats** | 105 → 110 | signature: Health Regeneration |
| `I042` | Executioner's Greataxe | 25 | two-hand | shop | +40 Damage, +5 Strength, +3% Critical Chance, +20% Critical Damage | **+40 Damage, +40% Critical Damage** | 204 → 200 | signature: Critical Damage |

Unchanged: `I02Z` Ironclad Bastion (+4 Armor, +100 Health, +4% Parry, 110 VP, even); `I030` Bladestorm Edge (+20 Damage, +3% Attack Speed, +3% Critical Chance, 114 VP, even); `I034` Windstrider Boots (+5 Movement Speed, +8 Agility, +4% Dodge, 102 VP, even).

### Band 30 (budget 130, window 117-143): 4 changed, 3 signature

| id | item | lvl | slot | source | old line (map) | new line | VP old → new | tag |
|---|---|---|---|---|---|---|---|---|
| `I58B` | Exile's Vestments | 30 | chest | Cospar gear, quest, Exile's set | +8 Intelligence, +100 Mana, +2 Mana Regeneration, +100 Health | **+150% Mana Regeneration, +10 Intelligence, +100 Health** | 132 → 130 | signature: Mana Regeneration |
| `I58C` | Highwayman's Gloves | 30 | gloves | Cospar gear, quest, Highwayman's set | +8 Agility, +5% Attack Speed, +3% Critical Chance, +100 Health | **+8% Critical Chance, +4% Attack Speed, +100 Health** | 136 → 134 | signature: Critical Chance |
| `I58D` | Roadwarden Hauberk | 30 | chest | Cospar gear, quest, Roadwarden set | +4 Armor, +200 Health, +2 Health Regeneration | **+3 Armor, +200 Health, +5% Parry** | 130 → 130 | even |
| `I590` | Roadwarden Helm | 30 | head | craft, Roadwarden set | +8 Strength, +150 Health, +2 Armor, +4% Parry | **+15 Health Regeneration, +8 Strength, +50 Health** | 127 → 122 | signature: Health Regeneration |

Unchanged: `I588` Roadwarden Bulwark (+4 Armor, +150 Health, +5% Parry, 130 VP, even); `I589` Highwayman's Dirk (+20 Damage, +4% Critical Chance, +20% Critical Damage, 132 VP, even); `I58A` Exile's Prayer Orb (+3% Spell Power, +3% Heal Power, +4% Spell Critical Chance, +10 Intelligence, 124 VP, even); `I591` Exile's Prayer Beads (+5% Spell Power, +4% Spell Critical Chance, +20% Spell Critical Damage, +5 Intelligence, 124 VP, even); `I592` Highwayman's Softsteps (+5 Movement Speed, +12 Agility, +5% Dodge, 123 VP, even).

### Band 35 (budget 150, window 135-165; two-hand 270): 4 changed, 2 signature

| id | item | lvl | slot | source | old line (map) | new line | VP old → new | tag |
|---|---|---|---|---|---|---|---|---|
| `I039` | Rimeguard Helm | 35 | head | Balar gear, creep | +4 Armor, +8 Strength, +100 Health, +5% Parry | **+5 Armor, +8 Strength, +150 Health** | 147 → 152 | even |
| `I03A` | Frostfang Cleaver | 35 | one-hand | Cronk gear, creep | +30 Damage, +4% Critical Chance, +15% Critical Damage | **+30 Damage, +8% Critical Chance** | 152 → 154 | signature: Critical Chance |
| `I03C` | Wintersong Orb | 35 | orb | Askara gear, creep | +8% Heal Power, +4% Spell Critical Chance, +2 Mana Regeneration, +5 Intelligence | **+8% Heal Power, +4% Spell Critical Chance, +100% Mana Regeneration, +5 Intelligence** | 154 → 164 | even |
| `I03F` | Frostweave Hood | 35 | head | shop | +12 Intelligence, +3 Mana Regeneration, +200 Health | **+200% Mana Regeneration, +12 Intelligence, +50 Health** | 153 → 143 | signature: Mana Regeneration |

Unchanged: `I03B` Glacial Spire (+7% Spell Power, +5% Spell Critical Chance, +20% Spell Critical Damage, +5 Intelligence, 150 VP, even); `I03D` Hoarfrost Treads (+10 Movement Speed, +4% Dodge, +100 Health, 150 VP, even); `I03E` Signet of the Frozen Heart (+8 All Stats, +150 Health, +5 Health Regeneration, 150 VP, even); `I03G` Glacier Mantle (+10 Strength, +250 Health, +5% Dodge, 140 VP, even); `I043` Glacierbreaker Maul (+55 Damage, +15 Strength, +5% Critical Chance, 265 VP, even).

### Band 40 (budget 170, window 153-187): 5 changed, 2 signature

| id | item | lvl | slot | source | old line (map) | new line | VP old → new | tag |
|---|---|---|---|---|---|---|---|---|
| `I03O` | Frostbound Cuirass | 40 | chest | Balar gear, craft, Frostbound set | +5 Armor, +250 Health, +4 Health Regeneration | **+5 Armor, +200 Health, +6% Parry** | 170 → 165 | even |
| `I03P` | Frostbound Girdle | 40 | belt | Balar gear, Frostbound set | +10 Strength, +250 Health, +2 Armor, +4% Parry | **+8 Health Regeneration, +10 Strength, +300 Health** | 165 → 170 | even |
| `I03Q` | Askara's Shroud | 40 | chest | Askara gear, Askara's set | +15 Intelligence, +250 Health, +2 Mana Regeneration | **+15 Intelligence, +250 Health, +100% Mana Regeneration** | 165 → 175 | even |
| `I03R` | Askara's Hushwand | 40 | one-hand | Askara gear, creep, craft, Askara's set | +9% Spell Power, +10% Casting Speed, +2 Mana Regeneration, +8 Intelligence | **+8% Spell Power, +35% Casting Speed, +5 Intelligence** | 172 → 170 | signature: Casting Speed |
| `I03V` | Packleader's Grips | 40 | gloves | Cronk gear, craft, Packleader's set | +12 Agility, +8% Attack Speed, +150 Health | **+12% Attack Speed, +12 Agility** | 173 → 168 | signature: Attack Speed |

Unchanged: `I03H` Rimehide Gauntlets (+10 Strength, +8% Attack Speed, +6% Critical Chance, 168 VP, even); `I03N` Frostbound Aegis (+6 Armor, +5 Strength, +100 Health, +6% Parry, 170 VP, even); `I03S` Askara's Pendant (+6% Spell Power, +5% Spell Critical Chance, +20% Spell Critical Damage, +10 Intelligence, 160 VP, even); `I03T` Packleader's Longbow (+30 Damage, +8 Agility, +6% Critical Chance, 170 VP, even); `I03U` Packleader's Arrows (+25 Damage, +6% Attack Speed, +15% Critical Damage, 165 VP, even).

### Band 45 (budget 190, window 171-209; two-hand 342): 6 changed, 3 signature

| id | item | lvl | slot | source | old line (map) | new line | VP old → new | tag |
|---|---|---|---|---|---|---|---|---|
| `I500` | Gravewarden Helm | 45 | head | creep | +6 Armor, +10 Strength, +100 Health, +6% Parry | **+6 Armor, +12 Strength, +150 Health** | 190 → 183 | even |
| `I501` | Ossuary Greataxe | 45 | two-hand | craft | +60 Damage, +20 Strength, +5% Critical Chance, +6% Parry | **+60 Damage, +25 Strength, +5% Attack Speed** | 330 → 330 | even |
| `I502` | Bonecarver | 45 | one-hand | quest, creep | +30 Damage, +8 Strength, +4% Critical Chance, +6% Parry | **+35 Damage, +10 Strength, +5% Critical Chance** | 184 → 185 | even |
| `I503` | Deadeye Longbow | 45 | bow | creep | +30 Damage, +6% Critical Chance, +25% Critical Damage | **+30 Damage, +50% Critical Damage** | 188 → 190 | signature: Critical Damage |
| `I506` | Shroudstep Boots | 45 | boots | craft | +10 Movement Speed, +10 Intelligence, +3 Mana Regeneration | **+10 Movement Speed, +200% Mana Regeneration** | 185 → 180 | signature: Mana Regeneration |
| `I530` | Mourner's Shroud | 45 | cloak | shop | +10 Strength, +300 Health, +2 Armor, +6% Dodge | **+18 Health Regeneration, +10 Strength, +3 Armor** | 190 → 175 | signature: Health Regeneration |

Unchanged: `I504` Rotwood Staff (+9% Spell Power, +6% Spell Critical Chance, +12% Casting Speed, +10 Intelligence, 190 VP, even); `I505` Wailing Censer (+9% Heal Power, +6% Spell Critical Chance, +20% Spell Critical Damage, +8 Intelligence, 188 VP, even); `I531` Gravewatch Signet (+8 All Stats, +150 Health, +4% Critical Chance, +4% Spell Critical Chance, 181 VP, even).

### Band 50 (budget 210, window 190-230): 5 changed, 4 signature

| id | item | lvl | slot | source | old line (map) | new line | VP old → new | tag |
|---|---|---|---|---|---|---|---|---|
| `I511` | Bulwark Plate | 50 | chest | Grif gear, craft, Bulwark set | +6 Armor, +300 Health, +5 Health Regeneration | **+6 Armor, +300 Health, +7% Parry** | 205 → 215 | even |
| `I512` | Bulwark Girdle | 50 | belt | Grif gear, quest, Bulwark set | +15 Strength, +250 Health, +3 Armor, +4% Parry | **+20 Health Regeneration, +15 Strength, +200 Health** | 200 → 220 | signature: Health Regeneration |
| `I513` | Mourning Cowl | 50 | head | creep, craft, Weave set | +12 Intelligence, +5% Spell Power, +3 Mana Regeneration, +200 Health | **+300% Mana Regeneration, +12 Intelligence, +5% Spell Power** | 203 → 218 | signature: Mana Regeneration |
| `I514` | Mourning Robe | 50 | chest | Grif gear, quest, Weave set | +15 Intelligence, +200 Health, +9% Heal Power | **+13% Heal Power, +15 Intelligence** | 210 → 190 | signature: Heal Power |
| `I517` | Ghoulfang Grips | 50 | gloves | Grif gear, craft, Ghoulhide set | +12 Agility, +9% Attack Speed, +7% Critical Chance | **+12% Critical Chance, +12 Agility, +5% Attack Speed** | 194 → 194 | signature: Critical Chance |

Unchanged: `I510` Bulwark Tower Shield (+7 Armor, +7 Strength, +150 Health, +6% Parry, 208 VP, even); `I515` Mourning Sigil (+7% Spell Power, +5% Heal Power, +6% Spell Critical Chance, +30% Spell Critical Damage, 201 VP, even); `I516` Ghoulhide Jerkin (+20 Agility, +300 Health, +7% Dodge, 205 VP, even); `I518` Ghoulhide Boots (+10 Movement Speed, +15 Agility, +7% Dodge, 195 VP, even); `I532` Ashen Gauntlets (+15 Strength, +10% Attack Speed, +6% Critical Chance, 208 VP, even).

## 4. Set tiers

A tier is 50 % of B of the set's level (level 50: 105 VP, window 95-115).

| Set | Tier | Old → new | VP old → new | Why |
|---|---|---|---|---|
| Gravewatch Bulwark | 3 | +12 Strength, +6 Health Regeneration, +5% Parry → **+12 Strength, +200 Health** | 103 → 108 | Parry only on shields and chests; the set's Parry now comes from the Tower Shield (6) and the Plate (7), its regeneration from the Girdle (20) |
| Mourning Weave | 3 | +15 Intelligence, +3 Mana Regeneration (+300 %) → **+10 Intelligence, +150% Mana Regeneration** | 105 → 100 | +300 % costs 120 VP at the new price; the set stays the mana set (Cowl 300 % + tier 150 %) |

Every other tier is unchanged (Roadwarden 3 +6 HP/s and Frostbound 3 +8 HP/s pass the new prices: 62 / 65 and 80 / 85).
Ghoulhide 2 (+25 % Critical Damage) now sits beside the signature Critical Chance gloves of the same set: Ghoulhide is
the crit set. Frostbound becomes "Parry on the shield and cuirass, regeneration on the girdle and the tier".

## 5. Archetype totals before / after

Same model as `item_refactor.md` 3.3, recomputed by script (local search with restarts over every legal 6-item kit of
items up to that level, set tiers included, one unique allowed with its current line, `I02P` excluded on both sides).
Physical index = auto-attack damage per second against 0 armor with crit; caster index = one cast (Ice Magic rank 5 at
35, Flamestrike at 55) with Spell Power and spell crit; healer index = one heal (Stream of Light at 35, Magic of Light at
55); tank index = effective health against 50 % auto attacks, 25 % physical skills, 25 % magic, **plus 30 s of the kit's
HP/s** (new: the model must see regeneration); Paladin / Fallen = tank index x attack (and Holy Shock) index, both
relative to the bare hero. "Clean" = yesterday's map without the 17 items below 25 that were more than 1.2 x their
budget (they are what the owner asked to fix; item 5).

| Class | Level | Before (map) | Before, clean | After | vs clean | vs map | Line after |
|---|---|---|---|---|---|---|---|
| Berserk (Rage Strike 5) | 35 | 186 (Gladiator's Belt, 2 Cleavers) | 154 | 155 | +1 % | -17 % | 2 Frostfang Cleavers, Highwayman's Gloves: item crit 24 % + 20 % at x2.5 |
| Archer | 35 | 166 | 141 | 136 | -4 % | -18 % | Battle Bow, Quiver, Cleaver, Highwayman's set pieces |
| Mage | 35 | 695 | 695 | 695 | 0 % | 0 % | two Glacial Spires, Frostweave Hood; mana 140 % of the rotation |
| Enchantress | 35 | 634 | 590 | 596 | +1 % | -6 % | Exile's set; mana 127 % |
| Knight | 35 | 5975 | 5975 | 6277 | +5 % | +5 % | Runebound (12 HP/s), Roadwarden Helm (15 HP/s): HP/s 18 → 38, HP 1150 → 900, Parry 9 → 10 |
| Berserk (Rage Strike 5) | 55 | 371 | 338 | 351 | +4 % | -6 % | Rootrender, Ghoulhide set (Ghoulfang 12 % crit), two Gravewatch Signets: crit 22 → 27 % items + 20 %, x3.05 |
| Herald (Lethal Precision 4) | 55 | 485 | 449 | 446 | -1 % | -8 % | Packleader's set, Collar, Ghoulhide set |
| Sorcerer | 55 | 595 | 595 | 585 | -2 % | -2 % | Seal, two Rotwood Staves, Mourning set; mana 147 % → 112 % |
| Prophet | 55 | 520 | 520 | 526 | +1 % | +1 % | Mourning Robe 13 % Heal Power; mana 213 % → 162 % |
| Defender | 55 | 11970 | 11970 | 12960 | +8 % | +8 % | HP/s 19 → 46, HP 1600 → 1500, Armor 27 → 25, Parry 21 + Dodge 6 → Parry 13 |
| Paladin | 55 | 12.8 | 12.8 | 14.5 | **+13 %** | +13 % | Bulwark Plate + Girdle, Mourner's Shroud, Gravewarden, Rootrender, Ashen Gauntlets |
| Fallen | 55 | 15.3 | 15.3 | 17.6 | **+15 %** | +15 % | Bulwark Plate + Girdle, Ghoulhide gloves / boots, Rootrender, Mourner's |

- Physical, caster and healer classes stay within ±4 % of yesterday's clean totals; the loss against the map (-6 to
  -18 %) is Gladiator's Belt (195 VP at level 15) and the other below-25 outliers, the owner's item 5.
- Tanks trade burst health for sustain: without the 30 s of regeneration the Defender's index is -10 % (Parry 21 → 13,
  HP -100), with it +8 %. Against 300 raw damage per second (a pull at 50) 46 HP/s is 15 % of the incoming damage.
- **Hybrids +13 / +15 %** (the one archetype above +10 %): they pick both regenerating pieces (Bulwark Girdle, Mourner's
  Shroud) and lost 8-10 % in yesterday's refactor; against the map before the first refactor they are about +4 %.
  Kept on purpose (decision 7.8); fallback if they feel too sturdy: Bulwark Girdle 16 HP/s and Mourner's Shroud 15 HP/s
  (+40 / +45 Health to stay in the window) brings them to about +8 %.
- Highest single lines: Critical Chance 12 % (Ghoulfang Grips), Critical Damage 50 % (Deadeye Longbow), Casting Speed
  35 % (Askara's Hushwand; two wands 70 %), Spell Critical Chance 6 % (unchanged), Dodge 7 %, Parry 7 %. A 6-item kit
  reaches at most 36 % item Critical Chance (two Frostfang Cleavers, Ghoulfang Grips, two Gravewatch Signets; the
  Berserk's best kit prefers Rootrender at 27 %) and 24 % item avoidance (R10), far from the 50 % cap.

## 6. For the implementer

### 6.1 New bonus abilities (17; ops file e.g. `tools/objops/feat-item-refactor-2_w3a.json`, `like` an existing one of the base, names in the `!!Strength` style)

| Placeholder | Base (like) | Field = value | Items |
|---|---|---|---|
| NEW-D8 | `AItc` (A01V) | `Iatt` 8 | I006 |
| NEW-D10 | `AItc` (A01V) | `Iatt` 10 | I01P, I01R |
| NEW-D13 | `AItc` (A01V) | `Iatt` 13 | I02C |
| NEW-STR2 | `AIx4` (A00D) | `Istr` 2, `Iagi` 0, `Iint` 0 | I006 |
| NEW-STR4 | `AIx4` (A00D) | `Istr` 4 | I008, I00K, I02A |
| NEW-INT4 | `AIx4` (A00F) | `Iint` 4 | I00D, I015 |
| NEW-A1 | `AId5` (A00Z) | `Idef` 1 | I009, I00A, I00K |
| NEW-M40 | `AIbm` (A00M) | `Iman` 40 | I00D, I015 |
| NEW-AS1 | `AIsx` (A060) | `Isx1` 0.01 | I00F |
| NEW-MS3 | `AIms` (A078) | `Imvb` 3 | I01L, I02H |
| NEW-MR40 | `AIrm` (A077) | `Imrp` 0.40 | I02U, I02O |
| NEW-MR50 | `AIrm` (A077) | `Imrp` 0.50 | I031 |
| NEW-MR75 | `AIrm` (A077) | `Imrp` 0.75 | I032 |
| NEW-HR12 | `Arel` (A05Q) | `Ihpr` 12 | I033 |
| NEW-HR15 | `Arel` (A05Q) | `Ihpr` 15 | I590 |
| NEW-HR18 | `Arel` (A05Q) | `Ihpr` 18 | I530 |
| NEW-HR20 | `Arel` (A05Q) | `Ihpr` 20 | I512 |

All new damage abilities go into `attackBonusAbilities` (`core/stats.lua`); the `AIsx`, `AIrm` and `Arel` copies into
`StatPanel.ATTACK_SPEED`, `MANA_REGEN`, `LIFE_REGEN` (`tests/stat_panel_abilities_test.py` enforces it). Set-only
abilities whose **value** changes (no item uses them): `A5IL` `Iint` 15 → 10, `A5IM` `Imrp` 3 → 1.5, `A5IK` `Ilif`
100 → 200 (unused since 2026-12-08, becomes Bulwark tier 3's Health). Existing item abilities that no item used and
that come back: `A011` (`Idef` 5), `A05N` (`Imrp` 1.5), `A5I4` (`Istr` 25), `A5ID` (`Isx1` 0.12), `A5IE` (All Stats 6).
Item abilities no item uses afterwards (leave them in the map): `A00O`, `A01U`, `A05F`, `A05U`, `A065`, `A581`, `A5IC`,
stock `AId5` (and `A046`, if the uniques design drops it from `I02P`).

### 6.2 `iabi` and `item_stats.lua` per changed item

| Item | New `iabi` | `item_stats.lua` row | Old `iabi` |
|---|---|---|---|
| `I006` | NEW-STR2,NEW-D8 | — | A00D,A01V,A01U |
| `I008` | NEW-STR4,A05L | — | A00C,A00Z |
| `I009` | NEW-A1,A00K | — | A00Z,A05P,A581 |
| `I00A` | NEW-A1,A00K | — | A00Z,A00D |
| `I00D` | NEW-INT4,NEW-M40 | — | A00C |
| `I00F` | A004,A00B,NEW-AS1 | — | A00H |
| `I00H` | A004 | spellPower = 0.01, healPower = 0.01 | A004 |
| `I00K` | NEW-STR4,NEW-A1 | — | AId5,A00H |
| `I015` | NEW-INT4,NEW-M40 | — | A00H |
| `I02A` | NEW-STR4,A00K | — | A01V,A01V,A00J |
| `I02U` | A00F,NEW-MR40 | — | A05F |
| `I000` | A00G | spellPower = 0.03 | A00G |
| `I00B` | A00F | healPower = 0.04 | A00G,A00M |
| `I00J` | A00C,A066 | — | A00D,A00C,AId5 |
| `I00L` | A00D,A06B | — | A00O,A00J,AId5 |
| `I012` | A05S,A00K | — | A02V,A00E,A02I |
| `I01L` | A00C,NEW-MS3 | — | A00B,A01V,A00C,A00Z |
| `I01O` | A004,A00G,A00M,A03H (the Restores 25 Mana use stays) | — | A03H,A00I |
| `I01P` | A00C,NEW-D10 | — | A01V,A00C |
| `I02C` | A00D,NEW-D13 | — | A00E,A00C,A05R |
| `I014` | A05W,A00K | — | A02X,A02W |
| `I02G` | A05O | spellPower = 0.02, healPower = 0.02 | A00G,A00M |
| `I02H` | A00D,A066,NEW-MS3 | — | A00K,A00H,A00Z |
| `I02I` | A00E,A02V | — | A00E,A02V,A00F |
| `I02N` | A05O,A077 | — | A00H,A00G,A00M |
| `I007` | A5IE,A05P | — | A00H,A00I |
| `I013` | A05O | healPower = 0.06 | A00I,A00J,A00L,A00L |
| `I01R` | A00C,NEW-D10,A06B | — | A01V,A00F,A02I,A00B |
| `I027` | A05X,A05P | — | A05S,A00B,A00J |
| `I02O` | A05O,A00L,NEW-MR40 | — | A05O,A00L,A077 |
| `I031` | NEW-MR50 | spellPower = 0.05, castingSpeed = 0.22 | A077 |
| `I032` | A00G,NEW-MR75 | healPower = 0.04, spellCritChance = 0.03 | A069,A00G |
| `I033` | A00I,NEW-HR12 | — | A00I,A05P,A05Q |
| `I042` | A06K | critDamage = 0.40 | A06K,A00E |
| `I58B` | A05I,A05P,A05N | — | A05O,A00L,A069,A05P |
| `I58C` | A05P,A06B | critChance = 0.08 | A06D,A02I,A05P |
| `I58D` | A00Z,A063 | parry = 0.05 | A06I,A063,A581 |
| `I590` | A05S,A00K,NEW-HR15 | — | A05S,A00J,A066 |
| `I039` | A05S,A011,A00J | — | A06I,A05S,A05P |
| `I03A` | A05V | critChance = 0.08 | A05V |
| `I03C` | A00G,A077 | healPower = 0.08, spellCritChance = 0.04 | A069,A00G |
| `I03F` | A067,A00K,A069 | — | A067,A3R2,A063 |
| `I03O` | A011,A063 | parry = 0.06 | A05U,A064,A065 |
| `I03P` | A5I1,A02X,A5I8 | — | A5I1,A064,A066 |
| `I03Q` | A5I6,A064,A077 | — | A5I6,A064,A069 |
| `I03R` | A00G | spellPower = 0.08, castingSpeed = 0.35 | A069,A05O |
| `I03V` | A06F,A5ID | — | A06F,A06G,A00J |
| `I500` | A05W,A062,A00J | — | A062,A5I1,A05P |
| `I501` | A5I4,A5I9,A02I | — | A5I9,A5I3 |
| `I502` | A5I1,A02W | critChance = 0.05 | A05V,A05S |
| `I503` | A05V | critDamage = 0.50 | A05V |
| `I506` | A069,A05R | — | A05R,A05I,A3R2 |
| `I530` | A5I1,A00Z,NEW-HR18 | — | A5I1,A02X,A066 |
| `I511` | A062,A02X | parry = 0.07 | A062,A02X,A05Q |
| `I512` | A05X,A063,NEW-HR20 | — | A05X,A064,A00Z |
| `I513` | A067,A3R2 | spellPower = 0.05 | A067,A3R2,A063 |
| `I514` | A5I6 | healPower = 0.13 | A5I6,A063 |
| `I517` | A06F,A02I | critChance = 0.12 | A06F,A5IC |

`src/systems/item_stats.lua` loses the rows of `I039`, `I03P`, `I500`, `I501`, `I512`, `I530`, `I590` (Parry gone, no other
scripted stat) and gains `I013 {healPower = 0.06}`, `I511 {parry = 0.07}`, `I03O {parry = 0.06}`, `I58D {parry = 0.05}`;
the rows of `I000`, `I00B`, `I00H`, `I02G`, `I031`, `I03A`, `I03R`, `I042`, `I502`, `I503`, `I514`, `I517`, `I58C`
change as in 6.2. The unique rows (`I03W`, `I520`, `I522`, `I597`) belong to the uniques design. 50 rows after.

`src/systems/item_sets.lua`: Gravewatch Bulwark `tiers = {[2] = {"A5IG", "A5IH"}, [3] = {"A5II", "A5IK"}}`, no
`stats` (A5IJ unused); Mourning Weave unchanged in code (A5IL / A5IM values change). Buff texts (`fube`, w3h) of B5I1 /
B5I2 and B5I4 / B5I5 to the new tier lines in the existing format, e.g. `|cff00f000+150%|r Mana Regeneration`.

### 6.3 Tooltips
Lines in the order of the new line; `ides` = `utub`. **Mana Regeneration is now a percent line on every item and set
text**: `|cff00f000+150%|r Mana Regeneration` (the eleven items of 2.5 and Mourning Weave). Removed hidden lines: Simple
Axe's "-5% Attack Speed", Special Ring's "-2 Intelligence". Gloves of Clarity keeps "Restores 25 Mana / Cooldown: 60 sec.".
`ai_docs/style.md` glossary row: Mana Regeneration = "% of the hero's base mana regeneration".

### 6.4 `tools/item_style.py`
- `PRICES["Mana Regeneration"]` = 0.4 (per 1 %); `PERCENT` gains "Mana Regeneration"; `STAT_KEYS` unchanged.
- `NEW_STAT_SLOTS["Parry"] = {"shield", "chest"}` (also set by the uniques design; one edit).
- Section 1 as code: `normal_limit(stat, level, words, budget)` and `signature_limit(...)` (R4, R5), `SIGNATURE_SLOTS`
  extra (Attack Speed and Casting Speed on rings), `NEVER_SIGNATURE` {Armor, Dodge, Parry}, `SLOTS` for the old stats
  (R6), `DEAD_PAIRS` (R8), the 10 % line floor (R3), 2-4 / 2-3 lines; `item_stat_problems` returns the tag; drop the
  `level < NEW_STAT_LEVEL: return` shortcut so levels 5-24 run every rule except the new stats.
- `stats_lint` adds the band rules (R9: signature count, same-slot kinds) and R10 (best avoidance under 40 %).
- A `report` mode that prints code, level, slot, VP, tag per item helps the vault export (6.5).
- The scratch implementation of all of this (`rules.py`, `newlines.py` in this session's scratchpad) passes 95 / 95.

### 6.5 `tools/vault_items.py`
`VP_COST` imports `PRICES`; the parser must read `+150% Mana Regeneration` as 150 % (today it reads `+3` as 3 units).
Add the tag (even / signature: stat) to the generated item properties (`tag:`), so the owner can filter signature items
in Obsidian. Then `python3 tools/vault_export.py` in the main checkout and one `6 Changelog.md` line.

### 6.6 Tests and autotests that pin old lines (update them, do not loosen)
- `tests/item_refactor_test.py` parses `item_refactor.md`'s catalogue: point it at this design's section 3 (rows `| \`CODE\`
  | name | level | slot | source | old | **new** | VP | tag |`) for the 58 items and at the first design for the rest; its
  `NEW_ABILITIES` and `POINTS` (`Imrp` is now a percent) follow 6.1; its `kept` set loses I000, I00B, I00H, I02G, I514.
- `tests/item_rules_test.py` (stats lint over every item, glossary), `tests/deadly_way_items_test.py` / `.lua` (VP of the
  45-55 items: price Mana Regeneration at 0.4 per %, `I512` / `I514` / `I518` quest windows), `tests/quest_rewards_test.py`
  (Bandit pieces I58B, I58C, I58D, I590 and their tiers), `tests/stats_test.lua` (I00H, I000, I02G, I00B, I031 values),
  `tests/item_sets_test.lua` (Bulwark tier 3 abilities), `tests/stat_panel_abilities_test.py` (new abilities).
- Autotests: `stats.lua` (I00B heal power 0.10 → 0.04, I00H 0.05 / 0.05 → 0.01 / 0.01, I02G, I031 carried by the pet),
  `heal.lua` (I02G heal power), `item_refactor.lua` (`ir_*` tables of every changed item; `ir_new_bonus_abilities` measured
  `A3R2` on I03F, which now carries `A069`: measure `A3R2` on I513), `stat_panel.lua` (`stat_panel_measured_rates` uses
  I031's `A077`; I031 now has NEW-MR50: switch the measurement to I03Q or I03C, which carry `A077`, or expect 1.5 x),
  `fv_items.lua`, `deadly_way_items.lua`, `bandit_sets.lua`, `bandit_quests.lua`, `item_sets.lua` (Huntress, Bandit, Sage
  pieces), `items.lua`, `professions.lua` (I00B / I00H carried over the swap), `save_load.lua` (I00H), `pet.lua` (I00A,
  I00J), `bosses.lua` (Noaru's I007 / I013). Add one in-game check per new ability base (an `Arel` 20, an `AIrm` 0.5, an
  `AIsx` 0.01) against the measured rate.
- Work order: w3a ops (17 new, 3 value edits) → w3t (`iabi`, `ides`, `utub` of 58 items) → w3h (4 `fube`) →
  `item_stats.lua`, `item_sets.lua`, `stat_panel.lua`, `core/stats.lua` → `item_style.py`, `vault_items.py`, tests →
  `python3 tools/build.py`, `python3 tools/test.py`, `objedit diffgit . HEAD` → the autotests above.

## 7. Decisions made here (owner away)

1. **Signature = one line above its normal limit** (R4 / R5), not a tag the designer sets: the lint derives it. Limits:
   chances and crit damages 2 x the per-item limit, Casting Speed 3 x (it is cheap, 2 VP), regeneration 60 % of the
   budget, other old stats 85 %; Armor, Dodge, Parry never (cap safety).
2. **Speed ring** = Attack Speed (Special Ring, level 10) — rings may carry a signature Attack Speed or Casting Speed line.
   Movement Speed stays boots-only (item move speed does not stack; a ring would only replace the boots).
3. **Signature share**: 30 of 95 items, 2-4 per band (R9: at least 2, at most half).
4. **Mana Regeneration** stays the percent ability, shown in percent, 0.4 VP per 1 % flat; **Health Regeneration** stays
   flat at 5 VP, with real line sizes (section 2).
5. **Parry** only on shields and chests; the three tank sets keep their Parry through the chest (Roadwarden Hauberk 5 %,
   Frostbound Cuirass 6 %, Bulwark Plate 7 %); Gravewatch Bulwark tier 3 loses its Parry.
6. **Below 25**: every item in its window, no over-budget allowance, no hidden negatives; off-slot Damage removed
   (belt, neck, gloves, boots), Movement Speed off the Forest Hunter's Axe, Intelligence off the two Damage weapons.
7. **Archetype choice matrix** checked with a 15-level window (10 below, 5 above) and weapon = one slot; band 5 (base
   heroes) has no tank cell.
8. **Hybrids +13 / +15 %** accepted (yesterday -8 / -10 %), all from regeneration; the fallback is in section 5.
9. Executioner's Greataxe drops its Critical Chance for +40 % Critical Damage (a Berserk axe through Rage Strike's 20 %);
   Ossuary Greataxe becomes the no-crit Strength axe for Fallen, Paladin and Rider; Deadeye Longbow is the crit-damage bow.
10. Tank index now counts 30 s of HP/s (without it no regeneration item could ever win a kit).

## 8. As built (2026-12-08)

Objects: `tools/objops/feat-item-refactor-2_w3a.json` (the 17 abilities of 6.1 in table order, NEW-D8 `A3V0` ... NEW-HR20
`A3VG`, names in the `!Damage` / `!!Strength` / `!Mp/s` / `!HP/s` style, `ansf` the value; the set abilities `A5IL` `Iint` 10,
`A5IM` `Imrp` 1.5, `A5IK` `Ilif` 200), `_w3t.json` (`iabi`, `ides`, `utub` of the 58 items; each tooltip keeps its header,
its colour-code case and its trailing lines, only the stat lines are rewritten; plus `ides` / `utub` of `I59B`), `_w3h.json`
(`fube` of `B5I0`-`B5I5`), applied in that order on `fbb161f`; replaying them on `fbb161f`'s binaries gives the committed
`war3map{,Skin}.w3a/w3t/w3h` and `war3map.wts` byte for byte. `objedit diffgit . fbb161f`: `w3t` 59 objects (the 58 and
`I59B`), `w3a` `A3V0`-`A3VG` + `A5IK` `A5IL` `A5IM`, `w3h` `B5I0`-`B5I5`, every other object file byte-identical.
`item_stats.lua` as 6.2 (56 rows with the uniques design's), `item_sets.lua` Gravewatch Bulwark `[3] = {"A5II", "A5IK"}`
without `stats`, `StatPanel` lists and `attackBonusAbilities` as 6.1.

Where the build differs from sections 1-7:
- `I01O` Gloves of Clarity: `iabi` `A03H,A004,A00G,A00M` (the use ability stays first, as it was), not
  `A004,A00G,A00M,A03H`.
- `I59B` Noaru's Singing Orb (a boss unique, out of this scope): only its tooltip changes, `+1 Mana Regeneration` to
  `+100% Mana Regeneration` (2.5: every tooltip in percent); its `A077` stays. At 0.4 VP per % it is 158 VP, over its
  unique window 117-143; `item_style.UNIQUE_REPRICE = {"I59B": 158}` lets it pass until the uniques design re-prices it
  (`backlog.md`).
- Set buff texts: six `fube` (`B5I0`-`B5I2`, `B5I3`-`B5I5`), not four: the 1-piece buff shows the 3-piece line too.
- The stat panel's `ATTACK_SPEED` list also takes the `AIs2` copies (`A02I`, `A05D`): the Ossuary Greataxe's and the
  Ghoulfang Grips' +5 % (and the Bandit's Gloves') were missing from the attack interval;
  `tests/stat_panel_abilities_test.py` takes `AIsx` and `AIs2` for that list.
- R1 "no hidden bonus ability" compares stat names, not values: the Wooden Bow `I00I` (unchanged) shows `+3 Agility` and
  its `A00C` gives +5; left as found (`backlog.md`).
- R6 is `item_style.SLOTS` by slot words for normal items; the uniques' S2 table `CLASSIC_SLOTS` (by slot kind) stays,
  because it differs on purpose (Health on an orb is the Heartwood's signature). The two Parry tables are one now
  (`NEW_STAT_SLOTS`, the old `SIGNATURE_STAT_SLOTS` is gone).
- R10 counts one unique in the kit: best item-only avoidance 31.4 % (Glacier Mantle, Frostbound Aegis, Ghoulhide Jerkin and
  Boots, Ring of the Withered Grove), under 40 %.

Tests: `tests/item_refactor_test.py` reads both catalogues (the first design's rows that this round overrides are checked
against this one only), this design's tags and VP for all 95 items through `item_style.item_tag`, the 6.1 and 6.2 tables
against the map, the ops files, Mana Regeneration in percent on every tooltip; `tests/item_rules_test.py` has one pass and
one fail case per rule (`SignatureRules`) and the vault tag; the VP tests price `Imrp` at 40 per 1.0. In game
(`autotest/tests/item_refactor.lua`; not run): `ir_items_abilities_stats_tooltips` (all 89 refactored items of both rounds:
natives, `Stats`, regeneration and attack speed fields, every tooltip stat line, nothing left after the drop),
`ir2_new_abilities_on_natives`, `ir2_damage_bonus_measured`, `ir2_attack_speed_measured`, `ir2_mana_regeneration_measured`,
`ir2_health_regeneration_measured`, `ir2_stat_panel_regeneration_rows`, `ir2_set_tiers`, `ir2_save_load_round_trip`, the
capture `item_refactor_2_tooltip` (Mourning Cowl `I513`); `ir_stat_panel_rows` now uses `I03U` and `I511` (the Cleaver and the
helm lost their crit damage and Parry); `bc_reward_items_level_and_stats` measures `I58B`'s `A05N` mana regeneration (the
Hauberk lost its regeneration).

Not done here (the worktree has no vault notes): `python3 tools/vault_export.py` (the items get the `tag` property), a
`6 Changelog.md` line.
